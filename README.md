# SuzunaAI Check-in Contracts

**On-chain Daily Check-ins, Streak Tracking, and Point Distribution on BNB Smart Chain.**

[![Solidity](https://img.shields.io/badge/Solidity-0.8.24-363636?logo=solidity)](https://soliditylang.org/)
[![Foundry](https://img.shields.io/badge/Framework-Foundry-orange)](https://book.getfoundry.sh/)
[![Network](https://img.shields.io/badge/Network-BNB%20Smart%20Chain-F0B90B)](https://www.bnbchain.org/)
[![OpenZeppelin](https://img.shields.io/badge/Security-OpenZeppelin-blue)](https://www.openzeppelin.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)

## Overview

**SuzunaAI Check-in Contracts** are the on-chain smart contract infrastructure supporting optional daily check-ins, consecutive activity streaks, and point distribution within the SuzunaAI ecosystem.

Built specifically for **BNB Smart Chain (BSC)**, these contracts provide a transparent and verifiable mechanism for recording user participation directly on-chain.

The system uses EIP-712 typed-data signatures to authorize check-in operations, allowing the SuzunaAI backend to validate eligibility while users execute transactions through their own wallets.

The contracts are designed around a minimal and security-conscious architecture:

- On-chain recording of daily check-ins.
- Consecutive-day streak tracking.
- On-chain point accounting.
- Cryptographic signature verification.
- Controlled signer management.
- Two-step ownership transfer.

The implementation does not custody user assets, interact with ERC-20 tokens, or require an upgradeable proxy architecture.

## Key Features

- **Daily On-chain Check-ins:** Allows users to record eligible daily participation directly on BNB Smart Chain.
- **Streak Tracking:** Maintains consecutive check-in activity for each wallet.
- **Point Distribution:** Tracks user points through on-chain accounting.
- **EIP-712 Signature Verification:** Uses structured typed-data signatures to authorize check-in operations.
- **Wallet-based Accounting:** Associates check-in history, streaks, and points with individual wallet addresses.
- **Read-only Queries:** Provides public functions for retrieving points, streaks, and check-in eligibility.
- **Secure Signer Management:** Restricts signer configuration to the contract owner.
- **Two-step Ownership:** Implements OpenZeppelin's Ownable2Step for safer ownership transfers.
- **Non-custodial Architecture:** Does not hold, transfer, or manage user funds or tokens.
- **BSC Mainnet Deployment:** Specifically deployed on Binance Smart Chain Mainnet.

## Tech Stack

| Technology | Purpose |
|---|---|
| Solidity ^0.8.24 | Smart contract development |
| Foundry | Compilation, testing, and development |
| OpenZeppelin Contracts | Security-focused contract components |
| Ownable2Step | Two-step ownership management |
| ECDSA | Cryptographic signature recovery |
| EIP-712 | Typed structured-data signature verification |
| BNB Smart Chain | Deployment and execution network |

## Quick Start

### Prerequisites

Install the following tools before building or testing the project:

- [Git](https://git-scm.com/)
- [Foundry](https://book.getfoundry.sh/getting-started/installation)

Verify your Foundry installation:

```bash
forge --version
cast --version
anvil --version
```

### Clone the Repository

```bash
git clone https://github.com/SuzunaAI/suzunaai-contract.git
cd suzunaai-contract
```

### Build

Compile the smart contracts using Foundry:

```bash
forge build
```

### Test

Execute the project's test suite:

```bash
forge test
```

For detailed test output:

```bash
forge test -vvv
```

To generate a gas report:

```bash
forge test --gas-report
```

## Project Structure

The repository follows a minimal Foundry project structure:

```text
suzunaai-contract/
│
├── src/
│   └── SuzunaCheckIn.sol
│
├── test/
│   └── SuzunaCheckIn.t.sol
│
├── foundry.toml
├── README.md
├── .gitignore
└── LICENSE
```

**Directory and File Description**

| Directory / File | Description |
|---|---|
| `src/` | Core Solidity smart contracts |
| `test/` | Contract unit and integration tests |
| `foundry.toml` | Foundry compiler and project configuration |
| `README.md` | Project documentation |
| `.gitignore` | Excluded files and sensitive configuration |
| `LICENSE` | MIT License terms |

## Contract Functions

The SuzunaAI Check-in contract exposes the following primary functions.

### 1. `dailyCheckIn(bytes sig)`

Executes a user's daily check-in transaction.

**Purpose:**
- Accepts an EIP-712 authorization signature.
- Verifies the authorization using the configured signer.
- Processes an eligible daily check-in.
- Updates the user's check-in and streak records.
- Updates the user's on-chain point balance.

The function is designed to enforce the contract's daily check-in eligibility rules.

### 2. `pointsOf(address)`

Returns the accumulated points associated with a wallet address.

**Purpose:**
- Retrieves a user's on-chain point balance.
- Allows external applications to query point information.
- Provides transparent access to recorded participation rewards.

### 3. `streakOf(address)`

Returns the recorded consecutive check-in streak for a wallet.

**Purpose:**
- Retrieves the user's current streak.
- Allows applications to display participation history.
- Supports streak-based engagement features.

### 4. `canCheckIn(address)`

Checks whether a wallet is eligible to perform its next daily check-in.

**Purpose:**
- Provides a read-only eligibility check.
- Allows applications to determine check-in availability.
- Helps frontends display the appropriate check-in state before transaction submission.

### 5. `setSigner(address)`

Updates the authorized signature verification address.

**Access Control:** Contract owner only.

**Purpose:**
- Configures the address authorized to sign check-in messages.
- Supports controlled signer rotation.
- Restricts signer configuration changes to the authorized owner.

## Security

Security and transparency are important design considerations throughout the SuzunaAI Check-in Contracts.

### EIP-712 Signature Verification

The contract uses EIP-712 typed structured-data signatures to authorize check-in operations.

This provides a standardized signing mechanism and enables cryptographic verification of authorized requests.

### ECDSA Signature Recovery

OpenZeppelin's ECDSA utilities are used to recover the signing address from submitted signatures.

The recovered signer is checked against the configured authorized signer.

### Two-step Ownership Transfer

The contract implements OpenZeppelin's `Ownable2Step` mechanism.

Ownership transfers require acceptance by the proposed new owner, reducing the risk of accidentally transferring ownership to an incorrect address.

### No Token Custody

The contract does not:

- Hold user funds.
- Custody private keys.
- Transfer user tokens.
- Execute trades or swaps.
- Manage ERC-20 token balances.

Points are maintained as on-chain accounting records rather than token balances.

### Non-upgradeable Architecture

The contract is deployed without an upgradeable proxy mechanism.

Its deployed implementation cannot be replaced through a proxy upgrade process.

### Restricted Administrative Access

The signer configuration function is protected by ownership-based access control.

Only the authorized contract owner can update the signature verification address.

**Security Note:** Users and integrators should independently review the Solidity source code and deployed contract before interacting with the system. Signature payload structure, domain parameters, and replay-protection behavior should be verified against the actual implementation.

## Deployment

### Network Information

The SuzunaAI Check-in Contracts are deployed specifically on **BNB Smart Chain Mainnet**.

| Parameter | Value |
|---|---|
| Network | BNB Smart Chain Mainnet |
| Chain ID | 56 |
| Native Currency | BNB |
| Smart Contract | SuzunaAI Check-in |
| Solidity Version | ^0.8.24 |
| Deployment Status | Deployed |
| Contract Address | `0xcDc7A9a1E6B3559FA847C79e796f32C2F5026f8e` |

### Deployed Contract

**BNB Smart Chain Mainnet**

Contract Address:

```text
0xcDc7A9a1E6B3559FA847C79e796f32C2F5026f8e
```

View the deployed contract on BscScan:

[View SuzunaAI Check-in Contract](https://bscscan.com/address/0xcDc7A9a1E6B3559FA847C79e796f32C2F5026f8e)

### BNB Smart Chain Compatibility

This project is specifically developed and deployed for Binance's BNB Smart Chain ecosystem.

All contract interactions, transaction execution, and on-chain state updates take place on BNB Smart Chain Mainnet.

The deployment is intended to support transparent verification and integration within the BNB Chain ecosystem, including DappBay project review.

## License

This project is licensed under the **MIT License**.

See the [LICENSE](LICENSE) file for complete license information.

---

**SuzunaAI**

AI-powered wallet intelligence, built for Telegram.

- Website: https://suzunai.xyz
- GitHub: https://github.com/SuzunaAI/suzunaai-contract
- X: https://x.com/SuzunaAi_

Built on BNB Smart Chain.