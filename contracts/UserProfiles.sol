// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/Ownable.sol";

contract UserProfiles is Ownable {
    struct Profile {
        string username;
        string bio;
        string profileImageURI;
        string websiteURL;
        bool isVerified;
        bool isActive;
        uint256 createdAt;
        uint256 totalSales;
        uint256 totalPurchases;
    }
    
    mapping(address => Profile) public profiles;
    mapping(string => address) public usernameToAddress;
    mapping(address => bool) public verificationRequests;
    
    uint256 public totalUsers;
    address[] public userAddresses;
    
    event ProfileCreated(address indexed user, string username);
    event ProfileUpdated(address indexed user);
    event VerificationRequested(address indexed user);
    event UserVerified(address indexed user, bool verified);
    event SaleRecorded(address indexed seller, uint256 amount);
    event PurchaseRecorded(address indexed buyer, uint256 amount);
    
    constructor() Ownable() {}
    
    function createProfile(
        string memory username,
        string memory bio,
        string memory profileImageURI,
        string memory websiteURL
    ) external {
        require(bytes(username).length > 0 && bytes(username).length <= 50, "Invalid username length");
        require(bytes(profiles[msg.sender].username).length == 0, "Profile already exists");
        require(usernameToAddress[username] == address(0), "Username already taken");
        
        profiles[msg.sender] = Profile({
            username: username,
            bio: bio,
            profileImageURI: profileImageURI,
            websiteURL: websiteURL,
            isVerified: false,
            isActive: true,
            createdAt: block.timestamp,
            totalSales: 0,
            totalPurchases: 0
        });
        
        usernameToAddress[username] = msg.sender;
        userAddresses.push(msg.sender);
        totalUsers++;
        
        emit ProfileCreated(msg.sender, username);
    }
    
    function updateProfile(
        string memory bio,
        string memory profileImageURI,
        string memory websiteURL
    ) external {
        require(profiles[msg.sender].isActive, "Profile does not exist");
        
        profiles[msg.sender].bio = bio;
        profiles[msg.sender].profileImageURI = profileImageURI;
        profiles[msg.sender].websiteURL = websiteURL;
        
        emit ProfileUpdated(msg.sender);
    }
    
    function requestVerification() external {
        require(profiles[msg.sender].isActive, "Profile does not exist");
        require(!profiles[msg.sender].isVerified, "Already verified");
        require(!verificationRequests[msg.sender], "Verification already requested");
        
        verificationRequests[msg.sender] = true;
        emit VerificationRequested(msg.sender);
    }
    
    function verifyUser(address user, bool verified) external onlyOwner {
        require(profiles[user].isActive, "Profile does not exist");
        require(verificationRequests[user], "No verification request found");
        
        profiles[user].isVerified = verified;
        verificationRequests[user] = false;
        
        emit UserVerified(user, verified);
    }
    
    function recordSale(address seller, uint256 amount) external {
        require(profiles[seller].isActive, "Seller profile does not exist");
        
        profiles[seller].totalSales += amount;
        emit SaleRecorded(seller, amount);
    }
    
    function recordPurchase(address buyer, uint256 amount) external {
        require(profiles[buyer].isActive, "Buyer profile does not exist");
        
        profiles[buyer].totalPurchases += amount;
        emit PurchaseRecorded(buyer, amount);
    }
    
    function getProfile(address user) external view returns (Profile memory) {
        return profiles[user];
    }
    
    function getUserByUsername(string memory username) external view returns (address) {
        return usernameToAddress[username];
    }
    
    function isUsernameAvailable(string memory username) external view returns (bool) {
        return usernameToAddress[username] == address(0);
    }
    
    function getUserStats(address user) external view returns (
        uint256 totalSales,
        uint256 totalPurchases,
        bool isVerified,
        uint256 memberSince
    ) {
        Profile memory profile = profiles[user];
        return (
            profile.totalSales,
            profile.totalPurchases,
            profile.isVerified,
            profile.createdAt
        );
    }
    
    function deactivateProfile() external {
        require(profiles[msg.sender].isActive, "Profile does not exist");
        
        profiles[msg.sender].isActive = false;
        // Note: Username remains reserved to prevent impersonation
    }
    
    function getTotalUsers() external view returns (uint256) {
        return totalUsers;
    }
    
    function getAllUsers(uint256 offset, uint256 limit) 
        external 
        view 
        returns (address[] memory) 
    {
        require(offset < userAddresses.length, "Offset out of bounds");
        
        uint256 end = offset + limit;
        if (end > userAddresses.length) {
            end = userAddresses.length;
        }
        
        address[] memory result = new address[](end - offset);
        for (uint256 i = offset; i < end; i++) {
            result[i - offset] = userAddresses[i];
        }
        
        return result;
    }
}