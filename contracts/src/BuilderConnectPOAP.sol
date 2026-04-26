// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// ─────────────────────────────────────────────────────────────────────────────
//  IMPORTS
//  We no longer use ERC721URIStorage because we generate the URI ourselves.
//  ERC721 base is enough — we override tokenURI() directly.
// ─────────────────────────────────────────────────────────────────────────────
import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Base64.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

/**
 * @title  BuilderConnectPOAP
 * @notice Proof-of-Attendance NFT for Builder Connect — April 29, 2026
 *         Ho Technical University, Ghana.
 *
 * @dev    KEY UPGRADE over the previous version:
 *         The NFT image is generated ENTIRELY ON-CHAIN as an SVG.
 *         No IPFS, no uploading, no setup needed after minting.
 *         Students mint → MetaMask shows the art instantly. ✅
 *
 *         HOW ON-CHAIN SVG WORKS:
 *         ┌─────────────────────────────────────────────────────┐
 *         │  tokenURI(id) is called by MetaMask / OpenSea       │
 *         │       ↓                                             │
 *         │  generateSVG(id) builds SVG markup as a string      │
 *         │       ↓                                             │
 *         │  SVG is Base64 encoded                              │
 *         │       ↓                                             │
 *         │  Packed into a JSON metadata string                 │
 *         │       ↓                                             │
 *         │  JSON is Base64 encoded                             │
 *         │       ↓                                             │
 *         │  Returned as data:application/json;base64,...       │
 *         │  (wallets read this directly — no HTTP needed)      │
 *         └─────────────────────────────────────────────────────┘
 *
 *  KEY CONCEPTS TAUGHT:
 *  1. ERC-721 — ownerOf, tokenURI, _safeMint
 *  2. On-chain metadata — why it matters for permanence
 *  3. Base64 encoding — how binary data travels as text
 *  4. String manipulation in Solidity — abi.encodePacked
 *  5. Access control — Ownable, onlyOwner modifier
 *  6. Mappings — one-per-wallet enforcement
 *  7. Events — frontend reactivity
 */
