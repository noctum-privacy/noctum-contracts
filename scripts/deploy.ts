import { ethers } from "hardhat";
import fs from "fs";
import path from "path";

const DENOMINATIONS: { wei: bigint; label: string }[] = [
  { wei: ethers.parseEther("0.01"), label: "0.01 ETH" },
  { wei: ethers.parseEther("0.1"),  label: "0.1 ETH"  },
  { wei: ethers.parseEther("1.0"),  label: "1.0 ETH"  },
  { wei: ethers.parseEther("10"),   label: "10 ETH"   },
];

async function main() {
  const [deployer] = await ethers.getSigners();
  const network = await ethers.provider.getNetwork();

  console.log("Network:", network.name, "chainId:", network.chainId.toString());
  console.log("Deployer:", deployer.address);

  const balance = await ethers.provider.getBalance(deployer.address);
  console.log("Balance:", ethers.formatEther(balance), "ETH");

  if (balance < ethers.parseEther("0.01")) {
    throw new Error("Insufficient ETH for deployment — need at least 0.01 ETH for gas");
  }

  // 1. Deploy factory (also deploys HashVerifier internally)
  console.log("\nDeploying NoctumPoolFactory...");
  const Factory = await ethers.getContractFactory("NoctumPoolFactory");
  const factory = await Factory.deploy(deployer.address);
  await factory.waitForDeployment();
  const factoryAddress = await factory.getAddress();
  console.log("NoctumPoolFactory deployed:", factoryAddress);

  const verifierAddress = await factory.verifier();
  console.log("HashVerifier deployed:", verifierAddress);

  // 2. Deploy each denomination pool
  const poolAddresses: Record<string, string> = {};
  for (const { wei, label } of DENOMINATIONS) {
    console.log(`\nCreating pool: ${label}...`);
    const tx = await factory.createPool(wei, label);
    await tx.wait();
    const poolAddress = await factory.getPool(wei);
    poolAddresses[label] = poolAddress;
    console.log(`Pool ${label} deployed:`, poolAddress);
  }

  // 3. Write deployment addresses to JSON
  const deployment = {
    network: network.name,
    chainId: network.chainId.toString(),
    deployer: deployer.address,
    deployedAt: new Date().toISOString(),
    factory: factoryAddress,
    verifier: verifierAddress,
    pools: poolAddresses,
  };

  const outPath = path.join(__dirname, "../deployments.json");
  fs.writeFileSync(outPath, JSON.stringify(deployment, null, 2));
  console.log("\nDeployment saved to contracts/deployments.json");
  console.log(JSON.stringify(deployment, null, 2));
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
