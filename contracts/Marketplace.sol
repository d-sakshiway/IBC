// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./NFTCollection.sol";

contract Marketplace is ReentrancyGuard, Ownable {
    struct Listing {
        address seller;
        address nftContract;
        uint256 tokenId;
        uint256 price;
        bool active;
    }
    
    mapping(bytes32 => Listing) public listings;
    mapping(address => mapping(uint256 => bytes32)) public tokenToListingId;
    
    uint256 public marketplaceFee = 250; // 2.5% in basis points
    uint256 public constant MAX_FEE = 1000; // 10% max fee
    
    event ItemListed(
        bytes32 indexed listingId,
        address indexed seller,
        address indexed nftContract,
        uint256 tokenId,
        uint256 price
    );
    
    event ItemSold(
        bytes32 indexed listingId,
        address indexed buyer,
        address indexed seller,
        uint256 price
    );
    
    event ListingCancelled(bytes32 indexed listingId);
    
    constructor() Ownable() {}
    
    function listItem(
        address nftContract,
        uint256 tokenId,
        uint256 price
    ) external {
        require(price > 0, "Price must be greater than 0");
        require(IERC721(nftContract).ownerOf(tokenId) == msg.sender, "Not the owner");
        require(
            IERC721(nftContract).isApprovedForAll(msg.sender, address(this)) ||
            IERC721(nftContract).getApproved(tokenId) == address(this),
            "Marketplace not approved"
        );
        
        bytes32 listingId = keccak256(
            abi.encodePacked(nftContract, tokenId, msg.sender, block.timestamp)
        );
        
        listings[listingId] = Listing({
            seller: msg.sender,
            nftContract: nftContract,
            tokenId: tokenId,
            price: price,
            active: true
        });
        
        tokenToListingId[nftContract][tokenId] = listingId;
        
        emit ItemListed(listingId, msg.sender, nftContract, tokenId, price);
    }
    
    function buyItem(bytes32 listingId) external payable nonReentrant {
        Listing storage listing = listings[listingId];
        require(listing.active, "Listing not active");
        require(msg.value >= listing.price, "Insufficient payment");
        require(msg.sender != listing.seller, "Cannot buy your own item");
        
        listing.active = false;
        
        uint256 totalPrice = listing.price;
        uint256 marketplaceFeeAmount = (totalPrice * marketplaceFee) / 10000;
        uint256 royaltyAmount = 0;
        uint256 sellerAmount = totalPrice;
        
        // Handle royalties if it's an NFTCollection
        if (_isNFTCollection(listing.nftContract)) {
            NFTCollection nftCollection = NFTCollection(listing.nftContract);
            address creator = nftCollection.getTokenCreator(listing.tokenId);
            uint256 royaltyBasisPoints = nftCollection.getTokenRoyalty(listing.tokenId);
            
            if (creator != listing.seller && royaltyBasisPoints > 0) {
                royaltyAmount = (totalPrice * royaltyBasisPoints) / 10000;
                payable(creator).transfer(royaltyAmount);
            }
        }
        
        sellerAmount = totalPrice - marketplaceFeeAmount - royaltyAmount;
        
        // Transfer payments
        payable(listing.seller).transfer(sellerAmount);
        payable(owner()).transfer(marketplaceFeeAmount);
        
        // Transfer NFT
        IERC721(listing.nftContract).safeTransferFrom(
            listing.seller,
            msg.sender,
            listing.tokenId
        );
        
        // Refund excess payment
        if (msg.value > totalPrice) {
            payable(msg.sender).transfer(msg.value - totalPrice);
        }
        
        delete tokenToListingId[listing.nftContract][listing.tokenId];
        
        emit ItemSold(listingId, msg.sender, listing.seller, totalPrice);
    }
    
    function cancelListing(bytes32 listingId) external {
        Listing storage listing = listings[listingId];
        require(listing.seller == msg.sender || msg.sender == owner(), "Not authorized");
        require(listing.active, "Listing not active");
        
        listing.active = false;
        delete tokenToListingId[listing.nftContract][listing.tokenId];
        
        emit ListingCancelled(listingId);
    }
    
    function updateMarketplaceFee(uint256 _newFee) external onlyOwner {
        require(_newFee <= MAX_FEE, "Fee too high");
        marketplaceFee = _newFee;
    }
    
    function _isNFTCollection(address contractAddress) private view returns (bool) {
        try NFTCollection(contractAddress).getTokenCreator(1) returns (address) {
            return true;
        } catch {
            return false;
        }
    }
    
    function getListing(bytes32 listingId) external view returns (Listing memory) {
        return listings[listingId];
    }
    
    function getListingByToken(address nftContract, uint256 tokenId) 
        external 
        view 
        returns (bytes32, Listing memory) 
    {
        bytes32 listingId = tokenToListingId[nftContract][tokenId];
        return (listingId, listings[listingId]);
    }
}