import { ethers } from "ethers";
import FreelanceEscrowArtifact from "../abi/FreelanceEscrow.json";

export const CONTRACT_ADDRESS =
  "0x5FbDB2315678afecb367f032d93F642f64180aa3";

export const CONTRACT_ABI = FreelanceEscrowArtifact.abi;

export function getContract(signerOrProvider) {
  return new ethers.Contract(
    CONTRACT_ADDRESS,
    CONTRACT_ABI,
    signerOrProvider
  );
}