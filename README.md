# IdentVault

A privacy-focused digital identity protocol built on the Stacks blockchain that provides decentralized verification systems, credential management, and privacy-tech infrastructure for Web3 identities.

## Overview

IdentVault is a Clarity smart contract that enables users to create and manage digital identities with privacy controls, issue verifiable credentials, and participate in a decentralized verification ecosystem. The protocol provides synthetic exposure to credential adoption and privacy-preserving identity verification systems.

## Features

- **Decentralized Identity Management**: Create and manage self-sovereign digital identities on-chain
- **Privacy Controls**: Three-tier privacy levels (public, semi-private, fully-private) for identity data
- **Verifiable Credentials**: Issue, manage, and revoke tamper-proof credentials with expiration dates
- **Decentralized Verification**: Register as verifiers and participate in the credential issuance ecosystem
- **Reputation System**: Track verifier reputation scores (0-100) to ensure trust and quality
- **Verification Requests**: Request and process credential verifications with approval workflows
- **Metadata Storage**: Support for IPFS or encrypted data hashes for off-chain credential metadata
- **Protocol Governance**: Admin controls for protocol management and verifier reputation updates

## Technical Specifications

### Blockchain Details
- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **License**: ISC

### Data Structures

#### Identities
Each identity stores:
- Creation and update timestamps
- Credential count
- Active status
- Privacy level (1-3)

#### Credentials
Each credential contains:
- Issuer principal
- Credential type (up to 50 characters)
- Issuance and expiration timestamps
- Revocation status
- Metadata hash (32-byte buffer for IPFS/encrypted data)

#### Verifiers
Each verifier maintains:
- Registration timestamp
- Active status
- Verification count
- Reputation score (0-100)

#### Verification Requests
Tracks verification workflows with:
- Request timestamp
- Status (pending, approved, rejected)
- Associated credential ID

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Resource not found |
| u102 | err-already-exists | Resource already exists |
| u103 | err-unauthorized | Unauthorized operation |
| u104 | err-invalid-credential | Invalid credential parameters |
| u105 | err-expired-credential | Credential has expired |
| u106 | err-verifier-not-registered | Verifier not registered in system |
| u107 | - | Protocol is disabled |
| u108 | - | Invalid privacy level |
| u109 | - | Credential already revoked |
| u110 | - | Request already processed |
| u111 | - | Invalid reputation score |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v18 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for testnet/mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd IdentVault
```

2. Install dependencies:
```bash
cd IdentVault_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage:
```bash
npm run test:report
```

5. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Creating a Digital Identity

```clarity
;; Create an identity with semi-private privacy level
(contract-call? .IdentVault create-identity u2)
```

Privacy levels:
- `u1`: Public - All data visible
- `u2`: Semi-private - Limited visibility
- `u3`: Fully-private - Maximum privacy

### Registering as a Verifier

```clarity
;; Register to become a credential issuer/verifier
(contract-call? .IdentVault register-verifier)
```

### Issuing a Credential

```clarity
;; Issue a "KYC-Verified" credential valid for 52,560 blocks (~1 year)
(contract-call? .IdentVault issue-credential
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient
    "KYC-Verified"                                  ;; credential type
    u105120                                         ;; expiration block height
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; metadata hash
)
```

### Revoking a Credential

```clarity
;; Revoke credential #1 for an identity (only issuer can revoke)
(contract-call? .IdentVault revoke-credential
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; identity
    u1                                           ;; credential-id
)
```

### Requesting Verification

```clarity
;; Request verification for credential #1 from a specific verifier
(contract-call? .IdentVault request-verification
    'SP3FGQ8Z7JY9N9V5Q5D5Q5D5Q5D5Q5D5Q5ABCDEF  ;; verifier principal
    u1                                           ;; credential-id
)
```

### Processing Verification Requests

```clarity
;; Approve verification request #1 for an identity
(contract-call? .IdentVault process-verification-request
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; identity
    u1                                           ;; request-id
    true                                         ;; approved
)
```

### Updating Privacy Settings

```clarity
;; Update privacy level to fully-private
(contract-call? .IdentVault update-privacy-level u3)
```

## Contract Functions Documentation

### Public Functions

#### Identity Management

**`create-identity`**
```clarity
(define-public (create-identity (privacy-level uint)) (response bool uint))
```
Creates a new digital identity for the caller with specified privacy level (1-3).

**`update-privacy-level`**
```clarity
(define-public (update-privacy-level (new-privacy-level uint)) (response bool uint))
```
Updates the privacy level of the caller's identity.

#### Verifier Management

**`register-verifier`**
```clarity
(define-public (register-verifier) (response bool uint))
```
Registers the caller as a credential issuer/verifier with initial reputation score of 50.

#### Credential Management

**`issue-credential`**
```clarity
(define-public (issue-credential
    (recipient principal)
    (credential-type (string-ascii 50))
    (expires-at uint)
    (metadata-hash (buff 32)))
    (response uint uint))
```
Issues a new credential to a recipient. Returns the credential ID. Only registered verifiers can issue credentials.

**`revoke-credential`**
```clarity
(define-public (revoke-credential (identity principal) (credential-id uint)) (response bool uint))
```
Revokes a previously issued credential. Only the original issuer can revoke their credentials.

#### Verification Workflow

**`request-verification`**
```clarity
(define-public (request-verification (verifier principal) (credential-id uint)) (response uint uint))
```
Submits a verification request to a specific verifier. Returns the request ID.

**`process-verification-request`**
```clarity
(define-public (process-verification-request
    (identity principal)
    (request-id uint)
    (approved bool))
    (response bool uint))
```
Approves or rejects a verification request. Only the specified verifier can process their requests.

