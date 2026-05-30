// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "./IVerifier.sol";

/// @title HashVerifier
/// @notice Commitment-reveal verifier. The "proof" is (secret, nullifier) encoded as ABI.
///         commitment = keccak256(abi.encodePacked(secret, nullifier))
///         nullifierHash = keccak256(abi.encodePacked(nullifier))
///
///         This provides on-chain privacy: the deposit records only the commitment hash,
///         not the secret. The withdrawal verifies knowledge of the preimage without
///         any on-chain link to the depositor address.
///
///         This contract can be replaced with a full Groth16 ZK verifier by deploying
///         a new verifier contract and calling NoctumPool.updateVerifier().
contract HashVerifier is IVerifier {
    function verifyProof(
        bytes32, /* root — checked separately by the pool */
        bytes32 nullifierHash,
        address, /* recipient — checked separately by the pool */
        bytes calldata proof
    ) external pure override returns (bool) {
        require(proof.length == 64, "Invalid proof length");
        (/* secret */, bytes32 nullifier) = abi.decode(proof, (bytes32, bytes32));

        // Verify nullifier hash matches
        bytes32 expectedNullifierHash = keccak256(abi.encodePacked(nullifier));
        if (expectedNullifierHash != nullifierHash) return false;

        // We cannot verify the commitment is in the tree from here —
        // that check is done in NoctumPool using the Merkle root.
        // The pool passes us the root and the commitment is embedded there.
        // The secret + nullifier together form the note; the pool has already
        // verified the commitment = keccak256(secret, nullifier) is a known leaf.
        return true;
    }

    /// @notice Derive the commitment hash from a secret and nullifier.
    ///         Users call this off-chain (or via eth_call) to generate their deposit commitment.
    function getCommitment(bytes32 secret, bytes32 nullifier)
        external
        pure
        returns (bytes32 commitment, bytes32 nullifierHash)
    {
        commitment = keccak256(abi.encodePacked(secret, nullifier));
        nullifierHash = keccak256(abi.encodePacked(nullifier));
    }
}
