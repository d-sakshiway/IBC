// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./NFTCollection.sol";

contract CollectionFactory is Ownable {
    struct CollectionInfo {
        address collectionAddress;
        address creator;
        string name;
        string symbol;
        uint256 maxSupply;
        uint256 mintPrice;
        uint256 createdAt;
        bool isActive;
    }
    
    mapping(address => CollectionInfo) public collections;
    mapping(address => address[]) public creatorCollections;
    address[] public allCollections;
    
    uint256 public creationFee = 0.01 ether;
    uint256 public totalCollections;
    
    event CollectionCreated(
        address indexed creator,
        address indexed collectionAddress,
        string name,
        string symbol,
        uint256 maxSupply,
        uint256 mintPrice
    );
    
    event CollectionStatusUpdated(
        address indexed collectionAddress,
        bool isActive
    );
    
    constructor() Ownable() {}
    
    function createCollection(
        string memory name,
        string memory symbol,
        uint256 maxSupply,
        uint256 mintPrice
    ) external payable returns (address) {
        require(msg.value >= creationFee, "Insufficient creation fee");
        require(bytes(name).length > 0 && bytes(name).length <= 50, "Invalid name length");
        require(bytes(symbol).length > 0 && bytes(symbol).length <= 10, "Invalid symbol length");
        require(maxSupply > 0 && maxSupply <= 10000, "Invalid max supply");
        
        // Deploy new NFT collection
        NFTCollection newCollection = new NFTCollection(
            name,
            symbol,
            maxSupply,
            mintPrice
        );
        
        address collectionAddress = address(newCollection);
        
        // Store collection info
        collections[collectionAddress] = CollectionInfo({
            collectionAddress: collectionAddress,
            creator: msg.sender,
            name: name,
            symbol: symbol,
            maxSupply: maxSupply,
            mintPrice: mintPrice,
            createdAt: block.timestamp,
            isActive: true
        });
        
        // Track collections
        creatorCollections[msg.sender].push(collectionAddress);
        allCollections.push(collectionAddress);
        totalCollections++;
        
        // Transfer ownership of the new collection to the creator
        newCollection.transferOwnership(msg.sender);
        
        // Refund excess payment
        if (msg.value > creationFee) {
            payable(msg.sender).transfer(msg.value - creationFee);
        }
        
        emit CollectionCreated(
            msg.sender,
            collectionAddress,
            name,
            symbol,
            maxSupply,
            mintPrice
        );
        
        return collectionAddress;
    }
    
    function getCollectionInfo(address collectionAddress)
        external
        view
        returns (CollectionInfo memory)
    {
        return collections[collectionAddress];
    }
    
    function getCreatorCollections(address creator)
        external
        view
        returns (address[] memory)
    {
        return creatorCollections[creator];
    }
    
    function getAllCollections(uint256 offset, uint256 limit)
        external
        view
        returns (address[] memory)
    {
        require(offset < allCollections.length, "Offset out of bounds");
        
        uint256 end = offset + limit;
        if (end > allCollections.length) {
            end = allCollections.length;
        }
        
        address[] memory result = new address[](end - offset);
        for (uint256 i = offset; i < end; i++) {
            result[i - offset] = allCollections[i];
        }
        
        return result;
    }
    
    function getActiveCollections(uint256 offset, uint256 limit)
        external
        view
        returns (address[] memory)
    {
        // Count active collections first
        uint256 activeCount = 0;
        for (uint256 i = 0; i < allCollections.length; i++) {
            if (collections[allCollections[i]].isActive) {
                activeCount++;
            }
        }
        
        if (activeCount == 0 || offset >= activeCount) {
            return new address[](0);
        }
        
        uint256 end = offset + limit;
        if (end > activeCount) {
            end = activeCount;
        }
        
        address[] memory result = new address[](end - offset);
        uint256 resultIndex = 0;
        uint256 currentIndex = 0;
        
        for (uint256 i = 0; i < allCollections.length && resultIndex < (end - offset); i++) {
            if (collections[allCollections[i]].isActive) {
                if (currentIndex >= offset) {
                    result[resultIndex] = allCollections[i];
                    resultIndex++;
                }
                currentIndex++;
            }
        }
        
        return result;
    }
    
    function updateCollectionStatus(address collectionAddress, bool isActive) external {
        CollectionInfo storage collection = collections[collectionAddress];
        require(collection.collectionAddress != address(0), "Collection does not exist");
        require(
            msg.sender == collection.creator || msg.sender == owner(),
            "Not authorized"
        );
        
        collection.isActive = isActive;
        
        emit CollectionStatusUpdated(collectionAddress, isActive);
    }
    
    function updateCreationFee(uint256 newFee) external onlyOwner {
        require(newFee <= 0.1 ether, "Fee too high");
        creationFee = newFee;
    }
    
    function getCollectionStats(address collectionAddress)
        external
        view
        returns (
            uint256 totalSupply,
            uint256 maxSupply,
            uint256 mintPrice,
            address creator,
            bool isActive
        )
    {
        CollectionInfo memory collection = collections[collectionAddress];
        require(collection.collectionAddress != address(0), "Collection does not exist");
        
        NFTCollection nftCollection = NFTCollection(collectionAddress);
        
        return (
            nftCollection.totalSupply(),
            collection.maxSupply,
            collection.mintPrice,
            collection.creator,
            collection.isActive
        );
    }
    
    function isValidCollection(address collectionAddress) external view returns (bool) {
        return collections[collectionAddress].collectionAddress != address(0);
    }
    
    function getCreatorStats(address creator)
        external
        view
        returns (uint256 _totalCollections, uint256 _activeCollections)
    {
        address[] memory creatorCols = creatorCollections[creator];
        _totalCollections = creatorCols.length;
        _activeCollections = 0;
        
        for (uint256 i = 0; i < creatorCols.length; i++) {
            if (collections[creatorCols[i]].isActive) {
                _activeCollections++;
            }
        }
        
        return (_totalCollections, _activeCollections);
    }
    
    function withdrawFees() external onlyOwner {
        payable(owner()).transfer(address(this).balance);
    }
    
    function getTotalCollections() external view returns (uint256) {
        return totalCollections;
    }
    
    // Emergency function to update collection info (admin only)
    function emergencyUpdateCollection(
        address collectionAddress,
        bool isActive
    ) external onlyOwner {
        require(collections[collectionAddress].collectionAddress != address(0), "Collection does not exist");
        collections[collectionAddress].isActive = isActive;
        
        emit CollectionStatusUpdated(collectionAddress, isActive);
    }
}