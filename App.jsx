import React from "react";
import Wallet from "./components/Wallet.jsx";
import CreateEscrow from "./components/CreateEscrow.jsx";

function App() {
  return (
    <div>
      <h1>Freelance Payment Escrow</h1>

      <p>Blockchain Escrow Platform</p>

      <Wallet />

      <CreateEscrow />
    </div>
  );
}

export default App;