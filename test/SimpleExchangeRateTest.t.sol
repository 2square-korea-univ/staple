// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";

import "../src/StapleToken.sol";
import "../src/PortfolioManager.sol";
import "../src/UniswapSwapper.sol";

contract SimpleExchangeRateTest is Test {
    StapleToken public staple;
    PortfolioManager public portfolio;
    UniswapSwapper public swapper;

    address public owner = address(0x1);
    address public user = address(0x2);

    MockERC20 public mockUSDC;

    function setUp() public {
        vm.startPrank(owner);

        portfolio = new PortfolioManager();
        swapper = new UniswapSwapper();
        staple = new StapleToken();

        mockUSDC = new MockERC20("USDC", "USDC", 6);

        portfolio.addStablecoin(address(mockUSDC));

        staple.initialize(address(portfolio), address(swapper), owner);
        portfolio.setController(address(staple));

        vm.stopPrank();

        mockUSDC.mint(user, 10_000e6);

        vm.prank(user);
        mockUSDC.approve(address(staple), type(uint256).max);
    }

    function test_exchangeRate_emptyPortfolio() public view {
        assertEq(staple.getExchangeRate(), 1e18);
        assertEq(staple.getTotalUnderlyingValue(), 0);
    }

    function test_exchangeRate_withStablecoinDeposit() public {
        vm.prank(user);
        staple.deposit(address(mockUSDC), 1000e6);

        assertEq(staple.getExchangeRate(), 1e18);
        assertEq(staple.getStablecoinValue(), 1000e18);
        assertEq(staple.getTotalUnderlyingValue(), 1000e18);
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
