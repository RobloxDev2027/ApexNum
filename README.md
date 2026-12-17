# ApexNum

**An extended-range numerical engine for Roblox and Luau.**

![Version](https://img.shields.io/badge/version-4.6.0-blue)
![Language](https://img.shields.io/badge/language-Luau-00A2FF)
![Benchmark](https://img.shields.io/badge/stress_calls-289M-blue)

ApexNum is designed for incremental games, simulators, large economies and mathematical systems that exceed native floating-point range. It combines layered and recursive representations with separate exact decimal and rational arithmetic, hyperoperations, BEAF support and performance-oriented APIs.

## Installation

Download [ApexNum v4.6.0](ApexNum-v4.6.0.rbxmx), insert the model into Roblox Studio, and place the ApexNum ModuleScript with all its children in ReplicatedStorage. Require the root module.

```lua
local Apex = require(game:GetService("ReplicatedStorage").ApexNum)
local Coins = Apex.fromString("1.4988e3000")
local Reward = Apex.fromString("2e2999")
local Total = Apex.add(Coins, Reward)
print(Apex.format(Total))
```

## Architecture

| Interface | Purpose |
| --- | --- |
| Standard | Extended-range arithmetic and comparisons |
| Fast | Performance-oriented arithmetic and formatting |
| Exact | Resource-bounded digit-exact finite decimals |
| Rational | Normalized fractions |
| BEAF | Bowers exploding array parsing, evaluation and formatting |
| Compact | Compact buffer representation for supported values |
| Binary | Versioned binary packing and unpacking |
| Batch and mutable APIs | Reduce repeated allocations in hot loops |

## Exact arithmetic

```lua
local Exact = Apex.Exact
print(Exact.add("0.1", "0.2")) -- 0.3
print(Exact.sub(Exact.add("1e1000", 1), "1e1000")) -- 1
local Quotient, IsExact = Exact.divRounded("1", "3", 40, "halfEven")
print(Quotient, IsExact)
local Rational = Apex.Rational
print(Rational.toString(Rational.add(Rational.new("1/3"), Rational.new("1/6"))))
```

## Formatting and hyperoperations

Supported display styles include standard, scientific, engineering, suffix, alphabetic, metric, hybrid, HUD, BEAF, layer, hyper and raw. The library also exposes tetration, pentation, hexation and recursive hierarchy functionality. Fractional hyperoperations follow the implementation's continuous extension, not a universal mathematical definition.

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

## Precision, persistence and limits

Standard layered values are approximate when their representation cannot preserve all significant digits. Exact and Rational are separate engines with resource limits; use strings for intentional decimal inputs. Do not assume exact arithmetic across all hyperoperations or representation transitions. Validate untrusted serialized data and test save migrations before deploying. Compact buffers do not represent every hierarchy value.

## Previous versions and API documentation

See the repository commit history for earlier documentation. The versioned v4.6.0 Roblox model is the current distribution; older source and benchmark scripts may target earlier versions.
