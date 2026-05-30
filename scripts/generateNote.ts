/**
 * generateNote.ts — run off-chain to create a deposit note.
 *
 * Usage:
 *   npx ts-node scripts/generateNote.ts
 *
 * Output: a JSON object with:
 *   - secret       (keep private — do NOT share)
 *   - nullifier    (keep private — do NOT share)
 *   - commitment   (paste into deposit field on noctum.io/send)
 *   - nullifierHash (paste into withdraw field on noctum.io/send)
 *   - proof        (paste into proof field on withdraw)
 */
import { ethers } from "ethers";

function randomBytes32(): string {
  return ethers.hexlify(ethers.randomBytes(32));
}

function main() {
  const secret = randomBytes32();
  const nullifier = randomBytes32();

  const commitment = ethers.keccak256(
    ethers.AbiCoder.defaultAbiCoder().encode(
      ["bytes32", "bytes32"],
      [secret, nullifier]
    )
  );

  const nullifierHash = ethers.keccak256(
    ethers.AbiCoder.defaultAbiCoder().encode(["bytes32"], [nullifier])
  );

  const proof = ethers.AbiCoder.defaultAbiCoder().encode(
    ["bytes32", "bytes32"],
    [secret, nullifier]
  );

  console.log("\n=== NOCTUM DEPOSIT NOTE ===");
  console.log("Keep secret and nullifier PRIVATE. Never share them.");
  console.log("If you lose them, your ETH cannot be recovered.\n");
  console.log(
    JSON.stringify({ secret, nullifier, commitment, nullifierHash, proof }, null, 2)
  );
  console.log("\n=== WHAT TO USE ===");
  console.log("Deposit  ->  commitment:   ", commitment);
  console.log("Withdraw ->  proof:        ", proof);
  console.log("Withdraw ->  nullifierHash:", nullifierHash);
}

main();
