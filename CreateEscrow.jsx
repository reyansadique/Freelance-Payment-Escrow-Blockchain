import React, { useState } from "react";
import { ethers } from "ethers";
import { getContract } from "./contract";

function CreateEscrow() {
  const [freelancer, setFreelancer] = useState("");
  const [projectTitle, setProjectTitle] = useState("");
  const [amount, setAmount] = useState("");
  const [status, setStatus] = useState("");

  const createEscrow = async () => {
    try {
      setStatus("Creating escrow...");

      // Check MetaMask
      if (!window.ethereum) {
        setStatus("MetaMask is not installed.");
        return;
      }

      // Check fields
      if (!freelancer || !projectTitle || !amount) {
        setStatus("Please fill all fields.");
        return;
      }

      // Check freelancer address
      if (!ethers.isAddress(freelancer)) {
        setStatus("Invalid freelancer address.");
        return;
      }

      // Check amount
      if (Number(amount) <= 0) {
        setStatus("Amount must be greater than 0.");
        return;
      }

      // Connect to MetaMask
      const provider = new ethers.BrowserProvider(window.ethereum);

      // Make sure the wallet is connected
      await provider.send("eth_requestAccounts", []);

      const signer = await provider.getSigner();

      // Get smart contract
      const contract = getContract(signer);

      // Convert ETH to Wei
      const amountInWei = ethers.parseEther(amount);

      // Create escrow and SEND ETH
      const tx = await contract.createEscrow(
        freelancer,
        projectTitle,
        amountInWei,
        {
          value: amountInWei
        }
      );

      setStatus(
        "Transaction submitted. Waiting for confirmation..."
      );

      // Wait for blockchain confirmation
      await tx.wait();

      setStatus(
        `Escrow created successfully! Transaction: ${tx.hash}`
      );

      // Clear form
      setFreelancer("");
      setProjectTitle("");
      setAmount("");

    } catch (error) {
      console.error("Create Escrow Error:", error);

      // User rejected MetaMask
      if (
        error?.code === 4001 ||
        error?.info?.error?.code === 4001
      ) {
        setStatus("Transaction rejected by user.");
        return;
      }

      // Solidity require() failure
      if (error?.reason) {
        setStatus(`Transaction failed: ${error.reason}`);
        return;
      }

      // ethers error
      if (error?.shortMessage) {
        setStatus(`Transaction failed: ${error.shortMessage}`);
        return;
      }

      setStatus(
        `Transaction failed: ${
          error?.message || "Unknown error"
        }`
      );
    }
  };

  return (
    <div style={{ marginTop: "30px" }}>
      <h2>Create Escrow</h2>

      <div>
        <label>Freelancer Address</label>
        <br />

        <input
          type="text"
          placeholder="0x..."
          value={freelancer}
          onChange={(e) => setFreelancer(e.target.value)}
          style={{
            width: "400px",
            padding: "8px"
          }}
        />
      </div>

      <br />

      <div>
        <label>Project Title</label>
        <br />

        <input
          type="text"
          placeholder="Website Development"
          value={projectTitle}
          onChange={(e) => setProjectTitle(e.target.value)}
          style={{
            width: "400px",
            padding: "8px"
          }}
        />
      </div>

      <br />

      <div>
        <label>Escrow Amount (ETH)</label>
        <br />

        <input
          type="number"
          step="0.001"
          min="0"
          placeholder="0.1"
          value={amount}
          onChange={(e) => setAmount(e.target.value)}
          style={{
            width: "400px",
            padding: "8px"
          }}
        />
      </div>

      <br />

      <button onClick={createEscrow}>
        Create Escrow
      </button>

      {status && (
        <p
          style={{
            marginTop: "15px",
            maxWidth: "700px",
            wordBreak: "break-word"
          }}
        >
          {status}
        </p>
      )}
    </div>
  );
}

export default CreateEscrow;