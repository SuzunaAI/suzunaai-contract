// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {Ownable2Step} from "@openzeppelin/contracts/access/Ownable2Step.sol";
import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";

/// @title SuzunaCheckIn
/// @notice Optional daily on-chain check-in for SuzunaAI. Each wallet checks in from its own
///         address once per UTC day and earns points. No token, no BNB, no upgrades.
/// @dev Every check-in needs an EIP-712 signature from `signer` (the SuzunaAI backend) over
///      DailyCheckIn(user, nonce, day) with user = msg.sender, nonce = that wallet's nonce and
///      day = the current UTC day. So one signature works once, for one wallet, on one day.
contract SuzunaCheckIn is Ownable2Step, EIP712 {
    /// @notice Points added per check-in.
    uint256 public constant CHECKIN_POINTS = 10;

    /// @notice EIP-712 type hash of the signed message.
    bytes32 public constant DAILY_CHECKIN_TYPEHASH =
        keccak256("DailyCheckIn(address user,uint256 nonce,uint256 day)");

    /// @dev All of a wallet's data in one storage slot (32 + 32 + 64 + 128 bits), to keep gas low.
    struct UserState {
        uint32 lastDay; // UTC day index of the last check-in (0 = never)
        uint32 streak; // consecutive days as of lastDay
        uint64 nonce; // check-ins so far
        uint128 points; // total points
    }

    /// @notice Backend address whose signatures authorize check-ins.
    address public signer;

    mapping(address user => UserState) private _users;

    event CheckedIn(address indexed user, uint256 indexed day, uint256 streak, uint256 pointsAwarded);
    event SignerUpdated(address indexed previousSigner, address indexed newSigner);

    error AlreadyCheckedInToday();
    error InvalidSignature();
    error ZeroAddress();
    error RenounceDisabled();

    /// @param initialOwner Cold owner wallet (its only power is setSigner).
    /// @param initialSigner Backend signing address.
    constructor(address initialOwner, address initialSigner)
        Ownable(initialOwner)
        EIP712("SuzunaCheckIn", "1")
    {
        _setSigner(initialSigner);
    }

    /// @notice Check in for the current UTC day.
    /// @param sig 65-byte signature from `signer` over
    ///        DailyCheckIn(msg.sender, nonces(msg.sender), currentDay()).
    function dailyCheckIn(bytes calldata sig) external {
        uint256 today = block.timestamp / 1 days;
        UserState memory s = _users[msg.sender];

        if (s.lastDay == today) revert AlreadyCheckedInToday();

        bytes32 digest = _hashTypedDataV4(
            keccak256(abi.encode(DAILY_CHECKIN_TYPEHASH, msg.sender, uint256(s.nonce), today))
        );
        (address recovered, ECDSA.RecoverError err,) = ECDSA.tryRecoverCalldata(digest, sig);
        if (err != ECDSA.RecoverError.NoError || recovered != signer) revert InvalidSignature();

        uint32 streak = (uint256(s.lastDay) + 1 == today) ? s.streak + 1 : uint32(1);

        _users[msg.sender] = UserState({
            lastDay: uint32(today), // fits until roughly the year 11,000,000
            streak: streak,
            nonce: s.nonce + 1,
            points: s.points + uint128(CHECKIN_POINTS)
        });

        emit CheckedIn(msg.sender, today, streak, CHECKIN_POINTS);
    }

    // ------------------------------------------------------------------ views

    function pointsOf(address user) external view returns (uint256) {
        return _users[user].points;
    }

    /// @notice Current streak. Shows 0 once a full UTC day has been missed.
    function streakOf(address user) external view returns (uint256) {
        UserState memory s = _users[user];
        return (uint256(s.lastDay) + 1 >= block.timestamp / 1 days) ? s.streak : 0;
    }

    /// @notice UTC day index of the last check-in (0 = never checked in).
    function lastCheckInDay(address user) external view returns (uint256) {
        return _users[user].lastDay;
    }

    function canCheckIn(address user) external view returns (bool) {
        return _users[user].lastDay != block.timestamp / 1 days;
    }

    function nonces(address user) external view returns (uint256) {
        return _users[user].nonce;
    }

    /// @notice Current UTC day index. The next reset is at (currentDay() + 1) * 86400.
    function currentDay() external view returns (uint256) {
        return block.timestamp / 1 days;
    }

    // ------------------------------------------------------------------ admin

    /// @notice Rotate the backend signing address. This is the owner's only power.
    function setSigner(address newSigner) external onlyOwner {
        _setSigner(newSigner);
    }

    /// @dev Disabled so the signer can always be rotated, e.g. if its key ever leaks.
    function renounceOwnership() public pure override {
        revert RenounceDisabled();
    }

    function _setSigner(address newSigner) private {
        if (newSigner == address(0)) revert ZeroAddress();
        emit SignerUpdated(signer, newSigner);
        signer = newSigner;
    }
}