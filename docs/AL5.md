# AL5 leaderboard protocol — v5.3.0-rc.1

Ordinary numeric values write AL3 or AL4 via lbencodeCompact. Readers retain AL2/AL3/AL4 compatibility. Raw brace strings and parsed rows passed to either encoder now write AL5, even when reducible. The old explicit lbencode(value, kind) is an unranked typed Save wrapper with a placeholder zero; never submit that placeholder to an ordered store.

```luau
local A = require(game.ReplicatedStorage.ApexNum)
local row = assert(A.BEAF.parse("{3,{2,3}}"))
local score, payload, status = A.lbencodeRow(row, 1)
local restored, reason, revision = A.lbdecodeRow(score, payload, 1)
assert(restored, reason)
assert(A.structuralEq(row, restored))
print(score, status, revision)
```

AL5 stores a positive safe-integer revision, projected score or U, checksum and canonical row. lbdecodeRow accepts an optional expected revision. lbtrydecode returns nil and an error on invalid input; lbdecode retains the legacy NaN sentinel. Checksums detect accidental damage, not malicious tampering.

Valid unranked AL5 packets have nil score. Store their payload in a regular DataStore, decode with nil score and skip ordered writes. Never substitute zero. lbvalidate checks packet validity; lbvalidateScore checks score suitability. Exact integer projections can collide; score-only lossless decoding is impossible. Scores are conservatively bounded to ±9,007,199,254,740,991.

For ranked AL5 maxima use lbencodeMax(oldScore,oldPayload,newRow). It compares exact row values, increments revision on a winning score tie and retains previous bytes on non-improvement. Check the fourth return for failures. Keep numeric and AL5 streams separate; encodeMax and updateMax remain numeric only.

## Deployment

1. Deploy readers everywhere before enabling AL5 writers. Use separate migration keys and preserve old packets until validation succeeds.
2. Keep regular DataStore authoritative. In UpdateAsync read the latest record, check revision and compute the next candidate; store score and payload together. Cancel invalid or unchanged updates. Do not issue another store request inside the callback.
3. Publish integer scores only after committing the authoritative record. Retry and reconcile failed index writes. Max-only index updates can prevent stale writes from lowering monotonic maxima; resets and unranked transitions require explicit reconciliation. Stores do not share a transaction.
4. Read the full tied score group across pages before comparing exact payloads and using a stable player key for true ties. A single page cannot certify exact top players at a tied cutoff.

Live OrderedDataStore and cross-server reconciliation remain unverified. See [Roblox OrderedDataStore](https://create.roblox.com/docs/reference/engine/classes/OrderedDataStore).
