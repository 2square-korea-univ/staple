// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

import "./interfaces/IStapleToken.sol";
import "./interfaces/IPortfolioManager.sol";
import "./interfaces/IUniswapSwapper.sol";

interface IOwnable {
    function owner() external view returns (address);
    function transferOwnership(address newOwner) external;
}

/**
 * @title StapleToken
 * @dev Yield-absorbing multi-asset backed token.
 */
contract StapleToken is ERC20, Ownable, IStapleToken {
    using SafeERC20 for IERC20;

    IPortfolioManager public portfolioManager;
    IUniswapSwapper public swapper;

    uint256 private _exchangeRate = 1e18; // 1e18 USD per STAPLE

    constructor() ERC20("Staple Token", "STAPLE") Ownable(msg.sender) {}

    function initialize(address portfolio, address swapperAddress, address newOwner) external onlyOwner {
        require(portfolio != address(0), "Staple: portfolio=0");
        require(swapperAddress != address(0), "Staple: swapper=0");

        portfolioManager = IPortfolioManager(portfolio);
        swapper = IUniswapSwapper(swapperAddress);

        // Portfolio controller must be set by PortfolioManager owner after deployment.

        if (newOwner != address(0)) {
            _transferOwnership(newOwner);
        }

        emit ExchangeRateUpdated(0, _exchangeRate);
    }

    function deposit(address asset, uint256 amount) external override returns (uint256) {
        require(amount > 0, "Staple: amount=0");
        require(
            portfolioManager.isSupportedStablecoin(asset) || portfolioManager.isSupportedRealAsset(asset),
            "Staple: unsupported"
        );

        // Pull the asset into the portfolio.
        IERC20(asset).safeTransferFrom(msg.sender, address(portfolioManager), amount);
        portfolioManager.recordDeposit(asset, amount);

        uint256 depositValue = portfolioManager.getAssetValueForAmount(asset, amount); // 18 decimals USD
        uint256 minted = (depositValue * 1e18) / _exchangeRate;
        _mint(msg.sender, minted);

        _updateExchangeRate();
        emit Deposit(msg.sender, asset, amount, minted);
        return minted;
    }

    function redeem(uint256 amount) external override returns (address[] memory assets, uint256[] memory amounts) {
        require(amount > 0, "Staple: amount=0");
        require(balanceOf(msg.sender) >= amount, "Staple: insufficient");

        uint256 supply = totalSupply();
        require(supply > 0, "Staple: supply=0");

        assets = portfolioManager.getSupportedAssets();
        amounts = new uint256[](assets.length);

        _burn(msg.sender, amount);

        // Pro-rata withdraw: assetAmount = portfolioAssetBalance * burned / totalSupply(before burn)
        for (uint256 i = 0; i < assets.length; i++) {
            address asset = assets[i];
            uint256 bal = portfolioManager.getAssetBalance(asset);
            if (bal == 0) continue;

            uint256 outAmount = (bal * amount) / supply;
            if (outAmount == 0) continue;

            amounts[i] = outAmount;
            portfolioManager.withdrawAsset(asset, outAmount, msg.sender);
        }

        _updateExchangeRate();
        emit Redeem(msg.sender, amount, assets, amounts);
    }

    function buyRealAsset(address tokenIn, address tokenOut, uint256 amountIn, uint256 minAmountOut) external override onlyOwner {
        require(portfolioManager.isSupportedStablecoin(tokenIn), "Staple: tokenIn");
        require(portfolioManager.isSupportedRealAsset(tokenOut), "Staple: tokenOut");

        // Allow swapper to pull funds from the portfolio.
        portfolioManager.approveSpender(tokenIn, address(swapper), amountIn);

        uint256 amountOut = swapper.swap(tokenIn, tokenOut, amountIn, minAmountOut, address(portfolioManager));
        portfolioManager.recordSwap(tokenIn, tokenOut, amountIn, amountOut);

        _updateExchangeRate();
        emit RealAssetPurchased(tokenOut, amountOut, tokenIn, amountIn);
    }

    function getExchangeRate() external view override returns (uint256) {
        return _exchangeRate;
    }

    function getTotalUnderlyingValue() external view override returns (uint256) {
        return portfolioManager.getTotalValue();
    }

    function getStablecoinValue() external view override returns (uint256) {
        return portfolioManager.getStablecoinValue();
    }

    function getRealAssetValue() external view override returns (uint256) {
        return portfolioManager.getRealAssetValue();
    }

    function getSupportedStablecoins() external view override returns (address[] memory) {
        return portfolioManager.getSupportedStablecoins();
    }

    function getSupportedRealAssets() external view override returns (address[] memory) {
        return portfolioManager.getSupportedRealAssets();
    }

    function getAssetBalances() external view override returns (uint256[] memory) {
        return portfolioManager.getAssetBalances();
    }

    function _updateExchangeRate() internal {
        uint256 supply = totalSupply();
        if (supply == 0) return;

        uint256 totalValue = portfolioManager.getTotalValue(); // 18 decimals
        uint256 newRate = (totalValue * 1e18) / supply;

        if (newRate != _exchangeRate) {
            uint256 old = _exchangeRate;
            _exchangeRate = newRate;
            emit ExchangeRateUpdated(old, newRate);
        }
    }
}