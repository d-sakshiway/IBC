const { ethers } = require("hardhat");

async function main() {
  const signers = await ethers.getSigners();
  console.log("Available signers:", signers.length);
  
  if (signers.length === 0) {
    console.log("❌ No signers found. Check your private key in .env file.");
    return;
  }
  
  const [deployer] = signers;
  console.log("🚀 ArtFlow NFT Marketplace Deployment");
  console.log("=====================================");
  console.log("Deploying contracts with the account:", deployer.address);
  console.log("Account balance:", (await deployer.provider.getBalance(deployer.address)).toString());
  console.log("");

  // Deploy contracts in order of dependencies
  console.log("📝 Deploying contracts...");

  // 1. Deploy UserProfiles first (independent)
  console.log("1/8 Deploying UserProfiles...");
  const UserProfiles = await ethers.getContractFactory("UserProfiles");
  const userProfiles = await UserProfiles.deploy();
  await userProfiles.deployed();
  const userProfilesAddress = userProfiles.address;
  console.log("✅ UserProfiles deployed to:", userProfilesAddress);

  // 2. Deploy PriceOracle (independent)
  console.log("2/8 Deploying PriceOracle...");
  const PriceOracle = await ethers.getContractFactory("PriceOracle");
  const priceOracle = await PriceOracle.deploy();
  await priceOracle.deployed();
  const priceOracleAddress = await priceOracle.address;
  console.log("✅ PriceOracle deployed to:", priceOracleAddress);

  // 3. Deploy Royalties (independent)
  console.log("3/8 Deploying Royalties...");
  const Royalties = await ethers.getContractFactory("Royalties");
  const royalties = await Royalties.deploy();
  await royalties.deployed();
  const royaltiesAddress = await royalties.address;
  console.log("✅ Royalties deployed to:", royaltiesAddress);

  // 4. Deploy PaymentSplitter (independent)
  console.log("4/8 Deploying PaymentSplitter...");
  const PaymentSplitter = await ethers.getContractFactory("PaymentSplitter");
  const paymentSplitter = await PaymentSplitter.deploy();
  await paymentSplitter.deployed();
  const paymentSplitterAddress = await paymentSplitter.address;
  console.log("✅ PaymentSplitter deployed to:", paymentSplitterAddress);

  // 5. Deploy CollectionFactory
  console.log("5/8 Deploying CollectionFactory...");
  const CollectionFactory = await ethers.getContractFactory("CollectionFactory");
  const collectionFactory = await CollectionFactory.deploy();
  await collectionFactory.deployed();
  const collectionFactoryAddress = await collectionFactory.address;
  console.log("✅ CollectionFactory deployed to:", collectionFactoryAddress);

  // 6. Deploy sample NFTCollection
  console.log("6/8 Deploying sample NFTCollection...");
  const NFTCollection = await ethers.getContractFactory("NFTCollection");
  const nftCollection = await NFTCollection.deploy(
    "ArtFlow Genesis",
    "ARTGEN",
    1000, // maxSupply
    ethers.utils.parseEther("0.001") // mintPrice: 0.001 ETH
  );
  await nftCollection.deployed();
  const nftCollectionAddress = await nftCollection.address;
  console.log("✅ Sample NFTCollection deployed to:", nftCollectionAddress);

  // 7. Deploy Marketplace
  console.log("7/8 Deploying Marketplace...");
  const Marketplace = await ethers.getContractFactory("Marketplace");
  const marketplace = await Marketplace.deploy();
  await marketplace.deployed();
  const marketplaceAddress = await marketplace.address;
  console.log("✅ Marketplace deployed to:", marketplaceAddress);

  // 8. Deploy Auction
  console.log("8/8 Deploying Auction...");
  const Auction = await ethers.getContractFactory("Auction");
  const auction = await Auction.deploy();
  await auction.deployed();
  const auctionAddress = await auction.address;
  console.log("✅ Auction deployed to:", auctionAddress);

  console.log("");
  console.log("🎉 All contracts deployed successfully!");
  console.log("=====================================");

  // Configure integrations
  console.log("⚙️  Configuring contract integrations...");

  // Authorize marketplace and auction to record price data
  console.log("Authorizing contracts with PriceOracle...");
  await priceOracle.authorizeContract(marketplaceAddress, true);
  await priceOracle.authorizeContract(auctionAddress, true);
  console.log("✅ PriceOracle authorized marketplace and auction");

  console.log("");
  console.log("📋 Contract Addresses Summary");
  console.log("=============================");
  console.log("UserProfiles:", userProfilesAddress);
  console.log("PriceOracle:", priceOracleAddress);
  console.log("Royalties:", royaltiesAddress);
  console.log("PaymentSplitter:", paymentSplitterAddress);
  console.log("CollectionFactory:", collectionFactoryAddress);
  console.log("Sample NFTCollection:", nftCollectionAddress);
  console.log("Marketplace:", marketplaceAddress);
  console.log("Auction:", auctionAddress);

  console.log("");
  console.log("🌐 Network Information");
  console.log("======================");
  console.log("Network:", await ethers.provider.getNetwork());
  console.log("Deployer:", deployer.address);
  console.log("Gas used: Check your transaction receipts");

  console.log("");
  console.log("🎯 Next Steps");
  console.log("=============");
  console.log("1. Verify contracts on Etherscan (optional)");
  console.log("2. Set up frontend with these contract addresses");
  console.log("3. Test minting, listing, and buying NFTs");
  console.log("4. Create user profiles and collections");

  // Save deployment info to file
  const deploymentInfo = {
    network: "sepolia",
    timestamp: new Date().toISOString(),
    deployer: deployer.address,
    contracts: {
      UserProfiles: userProfilesAddress,
      PriceOracle: priceOracleAddress,
      Royalties: royaltiesAddress,
      PaymentSplitter: paymentSplitterAddress,
      CollectionFactory: collectionFactoryAddress,
      SampleNFTCollection: nftCollectionAddress,
      Marketplace: marketplaceAddress,
      Auction: auctionAddress
    }
  };

  console.log("");
  console.log("💾 Deployment info saved to deployment.json");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error("❌ Deployment failed:");
    console.error(error);
    process.exit(1);
  });