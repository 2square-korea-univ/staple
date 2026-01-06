// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

import "./interfaces/IPortfolioManager.sol";

/**
 * @title PortfolioManager
 * @dev Holds underlying assets and provides valuation/accounting for StapleToken.
 * Values are returned in 18 decimals (USD).
 */
contract PortfolioManager is IPortfolioManager, Ownable {
    using SafeERC20 for IERC20;

    address public controller;

    mapping(address => bool) private _isStablecoin;
    mapping(address => bool) private _isRealAsset;

    address[] private _stablecoins;
    address[] private _realAssets;

    mapping(address => uint256) private _stablecoinBalances;
    mapping(address => uint256) private _realAssetBalances;

    // Real asset prices in USD, 18 decimals (price per 1 whole token).
    mapping(address => uint256) private _realAssetPriceE18;

    modifier onlyController() {
        require(msg.sender == controller, "Portfolio: not controller");
        _;
    }

    constructor() Ownable(msg.sender) {}

    function setController(address newController) external override onlyOwner {
        require(newController != address(0), "Portfolio: controller=0");
        controller = newController;
    }

    // ======== Asset registry (owner) ========

    function addStablecoin(address asset) external onlyOwner {
        require(asset != address(0), "Portfolio: asset=0");
        if (_isStablecoin[asset]) return;
        _isStablecoin[asset] = true;
        _stablecoins.push(asset);
        emit AssetAdded(asset, false);
    }

    function addRealAsset(address asset, uint256 priceE18) external onlyOwner {
        require(asset != address(0), "Portfolio: asset=0");
        if (!_isRealAsset[asset]) {
            _isRealAsset[asset] = true;
            _realAssets.push(asset);
            emit AssetAdded(asset, true);
        }
        _realAssetPriceE18[asset] = priceE18;
    }

    function setRealAssetPrice(address asset, uint256 priceE18) external onlyOwner {
        require(_isRealAsset[asset], "Portfolio: not real asset");
        _realAssetPriceE18[asset] = priceE18;
    }

    // ======== Accounting hooks (controller) ========

    function recordDeposit(address asset, uint256 amount) external override onlyController {
        require(amount > 0, "Portfolio: amount=0");

        if (_isStablecoin[asset]) {
            uint256 oldBal = _stablecoinBalances[asset];
            _stablecoinBalances[asset] = oldBal + amount;
            emit BalanceUpdated(asset, oldBal, _stablecoinBalances[asset]);
            return;
        }

        if (_isRealAsset[asset]) {
            uint256 oldBal = _realAssetBalances[asset];
            _realAssetBalances[asset] = oldBal + amount;
            emit BalanceUpdated(asset, oldBal, _realAssetBalances[asset]);
            return;
        }

        revert("Portfolio: unsupported");
    }

    function recordSwap(address tokenIn, address tokenOut, uint256 amountIn, uint256 amountOut) external override onlyController {
        require(amountIn > 0, "Portfolio: amountIn=0");
        require(amountOut > 0, "Portfolio: amountOut=0");

        if (_isStablecoin[tokenIn]) {
            uint256 oldIn = _stablecoinBalances[tokenIn];
            require(oldIn >= amountIn, "Portfolio: insufficient in");
            _stablecoinBalances[tokenIn] = oldIn - amountIn;
            emit BalanceUpdated(tokenIn, oldIn, _stablecoinBalances[tokenIn]);
        } else if (_isRealAsset[tokenIn]) {
            uint256 oldIn = _realAssetBalances[tokenIn];
            require(oldIn >= amountIn, "Portfolio: insufficient in");
            _realAssetBalances[tokenIn] = oldIn - amountIn;
            emit BalanceUpdated(tokenIn, oldIn, _realAssetBalances[tokenIn]);
        } else {
            revert("Portfolio: unsupported in");
        }

        if (_isStablecoin[tokenOut]) {
            uint256 oldOut = _stablecoinBalances[tokenOut];
            _stablecoinBalances[tokenOut] = oldOut + amountOut;
            emit BalanceUpdated(tokenOut, oldOut, _stablecoinBalances[tokenOut]);
        } else if (_isRealAsset[tokenOut]) {
            uint256 oldOut = _realAssetBalances[tokenOut];
            _realAssetBalances[tokenOut] = oldOut + amountOut;
            emit BalanceUpdated(tokenOut, oldOut, _realAssetBalances[tokenOut]);
        } else {
            revert("Portfolio: unsupported out");
        }
    }

    function approveSpender(address asset, address spender, uint256 amount) external override onlyController {
        IERC20(asset).forceApprove(spender, amount);
    }

    function withdrawAsset(address asset, uint256 amount, address to) external override onlyController {
        require(to != address(0), "Portfolio: to=0");

        if (_isStablecoin[asset]) {
            uint256 oldBal = _stablecoinBalances[asset];
            require(oldBal >= amount, "Portfolio: insufficient");
            _stablecoinBalances[asset] = oldBal - amount;
            emit BalanceUpdated(asset, oldBal, _stablecoinBalances[asset]);
            IERC20(asset).safeTransfer(to, amount);
            return;
        }

        if (_isRealAsset[asset]) {
            uint256 oldBal = _realAssetBalances[asset];
            require(oldBal >= amount, "Portfolio: insufficient");
            _realAssetBalances[asset] = oldBal - amount;
            emit BalanceUpdated(asset, oldBal, _realAssetBalances[asset]);
            IERC20(asset).safeTransfer(to, amount);
            return;
        }

        revert("Portfolio: unsupported");
    }

    // ======== Views ========

    function getSupportedStablecoins() external view override returns (address[] memory) {
        return _stablecoins;
    }

    function getSupportedRealAssets() external view override returns (address[] memory) {
        return _realAssets;
    }

    function getSupportedAssets() external view override returns (address[] memory) {
        address[] memory assets = new address[](_stablecoins.length + _realAssets.length);
        for (uint256 i = 0; i < _stablecoins.length; i++) assets[i] = _stablecoins[i];
        for (uint256 i = 0; i < _realAssets.length; i++) assets[_stablecoins.length + i] = _realAssets[i];
        return assets;
    }

    function isSupportedStablecoin(address asset) external view override returns (bool) {
        return _isStablecoin[asset];
    }

    function isSupportedRealAsset(address asset) external view override returns (bool) {
        return _isRealAsset[asset];
    }

    function getStablecoinBalance(address asset) external view override returns (uint256) {
        return _stablecoinBalances[asset];
    }

    function getRealAssetBalance(address asset) external view override returns (uint256) {
        return _realAssetBalances[asset];
    }

    function getAllStablecoinBalances() external view override returns (uint256[] memory) {
        uint256[] memory balances = new uint256[](_stablecoins.length);
        for (uint256 i = 0; i < _stablecoins.length; i++) balances[i] = _stablecoinBalances[_stablecoins[i]];
        return balances;
    }

    function getAllRealAssetBalances() external view override returns (uint256[] memory) {
        uint256[] memory balances = new uint256[](_realAssets.length);
        for (uint256 i = 0; i < _realAssets.length; i++) balances[i] = _realAssetBalances[_realAssets[i]];
        return balances;
    }

    function getAssetBalance(address asset) external view override returns (uint256) {
        if (_isStablecoin[asset]) return _stablecoinBalances[asset];
        if (_isRealAsset[asset]) return _realAssetBalances[asset];
        return 0;
    }

    function getAssetBalances() external view override returns (uint256[] memory) {
        uint256[] memory balances = new uint256[](_stablecoins.length + _realAssets.length);
        for (uint256 i = 0; i < _stablecoins.length; i++) balances[i] = _stablecoinBalances[_stablecoins[i]];
        for (uint256 i = 0; i < _realAssets.length; i++) balances[_stablecoins.length + i] = _realAssetBalances[_realAssets[i]];
        return balances;
    }

    function getAssetValue(address asset) external view override returns (uint256) {
        return _getAssetValue(asset);
    }

    function getAssetValueForAmount(address asset, uint256 amount) external view override returns (uint256) {
        return _getAssetValueForAmount(asset, amount);
    }

    function getStablecoinValue() public view override returns (uint256) {
        uint256 total;
        for (uint256 i = 0; i < _stablecoins.length; i++) {
            total += _getAssetValue(_stablecoins[i]);
        }
        return total;
    }

    function getRealAssetValue() public view override returns (uint256) {
        uint256 total;
        for (uint256 i = 0; i < _realAssets.length; i++) {
            total += _getAssetValue(_realAssets[i]);
        }
        return total;
    }

    function _getAssetValue(address asset) internal view returns (uint256) {
        if (_isStablecoin[asset]) return _getAssetValueForAmount(asset, _stablecoinBalances[asset]);
        if (_isRealAsset[asset]) return _getAssetValueForAmount(asset, _realAssetBalances[asset]);
        return 0;
    }

    function _getAssetValueForAmount(address asset, uint256 amount) internal view returns (uint256) {
        if (amount == 0) return 0;

        uint8 decimals = IERC20Metadata(asset).decimals();

        if (_isStablecoin[asset]) {
            return _scaleTo18(amount, decimals);
        }

        if (_isRealAsset[asset]) {
            uint256 price = _realAssetPriceE18[asset];
            return (_scaleTo18(amount, decimals) * price) / 1e18;
        }

        revert("Portfolio: unsupported");
    }

    function getTotalValue() external view override returns (uint256) {
        return getStablecoinValue() + getRealAssetValue();
    }

    function _scaleTo18(uint256 amount, uint8 decimals) internal pure returns (uint256) {
        if (decimals == 18) return amount;
        if (decimals < 18) return amount * (10 ** (18 - decimals));
        return amount / (10 ** (decimals - 18));
    }
}