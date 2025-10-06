// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract SupplyChain {
    uint256 private productIds; // simple counter

    address public owner;

    // Simple role mappings
    mapping(address => bool) public isSupplier;
    mapping(address => bool) public isManufacturer;
    mapping(address => bool) public isDistributor;
    mapping(address => bool) public isRetailer;

    struct Product {
        uint256 id;
        string name;
        address currentOwner;
        string latestIpfsHash;
        uint256 createdAt;
        bool exists;
    }

    mapping(uint256 => Product) public products;
    mapping(uint256 => mapping(address => bool)) private accessGrants;
    mapping(uint256 => mapping(address => bytes)) public encryptedKeys;

    event ProductCreated(
        uint256 indexed productId,
        string name,
        address indexed owner,
        string ipfsHash,
        uint256 timestamp
    );
    event OwnershipTransferred(
        uint256 indexed productId,
        address indexed from,
        address indexed to,
        uint256 timestamp
    );
    event IpfsHashUpdated(uint256 indexed productId, string ipfsHash, uint256 timestamp);
    event AccessGranted(
        uint256 indexed productId,
        address indexed grantee,
        address indexed granter,
        uint256 timestamp
    );
    event AccessRevoked(
        uint256 indexed productId,
        address indexed grantee,
        address indexed revoker,
        uint256 timestamp
    );
    event RoleGranted(address indexed account, string role);
    event RoleRevoked(address indexed account, string role);

    modifier onlyExisting(uint256 productId) {
        require(products[productId].exists, "Product does not exist");
        _;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "Only contract owner can do this");
        _;
    }

    modifier onlySupplier() {
        require(isSupplier[msg.sender], "Only suppliers allowed");
        _;
    }

    constructor(address _owner) {
        owner = _owner == address(0) ? msg.sender : _owner;
    }

    // Role management
    function grantRole(address account, string calldata role) external onlyOwner {
        bytes32 r = keccak256(bytes(role));
        if (r == keccak256("supplier")) {
            isSupplier[account] = true;
        } else if (r == keccak256("manufacturer")) {
            isManufacturer[account] = true;
        } else if (r == keccak256("distributor")) {
            isDistributor[account] = true;
        } else if (r == keccak256("retailer")) {
            isRetailer[account] = true;
        } else {
            revert("Invalid role");
        }
        emit RoleGranted(account, role);
    }

    function revokeRole(address account, string calldata role) external onlyOwner {
        bytes32 r = keccak256(bytes(role));
        if (r == keccak256("supplier")) {
            isSupplier[account] = false;
        } else if (r == keccak256("manufacturer")) {
            isManufacturer[account] = false;
        } else if (r == keccak256("distributor")) {
            isDistributor[account] = false;
        } else if (r == keccak256("retailer")) {
            isRetailer[account] = false;
        } else {
            revert("Invalid role");
        }
        emit RoleRevoked(account, role);
    }

    // Product creation
    function createProduct(
        string calldata name,
        string calldata ipfsHash
    ) external onlySupplier returns (uint256) {
        productIds++;
        uint256 newId = productIds;
        products[newId] = Product({
            id: newId,
            name: name,
            currentOwner: msg.sender,
            latestIpfsHash: ipfsHash,
            createdAt: block.timestamp,
            exists: true
        });
        emit ProductCreated(newId, name, msg.sender, ipfsHash, block.timestamp);
        return newId;
    }

    // Ownership transfer
    function transferOwnership(uint256 productId, address to) external onlyExisting(productId) {
        Product storage p = products[productId];
        require(msg.sender == p.currentOwner, "Only current owner can transfer");
        address prev = p.currentOwner;
        p.currentOwner = to;
        emit OwnershipTransferred(productId, prev, to, block.timestamp);
    }

    // Update IPFS hash
    function updateIpfsHash(uint256 productId, string calldata ipfsHash) external onlyExisting(productId) {
        Product storage p = products[productId];
        require(
            msg.sender == p.currentOwner || isManufacturer[msg.sender] || isDistributor[msg.sender],
            "Not authorized"
        );
        p.latestIpfsHash = ipfsHash;
        emit IpfsHashUpdated(productId, ipfsHash, block.timestamp);
    }

    // Access control
    function grantAccess(
        uint256 productId,
        address grantee,
        bytes calldata encryptedSymmetricKey
    ) external onlyExisting(productId) {
        Product storage p = products[productId];
        require(
            msg.sender == p.currentOwner || msg.sender == owner,
            "Only owner or admin can grant"
        );
        accessGrants[productId][grantee] = true;
        if (encryptedSymmetricKey.length > 0) {
            encryptedKeys[productId][grantee] = encryptedSymmetricKey;
        }
        emit AccessGranted(productId, grantee, msg.sender, block.timestamp);
    }

    function revokeAccess(uint256 productId, address grantee) external onlyExisting(productId) {
        Product storage p = products[productId];
        require(
            msg.sender == p.currentOwner || msg.sender == owner,
            "Only owner or admin can revoke"
        );
        accessGrants[productId][grantee] = false;
        delete encryptedKeys[productId][grantee];
        emit AccessRevoked(productId, grantee, msg.sender, block.timestamp);
    }

    function hasAccess(uint256 productId, address who) public view onlyExisting(productId) returns (bool) {
        Product memory p = products[productId];
        if (who == p.currentOwner) return true;
        return accessGrants[productId][who];
    }

    function getIpfsHash(uint256 productId) external view onlyExisting(productId) returns (string memory) {
        require(hasAccess(productId, msg.sender), "Access denied");
        return products[productId].latestIpfsHash;
    }

    function getEncryptedKey(uint256 productId) external view onlyExisting(productId) returns (bytes memory) {
        require(hasAccess(productId, msg.sender), "Access denied");
        return encryptedKeys[productId][msg.sender];
    }

    function totalProducts() external view returns (uint256) {
        return productIds;
    }
}
