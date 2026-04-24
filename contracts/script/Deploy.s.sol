// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/AvalancheAttendanceNFT.sol";
import "../src/SessionToken.sol";

contract Deploy is Script {
    function run() external {
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerKey);

        // Deploy faucet
        SessionToken faucet = new SessionToken();
        console.log("SessionToken deployed:", address(faucet));

        // Deploy NFT
        string memory tokenURI = "ipfs://YOUR_METADATA_CID/metadata.json";
        AvalancheAttendanceNFT nft = new AvalancheAttendanceNFT(tokenURI);
        console.log("AttendanceNFT deployed:", address(nft));

        vm.stopBroadcast();
    }
}