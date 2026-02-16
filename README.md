# VerdictProtocol

Adjudication infrastructure contract enabling transparent panel assembly, determination recording, and immutable legal proceeding documentation on-chain.

## Overview

VerdictProtocol is a Clarity smart contract built for the Stacks blockchain that provides decentralized infrastructure for legal adjudication processes. The contract enables transparent case management, panel assembly, voting mechanisms, and immutable documentation storage for legal proceedings.

## Features

- **Case Management**: Create and manage legal cases with complete lifecycle tracking
- **Panel Assembly**: Configure adjudication panels with customizable size requirements (3-9 members)
- **Transparent Voting**: Panel members submit votes with decisions and reasoning
- **Immutable Documentation**: Upload and permanently store case-related documents on-chain
- **Status Workflow**: Structured case progression through pending, active, deliberation, and closed states
- **Access Control**: Role-based permissions for case initiators, panel members, and contract owner
- **Audit Trail**: Complete blockchain-based record of all case activities and timestamps

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Minimum Panel Size**: 3 members (configurable)
- **Maximum Panel Size**: 9 members (configurable)
- **Maximum Title Length**: 256 characters (ASCII)
- **Maximum Description Length**: 1024 characters (UTF-8)
- **Maximum Verdict Length**: 2048 characters (UTF-8)

## Architecture

### Data Structures

**Cases**
- Case ID (unique identifier)
- Title and description
- Initiator address
- Associated panel ID
- Status (pending/active/deliberation/closed)
- Creation and closure timestamps
- Final verdict

**Panels**
- Panel ID (unique identifier)
- Associated case ID
- Current size and required votes
- Creation timestamp
- Completion status

**Panel Members**
- Panel membership records
- Join timestamp
- Active status

**Votes**
- Vote decisions with reasoning
- Voter identity and timestamp
- Immutable record per case

**Documents**
- Document hash (32-byte buffer)
- Document type and description
- Uploader identity
- Upload timestamp

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- Node.js (v16 or higher)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/VerdictProtocol.git
cd VerdictProtocol
```

2. Navigate to the contract directory:
```bash
cd VerdictProtocol_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
clarinet test
```

5. Check the contract:
```bash
clarinet check
```

## Usage Examples

### Creating a Case

```clarity
(contract-call? .VerdictProtocol create-case
  "Case Title"
  u"Detailed description of the legal matter")
