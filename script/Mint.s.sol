// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "../src/FiatTokenV1.sol";

contract Mint is Script {
    function run() external {
        vm.startBroadcast();

        address deployedAddress = 0x959922bE3CAee4b8Cd9a407cc3ac1C251C2007B1;
        FiatTokenV1 token = FiatTokenV1(deployedAddress);

        uint256 amount = 1000 * 10 ** 8;
        address recipient = msg.sender;

        token.mint(recipient, amount);

        vm.stopBroadcast();
    }
}
