// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./NFTCollection.sol";

contract Auction is ReentrancyGuard, Ownable {
    struct AuctionItem {
        address seller;
        address nftContract;
        uint256 tokenId;
        uint256 startingPrice;
        uint256 currentBid;
        address currentBidder;
        uint256 auctionEndTime;
        bool active;
        bool ended;
    }
    
    mapping(bytes32 => AuctionItem) public auctions;
    mapping(bytes32 => mapping(address => uint256)) public bidRefunds;
    
    uint256 public auctionFee = 250; // 2.5% in basis points
    uint256 public constant MIN_AUCTION_DURATION = 1 hours;
    uint256 public constant MAX_AUCTION_DURATION = 30 days;
    
    event AuctionCreated(
        bytes32 indexed auctionId,
        address indexed seller,
        address indexed nftContract,
        uint256 tokenId,
        uint256 startingPrice,
        uint256 endTime
    );
    
    event BidPlaced(
        bytes32 indexed auctionId,
        address indexed bidder,
        uint256 amount
    );
    
    event AuctionEnded(
        bytes32 indexed auctionId,
        address indexed winner,
        uint256 winningBid
    );
    
    event AuctionCancelled(bytes32 indexed auctionId);
    
    constructor() Ownable() {}
    
    function createAuction(
        address nftContract,
        uint256 tokenId,
        uint256 startingPrice,
        uint256 duration
    ) external returns (bytes32) {
        require(startingPrice > 0, "Starting price must be greater than 0");
        require(duration >= MIN_AUCTION_DURATION && duration <= MAX_AUCTION_DURATION, "Invalid duration");
        require(IERC721(nftContract).ownerOf(tokenId) == msg.sender, "Not the owner");
        require(
            IERC721(nftContract).isApprovedForAll(msg.sender, address(this)) ||
            IERC721(nftContract).getApproved(tokenId) == address(this),
            "Auction contract not approved"
        );
        
        bytes32 auctionId = keccak256(
            abi.encodePacked(nftContract, tokenId, msg.sender, block.timestamp)
        );
        
        uint256 endTime = block.timestamp + duration;
        
        auctions[auctionId] = AuctionItem({
            seller: msg.sender,
            nftContract: nftContract,
            tokenId: tokenId,
            startingPrice: startingPrice,
            currentBid: 0,
            currentBidder: address(0),
            auctionEndTime: endTime,
            active: true,
            ended: false
        });
        
        emit AuctionCreated(auctionId, msg.sender, nftContract, tokenId, startingPrice, endTime);
        return auctionId;
    }
    
    function placeBid(bytes32 auctionId) external payable nonReentrant {
        AuctionItem storage auction = auctions[auctionId];
        require(auction.active, "Auction not active");
        require(block.timestamp < auction.auctionEndTime, "Auction has ended");
        require(msg.sender != auction.seller, "Seller cannot bid");
        require(msg.value > auction.currentBid, "Bid must be higher than current bid");
        require(msg.value >= auction.startingPrice, "Bid must meet starting price");
        
        // Refund previous bidder
        if (auction.currentBidder != address(0)) {
            bidRefunds[auctionId][auction.currentBidder] += auction.currentBid;
        }
        
        auction.currentBid = msg.value;
        auction.currentBidder = msg.sender;
        
        emit BidPlaced(auctionId, msg.sender, msg.value);
    }
    
    function endAuction(bytes32 auctionId) external nonReentrant {
        AuctionItem storage auction = auctions[auctionId];
        require(auction.active, "Auction not active");
        require(block.timestamp >= auction.auctionEndTime, "Auction still ongoing");
        require(!auction.ended, "Auction already ended");
        
        auction.active = false;
        auction.ended = true;
        
        if (auction.currentBidder != address(0)) {
            // Calculate fees and royalties
            uint256 totalAmount = auction.currentBid;
            uint256 feeAmount = (totalAmount * auctionFee) / 10000;
            uint256 royaltyAmount = 0;
            uint256 sellerAmount = totalAmount;
            
            // Handle royalties if it's an NFTCollection
            if (_isNFTCollection(auction.nftContract)) {
                NFTCollection nftCollection = NFTCollection(auction.nftContract);
                address creator = nftCollection.getTokenCreator(auction.tokenId);
                uint256 royaltyBasisPoints = nftCollection.getTokenRoyalty(auction.tokenId);
                
                if (creator != auction.seller && royaltyBasisPoints > 0) {
                    royaltyAmount = (totalAmount * royaltyBasisPoints) / 10000;
                    payable(creator).transfer(royaltyAmount);
                }
            }
            
            sellerAmount = totalAmount - feeAmount - royaltyAmount;
            
            // Transfer payments
            payable(auction.seller).transfer(sellerAmount);
            payable(owner()).transfer(feeAmount);
            
            // Transfer NFT to winner
            IERC721(auction.nftContract).safeTransferFrom(
                auction.seller,
                auction.currentBidder,
                auction.tokenId
            );
            
            emit AuctionEnded(auctionId, auction.currentBidder, auction.currentBid);
        } else {
            // No bids, NFT stays with seller
            emit AuctionEnded(auctionId, address(0), 0);
        }
    }
    
    function cancelAuction(bytes32 auctionId) external {
        AuctionItem storage auction = auctions[auctionId];
        require(auction.seller == msg.sender || msg.sender == owner(), "Not authorized");
        require(auction.active, "Auction not active");
        require(auction.currentBidder == address(0), "Cannot cancel auction with bids");
        
        auction.active = false;
        
        emit AuctionCancelled(auctionId);
    }
    
    function withdrawRefund(bytes32 auctionId) external nonReentrant {
        uint256 refundAmount = bidRefunds[auctionId][msg.sender];
        require(refundAmount > 0, "No refund available");
        
        bidRefunds[auctionId][msg.sender] = 0;
        payable(msg.sender).transfer(refundAmount);
    }
    
    function _isNFTCollection(address contractAddress) private view returns (bool) {
        try NFTCollection(contractAddress).getTokenCreator(1) returns (address) {
            return true;
        } catch {
            return false;
        }
    }
    
    function getAuction(bytes32 auctionId) external view returns (AuctionItem memory) {
        return auctions[auctionId];
    }
    
    function getTimeLeft(bytes32 auctionId) external view returns (uint256) {
        AuctionItem storage auction = auctions[auctionId];
        if (block.timestamp >= auction.auctionEndTime) {
            return 0;
        }
        return auction.auctionEndTime - block.timestamp;
    }
    
    function updateAuctionFee(uint256 _newFee) external onlyOwner {
        require(_newFee <= 1000, "Fee too high"); // Max 10%
        auctionFee = _newFee;
    }
}