const { expect } = require('chai');
const { ethers } = require('hardhat');

describe('USDCMicroEscrow', function () {
  async function deploy() {
    const [payer, beneficiary, other] = await ethers.getSigners();

    const MockERC20 = await ethers.getContractFactory('MockERC20');
    const token = await MockERC20.deploy('MockUSDC', 'mUSDC', 6);
    await token.waitForDeployment();

    const Escrow = await ethers.getContractFactory('USDCMicroEscrow');
    const escrow = await Escrow.deploy();
    await escrow.waitForDeployment();

    return { payer, beneficiary, other, token, escrow };
  }

  it('payer can create, beneficiary can claim after time', async function () {
    const { payer, beneficiary, token, escrow } = await deploy();
    const amount = 1_000_000; // 1 USDC w/6 decimals

    await token.mint(payer.address, amount);
    await token.connect(payer).approve(await escrow.getAddress(), amount);

    const now = (await ethers.provider.getBlock('latest')).timestamp;
    const claimAfter = now + 60;

    const tx = await escrow.connect(payer).create(await token.getAddress(), beneficiary.address, amount, claimAfter);
    await tx.wait();

    await expect(escrow.connect(beneficiary).claim(0)).to.be.revertedWithCustomError(escrow, 'NotClaimableYet');

    await ethers.provider.send('evm_increaseTime', [61]);
    await ethers.provider.send('evm_mine');

    await expect(escrow.connect(beneficiary).claim(0)).to.emit(escrow, 'EscrowClaimed');
    expect(await token.balanceOf(beneficiary.address)).to.equal(amount);
  });

  it('payer can cancel before claim, beneficiary cannot claim after cancel', async function () {
    const { payer, beneficiary, token, escrow } = await deploy();
    const amount = 2_000_000;

    await token.mint(payer.address, amount);
    await token.connect(payer).approve(await escrow.getAddress(), amount);

    const now = (await ethers.provider.getBlock('latest')).timestamp;
    const claimAfter = now + 60;

    await escrow.connect(payer).create(await token.getAddress(), beneficiary.address, amount, claimAfter);
    await expect(escrow.connect(payer).cancel(0)).to.emit(escrow, 'EscrowCanceled');

    await ethers.provider.send('evm_increaseTime', [61]);
    await ethers.provider.send('evm_mine');

    await expect(escrow.connect(beneficiary).claim(0)).to.be.revertedWithCustomError(escrow, 'AlreadyFinal');
  });
});
