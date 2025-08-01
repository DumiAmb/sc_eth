// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/FiatTokenV1.sol";

contract DeployScript is Script {
    function run() external {
        vm.startBroadcast();

        FiatTokenV1 token = new FiatTokenV1();
        address masterMinter = 0xDFbC5c7D980121760847537A187e10A8Fcf09697;
        address owner = 0xDFbC5c7D980121760847537A187e10A8Fcf09697;
        token.initialize("Token", "TKN", 8, "USD", masterMinter, owner, owner, owner);

        vm.stopBroadcast();
    }
}