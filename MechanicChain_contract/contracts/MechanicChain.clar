;; title: MechanicChain
;; version: 1.0.0
;; summary: Participant-driven gameplay modification and governance platform
;; description: Enable community voting on mechanic changes and occasion prioritization through engagement mechanics

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-proposal-inactive (err u103))
(define-constant err-invalid-parameter (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-already-exists (err u106))

;; Proposal status codes
(define-constant status-active u1)
(define-constant status-passed u2)
(define-constant status-rejected u3)
(define-constant status-executed u4)

;; data vars
(define-data-var proposal-nonce uint u0)
(define-data-var occasion-nonce uint u0)
(define-data-var min-votes-required uint u10)
(define-data-var voting-period uint u1008) ;; ~1 week in blocks (assuming 10 min blocks)

;; data maps

;; Store mechanic change proposals
(define-map proposals
  { proposal-id: uint }
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    votes-for: uint,
    votes-against: uint,
    status: uint,
    created-at: uint,
    end-block: uint,
    mechanic-type: (string-ascii 50)
  }
)

;; Track individual votes
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, weight: uint }
)

;; Store occasions/events
(define-map occasions
  { occasion-id: uint }
  {
    creator: principal,
    name: (string-ascii 100),
    description: (string-utf8 500),
    priority-score: uint,
    active: bool,
    created-at: uint
  }
)

;; Track occasion votes/engagement
(define-map occasion-votes
  { occasion-id: uint, voter: principal }
  { priority-weight: uint }
)

;; Track participant engagement scores
(define-map participant-scores
  { participant: principal }
  {
    total-votes: uint,
    proposals-created: uint,
    occasions-created: uint,
    engagement-score: uint
  }
)

;; Mechanic configuration storage
(define-map mechanic-configs
  { mechanic-name: (string-ascii 50) }
  {
    active: bool,
    value: uint,
    last-updated: uint,
    updated-by: principal
  }
)

;; read only functions

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-occasion (occasion-id uint))
  (map-get? occasions { occasion-id: occasion-id })
)

(define-read-only (get-occasion-vote (occasion-id uint) (voter principal))
  (map-get? occasion-votes { occasion-id: occasion-id, voter: voter })
)

(define-read-only (get-participant-score (participant principal))
  (default-to
    { total-votes: u0, proposals-created: u0, occasions-created: u0, engagement-score: u0 }
    (map-get? participant-scores { participant: participant })
  )
)

(define-read-only (get-mechanic-config (mechanic-name (string-ascii 50)))
  (map-get? mechanic-configs { mechanic-name: mechanic-name })
)

(define-read-only (get-proposal-nonce)
  (ok (var-get proposal-nonce))
)

(define-read-only (get-occasion-nonce)
  (ok (var-get occasion-nonce))
)

(define-read-only (get-voting-period)
  (ok (var-get voting-period))
)

(define-read-only (get-min-votes-required)
  (ok (var-get min-votes-required))
)

;; Calculate voting weight based on engagement
(define-read-only (calculate-voting-weight (participant principal))
  (let (
    (score (get-participant-score participant))
  )
    ;; Base weight of 1, plus bonus from engagement score
    (ok (+ u1 (/ (get engagement-score score) u100)))
  )
)

;; public functions

;; Create a new mechanic change proposal
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-utf8 500))
  (mechanic-type (string-ascii 50))
)
  (let (
    (proposal-id (+ (var-get proposal-nonce) u1))
    (end-block (+ stacks-block-height (var-get voting-period)))
  )
    (asserts! (> (len title) u0) err-invalid-parameter)
    (asserts! (> (len description) u0) err-invalid-parameter)

    ;; Create the proposal
    (map-set proposals
      { proposal-id: proposal-id }
      {
        proposer: tx-sender,
        title: title,
        description: description,
        votes-for: u0,
        votes-against: u0,
        status: status-active,
        created-at: stacks-block-height,
        end-block: end-block,
        mechanic-type: mechanic-type
      }
    )

    ;; Update proposer's engagement score
    (update-participant-engagement tx-sender u0 u1 u0 u10)

    ;; Increment nonce
    (var-set proposal-nonce proposal-id)
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let (
    (proposal (unwrap! (get-proposal proposal-id) err-not-found))
    (existing-vote (get-vote proposal-id tx-sender))
    (voting-weight (unwrap! (calculate-voting-weight tx-sender) err-invalid-parameter))
  )
    ;; Verify proposal is active
    (asserts! (is-eq (get status proposal) status-active) err-proposal-inactive)
    ;; Verify voting period hasn't ended
    (asserts! (<= stacks-block-height (get end-block proposal)) err-proposal-inactive)
    ;; Verify user hasn't voted
    (asserts! (is-none existing-vote) err-already-voted)

    ;; Record the vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-for, weight: voting-weight }
    )

    ;; Update proposal vote counts
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal {
        votes-for: (if vote-for
          (+ (get votes-for proposal) voting-weight)
          (get votes-for proposal)
        ),
        votes-against: (if (not vote-for)
          (+ (get votes-against proposal) voting-weight)
          (get votes-against proposal)
        )
      })
    )

    ;; Update voter's engagement score
    (update-participant-engagement tx-sender u1 u0 u0 u5)

    (ok true)
  )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (get-proposal proposal-id) err-not-found))
  )
    ;; Verify voting period has ended
    (asserts! (> stacks-block-height (get end-block proposal)) err-proposal-inactive)
    ;; Verify proposal is still active
    (asserts! (is-eq (get status proposal) status-active) err-proposal-inactive)

    ;; Determine outcome
    (let (
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
      (new-status (if (and
          (>= total-votes (var-get min-votes-required))
          (> (get votes-for proposal) (get votes-against proposal))
        )
        status-passed
        status-rejected
      ))
    )
      ;; Update proposal status
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { status: new-status })
      )

      (ok new-status)
    )
  )
)

