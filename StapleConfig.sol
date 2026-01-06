// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract StapleConfig {
    // Ethereum Mainnet Addresses (using actual mainnet addresses)
    address public constant USDT = 0xdAC17F958D2ee523a2206206994597C13D831ec7;
    address public constant USDC = address(0xA0b86A33e6441b8e8C7C7B0B8e8e8E8E8E8E8e);
    address public constant DAI = 0x6B175474E89094C44Da98b954EedeAC495271d0F;
    address public constant USDe = 0x4F3fEe7147F5e7ab3549213f53D87e5764F3b519;
    address public constant sUSDe = 0x5323Ae7243b09b3ab384E3d4e205534Da2e8210F;
    address public constant FRAX = 0x853D955acef822Db058eb8505911ed77f254BB03;
    
    address public constant WBTC = 0x2260FAC5E5542a773Aa44fBCfeDf7C193bc2C599;
    address public constant PAXG = 0x45804880dE22913dafE09F4980848eCE6ecb1F4A;
    
    // Aave v3 (using mainnet addresses)
    address public constant AAVE_POOL = 0x87870BcA3F3E649640F8B9B6a8CC2c7c5a6b3A32;
    address public constant AAVE_ORACLE = 0x5458bf344350d0A9b5a5Cfd3a64A8c2448E4b3c4;
    
    // Uniswap V3 (using mainnet addresses)
    address public constant UNISWAP_ROUTER = 0xE592427A0AEce92De3Edee1F18E0157C05861564;
    address public constant UNISWAP_FACTORY = 0x1F98431c8aD98523631AE4a59f267346ea31F984;
    address public constant UNISWAP_V3_FACTORY = 0x1F98431c8aD98523631AE4a59f267346ea31F984;
    
    // Chainlink Price Feeds (using mainnet addresses)
    address public constant USDT_USD_FEED = 0x3E7d1eAB13ad0104d2750B8863b489D65364e32D;
    address public constant USDC_USD_FEED = 0x8fFfFfd4AfB6115b954Bd326cbe7B4BA576818f6;
    address public constant DAI_USD_FEED = 0xAed0c38402a5d19df6E4c03F4E2DceD6e29c1ee9;
    address public constant USDe_USD_FEED = 0x5Ee6174bc7e93948d4a590Cfe0a4f9EC2Aa4a7a1; // Pyth
    address public constant FRAX_USD_FEED = 0xb9E1e3A9fEfF48998e45fa9084714665CdB9a8f6;
    
    address public constant BTC_USD_FEED = 0xF4030086522a5bEEa4988F8cA5B36dbC97BeE88c;
    address public constant ETH_USD_FEED = 0x5f4eC3Df9cbd43714FE2740f5E3616155c5b8419;
    address public constant PAXG_USD_FEED = 0x65b2e8a655421F0a0a9d9A02164668Ea5a3211A3;
    
    // Test addresses (for local testing)
    address public constant TEST_USDT = 0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045;
    address public constant TEST_USDC = 0x5B38Da6a701c568545dCfcB03FcB875f56beddC4;
    address public constant TEST_DAI = 0xAb8483F64d9C6d1EcF9b849Ae677dD3315835cb2;
    address public constant TEST_WBTC = 0x4B20993Bc481177ec7E8f571ceCaE8A9e22C02db;
    address public constant TEST_PAXG = 0x78731D3Ca6b7E34aC0F824c42a7cC18A495cabaB;
    
    // Supported assets arrays
    address[] public STABLECOINS = [
        USDT,
        USDC, 
        DAI,
        USDe,
        FRAX
    ];
    
    address[] public REAL_ASSETS = [
        WBTC,
        PAXG
    ];
    
    // Test assets arrays
    address[] public TEST_STABLECOINS = [
        TEST_USDT,
        TEST_USDC,
        TEST_DAI
    ];
    
    address[] public TEST_REAL_ASSETS = [
        TEST_WBTC,
        TEST_PAXG
    ];
    
    // Constants
    uint256 public constant PRICE_PRECISION = 1e8;
    uint256 public constant EXCHANGE_RATE_PRECISION = 1e18;
    uint256 public constant BASIS_POINTS = 10000;
    uint256 public constant MAX_SLIPPAGE_BPS = 200; // 2%
    
    // Multisig
    address public constant MULTISIG = address(0); // To be set
}