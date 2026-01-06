// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";

import "../src/StapleToken.sol";
import "../src/PortfolioManager.sol";
import "../src/UniswapSwapper.sol";

import "StapleConfig/StapleConfig.sol";

contract BasicTest is Test, StapleConfig {
    StapleToken public staple;
    PortfolioManager public portfolio;
    UniswapSwapper public swapper;

    address public owner = address(0x1);

    function setUp() public {
        vm.startPrank(owner);

        portfolio = new PortfolioManager();
        swapper = new UniswapSwapper();
        staple = new StapleToken();

        // Register assets in portfolio
        portfolio.addStablecoin(USDT);
        portfolio.addStablecoin(USDC);
        portfolio.addStablecoin(DAI);
        portfolio.addStablecoin(USDe);
        portfolio.addStablecoin(FRAX);

        portfolio.addRealAsset(WBTC, 45000e18);
        portfolio.addRealAsset(PAXG, 2300e18);

        staple.initialize(address(portfolio), address(swapper), owner);
        portfolio.setController(address(staple));

        vm.stopPrank();
    }

    function test_basicDeployment() public view {
        assertEq(staple.name(), "Staple Token");
        assertEq(staple.symbol(), "STAPLE");
        assertEq(staple.decimals(), 18);
        assertEq(staple.owner(), owner);
        assertEq(staple.totalSupply(), 0);
    }

    function test_supportedAssets_lengths() public view {
        assertEq(staple.getSupportedStablecoins().length, 5);
        assertEq(staple.getSupportedRealAssets().length, 2);
    }

    function test_initialExchangeRate() public view {
        assertEq(staple.getExchangeRate(), 1e18);
    }
}
