// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "StapleConfig/StapleConfig.sol";

/**
 * @title IUniswapSwapper
 * @dev Interface for Uniswap V3 swapping functionality
 */
interface IUniswapSwapper {
    // Swap operations
    function swapExactInputSingle(
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint256 minAmountOut,
        uint24 fee
    ) external returns (uint256 amountOut);
    
    // Quote operations
    function getQuote(
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint24 fee
    ) external view returns (uint256 amountOut);
    
    // Asset support
    function isSwappable(address tokenIn, address tokenOut) external view returns (bool);
    
    // Simplified swap method
    function swap(
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint256 minAmountOut,
        address recipient
    ) external returns (uint256 amountOut);
    
    // Events
    event Swapped(
        address indexed tokenIn,
        address indexed tokenOut,
        uint256 amountIn,
        uint256 amountOut,
        address indexed recipient
    );
}