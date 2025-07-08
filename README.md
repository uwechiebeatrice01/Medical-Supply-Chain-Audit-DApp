# 🏥 Medical Supply Chain Audit DApp

A blockchain-based solution for tracking medical supplies and vaccines throughout the supply chain to prevent fraud and ensure transparency.

## 📋 Overview

This smart contract enables complete traceability of medical products from manufacturing to end delivery, with built-in audit capabilities and role-based access control.

## ✨ Features

- 🏭 **Manufacturer Authorization**: Only authorized manufacturers can create product batches
- 📦 **Batch Tracking**: Complete lifecycle tracking of medical products
- 🚚 **Supply Chain Transfer**: Secure transfer between authorized participants
- 🔍 **Audit System**: Independent auditors can assess compliance
- 📊 **Temperature Monitoring**: Track storage conditions during transport
- 🔐 **Role-Based Access**: Different permissions for manufacturers, auditors, and participants

## 🚀 Getting Started

### Prerequisites

- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
clarinet new medical-supply-chain
cd medical-supply-chain
```

Copy the contract code into `contracts/Medical-Supply-Chain-Audit-DApp.clar`

## 📖 Usage

### 1. 👨‍💼 Contract Owner Functions

**Authorize Manufacturer:**
```clarity
(contract-call? .Medical-Supply-Chain-Audit-DApp authorize-manufacturer 'SP1MANUFACTURER "PharmaCorp Inc")
```

**Authorize Auditor:**
```clarity
(contract-call? .Medical-Supply-Chain-Audit-DApp authorize-auditor 'SP1AUDITOR "FDA Certified")
```

**Authorize Supply Chain Participant:**
```clarity
(contract-call? .Medical-Supply-Chain-Audit-DApp authorize-participant 'SP1DISTRIBUTOR "distributor" "MedDistrib LLC")
```

### 2. 🏭 Manufacturer Functions

**Create Product Batch:**
```clarity
(contract-call? .Medical-Supply-Chain-Audit-DApp create-batch "COVID-19 Vaccine" u1000 u1640995200 u1672531200)
```

**Update Batch Status:**
```clarity
(contract-call? .Medical-Supply-Chain-Audit-DApp update-batch-status u1 "quality-tested")
```

### 3. 🚚 Supply Chain Transfer

**Transfer Batch:**
```clarity
(contract-call? .Medical-Supply-Chain-Audit-DApp transfer-batch u1 'SP1DISTRIBUTOR "Cold Storage Facility A" -2 "Temperature maintained")
```

### 4. 🔍 Audit Functions

**Create Audit Report:**
```clarity
(contract-call? .Medical-Supply-Chain-Audit-DApp create-audit u1 u95 "All compliance requirements met. Minor packaging issues noted.")
```

### 5. 📊 Query Functions

**Get Batch Information:**
```clarity
(contract-call? .Medical-Supply-Chain-Audit-DApp get-batch u1)
```

**Get Batch History:**
```clarity
(contract-call? .Medical-Supply-Chain-Audit-DApp get-batch-history u1 u0)
```

**Get Audit Report:**
```clarity
(contract-call? .Medical-Supply-Chain-Audit-DApp get-audit u1)
```

## 🏗️ Contract Structure

### Data Maps

- **batches**: Core product batch information
- **batch-history**: Transfer history with environmental data
- **audits**: Compliance audit reports
- **authorized-manufacturers**: Approved manufacturers
- **authorized-auditors**: Certified auditors
- **supply-chain-participants**: Authorized distributors, pharmacies, etc.

### Key Functions

| Function | Description | Access |
|----------|-------------|---------|
| `create-batch` | Create new product batch | Authorized Manufacturers |
| `transfer-batch` | Transfer batch ownership | Current Holder |
| `create-audit` | Generate compliance audit | Authorized Auditors |
| `authorize-*` | Manage permissions | Contract Owner |

## 🔒 Security Features

- Role-based access control
- Ownership verification for transfers
- Authorization checks for all critical functions
- Immutable audit trail

## 🧪 Testing

Run the test suite:

```bash
clarinet test
```

Check contract syntax:

```bash
clarinet check
```

## 📈 Use Cases

- 💊 Pharmaceutical supply chain tracking
- 💉 Vaccine distribution monitoring
- 🏥 Medical device traceability
- 🔬 Clinical trial supply management
- 📋 Regulatory compliance reporting

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## 📄 License

This project is licensed under the MIT License.

## 🆘 Support

For support and questions, please open an issue in the repository.

---

Built with ❤️ using Clarity and Stacks blockchain
```

**Git Commit Message:**
```
feat: implement medical supply chain audit DApp with batch tracking and compliance system
```

**GitHub Pull Request Title:**
```
🏥 Add Medical Supply Chain Audit DApp with Complete Traceability System
```

**GitHub Pull Request Description:**
```
## 📋 Summary
This PR introduces a comprehensive medical supply chain audit DApp that enables end-to-end tracking of medical products and vaccines to prevent fraud and ensure transparency.

## ✨ Features Added
- **Batch Creation & Tracking**: Manufacturers can create
