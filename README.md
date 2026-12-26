# ApexNum

**Unified Adaptive Numerical Architecture**

Large-number arithmetic, recursive hierarchies, and symbolic computation for Roblox and Luau.

![Version](https://img.shields.io/badge/version-5.7.0--rc.3-2563eb)
![Language](https://img.shields.io/badge/language-Luau-00a2ff)
![Status](https://img.shields.io/badge/status-release%20candidate-orange)

[Source](ApexNum.luau) · [Benchmarks](benchmarks/Speed.server.luau) · [Numerical limits](#limits-and-resource-policies) · [API reference](#api-reference)

## Overview

ApexNum provides multiple numerical domains within one module, allowing applications to choose between efficient approximate arithmetic, exact calculations, and symbolic representations of exceptionally large finite expressions.

| Domain | Intended use |
| --- | --- |
| Layered binary64 | Incremental games, currencies and large-magnitude calculations |
| Recursive coordinates | Deep exponential and hyperoperation hierarchies |
| Exact decimal and rational | Calculations where individual digits must be preserved |
| BEAF | Structured exploding-array expressions |
| Adaptive graphs | Symbolic computation when direct evaluation is impractical |
| Ordinal indices | Indexing supported fast-growing hierarchies |
| Persistence | Binary records, revisioned saves and leaderboard ranking |

Magnitude, precision and computational complexity are independent properties. ApexNum does not promise exact evaluation of every representable expression.

## Contents

- [Installation](#installation)
- [Construction and arithmetic](#construction-and-arithmetic)
- [Hyperoperations and recursive coordinates](#hyperoperations-and-recursive-coordinates)
- [BEAF](#beaf)
- [Exact and adaptive arithmetic](#exact-and-adaptive-arithmetic)
- [Formatting](#formatting)
- [Reusable values and batch operations](#reusable-values-and-batch-operations)
- [Roblox integration](#roblox-integration)
- [Serialization and leaderboards](#serialization-and-leaderboards)
- [Limits and resource policies](#limits-and-resource-policies)
- [Diagnostics and validation](#diagnostics-and-validation)
- [Benchmarks](#benchmarks)
- [API reference](#api-reference)

## Installation

Copy [ApexNum.luau](ApexNum.luau) into a ModuleScript named ApexNum in ReplicatedStorage.

```luau
local A = require(game:GetService("ReplicatedStorage").ApexNum)
print(A.VERSION)
```

## Construction and arithmetic

```luau
local x = A.fromString("1e1000")
local y = A.fromNumber(10)
local z = A.fromScientific(1, 1000)
print(A.format(A.add(x, y)))
print(A.format(A.sub(x, y)))
print(A.format(A.mul(x, y)))
print(A.format(A.div(x, y)))
print(A.format(A.pow(y, 1000)))
print(A.format(A.sqrt(x)))
print(A.format(A.log10(x)))
print(A.eq(x, z))
print(A.gt(x, y))
print(A.isFinite(x), A.isApproximate(x))
```

Small operands can be absorbed by approximate layered arithmetic. Use the exact or adaptive domain when every digit matters. Conversion through toNumber is restricted by native binary64 range.

## Hyperoperations and recursive coordinates

| Operation | Example | Mathematical notation |
|---|---|---|
| Power | A.pow(10, 100) | 10^100 |
| Tetration | A.tetr(10, 1000) | 10 ↑↑ 1000 |
| Pentation | A.pent(10, 10) | 10 ↑↑↑ 10 |
| Hexation | A.hex(10, 10) | 10 ↑↑↑↑ 10 |
| General arrows | A.arrow(10, 5, 10) | 10 with five arrows, 10 |

```luau
local tower = A.tetr(10, 1000)
local higher = A.arrow(10, 5, 10)
print(A.format(tower))
print(A.format(higher))
print(A.debug(higher))
print(A.theoreticalForm())
print(A.rangeInfo())
```

Fractional hyperoperations use the recursive-anchor continuous mode; they are not a claim of a unique analytic extension. Symbolic preservation and numerical evaluation are distinct.

## BEAF

BEAF is Bowers Exploding Array Function notation. Use the row parser to preserve symbolic structure rather than relying on numeric-only constructors.

```luau
local row = assert(A.BEAF.parse("{10,10,10,10}"))
print(A.BEAF.toString(row))
local value = A.BEAF.resolve(row)
print(A.format(value))
```

For nested arrays, caret expressions and compressed rows, use the bounded parser and inspect its result rather than assuming every mathematical BEAF notation is implemented.

```luau
local function inspectRow(text: string)
    local row, reason = A.tryParse(text, 65536, true)
    if not row then
        warn(reason)
        return
    end
    print(A.BEAF.toString(row))
end

inspectRow("{1,2,3,4,5,6,7,8,9,10}")
inspectRow("{10,{10,10},10}")
inspectRow("{10,10^10,10}")
```

The latter two are syntax probes, not guaranteed accepted forms. A parsed row is not proof of an exact numerical evaluation.

## Exact and adaptive arithmetic

Use strings to avoid losing decimal digits before they reach the library.

```luau
local ctx = A.context({Policy = "Exact", MaxDigits = 10000})
local sum = ctx.calculate("add", "9007199254740993", "1")
local decimal = ctx.calculate("add", "0.1", "0.2")
local rational = ctx.calculate("div", "1", "3")
print(sum.Status, sum.Value)
print(decimal.Status, decimal.Value)
print(rational.Status, rational.Value)

local result = A.Adaptive.calculate("mul", "12345678901234567890", "10")
print(result.Status, result.Text)
```

Policies: Adaptive, Exact, Fast, Balanced and High. Inspect Status and Kind before consuming results; outcomes may be exact, rounded, approximate, symbolic, indeterminate, invalid, undefined, unsupported or resource-limited.

### Symbolic expression graphs

```luau
local G = A.Adaptive
local node = G.arrow(G.literal("10"), G.literal("9007199254740992"), G.literal("10"))
local wire = assert(G.encode(node))
local restored = assert(G.decode(wire))
print(restored.Op)
```

Symbolic graphs can preserve ranks beyond the native safe-integer boundary without expanding the result. Ordinal indices are a separate domain, not infinite ordinary numbers.

## Formatting

```luau
local value = A.fromNumber(1250.5)
for _, style in ipairs(A.listFormats()) do
    print(style, A.format(value, 2, style, 24))
end
print(A.toString(value))
```

Supported styles: beaf, depth, standard, compact, suffix, scientific, engineering, exponent, comma, layer, hyper, limb, raw, exact, hud, extended, hybrid, alphabetic, metric, words, unicode and compactExponent.

Display rounding and character budgets can hide information. Do not use HUD text as a persistence format.

## Reusable values and batch operations

```luau
local out = A.new(0)
A.addInto(out, 100, 25)
A.muleq(out, 2)
print(A.format(out))
print(A.format(A.sum({1, 2, 3})))
print(A.format(A.product({2, 3, 4})))
```

Do not mutate frozen constants or shared values. Benchmark allocation and CPU costs in your actual workload.

## Roblox integration

### Currency and upgrades

```luau
local ApexNum = require(game:GetService("ReplicatedStorage").ApexNum)

local balance = ApexNum.fromString("1e100")
local price = ApexNum.fromString("2.5e98")

if ApexNum.gte(balance, price) then
    balance = ApexNum.sub(balance, price)
end

print(ApexNum.format(balance, 2, "standard"))
```

Keep authoritative balances on the server. Replicate display text or validated serialized values as appropriate; never trust client-supplied currency or upgrade prices.

### Reusable HUD formatter

```luau
local balance = A.fromString("1.25e1000")
print(A.formatHUD(balance, 2, 16))
```

## Serialization and leaderboards

```luau
local value = A.fromString("1e1000")
local bytes = assert(A.toBuffer(value))
local decoded = assert(A.fromBuffer(bytes))
print(A.eq(value, decoded), buffer.len(bytes))

local score, payload = A.lbencode(value)
if score then
    local restored = A.lbdecode(score, payload)
    print(A.eq(value, restored))
end

local record = assert(A.Save.pack("decimal", "123456789.125", 1))
local parsed = assert(A.Save.unpack(record))
print(A.Save.restore(parsed))
```

OrderedDataStore scores are lossy ranking keys; retain the corresponding payload in a regular DataStore and resolve collisions with exact comparisons where supported. Separate stores are not an atomic transaction. Binary serialization does not support every symbolic domain. Check errors, byte budgets and round trips before production use.

## Limits and resource policies

| Resource | Limit | Interpretation |
|---|---:|---|
| Native safe integer | 9,007,199,254,740,991 | Binary64 consecutive integer boundary |
| Native finite magnitude | ~1.7976931348623157e308 | Not the ApexNum magnitude ceiling |
| Default coordinate limbs | 1,024 | Configurable policy |
| Dense coordinate parsing / tested uncapped depth | 1,000,000 | Parser limit / recorded test |
| Compressed coordinate | 3,000,000,000,000,000 | Logical depth, not dense allocation |
| Combined coordinates | 9,000,000,000,000,000 | Recorded combined limit |
| BEAF physical runs, nesting and caret depth | 65,536 each | Recorded limits |
| Compressed BEAF entries | 3,000,000,000,000,000 | Logical entries |
| EXP_LIMIT | 9e15 | Internal exponent threshold |
| Explicit iterations | 10,000 | Algorithm budget |
| Continuous explicit steps / rank | 64 each | Explicit computation budget |
| Context digits | 10,000 | Maximum configurable budget |
| Context decimal places | 9,999 | Maximum configurable budget |
| Context nodes / depth | 131,072 each | Maximum configurable budget |
| Context work | 16,384 | Maximum configurable budget |
| Context / Save byte budget | 1,048,576 | Bytes |
| Bounded parser maximum configurable bytes | 100,663,296 | Not a recommended production input size |
| Leaderboard score | 9,007,199,254,740,991 | Lossy integer key |
| DataStore value budget constant | 4,194,304 | Bytes; account for encoding overhead |

### Uncapped mode

```luau
local previous = A.getCoordLimbLimit()
assert(A.setCoordLimbLimit(nil))
print(A.rangeInfo())
print(A.theoreticalForm())
assert(A.setCoordLimbLimit(previous))
```

Uncapped mode removes the configurable coordinate policy, not memory, parser, compressed representation or wire limits. There is no single universal maximum expressible as an ordinary scientific-notation number across all domains. Use theoreticalForm and rangeInfo to inspect the layered domain; symbolic expressions describe finite values without materializing them.

## Diagnostics and validation

```luau
local x = A.fromString("1e1000")
print(A.validate(x, true))
print(A.estimatedBytes(x))
print(A.totalCoordinateLimbs(x))
print(A.getReleaseInfo())
print(A.selfCheck())
```

| Historical rc.3 validation | Result |
| --- | ---: |
| Assertion suite | 50,000,000 passed |
| Expanded probes | 211 / 211 |
| Standalone limit cases | 138 / 140 |

 Direct numeric arrow ranks at 2^53 and maximum finite binary64 remain known failures; symbolic construction can preserve these ranks. These are historical results, not a new test run for this documentation revision.

## Benchmarks

Place [Speed.server.luau](benchmarks/Speed.server.luau) in ServerScriptService and run an isolated Studio session. It reports median and P95 batch latency, throughput, sampled heap changes and missing API coverage. Full rc.3 coverage has not yet been verified.

## API reference

### Core API

Functions are grouped by purpose. Consult the source for signatures, return types and domain restrictions.

| Category | Functions |
| --- | --- |
| Construction and conversion | `new`, `fromNumber`, `fromScientific`, `fromString`, `fromLayer`, `fromRecursiveLayer`, `fromLayerValue`, `fromRecursiveHierarchy`, `fromContinuousHierarchy`, `fromTable`, `toNumber`, `scientificParts`, `clone`, `tryParse` |
| Arithmetic and mathematical functions | `add`, `sub`, `mul`, `div`, `pow`, `powInt`, `pow10`, `sqrt`, `cbrt`, `square`, `cube`, `root`, `nthRoot`, `abs`, `neg`, `recip`, `mod`, `rem`, `divmod`, `gcd`, `lcm`, `exp`, `exp2`, `log`, `log10`, `log2`, `ln`, `log1p`, `expm1`, `clamp`, `lerp`, `inverseLerp`, `hypot`, `logGamma`, `gammaSign`, `gamma`, `factorial`, `binomial`, `permutation`, `floor`, `ceil`, `trunc`, `round`, `fract`, `signum`, `mulAdd` |
| Comparison and validation | `cmp`, `eq`, `neq`, `lt`, `lte`, `gt`, `gte`, `min`, `max`, `isApexNum`, `isNaN`, `isFinite`, `isZero`, `isPositive`, `isNegative`, `isInfinity`, `isInfinite`, `isApproximate`, `isReciprocal`, `isInteger`, `parity`, `isEven`, `isOdd`, `isExact`, `isValid`, `validate`, `assertValid`, `structuralEq` |
| Hierarchy and coordinates | `arrow`, `hyper`, `tetr`, `pent`, `hex`, `hyperNested`, `pentNested`, `isNestedHyper`, `nestedDepth`, `hasHyper`, `hyperPhase`, `hyperHeight`, `continuousInfo`, `rank`, `count`, `layer`, `layerUp`, `layerDown`, `layerShift`, `layerAdd`, `iteratedLog`, `iteratedExp`, `promote`, `promoteMany`, `setCoordLimbLimit`, `getCoordLimbLimit`, `repeatedCoord`, `materializeCoord`, `getLimbCacheLimits`, `coordinateLimbs`, `totalCoordinateLimbs`, `theoreticalForm`, `rangeInfo` |
| Formatting | `getSuffix`, `suffixIndex`, `formatNested`, `toLegacyString`, `toString`, `toScientific`, `formatScientific`, `formatEngineering`, `formatComma`, `formatLimb`, `formatDepth`, `formatStandard`, `formatSuffix`, `formatExponent`, `formatHUD`, `format`, `formatWith`, `compileFormatter`, `setDefaultFormat`, `listFormats`, `formatBEAF`, `formatLayer`, `formatHyper` |
| Batch and mutable arithmetic | `sum`, `product`, `mean`, `geometricMean`, `harmonicMean`, `batchAdd`, `batchMul`, `batchAddInto`, `batchMulInto`, `mulAddInto`, `fromStringInto`, `fromNumberInto`, `set`, `addInto`, `addeq`, `subInto`, `subeq`, `mulInto`, `muleq`, `divInto`, `diveq`, `poweq`, `modeq`, `remeq`, `mineq`, `maxeq`, `freeze`, `isFrozen` |
| Persistence and leaderboards | `toBuffer`, `fromBuffer`, `lbencodeRow`, `lbdecodeRow`, `lbencodeCompact`, `lbscore`, `lbvalidateScore`, `lbencode`, `lbpayload`, `lbvalidate`, `lbdecode`, `lbtrydecode`, `encodeMax`, `lbencodeMax`, `updateMax`, `lbpack`, `lbunpack`, `lbchunk`, `lbjoin`, `lbencodeChunks`, `lbdecodeChunks`, `lbpackChunks`, `lbunpackChunks`, `lbinfo`, `lbcompare`, `lbtrydecodeBounded`, `getSerializedSize`, `encodeNested`, `decodeNested` |
| Diagnostics and configuration | `getCacheStats`, `pruneCaches`, `clearCaches`, `inspect`, `debug`, `estimatedBytes`, `depth`, `complexity`, `memoryEstimate`, `stats`, `explain`, `selfCheck`, `performanceInfo`, `benchmark`, `benchmarkDetailed`, `getReleaseInfo`, `setBEAFThreshold`, `getBEAFThreshold`, `isSymbolic`, `precision`, `context` |

### Numerical namespaces

| Namespace | Responsibility |
| --- | --- |
| BEAF | Parsing, row inspection, comparison and evaluation |
| Exact | Exact decimal arithmetic |
| Rational | Rational arithmetic |
| Scientific | Exact scientific representation |
| Adaptive | Symbolic graphs and arithmetic outcomes |
| Adaptive.Operators | Symbolic operator programs |
| Ordinal | Ordinal construction and arithmetic |
| Binary | Binary serialization |
| Compact | Compact buffer values and operations |
| Save | Revisioned, checksummed records |
| Fast | Optimized arithmetic paths |

### BEAF row inspection

```luau
local row = assert(A.BEAF.parse("{10,10,10,10}"))
print(A.BEAF.term(row, 1))
local result, reason = A.BEAF.evaluateExact(row)
print(result, reason)
```

### Ordinal-indexed symbolic expressions

```luau
local index = A.Ordinal.new("1", "0")
local expression = A.Adaptive.fgh(index, "10")
print(A.Adaptive.format(expression, 80))
```

## Release status

Release candidate. Live DataStore validation remains pending. Examples are source-reviewed, not newly executed. Preserve exact payloads and validate untrusted inputs. See the source for implementation-specific constraints.
