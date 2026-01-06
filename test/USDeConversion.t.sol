// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";

import "../src/StapleToken.sol";
import "../src/PortfolioManager.sol";
import "../src/UniswapSwapper.sol";

contract USDeConversionTest is Test {
    StapleToken public staple;
    PortfolioManager public portfolio;
    UniswapSwapper public swapper;

    address public owner = address(0x1);
    address public user = address(0x2);

    MockERC20 public mockUSDe;

    function setUp() public {
        vm.startPrank(owner);

        portfolio = new PortfolioManager();
        swapper = new UniswapSwapper();
        staple = new StapleToken();

        mockUSDe = new MockERC20("USDe", "USDe", 18);

        portfolio.addStablecoin(address(mockUSDe));

        staple.initialize(address(portfolio), address(swapper), owner);
        portfolio.setController(address(staple));

        vm.stopPrank();

        mockUSDe.mint(user, 1000e18);
        vm.prank(user);
        mockUSDe.approve(address(staple), type(uint256).max);
    }

    function test_depositUSDe_mintsStaple() public {
        vm.prank(user);
        uint256 minted = staple.deposit(address(mockUSDe), 100e18);

        assertEq(minted, 100e18);
        assertEq(staple.balanceOf(user), 100e18);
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
