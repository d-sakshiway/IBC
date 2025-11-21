// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/Ownable.sol";

contract PriceOracle is Ownable {
    struct PriceRecord {
        uint256 price;
        uint256 timestamp;
        address buyer;
        address seller;
        bool isAuction;
    }
    
    struct CollectionStats {
        uint256 totalVolume;
        uint256 totalSales;
        uint256 floorPrice;
        uint256 averagePrice;
        uint256 lastSalePrice;
        uint256 lastSaleTime;
    }
    
    // NFT contract => token ID => price history
    mapping(address => mapping(uint256 => PriceRecord[])) public priceHistory;
    
    // NFT contract => collection stats
    mapping(address => CollectionStats) public collectionStats;
    
    // Global market stats
    uint256 public totalMarketVolume;
    uint256 public totalTransactions;
    
    // Authorized contracts that can record sales
    mapping(address => bool) public authorizedContracts;
    
    event PriceRecorded(
        address indexed nftContract,
        uint256 indexed tokenId,
        uint256 price,
        address indexed buyer,
        address seller,
        bool isAuction
    );
    
    event CollectionStatsUpdated(
        address indexed nftContract,
        uint256 newFloorPrice,
        uint256 newAveragePrice
    );
    
    constructor() Ownable() {}
    
    function authorizeContract(address contractAddress, bool authorized) external onlyOwner {
        authorizedContracts[contractAddress] = authorized;
    }
    
    function recordSale(
        address nftContract,
        uint256 tokenId,
        uint256 price,
        address buyer,
        address seller,
        bool isAuction
    ) external {
        require(
            authorizedContracts[msg.sender] || msg.sender == owner(),
            "Not authorized to record sales"
        );
        require(price > 0, "Price must be greater than 0");
        
        // Record individual token price
        priceHistory[nftContract][tokenId].push(PriceRecord({
            price: price,
            timestamp: block.timestamp,
            buyer: buyer,
            seller: seller,
            isAuction: isAuction
        }));
        
        // Update collection stats
        _updateCollectionStats(nftContract, price);
        
        // Update global stats
        totalMarketVolume += price;
        totalTransactions++;
        
        emit PriceRecorded(nftContract, tokenId, price, buyer, seller, isAuction);
    }
    
    function _updateCollectionStats(address nftContract, uint256 newPrice) private {
        CollectionStats storage stats = collectionStats[nftContract];
        
        stats.totalVolume += newPrice;
        stats.totalSales++;
        stats.lastSalePrice = newPrice;
        stats.lastSaleTime = block.timestamp;
        
        // Update floor price (simple implementation - could be more sophisticated)
        if (stats.floorPrice == 0 || newPrice < stats.floorPrice) {
            stats.floorPrice = newPrice;
        }
        
        // Update average price
        stats.averagePrice = stats.totalVolume / stats.totalSales;
        
        emit CollectionStatsUpdated(nftContract, stats.floorPrice, stats.averagePrice);
    }
    
    function getTokenPriceHistory(address nftContract, uint256 tokenId)
        external
        view
        returns (PriceRecord[] memory)
    {
        return priceHistory[nftContract][tokenId];
    }
    
    function getLatestPrice(address nftContract, uint256 tokenId)
        external
        view
        returns (uint256 price, uint256 timestamp)
    {
        PriceRecord[] memory history = priceHistory[nftContract][tokenId];
        if (history.length == 0) {
            return (0, 0);
        }
        
        PriceRecord memory latest = history[history.length - 1];
        return (latest.price, latest.timestamp);
    }
    
    function getCollectionStats(address nftContract)
        external
        view
        returns (CollectionStats memory)
    {
        return collectionStats[nftContract];
    }
    
    function getSuggestedPrice(address nftContract, uint256 tokenId)
        external
        view
        returns (uint256)
    {
        // Simple price suggestion based on collection average and token history
        CollectionStats memory stats = collectionStats[nftContract];
        PriceRecord[] memory tokenHistory = priceHistory[nftContract][tokenId];
        
        if (tokenHistory.length == 0) {
            // No history for this token, use collection average
            return stats.averagePrice;
        }
        
        // Weight recent sales more heavily
        uint256 recentPrice = tokenHistory[tokenHistory.length - 1].price;
        if (stats.averagePrice == 0) {
            return recentPrice;
        }
        
        // Return weighted average of token's last price and collection average
        return (recentPrice * 70 + stats.averagePrice * 30) / 100;
    }
    
    function getMarketTrends(address nftContract, uint256 timeframe)
        external
        view
        returns (uint256 volumeInPeriod, uint256 salesInPeriod, uint256 avgPriceInPeriod)
    {
        CollectionStats memory stats = collectionStats[nftContract];
        uint256 cutoffTime = block.timestamp - timeframe;
        
        // This is a simplified implementation
        // In a production system, you'd want to store time-based aggregations
        if (stats.lastSaleTime >= cutoffTime) {
            return (stats.totalVolume, stats.totalSales, stats.averagePrice);
        }
        
        return (0, 0, 0);
    }
    
    function getGlobalStats()
        external
        view
        returns (uint256 volume, uint256 transactions)
    {
        return (totalMarketVolume, totalTransactions);
    }
    
    function getPriceRange(address nftContract, uint256 tokenId)
        external
        view
        returns (uint256 minPrice, uint256 maxPrice)
    {
        PriceRecord[] memory history = priceHistory[nftContract][tokenId];
        if (history.length == 0) {
            return (0, 0);
        }
        
        minPrice = history[0].price;
        maxPrice = history[0].price;
        
        for (uint256 i = 1; i < history.length; i++) {
            if (history[i].price < minPrice) {
                minPrice = history[i].price;
            }
            if (history[i].price > maxPrice) {
                maxPrice = history[i].price;
            }
        }
    }
    
    function getRecentSales(address nftContract, uint256 limit)
        external
        view
        returns (uint256[] memory prices, uint256[] memory timestamps)
    {
        CollectionStats memory stats = collectionStats[nftContract];
        uint256 totalSales = stats.totalSales;
        
        if (totalSales == 0 || limit == 0) {
            return (new uint256[](0), new uint256[](0));
        }
        
        // This is a simplified implementation
        // In production, you'd want a more efficient way to get recent sales
        uint256 returnCount = totalSales > limit ? limit : totalSales;
        prices = new uint256[](returnCount);
        timestamps = new uint256[](returnCount);
        
        // For demonstration, return the last sale price and timestamp
        prices[0] = stats.lastSalePrice;
        timestamps[0] = stats.lastSaleTime;
        
        return (prices, timestamps);
    }
}