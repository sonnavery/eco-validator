# eco-validator

A Clarity smart contract for coordinating decentralized validation of carbon offset project claims on the Stacks blockchain.

## Overview

eco-validator enables transparent, consensus-based verification of carbon offset projects through a network of registered validators. Project owners can submit their carbon offset initiatives for review, while independent validators evaluate and vote on the legitimacy of these claims. The contract automatically finalizes project status once consensus is reached.

## Features

- **Decentralized Validation**: Multiple independent validators review and vote on carbon offset projects
- **Consensus Mechanism**: Projects require a minimum of 3 validator approvals or rejections to reach finalization
- **Validator Registry**: Track active validators and their validation history
- **Project Lifecycle Management**: Submit, validate, and track carbon offset projects from pending to approved/rejected status
- **Vote Tracking**: Prevents duplicate voting and maintains transparent voting records
- **Access Control**: Contract owner can manage validator permissions
- **Immutable Records**: All project submissions and validations are permanently recorded on-chain

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v3
- **Contract Version**: 1.0.0
- **Minimum Validators for Consensus**: 3
- **Maximum Project Name Length**: 100 characters (ASCII)
- **Maximum Description Length**: 500 characters (UTF-8)

### Data Structures

**Projects**
- Project ID (auto-incrementing)
- Owner address
- Name and description
- Carbon credits claimed
- Status (pending/approved/rejected)
- Approval and rejection counts
- Submission block height

**Validators**
- Validator address
- Active status
- Total validations performed
- Registration block height

