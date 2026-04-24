// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/AvalancheAttendanceNFT.sol";
import "../src/SessionToken.sol";

contract WorkshopTest is Test {

    AvalancheAttendanceNFT nft;
    SessionToken token;

    address owner   = address(this);
    address alice   = makeAddr("alice");
    address bob     = makeAddr("bob");
    address carol   = makeAddr("carol");

    string constant TOKEN_URI = "ipfs://QmTest/metadata.json";
    uint256 constant CLAIM    = 5 ether;
    uint256 constant COOLDOWN = 15 minutes;

    function setUp() public {
        vm.warp(1_000_000);
        token = new SessionToken();
        nft   = new AvalancheAttendanceNFT(TOKEN_URI);
    }

    // ─────────────────────────────────────────────
    //  NFT — DEPLOYMENT
    // ─────────────────────────────────────────────
    function test_NFT_CorrectName() public view {
        assertEq(nft.name(), "Avalanche Attendance NFT");
    }

    function test_NFT_CorrectSymbol() public view {
        assertEq(nft.symbol(), "AVAX-POAP");
    }

    function test_NFT_StartsWithMintingClosed() public view {
        assertFalse(nft.mintingOpen());
    }

    function test_NFT_StartsWithZeroMints() public view {
        assertEq(nft.totalMinted(), 0);
    }

    function test_NFT_CorrectTokenURI() public view {
        assertEq(nft.defaultTokenURI(), TOKEN_URI);
    }

    // ─────────────────────────────────────────────
    //  NFT — ACCESS CONTROL
    // ─────────────────────────────────────────────
    function test_NFT_OwnerCanOpenMinting() public {
        nft.setMintingOpen(true);
        assertTrue(nft.mintingOpen());
    }

    function test_NFT_NonOwnerCannotOpenMinting() public {
        vm.prank(alice);
        vm.expectRevert();
        nft.setMintingOpen(true);
    }

    function test_NFT_OwnerCanUpdateTokenURI() public {
        string memory newURI = "ipfs://QmNew/metadata.json";
        nft.setDefaultTokenURI(newURI);
        assertEq(nft.defaultTokenURI(), newURI);
    }

    function test_NFT_NonOwnerCannotUpdateURI() public {
        vm.prank(alice);
        vm.expectRevert();
        nft.setDefaultTokenURI("ipfs://QmHack/metadata.json");
    }

    function test_NFT_OwnerCanSetHasMinted() public {
        nft.setHasMinted(alice, true);
        assertTrue(nft.hasMinted(alice));
    }

    // ─────────────────────────────────────────────
    //  NFT — MINTING
    // ─────────────────────────────────────────────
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
        emit AvalancheAttendanceNFT.AttendanceMinted(alice, 0);
        nft.mintAttendanceNFT();
    }

    function test_NFT_TokenIdsIncrement() public mintingOpen {
        vm.prank(alice); nft.mintAttendanceNFT();
        vm.prank(bob);   nft.mintAttendanceNFT();
        assertEq(nft.ownerOf(0), alice);
        assertEq(nft.ownerOf(1), bob);
    }

    function test_NFT_TotalMintedIncrements() public mintingOpen {
        vm.prank(alice); nft.mintAttendanceNFT();
        assertEq(nft.totalMinted(), 1);
        vm.prank(bob);   nft.mintAttendanceNFT();
        assertEq(nft.totalMinted(), 2);
    }

    function test_NFT_MarksAddressAsMinted() public mintingOpen {
        assertFalse(nft.hasMinted(alice));
        vm.prank(alice);
        nft.mintAttendanceNFT();
        assertTrue(nft.hasMinted(alice));
    }

    function test_NFT_SetsCorrectTokenURI() public mintingOpen {
        vm.prank(alice);
        nft.mintAttendanceNFT();
        assertEq(nft.tokenURI(0), TOKEN_URI);
    }

    function test_NFT_RevertsIfAlreadyMinted() public mintingOpen {
        vm.startPrank(alice);
        nft.mintAttendanceNFT();
        vm.expectRevert("You have already minted your NFT!");
        nft.mintAttendanceNFT();
        vm.stopPrank();
    }

    function test_NFT_RevertsIfMintingClosed() public {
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

    // ─────────────────────────────────────────────
    //  NFT — EVENTS
    // ─────────────────────────────────────────────
    function test_NFT_EmitsMintingStatusChanged() public {
        vm.expectEmit(false, false, false, true);
        emit AvalancheAttendanceNFT.MintingStatusChanged(true);
        nft.setMintingOpen(true);
    }

    function test_NFT_EmitsTokenURIUpdated() public {
        string memory newURI = "ipfs://QmNew/metadata.json";
        vm.expectEmit(false, false, false, true);
        emit AvalancheAttendanceNFT.TokenURIUpdated(newURI);
        nft.setDefaultTokenURI(newURI);
    }

    // ─────────────────────────────────────────────
    //  FAUCET — DEPLOYMENT
    // ─────────────────────────────────────────────
    function test_Token_CorrectName() public view {
        assertEq(token.name(), "Session Token");
    }

    function test_Token_CorrectSymbol() public view {
        assertEq(token.symbol(), "SESSION");
    }

    function test_Token_FaucetLoadedWithSupply() public view {
        assertEq(token.faucetBalance(), 1_000_000 ether);
    }

    function test_Token_ClaimAmountIsFiveTokens() public view {
        assertEq(token.CLAIM_AMOUNT(), 5 ether);
    }

    function test_Token_CooldownIsFifteenMinutes() public view {
        assertEq(token.COOLDOWN_PERIOD(), 15 minutes);
    }

    // ─────────────────────────────────────────────
    //  FAUCET — CLAIMING
    // ─────────────────────────────────────────────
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
    assertEq(token.faucetBalance(), 1_000_000 ether - CLAIM);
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
    skip(COOLDOWN);
    vm.prank(alice);
    token.claim();
    assertEq(token.balanceOf(alice), CLAIM * 2);
}

function test_Token_TwoUsersCanClaimSimultaneously() public {
    vm.prank(alice); token.claim();
    vm.prank(bob);   token.claim();
    assertEq(token.balanceOf(alice), CLAIM);
    assertEq(token.balanceOf(bob),   CLAIM);
}

function test_Token_RecordsLastClaimTime() public {
    vm.prank(alice);
    token.claim();
    assertGt(token.lastClaimTime(alice), 0);
}

// ─────────────────────────────────────────────
//  FAUCET — timeUntilNextClaim
// ─────────────────────────────────────────────
function test_Token_TimeUntilNextClaimIsZeroBeforeFirstClaim() public {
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
    // ─────────────────────────────────────────────
    //  FAUCET — OWNER CONTROLS
    // ─────────────────────────────────────────────
    function test_Token_OwnerCanRefillFaucet() public {
        token.refillFaucet(500_000 ether);
        assertEq(token.faucetBalance(), 1_500_000 ether);
    }

    function test_Token_NonOwnerCannotRefill() public {
        vm.prank(alice);
        vm.expectRevert();
        token.refillFaucet(100 ether);
    }

    function test_Token_EmitsFaucetRefilled() public {
        vm.expectEmit(false, false, false, true);
        emit SessionToken.FaucetRefilled(500_000 ether);
        token.refillFaucet(500_000 ether);
    }
}