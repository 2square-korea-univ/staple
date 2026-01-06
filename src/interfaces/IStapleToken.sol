// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "StapleConfig/StapleConfig.sol";

/**
 * @title IStapleToken
 * @dev Interface for Staple Token - Yield-Absorbing Multi-Asset Backed Token
 */
interface IStapleToken is IERC20 {
    // Core functions
    function deposit(address asset, uint256 amount) external returns (uint256);
    function redeem(uint256 amount) external returns (address[] memory, uint256[] memory);
    
    // Value calculation
    function getExchangeRate() external view returns (uint256);
    function getTotalUnderlyingValue() external view returns (uint256);
    function getStablecoinValue() external view returns (uint256);
    function getRealAssetValue() external view returns (uint256);
    
    // Portfolio management
    function getSupportedStablecoins() external view returns (address[] memory);
    function getSupportedRealAssets() external view returns (address[] memory);
    function getAssetBalances() external view returns (uint256[] memory);
    
    // Owner functions (multisig)
    function buyRealAsset(
        address tokenIn,
        address tokenOut, 
        uint256 amountIn,
        uint256 minAmountOut
    ) external;
    
    // Events
    event Deposit(address indexed user, address indexed asset, uint256 amount, uint256 tokens);
    event Redeem(address indexed user, uint256 amount, address[] assets, uint256[] amounts);
    event RealAssetPurchased(address indexed asset, uint256 amount, address indexed paymentToken, uint256 paymentAmount);
    event ExchangeRateUpdated(uint256 oldRate, uint256 newRate);
}