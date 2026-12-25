# AL5 leaderboard protocol — v5.5.0-rc.1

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

For AL5 maxima use lbencodeMax(oldScore,oldPayload,newRow). It uses proven comparisons, increments revision on a win and retains previous bytes on non-improvement. An indeterminate comparison declines the update; check the fourth return. Check the fourth return for failures. Keep numeric and AL5 streams separate; encodeMax and updateMax remain numeric only.

## Deployment

1. Deploy current readers everywhere before enabling current writers. Use separate migration keys and preserve old packets until validation succeeds.
2. Keep regular DataStore authoritative. In UpdateAsync read the latest record, check revision and compute the next candidate; store score and payload together. Cancel invalid or unchanged updates. Do not issue another store request inside the callback.
3. Publish integer scores only after committing the authoritative record. Retry and reconcile failed index writes. Max-only index updates can prevent stale writes from lowering monotonic maxima; resets and unranked transitions require explicit reconciliation. Stores do not share a transaction.
4. Read the full tied score group across pages before comparing exact payloads and using a stable player key for true ties. A single page cannot certify exact top players at a tied cutoff.

Live OrderedDataStore and cross-server reconciliation remain unverified. See [Roblox OrderedDataStore](https://create.roblox.com/docs/reference/engine/classes/OrderedDataStore).

## How AL5 ordering works

Exact positive integers use the existing numerical projection. Some distinct integers share a score. The secondary comparison checks decimal digits. Larger supported base-ten expressions use a bounded rank and height key. At rank r, write H_r(h) for 10 with r up-arrows followed by h. H_r(2) reduces to H_(r−1)(10) for r above 1. At r at least 2 the maximum admitted height is 10↑↑3. It is below H_r(10), so H_r(height) is below H_(r+1)(3). This separates the admitted rank intervals. Positive decimal powers up to 10^(10^10) use the same boundary. Oversized key coordinates saturate at the safe integer limit in the score and retain their certified digits or exponent for comparison.

For base 10 with prime at least 3, four or more active fields and all coordinates certified in the safe range, the projection uses one upper interval. Under the linear recurrence, with prime 2 the last higher pilot reduces to at least H_10(10). With prime at least 3, the final reduction of a higher pilot places a copilot of at least that size in the rank position. This exceeds the admitted three-field rank range. The separate small case {10,2,1,2} reduces to {10,10,10}.

The upper interval has score 9007199254740990. Check A.lbinfo(row).Saturated. This interval supplies no relative ordering within it. Different upper rows can return nil and indeterminate from B.compare. Other unresolved rows can still return nil and unranked from lbencode. Never substitute zero, expression length or a textual sort. No complete comparison theorem for arbitrary BEAF expressions is claimed.

The linear notation reference is [Jonathan Bowers, Array Notation](https://polytope.net/hedrondude/array.htm). The grouped grammar, work limits and score projections are specific to ApexNum.

## rc.2 migration

New grouped expressions and newly ranked rows may be rejected by rc.1. Old U packets remain decodable with nil score even when re-encoding produces a numeric projection. Re-encode only as an explicit migration after verifying structure. See [serialization](Serialization.md) and [QA verification](../benchmarks/results/v5.5.0-rc.1-summary.md).

Canonical output now switches to compact short-run spelling only when the expanded spelling would exceed the parser byte budget. Deploy current readers before writing these very large rows. Existing readable canonical payloads retain their spelling and score.
