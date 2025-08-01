// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./FiatTokenV1.sol";

contract FiatTokenV2 is FiatTokenV1 {
    function version() public pure override returns (string memory) {
        return "v2";
    }
}