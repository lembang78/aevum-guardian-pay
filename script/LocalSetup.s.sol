// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {GuardianVault} from "../src/GuardianVault.sol";
import {MockERC20} from "../test/GuardianVault.t.sol";

/// Local anvil proof setup: mock token + vault, deposit 5, policy 2/4 (scaled
/// for the 5 tUSD8 Discord faucet), allowlist the demo vendor addresses.
/// Anvil default keys only — never use on a real network.
contract LocalSetup is Script {
    function run() external {
        uint256 ownerPk = vm.envUint("OWNER_PK");
        address agent = vm.envAddress("AGENT_ADDR");
        vm.startBroadcast(ownerPk);
        MockERC20 mock = new MockERC20();
        GuardianVault vault = new GuardianVault(address(mock));
        mock.mint(vm.addr(ownerPk), 5e6);
        mock.approve(address(vault), 5e6);
        vault.deposit(5e6);
        vault.setAgent(agent);
        vault.setPolicy(2e6, 4e6, block.timestamp + 1 days);
        vault.addVendor(address(0x1), keccak256("hosting"));
        vault.addVendor(address(0x2), keccak256("api"));
        vm.stopBroadcast();
    }
}
