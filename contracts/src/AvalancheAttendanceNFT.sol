// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// ─────────────────────────────────────────────────────────────
//  IMPORTS — we pull in battle-tested code from OpenZeppelin
//  so we don't have to write everything from scratch.
// ─────────────────────────────────────────────────────────────
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";


/**
 * @title  AvalancheAttendanceNFT
 * @notice Proof-of-Attendance NFT for the Avalanche Web3 Onboarding Session.
 *         Each attendee can mint exactly ONE NFT as their digital certificate.
 *
 * @dev    Inherits from:
 *           • ERC721URIStorage  → standard NFT with per-token metadata URIs
 *           • Ownable           → only the deployer can update settings
 *
 *  ┌──────────────────────────────────────────────────────────┐
 *  │  KEY CONCEPTS TAUGHT BY THIS CONTRACT                    │
 *  │  1. ERC-721 token standard (NFTs)                        │
 *  │  2. Mappings & state variables                           │
 *  │  3. Access control (Ownable)                             │
 *  │  4. Events — how frontends listen to the blockchain      │
 *  │  5. Modifiers — reusable condition checks                │
 *  └──────────────────────────────────────────────────────────┘
 */
contract AvalancheAttendanceNFT is ERC721URIStorage, Ownable {

    uint256 private _tokenIdCounter;

    // ── STATE VARIABLES ───────────────────────────────────────
    // The IPFS URI that every token points to (metadata JSON)
    // Contains: name, description, image, session date, etc.
    string public defaultTokenURI;

    // Is minting currently open?  The organiser controls this.
    bool public mintingOpen;

    // Maps wallet address → whether they have already minted
    // This is how we enforce the "one NFT per person" rule
    mapping(address => bool) public hasMinted;

    // ── EVENTS ────────────────────────────────────────────────
    // Events are emitted on-chain; frontends subscribe to them
    // to update the UI without constantly polling the chain.
    event AttendanceMinted(address indexed attendee, uint256 tokenId);
    event MintingStatusChanged(bool isOpen);
    event TokenURIUpdated(string newURI);

    // ── CONSTRUCTOR ───────────────────────────────────────────
    /**
     * @param _defaultTokenURI  IPFS URI for the NFT metadata
     *                          e.g. "ipfs://Qm.../metadata.json"
     *
     * Runs ONCE when you deploy the contract.
     * Sets the organiser as the owner automatically via Ownable.
     */
    constructor(string memory _defaultTokenURI)
        ERC721("Avalanche Attendance NFT", "AVAX-POAP")
        Ownable(msg.sender)
    {
        defaultTokenURI = _defaultTokenURI;
        mintingOpen = false; // Minting starts closed; owner opens it
    }

    // ── MODIFIERS ─────────────────────────────────────────────
    /**
     * @dev Reusable guard — any function tagged with this
     *      will REVERT if minting is not currently open.
     *      Like a bouncer at the door.
     */
    modifier whenMintingOpen() {
        require(mintingOpen, "Minting is not open yet");
        _;  // <-- "continue with the rest of the function"
    }

    // ── MAIN FUNCTIONS ────────────────────────────────────────

    /**
     * @notice Mint your Proof-of-Attendance NFT.
     *         Each wallet can only call this ONCE.
     *
     * Steps happening under the hood:
     *   1. Check minting is open (modifier)
     *   2. Check caller hasn't minted yet (require)
     *   3. Mark them as minted (mapping update)
     *   4. Increment the token ID counter
     *   5. Mint the NFT to their wallet (_safeMint)
     *   6. Attach the metadata URI (_setTokenURI)
     *   7. Emit an event so the frontend knows
     */
    function mintAttendanceNFT() external whenMintingOpen {
        // msg.sender = the wallet address calling this function
        require(!hasMinted[msg.sender], "You have already minted your NFT!");

        // Mark BEFORE minting to prevent re-entrancy attacks
        hasMinted[msg.sender] = true;

        // Get the next token ID (starts at 0, then 1, 2, 3 …)
        uint256 tokenId = _tokenIdCounter;
        _tokenIdCounter++;

        // Mint the NFT — transfers ownership to msg.sender
        _safeMint(msg.sender, tokenId);

        // Attach the metadata so wallets & marketplaces can display it
        _setTokenURI(tokenId, defaultTokenURI);

        // Broadcast the event to the world
        emit AttendanceMinted(msg.sender, tokenId);
    }

    // ── OWNER-ONLY FUNCTIONS ──────────────────────────────────
    // These can only be called by the organiser (contract owner)

    /**
     * @notice Open or close minting.
     *         Call this to kick off the session, close it after.
     */
    function setMintingOpen(bool _open) external onlyOwner {
        mintingOpen = _open;
        emit MintingStatusChanged(_open);
    }

    /**
     * @notice Update the metadata URI (e.g. if you re-upload to IPFS).
     *         Only affects FUTURE mints; already-minted tokens keep their URI.
     */
    function setDefaultTokenURI(string memory _newURI) external onlyOwner {
        defaultTokenURI = _newURI;
        emit TokenURIUpdated(_newURI);
    }

    /**
     * @notice Let the owner manually mark an address as having minted.
     *         Useful if you want to whitelist/block specific wallets.
     */
    function setHasMinted(address _attendee, bool _status) external onlyOwner {
        hasMinted[_attendee] = _status;
    }

    // ── VIEW FUNCTIONS ────────────────────────────────────────
    // Read-only helpers — cost no gas to call

    /**
     * @notice Returns total number of NFTs minted so far.
     */
    function totalMinted() external view returns (uint256) {
        return _tokenIdCounter;
    }

    /**
     * @notice Check if a specific wallet has already minted.
     */
    function checkMinted(address _wallet) external view returns (bool) {
        return hasMinted[_wallet];
    }
}
