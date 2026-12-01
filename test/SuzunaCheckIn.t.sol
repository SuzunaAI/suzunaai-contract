// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, console} from "forge-std/Test.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {SuzunaCheckIn} from "../src/SuzunaCheckIn.sol";

contract SuzunaCheckInTest is Test {
    // Same as in the contract, so vm.expectEmit can match them.
    event CheckedIn(address indexed user, uint256 indexed day, uint256 streak, uint256 pointsAwarded);
    event SignerUpdated(address indexed previousSigner, address indexed newSigner);

    bytes32 internal constant DOMAIN_TYPEHASH =
        keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");
    bytes32 internal constant CHECKIN_TYPEHASH = keccak256("DailyCheckIn(address user,uint256 nonce,uint256 day)");

    uint256 internal constant START = 1_796_126_400; // 2026-12-01 12:00:00 UTC

    SuzunaCheckIn internal checkIn;
    address internal owner;
    address internal signer;
    uint256 internal signerPk;
    address internal alice;
    address internal bob;
    address internal carol;

    function setUp() public {
        vm.warp(START);
        owner = makeAddr("owner");
        (signer, signerPk) = makeAddrAndKey("signer");
        alice = makeAddr("alice");
        bob = makeAddr("bob");
        carol = makeAddr("carol");

        checkIn = new SuzunaCheckIn(owner, signer);

        _checkIn(carol); // carol checked in today (used by the later-check-in gas test)
    }

    // =============================================================== helpers

    function _today() internal view returns (uint256) {
        return block.timestamp / 1 days;
    }

    function _nextDay() internal {
        vm.warp(block.timestamp + 1 days);
    }

    /// Builds the EIP-712 signature the same way the backend will, without using the contract's code.
    function _signWith(uint256 pk, address user, uint256 nonce, uint256 day, uint256 chainId, address verifying)
        internal
        pure
        returns (bytes memory)
    {
        bytes32 domainSeparator =
            keccak256(abi.encode(DOMAIN_TYPEHASH, keccak256("SuzunaCheckIn"), keccak256("1"), chainId, verifying));
        bytes32 structHash = keccak256(abi.encode(CHECKIN_TYPEHASH, user, nonce, day));
        bytes32 digest = keccak256(abi.encodePacked("\x19\x01", domainSeparator, structHash));
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(pk, digest);
        return abi.encodePacked(r, s, v);
    }

    function _sign(address user, uint256 nonce, uint256 day) internal view returns (bytes memory) {
        return _signWith(signerPk, user, nonce, day, block.chainid, address(checkIn));
    }

    function _checkIn(address user) internal {
        bytes memory sig = _sign(user, checkIn.nonces(user), checkIn.currentDay());
        vm.prank(user);
        checkIn.dailyCheckIn(sig);
    }

    // =============================================================== deploy

    function test_Deploy() public view {
        assertEq(checkIn.owner(), owner);
        assertEq(checkIn.signer(), signer);
        assertEq(checkIn.CHECKIN_POINTS(), 10);
        assertEq(checkIn.DAILY_CHECKIN_TYPEHASH(), CHECKIN_TYPEHASH);

        (, string memory name, string memory version, uint256 chainId, address verifying,,) = checkIn.eip712Domain();
        assertEq(name, "SuzunaCheckIn");
        assertEq(version, "1");
        assertEq(chainId, block.chainid);
        assertEq(verifying, address(checkIn));
    }

    function test_RevertWhen_DeployWithZeroSigner() public {
        vm.expectRevert(SuzunaCheckIn.ZeroAddress.selector);
        new SuzunaCheckIn(owner, address(0));
    }

    function test_RevertWhen_DeployWithZeroOwner() public {
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableInvalidOwner.selector, address(0)));
        new SuzunaCheckIn(address(0), signer);
    }

    // =============================================================== check-in

    function test_FirstCheckIn() public {
        uint256 today = _today();
        bytes memory sig = _sign(alice, 0, today);

        vm.prank(alice);
        vm.expectEmit(true, true, false, true, address(checkIn));
        emit CheckedIn(alice, today, 1, 10);
        checkIn.dailyCheckIn(sig);

        assertEq(checkIn.pointsOf(alice), 10);
        assertEq(checkIn.streakOf(alice), 1);
        assertEq(checkIn.nonces(alice), 1);
        assertEq(checkIn.lastCheckInDay(alice), today);
        assertFalse(checkIn.canCheckIn(alice));
        assertEq(checkIn.currentDay(), today);
    }

    function test_RevertWhen_WrongSigner() public {
        (, uint256 randomPk) = makeAddrAndKey("random");
        bytes memory sig = _signWith(randomPk, alice, 0, _today(), block.chainid, address(checkIn));

        vm.prank(alice);
        vm.expectRevert(SuzunaCheckIn.InvalidSignature.selector);
        checkIn.dailyCheckIn(sig);
    }

    function test_RevertWhen_SecondCheckInSameDay() public {
        _checkIn(alice);
        bytes memory sig = _sign(alice, 1, _today()); // even a fresh, valid signature

        vm.prank(alice);
        vm.expectRevert(SuzunaCheckIn.AlreadyCheckedInToday.selector);
        checkIn.dailyCheckIn(sig);
    }

    function test_RevertWhen_ReplayOldNonce() public {
        bytes memory oldSig = _sign(alice, 0, _today());
        vm.prank(alice);
        checkIn.dailyCheckIn(oldSig);

        _nextDay();

        // The same signature again.
        vm.prank(alice);
        vm.expectRevert(SuzunaCheckIn.InvalidSignature.selector);
        checkIn.dailyCheckIn(oldSig);

        // Old nonce with today's day.
        bytes memory oldNonceSig = _sign(alice, 0, _today());
        vm.prank(alice);
        vm.expectRevert(SuzunaCheckIn.InvalidSignature.selector);
        checkIn.dailyCheckIn(oldNonceSig);
    }

    function test_RevertWhen_SignatureForYesterday() public {
        bytes memory sig = _sign(alice, 0, _today() - 1);
        vm.prank(alice);
        vm.expectRevert(SuzunaCheckIn.InvalidSignature.selector);
        checkIn.dailyCheckIn(sig);
    }

    function test_RevertWhen_SignatureForTomorrow() public {
        bytes memory sig = _sign(alice, 0, _today() + 1);
        vm.prank(alice);
        vm.expectRevert(SuzunaCheckIn.InvalidSignature.selector);
        checkIn.dailyCheckIn(sig);
    }

    function test_RevertWhen_SignatureUsedByAnotherWallet() public {
        bytes memory aliceSig = _sign(alice, 0, _today());
        vm.prank(bob);
        vm.expectRevert(SuzunaCheckIn.InvalidSignature.selector);
        checkIn.dailyCheckIn(aliceSig);
    }

    function test_RevertWhen_WrongDomain() public {
        bytes memory wrongChain = _signWith(signerPk, alice, 0, _today(), block.chainid + 1, address(checkIn));
        vm.prank(alice);
        vm.expectRevert(SuzunaCheckIn.InvalidSignature.selector);
        checkIn.dailyCheckIn(wrongChain);

        bytes memory wrongContract = _signWith(signerPk, alice, 0, _today(), block.chainid, address(0xBEEF));
        vm.prank(alice);
        vm.expectRevert(SuzunaCheckIn.InvalidSignature.selector);
        checkIn.dailyCheckIn(wrongContract);
    }

    function test_RevertWhen_MalformedSignature() public {
        vm.prank(alice);
        vm.expectRevert(SuzunaCheckIn.InvalidSignature.selector);
        checkIn.dailyCheckIn(new bytes(64));

        vm.prank(alice);
        vm.expectRevert(SuzunaCheckIn.InvalidSignature.selector);
        checkIn.dailyCheckIn(new bytes(65));
    }

    // =============================================================== streaks

    function test_StreakIncrementsNextDay() public {
        _checkIn(alice);
        _nextDay();
        _checkIn(alice);

        assertEq(checkIn.streakOf(alice), 2);
        assertEq(checkIn.pointsOf(alice), 20);
    }

    function test_StreakResetsAfterMissedDay() public {
        _checkIn(alice); // day 1
        _nextDay();
        _checkIn(alice); // day 2 -> streak 2
        _nextDay(); // day 3: missed
        _nextDay(); // day 4

        assertEq(checkIn.streakOf(alice), 0); // broken streak shows 0

        _checkIn(alice);
        assertEq(checkIn.streakOf(alice), 1);
        assertEq(checkIn.pointsOf(alice), 30);
    }

    function test_StreakStaysAliveUntilDayIsMissed() public {
        _checkIn(alice);
        _nextDay();
        assertEq(checkIn.streakOf(alice), 1); // can still continue today
        assertTrue(checkIn.canCheckIn(alice));
        _nextDay();
        assertEq(checkIn.streakOf(alice), 0);
    }

    function test_DayBoundary() public {
        uint256 endOfDay = (_today() + 1) * 1 days - 1; // 23:59:59 UTC
        vm.warp(endOfDay);
        _checkIn(alice);

        vm.warp(endOfDay + 1); // 00:00:00 UTC, next day
        assertTrue(checkIn.canCheckIn(alice));
        _checkIn(alice);
        assertEq(checkIn.streakOf(alice), 2);
    }

    // =============================================================== admin

    function test_SignerRotation() public {
        (address newSigner, uint256 newSignerPk) = makeAddrAndKey("newSigner");

        vm.prank(owner);
        vm.expectEmit(true, true, false, false, address(checkIn));
        emit SignerUpdated(signer, newSigner);
        checkIn.setSigner(newSigner);
        assertEq(checkIn.signer(), newSigner);

        // The old signer no longer works.
        bytes memory oldSig = _sign(alice, 0, _today());
        vm.prank(alice);
        vm.expectRevert(SuzunaCheckIn.InvalidSignature.selector);
        checkIn.dailyCheckIn(oldSig);

        // The new signer works.
        bytes memory newSig = _signWith(newSignerPk, alice, 0, _today(), block.chainid, address(checkIn));
        vm.prank(alice);
        checkIn.dailyCheckIn(newSig);
        assertEq(checkIn.pointsOf(alice), 10);
    }

    function test_RevertWhen_NonOwnerSetsSigner() public {
        vm.prank(alice);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, alice));
        checkIn.setSigner(alice);
    }

    function test_RevertWhen_SetSignerToZero() public {
        vm.prank(owner);
        vm.expectRevert(SuzunaCheckIn.ZeroAddress.selector);
        checkIn.setSigner(address(0));
    }

    function test_RenounceOwnershipDisabled() public {
        vm.prank(owner);
        vm.expectRevert(SuzunaCheckIn.RenounceDisabled.selector);
        checkIn.renounceOwnership();
        assertEq(checkIn.owner(), owner);
    }

    function test_OwnershipTransferNeedsAccept() public {
        address newOwner = makeAddr("newOwner");

        vm.prank(owner);
        checkIn.transferOwnership(newOwner);
        assertEq(checkIn.owner(), owner); // not yet
        assertEq(checkIn.pendingOwner(), newOwner);

        vm.prank(newOwner);
        checkIn.acceptOwnership();
        assertEq(checkIn.owner(), newOwner);
    }

    // =============================================================== fuzz

    /// Random gaps of 1-3 days between check-ins: points, streak and nonce must match a simple model.
    function testFuzz_PointsAndStreakMatchModel(uint256 seed) public {
        uint256 expectedStreak;
        for (uint256 i = 0; i < 12; i++) {
            uint256 gap = 1 + (uint256(keccak256(abi.encode(seed, i))) % 3);
            if (i > 0) vm.warp(block.timestamp + gap * 1 days);

            _checkIn(alice);

            expectedStreak = (i > 0 && gap == 1) ? expectedStreak + 1 : 1;
            assertEq(checkIn.pointsOf(alice), 10 * (i + 1));
            assertEq(checkIn.streakOf(alice), expectedStreak);
            assertEq(checkIn.nonces(alice), i + 1);
        }
    }

    // =============================================================== gas

    function test_Gas_FirstCheckIn() public {
        bytes memory sig = _sign(bob, 0, _today());
        vm.prank(bob);
        uint256 before = gasleft();
        checkIn.dailyCheckIn(sig);
        console.log("Gas, first check-in (new wallet):", before - gasleft());
    }

    function test_Gas_LaterCheckIn() public {
        _nextDay();
        bytes memory sig = _sign(carol, 1, _today()); // carol checked in yesterday, in setUp
        vm.prank(carol);
        uint256 before = gasleft();
        checkIn.dailyCheckIn(sig);
        console.log("Gas, later check-in:", before - gasleft());
    }
}