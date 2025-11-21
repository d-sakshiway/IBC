# Smart Contract Deployment Instructions

## Prerequisites
- MetaMask with Sepolia testnet ETH (you have 0.05 ETH ✅)
- Private key from your MetaMask account

## Step 1: Get Your Private Key
1. Open MetaMask
2. Click your account avatar → Account details
3. Click "Export Private Key" 
4. Enter your MetaMask password
5. **Copy the private key** (64-character hex string)

## Step 2: Update .env File
1. Open `/home/dsakshiway/pyProjects/IBC/.env`
2. Replace the existing line with:
   ```
   PRIVATE_KEY=your_64_character_private_key_here
   ```
   **Important:** 
   - No quotes around the key
   - No `0x` prefix
   - Just the raw 64-character hex string

## Step 3: Deploy Contracts
Run this command from the project root:
```bash
cd /home/dsakshiway/pyProjects/IBC
npx hardhat run scripts/deploy.js --network sepolia
```

## Expected Output
If successful, you'll see:
```
🚀 ArtFlow NFT Marketplace Deployment
=====================================
Deploying contracts with the account: 0x...
Account balance: 50000000000000000

📝 Deploying contracts...
✅ UserProfiles deployed to: 0x...
✅ NFTCollection deployed to: 0x...
✅ Marketplace deployed to: 0x...
... (all 8 contracts)

🎉 Deployment Complete!
```

## Step 4: Save Contract Addresses
The deployment will output 8 contract addresses. Save these - you'll need them to connect the frontend.

## Troubleshooting
- **"No signers found"** → Check your private key in .env (no quotes, no 0x)
- **"Insufficient funds"** → Make sure you have >0.03 ETH in Sepolia
- **"Network error"** → Check internet connection

## Cost Estimate
- Total deployment cost: ~0.02-0.03 ETH
- Your 0.05 ETH balance is sufficient ✅

## After Deployment
Once deployed, you can update the frontend to use real contract addresses instead of mock data.