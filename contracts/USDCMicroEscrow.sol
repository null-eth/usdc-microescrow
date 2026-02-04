// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
  function transfer(address to, uint256 amount) external returns (bool);
  function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

/// @title USDCMicroEscrow
/// @notice Minimal ERC20 escrow for agent-to-agent jobs. Payer locks USDC, beneficiary claims after deadline unless canceled.
contract USDCMicroEscrow {
  struct Escrow {
    address payer;
    address beneficiary;
    address token;
    uint256 amount;
    uint64  createdAt;
    uint64  claimAfter; // unix timestamp
    bool    claimed;
    bool    canceled;
  }

  uint256 public nextId;
  mapping(uint256 => Escrow) public escrows;

  event EscrowCreated(uint256 indexed id, address indexed payer, address indexed beneficiary, address token, uint256 amount, uint64 claimAfter);
  event EscrowCanceled(uint256 indexed id);
  event EscrowClaimed(uint256 indexed id);

  error NotPayer();
  error NotBeneficiary();
  error InvalidParams();
  error NotClaimableYet();
  error AlreadyFinal();

  function create(address token, address beneficiary, uint256 amount, uint64 claimAfter) external returns (uint256 id) {
    if (token == address(0) || beneficiary == address(0) || amount == 0) revert InvalidParams();
    if (claimAfter <= block.timestamp) revert InvalidParams();

    id = nextId++;
    escrows[id] = Escrow({
      payer: msg.sender,
      beneficiary: beneficiary,
      token: token,
      amount: amount,
      createdAt: uint64(block.timestamp),
      claimAfter: claimAfter,
      claimed: false,
      canceled: false
    });

    bool ok = IERC20(token).transferFrom(msg.sender, address(this), amount);
    require(ok, 'TRANSFER_FROM_FAILED');

    emit EscrowCreated(id, msg.sender, beneficiary, token, amount, claimAfter);
  }

  function cancel(uint256 id) external {
    Escrow storage e = escrows[id];
    if (e.claimed || e.canceled) revert AlreadyFinal();
    if (msg.sender != e.payer) revert NotPayer();

    e.canceled = true;
    bool ok = IERC20(e.token).transfer(e.payer, e.amount);
    require(ok, 'TRANSFER_FAILED');

    emit EscrowCanceled(id);
  }

  function claim(uint256 id) external {
    Escrow storage e = escrows[id];
    if (e.claimed || e.canceled) revert AlreadyFinal();
    if (msg.sender != e.beneficiary) revert NotBeneficiary();
    if (block.timestamp < e.claimAfter) revert NotClaimableYet();

    e.claimed = true;
    bool ok = IERC20(e.token).transfer(e.beneficiary, e.amount);
    require(ok, 'TRANSFER_FAILED');

    emit EscrowClaimed(id);
  }
}
