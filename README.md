# Code Review Sentiment Inverter

A Clarity smart contract system that transforms code review feedback sentiment to improve developer experience and team communication.

## Overview

The Code Review Sentiment Inverter is a decentralized system built on the Stacks blockchain that processes and transforms code review comments. It provides two core functionalities:

1. **Passive-Aggressive Softener**: Converts harsh or direct feedback into constructive, emoji-enhanced encouragement
2. **Blame Distributor**: Analyzes commit history to distribute responsibility across multiple contributors

## Problem Statement

Code reviews are essential for software quality, but feedback tone can sometimes:
- Discourage developers and hurt morale
- Create confrontational team dynamics
- Focus blame on individuals rather than systemic issues

This system addresses these challenges by providing sentiment transformation and responsibility distribution mechanisms on-chain.

## Features

### Passive-Aggressive Softener
- Accepts review comments as input
- Adds positive emoji and encouraging language
- Stores transformed feedback on-chain
- Tracks sentiment transformation history
- Provides retrieval of both original and softened versions

### Blame Distributor
- Records commit metadata and contributors
- Distributes responsibility scores across team members
- Maintains transparent accountability records
- Prevents single-point blame attribution
- Enables fair credit/responsibility distribution

## Smart Contracts

### `passive-aggressive-softener.clar`
Manages sentiment transformation of code review feedback with emoji enhancement.

**Key Functions:**
- Submit original review comments
- Transform feedback tone
- Retrieve transformed comments
- Track transformation history

### `blame-distributor.clar`
Handles commit history analysis and responsibility distribution.

**Key Functions:**
- Record commit contributions
- Calculate responsibility distribution
- Query contributor metrics
- Maintain accountability transparency

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet + Vitest

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Code-Review-Sentiment-Inverter

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

## Usage

### Development
```bash
# Create new contract
clarinet contract new <contract-name>

# Check all contracts
clarinet check

# Run Clarinet console
clarinet console
```

### Testing
```bash
# Run all tests
npm test

# Run specific test file
npm test <test-file>
```

## Project Structure

```
Code-Review-Sentiment-Inverter/
├── contracts/
│   ├── passive-aggressive-softener.clar
│   └── blame-distributor.clar
├── tests/
│   ├── passive-aggressive-softener.test.ts
│   └── blame-distributor.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Contract Architecture

Both contracts operate independently without cross-contract calls or trait dependencies. Each maintains its own state and provides a complete, self-contained functionality set.

### Data Storage
- Review comments and transformations stored in maps
- Commit records and responsibility scores persisted on-chain
- All data publicly accessible for transparency

### Security Considerations
- Input validation on all public functions
- Principal-based access control where appropriate
- Immutable historical records
- No external dependencies or oracle requirements

## Contributing

1. Fork the repository
2. Create a feature branch
3. Implement changes with tests
4. Run `clarinet check` to validate
5. Submit pull request with clear description

## License

MIT License - see LICENSE file for details

## Disclaimer

This is an experimental project for educational purposes. Use at your own risk. Not intended for production use without thorough security auditing.

## Contact

GitHub: [@aishaedota50-rgb](https://github.com/aishaedota50-rgb)

---

Built with ❤️ using Clarity and Stacks blockchain
