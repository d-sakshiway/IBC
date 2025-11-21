# ArtFlow NFT Marketplace - Copilot Instructions

## Project Overview
ArtFlow is a decentralized NFT marketplace built on Ethereum Sepolia testnet. The project consists of 8 smart contracts and a React frontend for minting, buying, selling, and auctioning NFTs.

## Smart Contract Architecture
1. **NFTCollection.sol** - ERC-721 for creating/minting NFTs
2. **Marketplace.sol** - Core marketplace logic (list/buy NFTs)
3. **Auction.sol** - Timed auction system for rare pieces
4. **Royalties.sol** - Automatic creator royalties on resales
5. **UserProfiles.sol** - Artist/collector profiles and verification
6. **PriceOracle.sol** - Price history and market insights
7. **PaymentSplitter.sol** - Split sales between multiple creators
8. **CollectionFactory.sol** - Let users deploy their own NFT collections

## Tech Stack
- **Smart Contracts**: Solidity + Hardhat + OpenZeppelin
- **Frontend**: React + ethers.js + IPFS
- **Styling**: Tailwind CSS
- **Network**: Ethereum Sepolia Testnet
- **Testing**: Hardhat + Mocha/Chai

## Development Guidelines
- Keep contracts simple but functional
- Use OpenZeppelin for security standards
- Implement proper access controls
- Include comprehensive tests
- Follow Solidity best practices
- Use events for frontend integration

## Project Structure
```
/contracts - Smart contracts
/scripts - Deployment scripts  
/test - Contract tests
/frontend - React application
/artifacts - Compiled contracts
```

## Key Features
- NFT minting and metadata storage
- Fixed-price marketplace listings
- Auction system with bidding
- Creator royalty enforcement
- User profile management
- Collection creation tools