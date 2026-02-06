// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../contracts/CLAWDReferral.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD","CLAWD") { _mint(msg.sender, 100e27); }
}

contract CLAWDReferralTest is Test {
    CLAWDReferral public ref;
    MockCLAWD public clawd;
    address alice = address(0xA11CE);
    address bob = address(0xB0B);
    address constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 constant AMT = 10000 * 1e18;

    function setUp() public {
        clawd = new MockCLAWD();
        ref = new CLAWDReferral(address(clawd));
        clawd.transfer(alice, 1e24);
        vm.prank(alice); clawd.approve(address(ref), type(uint256).max);
    }

    function test_DepositWithRef() public {
        uint256 deadBefore = clawd.balanceOf(DEAD);
        uint256 bobBefore = clawd.balanceOf(bob);
        vm.prank(alice); ref.deposit(AMT, bob);
        assertEq(clawd.balanceOf(DEAD), deadBefore + AMT * 5 / 100);
        assertEq(clawd.balanceOf(bob), bobBefore + AMT * 10 / 100);
        assertEq(ref.deposited(alice), AMT * 85 / 100);
    }

    function test_DepositNoRef() public {
        vm.prank(alice); ref.deposit(AMT, address(0));
        assertEq(ref.deposited(alice), AMT * 95 / 100);
    }

    function test_RevertSelfRef() public {
        vm.prank(alice);
        vm.expectRevert(bytes("No self-referral"));
        ref.deposit(AMT, alice);
    }

    function test_SecondDepositNoDoubleRef() public {
        vm.prank(alice); ref.deposit(AMT, bob);
        vm.prank(alice); ref.deposit(AMT, bob);
        // Second deposit should NOT give bob another referral reward
        assertEq(ref.referralCount(bob), 1);
    }

    function test_GetStats() public {
        vm.prank(alice); ref.deposit(AMT, bob);
        (uint256 d, uint256 refs, uint256 earned) = ref.getStats(bob);
        assertEq(refs, 1);
        assertEq(earned, AMT * 10 / 100);
    }

    function test_Stats() public {
        vm.prank(alice); ref.deposit(AMT, bob);
        assertEq(ref.totalReferrals(), 1);
        assertEq(ref.totalBurned(), AMT * 5 / 100);
    }
}
