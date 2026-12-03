// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {GuardianVault} from "../src/GuardianVault.sol";

contract MockERC20 {
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    function mint(address to, uint256 amount) external { balanceOf[to] += amount; }
    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount; return true;
    }
    function transfer(address to, uint256 amount) external returns (bool) {
        require(balanceOf[msg.sender] >= amount, "bal");
        balanceOf[msg.sender] -= amount; balanceOf[to] += amount; return true;
    }
    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        require(balanceOf[from] >= amount && allowance[from][msg.sender] >= amount, "allow");
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount; balanceOf[to] += amount; return true;
    }
}

contract GuardianVaultTest is Test {
    MockERC20 token;
    GuardianVault vault;
    address owner = address(this);
    address agent = makeAddr("agent");
    address vendorA = makeAddr("vendorA");
    address vendorB = makeAddr("vendorB");
    address stranger = makeAddr("stranger");

    function setUp() public {
        token = new MockERC20();
        vault = new GuardianVault(address(token));
        token.mint(owner, 1000e6);
        token.approve(address(vault), 1000e6);
        vault.deposit(100e6);
        vault.setAgent(agent);
        vault.setPolicy(10e6, 25e6, block.timestamp + 1 days);
        vault.addVendor(vendorA, keccak256("hosting"));
        vault.addVendor(vendorB, keccak256("api"));
    }

    function test_PayWithinCaps() public {
        vm.prank(agent);
        vault.payInvoice(vendorA, 8e6, keccak256("inv-1"));
        assertEq(token.balanceOf(vendorA), 8e6);
        assertEq(vault.remainingToday(), 17e6);
    }

    function test_RevertOverPerTxCap() public {
        vm.prank(agent);
        vm.expectRevert(GuardianVault.OverPerTxCap.selector);
        vault.payInvoice(vendorA, 50e6, keccak256("inv-big"));
    }

    function test_RevertOverDailyCap() public {
        vm.startPrank(agent);
        vault.payInvoice(vendorA, 10e6, keccak256("a"));
        vault.payInvoice(vendorB, 10e6, keccak256("b"));
        vm.expectRevert(GuardianVault.OverDailyCap.selector);
        vault.payInvoice(vendorA, 9e6, keccak256("c"));
        vm.stopPrank();
    }

    function test_RevertNotAllowlisted() public {
        vm.prank(agent);
        vm.expectRevert(GuardianVault.NotAllowlisted.selector);
        vault.payInvoice(stranger, 1e6, keccak256("x"));
    }

    function test_RevertAfterRevoke() public {
        vault.revokeAgent();
        vm.prank(agent);
        vm.expectRevert(GuardianVault.Revoked.selector);
        vault.payInvoice(vendorA, 1e6, keccak256("y"));
    }

    function test_RevertExpired() public {
        vm.warp(block.timestamp + 2 days);
        vm.prank(agent);
        vm.expectRevert(GuardianVault.SessionExpired.selector);
        vault.payInvoice(vendorA, 1e6, keccak256("z"));
    }

    function test_RevertReplay() public {
        vm.startPrank(agent);
        vault.payInvoice(vendorA, 5e6, keccak256("dup"));
        vm.expectRevert(GuardianVault.InvoiceReplayed.selector);
        vault.payInvoice(vendorA, 5e6, keccak256("dup"));
        vm.stopPrank();
    }

    function test_OnlyAgentCanPay() public {
        vm.prank(stranger);
        vm.expectRevert(GuardianVault.NotAgent.selector);
        vault.payInvoice(vendorA, 1e6, keccak256("n"));
    }

    function test_OnlyOwnerCanSetPolicy() public {
        vm.prank(stranger);
        vm.expectRevert(GuardianVault.NotOwner.selector);
        vault.setPolicy(1, 1, 1);
    }

    function test_DailyReset() public {
        vm.prank(agent);
        vault.payInvoice(vendorA, 10e6, keccak256("d1"));
        vm.warp(block.timestamp + 1 days);
        assertEq(vault.remainingToday(), 25e6);
    }
}
