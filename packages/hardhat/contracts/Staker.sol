// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import "hardhat/console.sol";
import "./ExampleExternalContract.sol";

contract Staker {
    ExampleExternalContract public exampleExternalContract;

    // Checkpoint 1: State variables
    mapping(address => uint256) public balances;
    uint256 public constant threshold = 1 ether;
    
    // Checkpoint 2: Timing variables
    uint256 public deadline = block.timestamp + 72 hours;
    bool public openForWithdraw = false;

    // Events
    event Stake(address indexed staker, uint256 amount);

    // Modifier to prevent actions after contract is completed
    modifier notCompleted() {
        require(!exampleExternalContract.completed(), "Contract already completed");
        _;
    }

    constructor(address exampleExternalContractAddress) {
        exampleExternalContract = ExampleExternalContract(exampleExternalContractAddress);
    }

    // Checkpoint 1: Stake function
    function stake() public payable {
        require(!exampleExternalContract.completed(), "Staking is closed");
        require(msg.value > 0, "Must send ETH to stake");
        
        // Update the sender's balance
        balances[msg.sender] += msg.value;
        
        // Emit the Stake event
        emit Stake(msg.sender, msg.value);
        
        console.log("Staked:", msg.value, "from:", msg.sender);
    }

    // Checkpoint 2: Execute function
    function execute() public notCompleted {
        require(block.timestamp >= deadline, "Deadline has not been reached yet");
        
        uint256 contractBalance = address(this).balance;
        
        // Check if threshold was met
        if (contractBalance >= threshold) {
            // Transfer all funds to external contract and call complete
            exampleExternalContract.complete{value: contractBalance}();
        } else {
            // Open withdrawals if threshold not met
            openForWithdraw = true;
        }
    }

    // Checkpoint 2: Withdraw function
    function withdraw() public notCompleted {
        require(openForWithdraw, "Withdrawals are not open yet");
        require(balances[msg.sender] > 0, "No balance to withdraw");
        
        uint256 amount = balances[msg.sender];
        balances[msg.sender] = 0; // Reset balance before transfer to prevent reentrancy
        
        (bool success, ) = msg.sender.call{value: amount}("");
        require(success, "Transfer failed");
        
        console.log("Withdrawn:", amount, "to:", msg.sender);
    }

    // Checkpoint 2: Time left view function
    function timeLeft() public view returns (uint256) {
        if (block.timestamp >= deadline) {
            return 0;
        }
        return deadline - block.timestamp;
    }

    // Checkpoint 3: Receive function to accept ETH directly
    receive() external payable {
        stake();
    }
}