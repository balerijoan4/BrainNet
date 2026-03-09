## Overview

BrainNet provides a secure, transparent registry for neural network models and their weights, enabling researchers, developers, and organizations to:

- Register neural network models with cryptographic integrity verification
- Store model metadata including architecture details, training parameters, and performance metrics
- Verify model authenticity and prevent tampering
- Track model ownership, licensing, and usage permissions
- Maintain version history and model lineage
- Enable secure model sharing and collaboration

## Core Features

### Model Registration
- **Unique Model IDs**: Each neural network model receives a unique blockchain identifier
- **Weight Integrity**: Cryptographic hashing ensures model weights haven't been tampered with
- **Metadata Storage**: Architecture details, training data info, performance metrics
- **Ownership Tracking**: Clear ownership and creator attribution

### Verification System
- **Hash-based Verification**: SHA256 hashing of model weights for integrity checking
- **Version Control**: Track model updates and maintain historical versions
- **License Management**: Define and enforce usage permissions and licensing terms
- **Reputation System**: Track model performance and user ratings

### Access Control
- **Owner Permissions**: Model creators have full control over their registered models
- **Access Levels**: Public, private, and restricted access models
- **Usage Tracking**: Monitor model downloads and usage statistics
- **Licensing Enforcement**: Smart contract-based license compliance

## Smart Contract Architecture

The BrainNet system consists of a single, comprehensive Clarity smart contract:

- **neural-weights-registry.clar**: Main registry contract handling all model operations

## Contract Functions

### Registration Functions
- `register-model`: Register a new neural network model
- `update-model-metadata`: Update model information
- `add-model-version`: Add new version of existing model

### Verification Functions
- `verify-model-integrity`: Check if model weights match registered hash
- `get-model-details`: Retrieve complete model information
- `check-model-ownership`: Verify model ownership

### Access Control Functions
- `set-model-access`: Configure model access permissions
- `grant-access`: Give specific users access to private models
- `revoke-access`: Remove user access permissions

### Utility Functions
- `get-user-models`: List all models owned by a user
- `search-models`: Find models by criteria
- `get-model-stats`: Retrieve model usage and performance statistics

## Data Structures

### Model Registry
- Model ID (uint)
- Owner (principal)
- Model Name (string)
- Description (string)
- Weight Hash (buff 32)
- Architecture Type (string)
- Creation Block Height (uint)
- Last Updated (uint)
- Access Level (uint)
- Version Count (uint)

### Model Metadata
- Training Parameters
- Performance Metrics
- Dataset Information
- License Terms
- Usage Statistics

## Usage Examples

### Register a New Model
```clarity
(contract-call? .neural-weights-registry register-model 
  "ResNet50-ImageClassifier" 
  "50-layer residual network for image classification"
  0x1a2b3c4d5e6f... ;; weight hash
  "CNN"
  u1) ;; public access
```

### Verify Model Integrity
```clarity
(contract-call? .neural-weights-registry verify-model-integrity 
  u1 ;; model id
  0x1a2b3c4d5e6f...) ;; provided weight hash
```

### Get Model Information
```clarity
(contract-call? .neural-weights-registry get-model-details u1)
```

## Security Features

- **Immutable Registration**: Once registered, core model data cannot be altered
- **Cryptographic Integrity**: SHA256 hashing prevents weight tampering
- **Access Control**: Granular permissions system
- **Audit Trail**: Complete transaction history on blockchain

## Installation & Setup

1. Ensure you have Clarinet installed
2. Clone this repository
3. Navigate to the project directory
4. Run `clarinet check` to verify contract syntax
5. Deploy to your preferred Stacks network

## Development

### Prerequisites
- Clarinet CLI
- Node.js (for testing)
- Stacks wallet for deployment

### Commands
- `clarinet check`: Verify contract syntax
- `clarinet test`: Run test suite
- `clarinet deploy`: Deploy to network

## Contributing

BrainNet is designed for the machine learning and blockchain communities. Contributions are welcome for:

- Enhanced verification algorithms
- Additional metadata fields
- Performance optimizations
- Integration tools
- Documentation improvements

## License

MIT License - See LICENSE file for details

## Architecture Benefits

- **Decentralized**: No central authority controls the registry
- **Transparent**: All model registrations are publicly auditable
- **Immutable**: Model integrity data cannot be altered once registered
- **Scalable**: Efficient data structures for large-scale model management
- **Secure**: Cryptographic verification and access controls built-in

BrainNet enables a new paradigm of trusted, verifiable AI model sharing in the decentralized web.