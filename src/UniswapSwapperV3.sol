// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

import "./interfaces/IUniswapSwapper.sol";

/**
 * @dev Minimal Uniswap V3 router interface (periphery-style)
 */
interface IUniswapV3SwapRouter {
    struct ExactInputSingleParams {
        address tokenIn;
        address tokenOut;
        uint24 fee;
        address recipient;
        uint256 deadline;
        uint256 amountIn;
        uint256 amountOutMinimum;
        uint160 sqrtPriceLimitX96;
    }

    function exactInputSingle(ExactInputSingleParams calldata params) external payable returns (uint256 amountOut);
}

interface IUniswapV3Factory {
    function getPool(address tokenA, address tokenB, uint24 fee) external view returns (address pool);
}

/**
 * @title UniswapSwapperV3
 * @dev Uniswap V3 swapper (router-based). Designed to be called by StapleToken.
 */
contract UniswapSwapperV3 is IUniswapSwapper, Ownable {
    using SafeERC20 for IERC20;

    IUniswapV3SwapRouter public immutable swapRouter;
    IUniswapV3Factory public immutable factory;

    constructor(address router, address factoryAddress) Ownable(msg.sender) {
        require(router != address(0), "UniswapV3: router=0");
        require(factoryAddress != address(0), "UniswapV3: factory=0");
        swapRouter = IUniswapV3SwapRouter(router);
        factory = IUniswapV3Factory(factoryAddress);
    }

    function isSwappable(address tokenIn, address tokenOut) external view override returns (bool) {
        // Conservative: require a pool exists at the common fee tiers.
        // Callers can still attempt with explicit fee; this is a convenience check.
        address pool3000 = factory.getPool(tokenIn, tokenOut, 3000);
        address pool500 = factory.getPool(tokenIn, tokenOut, 500);
        address pool10000 = factory.getPool(tokenIn, tokenOut, 10000);
        return pool3000 != address(0) || pool500 != address(0) || pool10000 != address(0);
    }

    function getQuote(
        address,
        address,
        uint256 amountIn,
        uint24
    ) external pure override returns (uint256 amountOut) {
        // Real quoting requires the Quoter contract. Keep deterministic behavior for now.
        return amountIn;
    }

    function swapExactInputSingle(
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint256 minAmountOut,
        uint24 fee
    ) public override returns (uint256 amountOut) {
        require(amountIn > 0, "Uniswap: zero amount");

        IERC20(tokenIn).safeTransferFrom(msg.sender, address(this), amountIn);
        IERC20(tokenIn).forceApprove(address(swapRouter), amountIn);

        IUniswapV3SwapRouter.ExactInputSingleParams memory params = IUniswapV3SwapRouter.ExactInputSingleParams({
            tokenIn: tokenIn,
            tokenOut: tokenOut,
            fee: fee,
            recipient: msg.sender,
            deadline: block.timestamp,
            amountIn: amountIn,
            amountOutMinimum: minAmountOut,
            sqrtPriceLimitX96: 0
        });

        amountOut = swapRouter.exactInputSingle(params);
        emit Swapped(tokenIn, tokenOut, amountIn, amountOut, msg.sender);
    }

    function swap(
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint256 minAmountOut,
        address recipient
    ) external override returns (uint256 amountOut) {
        require(recipient != address(0), "Uniswap: recipient=0");
        require(amountIn > 0, "Uniswap: zero amount");

        // Interpret `recipient` as the portfolio that pays tokenIn and receives tokenOut.
        IERC20(tokenIn).safeTransferFrom(recipient, address(this), amountIn);
        IERC20(tokenIn).forceApprove(address(swapRouter), amountIn);

        IUniswapV3SwapRouter.ExactInputSingleParams memory params = IUniswapV3SwapRouter.ExactInputSingleParams({
            tokenIn: tokenIn,
            tokenOut: tokenOut,
            fee: 3000,
            recipient: recipient,
            deadline: block.timestamp,
            amountIn: amountIn,
            amountOutMinimum: minAmountOut,
            sqrtPriceLimitX96: 0
        });

        amountOut = swapRouter.exactInputSingle(params);
        emit Swapped(tokenIn, tokenOut, amountIn, amountOut, recipient);
    }
}