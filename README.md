# CorpInvoice

Enterprise-grade invoicing solution with multi-signature approvals, compliance tracking, and ERP integration hooks built on Stacks blockchain using Clarity smart contracts.

## Overview

CorpInvoice is a blockchain-based invoice management system designed for enterprises that require robust approval workflows, compliance tracking, and seamless ERP integration. The system ensures transparency, immutability, and auditability of all invoice operations through smart contract technology.

## Features

- **Multi-Signature Approval System**: Configurable number of required approvals before invoice execution
- **Role-Based Access Control**: Authorized approver management for organizational hierarchy
- **Invoice Lifecycle Management**: Complete workflow from creation to payment with status tracking
- **Compliance Tracking**: Built-in compliance flags and audit logging capabilities
- **ERP Integration Hooks**: Event-based system for external ERP synchronization
- **Immutable Audit Trail**: All transactions permanently recorded on the blockchain
- **Flexible Due Date Management**: Time-based invoice expiration controls
- **External Reference Support**: Link invoices to external systems via reference IDs

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity (Version 3)
- **Contract Name**: CorpInvoice

### Invoice Statuses
- `STATUS_PENDING (1)`: Invoice created and awaiting approval
- `STATUS_APPROVED (2)`: Invoice approved by required number of approvers
- `STATUS_REJECTED (3)`: Invoice rejected by an approver
- `STATUS_PAID (4)`: Invoice marked as paid
- `STATUS_CANCELLED (5)`: Invoice cancelled by issuer

### Compliance Flags
- `COMPLIANCE_TAX_VERIFIED (1)`: Tax verification completed
- `COMPLIANCE_ANTI_FRAUD (2)`: Anti-fraud checks passed
- `COMPLIANCE_AUDIT_READY (4)`: Ready for audit review

