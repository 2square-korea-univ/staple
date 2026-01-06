// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./interfaces/IUniswapSwapper.sol";
import "StapleConfig/StapleConfig.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @title UniswapSwapper
 * @dev Simplified Uniswap V3 integration for Staple
 * 
 * Note: This is a simplified version for MVP.
 * Real implementation would interact with actual Uniswap V3 Router.
 */
contract UniswapSwapper is IUniswapSwapper, Ownable, StapleConfig {
    
    constructor() Ownable(msg.sender) {}
    
    /**
     * @dev Check if two tokens can be swapped
     */
    function isSwappable(address tokenIn, address tokenOut) public view override returns (bool) {
        // For MVP, allow any swaps
        return true;
    }
    
    /**
     * @dev Get quote for swap (simplified version)
     */
    function getQuote(
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint24 fee
    ) public view override returns (uint256 amountOut) {
        // Mock quote: return 1% of input amount for simplicity
        // TODO: Implement actual Uniswap V3 quote
        return (amountIn * 99) / 100;
    }
    
    /**
     * @dev Swap exact input for minimum output
     */
    function swapExactInputSingle(
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint256 minAmountOut,
        uint24 fee
    ) external override onlyOwner returns (uint256 amountOut) {
        // Validate inputs
        require(amountIn > 0, "Uniswap: zero amount");
        require(minAmountOut > 0, "Uniswap: zero min amount");
        
        // Check sufficient balance
        require(IERC20(tokenIn).balanceOf(address(this)) >= amountIn, "Uniswap: insufficient balance");
        
        // Perform mock swap (for MVP)
        amountOut = getQuote(tokenIn, tokenOut, amountIn, fee);
        
        // Check minimum output
        require(amountOut >= minAmountOut, "Uniswap: insufficient output");
        
        // Mock the actual swap
        // TODO: Implement actual Uniswap V3 swap
        // For now, just return the quoted amount
        
        emit Swapped(
            tokenIn,
            tokenOut,
            amountIn,
            amountOut,
            address(this)
        );
        
        return amountOut;
    }
    
    /**
     * @dev Perform the actual token transfers
     */
    function _transferTokens(
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint256 amountOut
    ) internal {
        // Transfer input tokens to this contract
        IERC20(tokenIn).transferFrom(msg.sender, address(this), amountIn);
        
        // Transfer output tokens to this contract (would be from Uniswap)
        // For mock, we'll assume tokens are already here
        // In real implementation, Uniswap would send output tokens here
        
        // Transfer output tokens to owner (simplified)
        // IERC20(tokenOut).transfer(owner(), amountOut);
    }
    
    function swap(
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint256 minAmountOut,
        address recipient
    ) external override returns (uint256 amountOut) {
        require(isSwappable(tokenIn, tokenOut), "Uniswap: unsupported pair");
        require(recipient != address(0), "Uniswap: recipient=0");
        require(amountIn > 0, "Uniswap: zero amount");
        require(minAmountOut > 0, "Uniswap: zero min amount");

        // `recipient` is treated as the portfolio: pull tokenIn from it.
        IERC20(tokenIn).transferFrom(recipient, address(this), amountIn);

        // Mock output: pay exactly the minimum requested.
        amountOut = minAmountOut;
        require(IERC20(tokenOut).balanceOf(address(this)) >= amountOut, "Uniswap: insufficient output balance");
        IERC20(tokenOut).transfer(recipient, amountOut);

        emit Swapped(tokenIn, tokenOut, amountIn, amountOut, recipient);
        return amountOut;
    }
}