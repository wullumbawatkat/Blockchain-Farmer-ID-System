# 🌾 Blockchain Farmer ID System

A decentralized identity and subsidy management system for farmers built on the Stacks blockchain using Clarity smart contracts.

## 📋 Overview

The Farmer ID System provides a transparent and secure way to:
- 🆔 Register and verify farmer identities
- 💰 Manage agricultural subsidies and programs  
- ✅ Authenticate farmers for government benefits
- 📊 Track subsidy distribution and claims

## 🚀 Features

- **Farmer Registration**: Farmers can register with their details including name, location, farm size, and crop type
- **Identity Verification**: Authorized verifiers can verify farmer identities
- **Subsidy Management**: Create and manage subsidy programs
- **Claim System**: Verified farmers can claim eligible subsidies
- **Access Control**: Role-based permissions for verifiers and administrators

## 📖 Usage Instructions

### For Farmers 👨‍🌾

#### Register as a Farmer
```clarity
(contract-call? .farmer-id register-farmer "John Doe" "Iowa, USA" u100 "Corn")
```

#### Check Your Registration Status
```clarity
(contract-call? .farmer-id get-farmer-by-wallet tx-sender)
```

#### Claim a Subsidy (after verification)
```clarity
(contract-call? .farmer-id claim-subsidy u1)
```

### For Administrators 👔

#### Add Authorized Verifier
```clarity
(contract-call? .farmer-id add-authorized-verifier 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Create New Subsidy Program
```clarity
(contract-call? .farmer-id create-subsidy "Drought Relief 2024" "Emergency support for drought-affected farmers" u5000 "Verified farmers in drought zones")
```

#### Deactivate Subsidy
```clarity
(contract-call? .farmer-id deactivate-subsidy u1)
```

### For Verifiers ✅

#### Verify a Farmer
```clarity
(contract-call? .farmer-id verify-farmer u1)
```

#### Update Farmer Status
```clarity
(contract-call? .farmer-id update-farmer-status u1 "active")
```

## 🔍 Read-Only Functions

### Get Farmer Information
```clarity
(contract-call? .farmer-id get-farmer u1)
```

### Check Subsidy Details
```clarity
(contract-call? .farmer-id get-subsidy u1)
```

### Verify Farmer Status
```clarity
(contract-call? .farmer-id is-farmer-verified u1)
```

### Check Subsidy Claims
```clarity
(contract-call? .farmer-id has-claimed-subsidy u1 u1)
```

### Get Statistics
```clarity
(contract-call? .farmer-id get-total-subsidies-distributed)
```

## 🏗️ Contract Structure

### Data Maps
- **farmers**: Stores farmer registration details and verification status
- **farmer-wallet-to-id**: Maps wallet addresses to farmer IDs
- **subsidies**: Contains subsidy program information
- **subsidy-claims**: Tracks which farmers have claimed which subsidies
- **authorized-verifiers**: Manages verifier permissions

### Key Features
- ✨ Unique farmer ID generation
- 🔐 Role-based access control
- 📝 Comprehensive farmer profiles
- 💸 Subsidy claim tracking
- 🛡️ Verification system

## 🚦 Getting Started

1. Deploy the contract to Stacks blockchain
2. Set up authorized verifiers using `add-authorized-verifier`
3. Create subsidy programs using `create-subsidy`
4. Farmers can register using `register-farmer`
5. Verifiers approve farmers using `verify-farmer`
6. Verified farmers can claim subsidies using `claim-subsidy`

## 🔒 Security Features

- Contract owner controls for critical functions
- Authorized verifier system
- Duplicate registration prevention
- Claim validation and tracking
- Status-based access control

## 📊 Error Codes

- `u100`: Unauthorized access
- `u101`: Farmer not found
- `u102`: Farmer already exists
- `u103`: Invalid status
- `u104`: Subsidy not found
- `u105`: Insufficient funds
- `u106`: Already claimed

---

Built with ❤️ for the farming community using Stacks blockchain technology 🌱
```

**Git Commit Message:**
```
feat: implement blockchain farmer ID system with subsidy management
```

**GitHub Pull Request Title:**
```
🌾 Add Blockchain Farmer ID System MVP
```

**GitHub Pull Request Description:**
```
## Summary
Added a complete Minimum Viable Product for a Blockchain Farmer ID System that enables farmer registration, identity verification, and subsidy management on the Stacks blockchain.

## What's Added
- **Smart Contract**: Complete Clarity contract with farmer registration, verification, and subsidy claiming functionality
- **Farmer Management**: Registration system with profile data (name, location, farm size, crop type)
- **Verification System**: Role-based verification by authorized personnel
- **Subsidy Programs**: Create, manage, and distribute agricultural subsidies
- **Access Control**: Multi-tier permission system for farmers, verifiers, and administrators
- **Comprehensive Documentation**: Detailed README with usage examples and API reference

## Key Features
✅ Farmer identity registration and verification
✅ Subsidy program creation and management  
✅ Claim tracking and duplicate prevention
✅ Role-based access control
✅ Complete error handling
✅ Read-only query functions

## Technical Details
- 150+ lines of production-ready Clarity code
- 8 public functions for core operations
- 8 read-only functions for data queries
- 5 data maps for efficient storage
- Comprehensive error handling with custom error codes

Ready for deployment and testing on Stacks blockchain.
