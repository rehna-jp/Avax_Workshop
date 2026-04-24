// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// ─────────────────────────────────────────────────────────────
//  IMPORTS
// ─────────────────────────────────────────────────────────────
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title  SessionToken + Faucet
 * @notice A demo ERC-20 token with a built-in faucet.
 *         Students connect MetaMask, click "Claim", and instantly
 *         receive tokens — showing how DeFi token distribution works.
 *
 * @dev    Both the token AND the faucet live in one contract to keep
 *         the workshop simple. In production these would be separate.
 *
 *  ┌──────────────────────────────────────────────────────────┐
 *  │  KEY CONCEPTS TAUGHT BY THIS CONTRACT                    │
 *  │  1. ERC-20 token standard (fungible tokens)              │
 *  │  2. Minting & supply                                     │
 *  │  3. Cooldown timers using block.timestamp                │
 *  │  4. require() statements for input validation            │
 *  │  5. Events for frontend reactivity                       │
 *  └──────────────────────────────────────────────────────────┘
 */
contract SessionToken is ERC20, Ownable {

    // ── CONSTANTS ─────────────────────────────────────────────
    // How many tokens each claim gives out (5 tokens, with 18 decimals)
    uint256 public constant CLAIM_AMOUNT = 5 * 10 ** 18;

    // How long a wallet must wait between claims (15 minutes)
    // block.timestamp is measured in seconds
    uint256 public constant COOLDOWN_PERIOD = 15 minutes;

    // ── STATE VARIABLES ───────────────────────────────────────
    // Maps wallet address → timestamp of their last claim
    // Used to enforce the cooldown between claims
    mapping(address => uint256) public lastClaimTime;

    // ── EVENTS ────────────────────────────────────────────────
    event TokensClaimed(address indexed claimant, uint256 amount);
    event FaucetRefilled(uint256 amount);

    // ── CONSTRUCTOR ───────────────────────────────────────────
    /**
     * @dev Mints an initial supply to the deployer so the contract
     *      has tokens to give out. 1,000,000 SESSION tokens.
     *
     *      ERC20("name", "symbol") sets the token's display name.
     */
    constructor()
        ERC20("Session Token", "SESSION")
        Ownable(msg.sender)
    {
        // Mint 1,000,000 tokens to this contract so the faucet has funds
        // address(this) = the contract's own address
        _mint(address(this), 1_000_000 * 10 ** decimals());
    }

    // ── MAIN FUNCTION ─────────────────────────────────────────

    /**
     * @notice Claim your free SESSION tokens!
     *         One claim per wallet per cooldown period.
     *
     * How it works:
     *   1. Check cooldown hasn't expired for this wallet
     *   2. Update their last-claim timestamp
     *   3. Transfer tokens from the contract to their wallet
     *   4. Emit event so the frontend updates the balance display
     */
    function claim() external {
        // Check cooldown: either they've never claimed (timestamp = 0)
        // or enough time has passed since their last claim
        require(
            block.timestamp >= lastClaimTime[msg.sender] + COOLDOWN_PERIOD,
            "Slow down! You need to wait before claiming again."
        );

        // Check the faucet actually has enough tokens to give out
        require(
            balanceOf(address(this)) >= CLAIM_AMOUNT,
            "Faucet is empty! Ask the organiser to refill."
        );

        // Update the timestamp BEFORE transferring (security best practice)
        lastClaimTime[msg.sender] = block.timestamp;

        // Transfer tokens from the contract to the caller
        // _transfer is an internal ERC-20 function
        _transfer(address(this), msg.sender, CLAIM_AMOUNT);

        emit TokensClaimed(msg.sender, CLAIM_AMOUNT);
    }

    // ── VIEW FUNCTIONS ────────────────────────────────────────

    /**
     * @notice How many seconds until a wallet can claim again.
     *         Returns 0 if they can claim right now.
     */
    function timeUntilNextClaim(address _wallet) external view returns (uint256) {
        uint256 nextClaim = lastClaimTime[_wallet] + COOLDOWN_PERIOD;
        if (block.timestamp >= nextClaim) return 0;
        return nextClaim - block.timestamp;
    }

    /**
     * @notice How many tokens are left in the faucet.
     */
    function faucetBalance() external view returns (uint256) {
        return balanceOf(address(this));
    }

    // ── OWNER-ONLY FUNCTIONS ──────────────────────────────────

    /**
     * @notice Mint more tokens into the faucet if it runs low.
     */
    function refillFaucet(uint256 _amount) external onlyOwner {
        _mint(address(this), _amount);
        emit FaucetRefilled(_amount);
    }
}
