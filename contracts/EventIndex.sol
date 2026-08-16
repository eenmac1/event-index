// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Event Index
/// @notice Append-only registry for numeric ids and their payloads.
/// @dev The contract keeps acceptance order, rejects duplicate ids, and
/// exposes offset-based pagination over the recorded id list.
contract EventIndex {
    /// @notice Stored record for one accepted id.
    /// @dev The exists flag distinguishes an empty record from an unknown id.
    struct Entry {
        bytes data;
        uint64 recordedAt;
        address writer;
        bool exists;
    }

    /// @notice Hard cap for explicit and configured page sizes.
    uint256 public constant MAX_PAGE_LIMIT = 100;

    /// @notice Maximum accepted payload size in bytes.
    uint256 public constant MAX_DATA_BYTES = 4096;

    /// @notice Contract administrator.
    address public owner;

    /// @notice Default number of ids returned by page(offset).
    uint256 public pageLimit;

    uint256[] private _ids;
    mapping(uint256 => Entry) private _entries;

    /// @notice Emitted when an id is accepted for the first time.
    /// @param id Recorded identifier.
    /// @param writer Account that submitted the record.
    /// @param dataHash Hash of the stored payload.
    /// @param recordedAt Block timestamp at acceptance.
    /// @param data Raw payload for off-chain inspection.
    event EntryRecorded(
        uint256 indexed id,
        address indexed writer,
        bytes32 indexed dataHash,
        uint64 recordedAt,
        bytes data
    );

    /// @notice Emitted when the default page size changes.
    event PageLimitChanged(uint256 previousLimit, uint256 newLimit);

    /// @notice Emitted when administrative control moves to a new account.
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    error ZeroAddress();
    error ZeroId();
    error DuplicateId(uint256 id);
    error UnknownId(uint256 id);
    error DataTooLarge(uint256 length);
    error InvalidPageLimit(uint256 limit);
    error LengthMismatch(uint256 idsLength, uint256 payloadsLength);
    error EmptyBatch();
    error NotOwner(address caller);

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner(msg.sender);
        _;
    }

    constructor() {
        owner = msg.sender;
        pageLimit = 20;
        emit OwnershipTransferred(address(0), msg.sender);
    }

    /// @notice Number of recorded ids.
    /// @return Current length of the append-only id list.
    function count() external view returns (uint256) {
        return _ids.length;
    }

    /// @notice Returns true when id has been recorded.
    /// @param id Identifier to inspect.
    /// @return Whether the id exists in the registry.
    function contains(uint256 id) external view returns (bool) {
        return _entries[id].exists;
    }

    /// @notice Records a new id with its payload.
    /// @param id Identifier to append; zero is rejected.
    /// @param data Payload bounded by MAX_DATA_BYTES.
    function record(uint256 id, bytes calldata data) external {
        _record(id, data);
    }

    /// @notice Records several ids in one transaction.
    /// @param ids Identifiers to append in the supplied order.
    /// @param payloads Payloads paired with ids by index.
    function recordBatch(uint256[] calldata ids, bytes[] calldata payloads) external {
        if (ids.length == 0) revert EmptyBatch();
        if (ids.length != payloads.length) revert LengthMismatch(ids.length, payloads.length);
        for (uint256 i = 0; i < ids.length; i++) {
            _record(ids[i], payloads[i]);
        }
    }

    /// @notice Returns a page of ids starting at offset.
    /// @param offset Zero-based starting index, not a page number.
    /// @return Ids in acceptance order, capped by pageLimit.
    function page(uint256 offset) external view returns (uint256[] memory) {
        return _page(offset, pageLimit);
    }

    /// @notice Returns a page of ids with an explicit limit.
    /// @param offset Zero-based starting index.
    /// @param limit Requested page size bounded by MAX_PAGE_LIMIT.
    /// @return Ids in acceptance order.
    function pageSlice(uint256 offset, uint256 limit) external view returns (uint256[] memory) {
        if (limit == 0 || limit > MAX_PAGE_LIMIT) revert InvalidPageLimit(limit);
        return _page(offset, limit);
    }

    /// @notice Returns the stored entry for id.
    /// @param id Identifier to inspect.
    /// @return The entry including payload, timestamp, writer, and exists flag.
    function entryOf(uint256 id) external view returns (Entry memory) {
        Entry storage entry = _entries[id];
        if (!entry.exists) revert UnknownId(id);
        return entry;
    }

    /// @notice Returns the hash emitted for a stored entry.
    /// @param id Identifier to inspect.
    /// @return The keccak256 hash of the stored payload.
    function dataHashOf(uint256 id) external view returns (bytes32) {
        Entry storage entry = _entries[id];
        if (!entry.exists) revert UnknownId(id);
        return keccak256(entry.data);
    }

    /// @notice Updates the default page size.
    /// @param newLimit New default in the range 1..MAX_PAGE_LIMIT.
    function setPageLimit(uint256 newLimit) external onlyOwner {
        if (newLimit == 0 || newLimit > MAX_PAGE_LIMIT) revert InvalidPageLimit(newLimit);
        uint256 previous = pageLimit;
        pageLimit = newLimit;
        emit PageLimitChanged(previous, newLimit);
    }

    /// @notice Transfers administrative control.
    /// @param newOwner Non-zero address for the next administrator.
    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert ZeroAddress();
        address previous = owner;
        owner = newOwner;
        emit OwnershipTransferred(previous, newOwner);
    }

    function _record(uint256 id, bytes calldata payload) private {
        if (id == 0) revert ZeroId();
        if (payload.length > MAX_DATA_BYTES) revert DataTooLarge(payload.length);
        Entry storage entry = _entries[id];
        if (entry.exists) revert DuplicateId(id);

        entry.data = payload;
        entry.recordedAt = uint64(block.timestamp);
        entry.writer = msg.sender;
        entry.exists = true;
        _ids.push(id);

        emit EntryRecorded(id, msg.sender, keccak256(payload), entry.recordedAt, payload);
    }

    function _page(uint256 offset, uint256 limit) private view returns (uint256[] memory result) {
        uint256 total = _ids.length;
        if (offset >= total) {
            return new uint256[](0);
        }
        uint256 remaining = total - offset;
        uint256 size = remaining < limit ? remaining : limit;
        result = new uint256[](size);
        for (uint256 i = 0; i < size; i++) {
            result[i] = _ids[offset + i];
        }
    }
}
