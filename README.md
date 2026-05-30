# noctum-contracts

  Solidity smart contracts for Noctum Protocol — privacy pools on Base L2.

  Anonymous ETH and token transfers using a commit-reveal scheme. The on-chain link between depositor and recipient is broken.

  **Network:** Base Mainnet (Chain ID: 8453)

  ## Contracts

  | Contract | Description |
  |---|---|
  | `NoctumPool.sol` | Privacy pool — fixed-denomination commit/reveal |
  | `NoctumPoolFactory.sol` | Factory for deploying denomination-specific pools |
  | `MerkleTreeWithHistory.sol` | On-chain Merkle tree for deposit commitments |
  | `HashVerifier.sol` | ZK hash verification |
  | `IVerifier.sol` | Verifier interface |

  ## How It Works

  1. **Deposit** — User deposits a fixed denomination (0.001, 0.005, 0.01, 0.1, 1.0 ETH). A cryptographic commitment is stored in the Merkle tree. The user receives a secret note off-chain.
  2. **Wait** — Anonymity set grows as more users deposit.
  3. **Withdraw** — Submit the secret note to any address. A ZK proof proves note ownership without revealing which deposit it corresponds to. The relayer pays gas.

  ## Getting Started

  ```bash
  pnpm install

  # Compile
  npx hardhat compile

  # Test
  npx hardhat test

  # Deploy to Base
  npx hardhat run scripts/deploy.ts --network base
  ```

  ## Environment

  ```
  DEPLOYER_PRIVATE_KEY=0x...
  BASE_RPC_URL=https://mainnet.base.org
  ```

  ## License

  MIT
  