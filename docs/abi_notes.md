# Event and pagination notes

## Event shape

`EntryRecorded` carries the numeric id, writer, payload hash, timestamp, and raw payload. The first three fields are indexed so off-chain consumers can filter by id or writer.

The raw payload is included for auditability but is not needed to reconstruct the id order. Use `keccak256(payload)` when only the digest matters.

## Page semantics

`page(offset)` treats `offset` as a zero-based starting index. It is not a page number. An offset at or past `count()` returns an empty array.

The default page size is stored in `pageLimit`. Owners can change it within `1..MAX_PAGE_LIMIT`. `pageSlice(offset, limit)` provides an explicit limit for read-only tooling.

## Ordering

Ids are appended in acceptance order. Duplicate ids revert with `DuplicateId`, so the page view never contains the same id twice.

## Gas notes

`recordBatch` amortizes transaction overhead across several writes. It still performs the same per-entry checks as `record`.
