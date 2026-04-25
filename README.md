# 🏔️ Avalanche Web3 Onboarding Workshop

> A hands-on workshop that takes students from zero to deploying and interacting with real smart contracts on the **Avalanche Fuji Testnet** — in one session.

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
- [Contributing](#contributing)
- [License](#license)

---

## Overview

This project is the complete codebase for the **Avalanche Builders Club Web3 Onboarding Session**. Students learn how blockchain applications actually work by interacting with two live smart contracts deployed on Avalanche's Fuji testnet — no theory-only slides, everything happens on-chain in real time.

By the end of the session every attendee will have:
- Connected a MetaMask wallet to a live dApp
- Signed and confirmed real blockchain transactions
- Minted a unique NFT that permanently proves their attendance
- Claimed ERC-20 tokens from a smart contract faucet
- Understood how a frontend talks to deployed contracts via ethers.js

---

## What You'll Build

### 🎓 Proof of Attendance NFT (`AvalancheAttendanceNFT.sol`)
An **ERC-721** NFT that each attendee mints once. It acts as a digital certificate stored permanently on the Avalanche blockchain. The contract enforces a strict one-per-wallet rule and is controlled by the organiser who opens and closes minting live during the session.

**Key concepts taught:**
- What an NFT actually is on-chain (token ownership stored in a mapping)
- How `_safeMint()` works
- Access control with `Ownable`
- Events and how frontends listen to them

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
| Smart Contracts | Solidity `^0.8.28` | Industry standard for EVM contracts |
| Contract Framework | [Foundry](https://getfoundry.sh) | Fast compilation, testing, and deployment |
| Token Standards | [OpenZeppelin v5](https://openzeppelin.com/contracts/) | Battle-tested ERC-20 and ERC-721 implementations |
| Frontend | Vanilla HTML + CSS + JS | Zero setup for students — just open in a browser |
| Wallet Integration | [ethers.js v6](https://docs.ethers.org/v6/) | Industry standard for browser ↔ blockchain communication |
| Wallet | [MetaMask](https://metamask.io) | Most widely used browser wallet |
| Network | Avalanche Fuji Testnet | Free test AVAX, fast finality (~2s), EVM compatible |
| Block Explorer | [Snowtrace (Fuji)](https://testnet.snowtrace.io) | View transactions and contracts |

---

## Project Structure

```
avax-workshop/
│
├── contracts/                    # Foundry project root
│   ├── src/
│   │   ├── AvalancheAttendanceNFT.sol  # ERC-721 POAP contract
│   │   └── SessionToken.sol            # ERC-20 faucet contract
│   │
│   ├── test/
│   │   └── Workshop.t.sol              # 39 Foundry tests
│   │
│   ├── script/
│   │   └── Deploy.s.sol                # Foundry deploy script
│   │
│   ├── lib/
│   │   ├── forge-std/                  # Foundry standard library
│   │   └── openzeppelin-contracts/     # OZ contracts
│   │
│   ├── foundry.toml                    # Foundry config
│   └── remappings.txt                  # Import remappings
|   └── .env                          # Private key — NEVER commit this
|   └── .gitignore
│
├── index.html                    # Complete dApp frontend (single file)
└── README.md
```

---

## Prerequisites

Make sure you have the following installed before the workshop:

| Tool | Install |
|---|---|
| [Git](https://git-scm.com) | `sudo apt install git` / [git-scm.com](https://git-scm.com) |
| [Foundry](https://getfoundry.sh) | `curl -L https://foundry.paradigm.xyz \| bash && foundryup` |
| [MetaMask](https://metamask.io) | Browser extension |
| A code editor | [VS Code](https://code.visualstudio.com) recommended |

Verify Foundry is installed:
```bash
forge --version
cast --version
anvil --version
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

### 3. Set up remappings

Create `remappings.txt` in the `contracts/` folder:
```
@openzeppelin/contracts/=lib/openzeppelin-contracts/contracts/
forge-std/=lib/forge-std/src/
```

### 4. Compile contracts
```bash
forge compile
```

You should see:
```
Compiling 2 files with Solc 0.8.28
Compilation finished successfully
```

### 5. Run tests
```bash
forge test -v
```

All 39 tests should pass.

---

## Smart Contracts

### `AvalancheAttendanceNFT.sol`

```solidity
// Core functions:
function mintAttendanceNFT() external                          // mint your NFT
function setMintingOpen(bool _open) external onlyOwner         // organiser opens/closes minting
function totalMinted() external view returns (uint256)         // how many minted so far
function hasMinted(address) external view returns (bool)       // has this wallet minted?
```

**Events emitted:**
```solidity
event AttendanceMinted(address indexed attendee, uint256 tokenId)
event MintingStatusChanged(bool isOpen)
event TokenURIUpdated(string newURI)
```

---

### `SessionToken.sol`

```solidity
// Core functions:
function claim() external                                               // claim 5 SESSION tokens
function timeUntilNextClaim(address) external view returns (uint256)   // seconds until can claim
function faucetBalance() external view returns (uint256)               // tokens left in faucet
function refillFaucet(uint256) external onlyOwner                      // owner tops up the faucet
```

**Events emitted:**
```solidity
event TokensClaimed(address indexed claimant, uint256 amount)
event FaucetRefilled(uint256 amount)
```

---

## Deployment

### 1. Get testnet AVAX

Go to [faucet.avax.network](https://faucet.avax.network), select **Fuji C-Chain**, and paste your wallet address. You'll receive 2 AVAX — more than enough to deploy.

### 2. Add Fuji to MetaMask

| Field | Value |
|---|---|
| Network Name | Avalanche Fuji Testnet |
| RPC URL | `https://api.avax-test.network/ext/bc/C/rpc` |
| Chain ID | `43113` |
| Symbol | `AVAX` |
| Explorer | `https://testnet.snowtrace.io` |

Or visit [chainlist.org](https://chainlist.org/?search=fuji) and click **Add to MetaMask**.

### 3. Set your private key

Create a `.env` file in the project root:
```bash
echo "PRIVATE_KEY=0xyour_metamask_private_key_here" > .env
```

> ⚠️ **Never commit your `.env` file.** Your `.gitignore` already excludes it. Use a dedicated workshop wallet with only testnet funds.

Export your MetaMask private key: **MetaMask → ⋮ → Account Details → Export Private Key**

### 4. Deploy

```bash
source .env

forge script script/Deploy.s.sol \
  --rpc-url https://api.avax-test.network/ext/bc/C/rpc \
  --broadcast \
  --private-key $PRIVATE_KEY
```

You'll see output like:
```
SessionToken deployed:  0x588675cC5357b57F1659eE4e0f6e881a47A1c3db
AttendanceNFT deployed: 0x4DEa3264C01cE4e095b24E25FFDec204Ac07c984
```

### 5. Open minting (run this live during the session)

```bash
cast send 0x4DEa3264C01cE4e095b24E25FFDec204Ac07c984 \
  "setMintingOpen(bool)" true \
  --rpc-url https://api.avax-test.network/ext/bc/C/rpc \
  --private-key $PRIVATE_KEY
```

> 💡 **Pro tip:** Run this command live on screen during the session. Students will see the Mint button activate in real time — it's a great moment.

---

## Running Tests

```bash
# Run all tests
forge test

# Run with verbose output (shows each test name)
forge test -v

# Run with extra verbosity (shows logs and traces)
forge test -vvv

# Run a specific test
forge test --match-test test_NFT_AliceCanMint -vvv

# Run only NFT tests
forge test --match-contract WorkshopTest --match-test test_NFT

# Show gas usage per test
forge test --gas-report
```

### Test Coverage

```
AvalancheAttendanceNFT — 21 tests
  ✓ Deployment (5)       — name, symbol, owner, initial state
  ✓ Access control (5)   — onlyOwner guards on all admin functions
  ✓ Minting (8)          — happy path, one-per-wallet, closed minting
  ✓ Events (3)           — all events emit with correct args

SessionToken — 18 tests
  ✓ Deployment (5)       — name, symbol, initial supply, constants
  ✓ Claiming (7)         — happy path, cooldown, multi-user
  ✓ Cooldown timer (3)   — timeUntilNextClaim before/after/expired
  ✓ Owner controls (3)   — refillFaucet, access guard, event
```

---

## Frontend

The entire frontend is a single `index.html` file — no framework, no build step, no `npm install`. Students open it directly in their browser.

### Setup after deploying

The contract addresses are already baked into `index.html`:

```javascript
const CFG = {
  NFT_ADDRESS:    "0x4DEa3264C01cE4e095b24E25FFDec204Ac07c984",
  FAUCET_ADDRESS: "0x588675cC5357b57F1659eE4e0f6e881a47A1c3db",
  CHAIN_ID:       43113,
  EXPLORER:       "https://testnet.snowtrace.io",
};
```

If you redeploy, update these two addresses and you're done.

### Hosting options

| Option | How |
|---|---|
| **Local** (simplest) | Just open `index.html` in Chrome |
| **GitHub Pages** | Push to a repo → Settings → Pages → Deploy from branch |
| **Vercel** | Drag and drop the file at [vercel.com/new](https://vercel.com/new) |
| **IPFS** | Upload to [nft.storage](https://nft.storage) for fully decentralised hosting |

---

## Deployed Contracts

| Contract | Address | Network |
|---|---|---|
| `AvalancheAttendanceNFT` | [`0x4DEa3264C01cE4e095b24E25FFDec204Ac07c984`](https://testnet.snowtrace.io/address/0x4DEa3264C01cE4e095b24E25FFDec204Ac07c984) | Fuji Testnet |
| `SessionToken` | [`0x588675cC5357b57F1659eE4e0f6e881a47A1c3db`](https://testnet.snowtrace.io/address/0x588675cC5357b57F1659eE4e0f6e881a47A1c3db) | Fuji Testnet |

---

## Workshop Flow

Here's the recommended session structure (60–90 minutes):

```
00:00  Introduction (10 min)
       • What is Avalanche? Why the C-Chain?
       • What is a smart contract?
       • Install MetaMask, get Fuji AVAX from faucet

00:10  Contract Walkthrough (20 min)
       • Walk through SessionToken.sol line by line
       • Walk through AvalancheAttendanceNFT.sol
       • Show OpenZeppelin imports and what they provide

00:30  Live Deployment (15 min)
       • Run forge script live on screen
       • Show the tx on Snowtrace
       • Explain what "deploying" means (storing bytecode on-chain)

00:45  dApp Demo (10 min)
       • Open index.html
       • Connect MetaMask wallet
       • Claim SESSION tokens — show tx confirming in MetaMask

00:55  LIVE MOMENT — Open Minting (5 min)
       • Run setMintingOpen(true) cast command on screen
       • Students see the Mint button activate in real time ← great moment

01:00  Students Mint Their NFTs (15 min)
       • Every student connects and mints
       • Watch the live counter go up
       • View their NFT on Snowtrace

01:15  Q&A + Next Steps (10 min)
       • How would you build on top of this?
       • What changes would make this production-ready?
       • Resources for going deeper
```

---

## Troubleshooting

**`forge compile` fails with `Counters.sol not found`**
> OpenZeppelin v5 removed `Counters.sol`. Replace `Counters.Counter` with a plain `uint256`. See the contract source — it's already fixed.

**MetaMask shows wrong network**
> Open MetaMask → Networks → Add Avalanche Fuji Testnet manually using the values in the [Deployment](#deployment) section, or use [chainlist.org](https://chainlist.org/?search=fuji).

**`claim()` reverts with "Slow down!"**
> The 15-minute cooldown hasn't passed. The progress bar in the dApp shows the exact time remaining.

**`mintAttendanceNFT()` reverts with "Minting is not open yet"**
> The organiser needs to run the `setMintingOpen(true)` cast command first.

**`forge script` fails with "insufficient funds"**
> Get more testnet AVAX from [faucet.avax.network](https://faucet.avax.network). Deployment costs roughly 0.01–0.05 AVAX.

**`window.ethereum` not found in browser console**
> MetaMask is not installed or not enabled for this page. Install from [metamask.io](https://metamask.io).

---

## Contributing

Pull requests are welcome. For major changes, open an issue first to discuss what you'd like to change. Please make sure all tests pass before submitting:

```bash
forge test
```

---

## License

MIT © Avalanche Builders Club

---

<div align="center">

Built with ❤️ for the Avalanche ecosystem

[Avalanche Docs](https://docs.avax.network) · [Foundry Book](https://book.getfoundry.sh) · [OpenZeppelin](https://openzeppelin.com/contracts) · [ethers.js](https://docs.ethers.org/v6/)

</div>