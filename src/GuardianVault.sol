// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

/// @title GuardianVault — session-key invoice payer with on-chain spending limits
/// @notice Owner funds the vault with tUSD8 and sets a policy. A scoped agent
///         session key can only pay allowlisted vendors within per-tx and daily
///         caps before expiry. Every refusal comes from this contract, not from
///         agent-side checks. Owner can revoke the session key instantly.
contract GuardianVault {
    IERC20 public immutable token;
    address public immutable owner;
    address public agent;

    uint256 public perTxCap;
    uint256 public dailyCap;
    uint256 public expiry;
    bool public revoked;

    uint256 public spentToday;
    uint256 public dayIndex;

    mapping(address => bool) public isVendor;
    mapping(bytes32 => bool) public usedInvoice;

    event Deposited(address indexed from, uint256 amount);
    event Withdrawn(address indexed to, uint256 amount);
    event PolicySet(uint256 perTxCap, uint256 dailyCap, uint256 expiry);
    event AgentSet(address indexed agent);
    event VendorAdded(address indexed vendor, bytes32 nameHash);
    event VendorRemoved(address indexed vendor);
    event InvoicePaid(address indexed vendor, uint256 amount, bytes32 indexed invoiceHash);
    event AgentRevoked();

    error NotOwner();
    error NotAgent();
    error Revoked();
    error SessionExpired();
    error NotAllowlisted();
    error OverPerTxCap();
    error OverDailyCap();
    error InvoiceReplayed();
    error TransferFailed();
    error ZeroAmount();

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    constructor(address _token) {
        token = IERC20(_token);
        owner = msg.sender;
    }

    function deposit(uint256 amount) external {
        if (amount == 0) revert ZeroAmount();
        if (!token.transferFrom(msg.sender, address(this), amount)) revert TransferFailed();
        emit Deposited(msg.sender, amount);
    }

    function withdraw(uint256 amount) external onlyOwner {
        if (amount == 0) revert ZeroAmount();
        if (!token.transfer(owner, amount)) revert TransferFailed();
        emit Withdrawn(owner, amount);
    }

    function setPolicy(uint256 _perTxCap, uint256 _dailyCap, uint256 _expiry) external onlyOwner {
        perTxCap = _perTxCap;
        dailyCap = _dailyCap;
        expiry = _expiry;
        emit PolicySet(_perTxCap, _dailyCap, _expiry);
    }

    function setAgent(address _agent) external onlyOwner {
        agent = _agent;
        revoked = false;
        emit AgentSet(_agent);
    }

    function addVendor(address vendor, bytes32 nameHash) external onlyOwner {
        isVendor[vendor] = true;
        emit VendorAdded(vendor, nameHash);
    }

    function removeVendor(address vendor) external onlyOwner {
        isVendor[vendor] = false;
        emit VendorRemoved(vendor);
    }

    function revokeAgent() external onlyOwner {
        revoked = true;
        emit AgentRevoked();
    }

    function payInvoice(address vendor, uint256 amount, bytes32 invoiceHash) external {
        if (msg.sender != agent) revert NotAgent();
        if (revoked) revert Revoked();
        if (block.timestamp > expiry) revert SessionExpired();
        if (!isVendor[vendor]) revert NotAllowlisted();
        if (amount == 0) revert ZeroAmount();
        if (amount > perTxCap) revert OverPerTxCap();
        if (usedInvoice[invoiceHash]) revert InvoiceReplayed();

        uint256 today = block.timestamp / 1 days;
        if (today != dayIndex) {
            dayIndex = today;
            spentToday = 0;
        }
        if (spentToday + amount > dailyCap) revert OverDailyCap();

        usedInvoice[invoiceHash] = true;
        spentToday += amount;
        if (!token.transfer(vendor, amount)) revert TransferFailed();
        emit InvoicePaid(vendor, amount, invoiceHash);
    }

    function remainingToday() external view returns (uint256) {
        uint256 today = block.timestamp / 1 days;
        uint256 spent = today == dayIndex ? spentToday : 0;
        return dailyCap > spent ? dailyCap - spent : 0;
    }
}
