# 🏔️ Builder Connect — Web3 Onboarding Workshop

> A hands-on workshop that takes students from zero to deploying and interacting with real smart contracts on **Avalanche Fuji Testnet** — in one session.
>
> **April 29, 2026 · Vic Charles Hotel, Ho Technical University, Ghana**
> Powered by Tippikl · Avalanche · Blockchain Builders Club

---

## 📋 Table of Contents

- [Overview](#overview)
- [What You'll Build](#what-youll-build)
- [Tech Stack](#tech-stack)
- [Project Structure](#project-structure)
- [Prerequisites](#prerequisites)
- [Getting Started](#getting-started)
- [Smart Contracts](#smart-contracts)
- [Deployment](#deployment)
- [Running Tests](#running-tests)
- [Frontend](#frontend)
- [Deployed Contracts](#deployed-contracts)
- [Workshop Flow](#workshop-flow)
- [Troubleshooting](#troubleshooting)
- [License](#license)

---

## Overview

This is the complete codebase for the **Builder Connect Web3 Onboarding Workshop**. Students learn how blockchain applications actually work by interacting with two live smart contracts deployed on Avalanche's Fuji testnet — no theory-only slides, everything happens on-chain in real time.

By the end of the session every attendee will have:
- Connected a MetaMask wallet to a live dApp
- Signed and confirmed real blockchain transactions
- Minted a unique NFT that permanently proves their attendance — with **art generated entirely on-chain**
- Claimed ERC-20 tokens from a smart contract faucet
- Understood how a frontend talks to deployed contracts via ethers.js

---

## What You'll Build

### 🎓 Proof of Attendance NFT (`BuilderConnectPOAP.sol`)

An **ERC-721** NFT that each attendee mints once. It acts as a digital certificate stored permanently on the Avalanche blockchain.

**Key feature — fully on-chain art:**
The NFT image is generated as an SVG directly inside the smart contract. No IPFS, no uploading, no setup needed after minting. Students mint → MetaMask shows the art instantly.

```
tokenURI(id) called by MetaMask
       ↓
generateSVG(id) builds SVG markup as a string
       ↓
SVG is Base64 encoded and packed into JSON metadata
       ↓
Returned as data:application/json;base64,...
(wallets read this directly — no HTTP needed) ✅
```

Each token gets a **unique accent colour** and **unique star pattern** seeded by its token ID — so every NFT looks slightly different while sharing the same Builder Connect branding.

**Card design:**
```
┌──────────────────────────────────────┐
│ [PROOF OF ATTENDANCE]          #001  │
│  BUILDER                             │
│  CONNECT                             │
│         △  (snow-capped peak)        │
│        ╱ ╲                           │
│──────────────────────────────────────│
│  APRIL 29, 2026                      │
│  HO TECHNICAL UNIVERSITY · GHANA     │
│  TIPPIKL ◆ AVALANCHE ◆ BBC          │
└──────────────────────────────────────┘
```

**Key concepts taught:**
- What an NFT is on-chain (token ownership in a mapping)
- On-chain metadata vs IPFS — why it matters for permanence
- Base64 encoding — how binary data travels as text
- `_safeMint()`, `tokenURI()`, access control with `Ownable`

---

### 💸 Session Token Faucet (`SessionToken.sol`)

An **ERC-20** token with a built-in faucet. Students connect their wallet and claim 5 `SESSION` tokens. A 15-minute cooldown between claims is enforced using `block.timestamp`.

**Key concepts taught:**
- The ERC-20 token standard (fungible tokens)
- How faucets work and why cooldowns exist
- `block.timestamp` for time-based logic
- Token balances and `_transfer()`

---

## Tech Stack

| Layer | Tool | Why |
|---|---|---|
| Smart Contracts | Solidity `^0.8.20` | Industry standard for EVM contracts |
| Contract Framework | [Foundry](https://getfoundry.sh) | Fast compilation, testing, and deployment |
| Token Standards | [OpenZeppelin v5](https://openzeppelin.com/contracts/) | Battle-tested ERC-20 and ERC-721 implementations |
| NFT Art | On-chain SVG | No IPFS needed — art lives in the contract forever |
| Frontend | Vanilla HTML + CSS + JS | Zero setup — students just open a file in a browser |
| Wallet Integration | [ethers.js v6](https://docs.ethers.org/v6/) | Industry standard for browser ↔ blockchain |
| Wallet | [MetaMask](https://metamask.io) | Most widely used browser wallet |
| Network | Avalanche Fuji Testnet | Free test AVAX, ~2s finality, EVM compatible |
| Block Explorer | [Snowtrace (Fuji)](https://testnet.snowtrace.io) | View transactions and contracts |

---

## Project Structure

```
avax-workshop/
│
├── contracts/                         # Foundry project root
│   ├── src/
│   │   ├── BuilderConnectPOAP.sol     # ERC-721 POAP with on-chain SVG art
│   │   └── SessionToken.sol           # ERC-20 faucet contract
│   │
│   ├── test/
│   │   └── Workshop.t.sol             # 52 Foundry tests — all passing
│   │
│   ├── script/
│   │   └── Deploy.s.sol               # Foundry deploy script
│   │
│   ├── lib/
│   │   ├── forge-std/                 # Foundry standard library
│   │   └── openzeppelin-contracts/    # OZ v5 contracts
│   │
│   ├── foundry.toml                   # Foundry config (optimizer + via_ir)
│   ├── .env                           # Private key — NEVER commit this
│   └── .gitignore
│
├── index.html                         # Complete dApp frontend (single file)
└── README.md
```

---

## Prerequisites

| Tool | Install |
|---|---|
| [Git](https://git-scm.com) | `sudo apt install git` |
| [Foundry](https://getfoundry.sh) | `curl -L https://foundry.paradigm.xyz \| bash && foundryup` |
| [MetaMask](https://metamask.io) | Browser extension |
| A code editor | [VS Code](https://code.visualstudio.com) recommended |

Verify Foundry is installed:
```bash
forge --version
cast --version
```

---

## Getting Started

### 1. Clone the repository
```bash
git clone https://github.com/your-org/avax-workshop.git
cd avax-workshop/contracts
```

### 2. Install dependencies
```bash
forge install OpenZeppelin/openzeppelin-contracts --no-git
forge install foundry-rs/forge-std --no-git
```

### 3. Configure `foundry.toml`

```toml
[profile.default]
src = "src"
out = "out"
libs = ["lib"]
optimizer = true
optimizer_runs = 200
via_ir = true
```

> `via_ir = true` is required because the SVG generator functions use many local variables which exceed the EVM's default 16-slot stack limit. It routes compilation through Yul (an intermediate language) to work around this. Compilation takes ~3–5s instead of ~1s — that's normal.

### 4. Compile
```bash
forge compile
```

### 5. Run tests
```bash
forge test -v
```

All 52 tests should pass.

---

## Smart Contracts

### `BuilderConnectPOAP.sol`

```solidity
// Core functions
function mintAttendanceNFT() external                        // mint your POAP NFT
function tokenURI(uint256 tokenId) view returns (string)    // returns on-chain SVG metadata
function setMintingOpen(bool _open) external onlyOwner       // organiser opens/closes minting
function totalMinted() external view returns (uint256)       // how many minted so far
function hasMinted(address) external view returns (bool)     // has this wallet minted?
function checkMinted(address) external view returns (bool)   // alias for hasMinted
```

**Events:**
```solidity
event AttendanceMinted(address indexed attendee, uint256 tokenId)
event MintingStatusChanged(bool isOpen)
```

**How on-chain art works:**
```
tokenURI(id)
  → generateSVG(id)
      → _svgHeader()      — defs, gradients, filters
      → _svgBackground()  — deep dark bg + diagonal texture
      → _svgStars()       — 20 stars seeded by keccak256(tokenId, i)
      → _svgMountains()   — back range + sub-peaks + main "A" peak + snow
      → _svgOverlays()    — gradient overlays for text legibility
      → _svgBorder()      — VIP pass border + corner accent marks
      → _svgText()        — all typography (event name, date, location, sponsors)
  → Base64.encode(svg) → packed into JSON → Base64.encode(json)
  → "data:application/json;base64,..."
```

---

### `SessionToken.sol`

```solidity
function claim() external                                              // claim 5 SESSION
function timeUntilNextClaim(address) external view returns (uint256)  // seconds until can claim
function faucetBalance() external view returns (uint256)              // tokens left in faucet
function refillFaucet(uint256) external onlyOwner                     // owner tops up faucet
```

**Events:**
```solidity
event TokensClaimed(address indexed claimant, uint256 amount)
event FaucetRefilled(uint256 amount)
```

---

## Deployment

### 1. Get testnet AVAX

Go to [faucet.avax.network](https://faucet.avax.network), select **Fuji (C-Chain)**, paste your wallet address. You'll receive 2 AVAX — more than enough.

### 2. Add Fuji to MetaMask

| Field | Value |
|---|---|
| Network Name | Avalanche Fuji Testnet |
| RPC URL | `https://api.avax-test.network/ext/bc/C/rpc` |
| Chain ID | `43113` |
| Symbol | `AVAX` |
| Explorer | `https://testnet.snowtrace.io` |

Or visit [chainlist.org](https://chainlist.org/?search=fuji) → **Add to MetaMask**.

### 3. Set your private key

```bash
echo "PRIVATE_KEY=0xyour_metamask_private_key_here" > contracts/.env
```

> ⚠️ **Never commit `.env`.** It's inside `contracts/` and already excluded by `.gitignore`. Use a dedicated workshop wallet with only testnet funds.
> Export from MetaMask: **⋮ → Account Details → Export Private Key**

### 4. Deploy

```bash
source contracts/.env

forge script script/Deploy.s.sol \
  --rpc-url https://api.avax-test.network/ext/bc/C/rpc \
  --broadcast \
  --private-key $PRIVATE_KEY
```

Output:
```
SessionToken deployed:       0xf8BA517418C37b695F46F26Ffd8f472Cb05fFEFd
BuilderConnectPOAP deployed: 0x4a3ab5876f46Cc49896B3C42e53C3380a20b13f7
```

### 5. Open minting (run this LIVE during the session)

```bash
source contracts/.env

cast send 0x4a3ab5876f46Cc49896B3C42e53C3380a20b13f7 \
  "setMintingOpen(bool)" true \
  --rpc-url https://api.avax-test.network/ext/bc/C/rpc \
  --private-key $PRIVATE_KEY
```

> 💡 Run this on screen in front of students — they'll see the Mint button activate in real time. Great moment.

---

## Running Tests

```bash
# Run all 52 tests
forge test

# Verbose output — shows each test name
forge test -v

# Extra verbose — shows logs and call traces
forge test -vvv

# Run a specific test
forge test --match-test test_NFT_AliceCanMint -vvv

# Run only NFT tests
forge test --match-test test_NFT

# Run only faucet tests
forge test --match-test test_Token

# Gas report
forge test --gas-report
```

### Test Coverage — 52 tests

```
BuilderConnectPOAP — 34 tests
  Deployment       (5)  — name, symbol, owner, minting closed, zero supply
  Access control   (6)  — owner open/close, non-owner blocked, setHasMinted
  Minting          (8)  — happy path, IDs increment, one-per-wallet, closed gate
  On-chain SVG     (5)  — returns data, correct data: prefix, non-existent reverts,
                          different tokens have different URIs, large enough for SVG
  Events           (2)  — MintingStatusChanged on open and close
  View functions   (2)  — checkMinted before and after
  Integration      (1)  — full workshop session end-to-end

SessionToken — 18 tests
  Deployment       (6)  — name, symbol, supply, deployer balance, constants
  Claiming         (7)  — happy path, emit, balance reduces, cooldown revert,
                          claim after cooldown, two users, multiple claims accumulate
  timeUntilNextClaim(4) — fresh wallet, non-zero after claim, zero after cooldown,
                          decreases over time
  Owner controls   (4)  — refill, emit, non-owner blocked, refill increases supply
```

---

## Frontend

The entire frontend is a single `index.html` file. No framework, no build step, no `npm install`. Students open it directly in their browser.

### Contract addresses (already set)

```javascript
const CFG = {
  NFT_ADDRESS:    "0x4a3ab5876f46Cc49896B3C42e53C3380a20b13f7",
  FAUCET_ADDRESS: "0xf8BA517418C37b695F46F26Ffd8f472Cb05fFEFd",
  CHAIN_ID:       43113,
  EXPLORER:       "https://testnet.snowtrace.io",
};
```

### Hosting options

| Option | How |
|---|---|
| **Local** | Just open `index.html` in Chrome |
| **GitHub Pages** | Push to repo → Settings → Pages → Deploy from branch |
| **Vercel** | Drag and drop at [vercel.com/new](https://vercel.com/new) |

### Viewing your NFT in MetaMask

Since the art is fully on-chain, no IPFS upload is needed:
1. Mint from the dApp
2. Open MetaMask → **NFTs** tab → **Import NFT**
3. Contract: `0x4a3ab5876f46Cc49896B3C42e53C3380a20b13f7`
4. Token ID: your token number (starts at `0`)
5. Your Builder Connect art appears instantly ✅

---

## Deployed Contracts

| Contract | Address | Network |
|---|---|---|
| `BuilderConnectPOAP` | [`0x4a3ab5876f46Cc49896B3C42e53C3380a20b13f7`](https://testnet.snowtrace.io/address/0x4a3ab5876f46Cc49896B3C42e53C3380a20b13f7) | Fuji Testnet |
| `SessionToken` | [`0xf8BA517418C37b695F46F26Ffd8f472Cb05fFEFd`](https://testnet.snowtrace.io/address/0xf8BA517418C37b695F46F26Ffd8f472Cb05fFEFd) | Fuji Testnet |

---

## Workshop Flow

Recommended session structure — **90 minutes:**

```
00:00  Introduction (10 min)
       - What is Avalanche? Why the C-Chain?
       - What is a smart contract?
       - Install MetaMask, add Fuji testnet, get AVAX from faucet

00:10  Contract Walkthrough (20 min)
       - Walk through SessionToken.sol line by line
       - Walk through BuilderConnectPOAP.sol
       - Show the on-chain SVG generator — explain why this beats IPFS
       - Show OpenZeppelin imports

00:30  Live Deployment (10 min)
       - Run forge script live on screen
       - Show both txs confirming on Snowtrace
       - Explain what "deploying" means (storing bytecode on-chain)

00:40  dApp Demo (10 min)
       - Open index.html
       - Connect MetaMask wallet
       - Claim SESSION tokens — show tx in MetaMask

00:50  LIVE MOMENT — Open Minting (2 min)
       - Run cast send setMintingOpen(true) on screen
       - Students watch the Mint button activate in real time ← great moment

00:52  Students Mint Their NFTs (18 min)
       - Every student connects and mints
       - Live counter goes up in real time
       - Import NFT into MetaMask — art shows instantly, no IPFS needed

01:10  Q&A + Next Steps (20 min)
       - How would you build on top of this?
       - What makes this production-ready vs testnet?
       - Resources for going deeper
```

---

## Troubleshooting

**`forge compile` fails with `Stack too deep`**
> Add `via_ir = true` to `foundry.toml`. The SVG generator uses many local variables that exceed the EVM's 16-slot stack limit. `via_ir` routes through Yul to solve this.

**`forge compile` fails with `Contract size limit exceeded`**
> Make sure `optimizer = true` and `optimizer_runs = 200` are set in `foundry.toml`, then run `forge clean && forge build`.

**`forge compile` fails with `Invalid character in string`**
> A Unicode character (`—`, `·`, `→`, `◆`) is in a plain string literal. Either replace with ASCII (`-`, `.`, `->`, `*`) or prefix the string with `unicode"..."`.

**MetaMask shows wrong network**
> Open MetaMask → Networks → Add Avalanche Fuji Testnet using the values in the [Deployment](#deployment) section, or use [chainlist.org](https://chainlist.org/?search=fuji).

**Claim reverts with "Slow down!"**
> The 15-minute cooldown hasn't passed. The progress bar in the dApp shows the exact time remaining.

**Mint reverts with "Minting is not open yet"**
> Run the `cast send setMintingOpen(true)` command from the [Deployment](#deployment) section.

**NFT doesn't show in MetaMask after minting**
> Go to MetaMask → NFTs → Import NFT → paste the contract address and your token ID. Since art is on-chain it will render immediately — no IPFS step needed.

**`forge script` fails with "insufficient funds"**
> Get more testnet AVAX from [faucet.avax.network](https://faucet.avax.network). Deployment costs roughly 0.01–0.05 AVAX.

---

## License

MIT © Blockchain Builders Club · Builder Connect 2026

---

<div align="center">

Built with ❤️ for the Avalanche ecosystem · Ho Technical University, Ghana

[Avalanche Docs](https://docs.avax.network) · [Foundry Book](https://book.getfoundry.sh) · [OpenZeppelin](https://openzeppelin.com/contracts) · [ethers.js](https://docs.ethers.org/v6/)

</div>