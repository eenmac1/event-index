# Deployment checklist

- Compile with `solc --bin --abi contracts/EventIndex.sol` using 0.8.20 or newer.
- Confirm the constructor owner is the intended administrator.
- Set `pageLimit` to a value suitable for the expected read volume.
- Verify `MAX_DATA_BYTES` matches the application payload budget.
- Exercise `record`, `recordBatch`, and `page` on a test network.
- Check that off-chain consumers index `EntryRecorded` by `id` and `writer`.
- Record the deployed address and compiler version in the release notes.