### Error Codes
- `ERR_UNAUTHORIZED (100)`: Caller lacks required permissions
- `ERR_INVOICE_NOT_FOUND (101)`: Invoice ID does not exist
- `ERR_ALREADY_APPROVED (102)`: Approver already approved this invoice
- `ERR_ALREADY_REJECTED (103)`: Approver already rejected this invoice
- `ERR_ALREADY_PAID (104)`: Invoice already marked as paid
- `ERR_INSUFFICIENT_APPROVALS (105)`: Not enough approvals to proceed
- `ERR_INVALID_AMOUNT (106)`: Invoice amount must be greater than zero
- `ERR_INVOICE_EXPIRED (107)`: Invoice due date has passed
- `ERR_APPROVER_NOT_FOUND (108)`: Approver does not exist
- `ERR_ALREADY_APPROVER (109)`: Principal is already an authorized approver
- `ERR_COMPLIANCE_FAILED (110)`: Compliance check failed
- `ERR_INVALID_STATUS (111)`: Operation not valid for current invoice status

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CorpInvoice
```

2. Install dependencies:
```bash
cd CorpInvoice_contract
npm install
```

3. Run tests:
```bash
clarinet test
```

4. Start local development environment:
```bash
clarinet console
```

## Usage Examples

### Administrative Functions

#### Add an Approver
```clarity
(contract-call? .CorpInvoice add-approver 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Remove an Approver
```clarity
(contract-call? .CorpInvoice remove-approver 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Set Required Approvals
```clarity
(contract-call? .CorpInvoice set-required-approvals u3)
```

#### Toggle ERP Webhook
```clarity
(contract-call? .CorpInvoice toggle-erp-webhook)
```

### Invoice Management

#### Create an Invoice
```clarity
(contract-call? .CorpInvoice create-invoice
    'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC  ;; recipient
    u100000                                       ;; amount in micro-units
    "Consulting services Q1 2024"                 ;; description
    u52560                                        ;; due-date (block height)
    "INV-2024-001"                                ;; external-ref
)
```

#### Approve an Invoice
```clarity
(contract-call? .CorpInvoice approve-invoice u1)
```

#### Reject an Invoice
```clarity
(contract-call? .CorpInvoice reject-invoice u1)
```

#### Mark Invoice as Paid
```clarity
(contract-call? .CorpInvoice mark-as-paid u1)
```

#### Cancel an Invoice
```clarity
(contract-call? .CorpInvoice cancel-invoice u1)
```

### Compliance Functions

#### Add Compliance Flag
```clarity
(contract-call? .CorpInvoice add-compliance-flag u1 COMPLIANCE_TAX_VERIFIED)
```

#### Log Compliance Check
```clarity
(contract-call? .CorpInvoice log-compliance-check
    u1                              ;; invoice-id
    "tax-verification"              ;; check-type
    true                            ;; result
)
```

### Read-Only Functions

#### Get Invoice Details
```clarity
(contract-call? .CorpInvoice get-invoice u1)
```

#### Get Invoice Status
```clarity
(contract-call? .CorpInvoice get-invoice-status u1)
```

#### Check Approval Status
```clarity
(contract-call? .CorpInvoice get-approval-status u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Check if Address is Approver
```clarity
(contract-call? .CorpInvoice is-approver 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Get Required Approvals Count
```clarity
(contract-call? .CorpInvoice get-required-approvals)
```

#### Get Compliance Log Entry
```clarity
(contract-call? .CorpInvoice get-compliance-log u1 u1)
```

#### Get ERP Event
```clarity
(contract-call? .CorpInvoice get-erp-event u1)
```

#### Get Current Invoice Nonce
```clarity
(contract-call? .CorpInvoice get-current-invoice-nonce)
```

## Contract Functions Documentation

### Administrative Functions

| Function | Parameters | Returns | Description |
|----------|-----------|---------|-------------|
| `add-approver` | `approver: principal` | `(response bool uint)` | Adds a new authorized approver (owner only) |
| `remove-approver` | `approver: principal` | `(response bool uint)` | Removes an authorized approver (owner only) |
| `set-required-approvals` | `count: uint` | `(response bool uint)` | Sets the number of required approvals (owner only) |
| `toggle-erp-webhook` | None | `(response bool uint)` | Toggles ERP webhook integration on/off (owner only) |

### Invoice Management Functions

| Function | Parameters | Returns | Description |
|----------|-----------|---------|-------------|
| `create-invoice` | `recipient: principal`<br>`amount: uint`<br>`description: string-ascii`<br>`due-date: uint`<br>`external-ref: string-ascii` | `(response uint uint)` | Creates a new invoice and returns invoice ID |
| `approve-invoice` | `invoice-id: uint` | `(response bool uint)` | Approves an invoice (authorized approvers only) |
| `reject-invoice` | `invoice-id: uint` | `(response bool uint)` | Rejects an invoice (authorized approvers only) |
| `mark-as-paid` | `invoice-id: uint` | `(response bool uint)` | Marks invoice as paid (issuer or owner only) |
| `cancel-invoice` | `invoice-id: uint` | `(response bool uint)` | Cancels a pending invoice (issuer only) |

### Compliance Functions

| Function | Parameters | Returns | Description |
|----------|-----------|---------|-------------|
| `add-compliance-flag` | `invoice-id: uint`<br>`flag: uint` | `(response bool uint)` | Adds compliance flag to invoice (authorized approvers only) |
| `log-compliance-check` | `invoice-id: uint`<br>`check-type: string-ascii`<br>`result: bool` | `(response uint uint)` | Logs compliance check and returns log index |

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|-----------|---------|-------------|
| `get-invoice` | `invoice-id: uint` | Invoice data or none | Retrieves complete invoice information |
| `get-invoice-status` | `invoice-id: uint` | `(response uint uint)` | Returns current invoice status |
| `get-approval-status` | `invoice-id: uint`<br>`approver: principal` | Approval data or none | Gets approval status for specific approver |
| `is-approver` | `address: principal` | `(response bool uint)` | Checks if address is authorized approver |
| `get-required-approvals` | None | `(response uint uint)` | Returns number of required approvals |
| `get-compliance-log` | `invoice-id: uint`<br>`log-index: uint` | Log entry or none | Retrieves compliance log entry |
| `get-erp-event` | `event-id: uint` | Event data or none | Retrieves ERP event information |
| `get-current-invoice-nonce` | None | `(response uint uint)` | Returns current invoice counter |

## Deployment Guide

### Local Deployment (Devnet)

1. Configure Devnet settings:
```bash
cd CorpInvoice_contract
clarinet integrate
```

2. Deploy contract:
```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Update `settings/Testnet.toml` with your configuration

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet contracts check
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure thorough testing on testnet

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract on Stacks Explorer: https://explorer.stacks.co

## Security Considerations

### Access Control
- Only the contract owner can add/remove approvers and configure system settings
- Only authorized approvers can approve/reject invoices and manage compliance
- Invoice issuers can cancel their own pending invoices
- Invoice issuers and contract owner can mark invoices as paid

### Best Practices
- Always validate invoice amounts are greater than zero
- Set appropriate due dates to prevent expired invoices
- Maintain a minimum of 2 required approvals for financial controls
- Regularly audit compliance logs for suspicious activity
- Use external reference IDs to correlate with internal ERP systems
- Enable ERP webhooks only when integration is properly configured

### Data Immutability
- All invoice data is permanently stored on the blockchain
- Approvals and rejections cannot be reversed once recorded
- Compliance logs provide tamper-proof audit trails
- ERP events create verifiable integration points

### Limitations
- Maximum description length: 256 ASCII characters
- Maximum external reference length: 128 ASCII characters
- Maximum compliance check type length: 64 ASCII characters
- Invoice amounts must be specified in micro-units (consider decimals)
- Due dates are based on Stacks block height, not timestamps

## Integration with ERP Systems

### Event-Based Architecture
The contract emits ERP events when webhook integration is enabled:

- `INVOICE_CREATED`: New invoice created
- `INVOICE_APPROVED`: Invoice received sufficient approvals
- `INVOICE_REJECTED`: Invoice rejected by approver
- `INVOICE_PAID`: Invoice marked as paid
- `INVOICE_CANCELLED`: Invoice cancelled by issuer

### Event Structure
Each ERP event contains:
- `invoice-id`: Reference to the invoice
- `event-type`: Type of event
- `timestamp`: Block height when event occurred
- `data-hash`: SHA256 hash of event data for verification

### Integration Steps
1. Enable ERP webhooks via `toggle-erp-webhook`
2. Monitor ERP events using `get-erp-event`
3. Correlate events with external systems using `external-ref` field
4. Implement off-chain listeners to process events in real-time

## Development

### Project Structure
```
CorpInvoice/
├── CorpInvoice_contract/
│   ├── contracts/
│   │   └── CorpInvoice.clar      # Main contract file
│   ├── settings/
│   │   ├── Devnet.toml           # Devnet configuration
│   │   ├── Testnet.toml          # Testnet configuration
│   │   └── Mainnet.toml          # Mainnet configuration
│   ├── Clarinet.toml             # Project configuration
│   └── package.json              # Node.js dependencies
└── README.md                      # This file
```

### Testing
Comprehensive testing should cover:
- Invoice lifecycle workflows
- Multi-signature approval scenarios
- Access control enforcement
- Compliance tracking functionality
- ERP event emission
- Edge cases and error conditions

### Contributing
Contributions are welcome. Please ensure:
- All tests pass before submitting
- Code follows Clarity best practices
- Documentation is updated accordingly
- Security considerations are addressed

## License

Copyright 2024. All rights reserved.

## Support

For issues, questions, or contributions, please contact the development team or open an issue in the project repository.
