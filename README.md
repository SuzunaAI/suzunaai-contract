# SuzunaAI Check-in Contracts

Smart contracts for the optional daily on-chain check-in feature of SuzunaAI, built on **BNB Smart Chain (BSC)**.

## Technology Stack

- **Blockchain**: BNB Smart Chain (BSC)
- **Smart Contracts**: Solidity ^0.8.24
- **Development**: Foundry, OpenZeppelin (Ownable2Step)
- **Signatures**: EIP-712 standard for secure off-chain verification

## Supported Networks

- **BNB Smart Chain Mainnet** (Chain ID: 56)  
- **BNB Smart Chain Testnet** (Chain ID: 97)  

## Contract Addresses

| Network  | Core Contract (SuzunaCheckIn) |
|----------|-------------------------------|
| BNB Mainnet | `0xcDc7A9a1E6B3559FA847C79e796f32C2F5026f8e` |

## Features

- **Daily Check-in**: Users call `dailyCheckIn(bytes sig)` from their own wallet (`msg.sender`). 
- **EIP-712 Verification**: Signatures are only valid on the UTC day they are signed for, preventing replay attacks.
- **Streaks & Points**: Users earn 10 points per day, and streaks reset if a day is missed.
- **Admin Safety**: Owner can only rotate the signer address via `setSigner()`. No pausing, no upgrades.
- **Gas-efficient**: Optimized for BNB Smart Chain with no unnecessary storage writes.

## Development

This repository uses Foundry. To build and test locally:

```bash
forge build
forge test

