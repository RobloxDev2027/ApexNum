# ApexNum

**Extended-range mathematics for Roblox and Luau.**

![Version](https://img.shields.io/badge/version-5.3.0--rc.1-blue)
![Status](https://img.shields.io/badge/status-release%20candidate-orange)
![Language](https://img.shields.io/badge/language-Luau-00A2FF)
![QA](https://img.shields.io/badge/recorded_assertions-61.1M-blue)

ApexNum is a numerical engine for incremental games, simulators, progression systems and economies that exceed native floating-point range. It combines layered and recursive number representations, hyperoperations, Bowers exploding arrays, exact decimal and rational arithmetic, configurable formatting and versioned serialization.

[Standalone module](ApexNum.luau) · [Latest QA benchmarks](benchmarks/results/v5.3.0-rc.1-summary.md) · [Changelog](CHANGELOG.md)

**Release status:** v5.3.0-rc.1 is a release candidate. Recorded CLI QA is available; actual Studio and live DataStore validation remain pending.

[Historical v4.8.0 benchmark report](benchmarks/results/v4.8.0-summary.md)

## Contents

- [Installation](#installation)
- [Creating numbers](#creating-numbers)
- [Arithmetic and comparisons](#arithmetic-and-comparisons)
- [Formatting](#formatting)
- [Hyperoperations and BEAF](#hyperoperations-and-beaf)
- [Exact and rational arithmetic](#exact-and-rational-arithmetic)
- [Performance-oriented APIs](#performance-oriented-apis)
- [Persistence and binary storage](#persistence-and-binary-storage)
- [Roblox integration](#roblox-integration)
- [Performance verification](#v460-performance-verification)
- [v4.8.0 performance and memory](#v480-performance-and-memory)
- [Precision and limitations](#precision-and-limitations)

## Installation

1. Copy the standalone [ApexNum.luau](ApexNum.luau) into a ModuleScript named ApexNum.
2. Place it in ReplicatedStorage.
3. Require the module from a Script or LocalScript.

```luau
--!strict
--!native
--!optimize 2

local Storage = game:GetService("ReplicatedStorage")
local Apex = require(Storage.ApexNum)

print(Apex.VERSION)
```

All examples below assume Apex has been required as shown above.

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

## Formatting

Display formatting is separate from arithmetic and serialization. Formatting may round or abbreviate a value without changing its stored representation.

### v4.8.0 format hotfix

The hotfix targets compact display formatting, including fractional abbreviated exponents and mantissa preservation for large scientific values. For example, a compact exponent can be displayed as `1.34E8.76B` rather than dropping its fractional digits. The display notation is intentionally lossy; use `toString` for structural output and persistence. The patch does not introduce a new serialization format.

```luau
local Huge = Apex.new("1.34e8760000000")
print(Apex.format(Huge, 2, "standard"))
print(Apex.toString(Huge))
```

Exact display output depends on the selected style and precision. Historical benchmarks below are not fresh hotfix measurements.

```luau
local Value = Apex.new("1.4988e2999")

print(Apex.format(Value, 1, "scientific"))
print(Apex.format(Value, 2, "engineering"))
print(Apex.format(Value, 2, "suffix"))
print(Apex.format(Value, 2, "standard"))
print(Apex.formatHUD(Value, 2, 12))
print(Apex.toString(Value))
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

```luau
local FormatCoins = Apex.compileFormatter({
    Style = "scientific",
    Places = 2,
    MaxChars = 16,
})

print(FormatCoins(Apex.new("1e5000")))
print(Apex.formatWith(1500000, {Style = "suffix", Places = 2}))
```

## Hyperoperations and BEAF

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

### Bowers exploding arrays

See the [v5.3 BEAF syntax and limits](docs/BEAF.md) for nested rows, powers and compressed repetitions.

The BEAF namespace provides explicit parsing, evaluation and symbolic representation. A row such as `{2,3,2}` represents a base-two tower of height three.

```luau
local BEAF = Apex.BEAF
local Row = assert(BEAF.parse("{2,3,2}"))

print(BEAF.toString(Row))
print(BEAF.at(Row, 1)) -- 2

local ExactResult, ExactReason = BEAF.evaluateExact(Row)
if ExactResult then
    print(ExactResult) -- 16
else
    warn(ExactReason)
end

local Value, Reason = BEAF.evaluate(Row)
if Value then
    print(Apex.format(Value))
else
    warn(Reason)
end
```

### Extremely large or symbolic expressions

```luau
local BEAF = Apex.BEAF
local Row = assert(BEAF.parse("{10,100,2}"))
local Resolved = BEAF.resolve(Row)

print(Apex.toString(Resolved))
print(Apex.formatBEAF(Resolved))

local Tower = Apex.tetr(10, 100)
local Converted = BEAF.fromValue(Tower)
if Converted then
    print(BEAF.toString(Converted))
end

print(Apex.getBEAFThreshold())
```

BEAF evaluation is resource-bounded. Unsupported or unresolved expressions may remain symbolic or return nil with a reason. The BEAF threshold controls eligible notation promotion, not a universal conversion of all arithmetic into exact BEAF evaluation.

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

## Persistence and binary storage

Use structural serialization rather than abbreviated display strings when saving progress.

```luau
local Coins = Apex.new("1e5000")
local Saved = Apex.toString(Coins)
local Loaded = Apex.fromString(Saved)

if Apex.isApexNum(Loaded) then
    print(Apex.eq(Coins, Loaded))
end
```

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

### Leaderboards

See the [AL5 protocol and migration guide](docs/AL5.md). Raw rows now use AL5; unranked rows have nil scores and must not be written to an OrderedDataStore.

```luau
local Coins = Apex.new("1e5000")
local Score, Payload = Apex.lbencode(Coins)
local Restored = Apex.lbdecode(Score, Payload)

print(Apex.format(Restored))
```

The numeric score is a lossy ordering aid. Preserve the payload alongside it; do not treat the score alone as the original value.

## Roblox integration

Keep authoritative balances on the server. Format values for the UI separately.

```luau
local Coins = Apex.new("1e1000")
local Cost = Apex.new("5e999")
local Reward = Apex.new("2e1000")

if Apex.gte(Coins, Cost) then
    Coins = Apex.sub(Coins, Cost)
    Coins = Apex.add(Coins, Reward)
end

local Display = Apex.formatHUD(Coins, 2, 12)
print(Display)
```

For diagnostics, use `validate`, `isNaN`, `isInfinity`, `isApproximate`, `rangeInfo`, `getCacheStats` and `selfCheck`. Do not run expensive diagnostic suites in a per-frame loop.

## v5.3.0-rc.1 performance verification

The [latest recorded QA report](benchmarks/results/v5.3.0-rc.1-summary.md) includes 61.1 million successful assertions, AL3 encode/decode time reductions of 45.2%/47.95% against v5.2, and an 8.05% flat-row parsing regression. CLI results are not live Roblox measurements.

## v4.6.0 performance verification

The [recorded benchmark CSV](benchmarks/results/v4.6.0-million.csv) contains 289 workloads with one million recorded stress calls each. Paired timings compare v4.5.0 and v4.6.0 separately from the stress-call counts.

| Operation | v4.5.0 (ns) | v4.6.0 (ns) | Speedup |
| --- | ---: | ---: | ---: |
| BEAF.evaluateExact | 10367.45 | 109.29 | 94.86x |
| BEAF.fromValue | 2250.74 | 99.16 | 22.70x |
| BEAF.evaluate | 4355.83 | 340.53 | 12.79x |
| BEAF.resolve | 4149.23 | 359.75 | 11.53x |
| Rational.add | 8221.47 | 1037.60 | 7.92x |
| Exact.gcd | 3069.73 | 469.74 | 6.54x |
| Fast.format | 587.46 | 99.29 | 5.92x |
| format | 604.87 | 106.38 | 5.69x |
| Exact.mul | 1013.42 | 439.19 | 2.31x |
| mul | 408.51 | 296.04 | 1.38x |

Initial paired classifications: 113 faster, 142 within 10%, and 34 slower. Retests are included in the CSV; promoteMany remained approximately 6.9% slower in its long retest. These are workload-specific recorded measurements, not independent certification, exhaustive correctness tests, or matched competitor benchmarks. Cache state, input size and runtime can affect results.


## v4.8.0 performance and memory

The [full benchmark summary](benchmarks/results/v4.8.0-summary.md) documents the pre-hotfix v4.8.0 source archive. Measurements are historical and have not been rerun against the formatter hotfix or in Roblox Studio.

311 callable names and 10 additional workloads were covered. Normal workloads used 20 batches of 50,000 calls per available version; benchmark/selfCheck used 2,000 calls and benchmarkDetailed used 20. P95 is across batch averages, not individual calls. Debian 13 x86-64, virtual Xeon Platinum 8573C, Luau CLI --codegen. Concurrent screening followed by sequential retests.

| Workload | 4.7.1 median ns | 4.8.0 median ns |
|---|---:|---:|
| fromNumber | 173.24 | 139.05 |
| toNumber | 69.71 | 71.32 |
| Fast.add | 263.27 | 202.41 |
| Fast.sub | 282.24 | 211.62 |
| Fast.mul | 251.02 | 194.38 |
| Fast.div | 254.77 | 199.85 |
| BEAF.evaluate | 291.95 | 225.62 |
| format | 113.58 | 112.32 |
| isApexNum | 30.72 | 40.34 |

Retained heap for one million independent boxes, including holding array: 562499 KiB to 312499 KiB (44.4% reduction). One million distinct symbolic joins: 674911 KiB in both versions. These are CLI heap measurements, not Roblox process memory.

Archived QA reports passing local save sequence, metadata and self-checks, 305 compatibility APIs, AX2 arithmetic, 10,000 stale revisions, 2,000 slice ranges, 80 shared joins, and final 311 calls. Live Studio, DataStore durability, private save migration and fresh performance verification remain pending. Do not treat this report as a release or a guarantee of mathematical correctness.

### Reproducing benchmarks in Studio

Use an isolated test place, require the exact version under test, warm up each workload, and time batches using `os.clock()`. Record the runtime version, hardware, input representation, iteration count, median and tail batch latency. Sample `gcinfo()` outside timed batches and report heap deltas separately from serialized byte counts. Validate outputs independently of timing. Never run million-call benchmarks in a production server.

## Precision and limitations

- The standard engine uses layered binary64 magnitudes and may approximate arithmetic.
- Exact and Rational are separate, resource-bounded engines; they do not make arbitrary hyperoperations digit-exact.
- Fractional hyperoperations follow the implementation's continuous extension.
- Symbolic BEAF expressions are not guaranteed to resolve into ordinary arithmetic values.
- Test serialization migrations, resource limits and production workloads before deployment.
- Benchmark results do not establish superiority over other libraries.

## Distribution and history

The versioned Roblox model linked above is the current v4.8.0 format-hotfix distribution. The standalone [ApexNum.luau](ApexNum.luau) is also available. Older standalone source files and CI scripts may target earlier releases. See the repository commit history for historical documentation and benchmark methodology.
