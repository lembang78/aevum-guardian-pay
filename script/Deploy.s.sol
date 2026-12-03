// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {GuardianVault} from "../src/GuardianVault.sol";

contract Deploy is Script {
    function run() external {
        address tusd8 = vm.envAddress("TUSD8_ADDRESS");
        uint256 pk = vm.envUint("OWNER_PRIVATE_KEY");
        vm.startBroadcast(pk);
        GuardianVault vault = new GuardianVault(tusd8);
        vm.stopBroadcast();
        // forge script prints the deployed address; record it in README + docs/addresses.md
        vault;
    }
}
