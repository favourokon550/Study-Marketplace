# Educational Content Marketplace

A decentralized smart contract platform built on Stacks blockchain that enables educators to publish and monetize digital learning materials while providing students with secure, time-bound access to educational content.

## Overview

This smart contract facilitates a trustless marketplace where educators can list educational materials, set pricing, and receive automatic payments, while students can purchase access to content with blockchain-enforced time limitations. The platform implements an automated commission system for sustainable operation.

## Key Features

- **Decentralized Publishing**: Educators can publish educational materials with custom pricing
- **Time-Bound Access**: Purchased content comes with configurable access duration (90,000 blocks by default)
- **Automated Payment Distribution**: Instant payment splitting between educators and platform
- **Access Extension**: Students can extend access to previously purchased materials
- **Content Management**: Educators can update or disable their published materials
- **Platform Administration**: Configurable commission rates and fee withdrawal system

## Technical Specifications

### Constants

- **Maximum Items Per Educator**: 100 materials per educator
- **Access Duration**: 90,000 blocks (approximately 6 months)
- **Maximum Commission Rate**: 25% (2500 basis points)
- **Default Commission**: 2.5% (250 basis points)

### Error Codes

- `ERR-UNAUTHORIZED-ACCESS (u100)`: Unauthorized operation attempt
- `ERR-RESOURCE-NOT-FOUND (u101)`: Material or record not found
- `ERR-DUPLICATE-ENTRY (u102)`: Entry already exists
- `ERR-PERMISSION-DENIED (u103)`: Insufficient permissions
- `ERR-INSUFFICIENT-FUNDS (u104)`: Insufficient balance for transaction
- `ERR-INVALID-PRICE (u105)`: Invalid price configuration
- `ERR-CONTENT-UNAVAILABLE (u106)`: Content is disabled or unavailable
- `ERR-INVALID-INPUT (u107)`: Invalid input parameters

## Core Functions

### For Educators

#### publish-educational-material
```clarity
(publish-educational-material 
  (title (string-ascii 100))
  (description (string-utf8 500))
  (price uint)
  (category (string-ascii 50)))
```
Publishes new educational material to the marketplace. Returns the material ID upon success.

**Validations**:
- Title: 1-100 characters
- Description: 1-500 characters
- Category: 1-50 characters
- Price: Must be greater than 0

#### modify-material-details
```clarity
(modify-material-details
  (material-id uint)
  (updated-title (string-ascii 100))
  (updated-description (string-utf8 500))
  (updated-price uint)
  (updated-category (string-ascii 50)))
```
Updates existing material details. Only the material owner can perform this operation.

#### disable-material
```clarity
(disable-material (material-id uint))
```
Removes material from active marketplace. Can be executed by the material owner or contract administrator.

### For Students

#### purchase-material
```clarity
(purchase-material (material-id uint))
```
Purchases access to educational material with automatic payment distribution.

**Process**:
1. Validates material availability
2. Calculates platform commission
3. Transfers payment to educator (price minus commission)
4. Transfers commission to platform administrator
5. Grants time-bound access to purchaser
6. Records purchase in student's collection

#### extend-material-access
```clarity
(extend-material-access (material-id uint))
```
Extends access period for previously purchased material by an additional 90,000 blocks.

### Read-Only Functions

#### get-material-details
```clarity
(get-material-details (material-id uint))
```
Returns complete information about a specific material including title, description, price, category, publication block, and availability status.

#### get-educator-materials
```clarity
(get-educator-materials (educator-principal principal))
```
Returns list of all material IDs published by a specific educator.

#### get-learner-collection
```clarity
(get-learner-collection (learner-principal principal))
```
Returns list of all material IDs purchased by a specific student.

#### has-valid-access
```clarity
(has-valid-access (learner-principal principal) (material-id uint))
```
Checks if a student's access to specific material is currently valid based on expiration block height.

#### get-access-record
```clarity
(get-access-record (learner-principal principal) (material-id uint))
```
Returns purchase and expiration details for a specific student-material combination.

#### is-material-available
```clarity
(is-material-available (material-id uint))
```
Checks if material is currently available for purchase.

### Administrative Functions

#### update-commission-rate
```clarity
(update-commission-rate (new-rate uint))
```
Updates platform commission rate. Only callable by contract administrator. Maximum rate is 25% (2500 basis points).

#### withdraw-platform-balance
```clarity
(withdraw-platform-balance (amount-to-withdraw uint))
```
Withdraws accumulated platform fees. Only callable by contract administrator.

## Data Structures

### educational-materials-registry
Stores complete material information including educator, pricing, metadata, and availability status.

### educator-materials-mapping
Maps educators to their published materials for quick lookup.

### learner-purchase-registry
Records purchase transactions and access expiration times.

### learner-materials-collection
Maps students to their purchased materials collection.

## Usage Examples

### Publishing Content
```clarity
(contract-call? .marketplace publish-educational-material
  "Introduction to Blockchain"
  "Comprehensive guide covering blockchain fundamentals and practical applications"
  u1000000
  "Technology")
```

### Purchasing Content
```clarity
(contract-call? .marketplace purchase-material u1)
```

### Checking Access
```clarity
(contract-call? .marketplace has-valid-access 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)
```

## Security Considerations

- All price validations prevent zero or negative pricing
- Access control ensures only authorized parties can modify content
- Payment transfers include error handling for insufficient funds
- Commission calculations use basis points to prevent rounding errors
- Time-bound access prevents indefinite content access without payment

## Development and Deployment

The contract is written in Clarity, the smart contract language for the Stacks blockchain. Deploy using Clarinet or other Stacks development tools.

### Prerequisites
- Stacks wallet with STX tokens
- Clarity development environment (Clarinet recommended)