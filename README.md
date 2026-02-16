# ProtocolCredit

A comprehensive smart contract for tracking financial protocol credibility on the Stacks blockchain. This contract maintains participant interaction history, liquidation events, and default patterns with dynamic risk scoring to assess creditworthiness and protocol engagement.

## Overview

ProtocolCredit provides a decentralized system for monitoring and evaluating participant behavior within financial protocols. The contract implements a dynamic risk scoring mechanism that adjusts based on interaction success rates, liquidation events, and default patterns, enabling protocols to make informed decisions about participant trustworthiness.

## Features

- **Participant Registration**: Onboard new participants with initial risk scores
- **Interaction Tracking**: Record and monitor all participant interactions with success/failure outcomes
- **Liquidation Event Management**: Track liquidation events with detailed metrics including recovery rates
- **Default Event Recording**: Monitor and manage participant defaults with resolution capabilities
- **Dynamic Risk Scoring**: Automatically calculate risk scores based on participant behavior
- **Risk Rating System**: Classify participants into five categories (EXCELLENT, GOOD, FAIR, POOR, CRITICAL)
- **Participant Status Management**: Activate/deactivate participants as needed
- **Protocol-Wide Statistics**: Track aggregate metrics across all participants
- **Access Control**: Owner-only functions for critical operations

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Risk Score Thresholds

- **EXCELLENT**: >= 900
- **GOOD**: >= 700
- **FAIR**: >= 500
- **POOR**: >= 300
- **CRITICAL**: < 300

### Risk Score Adjustments

- **Successful Interaction**: +5 points (max 1000)
- **Failed Interaction**: -10 points (min 0)
- **Liquidation Event**: -50 points
- **Default Event**: -100 points
- **Default Resolution**: +50 points

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed on your system
- Stacks wallet for contract deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ProtocolCredit
```

2. Navigate to the contract directory:
```bash
cd ProtocolCredit_contract
```

3. Verify the contract compiles successfully:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Registering a Participant

```clarity
;; Register yourself as a new participant
(contract-call? .ProtocolCredit register-participant)
;; Returns: (ok true)
;; Initial risk score: 800
```

### Recording an Interaction

```clarity
;; Record a successful interaction
(contract-call? .ProtocolCredit record-interaction
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    "loan-payment"
    u1000000
    true)
;; Returns: (ok u1) - interaction ID
```

### Recording a Liquidation Event

```clarity
;; Record a liquidation with collateral seizure
(contract-call? .ProtocolCredit record-liquidation
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u5000000
    u4000000)
;; Returns: (ok u1) - liquidation ID
;; Risk score decreased by 50 points
```

### Recording a Default Event

```clarity
;; Record a participant default
(contract-call? .ProtocolCredit record-default
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u2000000
    "missed-payment")
