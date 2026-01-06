// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./interfaces/IAaveProtocol.sol";
import "StapleConfig/StapleConfig.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @title AaveProtocol
 * @dev Simplified Aave v3 integration for Staple
 * 
 * Note: This is a simplified version for MVP.
 * Real implementation would interact with actual Aave Pool.
 */
contract AaveProtocol is IAaveProtocol, Ownable, StapleConfig {
    
    // Track balances in Aave (simplified)
    mapping(address => uint256) public aaveBalances;
    
    constructor() Ownable(msg.sender) {}
    
    /**
     * @dev Check if asset is supported by Aave
     */
    function isSupportedAsset(address asset) public view override returns (bool) {
        // For MVP, support all our stablecoins
        for (uint i = 0; i < STABLECOINS.length; i++) {
            if (STABLECOINS[i] == asset) return true;
        }
        return false;
    }
    
    /**
     * @dev Get balance of specific asset in Aave
     */
    function getBalance(address asset) public view override returns (uint256) {
        require(isSupportedAsset(asset), "Aave: unsupported asset");
        return aaveBalances[asset];
    }
    
    /**
     * @dev Get total balance across all assets
     */
    function getTotalBalance() public view override returns (uint256) {
        uint256 total = 0;
        for (uint i = 0; i < STABLECOINS.length; i++) {
            total += aaveBalances[STABLECOINS[i]];
        }
        return total;
    }
    
    /**
     * @dev Supply asset to Aave (simplified version)
     */
    function supply(address asset, uint256 amount) external override onlyOwner {
        require(isSupportedAsset(asset), "Aave: unsupported asset");
        require(amount > 0, "Aave: zero amount");
        
        // Update balance tracking
        aaveBalances[asset] += amount;
        
        emit Supplied(asset, amount);
    }
    
    /**
     * @dev Withdraw asset from Aave (simplified version)
     */
    function withdraw(address asset, uint256 amount) external override onlyOwner returns (uint256) {
        require(isSupportedAsset(asset), "Aave: unsupported asset");
        require(amount > 0, "Aave: zero amount");
        require(aaveBalances[asset] >= amount, "Aave: insufficient balance");
        
        // Update balance tracking
        aaveBalances[asset] -= amount;
        
        emit Withdrawn(asset, amount);
        return amount;
    }
    
    /**
     * @dev Collect yield (simplified - no real yield calculation yet)
     */
    function collectYield() external override onlyOwner {
        // TODO: Implement actual yield calculation
        // For now, just emit event (yield is tracked by interest accrual)
        emit YieldCollected(address(0), 0);
    }
    
    /**
     * @dev Get unclaimed yield for specific asset (simplified)
     */
    function getUnclaimedYield(address asset) external view override returns (uint256) {
        require(isSupportedAsset(asset), "Aave: unsupported asset");
        // TODO: Implement actual yield calculation
        return 0;
    }
    
    // ========== Internal Functions ==========
    
    /**
     * @dev Validate asset is in our supported list
     */
    function _isValidAsset(address asset) internal view returns (bool) {
        for (uint i = 0; i < STABLECOINS.length; i++) {
            if (STABLECOINS[i] == asset) return true;
        }
        return false;
    }
}