**Validations**
- Project-validator mapping
- Vote (approve/reject)
- Validation block height

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0+
- Node.js v18+ (for testing)
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd eco-validator
```

2. Install dependencies:
```bash
cd eco-validator_contract
npm install
```

3. Verify installation:
```bash
clarinet --version
```

## Usage Examples

### Register as a Validator

```clarity
(contract-call? .eco-validator register-validator)
```

Returns: `(ok true)` on success

### Submit a Carbon Offset Project

```clarity
(contract-call? .eco-validator submit-project
  "Reforestation Project Alpha"
  u10000
  u"A comprehensive reforestation initiative planting 50,000 native trees in degraded forest areas, sequestering an estimated 10,000 tons of CO2 over 20 years."
)
```

Returns: `(ok project-id)` with the newly created project ID

### Validate a Project

Approve a project:
```clarity
(contract-call? .eco-validator validate-project u0 true)
```

Reject a project:
```clarity
(contract-call? .eco-validator validate-project u0 false)
```

Returns: `(ok true)` after recording the vote

### Query Project Details

```clarity
(contract-call? .eco-validator get-project u0)
```

Returns project information including status, votes, and metadata

### Check Validator Status

```clarity
(contract-call? .eco-validator is-active-validator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Returns: `(ok true)` or `(ok false)`

## Contract Functions Documentation

### Public Functions

#### `register-validator`
Registers the transaction sender as a validator.

**Parameters**: None

**Returns**: `(ok true)` on success

**Errors**:
- `err-already-exists (u102)`: Caller is already registered as a validator

---

#### `deactivate-validator`
Deactivates a validator (contract owner only).

**Parameters**:
- `validator` (principal): The validator address to deactivate

**Returns**: `(ok true)` on success

**Errors**:
- `err-owner-only (u100)`: Caller is not the contract owner
- `err-not-found (u101)`: Validator does not exist

---

#### `submit-project`
Submits a new carbon offset project for validation.

**Parameters**:
- `name` (string-ascii 100): Project name
- `carbon-credits` (uint): Number of carbon credits claimed
- `description` (string-utf8 500): Project description

**Returns**: `(ok project-id)` with the newly created project ID

**Errors**:
- `err-invalid-amount (u104)`: Carbon credits must be greater than 0

---

#### `validate-project`
Casts a vote to approve or reject a project.

**Parameters**:
- `project-id` (uint): The project to validate
- `approve` (bool): true to approve, false to reject

**Returns**: `(ok true)` on success

**Errors**:
- `err-not-validator (u106)`: Caller is not an active validator
- `err-not-found (u101)`: Project does not exist
- `err-project-not-pending (u108)`: Project has already been finalized
- `err-already-validated (u105)`: Validator has already voted on this project

---

### Read-Only Functions

#### `get-project`
Retrieves project details by ID.

**Parameters**:
- `project-id` (uint): The project ID

**Returns**: Optional project data or none

---

#### `get-validator`
Retrieves validator details by address.

**Parameters**:
- `validator` (principal): The validator address

**Returns**: Optional validator data or none

---

#### `get-validation`
Retrieves a specific validation record.

**Parameters**:
- `project-id` (uint): The project ID
- `validator` (principal): The validator address

**Returns**: Optional validation data or none

---

#### `get-project-nonce`
Gets the next project ID to be assigned.

**Parameters**: None

**Returns**: `(ok uint)` with the next project ID

---

#### `get-validator-count`
Gets the total number of registered validators.

**Parameters**: None

**Returns**: `(ok uint)` with the validator count

---

#### `is-active-validator`
Checks if a principal is an active validator.

**Parameters**:
- `validator` (principal): The address to check

**Returns**: `(ok true)` if active, `(ok false)` otherwise

---

#### `get-contract-owner`
Returns the contract owner address.

**Parameters**: None

**Returns**: `(ok principal)` with the owner address

---

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
cd eco-validator_contract
clarinet console
```

2. The contract is automatically deployed to the local devnet.

3. Interact with the contract using the console:
```clarity
(contract-call? .eco-validator register-validator)
```

### Testnet Deployment

1. Configure your testnet settings in `eco-validator_contract/settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Review and update `eco-validator_contract/settings/Mainnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

**Important**: Mainnet deployments are permanent. Thoroughly test on testnet first.

## Testing

Run the test suite:

```bash
cd eco-validator_contract
npm test
```

Run tests with coverage and cost analysis:

```bash
npm run test:report
```

Watch mode for development:

```bash
npm run test:watch
```

## Security Notes

### Current Security Model

- **Validator Registration**: Open registration allows any principal to become a validator. In production, consider implementing:
  - Stake requirements
  - Reputation systems
  - Owner-approved validator lists
  - Time-locked validator activation

- **Project Finalization**: Projects are automatically finalized when reaching consensus (3 votes). This cannot be reversed.

- **Owner Privileges**: The contract owner can deactivate validators but cannot:
  - Modify project data
  - Override validation results
  - Change vote records

### Recommendations for Production

1. **Implement Staking**: Require validators to stake tokens to ensure accountability
2. **Add Slashing**: Penalize malicious validators who approve fraudulent projects
3. **Enhanced Access Control**: Implement multi-sig or DAO governance for critical functions
4. **Dispute Resolution**: Add mechanism to challenge finalized projects
5. **Validator Reputation**: Track and weight votes based on validator accuracy history
6. **Project Data Verification**: Integrate oracles or external verification systems
7. **Economic Incentives**: Reward validators for participation and accuracy

### Known Limitations

- No economic incentives for validators
- No appeal mechanism for rejected projects
- Simple consensus model (3 votes) may not scale
- Project data is self-reported without external verification
- No token integration for carbon credits trading

### Audit Status

This contract has not been professionally audited. A security audit is strongly recommended before mainnet deployment with real assets.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Requested resource does not exist |
| u102 | err-already-exists | Resource already exists |
| u103 | err-unauthorized | Caller lacks required permissions |
| u104 | err-invalid-amount | Invalid amount provided |
| u105 | err-already-validated | Validator has already voted on this project |
| u106 | err-not-validator | Caller is not an active validator |
| u107 | err-insufficient-validators | Not enough validators in the network |
| u108 | err-project-not-pending | Project is not in pending status |

## License

[Specify your license here]

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## Support

For questions, issues, or feature requests, please open an issue on the project repository.

## Acknowledgments

Built with Clarity for the Stacks blockchain ecosystem.
