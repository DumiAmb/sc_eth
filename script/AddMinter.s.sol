// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "../src/FiatTokenV1.sol";

contract AddMinter is Script {
    address public deployedAddress = 0x959922bE3CAee4b8Cd9a407cc3ac1C251C2007B1;
    address public minter = 0xd0145b28B6acCE532BC987A93456Ba4426016236;

    uint256 public allowance = 500000000000;

    function run() external {
        vm.startBroadcast();
        // Replace with the deployed contract address
       
        FiatTokenV1 token = FiatTokenV1(deployedAddress);

        token.configureMinter(minter, allowance);

        vm.stopBroadcast();
    }
}