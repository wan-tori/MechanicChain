# MechanicChain

A decentralized governance platform built on the Stacks blockchain that enables community-driven gameplay modification and occasion management. MechanicChain empowers participants to propose, vote on, and execute mechanic changes while managing occasions through engagement-based mechanics.

## Overview

MechanicChain provides a comprehensive governance framework where community members can:
- Propose changes to game mechanics through a democratic voting process
- Create and prioritize occasions/events based on community engagement
- Build reputation through participation, earning increased voting weight
- Execute approved proposals to update mechanic configurations

The platform uses an engagement scoring system that rewards active participants with greater influence in the governance process.

## Features

### Proposal Management
- Create mechanic change proposals with detailed descriptions
- Time-bound voting periods (default: ~1 week/1008 blocks)
- Weighted voting based on participant engagement scores
- Automatic proposal finalization with pass/fail determination
- Execution of approved proposals by contract owner

### Occasion Governance
- Community-driven occasion creation and management
- Priority-based voting system (weights 1-10)
- Active/inactive status toggling by creators or contract owner
- Accumulated priority scores for event ranking

### Engagement System
- Dynamic engagement scoring for all participants
- Voting weight calculation based on engagement history
- Rewards for creating proposals (+10 points)
- Rewards for voting on proposals (+5 points)
- Rewards for creating occasions (+15 points)
- Rewards for prioritizing occasions (+3 points)
- Base voting weight of 1 + bonus from engagement score

### Mechanic Configuration
- Persistent storage of mechanic settings
- Version tracking with last updated block height
- Audit trail of configuration changes
- Active/inactive status for individual mechanics

## Technical Specifications

### Blockchain
- **Platform**: Stacks Blockchain
- **Language**: Clarity
- **Version**: 1.0.0

### Contract Architecture

#### Data Structures

**Proposals**
- Unique proposal ID (auto-incrementing)
- Proposer principal
- Title (max 100 ASCII characters)
- Description (max 500 UTF-8 characters)
- Vote counts (for/against) with weighted tallies
- Status (active/passed/rejected/executed)
- Temporal data (created-at, end-block)
- Mechanic type classification

**Occasions**
- Unique occasion ID (auto-incrementing)
- Creator principal
- Name (max 100 ASCII characters)
- Description (max 500 UTF-8 characters)
- Priority score (accumulated from votes)
- Active status flag
- Creation timestamp

**Participant Scores**
- Total votes cast
- Proposals created count
- Occasions created count
- Engagement score (composite metric)

**Mechanic Configurations**
- Mechanic name identifier
- Active status
- Configuration value
- Last updated block height
- Updated by principal

#### Constants

**Error Codes**
- `u100`: Owner-only operation
- `u101`: Resource not found
- `u102`: Already voted
- `u103`: Proposal inactive/expired
- `u104`: Invalid parameter
- `u105`: Unauthorized access
- `u106`: Resource already exists

**Status Codes**
- `u1`: Active
- `u2`: Passed
- `u3`: Rejected
- `u4`: Executed

#### Configuration Parameters
- **voting-period**: 1008 blocks (~1 week with 10-minute blocks)
- **min-votes-required**: 10 votes minimum for proposal passage

## Installation

### Prerequisites
- Node.js (v18 or higher)
- Clarinet CLI
- Git

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MechanicChain
```

2. Navigate to the contract directory:
```bash
cd MechanicChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify installation:
```bash
clarinet --version
```

## Usage Examples

### Creating a Proposal

```clarity
(contract-call? .MechanicChain create-proposal
  "Increase Jump Height"
  "Proposal to increase the base jump height mechanic by 20% for improved mobility"
  "jump-height"
)
;; Returns: (ok u1) - proposal ID
```

### Voting on a Proposal

```clarity
;; Vote in favor
(contract-call? .MechanicChain vote-on-proposal u1 true)

;; Vote against
(contract-call? .MechanicChain vote-on-proposal u1 false)
;; Returns: (ok true)
```

### Finalizing a Proposal

```clarity
;; After voting period ends
(contract-call? .MechanicChain finalize-proposal u1)
;; Returns: (ok u2) - status code (passed/rejected)
```

### Creating an Occasion

