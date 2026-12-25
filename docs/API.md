# ApexNum API guide — v5.5.0-rc.1

All examples assume `local Apex = require(game.ReplicatedStorage.ApexNum)`. The standard numerical engine represents magnitudes using layered binary64; symbolic rows and the Exact/Rational namespaces have different contracts.

## Creating numbers

| Input | Example | Result type |
| --- | --- | --- |
| Native number | `Apex.fromNumber(1500)` | Value |
| Decimal string | `Apex.new("1500.25")` | Value |
| Scientific string | `Apex.new("1.4988e2999")` | Value |
| Mantissa and exponent | `Apex.fromScientific(1.4988, 2999)` | Value |
| Existing ApexNum | `Apex.clone(Value)` | Value |
| BEAF expression | `Apex.fromString("{10,100,2}")` | Value, Row or NestedHyper |
| Exact decimal | `Apex.Exact.new("0.1234567890123456789")` | string |

### Native numbers and scientific notation

```luau
local A = Apex.fromNumber(1500)
local B = Apex.new("1e1000")
local C = Apex.fromScientific(1.4988, 2999)
local D = Apex.new(1.4988, 2999)
local E = Apex.clone(C)

print(Apex.eq(C, D))
print(Apex.toString(E))
```

Use strings or separate mantissa/exponent arguments for values beyond native range. Writing a native literal such as `1e1000` loses the intended finite value before ApexNum receives it.

### Parsing and inspecting values

```luau
local Parsed = Apex.fromString("1.25e5000")

if Apex.isApexNum(Parsed) then
    print(Apex.toString(Parsed))
    print(Apex.isApproximate(Parsed))
    print(Apex.inspect(Parsed))
end
```

The general parser can also return a symbolic BEAF row or nested hyperoperation. Do not assume every parsed expression is an ordinary Value.

## Arithmetic and comparisons

Standard arithmetic accepts native numbers, ordinary numeric strings and ApexNum values. Results are ApexNum values.

```luau
local A = Apex.new("1e1000")
local B = Apex.new("2e1000")

local Sum = Apex.add(A, B)
local Difference = Apex.sub(B, A)
local Product = Apex.mul(A, B)
local Quotient = Apex.div(B, A)
local Power = Apex.pow(A, 2)
local Root = Apex.sqrt(Power)

print(Apex.format(Sum))
print(Apex.toNumber(Quotient))
print(Apex.gt(B, A))
print(Apex.cmp(A, B)) -- -1
```

Use `eq`, `lt`, `lte`, `gt`, `gte` and `cmp` instead of comparing the underlying tables. Convert with `toNumber` only when the result fits native range.

## Exact and rational arithmetic

Use the separate Exact engine when decimal digits must be preserved.

```luau
local Exact = Apex.Exact

print(Exact.add("0.1", "0.2")) -- 0.3
print(Exact.sub(Exact.add("1e1000", 1), "1e1000")) -- 1
print(Exact.mul("12345678901234567890", "2"))
print(Exact.factorial(20))
print(Exact.gcd("120", "84")) -- 12

local Rounded, IsExact = Exact.divRounded("1", "3", 30, "halfEven")
print(Rounded, IsExact)
```

Exact results are strings, not layered ApexNum values. Use decimal strings rather than already-rounded native floats. Nonterminating divisions require a rounding policy.

```luau
local Rational = Apex.Rational
local A = Rational.new("1/3")
local B = Rational.new("1/6")
local Result = Rational.add(A, B)

print(Rational.toString(Result)) -- 1/2
print(Rational.toDecimal(Result, 20))
```

## Performance-oriented APIs

Fast operations accept trusted ApexNum values. Mutable operations modify their target; never mutate shared constants or frozen values.

```luau
local Fast = Apex.Fast
local Coins = Apex.new(1000)
local Reward = Apex.new(25)

Coins = Fast.add(Coins, Reward)
Fast.addNumberEq(Coins, 50)
Fast.mulNumberEq(Coins, 2)

print(Fast.format(Coins))
```

Batch operations apply a common operand to multiple values.

```luau
local Values = {Apex.new(100), Apex.new(200), Apex.new("1e1000")}
local Updated = Apex.batchMul(Values, 2)

for _, Value in Updated do
    print(Apex.format(Value))
end
```

## Formatting

```luau
local Value = Apex.new("1.234567e1000")
print(Apex.format(Value, 3, "scientific", 80))
print(Apex.format(Value, 3, "comma", 80)) -- 1.23e1,000
local FormatCoins = Apex.compileFormatter({Style = "scientific", Places = 3, MaxChars = 16})
print(FormatCoins(Value))
```

