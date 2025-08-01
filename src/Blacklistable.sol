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

 pragma solidity ^0.8.20;

import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";

abstract contract BlacklistableUpgradeable is Initializable, OwnableUpgradeable {
    address public blacklister;
    mapping(address => bool) internal _deprecatedBlacklisted;

    event Blacklisted(address indexed _account);
    event UnBlacklisted(address indexed _account);
    event BlacklisterChanged(address indexed newBlacklister);

    modifier onlyBlacklister(){
        require(msg.sender == blacklister, "Blacklistable: caller is not the blacklister");
        _;
    }

    function __Blacklistable_init(address initialBlacklister) internal onlyInitializing {
        require(initialBlacklister != address(0), "Blacklister: new blacklister is the zero address");
        blacklister = initialBlacklister;
    }

    modifier notBlacklisted(address _account){
        require(!_isBlacklisted(_account), "Blacklistable: account is blacklisted");
        _;
    }

    function isBlacklisted(address _account) external view returns (bool){
        return _isBlacklisted(_account);
    }

    function blacklist(address _account) external onlyBlacklister {
        _blacklist(_account);
        emit Blacklisted(_account);
    }

    function unBlacklist(address _account) external onlyBlacklister {
        _unBlacklist(_account);
        emit UnBlacklisted(_account);
    }

    function updateBlacklister(address _newBlacklister) external onlyOwner {
        require(
            _newBlacklister != address(0),
            "Blacklistable: new blacklister is the zero address"
        );
        blacklister = _newBlacklister;
        emit BlacklisterChanged(_newBlacklister);
    }

    function _isBlacklisted(address _account)
        internal
        virtual
        view
        returns(bool);

    function _blacklist(address _account) internal virtual;
    function _unBlacklist(address _account) internal virtual;
}