```

Returns: `(ok case-id)`

### Adding Panelists

```clarity
(contract-call? .VerdictProtocol add-panelist
  u1
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Only the case initiator or contract owner can add panelists to pending cases.

### Activating a Case

```clarity
(contract-call? .VerdictProtocol activate-case u1)
```

Requires the panel to have the minimum number of members (default: 3).

### Submitting a Vote

```clarity
(contract-call? .VerdictProtocol submit-vote
  u1
  u"Favorable decision"
  u"Detailed reasoning for the decision...")
```

Only panel members can vote on active or deliberation cases.

### Uploading Documents

```clarity
(contract-call? .VerdictProtocol upload-document
  u1
  0x1234567890abcdef...
  "evidence-photo"
  u"Description of the document")
```

Documents can be uploaded by the case initiator, panel members, or contract owner.

### Closing a Case

```clarity
(contract-call? .VerdictProtocol close-case
  u1
  u"Final verdict with complete determination...")
```

Only available when case is in deliberation status.

## Contract Functions Documentation

### Public Functions

#### `create-case`
Creates a new legal case with an associated adjudication panel.

**Parameters:**
- `title` (string-ascii 256): Case title
- `description` (string-utf8 1024): Case description

**Returns:** `(ok case-id)` or error code

**Access:** Any principal

---

#### `add-panelist`
Adds a member to the case's adjudication panel.

**Parameters:**
- `case-id` (uint): Target case identifier
- `panelist` (principal): Address of the panelist to add

**Returns:** `(ok true)` or error code

**Access:** Case initiator or contract owner

**Requirements:**
- Case must be in pending status
- Panel must not exceed maximum size
- Panelist cannot already be a member

---

#### `activate-case`
Transitions a case from pending to active status.

**Parameters:**
- `case-id` (uint): Case identifier

**Returns:** `(ok true)` or error code

**Access:** Case initiator or contract owner

**Requirements:**
- Case must be in pending status
- Panel must have minimum required members

---

#### `submit-vote`
Records a panel member's vote and reasoning.

**Parameters:**
- `case-id` (uint): Case identifier
- `decision` (string-utf8 512): Vote decision
- `reasoning` (string-utf8 2048): Detailed reasoning

**Returns:** `(ok true)` or error code

**Access:** Panel members only

**Requirements:**
- Case must be active or in deliberation
- Voter must be a panel member
- Cannot vote twice on the same case

---

#### `close-case`
Closes a case with a final verdict.

**Parameters:**
- `case-id` (uint): Case identifier
- `verdict` (string-utf8 2048): Final determination

**Returns:** `(ok true)` or error code

**Access:** Case initiator or contract owner

**Requirements:**
- Case must be in deliberation status

---

#### `upload-document`
Uploads an immutable document hash associated with a case.

**Parameters:**
- `case-id` (uint): Case identifier
- `doc-hash` (buff 32): Document hash
- `doc-type` (string-ascii 64): Document type
- `description` (string-utf8 512): Document description

**Returns:** `(ok doc-index)` or error code

**Access:** Case initiator, panel members, or contract owner

**Requirements:**
- Case must not be closed

---

#### `set-min-panel-size`
Updates the minimum panel size requirement.

**Parameters:**
- `new-size` (uint): New minimum size

**Returns:** `(ok true)` or error code

**Access:** Contract owner only

---

#### `set-max-panel-size`
Updates the maximum panel size limit.

**Parameters:**
- `new-size` (uint): New maximum size

**Returns:** `(ok true)` or error code

**Access:** Contract owner only

---

### Read-Only Functions

#### `get-case`
Retrieves case information.

**Parameters:** `case-id` (uint)

**Returns:** `(ok (optional case-data))`

---

#### `get-panel`
Retrieves panel information.

**Parameters:** `panel-id` (uint)

**Returns:** `(ok (optional panel-data))`

---

#### `is-panel-member`
Checks if an address is a panel member.

**Parameters:**
- `panel-id` (uint)
- `member` (principal)

**Returns:** `(ok bool)`

---

#### `get-vote`
Retrieves vote information for a specific voter.

**Parameters:**
- `case-id` (uint)
- `voter` (principal)

**Returns:** `(ok (optional vote-data))`

---

#### `get-document`
Retrieves document information.

**Parameters:**
- `case-id` (uint)
- `doc-index` (uint)

**Returns:** `(ok (optional document-data))`

---

#### `get-document-count`
Gets the total number of documents for a case.

**Parameters:** `case-id` (uint)

**Returns:** `(ok uint)`

---

#### `get-case-nonce`
Returns the current case counter.

**Returns:** `(ok uint)`

---

#### `get-panel-config`
Returns panel size configuration.

**Returns:** `(ok {min-size: uint, max-size: uint})`

---

## Case Status Workflow

```
PENDING (1)
    |
    | activate-case (when panel is complete)
    v
ACTIVE (2)
    |
    | submit-vote (first vote triggers transition)
    v
DELIBERATION (3)
    |
    | close-case (with final verdict)
    v
CLOSED (4)
```

## Error Codes

- `u100` - Owner-only operation
- `u101` - Resource not found
- `u102` - Unauthorized access
- `u103` - Resource already exists
- `u104` - Invalid status for operation
- `u105` - Panel not complete
- `u106` - Invalid panelist
- `u107` - Already voted
- `u108` - Case closed

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract in the console:
```clarity
(contract-call? .VerdictProtocol get-panel-config)
```

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review and audit the contract thoroughly

2. Configure mainnet deployment:
```bash
clarinet deployments generate --mainnet
```

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Verify the contract on the Stacks Explorer

## Security Notes

### Access Control
- The contract owner has elevated privileges for administrative functions
- Case initiators control panel assembly and case lifecycle
- Panel members have exclusive voting rights
- All access checks are enforced at the contract level

### Immutability
- Once created, case and vote records cannot be modified
- Documents are stored as hashes, ensuring content integrity
- All timestamps use block height for tamper-proof chronology

### Data Validation
- String lengths are bounded to prevent DOS attacks
- Panel size is constrained to reasonable limits (3-9 members)
- Status transitions follow strict validation rules
- Duplicate prevention on votes and panel membership

### Best Practices
- Always verify panel membership before submitting votes
- Store actual documents off-chain; only hashes are stored on-chain
- Use secure key management for contract owner operations
- Monitor case status before attempting state transitions
- Consider gas costs for large document descriptions

### Limitations
- No mechanism to remove panelists once added
- Cannot reopen closed cases
- No vote modification or retraction capability
- Panel size cannot be changed after case creation
- Document hashes cannot be deleted

## Testing

Run the test suite:
```bash
clarinet test
```

The test suite covers:
- Case creation and lifecycle
- Panel assembly and membership
- Vote submission and validation
- Document upload and retrieval
- Access control enforcement
- Error handling

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the MIT License.

## Support

For issues, questions, or contributions, please open an issue on the GitHub repository.

## Acknowledgments

Built with Clarity for the Stacks blockchain, enabling transparent and immutable legal adjudication infrastructure.
