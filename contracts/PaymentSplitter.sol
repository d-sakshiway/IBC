// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

contract PaymentSplitter is Ownable, ReentrancyGuard {
    struct Split {
        address payee;
        uint256 shares; // in basis points (100 = 1%)
    }
    
    struct PaymentPlan {
        Split[] splits;
        bool active;
        uint256 totalShares;
        string description;
    }
    
    // NFT contract => token ID => payment plan
    mapping(address => mapping(uint256 => PaymentPlan)) public paymentPlans;
    
    // Track individual earnings
    mapping(address => uint256) public earnings;
    mapping(address => uint256) public withdrawn;
    
    // Global stats
    uint256 public totalDistributed;
    uint256 public totalWithdrawn;
    
    event PaymentPlanCreated(
        address indexed nftContract,
        uint256 indexed tokenId,
        address[] payees,
        uint256[] shares
    );
    
    event PaymentSplit(
        address indexed nftContract,
        uint256 indexed tokenId,
        uint256 totalAmount,
        uint256 timestamp
    );
    
    event PaymentDistributed(
        address indexed payee,
        uint256 amount
    );
    
    event EarningsWithdrawn(
        address indexed payee,
        uint256 amount
    );
    
    constructor() Ownable() {}
    
    function createPaymentPlan(
        address nftContract,
        uint256 tokenId,
        address[] memory payees,
        uint256[] memory shares,
        string memory description
    ) external {
        _createPaymentPlan(nftContract, tokenId, payees, shares, description);
    }
    
    function _createPaymentPlan(
        address nftContract,
        uint256 tokenId,
        address[] memory payees,
        uint256[] memory shares,
        string memory description
    ) internal {
        require(payees.length == shares.length, "Arrays length mismatch");
        require(payees.length > 0 && payees.length <= 10, "Invalid number of payees");
        
        uint256 totalShares = 0;
        for (uint256 i = 0; i < shares.length; i++) {
            require(payees[i] != address(0), "Invalid payee address");
            require(shares[i] > 0, "Share must be greater than 0");
            totalShares += shares[i];
        }
        
        require(totalShares == 10000, "Total shares must equal 100%"); // 10000 basis points = 100%
        
        PaymentPlan storage plan = paymentPlans[nftContract][tokenId];
        plan.active = true;
        plan.totalShares = totalShares;
        plan.description = description;
        
        // Clear existing splits
        delete plan.splits;
        
        // Add new splits
        for (uint256 i = 0; i < payees.length; i++) {
            plan.splits.push(Split({
                payee: payees[i],
                shares: shares[i]
            }));
        }
        
        emit PaymentPlanCreated(nftContract, tokenId, payees, shares);
    }
    
    function splitPayment(
        address nftContract,
        uint256 tokenId
    ) external payable nonReentrant {
        require(msg.value > 0, "No payment to split");
        
        PaymentPlan storage plan = paymentPlans[nftContract][tokenId];
        require(plan.active, "No active payment plan for this token");
        
        uint256 totalAmount = msg.value;
        
        for (uint256 i = 0; i < plan.splits.length; i++) {
            Split memory split = plan.splits[i];
            uint256 payeeAmount = (totalAmount * split.shares) / plan.totalShares;
            
            earnings[split.payee] += payeeAmount;
            
            emit PaymentDistributed(split.payee, payeeAmount);
        }
        
        totalDistributed += totalAmount;
        
        emit PaymentSplit(nftContract, tokenId, totalAmount, block.timestamp);
    }
    
    function withdrawEarnings() external nonReentrant {
        uint256 amount = earnings[msg.sender];
        require(amount > 0, "No earnings to withdraw");
        
        earnings[msg.sender] = 0;
        withdrawn[msg.sender] += amount;
        totalWithdrawn += amount;
        
        payable(msg.sender).transfer(amount);
        
        emit EarningsWithdrawn(msg.sender, amount);
    }
    
    function getPaymentPlan(address nftContract, uint256 tokenId)
        external
        view
        returns (
            address[] memory payees,
            uint256[] memory shares,
            bool active,
            string memory description
        )
    {
        PaymentPlan storage plan = paymentPlans[nftContract][tokenId];
        
        payees = new address[](plan.splits.length);
        shares = new uint256[](plan.splits.length);
        
        for (uint256 i = 0; i < plan.splits.length; i++) {
            payees[i] = plan.splits[i].payee;
            shares[i] = plan.splits[i].shares;
        }
        
        return (payees, shares, plan.active, plan.description);
    }
    
    function getEarningsInfo(address payee)
        external
        view
        returns (uint256 available, uint256 _totalWithdrawn)
    {
        return (earnings[payee], withdrawn[payee]);
    }
    
    function updatePaymentPlan(
        address nftContract,
        uint256 tokenId,
        address[] memory payees,
        uint256[] memory shares,
        string memory description
    ) external {
        PaymentPlan storage plan = paymentPlans[nftContract][tokenId];
        
        // Only allow update if sender is one of the current payees or contract owner
        bool authorized = false;
        if (msg.sender == owner()) {
            authorized = true;
        } else {
            for (uint256 i = 0; i < plan.splits.length; i++) {
                if (plan.splits[i].payee == msg.sender) {
                    authorized = true;
                    break;
                }
            }
        }
        
        require(authorized, "Not authorized to update payment plan");
        
        _createPaymentPlan(nftContract, tokenId, payees, shares, description);
    }
    
    function deactivatePaymentPlan(address nftContract, uint256 tokenId) external {
        PaymentPlan storage plan = paymentPlans[nftContract][tokenId];
        
        // Only allow deactivation by payees or contract owner
        bool authorized = false;
        if (msg.sender == owner()) {
            authorized = true;
        } else {
            for (uint256 i = 0; i < plan.splits.length; i++) {
                if (plan.splits[i].payee == msg.sender) {
                    authorized = true;
                    break;
                }
            }
        }
        
        require(authorized, "Not authorized to deactivate payment plan");
        plan.active = false;
    }
    
    function calculateSplit(address nftContract, uint256 tokenId, uint256 amount)
        external
        view
        returns (address[] memory payees, uint256[] memory amounts)
    {
        PaymentPlan storage plan = paymentPlans[nftContract][tokenId];
        require(plan.active, "No active payment plan");
        
        payees = new address[](plan.splits.length);
        amounts = new uint256[](plan.splits.length);
        
        for (uint256 i = 0; i < plan.splits.length; i++) {
            payees[i] = plan.splits[i].payee;
            amounts[i] = (amount * plan.splits[i].shares) / plan.totalShares;
        }
        
        return (payees, amounts);
    }
    
    function getGlobalStats()
        external
        view
        returns (uint256 distributed, uint256 withdrawnTotal)
    {
        return (totalDistributed, totalWithdrawn);
    }
    
    // Emergency function to withdraw contract balance (only owner)
    function emergencyWithdraw() external onlyOwner {
        payable(owner()).transfer(address(this).balance);
    }
    
    // Function to check if a token has an active payment plan
    function hasPaymentPlan(address nftContract, uint256 tokenId)
        external
        view
        returns (bool)
    {
        return paymentPlans[nftContract][tokenId].active;
    }
}