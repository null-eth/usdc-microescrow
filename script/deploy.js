const { ethers } = require('hardhat');

async function main() {
  const Escrow = await ethers.getContractFactory('USDCMicroEscrow');
  const escrow = await Escrow.deploy();
  await escrow.waitForDeployment();
  console.log('USDCMicroEscrow deployed to:', await escrow.getAddress());
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