```clarity
(contract-call? .MechanicChain create-occasion
  "Summer Tournament"
  "A competitive tournament featuring the new jump mechanics with special rewards"
)
;; Returns: (ok u1) - occasion ID
```

### Prioritizing an Occasion

```clarity
;; Vote with priority weight (1-10)
(contract-call? .MechanicChain prioritize-occasion u1 u8)
;; Returns: (ok true)
```

### Executing an Approved Proposal (Owner Only)

```clarity
;; Set mechanic value after proposal passes
(contract-call? .MechanicChain execute-proposal u1 u120)
;; Returns: (ok true)
```

### Querying Data

```clarity
;; Get proposal details
(contract-call? .MechanicChain get-proposal u1)

;; Get participant score
(contract-call? .MechanicChain get-participant-score 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get voting weight
(contract-call? .MechanicChain calculate-voting-weight 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get occasion details
(contract-call? .MechanicChain get-occasion u1)

;; Get mechanic configuration
(contract-call? .MechanicChain get-mechanic-config "jump-height")
```

## Contract Functions Documentation

### Read-Only Functions

#### get-proposal
```clarity
(get-proposal (proposal-id uint))
```
Retrieves proposal details by ID. Returns optional proposal record.

#### get-vote
```clarity
(get-vote (proposal-id uint) (voter principal))
```
Retrieves a specific vote record. Returns optional vote record.

#### get-occasion
```clarity
(get-occasion (occasion-id uint))
```
Retrieves occasion details by ID. Returns optional occasion record.

#### get-occasion-vote
```clarity
(get-occasion-vote (occasion-id uint) (voter principal))
```
Retrieves a specific occasion vote. Returns optional vote record.

#### get-participant-score
```clarity
(get-participant-score (participant principal))
```
Retrieves participant engagement metrics. Returns score record (default zeros if no activity).

#### get-mechanic-config
```clarity
(get-mechanic-config (mechanic-name (string-ascii 50)))
```
Retrieves mechanic configuration by name. Returns optional config record.

#### calculate-voting-weight
```clarity
(calculate-voting-weight (participant principal))
```
Calculates voting weight based on engagement score. Formula: 1 + (engagement-score / 100).

#### get-proposal-nonce
```clarity
(get-proposal-nonce)
```
Returns current proposal counter.

#### get-occasion-nonce
```clarity
(get-occasion-nonce)
```
Returns current occasion counter.

#### get-voting-period
```clarity
(get-voting-period)
```
Returns current voting period in blocks.

#### get-min-votes-required
```clarity
(get-min-votes-required)
```
Returns minimum votes required for proposal passage.

### Public Functions

#### create-proposal
```clarity
(create-proposal
  (title (string-ascii 100))
  (description (string-utf8 500))
  (mechanic-type (string-ascii 50))
)
```
Creates a new mechanic change proposal. Awards 10 engagement points.

**Errors:**
- `err-invalid-parameter`: Empty title or description

#### vote-on-proposal
```clarity
(vote-on-proposal (proposal-id uint) (vote-for bool))
```
Casts a weighted vote on an active proposal. Awards 5 engagement points.

**Errors:**
- `err-not-found`: Proposal doesn't exist
- `err-proposal-inactive`: Proposal not active or expired
- `err-already-voted`: User already voted

#### finalize-proposal
```clarity
(finalize-proposal (proposal-id uint))
```
Finalizes proposal after voting period ends. Determines pass/fail status.

**Errors:**
- `err-not-found`: Proposal doesn't exist
- `err-proposal-inactive`: Voting period not ended or proposal not active

#### create-occasion
```clarity
(create-occasion
  (name (string-ascii 100))
  (description (string-utf8 500))
)
```
Creates a new occasion/event. Awards 15 engagement points.

**Errors:**
- `err-invalid-parameter`: Empty name or description

#### prioritize-occasion
```clarity
(prioritize-occasion (occasion-id uint) (priority-weight uint))
```
Votes to prioritize an occasion with weight 1-10. Awards 3 engagement points.

**Errors:**
- `err-not-found`: Occasion doesn't exist
- `err-proposal-inactive`: Occasion not active
- `err-invalid-parameter`: Invalid priority weight
- `err-already-voted`: User already voted

