// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";

import "../src/StapleToken.sol";
import "../src/PortfolioManager.sol";
import "../src/UniswapSwapperV3.sol";

import "StapleConfig/StapleConfig.sol";

contract UniswapV3IntegrationTest is Test, StapleConfig {
    StapleToken public staple;
    PortfolioManager public portfolio;
    UniswapSwapperV3 public swapper;

    address public owner = address(0x1);

    function setUp() public {
        vm.startPrank(owner);

        portfolio = new PortfolioManager();
        swapper = new UniswapSwapperV3(UNISWAP_ROUTER, UNISWAP_FACTORY);
        staple = new StapleToken();

        staple.initialize(address(portfolio), address(swapper), owner);
        portfolio.setController(address(staple));

        vm.stopPrank();
    }

    function test_uniswapV3_deployment() public view {
        assertEq(address(swapper.swapRouter()), UNISWAP_ROUTER);
        assertEq(address(swapper.factory()), UNISWAP_FACTORY);
    }

    function test_quote_is_deterministic() public {
        uint256 quote = swapper.getQuote(USDC, WBTC, 1000e6, 3000);
        assertEq(quote, 1000e6);
    }
}
