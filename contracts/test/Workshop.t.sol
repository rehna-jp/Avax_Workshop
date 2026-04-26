// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// ─────────────────────────────────────────────────────────────────────────────
//  WORKSHOP TEST SUITE
//  Tests for BuilderConnectPOAP (ERC-721) + SessionToken (ERC-20 Faucet)
//
//  RUN ALL:         forge test -v
//  RUN VERBOSE:     forge test -vvv
//  RUN ONE TEST:    forge test --match-test test_NFT_AliceCanMint -vvv
//  RUN NFT ONLY:    forge test --match-contract WorkshopTest --match-test test_NFT
//  GAS REPORT:      forge test --gas-report
// ─────────────────────────────────────────────────────────────────────────────

import "forge-std/Test.sol";
import "../src/BuilderConnectPOAP.sol";
import "../src/SessionToken.sol";

contract WorkshopTest is Test {

    // ── CONTRACT INSTANCES ────────────────────────────────────────────────────
    BuilderConnectPOAP nft;
    SessionToken       token;

    // ── TEST WALLETS ──────────────────────────────────────────────────────────
    // makeAddr() creates deterministic fake addresses labelled for test output
    address owner = address(this); // test contract itself is the deployer/owner
    address alice = makeAddr("alice");
    address bob   = makeAddr("bob");
    address carol = makeAddr("carol");

    // ── CONSTANTS ─────────────────────────────────────────────────────────────
    uint256 constant CLAIM    = 5 ether;       // 5 SESSION tokens (18 decimals)
    uint256 constant INITIAL  = 1_000_000 ether; // faucet starting supply
    uint256 constant COOLDOWN = 15 minutes;    // 900 seconds

    // ── SETUP ─────────────────────────────────────────────────────────────────
    /**
     * @dev Runs before EVERY test.
     *      vm.warp sets block.timestamp to a realistic value so
     *      cooldown checks in SessionToken work correctly.
     *      (Foundry starts at timestamp = 1 by default which breaks cooldowns)
     */
    function setUp() public {
        vm.warp(1_000_000); // realistic starting timestamp
        nft   = new BuilderConnectPOAP();
        token = new SessionToken();
    }

    // ═════════════════════════════════════════════════════════════════════════
    //  BUILDER CONNECT POAP — NFT TESTS
    // ═════════════════════════════════════════════════════════════════════════

    // ── Deployment ────────────────────────────────────────────────────────────

    function test_NFT_CorrectName() public view {
        assertEq(nft.name(), "Builder Connect POAP");
    }

    function test_NFT_CorrectSymbol() public view {
        assertEq(nft.symbol(), "BC-POAP");
    }

    function test_NFT_OwnerIsDeployer() public view {
        assertEq(nft.owner(), owner);
    }

    function test_NFT_StartsWithMintingClosed() public view {
        assertFalse(nft.mintingOpen());
    }

    function test_NFT_StartsWithZeroMints() public view {
        assertEq(nft.totalMinted(), 0);
    }

    // ── Access control ────────────────────────────────────────────────────────

    function test_NFT_OwnerCanOpenMinting() public {
        nft.setMintingOpen(true);
        assertTrue(nft.mintingOpen());
    }

    function test_NFT_OwnerCanCloseMinting() public {
        nft.setMintingOpen(true);
        nft.setMintingOpen(false);
        assertFalse(nft.mintingOpen());
    }

    function test_NFT_NonOwnerCannotOpenMinting() public {
        vm.prank(alice);
        vm.expectRevert();
        nft.setMintingOpen(true);
    }

    function test_NFT_OwnerCanSetHasMinted() public {
        nft.setHasMinted(alice, true);
        assertTrue(nft.hasMinted(alice));
    }

    function test_NFT_OwnerCanClearHasMinted() public {
        nft.setHasMinted(alice, true);
        nft.setHasMinted(alice, false);
        assertFalse(nft.hasMinted(alice));
    }

    function test_NFT_NonOwnerCannotSetHasMinted() public {
        vm.prank(alice);
        vm.expectRevert();
        nft.setHasMinted(bob, true);
    }

    // ── Minting ───────────────────────────────────────────────────────────────

    // Reusable modifier — opens minting before the test runs
    modifier mintingOpen() {
        nft.setMintingOpen(true);
        _;
    }

    function test_NFT_AliceCanMint() public mintingOpen {
        vm.prank(alice);
        nft.mintAttendanceNFT();
        assertEq(nft.ownerOf(0), alice);
    }

    function test_NFT_EmitsAttendanceMinted() public mintingOpen {
        vm.prank(alice);
        vm.expectEmit(true, true, false, false);
        emit BuilderConnectPOAP.AttendanceMinted(alice, 0);
        nft.mintAttendanceNFT();
    }

    function test_NFT_TokenIdsIncrement() public mintingOpen {
        vm.prank(alice); nft.mintAttendanceNFT(); // token 0
        vm.prank(bob);   nft.mintAttendanceNFT(); // token 1
        vm.prank(carol); nft.mintAttendanceNFT(); // token 2

        assertEq(nft.ownerOf(0), alice);
        assertEq(nft.ownerOf(1), bob);
        assertEq(nft.ownerOf(2), carol);
    }

    function test_NFT_TotalMintedIncrements() public mintingOpen {
        assertEq(nft.totalMinted(), 0);

        vm.prank(alice); nft.mintAttendanceNFT();
        assertEq(nft.totalMinted(), 1);

        vm.prank(bob); nft.mintAttendanceNFT();
        assertEq(nft.totalMinted(), 2);
    }

    function test_NFT_MarksAddressAsMinted() public mintingOpen {
        assertFalse(nft.hasMinted(alice));
        vm.prank(alice);
        nft.mintAttendanceNFT();
        assertTrue(nft.hasMinted(alice));
    }

    function test_NFT_RevertsIfAlreadyMinted() public mintingOpen {
        vm.startPrank(alice);
        nft.mintAttendanceNFT();
        vm.expectRevert("You have already minted your NFT!");
        nft.mintAttendanceNFT();
        vm.stopPrank();
    }

    function test_NFT_RevertsIfMintingClosed() public {
        // minting is closed by default
        vm.prank(alice);
        vm.expectRevert("Minting is not open yet");
        nft.mintAttendanceNFT();
    }

    function test_NFT_MultipleUsersMint() public mintingOpen {
        address[3] memory users = [alice, bob, carol];
        for (uint i = 0; i < users.length; i++) {
            vm.prank(users[i]);
            nft.mintAttendanceNFT();
            assertEq(nft.ownerOf(i), users[i]);
        }
        assertEq(nft.totalMinted(), 3);
    }

    function test_NFT_MintingClosedAfterOwnerCloses() public mintingOpen {
        nft.setMintingOpen(false);
        vm.prank(alice);
        vm.expectRevert("Minting is not open yet");
        nft.mintAttendanceNFT();
    }

    // ── On-chain SVG tokenURI ─────────────────────────────────────────────────
    /**
     * @dev These tests verify that tokenURI() returns a proper
     *      on-chain base64 data URI — not an IPFS link.
     *      This is the key feature of the new contract.
     */

    function test_NFT_TokenURIReturnsData() public mintingOpen {
        vm.prank(alice);
        nft.mintAttendanceNFT();

        string memory uri = nft.tokenURI(0);

        // Must return something
        assertTrue(bytes(uri).length > 0, "tokenURI should not be empty");
    }

    function test_NFT_TokenURIIsBase64DataURI() public mintingOpen {
        vm.prank(alice);
        nft.mintAttendanceNFT();

        string memory uri = nft.tokenURI(0);
        bytes memory uriBytes    = bytes(uri);
        bytes memory prefixBytes = bytes("data:application/json;base64,");

        // Check the URI starts with the correct data: prefix
        // meaning it's fully on-chain — no HTTP or IPFS needed
        bool hasPrefix = true;
        for (uint i = 0; i < prefixBytes.length; i++) {
            if (uriBytes[i] != prefixBytes[i]) {
                hasPrefix = false;
                break;
            }
        }
        assertTrue(hasPrefix, "tokenURI must be a base64 data URI");
    }

    function test_NFT_TokenURIRevertsForNonExistentToken() public mintingOpen {
        // Token 999 doesn't exist — should revert
        vm.expectRevert("Token does not exist");
        nft.tokenURI(999);
    }

    function test_NFT_DifferentTokensHaveDifferentURIs() public mintingOpen {
        // Different token IDs should produce different SVGs
        // (unique accent colours + star patterns per ID)
        vm.prank(alice); nft.mintAttendanceNFT(); // token 0
        vm.prank(bob);   nft.mintAttendanceNFT(); // token 1

        string memory uri0 = nft.tokenURI(0);
        string memory uri1 = nft.tokenURI(1);

        // URIs should differ because token ID seeds unique art
        assertFalse(
            keccak256(bytes(uri0)) == keccak256(bytes(uri1)),
            "Each token should have unique art"
        );
    }

    function test_NFT_TokenURIIsLargeEnoughToContainSVG() public mintingOpen {
        vm.prank(alice);
        nft.mintAttendanceNFT();

        string memory uri = nft.tokenURI(0);

        // A proper base64-encoded JSON+SVG should be well over 1000 chars
        // If it's tiny something went wrong with the SVG generation
        assertTrue(
            bytes(uri).length > 1000,
            "tokenURI too short - SVG generation may have failed"
        );
    }

    // ── Events ────────────────────────────────────────────────────────────────

    function test_NFT_EmitsMintingStatusChangedOnOpen() public {
        vm.expectEmit(false, false, false, true);
        emit BuilderConnectPOAP.MintingStatusChanged(true);
        nft.setMintingOpen(true);
    }

    function test_NFT_EmitsMintingStatusChangedOnClose() public {
        nft.setMintingOpen(true);
        vm.expectEmit(false, false, false, true);
        emit BuilderConnectPOAP.MintingStatusChanged(false);
        nft.setMintingOpen(false);
    }

    // ── View functions ────────────────────────────────────────────────────────

    function test_NFT_CheckMintedReturnsFalseBeforeMinting() public view {
        assertFalse(nft.checkMinted(alice));
    }

    function test_NFT_CheckMintedReturnsTrueAfterMinting() public mintingOpen {
        vm.prank(alice);
        nft.mintAttendanceNFT();
        assertTrue(nft.checkMinted(alice));
    }

    // ═════════════════════════════════════════════════════════════════════════
    //  SESSION TOKEN — FAUCET TESTS
    // ═════════════════════════════════════════════════════════════════════════

    // ── Deployment ────────────────────────────────────────────────────────────

    function test_Token_CorrectName() public view {
        assertEq(token.name(), "Session Token");
    }

    function test_Token_CorrectSymbol() public view {
        assertEq(token.symbol(), "SESSION");
    }

    function test_Token_FaucetLoadedWithSupply() public view {
        assertEq(token.faucetBalance(), INITIAL);
    }

    function test_Token_DeployerStartsWithZeroBalance() public view {
        assertEq(token.balanceOf(owner), 0);
    }

    function test_Token_ClaimAmountIsFiveTokens() public view {
        assertEq(token.CLAIM_AMOUNT(), CLAIM);
    }

    function test_Token_CooldownIsFifteenMinutes() public view {
        assertEq(token.COOLDOWN_PERIOD(), COOLDOWN);
    }

    // ── Claiming ─────────────────────────────────────────────────────────────

    function test_Token_AliceCanClaim() public {
        vm.prank(alice);
        token.claim();
        assertEq(token.balanceOf(alice), CLAIM);
    }

    function test_Token_EmitsTokensClaimed() public {
        vm.expectEmit(true, false, false, true);
        emit SessionToken.TokensClaimed(alice, CLAIM);
        vm.prank(alice);
        token.claim();
    }

    function test_Token_FaucetBalanceReducesAfterClaim() public {
        vm.prank(alice);
        token.claim();
        assertEq(token.faucetBalance(), INITIAL - CLAIM);
    }

    function test_Token_RevertsIfClaimingBeforeCooldown() public {
        vm.prank(alice);
        token.claim();

        vm.prank(alice);
        vm.expectRevert("Slow down! You need to wait before claiming again.");
        token.claim();
    }

    function test_Token_AllowsClaimAfterCooldown() public {
        vm.prank(alice);
        token.claim();

        skip(COOLDOWN); // fast-forward 15 minutes

        vm.prank(alice);
        token.claim();

        assertEq(token.balanceOf(alice), CLAIM * 2);
    }

    function test_Token_TwoUsersCanClaimSimultaneously() public {
        vm.prank(alice); token.claim();
        vm.prank(bob);   token.claim();

        assertEq(token.balanceOf(alice), CLAIM);
        assertEq(token.balanceOf(bob),   CLAIM);
        assertEq(token.faucetBalance(),  INITIAL - CLAIM * 2);
    }

    function test_Token_RecordsLastClaimTime() public {
        vm.prank(alice);
        token.claim();
        assertGt(token.lastClaimTime(alice), 0);
    }

    function test_Token_MultipleClaimsAccumulate() public {
        vm.prank(alice); token.claim();
        skip(COOLDOWN);
        vm.prank(alice); token.claim();
        skip(COOLDOWN);
        vm.prank(alice); token.claim();

        // 3 claims × 5 tokens = 15 SESSION
        assertEq(token.balanceOf(alice), CLAIM * 3);
    }

    // ── timeUntilNextClaim ────────────────────────────────────────────────────

    function test_Token_TimeUntilNextClaimIsZeroForFreshWallet() public {
        // Brand new address — never claimed, should be 0
        address newUser = makeAddr("newUser");
        assertEq(token.timeUntilNextClaim(newUser), 0);
    }

    function test_Token_TimeUntilNextClaimIsNonZeroAfterClaim() public {
        vm.prank(alice);
        token.claim();
        assertGt(token.timeUntilNextClaim(alice), 0);
    }

    function test_Token_TimeUntilNextClaimIsZeroAfterCooldown() public {
        vm.prank(alice);
        token.claim();
        skip(COOLDOWN);
        assertEq(token.timeUntilNextClaim(alice), 0);
    }

    function test_Token_TimeUntilNextClaimDecreasesOverTime() public {
        vm.prank(alice);
        token.claim();

        uint256 waitBefore = token.timeUntilNextClaim(alice);
        skip(60); // skip 1 minute
        uint256 waitAfter = token.timeUntilNextClaim(alice);

        assertLt(waitAfter, waitBefore, "Wait time should decrease over time");
    }

    // ── Owner controls ────────────────────────────────────────────────────────

    function test_Token_OwnerCanRefillFaucet() public {
        token.refillFaucet(500_000 ether);
        assertEq(token.faucetBalance(), INITIAL + 500_000 ether);
    }

    function test_Token_EmitsFaucetRefilled() public {
        vm.expectEmit(false, false, false, true);
        emit SessionToken.FaucetRefilled(500_000 ether);
        token.refillFaucet(500_000 ether);
    }

    function test_Token_NonOwnerCannotRefill() public {
        vm.prank(alice);
        vm.expectRevert();
        token.refillFaucet(100 ether);
    }

    function test_Token_RefillIncreasesClaimableSupply() public {
        // Drain some tokens first
        vm.prank(alice); token.claim();
        vm.prank(bob);   token.claim();

        uint256 balBefore = token.faucetBalance();
        token.refillFaucet(1000 ether);
        assertEq(token.faucetBalance(), balBefore + 1000 ether);
    }

    // ── Integration: NFT + Faucet together ───────────────────────────────────
    /**
     * @dev Simulates a real workshop session end-to-end:
     *      1. Owner opens minting
     *      2. Students claim tokens
     *      3. Students mint NFTs
     *      4. Verify final state
     */
    function test_Integration_FullWorkshopSession() public {
        // Organiser opens minting live on stage
        nft.setMintingOpen(true);

        address[3] memory students = [alice, bob, carol];

        for (uint i = 0; i < students.length; i++) {
            // Each student claims SESSION tokens
            vm.prank(students[i]);
            token.claim();
            assertEq(token.balanceOf(students[i]), CLAIM);

            // Each student mints their attendance NFT
            vm.prank(students[i]);
            nft.mintAttendanceNFT();
            assertEq(nft.ownerOf(i), students[i]);

            // Verify their NFT has on-chain art (not empty)
            string memory uri = nft.tokenURI(i);
            assertTrue(bytes(uri).length > 1000, "NFT should have on-chain SVG art");
        }

        // Verify final state
        assertEq(nft.totalMinted(), 3);
        assertEq(token.faucetBalance(), INITIAL - CLAIM * 3);

        // Organiser closes minting at end of session
        nft.setMintingOpen(false);
        assertFalse(nft.mintingOpen());

        // Late student can no longer mint
        address lateStudent = makeAddr("late");
        vm.prank(lateStudent);
        vm.expectRevert("Minting is not open yet");
        nft.mintAttendanceNFT();
    }
}
