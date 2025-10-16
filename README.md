# SkillProof - Blockchain Apprenticeship Verification System

## Overview

SkillProof is a decentralized apprenticeship verification system built on the Stacks blockchain using Clarity smart contracts. The system provides immutable proof of training completion, skill verification, and professional development tracking for apprentices, mentors, and organizations.

## Features

### Core Functionality
- **Apprentice Registration**: Secure registration system for new apprentices
- **Mentor Verification**: Authenticated mentor network with reputation tracking
- **Skill Certification**: Immutable proof of completed training modules
- **Progress Tracking**: Comprehensive apprenticeship milestone monitoring
- **Verification System**: Multi-level verification for skill assessments

### Smart Contract Architecture
The system consists of two main contracts:

1. **SkillProof Contract** (`skill-proof.clar`)
   - Handles apprentice registration and management
   - Manages certification issuance and verification
   - Tracks apprenticeship progress and milestones
   - Provides mentor-apprentice relationship management

2. **SkillRegistry Contract** (`skill-registry.clar`)
   - Maintains catalog of available skills and categories
   - Defines skill requirements and assessment criteria
   - Manages skill difficulty levels and prerequisites
   - Tracks skill popularity and completion statistics

## Getting Started

### Prerequisites
- Node.js (v16 or higher)
- Clarinet CLI tool
- Stacks wallet for testing

### Installation
```bash
# Clone the repository
git clone <repository-url>
cd SkillProof

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Testing
```bash
# Run all tests
npm test

# Run specific contract tests
clarinet test tests/skill-proof_test.ts
clarinet test tests/skill-registry_test.ts
```

## Contract Architecture

### Data Structures

#### Apprentice Profile
- Unique apprentice ID
- Personal information (name, contact)
- Registration timestamp
- Current skill level
- Completed certifications
- Active apprenticeships

#### Mentor Profile
- Mentor verification status
- Areas of expertise
- Reputation score
- Active apprentices
- Certification authority level

#### Skill Definition
- Skill identifier
- Category classification
- Difficulty level (1-10)
- Time requirements
- Prerequisites
- Assessment criteria

#### Certification Record
- Unique certification ID
- Apprentice identifier
- Skill identifier
- Issuing mentor
- Completion timestamp
- Verification status
- Score/grade achieved

### Key Functions

#### SkillProof Contract
- `register-apprentice`: Register new apprentice
- `register-mentor`: Register verified mentor
- `issue-certification`: Award skill certification
- `verify-certification`: Confirm certification validity
- `update-progress`: Track apprenticeship milestones
- `get-apprentice-profile`: Retrieve apprentice information
- `get-mentor-profile`: Retrieve mentor information

#### SkillRegistry Contract
- `add-skill`: Define new skill category
- `update-skill-requirements`: Modify skill criteria
- `get-skill-info`: Retrieve skill details
- `list-skills-by-category`: Browse available skills
- `get-skill-statistics`: View completion data

## Security Features

- **Immutable Records**: All certifications are permanently recorded
- **Multi-level Verification**: Mentor and peer verification system
- **Access Control**: Role-based permissions for different user types
- **Data Integrity**: Cryptographic verification of all records
- **Audit Trail**: Complete history of all apprenticeship activities

## Use Cases

### For Apprentices
- Track learning progress across multiple skills
- Receive verified certifications from qualified mentors
- Build immutable professional portfolio
- Access career development opportunities

### For Mentors
- Manage multiple apprentices efficiently
- Issue verified skill certifications
- Track mentoring impact and success rates
- Build reputation within the network

### For Organizations
- Verify candidate qualifications instantly
- Access pool of certified skilled workers
- Contribute to skill development ecosystem
- Ensure training standard compliance

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Token Standard**: SIP-010 (if applicable)
- **Storage**: On-chain data structures
- **Gas Optimization**: Efficient data layouts and function calls

## Deployment

### Testnet Deployment
```bash
# Deploy to testnet
clarinet deploy --testnet

# Verify deployment
clarinet console --testnet
```

### Mainnet Deployment
```bash
# Deploy to mainnet (production)
clarinet deploy --mainnet
```

## API Reference

Detailed function signatures and parameters are documented within each contract file. Key public functions include:

- Apprentice management functions
- Mentor verification and management
- Skill certification and verification
- Progress tracking and reporting
- Administrative functions

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add comprehensive tests
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or contributions:
- Create an issue in the GitHub repository
- Join our Discord community
- Email: support@skillproof.dev

## Roadmap

- [ ] Integration with major apprenticeship programs
- [ ] Mobile application development
- [ ] Advanced analytics dashboard
- [ ] Cross-chain compatibility
- [ ] NFT certification badges
- [ ] Employer verification portal

---

Built with ❤️ for the future of apprenticeship training and skill verification.