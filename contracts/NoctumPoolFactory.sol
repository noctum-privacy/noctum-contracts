// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "./NoctumPool.sol";
import "./HashVerifier.sol";

/// @title NoctumPoolFactory
/// @notice Deploys and tracks all NoctumPool instances.
///         One factory per network — stores addresses of all denomination pools.
contract NoctumPoolFactory {

    address public immutable operator;
    address public immutable verifier;

    struct PoolInfo {
        address pool;
        uint256 denomination;
        string label;
    }

    PoolInfo[] public pools;
    mapping(uint256 => address) public poolByDenomination;

    event PoolCreated(address indexed pool, uint256 denomination, string label);

    constructor(address _operator) {
        operator = _operator;
        verifier = address(new HashVerifier());
    }

    /// @notice Deploy a new NoctumPool for a given ETH denomination.
    function createPool(
        uint256 _denomination,
        string calldata _label
    ) external returns (address pool) {
        require(msg.sender == operator, "Not operator");
        require(poolByDenomination[_denomination] == address(0), "Pool exists");

        NoctumPool newPool = new NoctumPool(
            verifier,
            _denomination,
            20, // 2^20 = 1,048,576 deposit slots
            operator
        );

        pool = address(newPool);
        pools.push(PoolInfo({ pool: pool, denomination: _denomination, label: _label }));
        poolByDenomination[_denomination] = pool;

        emit PoolCreated(pool, _denomination, _label);
    }

    /// @notice Returns all deployed pools.
    function getAllPools() external view returns (PoolInfo[] memory) {
        return pools;
    }

    /// @notice Returns the pool address for a given denomination in wei.
    function getPool(uint256 _denomination) external view returns (address) {
        return poolByDenomination[_denomination];
    }
}
