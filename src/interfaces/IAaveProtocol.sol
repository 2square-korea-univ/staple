// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "StapleConfig/StapleConfig.sol";

/**
 * @title IAaveProtocol
 * @dev Interface for Aave v3 integration
 */
interface IAaveProtocol {
    // Supply operations
    function supply(address asset, uint256 amount) external;
    function withdraw(address asset, uint256 amount) external returns (uint256);
    
    // Balance queries
    function getBalance(address asset) external view returns (uint256);
    function getTotalBalance() external view returns (uint256);
    
    // Yield collection
    function collectYield() external;
    function getUnclaimedYield(address asset) external view returns (uint256);
    
    // Asset support
    function isSupportedAsset(address asset) external view returns (bool);
    
    // Events
    event Supplied(address indexed asset, uint256 amount);
    event Withdrawn(address indexed asset, uint256 amount);
    event YieldCollected(address indexed asset, uint256 amount);
}