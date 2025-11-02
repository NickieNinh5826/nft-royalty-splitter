## Overview

This PR introduces a smart contract system for automated royalty distribution among NFT project stakeholders.

## Changes

### Contract: royalty-distributor

A comprehensive Clarity smart contract that manages royalty percentages and payment distribution.

**Core Features:**
- Stakeholder management with customizable percentage allocations
- Automated payment reception and tracking
- Individual stakeholder crediting system
- Secure balance claims for stakeholders
- Complete payment history audit trail
- Contract status management

**Key Functions:**
- `add-stakeholder`: Register new stakeholders with their royalty percentage
- `update-stakeholder-percentage`: Modify existing stakeholder percentages
- `deactivate-stakeholder`: Remove stakeholders from active distribution
- `receive-payment`: Accept royalty payments into the contract
- `credit-stakeholder`: Distribute shares to specific stakeholders
- `claim-royalties`: Allow stakeholders to withdraw their earned balance
- `toggle-contract-status`: Enable/disable contract operations

**Data Management:**
- Tracks total royalties distributed
- Records all payment history with block heights
- Maintains individual stakeholder balances and earnings
- Supports unlimited number of stakeholders

## Technical Details

- **Language**: Clarity
- **Lines of Code**: 260+
- **Contract Size**: Comprehensive implementation with all necessary safety checks
- **Error Handling**: 8 distinct error codes for various edge cases

## Security Features

- Owner-only access control for administrative functions
- Percentage validation (0-100%)
- Balance verification before withdrawals
- Active status checks for stakeholders
- Protected fund transfers using as-contract

## Testing

Contract passes `clarinet check` with warnings properly addressed for production deployment.

## Implementation Notes

The contract uses a two-step distribution model:
1. Owner receives payments via `receive-payment`
2. Owner credits individual stakeholders using `credit-stakeholder`

This approach avoids Clarity's interdependent function limitations while maintaining flexibility and gas efficiency.
