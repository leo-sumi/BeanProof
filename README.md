# BeanProof

A smart contract that tokenizes coffee bean batches on the Stacks blockchain, utilizing oracle data for verifiable fair trade certification and origin guarantees.

## Overview

BeanProof enables coffee producers, distributors, and retailers to create transparent, verifiable records of coffee bean batches throughout the supply chain. Each batch is represented as a non-fungible token (NFT) with associated metadata, oracle-verified certifications, and complete ownership history.

## Features

### Batch Tokenization
- Register coffee bean batches as unique NFTs on the Stacks blockchain
- Store comprehensive metadata including origin, farm, variety, weight, and harvest date
- Automatic ownership tracking with full history preservation

### Oracle-Based Verification
- Authorized oracles submit verification data for fair trade and origin claims
- Support for multiple certification types: Fair Trade, Organic, Rainforest Alliance, and UTZ
- Time-bound verification validity (144 blocks, approximately 24 hours)
- Cryptographic verification hashes for data integrity

### Marketplace Functionality
- List verified batches for sale with custom pricing
- Secure purchase mechanism with automatic STX transfer
- Built-in ownership transfer with history tracking

### Supply Chain Transparency
- Complete ownership history for each batch (up to 20 transfers)
- Immutable record of all transactions
- Real-time verification status queries

## Technical Specifications

| Specification | Value |
|--------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Token Standard | SIP-009 NFT (bean-batch) |
| Oracle Validity Period | 144 blocks (~24 hours) |
| Max Ownership History | 20 entries per batch |
| Max Certifications | 10 per batch |

### Supported Certifications

| Constant | Value | Description |
|----------|-------|-------------|
| `CERT-FAIR-TRADE` | u1 | Fair Trade certification |
| `CERT-ORGANIC` | u2 | Organic certification |
| `CERT-RAINFOREST` | u3 | Rainforest Alliance certification |
| `CERT-UTZ` | u4 | UTZ certification |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `ERR-NOT-AUTHORIZED` | Caller lacks required permissions |
| u101 | `ERR-BATCH-NOT-FOUND` | Specified batch does not exist |
| u102 | `ERR-BATCH-ALREADY-EXISTS` | Batch ID already in use |
| u103 | `ERR-INVALID-ORACLE` | Oracle is not authorized |
| u104 | `ERR-ORACLE-DATA-EXPIRED` | Verification data has expired |
| u105 | `ERR-INVALID-CERTIFICATION` | Invalid certification type |
| u106 | `ERR-BATCH-ALREADY-VERIFIED` | Batch already has verification |
| u107 | `ERR-TRANSFER-FAILED` | Ownership transfer failed |
| u108 | `ERR-INVALID-PRICE` | Price must be greater than zero |
| u109 | `ERR-NOT-FOR-SALE` | Batch is not listed for sale |
| u110 | `ERR-INSUFFICIENT-FUNDS` | Buyer has insufficient STX |
| u111 | `ERR-INVALID-ORIGIN` | Origin country cannot be empty |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/BeanProof.git
cd BeanProof
```

2. Install dependencies:
```bash
cd BeanProof_contract
npm install
```

3. Verify the installation:
```bash
clarinet check
```

### Running Tests

```bash
cd BeanProof_contract
npm test
```

Or using Clarinet directly:
```bash
clarinet test
```

## Usage Examples

### Registering a Coffee Batch

```clarity
(contract-call? .BeanProof register-batch
    "Colombia"                    ;; origin-country
    "Huila"                       ;; origin-region
    "Finca La Esperanza"          ;; farm-name
    "Geisha"                      ;; variety
    u500                          ;; weight-kg
    u1704067200                   ;; harvest-date (Unix timestamp)
)
;; Returns: (ok u1) - the batch ID
```

### Submitting Oracle Verification

```clarity
(contract-call? .BeanProof submit-verification
    u1                            ;; batch-id
    true                          ;; fair-trade-verified
    true                          ;; origin-verified
    (list u1 u2)                  ;; certifications (Fair Trade, Organic)
    u2500000                      ;; price-per-kg in micro-STX
    0x1234567890abcdef...         ;; verification-hash (32 bytes)
)
;; Returns: (ok true)
```

### Listing a Batch for Sale

```clarity
(contract-call? .BeanProof list-batch-for-sale
    u1                            ;; batch-id
    u1250000000                   ;; price in micro-STX (1250 STX)
)
;; Returns: (ok true)
```

### Purchasing a Listed Batch

```clarity
(contract-call? .BeanProof purchase-batch u1)
;; Returns: (ok true)
;; Transfers STX to seller and NFT to buyer
```

### Querying Batch Information

```clarity
;; Get full batch details
(contract-call? .BeanProof get-full-batch-details u1)

;; Check fair trade status
(contract-call? .BeanProof is-fair-trade-verified u1)

