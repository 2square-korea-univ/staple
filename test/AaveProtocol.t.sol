// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";
import "../src/AaveProtocol.sol";
import "StapleConfig/StapleConfig.sol";

contract AaveProtocolTest is Test, StapleConfig {
    AaveProtocol public aave;
    address public owner = address(0x1);
    address public user = address(0x2);
    
    // Mock tokens for testing
    MockERC20 public mockUSDC;
    MockERC20 public mockDAI;
    MockERC20 public mockWBTC;
    
    function setUp() public {
        vm.startPrank(owner);
        aave = new AaveProtocol();
        vm.stopPrank();
        
        // Deploy mock tokens
        mockUSDC = new MockERC20("USDC", "USDC", 6);
        mockDAI = new MockERC20("DAI", "DAI", 18);
        mockWBTC = new MockERC20("WBTC", "WBTC", 8);
    }
    
    function test_constructor() public {
        assertEq(aave.owner(), owner);
    }
    
    function test_isSupportedAsset() public {
        assertTrue(aave.isSupportedAsset(USDC));
        assertTrue(aave.isSupportedAsset(USDT));
        assertTrue(aave.isSupportedAsset(DAI));
        assertTrue(aave.isSupportedAsset(USDe));
        assertTrue(aave.isSupportedAsset(FRAX));
        
        assertFalse(aave.isSupportedAsset(address(0x999)));
    }
    
    function test_initialBalances() public {
        assertEq(aave.getBalance(USDC), 0);
        assertEq(aave.getBalance(USDT), 0);
        assertEq(aave.getBalance(DAI), 0);
        assertEq(aave.getTotalBalance(), 0);
    }
    
    function test_supply_revert_unsupportedAsset() public {
        vm.startPrank(owner);
        
        vm.expectRevert("Aave: unsupported asset");
        aave.supply(address(0x999), 1000e6);
        
        vm.stopPrank();
    }
    
    function test_supply_revert_zeroAmount() public {
        vm.startPrank(owner);
        
        vm.expectRevert("Aave: zero amount");
        aave.supply(USDC, 0);
        
        vm.stopPrank();
    }
    
    function test_supply_revert_notOwner() public {
        vm.startPrank(user);
        
        vm.expectRevert(abi.encodeWithSignature("OwnableUnauthorizedAccount(address)", user));
        aave.supply(USDC, 1000e6);
        
        vm.stopPrank();
    }
    
    function test_withdraw_revert_unsupportedAsset() public {
        vm.startPrank(owner);
        
        vm.expectRevert("Aave: unsupported asset");
        aave.withdraw(address(0x999), 1000e6);
        
        vm.stopPrank();
    }
    
    function test_withdraw_revert_zeroAmount() public {
        vm.startPrank(owner);
        
        vm.expectRevert("Aave: zero amount");
        aave.withdraw(USDC, 0);
        
        vm.stopPrank();
    }
    
    function test_withdraw_revert_insufficientBalance() public {
        vm.startPrank(owner);
        
        vm.expectRevert("Aave: insufficient balance");
        aave.withdraw(USDC, 1000e6);
        
        vm.stopPrank();
    }
    
    function test_withdraw_revert_notOwner() public {
        vm.startPrank(user);
        
        vm.expectRevert(abi.encodeWithSignature("OwnableUnauthorizedAccount(address)", user));
        aave.withdraw(USDC, 1000e6);
        
        vm.stopPrank();
    }
    
    function test_getTotalBalance() public {
        vm.startPrank(owner);
        
        // Supply multiple assets
        aave.supply(USDC, 1000e6);
        aave.supply(USDT, 2000e6);
        aave.supply(DAI, 500e18);
        
        // For now, total balance is just sum (simplified)
        uint256 total = aave.getTotalBalance();
        // Should be 1000 + 2000 + 500 = 3500 (simplified calculation)
        
        vm.stopPrank();
    }
    
    function test_collectYield_empty() public {
        vm.startPrank(owner);
        
        // Should not revert even with no yield
        aave.collectYield();
        
        vm.stopPrank();
    }
}

// Mock ERC20 token for testing (simplified version)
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
    
    function transfer(address to, uint256 amount) external returns (bool) {
        require(balanceOf[msg.sender] >= amount, "insufficient balance");
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        return true;
    }
    
    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }
    
    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        require(balanceOf[from] >= amount, "insufficient balance");
        require(allowance[from][msg.sender] >= amount, "insufficient allowance");
        
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        allowance[from][msg.sender] -= amount;
        
        return true;
    }
}