// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/**
 * @title CLAWDReferral
 * @notice Referral system. Deposit CLAWD with a referral code.
 *         Referrer gets 10%, 5% burned, 85% credited to user.
 */
contract CLAWDReferral {
    using SafeERC20 for IERC20;

    IERC20 public immutable clawd;
    address public constant DEAD = 0x000000000000000000000000000000000000dEaD;

    uint256 public totalBurned;
    uint256 public totalReferrals;
    uint256 public totalDeposited;

    mapping(address => address) public referrer;
    mapping(address => uint256) public referralEarnings;
    mapping(address => uint256) public referralCount;
    mapping(address => uint256) public deposited;

    event Deposited(address indexed user, address indexed ref, uint256 amount, uint256 refReward, uint256 burned);

    constructor(address _clawd) {
        clawd = IERC20(_clawd);
    }

    function deposit(uint256 amount, address ref) external {
        require(amount >= 100 * 1e18, "Min 100 CLAWD");
        require(ref != msg.sender, "No self-referral");

        uint256 burnAmt = amount * 5 / 100;
        uint256 refReward = 0;
        uint256 credited;

        if (ref != address(0) && referrer[msg.sender] == address(0)) {
            referrer[msg.sender] = ref;
            refReward = amount * 10 / 100;
            credited = amount - burnAmt - refReward;
            clawd.safeTransferFrom(msg.sender, ref, refReward);
            referralEarnings[ref] += refReward;
            referralCount[ref]++;
            totalReferrals++;
        } else {
            credited = amount - burnAmt;
        }

        clawd.safeTransferFrom(msg.sender, DEAD, burnAmt);
        clawd.safeTransferFrom(msg.sender, address(this), credited);

        totalBurned += burnAmt;
        totalDeposited += credited;
        deposited[msg.sender] += credited;

        emit Deposited(msg.sender, ref, amount, refReward, burnAmt);
    }

    function getStats(address user) external view returns (uint256 dep, uint256 refs, uint256 earned) {
        return (deposited[user], referralCount[user], referralEarnings[user]);
    }
}
