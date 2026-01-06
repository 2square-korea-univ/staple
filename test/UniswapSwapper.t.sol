// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";
import "../src/UniswapSwapper.sol";

contract UniswapSwapperTest is Test {
    UniswapSwapper public swapper;
    address public owner = address(0x1);
    address public user = address(0x2);

    MockERC20 public mockUSDC;
    MockERC20 public mockWBTC;

    function setUp() public {
        vm.startPrank(owner);
        swapper = new UniswapSwapper();
        vm.stopPrank();

        mockUSDC = new MockERC20("USDC", "USDC", 6);
        mockWBTC = new MockERC20("WBTC", "WBTC", 8);
    }

    function test_constructor() public view {
        assertEq(swapper.owner(), owner);
    }

    function test_getQuote_matchesImplementation() public view {
        uint256 amountIn = 1000e6;
        uint256 quote = swapper.getQuote(address(mockUSDC), address(mockWBTC), amountIn, 3000);
        assertEq(quote, (amountIn * 99) / 100);
    }

    function test_swapExactInputSingle_basic() public {
        vm.startPrank(owner);

        uint256 swapAmount = 1000e6;
        mockUSDC.mint(address(swapper), swapAmount);

        uint256 expectedOut = (swapAmount * 99) / 100;
        uint256 amountOut = swapper.swapExactInputSingle(address(mockUSDC), address(mockWBTC), swapAmount, expectedOut, 3000);

        assertEq(amountOut, expectedOut);

        vm.stopPrank();
    }

    function test_swapExactInputSingle_insufficientBalance() public {
        vm.startPrank(owner);

        vm.expectRevert("Uniswap: insufficient balance");
        swapper.swapExactInputSingle(address(mockUSDC), address(mockWBTC), 1, 1, 3000);

        vm.stopPrank();
    }

    function test_swapExactInputSingle_insufficientOutput() public {
        vm.startPrank(owner);

        uint256 swapAmount = 1000e6;
        mockUSDC.mint(address(swapper), swapAmount);

        vm.expectRevert("Uniswap: insufficient output");
        swapper.swapExactInputSingle(address(mockUSDC), address(mockWBTC), swapAmount, swapAmount, 3000);

        vm.stopPrank();
    }

    function test_isSwappable_alwaysTrue() public view {
        assertTrue(swapper.isSwappable(address(mockUSDC), address(mockWBTC)));
        assertTrue(swapper.isSwappable(address(0x999), address(mockWBTC)));
    }

    function test_revert_swap_notOwner() public {
        vm.startPrank(user);

        vm.expectRevert(abi.encodeWithSignature("OwnableUnauthorizedAccount(address)", user));
        swapper.swapExactInputSingle(address(mockUSDC), address(mockWBTC), 1, 1, 3000);

        vm.stopPrank();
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
        require(balanceOf[from] >= amount, "insufficient balance");
        require(allowance[from][msg.sender] >= amount, "insufficient allowance");
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        return true;
    }
}
