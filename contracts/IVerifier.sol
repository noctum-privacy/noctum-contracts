// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title IVerifier
/// @notice Interface for the ZK proof verifier.
///         The deployed verifier checks that the prover knows a secret note
///         whose commitment is in the Merkle tree, without revealing which one.
interface IVerifier {
    function verifyProof(
        bytes32 root,
        bytes32 nullifierHash,
        address recipient,
        bytes calldata proof
    ) external view returns (bool);
}
