# SpeakerDAO

Community governance contract for event programming and speaker selection through transparent proposal voting and weighted participant participation.

## Overview

SpeakerDAO is a decentralized governance smart contract built on the Stacks blockchain using Clarity. It enables communities to democratically select speakers for events through a structured proposal and voting system. The contract supports weighted voting, ensuring that participant influence can be calibrated based on contribution level, expertise, or other community-defined criteria.

## Features

- **Weighted Voting System**: Members are assigned voting weights (1-100) that determine their influence on proposal outcomes
- **Proposal Management**: Create, vote on, and execute speaker proposals with customizable voting periods
- **Quorum Requirements**: 25% of total voting power must participate for a proposal to pass
- **Role-Based Access Control**: Three-tier permission system (Owner, Admin, Member)
- **Member Lifecycle Management**: Add, deactivate, and reactivate members while tracking voting power
- **Transparent Vote Tracking**: All votes are recorded on-chain with full auditability
- **Configurable Voting Duration**: Voting periods range from ~1 day to ~30 days (144-4320 blocks)

## Technical Specifications

| Parameter | Value |
|-----------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Minimum Voting Duration | 144 blocks (~1 day) |
| Maximum Voting Duration | 4320 blocks (~30 days) |
| Minimum Weight | 1 |
| Maximum Weight | 100 |
| Quorum Percentage | 25% |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-ALREADY-MEMBER | Address is already a registered member |
| u102 | ERR-NOT-MEMBER | Address is not a member or is inactive |
| u103 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u104 | ERR-PROPOSAL-EXPIRED | Voting period has ended |
| u105 | ERR-PROPOSAL-ACTIVE | Proposal is still in voting period |
| u106 | ERR-ALREADY-VOTED | Member has already voted on this proposal |
| u107 | ERR-INVALID-WEIGHT | Weight is outside allowed range (1-100) |
| u108 | ERR-INVALID-DURATION | Duration is outside allowed range |
| u109 | ERR-PROPOSAL-NOT-ENDED | Voting period has not concluded |
| u110 | ERR-ALREADY-EXECUTED | Proposal has already been executed |
| u111 | ERR-QUORUM-NOT-REACHED | Insufficient participation to execute |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/SpeakerDAO.git
cd SpeakerDAO
```

2. Install dependencies:
```bash
cd SpeakerDAO_contract
npm install
```

3. Verify the setup:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

Or using Vitest:
```bash
npm test
```

## Usage Examples

### Adding Members (Admin Only)

```clarity
;; Add a new member with voting weight of 50
(contract-call? .SpeakerDAO add-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u50)
```

### Creating a Speaker Proposal (Members Only)

```clarity
;; Create a proposal for a speaker with 1-week voting period (~1008 blocks)
(contract-call? .SpeakerDAO create-proposal
    u"Jane Smith"
    u"Introduction to Clarity Smart Contracts"
    u"Jane is an experienced Clarity developer who will cover fundamental concepts and best practices for building secure smart contracts on Stacks."
    u1008
)
```

### Voting on a Proposal (Members Only)

```clarity
;; Vote in favor of proposal #1
(contract-call? .SpeakerDAO vote u1 true)

;; Vote against proposal #1
(contract-call? .SpeakerDAO vote u1 false)
```

### Executing a Proposal (After Voting Ends)

```clarity
;; Execute proposal #1 to finalize the result
(contract-call? .SpeakerDAO execute-proposal u1)
;; Returns (ok true) if approved, (ok false) if rejected
```

### Querying Proposal Status

```clarity
;; Get proposal details
(contract-call? .SpeakerDAO get-proposal u1)

;; Get vote summary
(contract-call? .SpeakerDAO get-vote-summary u1)

