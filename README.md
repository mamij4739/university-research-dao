
## Overview

This smart contract provides a complete on-chain governance system where researchers can submit funding proposals, DAO members can vote, and approved projects receive automated fund distribution. The system ensures accountability through milestone tracking and fund management.

## Core Features

### Proposal Management
- Researchers submit detailed funding requests with budget breakdowns
- Each proposal includes title, description, funding amount, and duration
- Automatic proposal ID assignment and status tracking
- Proposals progress through states: pending, active, approved, rejected, funded, completed

### Voting Mechanism
- Token-weighted voting system for fair governance
- Members can vote yes, no, or abstain on active proposals
- Configurable voting periods with clear start and end blocks
- Quorum requirements ensure sufficient participation
- Double-voting prevention mechanisms

### Fund Distribution
- Smart contract acts as treasury holding research funds
- Automated fund release upon proposal approval
- Milestone-based payment system for long-term projects
- Transparent tracking of all fund movements

### Member Management
- DAO membership with voting power allocation
- Token-based governance rights
- Member registration and status tracking
- Admin controls for member additions

### Treasury Operations
- Secure fund deposits into DAO treasury
- Balance tracking and verification
- Withdrawal capabilities for approved proposals
- Complete audit trail of all transactions

## Technical Specifications

**Blockchain:** Stacks  
**Language:** Clarity  
**Testing Framework:** Clarinet  
**Contract Size:** 200+ lines

## Project Structure

```
university-research-dao/
├── contracts/
│   └── research-funding-dao.clar
├── tests/
│   └── research-funding-dao_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for testing

### Installation

```bash
cd university-research-dao
clarinet check
```

### Running Tests

```bash
npm test
```

### Deployment

Configure your deployment settings in the appropriate environment file under `settings/`, then deploy using Clarinet.

## Usage Examples

### Submit a Research Proposal
```clarity
(contract-call? .research-funding-dao submit-proposal 
  "Quantum Computing Research" 
  "Advancing quantum algorithms for cryptography" 
  u1000000 
  u52560)
```

### Vote on a Proposal
```clarity
(contract-call? .research-funding-dao vote-on-proposal u1 true)
```

### Deposit Funds to Treasury
```clarity
(contract-call? .research-funding-dao deposit-to-treasury u5000000)
```

## Governance Parameters

- **Voting Period:** Configurable per proposal
- **Quorum Requirement:** Set at contract level
- **Proposal Threshold:** Minimum tokens to submit
- **Vote Weight:** Based on member token holdings

## Security Considerations

- Only registered members can submit proposals and vote
- Contract owner has administrative privileges
- Fund withdrawals require successful proposal approval
- All state changes emit verifiable events
- Protection against re-entrancy and double-voting

## Contributing

This is an academic project. For modifications or improvements, please follow standard Clarity development practices.

## License

MIT License - See LICENSE file for details

## Contact

For questions about implementation or usage, please refer to the contract documentation or open an issue.
