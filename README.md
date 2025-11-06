
A blockchain-based warranty management system for construction projects that ensures warranty coverage activates only after verified project completion and handles the full lifecycle of warranty claims from submission through resolution.

## Overview

This smart contract manages construction warranties by linking them to verified project completions. Contractors register projects with warranty terms, inspectors verify completion, and warranty coverage becomes active only after successful verification. Clients can then submit warranty claims during the coverage period, which are tracked through investigation, approval, and resolution stages.

## Core Features

### Project Registration
- Contractors register construction projects with warranty details
- Define warranty coverage period, terms, and coverage amount
- Set project completion milestones and requirements
- Track project status from registration through warranty expiration

### Completion Verification
- Authorized inspectors verify project completion
- Multi-point verification system for quality assurance
- Warranty activation requires verified completion
- Immutable verification records on-chain

### Warranty Claims Management
- Clients submit claims with detailed issue descriptions
- Track claims through multiple status stages
- Evidence attachment and documentation
- Claim investigation and resolution workflow

### Financial Tracking
- Coverage amount management and allocation
- Claim payout tracking and authorization
- Total claims paid per project monitoring
- Budget verification for claim approvals

### Role-Based Access Control
- Contract owner administrative functions
- Inspector authorization and management
- Contractor project registration rights
- Client claim submission privileges

## Smart Contract Functions

### Administrative
- `initialize` - Set up contract with initial owner
- `set-inspector` - Authorize/revoke inspector privileges
- `update-contract-owner` - Transfer ownership

### Project Management
- `register-project` - Create new construction project with warranty
- `verify-completion` - Inspector marks project as complete
- `get-project-details` - Retrieve project information
- `get-project-status` - Check current project state

### Warranty Claims
- `submit-claim` - File warranty claim against project
- `update-claim-status` - Progress claim through workflow
- `approve-claim-payout` - Authorize claim resolution payment
- `get-claim-details` - Retrieve claim information
- `get-claims-by-project` - List all claims for a project

### Verification
- `is-warranty-active` - Check if warranty period is valid
- `get-total-claims-paid` - Sum of all resolved claims
- `can-submit-claim` - Validate claim eligibility

## Data Structures

### Projects
- Unique project ID
- Contractor principal address
- Client principal address
- Warranty coverage amount
- Warranty duration (blocks)
- Registration and completion timestamps
- Verification status
- Total claims paid tracking

### Claims
- Unique claim ID
- Associated project ID
- Claimant principal address
- Issue description
- Submission timestamp
- Current status (submitted, investigating, approved, rejected, paid)
- Approved payout amount

## Usage Flow

1. **Project Setup**: Contractor registers project with warranty terms and client information
2. **Construction**: Work proceeds according to project specifications
3. **Verification**: Inspector reviews completed work and verifies completion on-chain
4. **Warranty Activation**: Warranty period begins after successful verification
5. **Claim Submission**: Client discovers issues and submits warranty claim
6. **Investigation**: Claim moves through investigation and evaluation
7. **Resolution**: Approved claims receive payouts; rejected claims are documented
8. **Tracking**: All actions recorded immutably on blockchain

## Error Codes

- `u100` - Unauthorized access attempt
- `u101` - Project not found
- `u102` - Project not verified/completed
- `u103` - Warranty period expired
- `u104` - Claim not found
- `u105` - Invalid status transition
- `u106` - Insufficient coverage remaining
- `u107` - Project already verified
- `u108` - Invalid parameters
- `u109` - Claim already exists

## Security Features

- Role-based permission system prevents unauthorized modifications
- Immutable verification records ensure audit trail
- Coverage amount validation prevents over-payment
- Status workflow enforcement maintains data integrity
- Principal-based authentication for all operations

## Technical Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **Standard**: SIP-010 compatible data structures
- **Testing**: Comprehensive test coverage via Clarinet

## Development

Built with Clarinet development environment for Stacks blockchain smart contracts.

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to testnet
clarinet deploy --testnet
```

## License

MIT License