;; Check if proposal is active
(contract-call? .SpeakerDAO is-proposal-active u1)
```

## Contract Functions

### Admin Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `add-admin` | `(new-admin principal)` | Grant admin privileges (owner only) |
| `remove-admin` | `(admin-to-remove principal)` | Revoke admin privileges (owner only) |
| `add-member` | `(new-member principal) (weight uint)` | Register a new member with voting weight |
| `update-member-weight` | `(member-address principal) (new-weight uint)` | Modify a member's voting weight |
| `deactivate-member` | `(member-address principal)` | Disable a member's voting rights |
| `reactivate-member` | `(member-address principal)` | Restore a deactivated member |

### Proposal Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-proposal` | `(speaker-name string-utf8) (speaker-topic string-utf8) (description string-utf8) (voting-duration uint)` | Submit a new speaker proposal |
| `vote` | `(proposal-id uint) (vote-for bool)` | Cast a vote on an active proposal |
| `execute-proposal` | `(proposal-id uint)` | Finalize a proposal after voting ends |

### Read-Only Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `get-proposal` | `(proposal-id uint)` | Retrieve proposal details |
| `get-member` | `(member-address principal)` | Retrieve member information |
| `get-vote` | `(proposal-id uint) (voter principal)` | Retrieve a specific vote record |
| `check-is-admin` | `(address principal)` | Verify admin status |
| `check-is-member` | `(address principal)` | Verify member status |
| `get-proposal-count` | none | Get total number of proposals |
| `get-total-members` | none | Get count of active members |
| `get-total-voting-power` | none | Get sum of all member weights |
| `is-proposal-active` | `(proposal-id uint)` | Check if voting is in progress |
| `get-vote-summary` | `(proposal-id uint)` | Get aggregated vote statistics |
| `get-required-quorum` | none | Calculate minimum votes needed |
| `has-voted` | `(proposal-id uint) (voter principal)` | Check if address has voted |

## Deployment Guide

### Local Development (Devnet)

1. Start the local Clarinet console:
```bash
clarinet console
```

2. Deploy and test functions interactively in the REPL.

### Testnet Deployment

1. Configure your testnet account in `settings/Devnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

3. Verify deployment on the [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Generate and review deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Apply deployment (requires STX for transaction fees):
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

## Security Notes

### Access Control

- **Contract Owner**: The deploying address becomes the permanent contract owner with exclusive rights to manage admins
- **Admins**: Can add, remove, and modify members but cannot change other admins
- **Members**: Can create proposals and vote but cannot modify membership

### Voting Security

- Each member can only vote once per proposal
- Votes are weighted and recorded immutably on-chain
- Voting power is calculated at the time of voting
- Quorum must be reached for proposal execution

### Considerations

- **Immutable Owner**: The contract owner is set at deployment and cannot be changed. Ensure the deploying wallet is secure and accessible.
- **Weight Updates**: Changes to member weights take effect immediately and affect all future votes. Consider timing when updating weights during active proposals.
- **Block Time Assumptions**: Voting duration is calculated in blocks assuming ~10 minute block times. Actual durations may vary based on network conditions.
- **No Vote Delegation**: The contract does not support vote delegation. Each member must vote from their registered address.
- **Proposal Finality**: Once executed, proposals cannot be re-executed or modified.

### Recommended Practices

1. Conduct a security audit before mainnet deployment
2. Test all functions thoroughly on testnet
3. Implement a multisig or DAO for the owner address in production
4. Document voting weight criteria for transparency
5. Establish clear governance guidelines for proposal creation

## Project Structure

```
SpeakerDAO/
├── README.md
├── SpeakerDAO_contract/
│   ├── Clarinet.toml          # Clarinet configuration
│   ├── contracts/
│   │   └── SpeakerDAO.clar    # Main contract
│   ├── tests/                  # Test files
│   ├── settings/               # Network configurations
│   ├── package.json
│   ├── tsconfig.json
│   └── vitest.config.js
└── .gitignore
```

## License

This project is open source. See the LICENSE file for details.

## Contributing

Contributions are welcome. Please open an issue to discuss proposed changes before submitting a pull request.
