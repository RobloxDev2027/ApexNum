# ApexNum

**Recursive large-number mathematics for Roblox and Luau.**

![Version](https://img.shields.io/badge/version-3.2.0-blue)
![Benchmark](https://img.shields.io/badge/v2.8.2_benchmark-569%2F569_passed-brightgreen)
![Language](https://img.shields.io/badge/language-Luau-00A2FF)
![Storage](https://img.shields.io/badge/storage-AP2-64748b)
![Architecture](https://img.shields.io/badge/architecture-TurboCore-64748b)

ApexNum is a standalone numerical library designed for incremental games, simulators, progression systems and economies that exceed the native floating-point range of Luau. It combines layered and recursive hyperoperation representations with optimized arithmetic, configurable display formatting and structural serialization.

**Current version:** 3.2.0 (PrecisionCore) · **API:** 5 · **Storage:** 2

## Contents

- [Speed verification](#speed-verification)
- [v3.2.0 numerical correctness and optimization](#v320-numerical-correctness-and-optimization)
- [v3.0.0 PrecisionCore](#v300-precisioncore)
- [v2.9.0 exact arithmetic and stress testing](#v290-exact-arithmetic-and-stress-testing)
- [v2.8.5 optimization and bug-fix update](#v285-optimization-and-bug-fix-update)
- [v2.8.4 math correctness update](#v284-math-correctness-update)
- [v2.8.3 precision update](#v283-precision-update)
- [Features](#features)
- [Installation](#installation)
- [Quick start](#quick-start)
- [Arithmetic and comparisons](#arithmetic-and-comparisons)
- [Formatting](#formatting)
- [Hyperoperations](#hyperoperations)
- [Game integration](#game-integration)
- [Performance-oriented usage](#performance-oriented-usage)
- [Saving and leaderboards](#saving-and-leaderboards)
- [Validation and diagnostics](#validation-and-diagnostics)
- [API reference](#api-reference)
- [Precision and limits](#precision-and-limits)

## Speed verification

The speed results below are historical v2.8.2 measurements; they have not been re-measured for v2.9.0.

The maintainer's Roblox Studio run of v2.8.2 reported **569/569 passing scenarios**, **221/221 exported functions covered**, and **zero failed or uncovered scenarios**.

| Metric | Measured result |
| --- | ---: |
| Timed benchmark invocations | 90,852,543 |
| Samples per scenario | 9 |
| Elapsed clock | 42.74 s |
| Execution mode label | Native requested |

See the [speed verification README](benchmarks/README.md) for methodology, latency results, limitations and reproduction instructions. The [benchmark harness](benchmarks/ApexNum-v2.8.2-Function-RTT.server.luau) and [complete CSV](benchmarks/results/v2.8.2-native-requested.csv) are included. These are reported measurements from a single Studio run, not independent certification or a guarantee of timing on other hardware.

## v3.2.0 numerical correctness and optimization

V3.2 retains AP2 storage version 2, API version 5, the layered/Fast/Exact/Rational/Compact interfaces and the standalone ModuleScript. Exact engine version 3 adds bounded native-integer fast paths, small-limb carry/borrow handling and faster integer string parsing. The native fast paths use conservatively bounded intermediates below binary64's exact-integer ceiling. No large decimal coefficient is converted to a single double.

- Standard and Fast logarithms of boxed reciprocals now evaluate the stored magnitude directly; `Fast.ln` uses the same native logarithm as the standard path.
- Native division and reciprocal canonicalize negative zero consistently with the existing AP2 zero representation. `0/0` remains NaN.
- Harmonic and geometric mean fallbacks use compensated/cancellation-aware sums of reciprocals or logarithms instead of sequential accumulation.
- Large cube-root exponent calculation uses division by three and sets approximation metadata when the exponent cannot be established as exact by the integer-divisibility test.
- Sum/product native loops exit to the extended-range fallback upon overflow, and promoteMany enforces the existing one-million-coordinate parser-scale allocation guard even with the configurable coordinate limit disabled.
- Compact decoding rejects noncanonical low layer magnitudes and oversized direct magnitudes.

### New exact operations

```lua
local Apex = require(game.ReplicatedStorage.ApexNum)
local Exact = Apex.Exact

print(Exact.fromBinary64(0.1))
-- 0.1000000000000000055511151231257827021181583404541015625
print(Exact.new("0.1")) -- 0.1
print(Exact.quantize("2.345", 2, "halfEven")) -- 2.34, false
print(Exact.fma("0.1", "0.2", "0.3")) -- 0.32
print(Exact.factorial(20)) -- 2432902008176640000
```

`fromBinary64(number)` explicitly converts the stored finite IEEE-754 value to its exact decimal expansion using the binary significand and exponent. It does not reconstruct digits lost before conversion; for intentional decimal inputs use strings. `quantize(value, places, mode?)` returns a canonical rounded string and exactness boolean (default half-even). `fma(a,b,c)` evaluates digit-exact multiplication and addition, within intermediate resource limits. `factorial(n)` uses an integer-limb kernel with a bounded nonnegative integer input and existing 10,000-digit output guard. Nonfinite inputs and exhausted exact arithmetic resource limits raise errors.

### Numerical audit and performance

[Paired V3.0 versus V3.2 native-codegen benchmark and correctness run](https://github.com/RobloxDev2027/ApexNum/actions/runs/49251010005).

| Operation | V3.0 median | V3.2 median | Time reduction |
| --- | ---: | ---: | ---: |
| Exact add, 1000 digits + 1 | 34.261 µs | 9.687 µs | 71.73% |
| Exact sub, 1000-digit cancellation | 36.411 µs | 30.619 µs | 15.91% |
| Exact integer parse, 1000 digits | 11.047 µs | 8.407 µs | 23.90% |
| Exact small integer add | 886.37 ns | 753.75 ns | 14.96% |
| Exact small integer multiply | 1012.82 ns | 753.02 ns | 25.65% |
| Fast native ln | 336.57 ns | 124.17 ns | 63.11% |
| Harmonic mean, 64 boxed values | 21.661 µs | 12.147 µs | 43.92% |
| Geometric mean, 64 boxed values | 19.980 µs | 12.950 µs | 35.19% |

The new numerical audit adds 400,423 assertions, including independent binary64 and BigInt oracle fixtures, 100,000 integer property cases, carry/borrow, exact factorial, rounding, special values and buffer validation. Together with the existing million-case suite, 300,164 regression/property assertions, 1,976 BigInt/boundary checks and 90,500 PrecisionCore checks, the verified total is 1,793,063 checks and scenarios. The [full V3.2 speed harness](benchmarks/ApexNum-v3.2.0-Function-RTT.server.luau) passed all 262 exports and 621 scenarios with 61,105,750 timed calls, 611 scenarios at 100,000 calls each, and zero failures or uncovered exports. Expensive cases retain lower caps. The [completed full benchmark run](https://github.com/RobloxDev2027/ApexNum/actions/runs/49251082300) includes CSV and logs (50.24 s benchmark clock on its runner).

These are paired Luau 0.750 native-codegen Linux measurements, not Roblox Studio or matched competitor tests. Small changes in either direction remain; for example, small exact divmod and native summation measured slight slowdowns in this run. Exact arithmetic remains resource-bounded and does not implement general arbitrary-precision logarithms or fractional powers. The standard layer engine remains binary64-based.

References: [Luau performance](https://luau.org/performance/), [Luau standard library](https://luau.org/library/), [Luau numeric model](https://luau.org/syntax/), [Roblox native code generation](https://create.roblox.com/docs/luau/native-code-gen).

## v3.0.0 PrecisionCore

The existing layered table representation, Fast API, recursive coordinates, AP2 storage and LB2 leaderboards are retained. Version 3 adds distinct arithmetic interfaces to the same standalone module; ordinary ApexNum values are not silently converted between engines.

### What's new

| Interface | Purpose |
| --- | --- |
| Standard / Fast | Existing layered and recursive hyperoperations, plus direct trusted plain-number kernels |
| Exact | Bounded digit-exact finite decimals, linear-time byte parsing, schoolbook/Karatsuba multiplication, normalized Knuth Algorithm D division |
| Rational | Immutable normalized signed fractions with positive denominators; cross-cancelled multiplication and division |
| Compact | Optional 16-byte buffer payload preserving a plain or one-layer ApexNum representation |

Exact retains the 10,000-digit limit and resource guards. Karatsuba is selected at 48 limbs for sufficiently balanced operands; smaller or highly unbalanced operands retain schoolbook multiplication. This threshold is a measured candidate setting, not a universal crossover. The new parser avoids repeated scanning of long runs of trailing zeros. The normalized multi-limb divider works in base 10,000,000, keeping intermediate integer products within the exact binary64 range.

### Exact and rational math

```lua
local Apex = require(game.ReplicatedStorage.ApexNum)
local Exact = Apex.Exact
local Rational = Apex.Rational

print(Exact.sub(Exact.add("1e1000", 1), "1e1000")) -- 1
print(Exact.add("0.1", "0.2")) -- 0.3
local Quotient, IsExact = Exact.divRounded("1", "3", 40, "halfEven")
local Root, RootIsExact = Exact.sqrt("2", 40)
print(Quotient, IsExact)
print(Root, RootIsExact)
print(Exact.gcd("120", "84")) -- 12
print(Exact.lcm("120", "84")) -- 840

local Third = Rational.new("1/3")
local Sixth = Rational.new("1/6")
print(Rational.toString(Rational.add(Third, Sixth))) -- 1/2
print(Rational.toString(Rational.mul(Third, 3))) -- 1/1
```

`Exact.div` retains its original truncation-toward-zero behavior. `Exact.divRounded` supports `towardZero`, `floor`, `ceil`, `halfUp` (ties away from zero) and `halfEven` (default). `Exact.sqrt` returns a decimal square root truncated to the requested places, along with an exactness boolean. `Exact.gcd` and `Exact.lcm` accept integers only. Resource guards apply to intermediate calculations, not just the displayed result.

Rational accepts decimal strings, safe integer numbers and its own immutable fraction values. A single string such as `"2/6"` is normalized to `"1/3"`. Its API includes `new`, `add`, `sub`, `mul`, `div`, `cmp`, `eq`, `toString` and `toDecimal`. Store the canonical fraction string and reconstruct it using `Rational.new`; it is not an AP2 value. `toDecimal` uses the precision and rounding modes of `Exact.divRounded`. Arbitrary-precision logarithms, arbitrary-order roots and a general-purpose arbitrary-precision floating-point engine are not included.

### Compact storage

```lua
local Compact = Apex.Compact
local Coins = assert(Compact.new(1000))
local Reward = assert(Compact.new(25))
local Updated = assert(Compact.add(Coins, Reward))
local Value = assert(Compact.unpack(Updated))
print(Apex.format(Value))
```

Compact uses an f64 magnitude, a versioned 32-bit header, signed sign byte, flags byte, layer byte and reserved byte. This is 16 bytes of **payload**, not a measurement of total heap/object overhead. It preserves represented magnitude, sign and flags for plain and single-layer values. Recursive and hyperoperation values are explicitly rejected rather than silently compressed. The direct arithmetic lane handles ordinary finite unflagged scalar operands without boxing. Other supported cases use the standard trusted arithmetic kernels and return `nil, reason` if the result cannot fit the compact format. Buffers are mutable; use `Compact.isValid` when reading external data and AP2 strings for the existing durable save format. The header identifies the format, not cryptographic integrity.

### Verification

The [verified PrecisionCore correctness and paired performance run](https://github.com/RobloxDev2027/ApexNum/actions/runs/49248603868) passed the original million-case suite, 300,164 regression/property assertions, 1,976 independent BigInt/boundary checks and 90,500 new PrecisionCore checks (1,392,640 combined executions; no failures). The new wide-integer fixtures independently verify multiplication and division on operands up to thousands of digits, with additional scaled-root, rational, rounding and buffer tests.

| Operation | v2.9.0 median | v3.0.0 median | Speed factor |
| --- | ---: | ---: | ---: |
| Exact add, 1000 digits | 3679.37 µs | 48.90 µs | 75.24× |
| Exact sub, 1000 digits | 3691.56 µs | 51.06 µs | 72.30× |
| Exact parse, 1000 digits | 35.17 µs | 16.71 µs | 2.10× |
| Exact mul, 1000×980 digits | 335.68 µs | 245.18 µs | 1.37× |
| Exact divmod, 600×300 digits | 4734.79 µs | 74.49 µs | 63.56× |
| Exact div, 80 places | 5.19 µs | 4.03 µs | 1.29× |

These are paired measurements on a Luau 0.750 native-codegen Linux runner, not Roblox Studio or independent competitor benchmarks. The standard arithmetic benchmarks remain broadly comparable to v2.9.0, with small variations in either direction. The [full v3 harness](benchmarks/ApexNum-v3.0.0-Function-RTT.server.luau) passed **611/611 scenarios and 258/258 exported functions**, with **60,303,750 timed invocations**, 603 scenarios at the full 100,000-call target, zero failures and zero uncovered exports. Expensive diagnostics and long-digit cases use explicit lower caps. The [full benchmark workflow](https://github.com/RobloxDev2027/ApexNum/actions/runs/49248709657) completed in 57.16 s of elapsed benchmark clock on its runner and uploaded CSV/log artifacts. A [second paired run](https://github.com/RobloxDev2027/ApexNum/actions/runs/49248746220) independently confirmed the exact-kernel gains (71.26× add and 49.06× large division); its Fast native addition was 6.68% slower, so not every ordinary operation is improved. No matched competitor or Roblox Studio benchmark has been performed.

### Architectural references

Independent implementations and documentation studied as architectural references (not vendored dependencies or copied source): [AlyaNum](https://github.com/evilbocchi/alyanum), [QuickNum](https://devforum.roblox.com/t/quicknum-fastest-big-number-library/3878728), [helloGMP](https://github.com/zenithhhhchannhhhh/helloGMP), and [AptInt](https://github.com/fosterchild1/AptInt). The exact kernels use standard integer algorithms; no claim is made that ApexNum is faster than these libraries without a matched cross-library benchmark.

## v2.9.0 exact arithmetic and stress testing

The standard AP2 engine remains a layered binary64 representation. The new opt-in `ApexNum.Exact` namespace is a separate finite-decimal arithmetic engine using base-10,000,000 integer limbs. Intermediate limb products remain within binary64's exact integer range; the decimal digits themselves are not converted to a single floating-point number.

```lua
local Rep = game.ReplicatedStorage
local Apex = require(Rep.ApexNum)
local Exact = Apex.Exact

print(Exact.add("0.1", "0.2")) -- 0.3
print(Exact.sub(Exact.add("1e1000", 1), "1e1000")) -- 1
print(Exact.mul("99999999999999999999", "99999999999999999999"))
local Quotient, IsExact = Exact.div("1", "3", 30)
print(Quotient, IsExact) -- 0.333333333333333333333333333333 false
```

| Method | Semantics |
| --- | --- |
| `new(value)` | Canonical exact decimal string; scientific notation accepted |
| `add(a,b)`, `sub(a,b)`, `mul(a,b)` | Exact finite-decimal operations |
| `div(a,b,places?)` | Truncates toward zero at requested decimal places; returns string and exactness boolean (default 34 places) |
| `divmod(a,b)` | Floor quotient and divisor-signed remainder, both exact strings |
| `mod(a,b)`, `rem(a,b)` | Floor modulo and truncating remainder |
| `pow(a,n)` | Exact nonnegative integer exponentiation |
| `neg(a)`, `abs(a)`, `cmp(a,b)`, `eq(a,b)` | Sign operations and comparisons |
| `sum(values)`, `product(values)` | Exact reductions |

Use decimal strings for large integers and fractional inputs. Native numbers are accepted only when they are safe integers; already-rounded floating-point inputs cannot recover missing digits. Exact results are canonical decimal strings, not AP2 tables, and must be stored and processed separately. There is no silent coercion between engines. Limits are 10,000 decimal digits (including leading fractional zeros where materialized), bounded exponents and a 2,000,000-operation limb-work guard on costly kernels. Exceeding a guard or dividing by zero raises an error. This version does not implement arbitrary-precision transcendental functions, roots or hyperoperations. Nonterminating division is explicitly truncated, never claimed exact.

### Correctness and performance

- Fixed zero modulo a tiny finite denominator outside the native conversion range. Boxed infinity modulo handling now follows the established native modulo policy.
- Large non-reciprocal layered `Fast.addNumber` and `Fast.subNumber` use the same direct dominant-term shortcut as standard arithmetic and preserve approximation metadata.
- Exact comparison can compare different decimal orders without padding; division by a power of ten can return a terminating result without allocating unnecessary precision zeros.
- Corrected the public representation descriptor from `double-double` to `layered-f64` to match the actual standard storage implementation; existing AP2 payloads and function signatures are preserved.

The [million-case stress suite](tests/ApexNum-million-stress.luau) executes 40,000 deterministic scenarios per group across 25 groups, covering arithmetic, comparisons, rounding, roots, logarithms, powers, remainder, combinatorics, aggregation, batches, mutation, Fast math, parsing, layered magnitude, special values, hyperoperations, formatting, AP2 storage, leaderboards, exact math and interpolation. One scenario may assert several properties; this is not one million independent cases per exported function or exhaustive proof.

The [first full verified run](https://github.com/RobloxDev2027/ApexNum/actions/runs/49244378556) passed all 1,000,000 scenarios, 82 regression checks plus 150,000 deterministic assertions in each of two execution modes, and 1,120 independent BigInt reference checks plus 12 boundary assertions. Additional wide decimal reference fixtures are included in [tests/ApexNum-exact-oracle.luau](tests/ApexNum-exact-oracle.luau). The CI workflow gates publishing on these tests and paired v2.8.5 performance measurements.

### Full function speed suite (v2.9.0)

[Full benchmark script](benchmarks/ApexNum-v2.9.0-Function-RTT.server.luau) · [GitHub Actions run](https://github.com/RobloxDev2027/ApexNum/actions/runs/49246728670)

The expanded suite includes 589 scenarios, covering the standard, Fast and Exact exports. Ordinary scenarios use five samples of 20,000 invocations each (100,000 total). Expensive self-tests, nested benchmarks, cache maintenance and long-digit exact cases retain explicit lower caps. Warm-up and pre/post correctness checks are outside the reported timed counts. Every exported function must have a registered scenario; failures and missing coverage cause a nonzero exit.

For Roblox Studio, install ApexNum v2.9.0 as a ModuleScript in ReplicatedStorage and paste the linked harness into a Script in ServerScriptService. Run a local server, open Output and collect the CSV block. Use a clean server without active game systems for comparable timing. The script yields between timing samples outside the measured loops.

For command-line testing, run `luau --codegen benchmarks/ApexNum-v2.9.0-Function-RTT.server.luau` from the repository root using Luau 0.750. The dedicated workflow supports manual dispatch, performs a reduced-count preflight, runs the full suite and uploads the logs and CSV. The CSV records median, minimum, maximum and P95 **batch-average** ns/op, estimated operations per second, actual sample counts, and sampled heap deltas in KiB. The P95 is across five sample means, not individual invocation latency. Heap deltas include garbage-collector activity and are neither total allocations nor true peak heap measurements. Module load time includes require/initialization overhead; runtime and hardware differences prevent direct comparison of Studio and CI timings.

The completed [release benchmark](https://github.com/RobloxDev2027/ApexNum/actions/runs/49244935641) measured large layered Fast addition at 177.83 ns versus 1129.34 ns in v2.8.5 (84.25% less time), and subtraction at 177.59 ns versus 992.04 ns (82.10% less time). Exact 1,000-digit add/sub took approximately 3.7 ms per operation on that runner. This is a known performance target, not a correctness failure.

## v2.8.5 optimization and bug-fix update

- Boxed multiplication and division by signed unit values preserve recursive/hyper values and their approximation flags without unnecessary logarithm/exponent round trips. Division of a boxed unit by a finite nonzero value uses the reciprocal path.
- `fromLayerValue(0, magnitude)` now agrees with the layer-zero constructor.
- Single-element sum, product and mean return an independent result without unnecessary arithmetic or redundant boxing. Non-native reductions borrow already-boxed arrays when possible, allocate a writable copy only when needed, and do not repeat the failed native summation pass in `mean()`.
- Repeated native decimal `fromStringInto()` calls now populate and reuse the bounded decimal cache. Returned mutable values do not alias cached state.
- `Fast.mulNumber()` and `Fast.divNumber()` now use the direct one-layer scaling kernel when applicable, preserving the v2.8.4 rounding diagnostics.
- Correctness: 82/82 regression checks plus 150,000 deterministic assertions in each of interpreted and native-codegen Luau execution (300,164 combined check/assertion executions, zero failures).

### Paired microbenchmark (v2.8.4 vs v2.8.5)

The [verified CI run](https://github.com/RobloxDev2027/ApexNum/actions/runs/49243053536) measured median ns/op over seven alternating samples per operation, with both versions on the same Linux runner using Luau 0.750 native code generation. The [benchmark script](tests/ApexNum-optimization-benchmark.luau) uses an independently loaded baseline from the v2.8.4 commit.

| Operation | v2.8.4 ns/op | v2.8.5 ns/op | Time reduction |
| --- | ---: | ---: | ---: |
| Boxed hyper multiply by 1 | 607.01 | 122.40 | 79.84% |
| Boxed hyper divide by 1 | 688.69 | 126.92 | 81.57% |
| Singleton sum | 206.91 | 85.76 | 58.55% |
| Singleton product | 231.51 | 86.40 | 62.68% |
| Repeated decimal parse into | 131.43 | 65.35 | 50.28% |
| Fast large multiply by number | 213.14 | 118.79 | 44.27% |
| Fast large divide by number | 210.39 | 117.27 | 44.26% |
| 64-item layered positive sum | 9699.99 | 9751.64 | -0.53% |
| 64-item layered positive mean | 9776.13 | 9753.68 | 0.23% |
| 64-item native sum | 2030.82 | 2030.68 | 0.01% |
| 64-item layered mixed sum | 56929.18 | 56952.34 | -0.04% |
| Native add | 95.63 | 93.68 | 2.04% |
| Native multiply | 93.29 | 93.57 | -0.30% |

Negative reductions are measured slowdowns; small differences are not evidence of a meaningful performance change. An earlier candidate showed a mixed-sign reduction slowdown, which was removed in the revised implementation. These measurements are not Roblox Studio timing results or a heap-memory benchmark. API 4 and AP2 storage are unchanged; digit-exact arbitrary precision is not introduced.

## v2.8.4 math correctness update

- Scientific constructors no longer snap legitimate fractional values to nearby integers.
- The non-native mixed-sign `sum()` fallback groups equal represented magnitudes before cancellation. `mean()` uses the same fallback. For example, `ApexNum.sum({"1e1000", 1, "-1e1000"})` returns 1. Mixed-sign fallback uses O(n) temporary storage and O(n log n) sorting; same-sign fallback does not sort.
- Convex interpolation avoids unnecessary catastrophic cancellation and preserves the original native interpolation weight near an endpoint.
- `ln(0)`, `log2(0)` and `log10(0)` now return negative infinity (including applicable Fast methods). General `log(0, base)` returns the signed limit; negative inputs, nonpositive bases, base 1 and infinite bases are invalid.
- Layered multiplication/division fast paths detect rounded logarithmic additions and propagate approximation metadata. Integer power overflow checks now use absolute magnitude.
- The [verified math workflow](https://github.com/RobloxDev2027/ApexNum/actions/runs/49240551969) passed 77/77 checks plus 150,000 deterministic arithmetic assertions in each of interpreted and native-codegen execution. Studio-specific timing and the original 222-case Studio suite have not been rerun.

API 4 and AP2 storage are unchanged. This is still an extended-range floating-point library, not a digit-exact arbitrary-precision engine. Chained binary operations such as `sub(add("1e1000", 1), "1e1000")` may lose the unit; use one `sum()` call for represented equal-and-opposite cancellation. A single logarithmic magnitude still limits significant-digit precision at very large exponents.

## v2.8.3 precision update

- Small integer pentation and hexation are evaluated before symbolic compression. For example, `pent(2, 3) == 65536`, `hex(2, 2) == 4`, and `pent(3, 2) == 7625597484987`. The same corrections apply to native, parsed, generalized, nested and trusted Fast entry points.
- Large one-layer additions now set the approximation flag when the logarithmic correction loses precision. This is a diagnostic improvement, not additional significant-digit storage.
- Existing AP2 storage and API versions are unchanged. Native conversion still deliberately returns infinity for represented finite magnitudes beyond the native range.
- Regression suite: [tests/ApexNum-precision-regression.luau](tests/ApexNum-precision-regression.luau). The [RC1 workflow](https://github.com/RobloxDev2027/ApexNum/actions/runs/49235634972) passed 60/60 checks in interpreted and native-codegen modes, including the built-in self-check. Studio-specific benchmarks have not been re-run.

The representation still uses a single floating-point magnitude in each ordinary value. Exact decimal arithmetic, exact recovery of a unit added to `1e16` or larger, and a uniform relative-error guarantee at million-scale logarithmic exponents are not provided by this patch.

## Features

| Capability | Description |
| --- | --- |
| Extended numerical range | Work with values beyond approximately 1.79769e308. |
| Recursive coordinates | Independently represent layers, hyperoperation ranks and heights using recursive coordinates. |
| Advanced mathematics | Powers, roots, logarithms, tetration, pentation, hexation and generalized arrow operations. |
| Optimized execution | Native-number paths, trusted value operations and reusable destinations. |
| Plain-table representation | No required metatables or buffers; immutable coordinate arrays are shared across values. |
| Formatting | Standard, scientific, engineering, suffix, alphabetic, metric, hyperoperation and other display styles. |
| Structural serialization | AP2 preserves represented values, including recursive coordinates, with repeated-limb compression. |
| Leaderboard integration | Integer score projection with a separate structurally lossless payload. |
| Diagnostics | Validation, memory estimates, range information, self-checks and built-in benchmarks. |

## Installation

### Roblox Studio

1. Open [ApexNum.luau](ApexNum.luau) and copy its raw source.
2. Create a **ModuleScript** named `ApexNum` inside `ReplicatedStorage`.
3. Paste the source into the ModuleScript.
4. Require it from a Script or LocalScript.

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ApexNum = require(ReplicatedStorage:WaitForChild("ApexNum"))

print(ApexNum.VERSION)
```

No external modules are required. Keep authoritative economy calculations on the server; clients should display replicated values rather than determine their own rewards.

## Quick start

```lua
local ApexNum = require(game:GetService("ReplicatedStorage"):WaitForChild("ApexNum"))

local coins = ApexNum.fromString("1e1000")
local reward = ApexNum.new(2, 1000)
local total = ApexNum.add(coins, reward)

print(ApexNum.formatScientific(total, 2))
print(ApexNum.gt(total, coins))
```

The result represents approximately 3 × 10^1000.

### Creating values

```lua
local zero = ApexNum.new()
local small = ApexNum.fromNumber(250)
local large = ApexNum.fromString("7.5e1000")
local scientific = ApexNum.new(7.5, 1000)
local negative = ApexNum.fromString("-2e500")
local tiny = ApexNum.fromString("1e-1000")
local copy = ApexNum.clone(large)
```

> Pass oversized values as strings or use the two-argument scientific constructor. Writing `1e1000` as a native Luau number overflows before ApexNum receives it.

Most ordinary arithmetic functions accept a native number, a supported string or an ApexNum value. Reuse parsed values when the same large operands are used repeatedly.

## Arithmetic and comparisons

```lua
local a = ApexNum.fromString("2e1000")
local b = ApexNum.fromString("5e999")

local sum = ApexNum.add(a, b)
local difference = ApexNum.sub(a, b)
local product = ApexNum.mul(a, b)
local quotient = ApexNum.div(a, b)
local power = ApexNum.pow(a, 2)
local root = ApexNum.sqrt(a)
local logarithm = ApexNum.log10(a)

print(ApexNum.formatScientific(sum, 3))
print(ApexNum.formatScientific(product, 3))
print(ApexNum.formatScientific(logarithm, 3))
```

Use the comparison API rather than comparing table references or converting huge numbers back to native numbers.

```lua
local balance = ApexNum.fromString("5e500")
local cost = ApexNum.fromString("2e500")

if ApexNum.gte(balance, cost) then
    balance = ApexNum.sub(balance, cost)
end

print(ApexNum.formatScientific(balance, 2))
```

| Function | Purpose |
| --- | --- |
| `cmp(a, b)` | Three-way comparison for ordered values. |
| `eq(a, b)`, `neq(a, b)` | Numerical equality and inequality. |
| `lt(a, b)`, `lte(a, b)` | Less than / less than or equal. |
| `gt(a, b)`, `gte(a, b)` | Greater than / greater than or equal. |
| `structuralEq(a, b)` | Compare represented fields, including flags and coordinates. |

## Formatting

Formatting is intended for interfaces and human-readable output. Use structural serialization for persistence.

```lua
local value = ApexNum.fromString("1.234567e18")

print(ApexNum.format(value))
print(ApexNum.format(value, 2, "standard"))
print(ApexNum.format(value, 3, "scientific"))
print(ApexNum.format(value, 3, "engineering"))
print(ApexNum.format(value, 2, "alphabetic"))
print(ApexNum.format(value, 2, "metric"))
print(ApexNum.format(value, 2, "hybrid"))
```

The general signature is `format(value, places?, style?, maxChars?)`. Display budgets may trigger shorter fallback representations for very large values.

| Styles | Intended use |
| --- | --- |
| `standard`, `compact`, `suffix` | Compact game counters and suffix notation. |
| `scientific`, `engineering`, `exponent` | Exponential notation. |
| `extended`, `hybrid`, `alphabetic`, `metric`, `words` | Alternative naming and progression styles. |
| `comma`, `hud` | Readable counters and constrained interfaces. |
| `layer`, `hyper`, `limb` | Layered or recursive magnitudes. |
| `raw`, `exact` | Structural output rather than rounded display text. |

Inspect the available styles with `ApexNum.listFormats()`.

### Reusable UI formatter

Compile a formatter once when the interface initializes, then reuse it whenever a value changes.

```lua
local formatCoins = ApexNum.compileFormatter({
    Style = "standard",
    Places = 2,
    MaxChars = 12
})

local coins = ApexNum.fromString("3.2e1200")
local label = script.Parent

label.Text = formatCoins(coins)
```

The example assumes a LocalScript parented to a TextLabel. Update the label when the displayed balance changes, rather than formatting it on every frame.

## Hyperoperations

ApexNum supports magnitudes beyond ordinary scientific notation through layered and recursive coordinate representations.

```lua
local exponential = ApexNum.pow(10, 1000)
local tetration = ApexNum.tetr(10, 4)
local pentation = ApexNum.pent(10, 3)
local hexation = ApexNum.hex(10, 3)

local higher = ApexNum.arrow(10, 5, 3)
local recursive = ApexNum.fromRecursiveLayer({10, 1000, 1}, 10)

print(ApexNum.format(tetration, 2, "hyper"))
print(ApexNum.format(pentation, 2, "hyper"))
print(ApexNum.format(higher, 2, "hyper"))
print(ApexNum.format(recursive, 2, "limb"))
```

| API | Operation |
| --- | --- |
| `pow(base, exponent)` | Exponentiation (one arrow). |
| `tetr(base, height)` | Tetration (two arrows). |
| `pent(base, height)` | Pentation (three arrows). |
| `hex(base, height)` | Hexation (four arrows). |
| `arrow(base, rank, right)` | Generalized arrow operation. |
| `fromRecursiveLayer(limbs, magnitude?, sign?)` | Construct a recursive layer directly. |
| `fromRecursiveHierarchy(rankLimbs, countLimbs, layerLimbs?, magnitude?, sign?)` | Construct a recursive hyperoperation hierarchy. |
| `hyperNested(base, rank, height)`, `pentNested(base, height)` | Symbolic nested hyperoperation expressions. |

Nested hyperoperation expressions are a distinct representation. Use the documented nested formatting interface rather than assuming that every ordinary arithmetic or persistence API accepts them.

## Game integration

### Upgrade purchases

This example keeps currency and prices in ApexNum form throughout the transaction.

```lua
local balance = ApexNum.fromString("1e600")
local upgradeCost = ApexNum.fromString("2e599")
local production = ApexNum.fromString("5e590")

local function buyUpgrade(): boolean
    if ApexNum.lt(balance, upgradeCost) then
        return false
    end

    balance = ApexNum.sub(balance, upgradeCost)
    production = ApexNum.mul(production, 2)
    upgradeCost = ApexNum.mul(upgradeCost, 1.15)

    return true
end

if buyUpgrade() then
    print("Balance:", ApexNum.format(balance))
    print("Production:", ApexNum.format(production))
    print("Next price:", ApexNum.format(upgradeCost))
end
```

In a production game, validate requests and enforce purchase rules on the server. Never accept a client-supplied balance or price as authoritative.

### Passive income

```lua
local balance = ApexNum.fromString("1e1000")
local incomePerSecond = ApexNum.fromString("5e995")

local function accrue(elapsed: number)
    if elapsed <= 0 then
        return
    end

    local reward = ApexNum.mul(incomePerSecond, elapsed)
    balance = ApexNum.add(balance, reward)
end

accrue(1.5)
print(ApexNum.format(balance))
```

Aggregate elapsed time and update at a suitable game interval. Tiny rewards relative to a very large balance may be rounded away; see [Precision and limits](#precision-and-limits).

## Performance-oriented usage

### Mutable destinations

Use dedicated, mutable destination values when repeatedly updating the same number.

```lua
local balance = ApexNum.new("1e500")
local reward = ApexNum.new("1e495")

for _ = 1, 1000 do
    balance = ApexNum.addInto(balance, balance, reward)
end

print(ApexNum.format(balance))
```

Retain the returned value. Native-number paths can avoid temporary result allocations, while some large-number fallback paths still allocate. Do not use frozen constants or shared values as mutable destinations.

### Trusted operations

```lua
local a = ApexNum.new("2e500")
local b = ApexNum.new("3e500")
local result = ApexNum.Fast.add(a, b)

print(ApexNum.formatScientific(result, 2))
```

The `Fast` interface is for trusted, already-constructed ApexNum values. Use ordinary public operations when accepting strings, external input or values that have not been validated.

### Batch operations

```lua
local rewards = {
    ApexNum.new("1e400"),
    ApexNum.new("2e400"),
    ApexNum.new("3e400")
}

local doubled = ApexNum.batchMul(rewards, 2)
local total = ApexNum.sum(doubled)

print(ApexNum.formatScientific(total, 2))
```

For frequently repeated batch work, consider `batchAddInto` and `batchMulInto` with reusable output arrays.

## Saving and leaderboards

### Structural serialization

```lua
local balance = ApexNum.fromString("2.5e10000")
local encoded = ApexNum.toString(balance)
local restored = ApexNum.fromString(encoded)

assert(ApexNum.structuralEq(balance, restored))
```

The structural format is designed to preserve the represented number, including approximation flags. Simple native-range values may serialize as ordinary numeric text; extended values use the AP2 representation.

Do not save rounded HUD output or the raw internal value table. Use a structural string or the documented leaderboard packet.

### DataStore example

Run this server-side example only in a published test experience with DataStore access configured. Use your own stable store name and player-specific keys.

```lua
local DataStoreService = game:GetService("DataStoreService")
local store = DataStoreService:GetDataStore("ApexNumExample_v1")
local key = "example-player"

local function saveBalance(balance)
    local encoded = ApexNum.toString(balance)
    return pcall(function()
        store:SetAsync(key, encoded)
    end)
end

local function loadBalance()
    local ok, encoded = pcall(function()
        return store:GetAsync(key)
    end)

    if not ok then
        return nil, encoded
    end

    if encoded == nil then
        return ApexNum.new(0)
    end

    if type(encoded) ~= "string" then
        return nil, "Invalid saved balance"
    end

    local balance = ApexNum.fromString(encoded)

    if not ApexNum.isFinite(balance) or ApexNum.isNegative(balance) then
        return nil, "Invalid saved balance"
    end

    return balance
end
```

This is a minimal serialization example, not a complete persistence framework. Production systems need retry handling, session ownership, request budgets, conflict resolution and protection against overwriting data after a failed load.

### OrderedDataStore leaderboards

```lua
local balance = ApexNum.fromString("1e100000")
local score, payload = ApexNum.lbencode(balance)

local valid, reason = ApexNum.lbvalidate(score, payload)
assert(valid, reason)

local restored = ApexNum.lbdecode(score, payload)
assert(ApexNum.structuralEq(balance, restored))
```

| Output | Where to store it |
| --- | --- |
| `score` | OrderedDataStore, for approximate ranking. |
| `payload` | Standard DataStore, for reconstruction of the represented value. |

Scores are safe integers within the signed Luau safe-integer range. Distinct enormous values may share the same score; never use the score alone to reconstruct the original number. Separate DataStore writes are not atomic, so handle mismatches and partial failures.

For a combined packet, use `lbpack(value)` and `lbunpack(packet)`. Chunked payload helpers are available for applications that explicitly manage large payload storage.

## Validation and diagnostics

```lua
local value = ApexNum.new("1e1000")
local valid, reason = ApexNum.validate(value, true)

assert(valid, reason)

print(ApexNum.isFinite(value))
print(ApexNum.isApproximate(value))
print(ApexNum.estimatedBytes(value))
print(ApexNum.totalCoordinateLimbs(value))
print(ApexNum.rangeInfo())

local passed, failure = ApexNum.selfCheck()
assert(passed, failure)
```

`estimatedBytes` is an estimate, not a measurement of actual Roblox heap consumption.

### Benchmarking

Run performance tests in an isolated Studio session rather than a live production server.

```lua
local report = ApexNum.benchmarkDetailed(10000, 5)

for name, result in pairs(report.Results) do
    if type(result) == "table" and type(result.MedianNs) == "number" then
        print(string.format("%s | %.2f ns/op", name, result.MedianNs))
    end
end
```

Compare timings under identical hardware, runtime and workload conditions. Native compilation, garbage collection and input complexity can affect results.

## API reference

The following table groups the main public functions. See [the source](ApexNum.luau) for complete signatures, constraints and additional helpers.

| Category | Functions |
| --- | --- |
| Construction | `new`, `fromNumber`, `fromString`, `fromScientific`, `fromLayer`, `fromRecursiveLayer`, `fromLayerValue`, `fromRecursiveHierarchy`, `fromContinuousHierarchy`, `clone` |
| Arithmetic | `add`, `sub`, `mul`, `div`, `pow`, `powInt`, `mulAdd`, `mod`, `rem`, `divmod`, `abs`, `neg`, `recip` |
| Exponents and roots | `exp`, `exp2`, `expm1`, `pow10`, `log`, `log10`, `log2`, `ln`, `log1p`, `root`, `sqrt`, `cbrt`, `square`, `cube` |
| Comparisons | `cmp`, `eq`, `neq`, `lt`, `lte`, `gt`, `gte`, `min`, `max`, `clamp` |
| Rounding and integers | `floor`, `ceil`, `round`, `trunc`, `fract`, `isInteger`, `parity`, `isEven`, `isOdd`, `gcd`, `lcm` |
| Advanced mathematics | `gamma`, `logGamma`, `factorial`, `binomial`, `permutation`, `hypot`, `lerp`, `inverseLerp` |
| Hyperoperations | `tetr`, `pent`, `hex`, `arrow`, `hyper`, `hyperNested`, `pentNested`, `iteratedLog`, `iteratedExp`, `layerShift`, `layerUp`, `layerDown`, `rank`, `count`, `layer`, `hyperHeight`, `hyperPhase` |
| Formatting | `format`, `formatWith`, `compileFormatter`, `formatStandard`, `formatScientific`, `formatEngineering`, `formatComma`, `formatLimb`, `formatNested`, `listFormats` |
| Batch operations | `sum`, `product`, `mean`, `geometricMean`, `harmonicMean`, `batchAdd`, `batchMul`, `batchAddInto`, `batchMulInto` |
| Mutation | `set`, `addInto`, `subInto`, `mulInto`, `divInto`, `mulAddInto`, `fromStringInto`, `fromNumberInto`, `addeq`, `subeq`, `muleq`, `diveq`, `poweq` |
| Serialization | `toString`, `fromString`, `lbencode`, `lbdecode`, `lbpack`, `lbunpack`, `lbvalidate`, `lbencodeChunks`, `lbdecodeChunks` |
| Validation | `isApexNum`, `isNaN`, `isFinite`, `isInfinity`, `isZero`, `isPositive`, `isNegative`, `isApproximate`, `validate`, `assertValid`, `structuralEq`, `freeze`, `isFrozen` |
| Diagnostics | `inspect`, `stats`, `debug`, `estimatedBytes`, `rangeInfo`, `performanceInfo`, `getReleaseInfo`, `selfCheck`, `benchmark`, `benchmarkDetailed` |

Constants: `ZERO`, `ONE`, `TEN`, `NaN`, `POSITIVE_INFINITY`, `NEGATIVE_INFINITY`. Treat these as immutable.

## Precision and limits

The standard ApexNum API prioritizes representational range rather than arbitrary digit precision. Use the separate Exact namespace for bounded digit-exact finite-decimal calculations. It can represent magnitudes vastly larger than native numbers without materializing every decimal digit.

- Arithmetic involving very different magnitudes may discard smaller terms.
- Hyperoperation results, particularly fractional heights and symbolic calculations, may be approximations.
- Coordinate depth is configurable but subject to memory, parser and operation guards.
- `toNumber` may overflow to infinity or underflow to zero. Keep large values in ApexNum form.
- Structural serialization preserves the represented value, not mathematical digits already lost to approximation.
- Leaderboard scores are lossy projections; use the payload for reconstruction.

Do not use standard layered ApexNum values for calculations requiring every decimal digit to be preserved. Use ApexNum.Exact with decimal strings and observe its explicit resource and operation limits.

## Support

Report reproducible issues through [GitHub Issues](https://github.com/RobloxDev2027/ApexNum/issues). Include the ApexNum version, relevant input strings, expected behavior, actual output and a minimal reproduction.

---

**ApexNum · v3.2.0 PrecisionCore · RobloxDev2027**