#### Admin Functions

**`toggle-protocol`**
```clarity
(define-public (toggle-protocol (enabled bool)) (response bool uint))
```
Enables or disables the protocol. Only contract owner can execute.

**`update-verifier-reputation`**
```clarity
(define-public (update-verifier-reputation (verifier principal) (new-score uint)) (response bool uint))
```
Updates a verifier's reputation score (0-100). Only contract owner can execute.

### Read-Only Functions

**`get-identity`**
```clarity
(define-read-only (get-identity (identity principal)) (response (optional {...}) uint))
```
Returns identity information for a given principal.

**`get-credential`**
```clarity
(define-read-only (get-credential (identity principal) (credential-id uint)) (response (optional {...}) uint))
```
Returns credential details for a specific identity and credential ID.

**`get-verifier`**
```clarity
(define-read-only (get-verifier (verifier principal)) (response (optional {...}) uint))
```
Returns verifier information including reputation and statistics.

**`get-verification-request`**
```clarity
(define-read-only (get-verification-request
    (identity principal)
    (verifier principal)
    (request-id uint))
    (response (optional {...}) uint))
```
Returns verification request details and status.

**`is-credential-valid`**
```clarity
(define-read-only (is-credential-valid (identity principal) (credential-id uint)) (response bool uint))
```
Checks if a credential is valid (not revoked and not expired).

**`get-protocol-stats`**
```clarity
(define-read-only (get-protocol-stats) (response {...} uint))
```
Returns global protocol statistics including total identities, credentials, and verifiers.

**`get-identity-credential-count`**
```clarity
(define-read-only (get-identity-credential-count (identity principal)) (response uint uint))
```
Returns the total number of credentials issued to an identity.

**`is-protocol-enabled`**
```clarity
(define-read-only (is-protocol-enabled) (response bool uint))
```
Returns whether the protocol is currently enabled.

## Deployment Guide

### Testnet Deployment

1. Configure Clarinet for testnet:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deploy --testnet
```

3. Note the deployed contract address for frontend integration.

### Mainnet Deployment

1. Ensure comprehensive testing is completed:
```bash
npm run test:report
```

2. Configure mainnet settings in `Clarinet.toml`:
```toml
[network]
name = "mainnet"
```

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment

1. Initialize contract owner operations
2. Register initial verifiers if needed
3. Configure off-chain metadata storage (IPFS, etc.)
4. Set up monitoring for protocol statistics
5. Implement frontend integration

## Security Considerations

### Smart Contract Security

- **Access Control**: All sensitive operations include proper authorization checks
- **Ownership Verification**: Credentials can only be revoked by their issuers
- **State Validation**: All state transitions validate preconditions
- **No Reentrancy**: Clarity's design prevents reentrancy attacks
- **Integer Overflow Protection**: Clarity provides built-in overflow protection

### Best Practices

1. **Privacy**: Store sensitive credential data off-chain using metadata hashes
2. **Expiration**: Always set reasonable expiration dates for credentials
3. **Verification**: Verify verifier reputation scores before trusting credentials
4. **Revocation Checks**: Always check if credentials are revoked before accepting them
5. **Privacy Levels**: Choose appropriate privacy levels based on use case requirements

### Known Limitations

- Credential metadata is stored as hashes; actual data must be managed off-chain
- Privacy levels are self-declared and enforced at the application layer
- Reputation scores must be manually updated by contract owner
- No automatic credential expiration cleanup (expired credentials remain on-chain)

### Audit Recommendations

Before production deployment, consider:
- Third-party security audit of smart contract code
- Penetration testing of integrated systems
- Review of off-chain metadata storage security
- Verification of access control mechanisms
- Testing of all edge cases and error conditions

## Development

### Project Structure

```
IdentVault/
├── IdentVault_contract/
│   ├── contracts/
│   │   └── IdentVault.clar      # Main contract
│   ├── tests/                    # Test files
│   ├── package.json              # Dependencies
│   └── tsconfig.json             # TypeScript config
└── README.md                     # This file
```

### Testing

The project uses Vitest with Clarinet SDK for testing:

```bash
# Run all tests
npm test

# Run with coverage and cost analysis
npm run test:report

# Watch mode for continuous testing
npm run test:watch
```

### Contributing

1. Fork the repository
2. Create a feature branch
3. Implement changes with tests
4. Ensure all tests pass
5. Submit a pull request

## Protocol Statistics

Query real-time protocol statistics:

```clarity
(contract-call? .IdentVault get-protocol-stats)

;; Returns:
;; {
;;   total-identities: uint,
;;   total-credentials: uint,
;;   total-verifiers: uint,
;;   protocol-enabled: bool
;; }
```

## Use Cases

- **KYC/AML Compliance**: Issue and verify Know-Your-Customer credentials
- **Educational Credentials**: Universities can issue verifiable diplomas
- **Professional Certifications**: Issue and verify professional qualifications
- **Access Control**: Grant and verify access permissions
- **Reputation Systems**: Build trust scores based on verified credentials
- **Privacy-Preserving Authentication**: Authenticate without revealing sensitive data

## Roadmap

Future enhancements may include:
- Multi-signature credential issuance
- Delegation and credential sharing mechanisms
- Integration with decentralized identity standards (DID, VC)
- Enhanced privacy features (zero-knowledge proofs)
- Governance token for protocol decisions
- Cross-chain credential verification

## License

ISC License - See package.json for details

## Support

For issues, questions, or contributions:
- Open an issue in the repository
- Review existing documentation
- Check Stacks and Clarity resources

## Resources

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)
- [Stacks Explorer](https://explorer.stacks.co/)
- [Hiro Platform](https://www.hiro.so/)
