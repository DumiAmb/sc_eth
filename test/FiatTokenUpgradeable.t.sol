// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/FiatTokenV1.sol";
import "../src/FiatTokenV2.sol";
import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

contract FiatTokenUpgradeTest is Test {
    FiatTokenV1 public fiat;
    address public proxyAddr;

    address owner = address(this);
    address masterMinter = address(0x123);
    address minter = address(0x456);
    address user = address(0x789);
    address spender = address(0x134);
    address blacklister = address(0x124);
    address pauser = address(0x125);

    function setUp() public {
        FiatTokenV1 logic = new FiatTokenV1();

        bytes memory data = abi.encodeWithSignature(
    "initialize(string,string,uint8,string,address,address,address,address)",
    "MyToken", "MTK", 8, "USD",
    masterMinter, owner, blacklister, pauser
);

        ERC1967Proxy proxy = new ERC1967Proxy(address(logic), data);
        proxyAddr = address(proxy);

        fiat = FiatTokenV1(proxyAddr);
    }

    function testInitialState() public {
        assertEq(fiat.name(), "MyToken");
        assertEq(fiat.version(), "v1");
    }

    function testUpgrade() public {
        FiatTokenV2 newImpl = new FiatTokenV2();

        vm.prank(owner);
        fiat.upgradeToAndCall(address(newImpl), "");
        assertEq(fiat.version(), "v2");
    }

    function testUpgradeFailsIfNotOwner() public {
        FiatTokenV2 newImpl = new FiatTokenV2();
        vm.prank(user);
        vm.expectRevert();
        fiat.upgradeToAndCall(address(newImpl), "");
    }

    function testStatePreservedAfterUpgrade() public {
        vm.prank(masterMinter);
        fiat.configureMinter(minter, 1_000_000);

        vm.prank(minter);
        fiat.mint(user, 500_000);

        assertEq(fiat.balanceOf(user), 500_000);

        FiatTokenV2 newImpl = new FiatTokenV2();
        vm.prank(owner);
        fiat.upgradeToAndCall(address(newImpl), "");

        assertEq(fiat.balanceOf(user), 500_000);
    }
}