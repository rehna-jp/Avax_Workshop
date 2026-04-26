// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/BuilderConnectPOAP.sol";
import "../src/SessionToken.sol";

/**
 * @notice Deploy script for Builder Connect Workshop
 *
 * RUN:
 *   source .env
 *   forge script script/Deploy.s.sol \
 *     --rpc-url https://api.avax-test.network/ext/bc/C/rpc \
 *     --broadcast \
 *     --private-key $PRIVATE_KEY
 */
contract Deploy is Script {
    function run() external {
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerKey);

        // ── Deploy Faucet ──────────────────────────────────────
        SessionToken faucet = new SessionToken();
        console.log("SessionToken deployed:     ", address(faucet));
        console.log("Faucet supply:             ",
            faucet.faucetBalance() / 1e18, "SESSION");

        // ── Deploy NFT (no URI needed — art is on-chain!) ──────
        BuilderConnectPOAP nft = new BuilderConnectPOAP();
        console.log("BuilderConnectPOAP deployed:", address(nft));
        console.log("Minting open:              ", nft.mintingOpen());

        vm.stopBroadcast();

        // ── Summary ────────────────────────────────────────────
        console.log("\n=== DEPLOYMENT SUMMARY ===");
        console.log("NFT:    ", address(nft));
        console.log("Faucet: ", address(faucet));
        console.log("\nNext steps:");
        console.log("1. Paste both addresses into index.html CFG block");
        console.log("2. Open minting: cast send <NFT_ADDR> 'setMintingOpen(bool)' true ...");
        console.log("3. Students mint -> art appears in MetaMask automatically!");
    }
}
