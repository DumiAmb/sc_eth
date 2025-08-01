// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "../src/FiatTokenV1.sol";

contract GetSupply is Script {
    function run() external view {
        // Replace with the deployed contract address
        address deployedAddress = 0x2279B7A0a67DB372996a5FaB50D91eAA73d2eBe6;

        FiatTokenV1 token = FiatTokenV1(deployedAddress);

        uint256 supply = token.totalSupply();

        console.log("Total Supply:", supply);
    }
}
