import { ethers } from "hardhat";
import fs from "fs";
import path from "path";

async function main() {
  const deploymentPath = path.join(__dirname, "../deployments.json");
  const deployment = JSON.parse(fs.readFileSync(deploymentPath, "utf8"));

  const factory = await ethers.getContractAt("NoctumPoolFactory", deployment.factory);
  const all = await factory.getAllPools();

  console.log("All pools from factory:");
  const poolMap: Record<string, string> = {};
  for (const p of all) {
    const label = p.label as string;
    const addr = p.pool as string;
    const denom = (p.denomination as bigint).toString();
    console.log(`  ${label} => ${addr} (${denom} wei)`);
    poolMap[label] = addr;
  }

  deployment.pools = poolMap;
  fs.writeFileSync(deploymentPath, JSON.stringify(deployment, null, 2));
  console.log("\ndeployments.json updated.");
}

main().catch((err) => { console.error(err); process.exit(1); });
