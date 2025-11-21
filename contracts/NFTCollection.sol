// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract NFTCollection is ERC721, ERC721URIStorage, Ownable {
    uint256 private _tokenIds;
    
    string public collectionName;
    string public collectionSymbol;
    uint256 public maxSupply;
    uint256 public mintPrice;
    
    mapping(uint256 => address) public tokenCreators;
    mapping(uint256 => uint256) public tokenRoyalties; // in basis points (100 = 1%)
    
    event NFTMinted(uint256 indexed tokenId, address indexed creator, string tokenURI, uint256 royalty);
    
    constructor(
        string memory _name,
        string memory _symbol,
        uint256 _maxSupply,
        uint256 _mintPrice
    ) ERC721(_name, _symbol) Ownable() {
        collectionName = _name;
        collectionSymbol = _symbol;
        maxSupply = _maxSupply;
        mintPrice = _mintPrice;
    }
    
    function mintNFT(
        address to,
        string memory _tokenURI,
        uint256 royaltyPercentage
    ) public payable returns (uint256) {
        require(msg.value >= mintPrice, "Insufficient payment");
        require(_tokenIds < maxSupply, "Max supply reached");
        require(royaltyPercentage <= 1000, "Royalty cannot exceed 10%"); // Max 10%
        
        _tokenIds++;
        uint256 newTokenId = _tokenIds;
        
        _mint(to, newTokenId);
        _setTokenURI(newTokenId, _tokenURI);
        
        tokenCreators[newTokenId] = to;
        tokenRoyalties[newTokenId] = royaltyPercentage * 100; // Convert to basis points
        
        emit NFTMinted(newTokenId, to, _tokenURI, royaltyPercentage);
        return newTokenId;
    }
    
    function getTokenCreator(uint256 tokenId) public view returns (address) {
        return tokenCreators[tokenId];
    }
    
    function getTokenRoyalty(uint256 tokenId) public view returns (uint256) {
        return tokenRoyalties[tokenId];
    }
    
    function totalSupply() public view returns (uint256) {
        return _tokenIds;
    }
    
    function withdrawFunds() external onlyOwner {
        payable(owner()).transfer(address(this).balance);
    }
    
    // Override functions for ERC721URIStorage
    function tokenURI(uint256 tokenId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (string memory)
    {
        return super.tokenURI(tokenId);
    }
    
    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
    
    function _burn(uint256 tokenId) internal override(ERC721, ERC721URIStorage) {
        super._burn(tokenId);
    }
}