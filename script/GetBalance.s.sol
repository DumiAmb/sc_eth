// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "../src/FiatTokenV1.sol";

contract GetBalance is Script {
    function run() external view {
        // Replace with the deployed contract address
        address deployedAddress = 0x959922bE3CAee4b8Cd9a407cc3ac1C251C2007B1;

        FiatTokenV1 token = FiatTokenV1(deployedAddress);

        address target = msg.sender;
        uint256 balance = token.balanceOf(target);

        console.log("Balance of target:", target);
        console.log("Token Balance:", balance);
    }
}