// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

contract Royalties is Ownable, ReentrancyGuard {
    struct RoyaltyInfo {
        address creator;
        uint256 percentage; // in basis points (100 = 1%)
        uint256 totalEarned;
        bool active;
    }
    
    mapping(address => mapping(uint256 => RoyaltyInfo)) public tokenRoyalties;
    mapping(address => uint256) public creatorEarnings;
    mapping(address => uint256) public pendingWithdrawals;
    
    uint256 public constant MAX_ROYALTY = 1000; // 10% maximum
    
    event RoyaltySet(
        address indexed nftContract,
        uint256 indexed tokenId,
        address indexed creator,
        uint256 percentage
    );
    
    event RoyaltyPaid(
        address indexed nftContract,
        uint256 indexed tokenId,
        address indexed creator,
        uint256 amount
    );
    
    event WithdrawalRequested(
        address indexed creator,
        uint256 amount
    );
    
    constructor() Ownable() {}
    
    function setRoyalty(
        address nftContract,
        uint256 tokenId,
        address creator,
        uint256 percentage
    ) external {
        require(percentage <= MAX_ROYALTY, "Royalty percentage too high");
        require(creator != address(0), "Invalid creator address");
        
        // Only contract owner or the NFT contract itself can set royalties
        require(
            msg.sender == owner() || msg.sender == nftContract,
            "Not authorized to set royalty"
        );
        
        tokenRoyalties[nftContract][tokenId] = RoyaltyInfo({
            creator: creator,
            percentage: percentage,
            totalEarned: 0,
            active: true
        });
        
        emit RoyaltySet(nftContract, tokenId, creator, percentage);
    }
    
    function payRoyalty(
        address nftContract,
        uint256 tokenId,
        uint256 saleAmount
    ) external payable nonReentrant {
        RoyaltyInfo storage royalty = tokenRoyalties[nftContract][tokenId];
        require(royalty.active, "No active royalty for this token");
        
        uint256 royaltyAmount = (saleAmount * royalty.percentage) / 10000;
        require(msg.value >= royaltyAmount, "Insufficient royalty payment");
        
        royalty.totalEarned += royaltyAmount;
        creatorEarnings[royalty.creator] += royaltyAmount;
        pendingWithdrawals[royalty.creator] += royaltyAmount;
        
        // Refund excess payment
        if (msg.value > royaltyAmount) {
            payable(msg.sender).transfer(msg.value - royaltyAmount);
        }
        
        emit RoyaltyPaid(nftContract, tokenId, royalty.creator, royaltyAmount);
    }
    
    function calculateRoyalty(
        address nftContract,
        uint256 tokenId,
        uint256 saleAmount
    ) external view returns (uint256, address) {
        RoyaltyInfo storage royalty = tokenRoyalties[nftContract][tokenId];
        if (!royalty.active) {
            return (0, address(0));
        }
        
        uint256 royaltyAmount = (saleAmount * royalty.percentage) / 10000;
        return (royaltyAmount, royalty.creator);
    }
    
    function withdrawEarnings() external nonReentrant {
        uint256 amount = pendingWithdrawals[msg.sender];
        require(amount > 0, "No earnings to withdraw");
        
        pendingWithdrawals[msg.sender] = 0;
        payable(msg.sender).transfer(amount);
        
        emit WithdrawalRequested(msg.sender, amount);
    }
    
    function getCreatorStats(address creator)
        external
        view
        returns (uint256 totalEarned, uint256 pendingAmount)
    {
        return (creatorEarnings[creator], pendingWithdrawals[creator]);
    }
    
    function getRoyaltyInfo(address nftContract, uint256 tokenId)
        external
        view
        returns (RoyaltyInfo memory)
    {
        return tokenRoyalties[nftContract][tokenId];
    }
    
    function updateRoyaltyStatus(
        address nftContract,
        uint256 tokenId,
        bool active
    ) external {
        RoyaltyInfo storage royalty = tokenRoyalties[nftContract][tokenId];
        require(
            msg.sender == owner() || msg.sender == royalty.creator,
            "Not authorized"
        );
        
        royalty.active = active;
    }
    
    function emergencyWithdraw() external onlyOwner {
        payable(owner()).transfer(address(this).balance);
    }
}