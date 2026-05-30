// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title MerkleTreeWithHistory
/// @notice Incremental keccak256 Merkle tree storing the last ROOT_HISTORY_SIZE roots.
contract MerkleTreeWithHistory {
    uint32 public immutable levels;
    uint32 public constant ROOT_HISTORY_SIZE = 100;

    bytes32[32] public filledSubtrees;
    bytes32[32] public zeros;
    bytes32[100] public roots;
    uint32 public currentRootIndex;
    uint32 public nextIndex;

    constructor(uint32 _levels) {
        require(_levels > 0 && _levels <= 32, "Invalid tree depth");
        levels = _levels;

        // Build zero values: zeros[0] = keccak256(0), zeros[i] = H(zeros[i-1], zeros[i-1])
        bytes32 currentZero = keccak256(abi.encodePacked(uint256(0)));
        zeros[0] = currentZero;
        for (uint32 i = 1; i < _levels; i++) {
            currentZero = keccak256(abi.encodePacked(currentZero, currentZero));
            zeros[i] = currentZero;
        }

        for (uint32 i = 0; i < _levels; i++) {
            filledSubtrees[i] = zeros[i];
        }

        roots[0] = keccak256(abi.encodePacked(currentZero, currentZero));
    }

    function hashLeftRight(bytes32 _left, bytes32 _right) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(_left, _right));
    }

    function _insert(bytes32 _leaf) internal returns (uint32 index) {
        uint32 _nextIndex = nextIndex;
        require(_nextIndex != uint32(2) ** levels, "Merkle tree is full");

        uint32 currentIndex = _nextIndex;
        bytes32 currentLevelHash = _leaf;

        for (uint32 i = 0; i < levels; i++) {
            bytes32 left;
            bytes32 right;
            if (currentIndex % 2 == 0) {
                left = currentLevelHash;
                right = zeros[i];
                filledSubtrees[i] = currentLevelHash;
            } else {
                left = filledSubtrees[i];
                right = currentLevelHash;
            }
            currentLevelHash = hashLeftRight(left, right);
            currentIndex /= 2;
        }

        uint32 newRootIndex = (currentRootIndex + 1) % ROOT_HISTORY_SIZE;
        currentRootIndex = newRootIndex;
        roots[newRootIndex] = currentLevelHash;
        nextIndex = _nextIndex + 1;
        return _nextIndex;
    }

    function isKnownRoot(bytes32 _root) public view returns (bool) {
        if (_root == 0) return false;
        uint32 _currentRootIndex = currentRootIndex;
        uint32 i = _currentRootIndex;
        do {
            if (_root == roots[i]) return true;
            if (i == 0) i = ROOT_HISTORY_SIZE;
            i--;
        } while (i != _currentRootIndex);
        return false;
    }

    function getLastRoot() public view returns (bytes32) {
        return roots[currentRootIndex];
    }
}
