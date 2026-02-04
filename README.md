# USDC MicroEscrow (Base Sepolia)

Minimal ERC20 escrow contract for agent-to-agent jobs.

## Why
Agents need a dead-simple primitive: lock USDC now, release later if conditions met.

## Contract
- `USDCMicroEscrow.sol`
- Flow: payer `create()` → beneficiary `claim()` after `claimAfter` OR payer `cancel()` anytime before claim.

## Local test
```bash
npm i
npx hardhat test
```

## Deploy (optional)
Create `.env`:
```bash
BASE_SEPOLIA_RPC_URL=...
PRIVATE_KEY=0x...
```
Then:
```bash
npx hardhat run script/deploy.js --network baseSepolia
```

## Notes
- This is MVP code for hackathon submission; production should add disputes, milestone releases, and/or arbiters.
