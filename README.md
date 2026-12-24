# ApexNum

**Extended-range mathematics for Roblox and Luau**

From ordinary game currencies to recursive numerical hierarchies and symbolic hyperoperations.

![Version](https://img.shields.io/badge/version-5.3.0--rc.2-blue)
![Status](https://img.shields.io/badge/status-release%20candidate-orange)
![Language](https://img.shields.io/badge/language-Luau-00A2FF)
![QA](https://img.shields.io/badge/recorded_assertions-10.3M-blue)

ApexNum combines layered and recursive binary64 numbers, hyperoperations, symbolic Bowers exploding arrays (BEAF), bounded exact decimals and rationals, configurable formatting, and versioned serialization for large-number games and progression systems.

**v5.3.0-rc.2 is a release candidate**, not a stable release. The saved QA suite records 10.3 million assertions with zero failures in four main campaigns. Real Roblox Studio and live DataStore validation remain pending.

[Module](ApexNum.luau) · [Roblox model](ApexNum-v5.3.0-rc.2.rbxmx) · [API](docs/API.md) · [BEAF](docs/BEAF.md) · [Serialization](docs/Serialization.md) · [Limb limits](docs/Limits.md) · [QA report](benchmarks/results/v5.3.0-rc.2-summary.md) · [Changelog](CHANGELOG.md)

## Overview

| Engine | Purpose |
|---|---|
| Layered binary64 | Fast extended-range arithmetic |
| Recursive coordinates | Compressed numerical hierarchies |
| BEAF | Symbolic exploding arrays and bounded exact evaluation |
| Exact / Rational | Bounded decimal and rational arithmetic |
| AL3 / AL4 / AL5 | Versioned leaderboard payloads |

**Quick links:** [Getting started](#installation) · [Arithmetic](#numbers-and-arithmetic) · [BEAF](#hyperoperations-and-beaf) · [Limits](#limb-limits-and-uncapped-coordinates) · [Performance](#recorded-performance-and-qa) · [Testing](#expanded-qa-suite)

## Installation

Insert the [Roblox model](ApexNum-v5.3.0-rc.2.rbxmx) into ReplicatedStorage, or copy [ApexNum.luau](ApexNum.luau) into a ModuleScript named `ApexNum`. No runtime dependencies are required.

```luau
--!strict
local A = require(game.ReplicatedStorage.ApexNum)
print(A.VERSION) -- 5.3.0-rc.2
```

## Numbers and arithmetic

Use decimal strings or a mantissa/exponent pair for values outside native number range. Do not pass a native literal such as `1e1000` (it is already infinity).

```luau
local coins = A.new("1e1000")
local reward = A.fromScientific(2, 1000)
local total = A.add(coins, reward)
print(A.format(total, 3, "scientific")) -- 3e1000
print(A.toNumber(A.div(total, coins))) -- approximately 3
print(A.cmp(coins, total)) -- -1
```

```luau
local balance = A.new("1e1000")
local cost = A.new("5e999")
if A.gte(balance, cost) then
    balance = A.sub(balance, cost)
end
print(A.formatHUD(balance, 3, 16))
```

Keep server-side balances authoritative; use display strings only for the UI.

## Formatting

```luau
local value = A.fromString("1.234567e1000")
print(A.format(value, 3, "standard", 80)) -- 1.23e1000
print(A.format(value, 3, "comma", 80)) -- 1.23e1,000
print(A.format(value, 3, "metric", 80)) -- 1.23e1000
print(A.format(value, 3, "extended", 80)) -- 12.3TTrTg
print(A.format("{10,10^10,3}", 3, "beaf", 80)) -- {10,10^10,3}
print(table.concat(A.listFormats(), ", "))
```

Positive explicit precision requests significant digits in modern display styles. Width can shorten a label. `raw` and `exact` preserve structural output and may exceed width. Never use display formatting as a save codec.

## Hyperoperations and BEAF

```luau
local tower = A.tetr(10, 5)
local pentation = A.arrow(10, 3, 3) -- base, up-arrow rank, height
print(A.format(tower))
print(A.formatBEAF(pentation))

local B = A.BEAF
local row = assert(B.parse("{3,{2,3}}"))
print((B.exactTerm(row, 1))) -- 3
print((B.exactTerm(row, 2))) -- 8
print((B.evaluateExact(row))) -- 6561

local power = assert(B.parse("{{2,3}^2^2}"))
print((B.exactTerm(power, 1))) -- 4096
print((B.evaluateExact(assert(B.parse("{(2^3)^2}"))))) -- 64
print((B.evaluateExact(assert(B.parse("{2^(3^2)}"))))) -- 512
```

`exactTerm` addresses a one-based coordinate; `evaluateExact` evaluates the complete row. These APIs return decimal strings plus an optional reason. Parentheses around the call select only its first return value. `BEAF.parse` preserves symbolic structure; `fromString` can reduce it. BEAF comparison is partial: nil with a reason is not equality. See the [grammar, examples and bounds](docs/BEAF.md).

## Exact decimal and rational arithmetic

```luau
local E = A.Exact
print(E.add("0.1", "0.2")) -- 0.3
print(E.mul("12345678901234567890", "2")) -- 24691357802469135780

local R = A.Rational
local sum = R.add(R.new("1/3"), R.new("1/6"))
print(R.toString(sum)) -- 1/2
```

Exact and Rational are separate bounded engines. Regular ApexNum values may approximate arithmetic.

## Leaderboards and save data

| Codec | Writer | Payload |
|---|---|---|
| AL3 | `lbencode(value)` | Ordinary numeric text and checksum |
| AL4 | `lbencodeCompact(value)` | Printable binary with checksum |
| AL5 | `lbencodeRow(row, revision)` | Canonical BEAF row, revision, score or U, checksum |

```luau
local value = A.new("1.5e8194723663")
local score3, payload3 = A.lbencode(value)
local score4, payload4 = A.lbencodeCompact(value)
assert(A.structuralEq(value, assert(A.lbtrydecode(score3, payload3))))
assert(A.structuralEq(value, assert(A.lbtrydecode(score4, payload4))))
print(#payload3, #payload4)

local row = assert(A.BEAF.parse("{10,10^(10^10),3}"))
local score, payload, status = A.lbencodeRow(row, 7)
local restored, reason, revision = A.lbdecodeRow(score, payload, 7)
assert(restored, reason)
assert(revision == 7 and A.structuralEq(row, restored))
print(score or status, A.formatBEAF(restored))
```

The score is an ordering projection, not lossless storage. Always save the complete payload with it; valid unranked rows have nil scores. Keep numeric and row leaderboards separate. Three of the 15 QA rows share the upper-interval score `9007199254740990`; their exact relative order may be indeterminate. **Deploy rc.2 readers before writers** because rc.2 can write short AL4 runs, new grouped AL5 syntax and new projections. See [AL3/AL4/AL5 and migration](docs/Serialization.md) and [AL5 ordering](docs/AL5.md).

## Limb limits and uncapped coordinates

Default policy: 1,024 logical entries. `setCoordLimbLimit(nil)` removes the configurable policy, not the hard compressed limit of 3,000,000,000,000,000 logical entries.

```luau
local previous = A.getCoordLimbLimit()
local ok, reason = pcall(function()
    assert(A.setCoordLimbLimit(nil))
    local depth = A.MAX_COMPRESSED_LIMBS
    local coord = assert(A.repeatedCoord(100, depth))
    local value = A.fromRecursiveLayer(coord, 100)
    local score, payload = A.lbencodeCompact(value)
    assert(A.structuralEq(value, assert(A.lbtrydecode(score, payload))))
    print(#coord, #payload) -- 3000000000000000, 30
    assert(A.repeatedCoord(100, depth + 1) == nil)
end)
assert(A.setCoordLimbLimit(previous))
assert(ok, tostring(reason))
```

Use compressed runs rather than allocating dense tables; never expand a huge logical coordinate. The maximum repeated fixture used 59 AL3 bytes and 30 AL4 bytes. The 16-limb AL4 fixture fell from 40 bytes in rc.1 to 21 bytes in rc.2. [All limits and measured sizes](docs/Limits.md).

## Recorded performance and QA

Linux x86-64 Luau CLI, -O2 and native code generation; eight fresh processes per version, 31 measured batches of 1,024 calls per process. Median ns/op for the tested workloads:

| Workload | rc.1 | rc.2 | Time change |
|---|---:|---:|---:|
| BEAF.toString | 451.0 | 71.0 | -84.3% |
| BEAF exact evaluation | 643.5 | 183.5 | -71.5% |
| BEAF.compare | 1797.5 | 507.5 | -71.8% |
| AL5 write | 2801.5 | 1270.0 | -54.7% |
| AL5 read | 6414.0 | 4984.0 | -22.3% |
| AL5 repeat (cached) | 2459.0 | 139.5 | -94.3% |
| AL4 write | 1473.0 | 1010.5 | -31.4% |
| AL4 depth 16 | 7418.0 | 5122.0 | -31.0% |
| fromNumber | 76.0 | 89.0 | +17.1% |
| mul | 97.0 | 108.0 | +11.3% |
| BEAF.parse | 2643.5 | 2706.5 | +2.4% |

- 10,300,000 assertions; zero failures across four main campaigns.
- 86/86 reconstructed Studio test groups passed in CLI; 2,828 bounded expressions checked against a Python integer oracle.
- 15/15 sampled AL5 rows ranked (three saturated); 362 strict increases, 270 score ties and no inversions in the ordering sweep.
- Whole-module old solver passes; the default solver exceeds its whole-file analysis budget.
- Real Studio, live DataStores, general multidimensional BEAF, universal exact evaluation and total symbolic ordering are not verified.

[Complete QA report](benchmarks/results/v5.3.0-rc.2-summary.md) · [Benchmark TSV](benchmarks/results/v5.3.0-rc.2-bench.tsv) · [Raw timings](benchmarks/results/v5.3.0-rc.2-bench-raw.tsv) · [Reproducible QA archive](qa/ApexNum-v5.3.0-rc.2-QA.zip)

Extract the QA archive and follow its README to rerun on matching Luau CLI executables. Its Studio scripts are intended for isolated test places. Historical reports: [v5.3.0-rc.1](benchmarks/results/v5.3.0-rc.1-summary.md), [v4.8.0](benchmarks/results/v4.8.0-summary.md), [v4.6.0](benchmarks/results/v4.6.0-million.csv). These results describe recorded workloads, not guaranteed production performance or comparisons with other libraries.

## Expanded QA suite

The [expanded deterministic harness](qa/FullQA.luau) targets 50 million checks. **It has not yet been executed or runtime-validated.** Its counts are planned checks, not passing results.

| Campaign | Checks |
|---|---:|
| BEAF | 8,000,000 |
| Arithmetic | 12,000,000 |
| Exact precision | 8,000,000 |
| Coordinate representation | 5,000,000 |
| Serialization | 5,000,000 |
| Comparison | 5,000,000 |
| Malformed syntax | 4,000,000 |
| String round trips | 3,000,000 |
| **Total** | **50,000,000** |

From the repository root, using a native-enabled Luau CLI:

```sh
luau --codegen -O2 qa/FullQA.luau > full-results.txt
```

Failures include the campaign, iteration and reproducible seed. Run the original QA archive separately for deep BEAF limits, independent integer-oracle checks, speed and heap measurements. The expanded harness samples bounded inputs and is not a proof of universal mathematical correctness. Review any failing test against the documented API before classifying it as an engine defect.
