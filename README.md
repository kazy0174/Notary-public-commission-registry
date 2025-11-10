# Notary Public Commission Registry

A blockchain-based legal authentication platform managing notary appointments, bond verification, complaint investigations, and commission renewals.

## Overview

This smart contract system provides a decentralized solution for managing notary public commissions, ensuring regulatory compliance, and maintaining transparent records of notary appointments, bonds, and complaints. The platform enables commission application processing, bond verification, complaint management, and automated expiration tracking while maintaining immutability and accountability through blockchain technology.

## Core Features

### Commission Management
- New notary commission application submission and approval
- Digital commission certificate issuance
- Commission renewal processing
- Expiration date tracking and notifications
- Commission status management (active, suspended, revoked, expired)

### Bond Verification
- Surety bond registration and validation
- Bond amount verification against state requirements
- Bond expiration monitoring
- Bond renewal tracking
- Multi-bond support for updated bond amounts

### Complaint Investigation
- Public complaint submission against notaries
- Complaint status tracking through investigation lifecycle
- Evidence documentation and record-keeping
- Investigation outcome recording
- Disciplinary action documentation

### Registry Maintenance
- Comprehensive notary public registry
- Searchable commission records
- Historical commission tracking
- Public access to notary verification
- Statistical reporting and analytics

## Smart Contracts

### notary-registry-manager
The core contract handles:
- Commission application processing and approval
- Bond verification and validation
- Complaint submission and investigation management
- Commission expiration tracking
- Notary status updates and suspensions
- Registry queries and verification
- Renewal workflows

## Technical Architecture

### Data Structures
- **Notaries**: Commission details, personal information, status, appointment dates
- **Bonds**: Surety bond information, amounts, expiration dates, validation status
- **Complaints**: Complaint details, status, investigation notes, outcomes
- **Applications**: New commission applications with applicant information

### Key Functions
- `apply-for-commission`: Submit new notary commission application
- `approve-commission`: Administrative approval of applications
- `register-bond`: Register surety bond for notary
- `verify-bond`: Validate bond compliance
- `submit-complaint`: File complaint against notary
- `update-complaint-status`: Progress complaint through investigation
- `renew-commission`: Process commission renewal
- `suspend-notary`: Temporarily suspend commission
- `revoke-commission`: Permanently revoke commission

## Compliance Features

The system ensures regulatory compliance by:
- Enforcing minimum bond requirements
- Tracking commission expiration dates
- Maintaining complete audit trails
- Documenting all complaints and investigations
- Providing public registry access
- Recording disciplinary actions
- Validating application completeness

## Benefits

### For Notaries Public
- Streamlined application and renewal process
- Transparent status tracking
- Automated expiration reminders
- Digital commission certificates
- Clear complaint resolution process

### For The Public
- Easy notary verification
- Transparent complaint process
- Public access to registry
- Historical record availability
- Bond verification capability

### For Regulatory Agencies
- Automated compliance monitoring
- Complete investigation documentation
- Statistical reporting
- Simplified renewal processing
- Enhanced accountability

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks blockchain wallet
- Node.js and npm

### Installation

```bash
# Clone the repository
git clone https://github.com/kazy0174/Notary-public-commission-registry.git

# Navigate to project directory
cd Notary-public-commission-registry

# Install dependencies
npm install

# Run contract checks
clarinet check
```

### Development

```bash
# Run tests
clarinet test

# Open Clarinet console
clarinet console

# Deploy to testnet
clarinet deploy --testnet
```

## Usage Examples

### Apply for Commission
```clarity
(contract-call? .notary-registry-manager apply-for-commission
  full-name
  contact-info
  county
  bond-amount)
```

### Register Bond
```clarity
(contract-call? .notary-registry-manager register-bond
  notary-id
  bond-amount
  surety-company
  expiration-date)
```

### Submit Complaint
```clarity
(contract-call? .notary-registry-manager submit-complaint
  notary-id
  complaint-details
  evidence-hash)
```

### Verify Notary Status
```clarity
(contract-call? .notary-registry-manager get-notary-status
  notary-id)
```

## Security Considerations

- Commission approval requires administrative authorization
- Bond verification validates minimum requirements
- Complaint investigation access control
- Commission revocation restrictions
- Privacy protection for personal information
- Immutable audit trails for accountability

## Roadmap

- [ ] Integration with state databases
- [ ] Automated expiration notifications
- [ ] Digital signature verification
- [ ] Mobile application for notaries
- [ ] Advanced complaint tracking workflows
- [ ] Multi-jurisdiction support
- [ ] Continuing education tracking
- [ ] Fee payment processing

## Contributing

Contributions are welcome! Please read our contributing guidelines and submit pull requests for any enhancements.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or feature requests, please open an issue on GitHub or contact the development team.

## Acknowledgments

This project supports the integrity of notarial acts and aims to improve the efficiency and transparency of notary public commission management through blockchain technology.
