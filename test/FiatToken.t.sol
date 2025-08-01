// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/FiatTokenV1.sol";

contract FiatTokenTest is Test {
    FiatTokenV1 token;

    address owner = address(this);
    address masterMinter = address(0x123);
    address minter = address(0x456);
    address user = address(0x789);
    address spender = address(0x134);
    address blacklister = address(0x124);
    address pauser = address(0x125);

    function setUp() public {
        token = new FiatTokenV1();

        // Initialize contract with master minter
        token.initialize("MyToken", "MTK", 8, "USD", masterMinter, owner, blacklister, pauser);
    }

    function testInitializeCannotBeCalledTwice() public {
        vm.expectRevert("InvalidInitialization()");
        token.initialize("Again", "FAIL", 8, "USD", masterMinter, owner, blacklister, pauser);
    }

    function testOnlyOwnerCanTransferOwnership() public {

        // Unauthorized user tries to transfer ownership
        vm.prank(minter);
        vm.expectRevert("OwnableUnauthorizedAccount(0x0000000000000000000000000000000000000456)");
        token.transferOwnership(address(0xBEEF));

        // Owner successfully transfers ownership
        vm.prank(owner);
        token.transferOwnership(address(0xBEEF));
        assertEq(token.owner(), address(0xBEEF));
    }

    function testCannotTransferOwnershipToZeroAddress() public {

        vm.prank(owner);
        vm.expectRevert("OwnableInvalidOwner(0x0000000000000000000000000000000000000000)");
        token.transferOwnership(address(0));
    }


    function testOnlyMasterMinterCanConfigureMinter() public {
        vm.prank(minter);
        vm.expectRevert("FiatToken: caller is not the masterMinter");
        token.configureMinter(minter, 1000);

        vm.prank(masterMinter);
        bool success = token.configureMinter(minter, 1000);
        assertTrue(success);
        assertEq(token.minterAllowance(minter), 1000);
        assertTrue(token.isMinter(minter));
    }

    function testMintFailsIfNotMinter() public {
        vm.prank(user);
        vm.expectRevert("FiatToken: caller is not a minter");
        token.mint(user, 100);
    }

    function testMinterCanMintWithinAllowance() public {
        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);

        vm.prank(minter);
        bool minted = token.mint(user, 500);
        assertTrue(minted);
        assertEq(token.balanceOf(user), 500);
        assertEq(token.minterAllowance(minter), 500);
        assertEq(token.totalSupply(), 500);
    }

    function testMinterCannotMintOverAllowance() public {
        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);

        vm.prank(minter);
        vm.expectRevert("FiatToken: mint amount exceed minterAllowance");
        token.mint(user, 1500);
    }

    function testRemoveMinter() public {
        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);

        vm.prank(minter);
        vm.expectRevert("FiatToken: caller is not the masterMinter");
        token.removeMinter(minter);

        vm.prank(masterMinter);
        bool removed = token.removeMinter(minter);
        assertTrue(removed);
        assertFalse(token.isMinter(minter));
        assertEq(token.minterAllowance(minter), 0);

        vm.prank(minter);
        vm.expectRevert("FiatToken: caller is not a minter");
        token.mint(user, 100);
    }

    function testBurnFunctionality() public {
        // Setup: configure minter and mint tokens to it
        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);

        vm.prank(minter);
        token.mint(minter, 1000);
        assertEq(token.balanceOf(minter), 1000);
        assertEq(token.totalSupply(), 1000);

        // Fails: non-minter tries to burn
        vm.prank(user);
        vm.expectRevert("FiatToken: caller is not a minter");
        token.burn(100);

        // Fails: burn more than balance
        vm.prank(minter);
        vm.expectRevert("FiatToken: burn amount exceeds balance");
        token.burn(2000);

        // Fails: burn zero
        vm.prank(minter);
        vm.expectRevert("FiatToken: burn account not greater than 0");
        token.burn(0);

        // Succeeds: burn valid amount
        vm.prank(minter);
        token.burn(300);
        assertEq(token.balanceOf(minter), 700);
        assertEq(token.totalSupply(), 700);
    }

    function testTransferSuccess() public {
        // Setup: masterMinter configures and mints to minter
        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);

        vm.prank(minter);
        token.mint(minter, 1000);

        // Transfer from minter to user
        vm.prank(minter);
        bool success = token.transfer(user, 500);

        assertTrue(success);
        assertEq(token.balanceOf(minter), 500);
        assertEq(token.balanceOf(user), 500);
    }

    function testTransferFailsInsufficientBalance() public {
        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);

        vm.prank(minter);
        token.mint(minter, 300);

        vm.prank(minter);
        vm.expectRevert("ERC20: transfer amount exceeds balance");
        token.transfer(user, 400);
    }

    function testTransferFailsToZeroAddress() public {
        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);

        vm.prank(minter);
        token.mint(minter, 100);

        vm.prank(minter);
        vm.expectRevert("ERC20: transfer to the zero address");
        token.transfer(address(0), 50);
    }

    function testTransferFromFailsOverAllowance() public {
        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);

        vm.prank(minter);
        token.mint(user, 100);

        vm.prank(user);
        token.approve(spender, 50);

        vm.prank(spender);
        vm.expectRevert("ERC20: transfer amount exceeds allowance");
        token.transferFrom(user, minter, 60);
    }

    function testTransferFromSuccess() public {
        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);

        vm.prank(minter);
        token.mint(user, 500);

        // User approves spender
        vm.prank(user);
        token.approve(spender, 200);

        // Spender transfers from user to minter
        vm.prank(spender);
        bool success = token.transferFrom(user, minter, 200);

        assertTrue(success);
        assertEq(token.balanceOf(user), 300);
        assertEq(token.balanceOf(minter), 200);
        assertEq(token.allowance(user, spender), 0);
    }

        function testOnlyBlacklisterCanBlacklist() public {
        vm.prank(user);
        vm.expectRevert("Blacklistable: caller is not the blacklister");
        token.blacklist(user);

        vm.prank(blacklister);
        token.blacklist(user);
        assertTrue(token.isBlacklisted(user));
    }

    function testOnlyBlacklisterCanUnblacklist() public {
        vm.prank(blacklister);
        token.blacklist(user);

        vm.prank(user);
        vm.expectRevert("Blacklistable: caller is not the blacklister");
        token.unBlacklist(user);

        vm.prank(blacklister);
        token.unBlacklist(user);
        assertFalse(token.isBlacklisted(user));
    }

    function testUpdateBlacklisterOnlyOwner() public {
        address newBlacklister = address(0xDEAD);

        vm.prank(user);
        vm.expectRevert("OwnableUnauthorizedAccount(0x0000000000000000000000000000000000000789)");
        token.updateBlacklister(newBlacklister);

        vm.prank(owner);
        token.updateBlacklister(newBlacklister);
        assertEq(token.blacklister(), newBlacklister);
    }

    function testUpdateBlacklisterCannotBeZeroAddress() public {
        vm.prank(owner);
        vm.expectRevert("Blacklistable: new blacklister is the zero address");
        token.updateBlacklister(address(0));
    }

    function testTransferFailsIfSenderIsBlacklisted() public {
        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);
        vm.prank(minter);
        token.mint(minter, 1000);

        vm.prank(blacklister);
        token.blacklist(minter);

        vm.prank(minter);
        vm.expectRevert("Blacklistable: account is blacklisted");
        token.transfer(user, 100);
    }

    function testTransferFailsIfRecipientIsBlacklisted() public {
        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);
        vm.prank(minter);
        token.mint(minter, 1000);

        vm.prank(blacklister);
        token.blacklist(user);

        vm.prank(minter);
        vm.expectRevert("Blacklistable: account is blacklisted");
        token.transfer(user, 100);
    }

    function testApproveFailsIfSpenderBlacklisted() public {
        vm.prank(blacklister);
        token.blacklist(spender);

        vm.expectRevert("Blacklistable: account is blacklisted");
        token.approve(spender, 100);
    }

    function testApproveFailsIfSenderBlacklisted() public {
        vm.prank(blacklister);
        token.blacklist(owner);

        vm.expectRevert("Blacklistable: account is blacklisted");
        token.approve(spender, 100);
    }

    function testMintFailsIfMinterBlacklisted() public {
        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);

        vm.prank(blacklister);
        token.blacklist(minter);

        vm.prank(minter);
        vm.expectRevert("Blacklistable: account is blacklisted");
        token.mint(user, 100);
    }

    function testMintFailsIfRecipientBlacklisted() public {
        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);

        vm.prank(blacklister);
        token.blacklist(user);

        vm.prank(minter);
        vm.expectRevert("Blacklistable: account is blacklisted");
        token.mint(user, 100);
    }

    function testTransferFromFailsIfFromIsBlacklisted() public {
        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);
        vm.prank(minter);
        token.mint(user, 500);

        vm.prank(user);
        token.approve(spender, 300);

        vm.prank(blacklister);
        token.blacklist(user);

        vm.prank(spender);
        vm.expectRevert("Blacklistable: account is blacklisted");
        token.transferFrom(user, minter, 100);
    }

    function testTransferFromFailsIfToIsBlacklisted() public {
        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);
        vm.prank(minter);
        token.mint(user, 500);

        vm.prank(user);
        token.approve(spender, 300);

        vm.prank(blacklister);
        token.blacklist(minter);

        vm.prank(spender);
        vm.expectRevert("Blacklistable: account is blacklisted");
        token.transferFrom(user, minter, 100);
    }

    function testTransferFromFailsIfSpenderIsBlacklisted() public {
        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);
        vm.prank(minter);
        token.mint(user, 500);

        vm.prank(user);
        token.approve(spender, 300);

        vm.prank(blacklister);
        token.blacklist(spender);

        vm.prank(spender);
        vm.expectRevert("Blacklistable: account is blacklisted");
        token.transferFrom(user, minter, 100);
    }

    function testPauseFailIfNotPauser() public {
        vm.prank(owner);
        vm.expectRevert("Pausable: caller is not the pauser");
        token.pause();
    }

    function testUnPauseFailIfNotPauser() public {
        vm.prank(owner);
        vm.expectRevert("Pausable: caller is not the pauser");
        token.unpause();
    }

    function testUpdatePauserFailIfNotOwner() public {
        vm.prank(user);
        vm.expectRevert("OwnableUnauthorizedAccount(0x0000000000000000000000000000000000000789)");
        token.updatePauser(pauser);
    }

    function testUpdatePauserFailIfAddress0() public {
        vm.prank(owner);
        vm.expectRevert("Pausable: new pauser is zero address");
        token.updatePauser(address(0));
    }

    function testMintFailIfPaused() public {
        vm.prank(pauser);
        token.pause();

        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);

        vm.prank(minter);
        vm.expectRevert("Pausable: paused");
        token.mint(user, 500);

    }

    function testBurnFailIfPaused() public {
        vm.prank(pauser);
        token.pause();

        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);

        vm.prank(minter);
        vm.expectRevert("Pausable: paused");
        token.burn(500);
    }

    function testApproveFailIfPaused() public {

        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);
        vm.prank(minter);
        token.mint(user, 500);

        vm.prank(pauser);
        token.pause();

        vm.prank(user);
        vm.expectRevert("Pausable: paused");
        token.approve(spender, 300);
    }

    function testTransferFailsIfPaused() public {
        vm.prank(masterMinter);
        token.configureMinter(minter, 1000);

        vm.prank(minter);
        token.mint(minter, 1000);

        vm.prank(pauser);
        token.pause();

        vm.prank(minter);
        vm.expectRevert("Pausable: paused");
        token.transfer(user, 100);
    }
}