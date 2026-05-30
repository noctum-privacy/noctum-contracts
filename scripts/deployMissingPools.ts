import { ethers } from "hardhat";
import fs from "fs";
import path from "path";

async function main() {
  const [deployer] = await ethers.getSigners();
  const network = await ethers.provider.getNetwork();

  console.log("Network:", network.name, "chainId:", network.chainId.toString());
  console.log("Deployer:", deployer.address);
  const balance = await ethers.provider.getBalance(deployer.address);
  console.log("Balance:", ethers.formatEther(balance), "ETH");

  const deploymentPath = path.join(__dirname, "../deployments.json");
  const deployment = JSON.parse(fs.readFileSync(deploymentPath, "utf8"));

  const factory = await ethers.getContractAt("NoctumPoolFactory", deployment.factory);

  const missing: { wei: bigint; label: string }[] = [
    { wei: ethers.parseEther("0.1"),  label: "0.1 ETH" },
    { wei: ethers.parseEther("1.0"),  label: "1.0 ETH" },
    { wei: ethers.parseEther("10"),   label: "10 ETH"  },
  ];

  for (const { wei, label } of missing) {
    const existing = await factory.getPool(wei);
    if (existing !== ethers.ZeroAddress) {
      console.log(`Pool ${label} already exists:`, existing);
      deployment.pools[label] = existing;
      continue;
    }
    console.log(`\nDeploying pool: ${label}...`);
    try {
      const tx = await factory.createPool(wei, label, { gasLimit: 6_000_000 });
      const receipt = await tx.wait();
      console.log("tx:", receipt?.hash);
      const addr = await factory.getPool(wei);
      deployment.pools[label] = addr;
      console.log(`Pool ${label}:`, addr);
    } catch (err) {
      console.error(`Failed to deploy ${label}:`, (err as Error).message);
    }
  }

  fs.writeFileSync(deploymentPath, JSON.stringify(deployment, null, 2));
  console.log("\nUpdated deployments.json");
  console.log(JSON.stringify(deployment.pools, null, 2));
}

main().catch((err) => { console.error(err); process.exit(1); });