| Style | Intended use |
| --- | --- |
| standard, suffix, compact | Currency and progression displays |
| scientific, engineering, exponent | Large numerical magnitudes |
| alphabetic, metric, extended, hybrid, words | Alternative display conventions |
| hud | Space-constrained interfaces |
| beaf, depth, layer, hyper, limb | Advanced hierarchy representations |
| comma | Grouped decimal display |
| raw, exact | Structural string output; not a conversion to the Exact engine |

### Hyperoperations

```luau
local Tower = Apex.tetr(10, 5)
local Pentation = Apex.pent(10, 3)
local Hexation = Apex.hex(10, 3)
local Arrows = Apex.arrow(10, 4, 3)

print(Apex.format(Tower))
print(Apex.format(Pentation, 2, "hyper"))
print(Apex.toString(Hexation))
print(Apex.formatBEAF(Arrows))
```

The arrow argument order is base, rank, height. Rank 1 denotes exponentiation, rank 2 tetration, rank 3 pentation and rank 4 hexation.

## BEAF

See [BEAF grammar, APIs and exact examples](BEAF.md) for `parse`, `term`, `at`, `exactTerm`, `evaluateExact`, `evaluate`, `evaluateApprox`, `resolve`, `compare`, `toString` and `format`. Compare can return nil when unresolved; structural equality is separate. Use `formatBEAF` for complete structural row text.

## Leaderboard API

| Function | Return / purpose |
|---|---|
| lbencode(value) | score, AL3 payload (AL5 for row inputs) |
| lbencodeCompact(value) | score, AL4 payload (AL5 for row inputs) |
| lbencodeRow(row, revision?) | optional score, AL5 payload, optional status |
| lbdecodeRow(score, payload, expectedRevision?) | optional row, optional reason, optional revision |
| lbtrydecode(score, payload) | optional decoded value or row, optional reason |
| lbdecode(score, payload) | decoded result or legacy NaN sentinel |
| lbvalidate(score, payload) | validity, optional reason |
| lbvalidateScore(score) | boolean for finite safe-integer score |
| lbscore(value) | projected score, possibly nil for rows |
| lbinfo(value) | projection information; includes Saturated for relevant rows |
| lbencodeMax(oldScore, oldPayload, candidate, compact?) | score, payload, changed, optional reason |
| lbpack(value, compact?) / lbunpack(packet) | combined packet / decoded value |

See [serialization](Serialization.md), [AL5](AL5.md), and [limb limits](Limits.md). Never interpret score equality as value equality.

## Coordinate policy and inspection

| Function or constant | Purpose |
|---|---|
| getCoordLimbLimit() | Current configurable limit or nil |
| setCoordLimbLimit(limit?) | Set shared policy; nil removes it |
| repeatedCoord(limb, depth) | Create a compressed repeated coordinate or nil |
| fromRecursiveLayer(coord, magnitude?, sign?) | Create a recursive layered numerical value |
| DEFAULT_COORD_LIMB_LIMIT | Default logical limit: 1,024 |
| MAX_COMPRESSED_LIMBS | Hard compressed logical cap: 3,000,000,000,000,000 |
| structuralEq(a,b) | Representation/structure equality |
| validate, isNaN, isInfinity, isFinite, isApproximate | Diagnostics |
| rangeInfo, getCacheStats, selfCheck, getReleaseInfo | Inspection and diagnostics |

### Binary and compact buffers

```luau
local Value = Apex.new("1e1000")
local Packed = assert(Apex.Binary.pack(Value))
local Restored = assert(Apex.Binary.unpack(Packed))

print(buffer.len(Packed))
print(Apex.eq(Value, Restored))

local Compact = Apex.Compact
local A = assert(Compact.new(1000))
local B = assert(Compact.new(25))
local C = assert(Compact.add(A, B))

print(Apex.format(assert(Compact.unpack(C))))
```

Compact storage supports only compatible representations. Binary packing can also reject unsupported inputs. Validate data before use.

## Compatibility

rc.3 is a release candidate. Preserve complete save payloads and deploy readers before writers. See [verification](../benchmarks/results/v5.5.0-rc.1-summary.md) for measured behavior and remaining limits.

## Aggregate reliability

RC.3 product preserves independent factors by cancelling pairs of exactly matching represented positive magnitudes with opposite reciprocal orientation before combining unmatched factors. Product also recovers from temporary native overflow or underflow using scaled binary mantissas where the final native result is representable. Approximation flags are retained. This is not arbitrary-precision multiplication of unrelated layered operands.

## New display styles and options

`unicode` prints Unicode superscript scientific notation; `compactExponent` compacts large exponents using suffixes. Both are display-only and fall back to bounded scientific output when space is insufficient. `formatWith` and `compileFormatter` accept optional `Locale` (en-US, de-DE, fr-FR) and `ShowPlus`. Raw, exact and BEAF serialization are never localized. Style names are case-insensitive.
