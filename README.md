
## Overview

PubChain is a decentralized research publication registry built on the Stacks blockchain using Clarity smart contracts. It enables researchers to immutably timestamp and register their academic papers, creating a permanent, tamper-proof record of research publication dates and authorship.

## Features

### Core Functionality
- **Immutable Paper Registration**: Register research papers with metadata permanently stored on-chain
- **Timestamp Verification**: Cryptographically verifiable publication timestamps
- **Author Attribution**: Link papers to researcher identities with principal-based authentication
- **Version Control**: Track multiple versions of papers with automatic versioning
- **Peer Review Integration**: Optional peer review status tracking
- **Citation Tracking**: Record citations between registered papers
- **Access Control**: Papers can be public or restricted with access lists
- **Paper Updates**: Ability to update metadata while preserving original registration
- **Search & Discovery**: Query papers by author, title hash, or publication date

### Administrative Features
- Contract owner management
- Emergency pause functionality
- Platform fee configuration
- Registry statistics and analytics

## Smart Contract Architecture

### Data Structures

**Papers Registry**: Maps paper-id → paper details including:
- Title hash
- Abstract hash
- Author principal
- Publication timestamp
- Version number
- IPFS/Arweave content hash
- Peer review status
- Citation count

**Authors Registry**: Tracks author profiles and their publications

**Citations Map**: Records citation relationships between papers

**Access Control Lists**: Manages paper visibility and access permissions

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for deployment
- Node.js and npm (for testing)

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd pubchain

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Usage

#### Registering a Paper

```clarity
(contract-call? .pubchain-registry register-paper
  title-hash
  abstract-hash
  content-hash
  u0  ;; public access
)
```

#### Retrieving Paper Details

```clarity
(contract-call? .pubchain-registry get-paper paper-id)
```

#### Adding a Citation

```clarity
(contract-call? .pubchain-registry add-citation
  citing-paper-id
  cited-paper-id
)
```

## Project Structure

```
pubchain/
├── contracts/
│   └── pubchain-registry.clar
├── tests/
│   └── pubchain-registry.test.ts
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

## Use Cases

1. **Academic Researchers**: Timestamp research findings before journal submission
2. **Independent Researchers**: Establish priority claims for discoveries
3. **Research Institutions**: Create institutional publication registries
4. **Journals**: Verify submission originality and timestamps
5. **Funding Agencies**: Track research output and impact through citations

## Security Considerations

- All paper metadata is public once registered
- Content hashes ensure data integrity
- Principal-based authentication prevents impersonation
- Contract owner has administrative privileges
- Emergency pause mechanism for critical issues

## Future Enhancements

- Decentralized peer review workflow
- Token rewards for quality publications
- NFT certificates for published papers
- Integration with academic credentials
- Multi-signature authorization for institutional papers

## License

MIT License

## Contributing

Contributions welcome! Please submit pull requests or open issues for bugs and feature requests.

## Contact

For questions or support, please open an issue in the repository.
