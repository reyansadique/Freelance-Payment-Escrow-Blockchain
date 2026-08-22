import React, { useState } from "react";
import { ethers } from "ethers";

const HARDHAT_CHAIN_ID = "0x7a69"; // 31337

async function switchToHardhat() {
  try {
    await window.ethereum.request({
      method: "wallet_switchEthereumChain",
      params: [{ chainId: HARDHAT_CHAIN_ID }],
    });
  } catch (error) {
    // Hardhat Local is not added yet
    if (error.code === 4902) {
      await window.ethereum.request({
        method: "wallet_addEthereumChain",
        params: [
          {
            chainId: HARDHAT_CHAIN_ID,
            chainName: "Hardhat Local",
            nativeCurrency: {
              name: "Ether",
              symbol: "ETH",
              decimals: 18,
            },
            rpcUrls: ["http://127.0.0.1:8545"],
          },
        ],
      });
    } else {
      throw error;
    }
  }
}

function Wallet() {
  const [account, setAccount] = useState("");
  const [error, setError] = useState("");

  const connectWallet = async () => {
    try {
      setError("");

      if (!window.ethereum) {
        setError("MetaMask is not installed.");
        return;
      }

      // Force MetaMask to Hardhat Local
      await switchToHardhat();

      const provider = new ethers.BrowserProvider(window.ethereum);

      await provider.send("eth_requestAccounts", []);

      // Verify network
      const network = await provider.getNetwork();

      if (network.chainId !== 31337n) {
        setError("Wrong network. Please use Hardhat Local.");
        return;
      }

      const signer = await provider.getSigner();
      const address = await signer.getAddress();

      setAccount(address);
    } catch (err) {
      console.error(err);
      setError(err.message || "Failed to connect wallet.");
    }
  };

  return (
    <div>
      <button onClick={connectWallet}>
        Connect MetaMask
      </button>

      {account && (
        <p>
          Connected Account: {account}
        </p>
      )}

      {error && (
        <p style={{ color: "red" }}>
          {error}
        </p>
      )}
    </div>
  );
}

export default Wallet;