;; Get ownership history
(contract-call? .BeanProof get-batch-ownership-history u1)
```

## Contract Functions Documentation

### Public Functions

#### `register-batch`
Registers a new coffee bean batch and mints an NFT.

**Parameters:**
- `origin-country` (string-ascii 64): Country of origin
- `origin-region` (string-ascii 64): Region within the country
- `farm-name` (string-ascii 128): Name of the producing farm
- `variety` (string-ascii 64): Coffee variety (e.g., Arabica, Robusta)
- `weight-kg` (uint): Batch weight in kilograms
- `harvest-date` (uint): Harvest date as Unix timestamp

**Returns:** `(response uint uint)` - Batch ID on success

#### `submit-verification`
Allows authorized oracles to submit verification data for a batch.

**Parameters:**
- `batch-id` (uint): ID of the batch to verify
- `fair-trade-verified` (bool): Fair trade compliance status
- `origin-verified` (bool): Origin authenticity status
- `certifications` (list 10 uint): List of certification type IDs
- `price-per-kg` (uint): Verified price per kilogram in micro-STX
- `verification-hash` (buff 32): Hash of off-chain verification documents

**Returns:** `(response bool uint)`

#### `list-batch-for-sale`
Lists a batch for sale on the marketplace.

**Parameters:**
- `batch-id` (uint): ID of the batch to list
- `price` (uint): Sale price in micro-STX

**Returns:** `(response bool uint)`

#### `unlist-batch`
Removes a batch from sale listings.

**Parameters:**
- `batch-id` (uint): ID of the batch to unlist

**Returns:** `(response bool uint)`

#### `purchase-batch`
Purchases a listed batch, transferring STX and NFT ownership.

**Parameters:**
- `batch-id` (uint): ID of the batch to purchase

**Returns:** `(response bool uint)`

#### `transfer-batch`
Transfers batch ownership without a sale transaction.

**Parameters:**
- `batch-id` (uint): ID of the batch to transfer
- `recipient` (principal): Address of the new owner

**Returns:** `(response bool uint)`

### Admin Functions

#### `add-oracle`
Authorizes a principal to submit verification data. Owner only.

**Parameters:**
- `oracle` (principal): Address to authorize

#### `remove-oracle`
Revokes oracle authorization. Owner only.

**Parameters:**
- `oracle` (principal): Address to deauthorize

#### `set-min-fair-trade-price`
Updates the minimum price required for fair trade verification. Owner only.

**Parameters:**
- `new-price` (uint): New minimum price in micro-STX per kg

#### `transfer-ownership`
Transfers contract ownership to a new principal. Owner only.

**Parameters:**
- `new-owner` (principal): Address of the new contract owner

### Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-batch-metadata` | Get batch metadata | `(optional {...})` |
| `get-batch-verification` | Get verification data | `(optional {...})` |
| `get-batch-listing` | Get sale listing details | `(optional {...})` |
| `get-batch-ownership-history` | Get ownership history | `(optional (list...))` |
| `get-batch-owner` | Get current NFT owner | `(optional principal)` |
| `is-fair-trade-verified` | Check valid fair trade status | `bool` |
| `is-origin-verified` | Check valid origin status | `bool` |
| `get-batch-certifications` | Get certification list | `(optional (list...))` |
| `is-oracle-authorized` | Check oracle authorization | `bool` |
| `get-total-batches` | Get total registered batches | `uint` |
| `get-contract-owner` | Get contract owner address | `principal` |
| `get-min-fair-trade-price` | Get minimum fair trade price | `uint` |
| `get-full-batch-details` | Get complete batch information | `(optional {...})` |

## Deployment Guide

### Local Development (Clarinet Devnet)

1. Start the Clarinet console:
```bash
cd BeanProof_contract
clarinet console
```

2. Deploy contracts automatically in the console environment.

### Testnet Deployment

1. Configure your deployment in `settings/Devnet.toml` or create `Testnet.toml`:
```toml
[network]
name = "testnet"
deployment_fee_rate = 10

[accounts.deployer]
mnemonic = "your testnet mnemonic"
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Create `Mainnet.toml` configuration with your mainnet credentials.

2. Generate and review deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Apply deployment:
```bash
clarinet deployments apply --mainnet
```

## Security Notes

### Access Control
- Contract ownership is required for administrative functions (oracle management, price updates)
- Only batch owners can list, unlist, or transfer their batches
- Only authorized oracles can submit verification data

### Oracle Security
- Oracle data expires after 144 blocks (~24 hours) to ensure freshness
- Verification hashes provide integrity checks for off-chain data
- Multiple oracles can be authorized for redundancy

### Best Practices
- Always verify oracle authorization before trusting verification data
- Check verification validity using `is-fair-trade-verified` or `is-origin-verified` which include expiration checks
- Review ownership history for supply chain due diligence
- Maintain secure custody of deployer and oracle private keys

### Known Limitations
- Ownership history is limited to 20 entries per batch
- Oracle validity period is fixed at 144 blocks
- Verification data can be overwritten by any authorized oracle

## Project Structure

```
BeanProof/
├── README.md
├── BeanProof_contract/
│   ├── Clarinet.toml
│   ├── contracts/
│   │   └── BeanProof.clar
│   ├── tests/
│   ├── settings/
│   ├── package.json
│   ├── tsconfig.json
│   └── vitest.config.js
└── .gitignore
```

## License

This project is open source. See the LICENSE file for details.

## Contributing

Contributions are welcome. Please submit pull requests with clear descriptions of changes and ensure all tests pass before submission.
