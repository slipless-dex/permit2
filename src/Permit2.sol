// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import {SignatureChecker} from "@openzeppelin/contracts/utils/cryptography/SignatureChecker.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/**
 * @title Permit2
 * @notice Signed-message token allowances. A user signs a `PermitTransferFrom`
 *         message and any contract can pull that exact amount once. Removes
 *         the per-token approve dance entirely for one-shot flows.
 *
 *         Domain separator is per-chain (EIP712 base) so signatures are
 *         not replayable across chains.
 */
contract Permit2 is EIP712 {
    using SafeERC20 for IERC20;

    error InvalidSignature();
    error SignatureExpired();
    error NonceUsed();
    error InvalidAmount();

    bytes32 internal constant TRANSFER_FROM_TYPEHASH = keccak256(
        "PermitTransferFrom(TokenPermissions permitted,address spender,uint256 nonce,uint256 deadline)"
        "TokenPermissions(address token,uint256 amount)"
    );
    bytes32 internal constant TOKEN_PERMISSIONS_TYPEHASH = keccak256(
        "TokenPermissions(address token,uint256 amount)"
    );

    struct TokenPermissions {
        address token;
        uint256 amount;
    }

    struct PermitTransferFrom {
        TokenPermissions permitted;
        address spender;
        uint256 nonce;
        uint256 deadline;
    }

    /// @dev owner → bitmap word index → bitmap of consumed nonces.
    mapping(address => mapping(uint256 => uint256)) public nonceBitmap;

    event UnorderedNonceInvalidated(address indexed owner, uint256 word, uint256 mask);

    constructor() EIP712("Slipless Permit2", "1") {}

    /// @notice Pull `requestedAmount` of the permitted token from `owner` to `to`.
    function permitTransferFrom(
        PermitTransferFrom calldata permit,
        address owner,
        address to,
        uint256 requestedAmount,
        bytes calldata signature
    )
        external
    {
        if (block.timestamp > permit.deadline) revert SignatureExpired();
        if (requestedAmount > permit.permitted.amount) revert InvalidAmount();
        _useNonce(owner, permit.nonce);

        bytes32 digest = _hashTypedDataV4(_hashPermit(permit));
        if (!SignatureChecker.isValidSignatureNow(owner, digest, signature)) {
            revert InvalidSignature();
        }
        IERC20(permit.permitted.token).safeTransferFrom(owner, to, requestedAmount);
    }

    /// @notice Self-service nonce invalidation; owners use this to revoke
    ///         outstanding signed messages without spending gas per signature.
    function invalidateUnorderedNonces(uint256 word, uint256 mask) external {
        nonceBitmap[msg.sender][word] |= mask;
        emit UnorderedNonceInvalidated(msg.sender, word, mask);
    }

    /* -------------------------------------------------------------------- */

    function _hashPermit(PermitTransferFrom calldata permit) internal pure returns (bytes32) {
        bytes32 permittedHash = keccak256(abi.encode(
            TOKEN_PERMISSIONS_TYPEHASH,
            permit.permitted.token,
            permit.permitted.amount
        ));
        return keccak256(abi.encode(
            TRANSFER_FROM_TYPEHASH,
            permittedHash,
            permit.spender,
            permit.nonce,
            permit.deadline
        ));
    }

    function _useNonce(address owner, uint256 nonce) internal {
        uint256 word = nonce >> 8;
        uint256 bit = 1 << (nonce & 0xff);
        uint256 flipped = nonceBitmap[owner][word] ^ bit;
        if (flipped & bit == 0) revert NonceUsed();
        nonceBitmap[owner][word] = flipped;
    }
}
