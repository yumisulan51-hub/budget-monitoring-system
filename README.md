
## Overview

The Budget Monitoring System empowers citizens to actively monitor how public funds are allocated and spent. This decentralized solution creates accountability by recording all budget proposals, expenditures, and voting decisions on the blockchain, ensuring complete transparency and immutability of financial records.

## Core Features

### Budget Proposal Management
- Government departments can submit detailed budget proposals with specific categories and amounts
- Each proposal includes a description, requested funding amount, and department identifier
- Proposals must go through a voting process before funds can be allocated

### Citizen Voting Mechanism
- Registered citizens can cast votes to approve or reject budget proposals
- One vote per citizen per proposal to ensure fair democratic participation
- Voting periods are enforced with clear deadlines
- Real-time vote tallies are publicly accessible

### Expenditure Tracking
- All spending from approved budgets is recorded on-chain
- Each expenditure links to its parent budget proposal
- Spending cannot exceed allocated amounts
- Detailed spending records include recipient, amount, purpose, and timestamp

### Financial Oversight
- Citizens can query spending by department, category, or time period
- Total allocated vs. spent amounts are tracked for each budget
- Transparency reports show utilization rates
- Historical spending patterns are permanently preserved

### Administrative Controls
- Designated administrators manage system configuration
- Department registration and verification
- Proposal status management
- Emergency controls for system governance

## Technical Architecture

### Data Structures
- **Budget Proposals**: Stores all proposed budget allocations with metadata
- **Votes**: Records citizen voting decisions with timestamps
- **Expenditures**: Tracks every spending transaction from approved budgets
- **Departments**: Manages government department information
- **Citizens**: Registry of verified voters with participation history

### Security Features
- Role-based access control for different user types
- Spending limits enforced at the contract level
- Vote manipulation prevention through one-vote-per-citizen rule
- Immutable audit trail of all financial activities

## Use Cases

1. **Municipal Budget Planning**: City councils can propose annual budgets and let residents vote on priority allocations
2. **Project Funding**: Citizens vote on which community projects receive funding
3. **Spending Audits**: Journalists and watchdog groups can analyze spending patterns
4. **Budget Transparency**: Real-time visibility into how taxpayer money is utilized
5. **Democratic Participation**: Direct citizen involvement in fiscal decision-making

## Benefits

- **Transparency**: All budget data is publicly accessible and verifiable
- **Accountability**: Permanent record of spending decisions and approvals
- **Participation**: Citizens have direct influence on budget priorities
- **Efficiency**: Automated voting and approval processes
- **Trust**: Blockchain immutability prevents tampering with financial records

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Node.js for running tests

### Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd budget-monitoring-system

# Check contract syntax
clarinet check

# Run test suite
npm test
```

### Contract Deployment

1. Configure your network settings in `settings/` directory
2. Deploy the contract using Clarinet console
3. Initialize system administrator
4. Register departments and citizens

## Contract Functions

### Public Functions
- `submit-budget-proposal`: Submit new budget allocation request
- `vote-on-proposal`: Cast vote for or against a proposal
- `record-expenditure`: Log spending from approved budget
- `approve-proposal`: Admin function to finalize approved proposals
- `register-department`: Add new government department
- `register-citizen`: Add verified voter to system

### Read-Only Functions
- `get-proposal-details`: Retrieve budget proposal information
- `get-vote-count`: Check current vote tally for a proposal
- `get-expenditures`: Query spending records by various criteria
- `get-budget-utilization`: Calculate spending vs. allocation ratio
- `get-department-spending`: Total expenditures by department
- `is-citizen-registered`: Verify voter eligibility

## Configuration

Edit `Clarinet.toml` to configure:
- Network parameters
- Contract deployment settings
- Account configurations

## Testing

Comprehensive test coverage includes:
- Proposal submission and validation
- Voting mechanics and constraints
- Expenditure tracking accuracy
- Access control enforcement
- Edge cases and error handling

Run tests with:
```bash
clarinet test
```

## Contributing

This is a demonstration project for blockchain-based civic technology. Contributions are welcome to enhance functionality, security, and usability.

## License

MIT License - Use freely for educational and civic purposes.

## Support

For questions or issues, please refer to the Clarinet documentation or open an issue in the repository.
