// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract FreelanceEscrow is ReentrancyGuard {

    // --------------------------------------------------
    // ESCROW STATES
    // --------------------------------------------------

    enum EscrowState {
        CREATED,
        FUNDED,
        IN_PROGRESS,
        SUBMITTED,
        COMPLETED,
        CANCELLED,
        DISPUTED,
        REFUNDED
    }

    // --------------------------------------------------
    // ESCROW STRUCTURE
    // --------------------------------------------------

    struct Escrow {
        uint256 projectId;
        address payable client;
        address payable freelancer;
        uint256 amount;
        string projectTitle;
        EscrowState state;
        uint256 createdAt;
    }

    // --------------------------------------------------
    // STATE VARIABLES
    // --------------------------------------------------

    uint256 private nextProjectId = 1;

    address public immutable arbitrator;

    mapping(uint256 => Escrow) private escrows;

    // --------------------------------------------------
    // EVENTS
    // --------------------------------------------------

    event EscrowCreated(
        uint256 indexed projectId,
        address indexed client,
        address indexed freelancer,
        uint256 amount,
        string projectTitle
    );

    event FundsDeposited(
        uint256 indexed projectId,
        address indexed client,
        uint256 amount
    );

    event WorkStarted(
        uint256 indexed projectId,
        address indexed freelancer
    );

    event WorkSubmitted(
        uint256 indexed projectId,
        address indexed freelancer
    );

    event PaymentReleased(
        uint256 indexed projectId,
        address indexed freelancer,
        uint256 amount
    );

    event RefundIssued(
        uint256 indexed projectId,
        address indexed client,
        uint256 amount
    );

    event DisputeRaised(
        uint256 indexed projectId,
        address indexed raisedBy
    );

    event DisputeResolved(
        uint256 indexed projectId,
        address indexed recipient,
        uint256 amount
    );

    // --------------------------------------------------
    // MODIFIERS
    // --------------------------------------------------

    modifier escrowExists(uint256 projectId) {
        require(
            projectId > 0 && projectId < nextProjectId,
            "Escrow does not exist"
        );
        _;
    }

    modifier onlyClient(uint256 projectId) {
        require(
            msg.sender == escrows[projectId].client,
            "Only client"
        );
        _;
    }

    modifier onlyFreelancer(uint256 projectId) {
        require(
            msg.sender == escrows[projectId].freelancer,
            "Only freelancer"
        );
        _;
    }

    modifier onlyArbitrator() {
        require(
            msg.sender == arbitrator,
            "Only arbitrator"
        );
        _;
    }

    // --------------------------------------------------
    // CONSTRUCTOR
    // --------------------------------------------------

    constructor(address _arbitrator) {
        require(
            _arbitrator != address(0),
            "Invalid arbitrator"
        );

        arbitrator = _arbitrator;
    }

    // --------------------------------------------------
    // CREATE ESCROW
    // --------------------------------------------------

    function createEscrow(
        address payable _freelancer,
        string calldata _projectTitle,
        uint256 _amount
    )
        external
        returns (uint256 projectId)
    {
        require(
            _freelancer != address(0),
            "Invalid freelancer"
        );

        require(
            _freelancer != msg.sender,
            "Client cannot be freelancer"
        );

        require(
            _amount > 0,
            "Amount must be greater than zero"
        );

        projectId = nextProjectId++;

        escrows[projectId] = Escrow({
            projectId: projectId,
            client: payable(msg.sender),
            freelancer: _freelancer,
            amount: _amount,
            projectTitle: _projectTitle,
            state: EscrowState.CREATED,
            createdAt: block.timestamp
        });

        emit EscrowCreated(
            projectId,
            msg.sender,
            _freelancer,
            _amount,
            _projectTitle
        );
    }

    // --------------------------------------------------
    // FUND ESCROW
    // --------------------------------------------------

    function fundEscrow(
        uint256 projectId
    )
        external
        payable
        escrowExists(projectId)
        onlyClient(projectId)
        nonReentrant
    {
        Escrow storage escrow = escrows[projectId];

        require(
            escrow.state == EscrowState.CREATED,
            "Escrow not in CREATED state"
        );

        require(
            msg.value == escrow.amount,
            "Incorrect funding amount"
        );

        escrow.state = EscrowState.FUNDED;

        emit FundsDeposited(
            projectId,
            msg.sender,
            msg.value
        );
    }

    // --------------------------------------------------
    // START WORK
    // --------------------------------------------------

    function startWork(
        uint256 projectId
    )
        external
        escrowExists(projectId)
        onlyFreelancer(projectId)
    {
        Escrow storage escrow = escrows[projectId];

        require(
            escrow.state == EscrowState.FUNDED,
            "Escrow must be funded"
        );

        escrow.state = EscrowState.IN_PROGRESS;

        emit WorkStarted(
            projectId,
            msg.sender
        );
    }

    // --------------------------------------------------
    // SUBMIT WORK
    // --------------------------------------------------

    function submitWork(
        uint256 projectId
    )
        external
        escrowExists(projectId)
        onlyFreelancer(projectId)
    {
        Escrow storage escrow = escrows[projectId];

        require(
            escrow.state == EscrowState.IN_PROGRESS,
            "Work must be in progress"
        );

        escrow.state = EscrowState.SUBMITTED;

        emit WorkSubmitted(
            projectId,
            msg.sender
        );
    }

    // --------------------------------------------------
    // APPROVE AND RELEASE PAYMENT
    // --------------------------------------------------

    function approveAndReleasePayment(
        uint256 projectId
    )
        external
        escrowExists(projectId)
        onlyClient(projectId)
        nonReentrant
    {
        Escrow storage escrow = escrows[projectId];

        require(
            escrow.state == EscrowState.SUBMITTED,
            "Work must be submitted"
        );

        uint256 payment = escrow.amount;

        // Effects before external interaction
        escrow.state = EscrowState.COMPLETED;
        escrow.amount = 0;

        // Transfer payment to freelancer
        (bool success, ) = escrow.freelancer.call{
            value: payment
        }("");

        require(
            success,
            "Payment transfer failed"
        );

        emit PaymentReleased(
            projectId,
            escrow.freelancer,
            payment
        );
    }

    // --------------------------------------------------
    // CANCEL AND REFUND
    // --------------------------------------------------

    function cancelAndRefund(
        uint256 projectId
    )
        external
        escrowExists(projectId)
        onlyClient(projectId)
        nonReentrant
    {
        Escrow storage escrow = escrows[projectId];

        require(
            escrow.state == EscrowState.FUNDED,
            "Can only cancel funded escrow"
        );

        uint256 refundAmount = escrow.amount;

        escrow.state = EscrowState.REFUNDED;
        escrow.amount = 0;

        (bool success, ) = escrow.client.call{
            value: refundAmount
        }("");

        require(
            success,
            "Refund transfer failed"
        );

        emit RefundIssued(
            projectId,
            escrow.client,
            refundAmount
        );
    }

    // --------------------------------------------------
    // RAISE DISPUTE
    // --------------------------------------------------

    function raiseDispute(
        uint256 projectId
    )
        external
        escrowExists(projectId)
    {
        Escrow storage escrow = escrows[projectId];

        require(
            msg.sender == escrow.client ||
            msg.sender == escrow.freelancer,
            "Not participant"
        );

        require(
            escrow.state == EscrowState.FUNDED ||
            escrow.state == EscrowState.IN_PROGRESS ||
            escrow.state == EscrowState.SUBMITTED,
            "Cannot dispute current state"
        );

        escrow.state = EscrowState.DISPUTED;

        emit DisputeRaised(
            projectId,
            msg.sender
        );
    }

    // --------------------------------------------------
    // RESOLVE DISPUTE
    // --------------------------------------------------

    function resolveDispute(
        uint256 projectId,
        bool payFreelancer
    )
        external
        escrowExists(projectId)
        onlyArbitrator
        nonReentrant
    {
        Escrow storage escrow = escrows[projectId];

        require(
            escrow.state == EscrowState.DISPUTED,
            "Escrow not disputed"
        );

        uint256 settlement = escrow.amount;

        escrow.amount = 0;

        if (payFreelancer) {

            escrow.state = EscrowState.COMPLETED;

            (bool success, ) = escrow.freelancer.call{
                value: settlement
            }("");

            require(
                success,
                "Freelancer payment failed"
            );

            emit DisputeResolved(
                projectId,
                escrow.freelancer,
                settlement
            );

        } else {

            escrow.state = EscrowState.REFUNDED;

            (bool success, ) = escrow.client.call{
                value: settlement
            }("");

            require(
                success,
                "Client refund failed"
            );

            emit DisputeResolved(
                projectId,
                escrow.client,
                settlement
            );
        }
    }

    // --------------------------------------------------
    // GET ESCROW DETAILS
    // --------------------------------------------------

    function getEscrowDetails(
        uint256 projectId
    )
        external
        view
        escrowExists(projectId)
        returns (
            uint256 id,
            address client,
            address freelancer,
            uint256 amount,
            string memory projectTitle,
            EscrowState state,
            uint256 createdAt
        )
    {
        Escrow memory escrow = escrows[projectId];

        return (
            escrow.projectId,
            escrow.client,
            escrow.freelancer,
            escrow.amount,
            escrow.projectTitle,
            escrow.state,
            escrow.createdAt
        );
    }

    // --------------------------------------------------
    // GET CONTRACT BALANCE
    // --------------------------------------------------

    function getContractBalance()
        external
        view
        returns (uint256)
    {
        return address(this).balance;
    }

    // --------------------------------------------------
    // GET NEXT PROJECT ID
    // --------------------------------------------------

    function getNextProjectId()
        external
        view
        returns (uint256)
    {
        return nextProjectId;
    }

    // --------------------------------------------------
    // REJECT DIRECT ETH
    // --------------------------------------------------

    receive() external payable {
        revert("Use fundEscrow");
    }
}