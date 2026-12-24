# ApexNum — Speed Verification

**Version:** v2.8.2 TurboCore · **API:** 4 · **Storage:** 2

This report documents the supplied Roblox Studio benchmark for ApexNum v2.8.2. It is a reproducible local function-latency test, not a network RTT measurement, independent certification, or a guarantee of performance on all devices.

## Verified run

| Metric | Result |
| --- | ---: |
| Scenarios passing | 569 / 569 |
| Failed scenarios | 0 |
| Exported functions covered | 221 / 221 |
| Uncovered exports | 0 |
| Trusted Fast API functions | 27 |
| Samples per scenario | 9 |
| Timed benchmark invocations | 90,852,543 |
| Elapsed clock reported by harness | 42.74 s |
| Loop + closure + sink baseline (not subtracted) | 22.34 ns |
| Execution mode label | Native requested |

Four scenarios explicitly expecting NaN passed. A passing scenario means it satisfied the harness checks, not that every result was exact or that all possible inputs have been validated.

The preceding v2.8.1 run reported 545/550 passing scenarios and five uncovered exports. Test coverage changed between versions, so these pass rates are not a controlled performance comparison.

## Reproduce the benchmark

1. Install [ApexNum.luau](../ApexNum.luau) into a ModuleScript named `ApexNum` under `ReplicatedStorage` in a clean Roblox Studio test place.
2. Create a Script under `ServerScriptService` and paste [the benchmark harness](ApexNum-v2.8.2-Function-RTT.server.luau).
3. Run an isolated local server or Play session. Stop unrelated scripts and avoid production servers.
4. Confirm the module version assertion succeeds. Check the final summary and save the CSV block from Output.
5. Compare identical scenarios with the same configuration, runtime mode, hardware and workload.

```luau
local SAMPLES = 9
local TARGET_SECONDS = 0.008
local MAX_ITERATIONS = 100000
local WARMUP = 128
local YIELD_BETWEEN_CASES = true
local PRINT_CSV = true
```

The harness adapts the iterations per sample and applies scenario-specific caps. Warm-up, calibration and correctness checks are excluded from the timed invocation count above. The reported clock duration is the harness's overall elapsed clock measurement.

## Selected measured latency

All values below come from the supplied run's CSV, with units converted from nanoseconds. Ops/s describes the tested scenario, not necessarily a single underlying mathematical primitive.

| Function | Scenario | Median | P95 batch | Ops/s |
| --- | --- | ---: | ---: | ---: |
| `add` | Number/Number | 347.45 ns | 359.85 ns | 2,878,118 |
| `add` | Value/Value | 495.82 ns | 571.62 ns | 2,016,876 |
| `add` | Huge/Huge | 778.08 ns | 807.59 ns | 1,285,221 |
| `add` | Recursive/Recursive | 3.874 µs | 4.088 µs | 258,131 |
| `cmp` | Number/Number | 92.39 ns | 92.62 ns | 10,823,094 |
| `mul` | Huge/Huge | 726.73 ns | 843.29 ns | 1,376,035 |
| `div` | Recursive/Recursive | 9.203 µs | 9.753 µs | 108,661 |
| `fromNumber` | Number | 309.33 ns | 317.91 ns | 3,232,760 |
| `fromScientific` | Huge | 425.39 ns | 440.17 ns | 2,350,789 |
| `fromString` | Scientific repeat | 349.69 ns | 373.25 ns | 2,859,720 |
| `fromString` | 512-limb repeat | 346.13 ns | 353.17 ns | 2,889,047 |
| `fromRecursiveLayer` | 512 limbs | 33.277 µs | 33.698 µs | 30,051 |
| `formatHUD` | Value | 660.07 ns | 662.43 ns | 1,514,981 |
| `compileFormatter` | Compiled invocation | 177.96 ns | 195.88 ns | 5,619,135 |
| `mod` | Huge | 2.521 µs | 2.691 µs | 396,705 |
| `divmod` | Huge | 3.263 µs | 3.466 µs | 306,457 |
| `formatNested` | Symbolic node | 1.469 µs | 1.474 µs | 680,625 |

See the [complete CSV](results/v2.8.2-native-requested.csv) for all 569 scenarios, including mutable operations, leaderboards, cache handling, recursive coordinates, formatting, parsing, serialization, and round trips.

## Interpreting the results

- **Median:** median of nine per-batch average latencies; lower is faster.
- **Min / Max:** lowest and highest batch-average latency.
- **P95 batch:** nearest-rank percentile of batch-average latencies, not individual-call tail latency. With nine samples this equals the maximum.
- **Ops/s:** reciprocal of the median latency in seconds.
- **Iterations per sample:** adaptive timed invocation count for each sample. Some scenarios perform more than one library operation per invocation.
- **Baseline:** the measured loop/closure/sink overhead is retained in the results, not subtracted.
- **Native requested:** the script requests native execution using `--!native`. The output label does not establish that every tested function was natively compiled.

The supplied log does not identify the precise Studio build, CPU, operating system, or native compilation status. Garbage collection, scheduling, other scripts, cache state and hardware may alter timings. Repeated-input/cache-hit cases are not representative of every unique-input workload.

## Correctness and stability

v2.8.2 extends the bounded approximate remainder path for logarithmic operands, handles ordinary inputs to the nested formatter, and improves benchmark checks for multi-result functions, mutable operations and expected NaN. Unknown fractional precision may still legitimately produce NaN. Approximate results must not be treated as exact arbitrary-precision digits.

## Evidence

- [Tested module source](../ApexNum.luau)
- [Benchmark harness](ApexNum-v2.8.2-Function-RTT.server.luau)
- [All measured results (CSV)](results/v2.8.2-native-requested.csv)

The CSV is extracted from the user-supplied Roblox Studio Output, with incidental leading spaces removed. The run was reported by the maintainer; it was not independently rerun during publication.

## v5.3.0-rc.2

[Recorded verification](results/v5.3.0-rc.2-summary.md) · [Median table](results/v5.3.0-rc.2-bench.tsv) · [Raw timings](results/v5.3.0-rc.2-bench-raw.tsv) · [Studio benchmark](ApexNum-v5.3.0-rc.2-Benchmark.server.luau). CLI results are not live Studio measurements. Extract the [QA archive](../qa/ApexNum-v5.3.0-rc.2-QA.zip) for the harness, fixtures and logs.
