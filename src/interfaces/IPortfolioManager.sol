// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/**
 * @title IPortfolioManager
 * @dev Interface for managing portfolio assets and calculating values.
 * All value-returning functions use 18 decimals (USD).
 */
interface IPortfolioManager {
    // ===== Asset registry/views =====

    function getSupportedStablecoins() external view returns (address[] memory);
    function getSupportedRealAssets() external view returns (address[] memory);
    function getSupportedAssets() external view returns (address[] memory);

    function isSupportedStablecoin(address asset) external view returns (bool);
    function isSupportedRealAsset(address asset) external view returns (bool);

    // ===== Controller wiring =====

    function setController(address newController) external;

    // ===== Accounting hooks (controller) =====

    function recordDeposit(address asset, uint256 amount) external;
    function recordSwap(address tokenIn, address tokenOut, uint256 amountIn, uint256 amountOut) external;
    function approveSpender(address asset, address spender, uint256 amount) external;

    // ===== Balances =====

    function getStablecoinBalance(address asset) external view returns (uint256);
    function getRealAssetBalance(address asset) external view returns (uint256);
    function getAllStablecoinBalances() external view returns (uint256[] memory);
    function getAllRealAssetBalances() external view returns (uint256[] memory);

    function getAssetBalance(address asset) external view returns (uint256);
    function getAssetBalances() external view returns (uint256[] memory);

    // ===== Values (18 decimals USD) =====

    function getStablecoinValue() external view returns (uint256);
    function getRealAssetValue() external view returns (uint256);
    function getTotalValue() external view returns (uint256);

    function getAssetValue(address asset) external view returns (uint256);
    function getAssetValueForAmount(address asset, uint256 amount) external view returns (uint256);

    // ===== Asset operations (controller) =====

    function withdrawAsset(address asset, uint256 amount, address to) external;

    // ===== Events =====

    event AssetAdded(address indexed asset, bool isRealAsset);
    event AssetRemoved(address indexed asset, bool isRealAsset);
    event BalanceUpdated(address indexed asset, uint256 oldBalance, uint256 newBalance);
}
