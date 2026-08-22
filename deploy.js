import { network } from "hardhat";

async function main() {
    console.log("Deploying FreelanceEscrow contract...");

    const { ethers } = await network.create();

    const [deployer] = await ethers.getSigners();

    console.log("Deploying account:", deployer.address);

    const balance = await ethers.provider.getBalance(deployer.address);

    console.log(
        "Account balance:",
        ethers.formatEther(balance),
        "ETH"
    );

    // Account #0 will be the arbitrator
    const arbitrator = deployer.address;

    console.log("Arbitrator:", arbitrator);

    const FreelanceEscrow =
        await ethers.getContractFactory("FreelanceEscrow");

    const escrow = await FreelanceEscrow.deploy(arbitrator);

    await escrow.waitForDeployment();

    const contractAddress = await escrow.getAddress();

    console.log("");
    console.log("FreelanceEscrow deployed successfully!");
    console.log("Contract address:", contractAddress);
    console.log("Arbitrator address:", arbitrator);
}

main().catch((error) => {
    console.error(error);
    process.exitCode = 1;
});