# ApexNum

**v5.7.0-rc.3** — Adaptive large-number arithmetic for Roblox and Luau.

## Installation

Copy [ApexNum.luau](ApexNum.luau) into a ModuleScript named ApexNum in ReplicatedStorage.

```luau
local A = require(game:GetService("ReplicatedStorage").ApexNum)
local x = A.fromString("1e1000")
local y = A.fromNumber(10)
print(A.mul(x, y))
local row = A.BEAF.parse("{10,10,10,10}")
print(A.BEAF.toString(row))
```

## Capabilities

Layered arithmetic, exact integer and rational arithmetic, recursive hyperoperations, symbolic BEAF, adaptive expressions, compact serialization and leaderboard encoding.

| Tested limit | Result |
|---|---:|
| Default coordinate limbs | 1,024 |
| Uncapped dense coordinate | 1,000,000 |
| Compressed coordinate | 3 quadrillion |
| Combined coordinates | 9 quadrillion |
| BEAF physical runs, nesting and caret depth | 65,536 each |
| Compressed BEAF entries | 3 quadrillion |

Uncapped mode removes the configurable coordinate policy, not physical memory or wire limits.

## Validation

Previously recorded rc.3 results: 50 million assertions passed, 211/211 expanded probes, 138/140 standalone limit cases. Direct numeric arrow ranks at 2^53 and maximum finite binary64 remain known failures; symbolic construction can preserve these ranks. Symbolic rows should use BEAF.parse rather than the numeric-only constructor.

## Benchmark

Place [Speed.server.luau](benchmarks/Speed.server.luau) in ServerScriptService and run an isolated Studio session. It reports median and P95 batch latency, throughput, sampled heap changes and missing API coverage. Full rc.3 coverage has not yet been verified.

## Release status

Release candidate. Live DataStore validation remains pending. Leaderboard scores may collide; retain exact payloads for tie-breaking.
