# ApexNum

**Extended-range mathematics for Roblox and Luau**

From ordinary game currencies to recursive numerical hierarchies and symbolic hyperoperations.

![Version](https://img.shields.io/badge/version-5.5.0--rc.1-blue)
![Status](https://img.shields.io/badge/status-release%20candidate-orange)
![Language](https://img.shields.io/badge/language-Luau-00A2FF)
![QA](https://img.shields.io/badge/recorded_assertions-64.99M-blue)

ApexNum combines layered and recursive binary64 numbers, hyperoperations, symbolic Bowers exploding arrays (BEAF), bounded exact decimals and rationals, configurable formatting, and versioned serialization for large-number games and progression systems.

**v5.5.0-rc.1 is a release candidate.** The numerical engine has been rebuilt into 33 independently typed components, with a lexically linked standalone build and optional modular Roblox model. The new release improves BEAF coordinate proofs, aggregate numerical precision, display styles, and source maintainability. **64,992,157 counted assertions passed, with zero failures.** Real Roblox Studio and live DataStore validation remain pending.

[Module](ApexNum.luau) · [Roblox model](ApexNum-v5.5.0-rc.1.rbxmx) · [Modular model](ApexNum-v5.5.0-rc.1-Modular.rbxmx) · [API](docs/API.md) · [BEAF](docs/BEAF.md) · [Serialization](docs/Serialization.md) · [Limb limits](docs/Limits.md) · [QA report](benchmarks/results/v5.5.0-rc.1-summary.md) · [Source layout](docs/Source.md) · [Changelog](CHANGELOG.md)

## Upcoming v5.7.0-rc.3 build

The latest locally tested release candidate is v5.7.0-rc.3. The repository installation links below still refer to v5.5.0-rc.1 until the new source and models are uploaded.

| Limit or QA workload | Recorded result |
|---|---:|
| Native deterministic assertions | 50,000,000 passed |
| Expanded ApexNum probes | 211/211 |
| Standalone extreme-limit cases | 138/140 |
| Default coordinate policy | 1,024 limbs |
| Dense coordinate tested | 1,000,000 limbs |
| Compressed coordinate hard cap | 3,000,000,000,000,000 limbs |
| Combined Layer / Rank / Count | 9,000,000,000,000,000 limbs |
| Physical BEAF runs, nesting and caret depth | 65,536 each |

The two outstanding extreme-limit failures are direct numeric arrow ranks of 2^53 and the largest finite binary64 value. Exact symbolic construction can retain these ranks without claiming full numerical evaluation. The numeric-only constructor is not a general symbolic parser; use BEAF.parse for symbolic rows. Uncapped mode removes the configurable coordinate policy, not physical or wire-format limits. Live DataStore validation remains pending.

## Overview

| Engine | Purpose |
|---|---|
| Layered binary64 | Fast extended-range arithmetic |
| Recursive coordinates | Compressed numerical hierarchies |
| BEAF | Symbolic exploding arrays and bounded exact evaluation |
| Exact / Rational | Bounded decimal and rational arithmetic |
| AL3 / AL4 / AL5 | Versioned leaderboard payloads |

**Quick links:** [Getting started](#installation) · [Arithmetic](#numbers-and-arithmetic) · [BEAF](#hyperoperations-and-beaf) · [Limits](#limb-limits-and-uncapped-coordinates) · [Performance](#performance-and-verification) · [Testing](#reproduce)

## Installation

Insert the [Roblox model](ApexNum-v5.5.0-rc.1.rbxmx) into ReplicatedStorage, or copy [ApexNum.luau](ApexNum.luau) into a ModuleScript named `ApexNum`. No runtime dependencies are required. The optional modular model contains the same independently typed engine components as child ModuleScripts; prefer the standalone for the lowest runtime overhead.

```luau
--!strict
local A = require(game.ReplicatedStorage.ApexNum)
print(A.VERSION) -- 5.5.0-rc.1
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

### Reciprocal products

Use the aggregate product API when exactly reciprocal promoted terms cancel.

```luau
local tower = A.tetr(10, 6)
local result = A.product({tower, 2, A.recip(tower)})
print(A.toNumber(result)) -- 2
```

This preserves the independent factor without expanding the tower.

## Formatting

```luau
local value = A.fromString("1.234567e1000")
print(A.format(value, 3, "standard", 80)) -- 1.23e1000
print(A.format(value, 3, "comma", 80)) -- 1.23e1,000
print(A.format(value, 3, "metric", 80)) -- 1.23e1000
print(A.format(value, 3, "extended", 80)) -- 12.3TTrTg
print(A.format("{10,10^10,3}", 3, "beaf", 80)) -- {10,10^10,3}
print(A.format("1.234e12345", 4, "unicode", 80)) -- 1.234 × 10¹²³⁴⁵
print(A.format("1.234e12345", 4, "compactExponent", 80)) -- 1.234e12.35K

local display = A.compileFormatter({
    Style = "scientific", SignificantDigits = 4, Locale = "de-DE",
    ShowPlus = true, Lowercase = true, MaxChars = 80,
})
print(display("1.234e12345")) -- +1,234e12345
print(table.concat(A.listFormats(), ", ")) -- 22 display styles
```

Positive explicit precision requests significant digits in modern display styles. Width can shorten a label. Unicode and compact-exponent styles default to 32 and 16 bytes respectively; explicit width is respected. Raw, exact and BEAF row spelling is never localized. `raw` and `exact` preserve structural output and may exceed width. Never use display formatting as a save codec.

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

local first = assert(B.parse("{2,100,2}"))
local second = assert(B.parse("{2,101,2}"))
print((B.compare(first, second))) -- -1

local large = assert(B.parse("{3,9007199254740992,2}"))
local larger = assert(B.parse("{3,9007199254740993,2}"))
print((B.compare(large, larger))) -- -1 (without rounding either coordinate)

local symbolic = assert(B.parse("{10^10000}"))
local projected, reason = B.evaluateApprox(symbolic)
assert(projected, reason)
print(A.isApproximate(projected)) -- true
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

The score is an ordering projection, not lossless storage. Always save the complete payload with it; valid unranked rows have nil scores. Keep numeric and row leaderboards separate. The upper-interval score `9007199254740990` can represent many distinct values; their exact relative order may be indeterminate. **Deploy current readers before writers** before emitting the newly supported large compact AL5 packets. See [AL3/AL4/AL5 and migration](docs/Serialization.md) and [AL5 ordering](docs/AL5.md).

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

Use compressed runs rather than allocating dense tables; never expand a huge logical coordinate. The maximum repeated fixture used 59 AL3 bytes and 30 AL4 bytes. The 16-limb AL4 fixture uses 21 bytes. [All limits and measured sizes](docs/Limits.md).


## Source development

The 33 typed engine components in `engine/` generate a lexically linked standalone ModuleScript. The dependency manifest records each component’s precise kernel interface and ownership. The standalone requires no other modules.

```sh
python3 tools/build.py
python3 tools/build.py --check
python3 tools/build_models.py
luau-analyze engine/Main.luau
```

See the [source guide](docs/Source.md) for the section responsibilities.

## Performance and verification

Current v5.5.0-rc.1 standalone native CLI medians (Linux x86-64, seven alternating batches per implementation):

| Workload | Time |
|---|---:|
| number | 165 ns/call |
| add | 135 ns/call |
| multiply | 198 ns/call |
| divide | 305 ns/call |
| native product | 333 ns/call |
| batch multiply 16 | 3,884 ns/call |
| scientific | 823 ns/call |
| compiled scientific | 781 ns/call |
| native HUD | 539 ns/call |
| BEAF flat cold | 2,473 ns/call |
| BEAF grouped cold | 5,973 ns/call |
| BEAF certified tower | 690 ns/call |
| BEAF new proof | 790 ns/call |
| AL4 write | 3,828 ns/call |
| AL4 read | 3,293 ns/call |

The standalone is the optimized runtime build. The optional modular model prioritizes maintainability and strict component analysis. A new proof on large BEAF coordinates completes a comparison that previously returned indeterminate; timings are not equivalent work. Timing samples are not guaranteed Roblox Studio performance.

| QA | Result |
|---|---:|
| Expanded deterministic campaign | 50,000,000 / 50,000,000 |
| Original randomized campaigns | 10,300,000 / 10,300,000 |
| Inherited product / save integrity regression | 1,166,269 / 1,166,269 |
| Inherited BEAF and Compact/batch checks | 774,017 / 774,017 |
| PrecisionCore, numerical and million-case campaigns | 1,490,924 / 1,490,924 |
| New focused correctness checks | 30 / 30 |
| Standalone/modular/previous-version architecture parity | 670,417 / 670,417 |
| New mathematical, BEAF and formatting stress | 590,500 / 590,500 |
| Total counted assertions | **64,992,157 passed; 0 failed** |
| Independent BEAF integer oracle | 2,828 expressions passed |
| Reconstructed Studio groups / formatting calls | 86 groups / 110 calls passed |
| Modular old + stock new strict analysis | Passed without diagnostics |
| Standalone old strict analysis and native compile | Passed |
| Standalone stock new whole-file solver | Complexity limit remains |
| Roblox Studio / live DataStores | Pending |

[Full verification report](benchmarks/results/v5.5.0-rc.1-summary.md) · [Benchmark TSV](benchmarks/results/v5.5.0-rc.1-bench.tsv) · [QA archive](qa/ApexNum-v5.5.0-rc.1-QA.zip)

### Reproduce

Extract the QA archive, install a matching native-enabled Luau CLI, and run the included run-55.sh. The expanded campaign can also be run directly from this repository:

```sh
luau --codegen -O2 qa/FullQA.luau
```

Tests sample documented bounded domains; passing them does not establish universal exact symbolic evaluation or total BEAF ordering.