;; Create a new occasion/event
(define-public (create-occasion
  (name (string-ascii 100))
  (description (string-utf8 500))
)
  (let (
    (occasion-id (+ (var-get occasion-nonce) u1))
  )
    (asserts! (> (len name) u0) err-invalid-parameter)
    (asserts! (> (len description) u0) err-invalid-parameter)

    ;; Create the occasion
    (map-set occasions
      { occasion-id: occasion-id }
      {
        creator: tx-sender,
        name: name,
        description: description,
        priority-score: u0,
        active: true,
        created-at: stacks-block-height
      }
    )

    ;; Update creator's engagement score
    (update-participant-engagement tx-sender u0 u0 u1 u15)

    ;; Increment nonce
    (var-set occasion-nonce occasion-id)
    (ok occasion-id)
  )
)

;; Vote to prioritize an occasion
(define-public (prioritize-occasion (occasion-id uint) (priority-weight uint))
  (let (
    (occasion (unwrap! (get-occasion occasion-id) err-not-found))
    (existing-vote (get-occasion-vote occasion-id tx-sender))
  )
    ;; Verify occasion is active
    (asserts! (get active occasion) err-proposal-inactive)
    ;; Verify valid priority weight (1-10)
    (asserts! (and (>= priority-weight u1) (<= priority-weight u10)) err-invalid-parameter)
    ;; Verify user hasn't voted
    (asserts! (is-none existing-vote) err-already-voted)

    ;; Record the vote
    (map-set occasion-votes
      { occasion-id: occasion-id, voter: tx-sender }
      { priority-weight: priority-weight }
    )

    ;; Update occasion priority score
    (map-set occasions
      { occasion-id: occasion-id }
      (merge occasion {
        priority-score: (+ (get priority-score occasion) priority-weight)
      })
    )

    ;; Update voter's engagement score
    (update-participant-engagement tx-sender u1 u0 u0 u3)

    (ok true)
  )
)

;; Execute an approved proposal (contract owner only)
(define-public (execute-proposal (proposal-id uint) (mechanic-value uint))
  (let (
    (proposal (unwrap! (get-proposal proposal-id) err-not-found))
  )
    ;; Only contract owner can execute
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    ;; Verify proposal has passed
    (asserts! (is-eq (get status proposal) status-passed) err-proposal-inactive)

    ;; Update mechanic configuration
    (map-set mechanic-configs
      { mechanic-name: (get mechanic-type proposal) }
      {
        active: true,
        value: mechanic-value,
        last-updated: stacks-block-height,
        updated-by: tx-sender
      }
    )

    ;; Mark proposal as executed
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { status: status-executed })
    )

    (ok true)
  )
)

;; Toggle occasion active status (creator or contract owner only)
(define-public (toggle-occasion-status (occasion-id uint))
  (let (
    (occasion (unwrap! (get-occasion occasion-id) err-not-found))
  )
    ;; Verify caller is creator or owner
    (asserts! (or
      (is-eq tx-sender (get creator occasion))
      (is-eq tx-sender contract-owner)
    ) err-unauthorized)

    ;; Toggle active status
    (map-set occasions
      { occasion-id: occasion-id }
      (merge occasion { active: (not (get active occasion)) })
    )

    (ok true)
  )
)

;; Update voting parameters (contract owner only)
(define-public (set-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-period u0) err-invalid-parameter)
    (var-set voting-period new-period)
    (ok true)
  )
)

(define-public (set-min-votes-required (new-min uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-min u0) err-invalid-parameter)
    (var-set min-votes-required new-min)
    (ok true)
  )
)

;; private functions

;; Update participant engagement scores
(define-private (update-participant-engagement
  (participant principal)
  (votes-delta uint)
  (proposals-delta uint)
  (occasions-delta uint)
  (score-delta uint)
)
  (let (
    (current-score (get-participant-score participant))
  )
    (map-set participant-scores
      { participant: participant }
      {
        total-votes: (+ (get total-votes current-score) votes-delta),
        proposals-created: (+ (get proposals-created current-score) proposals-delta),
        occasions-created: (+ (get occasions-created current-score) occasions-delta),
        engagement-score: (+ (get engagement-score current-score) score-delta)
      }
    )
    true
  )
)