#### execute-proposal
```clarity
(execute-proposal (proposal-id uint) (mechanic-value uint))
```
Executes approved proposal and updates mechanic config. Owner only.

**Errors:**
- `err-owner-only`: Caller is not contract owner
- `err-not-found`: Proposal doesn't exist
- `err-proposal-inactive`: Proposal not in passed status

#### toggle-occasion-status
```clarity
(toggle-occasion-status (occasion-id uint))
```
Toggles occasion active/inactive status. Creator or owner only.

**Errors:**
- `err-not-found`: Occasion doesn't exist
- `err-unauthorized`: Caller is not creator or owner

#### set-voting-period
```clarity
(set-voting-period (new-period uint))
```
Updates voting period in blocks. Owner only.

**Errors:**
- `err-owner-only`: Caller is not contract owner
- `err-invalid-parameter`: Invalid period (must be > 0)

#### set-min-votes-required
```clarity
(set-min-votes-required (new-min uint))
```
Updates minimum votes required for proposal passage. Owner only.

**Errors:**
- `err-owner-only`: Caller is not contract owner
- `err-invalid-parameter`: Invalid minimum (must be > 0)

## Development

### Running Tests

```bash
# Run all tests
npm test

# Run tests with coverage and cost analysis
npm run test:report

# Watch mode for development
npm run test:watch
```

### Project Structure

```
MechanicChain/
├── README.md
└── MechanicChain_contract/
    ├── contracts/
    │   └── MechanicChain.clar
    ├── tests/
    ├── package.json
    ├── tsconfig.json
    └── .vscode/
```

## Deployment Guide

### Local Development Network

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract in console:
```clarity
(contract-call? .MechanicChain get-proposal-nonce)
```

### Testnet Deployment

1. Configure Clarinet.toml with testnet settings
2. Deploy using Clarinet:
```bash
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments get --testnet
```

### Mainnet Deployment

1. Audit contract thoroughly
2. Configure mainnet deployment settings
3. Deploy using Clarinet:
```bash
clarinet deployments apply --mainnet
```

4. Verify contract on Stacks Explorer

### Post-Deployment Configuration

After deployment, the contract owner should:

1. Set appropriate voting period:
```clarity
(contract-call? .MechanicChain set-voting-period u1008)
```

2. Set minimum votes required:
```clarity
(contract-call? .MechanicChain set-min-votes-required u10)
```

3. Test proposal creation and voting flow
4. Monitor engagement metrics

## Security Notes

### Access Control
- Contract owner is set at deployment (tx-sender)
- Owner-only functions: execute-proposal, set-voting-period, set-min-votes-required
- Creator/Owner functions: toggle-occasion-status
- All participants can create proposals, vote, and create occasions

### Vote Integrity
- Single vote per participant per proposal (enforced via map checks)
- Vote weights calculated from verifiable engagement scores
- No vote modification after casting (immutable once recorded)
- Voting period strictly enforced via block height checks

### Proposal Lifecycle
- Proposals cannot be voted on after end-block
- Only passed proposals can be executed
- Proposals can only be executed once (status changes to executed)
- Finalization only possible after voting period ends

### Input Validation
- Title and description length constraints enforced
- Priority weights limited to 1-10 range
- Parameter validation for all configuration updates
- Non-zero validation for critical parameters

### Engagement System
- Scores are cumulative and never decrease
- Engagement rewards are hardcoded (not manipulable)
- Voting weight calculation is transparent and deterministic
- Score updates occur atomically with actions

### Known Considerations
- Contract owner has significant privileges (proposal execution)
- Engagement scores continuously increase (no decay mechanism)
- Minimum votes threshold applies globally (not adjustable per proposal)
- No mechanism to cancel or modify proposals after creation
- Occasions can be created freely (no throttling)

### Best Practices
- Review all proposals carefully before voting
- Verify proposal details match intended mechanic changes
- Monitor engagement scores for suspicious patterns
- Regularly audit executed mechanic configurations
- Use time-locks or multi-sig for owner operations in production
- Consider implementing proposal deposit mechanisms for spam prevention
- Test extensively on testnet before mainnet deployment

## License

ISC

## Contributing

Contributions are welcome. Please ensure all tests pass before submitting pull requests.

## Support

For issues and questions, please open an issue in the repository.
