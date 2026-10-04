# event-index

Append-only Solidity registry for indexed events. Each accepted id is written once, emitted with a hashed payload, and exposed through offset pagination.

The contract is self-contained and targets solc 0.8.20 or newer.

```sh
solc --bin --abi contracts/EventIndex.sol
```

`page(offset)` returns at most `pageLimit` ids. `recordBatch` applies the same checks as `record`.

MIT licensed.
