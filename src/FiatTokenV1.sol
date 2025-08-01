/**
 * SPDX-License-Identifier: Apache-2.0
 *
 * Copyright (c) 2023, Circle Internet Financial, LLC.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 * http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

pragma solidity ^0.8.10;

import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {AbstractFiatTokenV1} from "./AbstractFiatTokenV1.sol";
import {BlacklistableUpgradeable} from "./Blacklistable.sol";
import {PausableUpgradeable} from "./Pausable.sol";

contract FiatTokenV1 is Initializable, OwnableUpgradeable, AbstractFiatTokenV1, BlacklistableUpgradeable, PausableUpgradeable, UUPSUpgradeable {

    string public name;
    string public symbol;
    uint8 public decimals;
    string public currency;
    address public masterMinter;
    uint256 internal totalSupply_ = 0;
    uint256[100] private __gap;

    mapping(address => uint256) internal balanceAndBlacklistStates;
    mapping(address => mapping(address => uint256)) internal allowed; 
    mapping(address => bool) internal minters;
    mapping (address => uint256) internal minterAllowed;

    event Mint(address indexed minter, address indexed to, uint256 amount);
    event MinterConfigured(address indexed minter, uint256 minterAllowedAmount);
    event MinterRemoved(address indexed minter);
    event Burn(address indexed burner, uint256 amount);

    function initialize(
        string memory tokenName,
        string memory tokenSymbol,
        uint8 tokenDecimals,
        string memory tokenCurrency,
        address newMasterMinter,
        address newOwner,
        address newBlacklister,
        address newPauser

    ) public initializer {

        __Ownable_init(newOwner);
        __Pausable_init(newPauser);
        __Blacklistable_init(newBlacklister);
        __UUPSUpgradeable_init();
        require(newMasterMinter != address(0),
        "FiatToken: new masterMinter is the zero address");
        require(newOwner != address(0),
        "FiatToken: new owner is the zero address");
        require(newBlacklister != address(0),
        "FiatToken: new blacklister is the zero address");
        require(newPauser != address(0),
        "FiatToken: new pauser is the zero address");

        name = tokenName;
        symbol = tokenSymbol;
        currency = tokenCurrency;
        decimals = tokenDecimals;
        masterMinter = newMasterMinter;
    }

    modifier onlyMinters() {
        require(minters[msg.sender], "FiatToken: caller is not a minter");
        _;
    }

    modifier onlyMasterMinter() {
        require(msg.sender == masterMinter, "FiatToken: caller is not the masterMinter");
        _;
    }

    function _authorizeUpgrade(address newImplementation) internal override onlyOwner {}

    function minterAllowance(address minter) external view returns (uint256){
        return minterAllowed[minter];
    }

    function isMinter(address account) external view returns (bool){
        return minters[account];
    }

    function version() public pure virtual returns (string memory) {
    return "v1";
}

    function configureMinter(address minter, uint256 minterAllowedAmount)
        external
        onlyMasterMinter
        returns (bool)
    {
        minters[minter] = true;
        minterAllowed[minter] = minterAllowedAmount;
        emit MinterConfigured(minter, minterAllowedAmount);
        return true;
    }

    function removeMinter(address minter)
        external
        onlyMasterMinter
        returns (bool)
        {
            minters[minter] = false;
            minterAllowed[minter] = 0;
            emit MinterRemoved(minter);
            return true;
        }

    function mint(address _to, uint256 _amount)
        external
        onlyMinters
        notBlacklisted(msg.sender)
        notBlacklisted(_to)
        whenNotPaused
        returns(bool)
    {
        require(_to != address(0), "FiatToken: mint to the zero address");
        require(_amount > 0, "FiatToken: mint amount not greater than 0");
        uint256 mintingAllowedAmount = minterAllowed[msg.sender];
        require(_amount <= mintingAllowedAmount,"FiatToken: mint amount exceed minterAllowance");
        totalSupply_ = totalSupply_ + _amount;
        minterAllowed[msg.sender] = mintingAllowedAmount - _amount;
        _setBalance(_to, _balanceOf(_to) + _amount);
        emit Mint(msg.sender, _to, _amount);
        emit Transfer(address(0), _to, _amount);
        return true;
    }

    function burn(uint256 _amount)
        external
        onlyMinters
        notBlacklisted(msg.sender)
        whenNotPaused
        {
            uint256 balance = _balanceOf(msg.sender);
            require(_amount > 0, "FiatToken: burn account not greater than 0");
            require(balance >= _amount, "FiatToken: burn amount exceeds balance");

            totalSupply_ = totalSupply_ - _amount;
            _setBalance(msg.sender, balance - _amount);

            emit Burn(msg.sender, _amount);
            emit Transfer(msg.sender, address(0), _amount);
        }

    function balanceOf(address account) 
        external
        override
        view
    returns(uint256){
        return _balanceOf(account);
    }

    function _setBalance(address _account, uint256 _balance) 
        internal
        virtual 
    {
        balanceAndBlacklistStates[_account] = _balance;
    }

    function _balanceOf(address _account)
        internal
        virtual
        view
        returns (uint256)
        {
            return balanceAndBlacklistStates[_account];
        }
    
    function totalSupply() external override view returns (uint256){
        return totalSupply_;
    }

    function approve(address spender, uint256 value)
        external
        virtual
        override
        whenNotPaused
        notBlacklisted(msg.sender)
        notBlacklisted(spender)
        returns (bool)
    {
        _approve(msg.sender, spender, value);
        return true;
    }

    function _approve(address owner, address spender, uint256 value) 
        internal
        override
    {
        require(owner != address(0), "ERC20: approve from the zero address");
        require(spender != address(0), "ERC20: approve from the zero address");
        allowed[owner][spender] = value;
        emit Approval(owner, spender, value);
    }

    function allowance(address owner, address spender)
        external
        override
        view
        returns (uint256)
    {
        return allowed[owner][spender];
    }

    function transferFrom(
        address from,
        address to,
        uint256 value
    )
        external
        override
        notBlacklisted(msg.sender)
        notBlacklisted(from)
        notBlacklisted(to)
        whenNotPaused
        returns (bool)
        {
            require(value <= allowed[from][msg.sender], "ERC20: transfer amount exceeds allowance");
            _transfer(from, to, value);
            allowed[from][msg.sender] = allowed[from][msg.sender] - value;
            return true;
        }

    function transfer(
        address to,
        uint256 value
    ) 
        external
        override
        notBlacklisted(msg.sender)
        notBlacklisted(to)
        whenNotPaused
        returns (bool)
        {
            _transfer(msg.sender, to, value);
            return true;
        }


    function _transfer(
        address from,
        address to,
        uint256 value
    ) internal override {
        require(from != address(0), "ERC20: transfer from the zero address");
        require(to != address(0), "ERC20: transfer to the zero address");
        require(
            value <= _balanceOf(from),
            "ERC20: transfer amount exceeds balance"
        );

        _setBalance(from, _balanceOf(from) - value);
        _setBalance(to, _balanceOf(to) + value);
        emit Transfer(from, to, value);
    }

    function _blacklist(address _account) internal override {
        _setBlacklistState(_account, true);
    }

    function _unBlacklist(address _account) internal override {
        _setBlacklistState(_account, false);
    }

    function _setBlacklistState(address _account, bool _shouldBlacklist)
        internal
        virtual
    {
        _deprecatedBlacklisted[_account] = _shouldBlacklist;
    }

    function _isBlacklisted(address _account)
        internal
        virtual
        override
        view
        returns (bool) {
            return _deprecatedBlacklisted[_account];
        }
}
