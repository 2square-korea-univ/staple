// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";

import "../src/StapleToken.sol";
import "../src/PortfolioManager.sol";
import "../src/interfaces/IUniswapSwapper.sol";

contract E2EIntegrationTest is Test {
    StapleToken public staple;
    PortfolioManager public portfolio;
    TestSwapper public swapper;

    address public owner = address(0x1);
    address public user = address(0x2);

    MockERC20 public usdc;
    MockERC20 public wbtc;

    function setUp() public {
        vm.startPrank(owner);

        portfolio = new PortfolioManager();
        swapper = new TestSwapper();
        staple = new StapleToken();

        usdc = new MockERC20("USDC", "USDC", 6);
        wbtc = new MockERC20("WBTC", "WBTC", 8);

        // Configure portfolio asset registry + prices.
        portfolio.addStablecoin(address(usdc));
        portfolio.addRealAsset(address(wbtc), 45_000e18);

        // Mint inventory so the swapper can pay out tokenOut.
        wbtc.mint(address(swapper), 10e8);

        staple.initialize(address(portfolio), address(swapper), owner);
        portfolio.setController(address(staple));
 
        vm.stopPrank();

        usdc.mint(user, 10_000e6);
        vm.prank(user);
        usdc.approve(address(staple), type(uint256).max);
    }

    function test_deposit_buyRealAsset_redeem_flow() public {
        // 1) User deposits 1,000 USDC.
        vm.prank(user);
        uint256 minted = staple.deposit(address(usdc), 1_000e6);
        assertTrue(minted > 0);

        // 2) Owner buys WBTC using 500 USDC from the portfolio.
        vm.prank(owner);
        staple.buyRealAsset(address(usdc), address(wbtc), 500e6, 0);

        // Portfolio accounting should reflect the swap.
        assertEq(portfolio.getStablecoinBalance(address(usdc)), 500e6);
        assertEq(portfolio.getRealAssetBalance(address(wbtc)), 500e6); // TestSwapper is 1:1 amountOut

        // 3) User redeems half their STAPLE, should receive pro-rata basket.
        uint256 burn = minted / 2;
        vm.prank(user);
        (address[] memory assets, uint256[] memory amounts) = staple.redeem(burn);

        // Expect both assets present with non-zero amounts.
        bool sawUsdc;
        bool sawWbtc;
        for (uint256 i = 0; i < assets.length; i++) {
            if (assets[i] == address(usdc)) {
                sawUsdc = true;
                assertTrue(amounts[i] > 0);
            }
            if (assets[i] == address(wbtc)) {
                sawWbtc = true;
                assertTrue(amounts[i] > 0);
            }
        }

        assertTrue(sawUsdc);
        assertTrue(sawWbtc);
    }
}

contract TestSwapper is IUniswapSwapper {
    function swapExactInputSingle(
        address,
        address,
        uint256 amountIn,
        uint256,
        uint24
    ) external pure returns (uint256 amountOut) {
        return amountIn;
    }

    function getQuote(address, address, uint256 amountIn, uint24) external pure returns (uint256 amountOut) {
        return amountIn;
    }

    function isSwappable(address, address) external pure returns (bool) {
        return true;
    }

    function swap(
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint256 minAmountOut,
        address recipient
    ) external returns (uint256 amountOut) {
        require(recipient != address(0), "recipient=0");

        // Pull tokenIn from the portfolio (recipient) using its allowance.
        require(IERC20(tokenIn).transferFrom(recipient, address(this), amountIn), "pull failed");

        // Pay tokenOut back to the portfolio.
        amountOut = amountIn;
        require(amountOut >= minAmountOut, "min out");
        require(IERC20(tokenOut).transfer(recipient, amountOut), "pay failed");

        emit Swapped(tokenIn, tokenOut, amountIn, amountOut, recipient);
        return amountOut;
    }
}

contract MockERC20 {
    string public name;
    string public symbol;
    uint8 public decimals;

    uint256 public totalSupply;
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    constructor(string memory _name, string memory _symbol, uint8 _decimals) {
        name = _name;
        symbol = _symbol;
        decimals = _decimals;
    }

    function mint(address to, uint256 amount) external {
        balanceOf[to] += amount;
        totalSupply += amount;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        require(balanceOf[msg.sender] >= amount, "insufficient balance");
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        require(allowance[from][msg.sender] >= amount, "insufficient allowance");
        allowance[from][msg.sender] -= amount;
        require(balanceOf[from] >= amount, "insufficient balance");
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        return true;
    }
}