contract BuilderConnectPOAP is ERC721, Ownable {

    // ── LIBRARIES ─────────────────────────────────────────────────────────────
    using Strings for uint256; // lets us call tokenId.toString()

    // ── STATE VARIABLES ───────────────────────────────────────────────────────
    uint256 private _tokenIdCounter;
    bool public mintingOpen;
    mapping(address => bool) public hasMinted;

    // ── EVENTS ────────────────────────────────────────────────────────────────
    event AttendanceMinted(address indexed attendee, uint256 tokenId);
    event MintingStatusChanged(bool isOpen);

    // ── CONSTRUCTOR ───────────────────────────────────────────────────────────
    constructor()
        ERC721("Builder Connect POAP", "BC-POAP")
        Ownable(msg.sender)
    {
        mintingOpen = false;
    }

    // ── MODIFIER ──────────────────────────────────────────────────────────────
    modifier whenMintingOpen() {
        require(mintingOpen, "Minting is not open yet");
        _;
    }

    // ── MINT ──────────────────────────────────────────────────────────────────
    /**
     * @notice Mint your Builder Connect Proof-of-Attendance NFT.
     *         One per wallet. Art is generated on-chain — no setup needed.
     */
    function mintAttendanceNFT() external whenMintingOpen {
        require(!hasMinted[msg.sender], "You have already minted your NFT!");

        hasMinted[msg.sender] = true;

        uint256 tokenId = _tokenIdCounter;
        _tokenIdCounter++;

        _safeMint(msg.sender, tokenId);

        emit AttendanceMinted(msg.sender, tokenId);
    }

    // ── TOKEN URI — THE MAGIC ─────────────────────────────────────────────────
    /**
     * @notice Returns full metadata for a token as a base64 data URI.
     *         MetaMask / OpenSea call this to display your NFT.
     *
     *         Returns: data:application/json;base64,<base64 JSON>
     *         The JSON has: name, description, image (base64 SVG), attributes
     *
     * @dev    This is a VIEW function — costs zero gas to call.
     */
    function tokenURI(uint256 tokenId)
        public
        view
        override
        returns (string memory)
    {
        require(tokenId < _tokenIdCounter, "Token does not exist");

        // 1. Build SVG string
        string memory svg = generateSVG(tokenId);

        // 2. Base64 encode SVG so it embeds cleanly inside JSON
        string memory svgBase64 = Base64.encode(bytes(svg));

        // 3. Build the JSON metadata
        string memory json = string(abi.encodePacked(
            '{',
                '"name":"Builder Connect #', tokenId.toString(), '",',
                unicode'"description":"Proof of Attendance \u2014 Builder Connect Workshop. ',
                    'Ho Technical University, Ghana. April 29, 2026. ',
                    'Powered by Tippikl, Avalanche & Blockchain Builders Club.",',
                '"image":"data:image/svg+xml;base64,', svgBase64, '",',
                '"attributes":[',
                    '{"trait_type":"Event","value":"Builder Connect"},',
                    '{"trait_type":"Date","value":"April 29, 2026"},',
                    '{"trait_type":"Location","value":"Ho Technical University, Ghana"},',
                    '{"trait_type":"Network","value":"Avalanche Fuji Testnet"},',
                    '{"trait_type":"Edition","value":"Genesis"},',
                    '{"trait_type":"Token ID","value":"', tokenId.toString(), '"}',
                ']',
            '}'
        ));

        // 4. Base64 encode JSON and return as data URI
        return string(abi.encodePacked(
            "data:application/json;base64,",
            Base64.encode(bytes(json))
        ));
    }

    // ── SVG GENERATOR ─────────────────────────────────────────────────────────
    /**
     * @notice Builds the full NFT art as an SVG string.
     *         Each token gets a unique accent colour from 8 red shades.
     *
     *  Card layout:
     *  ┌──────────────────────────────────────┐
     *  │ [PROOF OF ATTENDANCE]          #001  │
     *  │  BUILDER                             │
     *  │  CONNECT                             │
     *  │        △  (snow-capped peak)         │
     *  │       ╱ ╲                            │
     *  │──────────────────────────────────────│
     *  │  APRIL 29, 2026                      │
     *  │  HO TECHNICAL UNIVERSITY · GHANA     │
     *  │  TIPPIKL ◆ AVALANCHE ◆ BBC          │
     *  └──────────────────────────────────────┘
     */
    function generateSVG(uint256 tokenId) internal pure returns (string memory) {

        // Unique accent colour per token — 8 red/crimson shades
        string[8] memory accents = [
            "#E84142", "#FF5252", "#C62828", "#FF1744",
            "#D32F2F", "#FF6B6B", "#B71C1C", "#EF5350"
        ];
        string memory accent = accents[tokenId % 8];
        string memory tid    = _padTokenId(tokenId);

        return string(abi.encodePacked(
            _svgHeader(accent),
            _svgBackground(accent),
            _svgStars(tokenId, accent),
            _svgMountains(),
            _svgOverlays(),
            _svgBorder(accent),
            _svgText(tid, accent),
            '</svg>'
        ));
    }

    // ── SVG PIECES ────────────────────────────────────────────────────────────

    function _svgHeader(string memory accent) internal pure returns (string memory) {
        return string(abi.encodePacked(
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 560" ',
                'style="font-family:monospace;">',
            '<defs>',
                '<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">',
                    '<stop offset="0%"   stop-color="#060103"/>',
                    '<stop offset="50%"  stop-color="#0C0304"/>',
                    '<stop offset="100%" stop-color="#120204"/>',
                '</linearGradient>',
                '<linearGradient id="pk" x1="0" y1="0" x2="0" y2="1">',
                    '<stop offset="0%"   stop-color="', accent, '"/>',
                    '<stop offset="100%" stop-color="#8B0000"/>',
                '</linearGradient>',
                '<linearGradient id="to" x1="0" y1="0" x2="0" y2="1">',
                    '<stop offset="0%"   stop-color="#060103" stop-opacity="0.92"/>',
                    '<stop offset="100%" stop-color="#060103" stop-opacity="0"/>',
                '</linearGradient>',
                '<linearGradient id="bo" x1="0" y1="0" x2="0" y2="1">',
                    '<stop offset="0%"   stop-color="#060103" stop-opacity="0"/>',
                    '<stop offset="100%" stop-color="#060103" stop-opacity="0.95"/>',
                '</linearGradient>',
                '<radialGradient id="gw" cx="50%" cy="100%" r="70%">',
                    '<stop offset="0%"  stop-color="', accent, '" stop-opacity="0.5"/>',
                    '<stop offset="60%" stop-color="', accent, '" stop-opacity="0.07"/>',
                    '<stop offset="100%" stop-color="', accent, '" stop-opacity="0"/>',
                '</radialGradient>',
                '<filter id="pg">',
                    '<feGaussianBlur stdDeviation="3" result="b"/>',
                    '<feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge>',
                '</filter>',
            '</defs>'
        ));
    }

    function _svgBackground(string memory accent) internal pure returns (string memory) {
        return string(abi.encodePacked(
            // Base background
            '<rect width="400" height="560" fill="url(#bg)"/>',
            // Diagonal texture lines
            '<line x1="-560" y1="0" x2="0"   y2="560" stroke="', accent, '" stroke-width="0.4" opacity="0.035"/>',
            '<line x1="-420" y1="0" x2="140" y2="560" stroke="', accent, '" stroke-width="0.4" opacity="0.035"/>',
            '<line x1="-280" y1="0" x2="280" y2="560" stroke="', accent, '" stroke-width="0.4" opacity="0.035"/>',
            '<line x1="-140" y1="0" x2="420" y2="560" stroke="', accent, '" stroke-width="0.4" opacity="0.035"/>',
            '<line x1="0"    y1="0" x2="560" y2="560" stroke="', accent, '" stroke-width="0.4" opacity="0.035"/>',
            '<line x1="140"  y1="0" x2="700" y2="560" stroke="', accent, '" stroke-width="0.4" opacity="0.035"/>',
            '<line x1="280"  y1="0" x2="840" y2="560" stroke="', accent, '" stroke-width="0.4" opacity="0.035"/>',
            // Red ambient glow
            '<rect width="400" height="560" fill="url(#gw)"/>'
        ));
    }

    function _svgStars(uint256 tokenId, string memory accent)
        internal pure returns (string memory)
    {
        // Generate 20 stars with pseudo-random positions seeded by tokenId
        string memory s = "";
        for (uint256 i = 0; i < 20; i++) {
            uint256 h = uint256(keccak256(abi.encodePacked(tokenId, i)));
            uint256 x  = h % 380 + 10;
            uint256 y  = (h >> 8) % 240 + 10;
            uint256 sz = (h >> 16) % 10 < 1 ? 2 : 1;
            string memory col = (h >> 20) % 5 < 1 ? accent : "white";
            uint256 op = (h >> 24) % 55 + 25;
            s = string(abi.encodePacked(
                s,
                '<circle cx="', x.toString(),
                '" cy="', y.toString(),
                '" r="', sz.toString(),
                '" fill="', col,
                '" opacity="0.', op.toString(), '"/>'
            ));
        }
        return s;
    }

    function _svgMountains() internal pure returns (string memory) {
        return string(abi.encodePacked(
            // Back range silhouette
            '<polygon points="0,560 20,390 70,460 130,320 200,420 260,300 330,410 380,350 400,420 400,560" ',
                'fill="#0E0202" opacity="0.95"/>',
            // Left sub-peak
            '<polygon points="0,560 10,560 80,355 140,440 105,560" ',
                'fill="#5C0A0A" opacity="0.72"/>',
            // Right sub-peak
            '<polygon points="400,560 390,560 320,355 260,440 295,560" ',
                'fill="#5C0A0A" opacity="0.72"/>',
            // Main "A" peak
            '<polygon points="105,560 200,238 295,560" fill="url(#pk)" filter="url(#pg)"/>',
            // Snow cap
            '<polygon points="200,238 178,298 222,298" fill="white" opacity="0.92"/>',
            // Snow shadow
            '<polygon points="200,238 178,298 200,290" fill="#A0A0C0" opacity="0.3"/>'
        ));
    }

    function _svgOverlays() internal pure returns (string memory) {
        return string(abi.encodePacked(
            '<rect width="400" height="220" fill="url(#to)"/>',
            '<rect y="390" width="400" height="170" fill="url(#bo)"/>'
        ));
    }

    function _svgBorder(string memory accent) internal pure returns (string memory) {
        return string(abi.encodePacked(
            // Border rectangle
            '<rect x="10" y="10" width="380" height="540" fill="none" ',
                'stroke="', accent, '" stroke-width="0.8" opacity="0.4"/>',
            // Corner marks — top left
            '<polyline points="10,30 10,10 30,10" fill="none" stroke="', accent, '" stroke-width="2"/>',
            // top right
            '<polyline points="370,10 390,10 390,30" fill="none" stroke="', accent, '" stroke-width="2"/>',
            // bottom left
            '<polyline points="10,530 10,550 30,550" fill="none" stroke="', accent, '" stroke-width="2"/>',
            // bottom right
            '<polyline points="370,550 390,550 390,530" fill="none" stroke="', accent, '" stroke-width="2"/>'
        ));
    }

    function _svgText(string memory tid, string memory accent)
        internal pure returns (string memory)
    {
        return string(abi.encodePacked(
            // Ghost watermark
            '<text x="200" y="440" font-size="150" font-weight="900" ',
                'text-anchor="middle" fill="white" opacity="0.03">#', tid, '</text>',

            // POAP pill badge
            '<rect x="20" y="20" width="144" height="22" rx="4" fill="', accent,
                '" fill-opacity="0.14" stroke="', accent, '" stroke-width="0.6" stroke-opacity="0.45"/>',
            '<text x="92" y="35" font-size="9" text-anchor="middle" fill="', accent,
                '" font-weight="600" letter-spacing="1">PROOF OF ATTENDANCE</text>',

            // Token number
            '<text x="382" y="37" font-size="18" font-weight="900" text-anchor="end" ',
                'fill="white" opacity="0.14">#', tid, '</text>',

            // BUILDER — large white
            '<text x="24" y="92" font-size="52" font-weight="900" fill="white" ',
                'opacity="0.95" letter-spacing="-1">BUILDER</text>',

            // CONNECT — red
            '<text x="24" y="148" font-size="46" font-weight="900" fill="', accent,
                '" letter-spacing="-1">CONNECT</text>',

            // Divider line
            '<line x1="20" y1="462" x2="380" y2="462" stroke="', accent,
                '" stroke-width="0.6" opacity="0.28"/>',

            // Date pill
            '<rect x="20" y="470" width="152" height="20" rx="3" fill="white" fill-opacity="0.05"/>',
            '<text x="28" y="484" font-size="10" fill="white" opacity="0.8" ',
                'font-weight="500" letter-spacing="0.5">APRIL 29, 2026</text>',

            // Location
            '<text x="20" y="504" font-size="9" fill="white" opacity="0.38" ',
                unicode'letter-spacing="0.3">HO TECHNICAL UNIVERSITY  \u00B7  GHANA</text>',

            // Sponsors
            '<text x="20" y="522" font-size="8" fill="', accent,
                '" opacity="0.5" letter-spacing="0.5">POWERED BY</text>',
            unicode'<text x="20" y="536" font-size="7.5" fill="white" opacity="0.38" ',
                'letter-spacing="0.3">TIPPIKL  \u25C6  AVALANCHE  \u25C6  BLOCKCHAIN BUILDERS CLUB</text>',

            // Network badge
            '<text x="382" y="536" font-size="7" text-anchor="end" fill="', accent,
                '" opacity="0.32" letter-spacing="0.3">AVALANCHE FUJI TESTNET</text>'
        ));
    }

    // ── UTILITY ───────────────────────────────────────────────────────────────
    function _padTokenId(uint256 tokenId) internal pure returns (string memory) {
        if (tokenId < 10)  return string(abi.encodePacked("00", tokenId.toString()));
        if (tokenId < 100) return string(abi.encodePacked("0",  tokenId.toString()));
        return tokenId.toString();
    }

    // ── OWNER FUNCTIONS ───────────────────────────────────────────────────────
    function setMintingOpen(bool _open) external onlyOwner {
        mintingOpen = _open;
        emit MintingStatusChanged(_open);
    }

    function setHasMinted(address _attendee, bool _status) external onlyOwner {
        hasMinted[_attendee] = _status;
    }

    // ── VIEW FUNCTIONS ────────────────────────────────────────────────────────
    function totalMinted() external view returns (uint256) {
        return _tokenIdCounter;
    }

    function checkMinted(address _wallet) external view returns (bool) {
        return hasMinted[_wallet];
    }
}
