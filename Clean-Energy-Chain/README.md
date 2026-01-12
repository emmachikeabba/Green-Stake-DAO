# Green Energy Cooperative DAO Smart Contract

## Overview

The Green Energy Cooperative DAO is a decentralized platform built on the Stacks blockchain that enables community members to collectively invest in renewable energy projects. Through tokenized fractional ownership, shareholders can participate in solar, wind, hydro, and biomass facilities while receiving automated revenue distributions and engaging in democratic governance.

## Key Features

- **Fractional Ownership**: Purchase shares in renewable energy projects with transparent pricing
- **Automated Revenue Distribution**: Receive proportional earnings from energy production
- **Democratic Governance**: Vote on operational decisions, maintenance, and capital allocation
- **Multi-Energy Support**: Invest across solar, wind, hydro, and biomass projects
- **Performance Tracking**: Monitor energy output, efficiency, and environmental impact
- **Geographic Transparency**: Projects include location coordinates for verification

## Contract Constants

- **Minimum Project Valuation**: 1,000,000 STX
- **Vote Precision**: 1,000,000 (6 decimal places)
- **Required Approval**: 75% of votes
- **Maintenance Check Interval**: 144 blocks
- **Maximum Registry Size**: 1,000,000 projects

## Supported Energy Types

- Solar
- Wind
- Hydro
- Biomass

## Core Functions

### Project Creation

**create-renewable-project**

Creates a new renewable energy project in the cooperative registry.

Parameters:
- `project-name` (string-ascii 50): Name of the energy project
- `energy-source-type` (string-ascii 20): Type of renewable energy (solar, wind, hydro, biomass)
- `total-share-supply` (uint): Total number of shares available
- `price-per-share` (uint): Cost per share in STX
- `latitude-coordinate` (int): Geographic latitude
- `longitude-coordinate` (int): Geographic longitude

Returns: Unique project identifier

Requirements:
- Valid project name (1-50 characters)
- Supported energy type
- Positive share supply and price
- Minimum total valuation of 1,000,000 STX

### Investment

**acquire-project-shares**

Purchase ownership shares in an active renewable energy project.

Parameters:
- `project-identifier` (uint): ID of the target project
- `desired-share-quantity` (uint): Number of shares to purchase

Returns: Success confirmation

Requirements:
- Project must be registered and active
- Sufficient shares available
- Payment in STX transferred automatically
- Updates voting power proportionally

### Revenue Distribution

**allocate-project-revenue**

Distributes energy production revenue to the shareholder pool (administrator only).

Parameters:
- `project-identifier` (uint): ID of the project
- `revenue-distribution-amount` (uint): Amount of revenue in STX

Returns: Success confirmation

Requirements:
- Only contract administrator can execute
- Positive revenue amount
- Updates per-share dividend allocation

### Governance

**submit-governance-proposal**

Create a new proposal for community voting.

Parameters:
- `project-identifier` (uint): ID of the project
- `proposal-category` (string-ascii 20): Category classification
- `proposal-description` (string-ascii 500): Detailed description
- `budget-request` (uint): Requested funding amount

Returns: Proposal number

Requirements:
- Minimum 5% voting power to submit
- Valid category and description
- Project must be registered

## Read-Only Functions

### fetch-project-information

Retrieves complete project metadata including financial and operational data.

Parameters:
- `project-identifier` (uint): Project ID

Returns: Project data or none

### fetch-investor-position

Returns investor's holdings, dividend history, and voting power.

Parameters:
- `project-identifier` (uint): Project ID
- `investor-address` (principal): Investor's address

Returns: Investor position data or none

### fetch-production-statistics

Retrieves operational performance metrics.

Parameters:
- `project-identifier` (uint): Project ID

Returns: Production metrics or none

### fetch-governance-configuration

Returns voting rules and governance parameters.

Parameters:
- `project-identifier` (uint): Project ID

Returns: Governance configuration or none

### fetch-proposal-information

Retrieves proposal details and voting status.

Parameters:
- `project-identifier` (uint): Project ID
- `proposal-number` (uint): Proposal ID

Returns: Proposal data or none

## Data Structures

### Project Registry

Stores comprehensive project information:
- Project name and energy type
- Share allocation and pricing
- Revenue tracking
- Operational status
- Geographic coordinates
- Block height timestamps

### Investor Holdings

Tracks individual positions:
- Share ownership quantity
- Claimed dividends
- Voting weight
- Last claim block

### Production Metrics

Monitors facility performance:
- Total energy output
- Operating hours
- Maintenance expenses
- Efficiency rating
- Carbon emissions offset
- Generation capacity
- Return on investment

### Governance Proposals

Records proposal lifecycle:
- Creator and category
- Description and funding request
- Vote tallies (affirmative/negative)
- Status and deadlines
- Quorum achievement

## Error Codes

- `401`: Unauthorized access
- `402`: Asset already registered
- `403`: Invalid investment
- `404`: Asset not found
- `405`: Insufficient shares or voting power
- `406`: Transfer failed
- `407`: Record not found
- `408`: Invalid asset name
- `409`: Unsupported energy type
- `410`: Invalid recipient
- `411`: Self-transfer not allowed
- `412`: Zero shares
- `413`: Proposal active
- `414`: Voting period ended
- `415`: Already voted
- `416`: Invalid asset state
- `417`: Quorum not met
- `418`: Invalid asset identifier
- `419`: Invalid proposal type
- `420`: Invalid description
- `421`: Invalid funding request

## Security Considerations

- Contract administrator is set at deployment (tx-sender)
- Self-transfers are blocked
- Minimum voting power required for proposal submission
- Projects must meet minimum valuation threshold
- Share transfers validate recipient addresses
- Revenue allocation restricted to administrator

## Governance Parameters

Default voting configuration per project:
- Minimum quorum: 50%
- Voting duration: 144 blocks
- Approval threshold: 75%
- Execution timelock: 72 blocks

## Usage Example

1. Create a solar energy project with 10,000 shares at 150 STX each
2. Investors acquire shares, receiving proportional voting rights
3. Administrator distributes revenue from energy production
4. Shareholders submit and vote on maintenance proposals
5. Monitor production metrics and environmental impact