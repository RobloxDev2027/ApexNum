# BEAF — v5.3.0-rc.1

ApexNum supports flat comma-separated positive integer rows, nested rows, right-associated powers and compressed repetitions. Nested syntax and powers are ApexNum extensions, not general multidimensional Bowers notation.

```luau
local A = require(game.ReplicatedStorage.ApexNum)
local B = A.BEAF
local row = assert(B.parse("{3,{2,3}}"))
print(B.toString(row), B.evaluateExact(row)) -- {3,{2,3}} and 6561
local chain = assert(B.parse("{1,2,3,4,5,6,7,8,9,10}"))
local power = assert(B.parse("{{2,3}^2^2}"))
print(B.exactTerm(power, 1)) -- 4096
```

Use BEAF.parse to preserve structure; fromString may reduce a row to an ordinary value. A single coordinate denotes itself, two denote exponentiation, and three use the last coordinate as the up-arrow rank. Longer arrays retain limited linear reduction. A term may have an optional *count repetition suffix. Zero, negative literals, leading zeros and empty fields are rejected. Use compact syntax without whitespace.

| API | Meaning |
|---|---|
| BEAF.at(row,i) | Safe positive integer or nil |
| BEAF.term(row,i) | Coordinate spelling |
| BEAF.exactTerm(row,i) | Certified decimal text on supported terms or nil and reason |
| BEAF.evaluateExact(row) | Certified integer text on supported reductions |
| BEAF.resolve(row) | Numeric reduction when available, otherwise row |
| BEAF.compare(a,b) | Partial mathematical comparison; nil and reason when unresolved |

Structural equality compares stored fields and spellings. Never interpret an unresolved comparison as equality. Symbolic results do not guarantee downstream arithmetic.

Default logical length is 1,024. A.setCoordLimbLimit(nil) removes the policy cap globally; restore it after testing. Hard limits: 3 quadrillion logical entries, 65,536 outer runs, 1 MiB input, 8,192 simultaneously open rows, 262,144 extended-parser atoms, 10,000 digits per integer. Exact powers and products are work-bounded. Wire decoders enforce physical limits independently of live row policy.

See [AL5 leaderboard protocol](AL5.md) and [verification](../benchmarks/results/v5.3.0-rc.1-summary.md).