;; Returns: (ok u1) - default ID
;; Risk score decreased by 100 points
```

### Resolving a Default

```clarity
;; Mark a default as resolved
(contract-call? .ProtocolCredit resolve-default
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u1)
;; Returns: (ok true)
;; Risk score increased by 50 points
```

### Querying Participant Profile

```clarity
;; Get complete participant profile
(contract-call? .ProtocolCredit get-participant-profile
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
;; Returns profile with all metrics

;; Get risk score only
(contract-call? .ProtocolCredit get-risk-score
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
;; Returns: (ok u800)

;; Get risk rating
(contract-call? .ProtocolCredit get-risk-rating
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
;; Returns: (ok "GOOD")
```

### Querying Protocol Statistics

```clarity
;; Get aggregate protocol statistics
(contract-call? .ProtocolCredit get-protocol-stats)
;; Returns: {total-participants, total-liquidations, total-defaults, protocol-active}
```

## Contract Functions Documentation

### Public Functions

#### `register-participant`
Register a new participant in the protocol.
- **Parameters**: None (uses tx-sender)
- **Returns**: `(response bool uint)`
- **Access**: Anyone (when protocol is active)
- **Initial State**: risk-score: 800, is-active: true

#### `record-interaction`
Record an interaction for a participant.
- **Parameters**:
  - `participant` (principal): Participant address
  - `interaction-type` (string-ascii 50): Type of interaction
  - `amount` (uint): Transaction amount
  - `success` (bool): Whether interaction succeeded
- **Returns**: `(response uint uint)` - Interaction ID
- **Access**: Anyone (when protocol is active)
- **Effects**: Updates risk score (+5 for success, -10 for failure)

#### `record-liquidation`
Record a liquidation event for a participant.
- **Parameters**:
  - `participant` (principal): Participant address
  - `liquidated-amount` (uint): Amount liquidated
  - `collateral-seized` (uint): Collateral amount seized
- **Returns**: `(response uint uint)` - Liquidation ID
- **Access**: Anyone (when protocol is active)
- **Effects**: Decreases risk score by 50 points

#### `record-default`
Record a default event for a participant.
- **Parameters**:
  - `participant` (principal): Participant address
  - `default-amount` (uint): Amount defaulted
  - `default-type` (string-ascii 50): Type of default
- **Returns**: `(response uint uint)` - Default ID
- **Access**: Anyone (when protocol is active)
- **Effects**: Decreases risk score by 100 points

#### `resolve-default`
Mark a default event as resolved.
- **Parameters**:
  - `participant` (principal): Participant address
  - `default-id` (uint): Default event ID
- **Returns**: `(response bool uint)`
- **Access**: Anyone (when protocol is active)
- **Effects**: Increases risk score by 50 points

#### `deactivate-participant`
Deactivate a participant account.
- **Parameters**: `participant` (principal): Participant address
- **Returns**: `(response bool uint)`
- **Access**: Contract owner only

#### `reactivate-participant`
Reactivate a participant account.
- **Parameters**: `participant` (principal): Participant address
- **Returns**: `(response bool uint)`
- **Access**: Contract owner only

#### `toggle-protocol-status`
Enable or disable the protocol.
- **Parameters**: None
- **Returns**: `(response bool uint)` - New status
- **Access**: Contract owner only

### Read-Only Functions

#### `get-participant-profile`
Retrieve complete participant profile.
- **Parameters**: `participant` (principal)
- **Returns**: `(response (optional profile) uint)`

#### `get-risk-score`
Get participant's current risk score.
- **Parameters**: `participant` (principal)
- **Returns**: `(response uint uint)`

#### `get-risk-rating`
Get participant's risk rating as text.
- **Parameters**: `participant` (principal)
- **Returns**: `(response string-ascii uint)`
- **Possible Values**: "EXCELLENT", "GOOD", "FAIR", "POOR", "CRITICAL"

#### `get-interaction`
Retrieve specific interaction details.
- **Parameters**: `participant` (principal), `interaction-id` (uint)
- **Returns**: `(response (optional interaction) uint)`

#### `get-liquidation`
Retrieve specific liquidation event details.
- **Parameters**: `participant` (principal), `liquidation-id` (uint)
- **Returns**: `(response (optional liquidation) uint)`

#### `get-default`
Retrieve specific default event details.
- **Parameters**: `participant` (principal), `default-id` (uint)
- **Returns**: `(response (optional default) uint)`

#### `get-protocol-stats`
Get protocol-wide statistics.
- **Parameters**: None
- **Returns**: `(response stats uint)`

#### `get-interaction-count`
Get total interaction count for participant.
- **Parameters**: `participant` (principal)
- **Returns**: `(response uint uint)`

#### `get-liquidation-count`
Get total liquidation count for participant.
- **Parameters**: `participant` (principal)
- **Returns**: `(response uint uint)`

#### `get-default-count`
Get total default count for participant.
- **Parameters**: `participant` (principal)
- **Returns**: `(response uint uint)`

#### `is-participant-active`
Check if participant is active.
- **Parameters**: `participant` (principal)
- **Returns**: `(response bool uint)`

## Deployment Guide

### Devnet Deployment

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract ProtocolCredit.clar
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production configuration

2. Perform security audit before deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on Stacks Explorer

## Data Structures

### Participant Profile
```clarity
{
    risk-score: uint,              ;; Current risk score (0-1000)
    total-interactions: uint,       ;; Total number of interactions
    successful-interactions: uint,  ;; Count of successful interactions
    failed-interactions: uint,      ;; Count of failed interactions
    total-volume: uint,            ;; Cumulative transaction volume
    liquidation-count: uint,       ;; Number of liquidation events
    default-count: uint,           ;; Number of default events
    last-interaction-block: uint,  ;; Block height of last interaction
    registration-block: uint,      ;; Block height of registration
    is-active: bool               ;; Account active status
}
```

### Interaction History
```clarity
{
    interaction-type: (string-ascii 50),  ;; Type of interaction
    amount: uint,                         ;; Transaction amount
    success: bool,                        ;; Success status
    block-height: uint,                   ;; Block height
    timestamp: uint                       ;; Timestamp (block height)
}
```

### Liquidation Event
```clarity
{
    liquidated-amount: uint,     ;; Amount liquidated
    collateral-seized: uint,     ;; Collateral seized
    block-height: uint,          ;; Block height
    recovery-rate: uint          ;; Recovery rate (percentage * 100)
}
```

### Default Event
```clarity
{
    default-amount: uint,              ;; Amount defaulted
    default-type: (string-ascii 50),   ;; Type of default
    block-height: uint,                ;; Block height
    resolved: bool                     ;; Resolution status
}
```

## Error Codes

- `u100` - `err-owner-only`: Operation requires contract owner privileges
- `u101` - `err-not-found`: Participant or record not found
- `u102` - `err-already-exists`: Participant already registered
- `u103` - `err-invalid-amount`: Amount must be greater than zero
- `u104` - `err-unauthorized`: Unauthorized operation or inactive protocol/participant
- `u105` - `err-invalid-score`: Invalid risk score value

## Security Notes

### Access Control
- Contract owner has exclusive rights to activate/deactivate participants
- Contract owner can toggle protocol status
- All state-changing operations require active protocol status
- Participants must be active to record new events

### Risk Score Integrity
- Risk scores are bounded between 0 and 1000
- Score adjustments are deterministic and transparent
- Historical events cannot be modified, only resolved (for defaults)

### Best Practices
1. **Always verify participant registration** before recording events
2. **Monitor risk scores** regularly for participant assessment
3. **Implement access controls** in calling contracts to prevent unauthorized event recording
4. **Use appropriate interaction types** for categorizing different protocol operations
5. **Resolve defaults promptly** to maintain accurate participant profiles

### Known Limitations
- Interaction IDs are scoped per participant, not globally unique
- Risk scores cannot exceed 1000 or fall below 0
- Default events can only be resolved once
- Liquidation events cannot be reversed
- No built-in dispute resolution mechanism

### Audit Recommendations
- Conduct thorough testing of risk score calculation edge cases
- Verify access control enforcement across all public functions
- Test protocol status toggle impacts on ongoing operations
- Review interaction type validation requirements
- Assess recovery rate calculation accuracy for liquidation events

## Use Cases

1. **DeFi Lending Protocols**: Track borrower behavior and creditworthiness
2. **Collateralized Debt Positions**: Monitor CDP holder risk profiles
3. **Credit Scoring Systems**: Build decentralized credit histories
4. **Protocol Governance**: Weight voting power based on participation quality
5. **Risk Assessment Tools**: Provide data for protocol risk management
6. **Reputation Systems**: Create transparent reputation tracking

## Contributing

Contributions are welcome. Please ensure:
- All code follows Clarity best practices
- Functions include comprehensive documentation
- Tests cover edge cases and error conditions
- Security implications are considered and documented

## License

This project is provided as-is for educational and commercial use. Review the license file for specific terms.

## Support

For questions, issues, or feature requests, please open an issue in the repository or contact the maintainers.

## Version History

- **1.0.0** - Initial release with core functionality
  - Participant registration and management
  - Interaction tracking
  - Liquidation event recording
  - Default event management with resolution
  - Dynamic risk scoring system
  - Protocol-wide statistics
