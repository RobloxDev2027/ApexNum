# ApexNum v2.5.0 — TurboCore

A large-number library for Roblox Luau, designed for incremental games and numerical magnitudes beyond native floating-point range.

## Installation

Create a ModuleScript named `ApexNum` in ReplicatedStorage and copy [ApexNum.luau](ApexNum.luau) into it.

```lua
local ApexNum = require(game:GetService("ReplicatedStorage").ApexNum)

local a = ApexNum.fromString("1e1000")
local b = ApexNum.new(2, 1000)
local result = ApexNum.add(a, b)

print(ApexNum.formatScientific(result, 4))

local saved = ApexNum.toString(result)
local restored = ApexNum.fromString(saved)
```

## Features

- Recursive layer, hyperoperation rank and height coordinates with configurable guards.
- Plain-table values, shared immutable coordinates and copy-on-write operations.
- Native-number fast paths, trusted arithmetic paths and mutable destination operations.
- Tetration, pentation, hexation and generalized arrow operations.
- Display formatting, compiled formatters and batch mathematics.
- AP2 structural serialization with run-length encoding of repeated coordinate limbs.
- Leaderboard score projection and separate structural payload using `lbencode` and `lbdecode`.

## Precision and limits

Extreme representational range is not the same as arbitrary digit precision. Magnitude-based operations may be approximate. AP2 preserves the represented structure, not digits already lost through rounding. Leaderboard scores can collide; preserve the separate payload for structural recovery.

## Version

This repository imports the existing v2.5.0 TurboCore source unchanged. Future memory, CPU and arbitrary-precision improvements are not included in this import.
