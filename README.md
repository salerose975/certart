
## Overview

CertArt is a blockchain-based credential verification platform designed specifically for validating art school credentials and professional artistic certifications. Built on the Stacks blockchain using Clarity smart contracts, CertArt provides an immutable, transparent, and decentralized system for institutions, artists, and employers to verify authentic artistic qualifications.

## Purpose

The art world often struggles with credential verification, making it difficult for galleries, museums, and employers to confirm an artist's educational background. CertArt solves this by:

- Allowing accredited art institutions to issue tamper-proof digital credentials
- Enabling artists to maintain verifiable proof of their qualifications
- Providing employers and galleries instant verification of artistic credentials
- Creating a permanent, auditable record of artistic education and achievements

## Core Features

### Institution Management
- Register and verify accredited art schools and educational institutions
- Institutions can be activated or deactivated by administrators
- Track institution metadata including name, location, and accreditation status

### Credential Issuance
- Institutions issue credentials to students upon completion of programs
- Each credential includes degree type, major, graduation date, and GPA
- Credentials are permanently stored on-chain and linked to recipient addresses
- Support for various credential types: BFA, MFA, Certificate, Diploma

### Verification System
- Anyone can verify credentials using the recipient's address and credential ID
- Credentials can be revoked by issuing institutions if necessary
- Public verification ensures transparency while maintaining data integrity
- Employers can instantly validate authenticity without contacting institutions

### Administrator Controls
- System administrators can manage institution registrations
- Control over which institutions can issue credentials
- Emergency revocation capabilities for fraudulent credentials

## Technical Architecture

The system uses a single smart contract that manages:
- Institution registry with activation status
- Credential storage with comprehensive metadata
- Verification mechanisms for instant validation
- Access control for administrative functions

## Use Cases

1. **Art School Graduates**: Store and share verified credentials with potential employers
2. **Galleries and Museums**: Verify artist qualifications before exhibitions or employment
3. **Art Institutions**: Issue tamper-proof credentials to graduates
4. **Grant Providers**: Verify educational requirements for artistic grants
5. **Collectors**: Validate artist credentials for provenance and value assessment

## Security Features

- Only registered, active institutions can issue credentials
- Contract deployer maintains administrative control
- Credentials are immutable once issued (except for revocation)
- All actions are logged on-chain for transparency

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation
```bash
clarinet check
clarinet test
```

### Deployment
Deploy to Stacks blockchain using Clarinet deployment plans.

## Contract Functions

### Public Functions
- `register-institution`: Register a new art school or institution
- `issue-credential`: Issue a credential to a graduate
- `verify-credential`: Check credential validity
- `revoke-credential`: Revoke an invalid or fraudulent credential
- `toggle-institution-status`: Activate or deactivate institutions

### Read-Only Functions
- `get-institution`: Retrieve institution details
- `get-credential`: Retrieve credential information
- `is-institution-active`: Check institution activation status
- `get-recipient-credential-count`: Count credentials for an address

## Data Structures

### Institution
- Name, location, and accreditation information
- Activation status
- Total credentials issued

### Credential
- Credential type and major
- Graduation date and GPA
- Issuing institution
- Revocation status

## Future Enhancements

- Multi-signature institutional approval
- Credential expiration dates
- Skill-based endorsements
- Portfolio integration
- International institution support

## License

MIT License - See LICENSE file for details

## Contributing

Contributions are welcome. Please submit pull requests with clear descriptions of changes.

## Contact

For questions or support regarding CertArt, please open an issue in the repository.
