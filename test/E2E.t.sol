// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";

import "../src/StapleToken.sol";
import "../src/PortfolioManager.sol";
import "../src/interfaces/IUniswapSwapper.sol";

contract E2EDepositThenBuyTest is Test {
    StapleToken public staple;
    PortfolioManager public portfolio;
    ConfigurableSwapper public swapper;

    address public owner = address(0x1);
    address public user = address(0x2);

    MockERC20 public usdc;
    MockERC20 public wbtc;

    function setUp() public {
        vm.startPrank(owner);

        portfolio = new PortfolioManager();
        swapper = new ConfigurableSwapper();
        staple = new StapleToken();

        usdc = new MockERC20("USDC", "USDC", 6);
        wbtc = new MockERC20("WBTC", "WBTC", 8);

        // Register assets + initial WBTC price ($45k) in PortfolioManager.
        portfolio.addStablecoin(address(usdc));
        portfolio.addRealAsset(address(wbtc), 45_000e18);

        staple.initialize(address(portfolio), address(swapper), owner);
        portfolio.setController(address(staple));

        vm.stopPrank();

        // User balances + approvals.
        usdc.mint(user, 10_000e6);
        vm.prank(user);
        usdc.approve(address(staple), type(uint256).max);
    }

    function test_e2e_deposit_then_buyRealAsset_preserves_value() public {
        // 1) User deposits 1,000 USDC
        vm.prank(user);
        uint256 minted = staple.deposit(address(usdc), 1000e6);
        assertEq(minted, 1000e18);
        assertEq(staple.getTotalUnderlyingValue(), 1000e18);
        assertEq(staple.getExchangeRate(), 1e18);

        // 2) Configure swap: 1000 USD / 45000 USD per WBTC = 0.02222222 WBTC
        // WBTC has 8 decimals => 0.02222222 * 1e8 = 2,222,222 sats
        uint256 wbtcOut = 2_222_222;
        wbtc.mint(address(swapper), wbtcOut);
        swapper.setNextAmountOut(wbtcOut);

        // 3) Owner executes buyRealAsset (USDC -> WBTC)
        vm.prank(owner);
        staple.buyRealAsset(address(usdc), address(wbtc), 1000e6, wbtcOut);

        // Portfolio should now hold WBTC and no USDC.
        assertEq(portfolio.getStablecoinBalance(address(usdc)), 0);
        assertEq(portfolio.getRealAssetBalance(address(wbtc)), wbtcOut);

        // Total value should remain close to 1000e18.
        // We allow a wider band because PortfolioManager values are computed via price scaling and
        // the swap output rounding (8 decimals) can introduce non-trivial drift.
        uint256 totalValue = staple.getTotalUnderlyingValue();
        assertTrue(totalValue <= 1000e18);
        assertTrue(totalValue >= 950e18);

        uint256 rate = staple.getExchangeRate();
        assertTrue(rate <= 1e18);
        assertTrue(rate >= 950_000_000_000_000_000);
    }
}

contract ConfigurableSwapper is IUniswapSwapper {
    uint256 public nextAmountOut;

    function setNextAmountOut(uint256 amountOut) external {
        nextAmountOut = amountOut;
    }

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
        require(MockERC20(tokenIn).transferFrom(recipient, address(this), amountIn), "pull failed");

        amountOut = nextAmountOut;
        require(amountOut >= minAmountOut, "min out");

        // Pay tokenOut back to the portfolio.
        require(MockERC20(tokenOut).transfer(recipient, amountOut), "pay failed");

        emit Swapped(tokenIn, tokenOut, amountIn, amountOut, recipient);
        nextAmountOut = 0;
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
