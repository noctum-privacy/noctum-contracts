// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "./MerkleTreeWithHistory.sol";
import "./IVerifier.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/// @title NoctumPool
/// @notice Privacy pool for ETH on Base mainnet.
///         Deposit ETH with a commitment hash. Withdraw to any address using
///         a proof — no on-chain link between depositor and recipient.
///
///         Flow:
///           1. Off-chain: generate secret (random bytes32) and nullifier (random bytes32).
///              Compute commitment = keccak256(secret, nullifier).
///              Compute nullifierHash = keccak256(nullifier).
///              Encode proof = abi.encode(secret, nullifier).
///           2. deposit(commitment) — send exactly `denomination` ETH.
///           3. Wait for anonymity set to grow.
///           4. From a fresh wallet: withdraw(proof, nullifierHash, recipient, root).
///
contract NoctumPool is MerkleTreeWithHistory, ReentrancyGuard {

    IVerifier public verifier;
    uint256 public immutable denomination;
    address public immutable operator;

    mapping(bytes32 => bool) public nullifierHashes;
    mapping(bytes32 => bool) public commitments;

    // Fee in basis points (0–200). Collected to operator for relayer incentives.
    uint256 public feeBps;
    uint256 public constant MAX_FEE_BPS = 200; // 2%

    event Deposit(
        bytes32 indexed commitment,
        uint32 leafIndex,
        uint256 timestamp
    );

    event Withdrawal(
        address to,
        bytes32 nullifierHash,
        address indexed relayer,
        uint256 fee
    );

    modifier onlyOperator() {
        require(msg.sender == operator, "Not operator");
        _;
    }

    /// @param _verifier  Address of the IVerifier contract
    /// @param _denomination  Fixed ETH amount in wei (e.g. 0.1 ether)
    /// @param _merkleTreeLevels  Depth of the Merkle tree (20 = 1M slots)
    /// @param _operator  Address that can update verifier and fee
    constructor(
        address _verifier,
        uint256 _denomination,
        uint32 _merkleTreeLevels,
        address _operator
    ) MerkleTreeWithHistory(_merkleTreeLevels) {
        require(_denomination > 0, "Denomination must be > 0");
        verifier = IVerifier(_verifier);
        denomination = _denomination;
        operator = _operator;
    }

    /// @notice Deposit ETH into the pool.
    /// @param _commitment keccak256(secret, nullifier) — generated off-chain
    function deposit(bytes32 _commitment) external payable nonReentrant {
        require(msg.value == denomination, "Wrong ETH amount");
        require(!commitments[_commitment], "Commitment already submitted");

        uint32 insertedIndex = _insert(_commitment);
        commitments[_commitment] = true;

        emit Deposit(_commitment, insertedIndex, block.timestamp);
    }

    /// @notice Withdraw ETH to any recipient address.
    /// @param _proof  ABI-encoded (secret, nullifier) — or future Groth16 proof bytes
    /// @param _nullifierHash  keccak256(nullifier) — prevents double-spend
    /// @param _recipient  Address to receive the ETH (use a fresh wallet)
    /// @param _relayer  Optional relayer address (receives fee). Use address(0) for none.
    /// @param _fee  Fee in wei to pay the relayer. Must be <= denomination * feeBps / 10000.
    /// @param _root  Merkle root that includes the deposited commitment
    function withdraw(
        bytes calldata _proof,
        bytes32 _nullifierHash,
        address payable _recipient,
        address payable _relayer,
        uint256 _fee,
        bytes32 _root
    ) external nonReentrant {
        require(_recipient != address(0), "Recipient cannot be zero address");
        require(!nullifierHashes[_nullifierHash], "Note already spent");
        require(isKnownRoot(_root), "Merkle root not found");
        require(
            _fee <= (denomination * feeBps) / 10_000,
            "Fee exceeds maximum"
        );
        require(
            verifier.verifyProof(_root, _nullifierHash, _recipient, _proof),
            "Invalid proof"
        );

        nullifierHashes[_nullifierHash] = true;

        uint256 payout = denomination - _fee;
        _recipient.transfer(payout);
        if (_fee > 0 && _relayer != address(0)) {
            _relayer.transfer(_fee);
        }

        emit Withdrawal(_recipient, _nullifierHash, _relayer, _fee);
    }

    /// @notice Returns whether a nullifier has been spent.
    function isSpent(bytes32 _nullifierHash) external view returns (bool) {
        return nullifierHashes[_nullifierHash];
    }

    /// @notice Returns whether a commitment exists in the tree.
    function isCommitmentKnown(bytes32 _commitment) external view returns (bool) {
        return commitments[_commitment];
    }

    /// @notice Total ETH in the pool.
    function poolBalance() external view returns (uint256) {
        return address(this).balance;
    }

    /// @notice Number of deposits in this pool.
    function depositCount() external view returns (uint32) {
        return nextIndex;
    }

    // --- Operator functions ---

    /// @notice Replace the verifier contract (e.g. upgrade from hash-based to full Groth16 ZK).
    function updateVerifier(address _newVerifier) external onlyOperator {
        require(_newVerifier != address(0), "Zero address");
        verifier = IVerifier(_newVerifier);
    }

    /// @notice Set the relayer fee in basis points (max 2%).
    function setFeeBps(uint256 _feeBps) external onlyOperator {
        require(_feeBps <= MAX_FEE_BPS, "Fee too high");
        feeBps = _feeBps;
    }

    receive() external payable {
        revert("Use deposit()");
    }
}
