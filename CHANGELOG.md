# Changelog

## 5.5.0-rc.1 · 25 December 2026
- Rebuild the internal engine as 33 real, typed component installers; eliminate the dynamic shared kernel registry and replace redundant handoff aliases with explicit interfaces.
- Generate a lexically linked standalone ModuleScript with no runtime require or installer dispatch overhead, and an optional independently modular Roblox model.
- Extend BEAF monotonic comparison to certified integer coordinates beyond binary64's safe-integer limit, cache bounded coordinate proofs, and expose opt-in `BEAF.evaluateApprox` without changing ordinary symbolic resolve behavior.
- Fix aggregate product and arithmetic/geometric/harmonic mean approximation metadata; preserve exact two-value geometric squares and identical means. Hoist significant-bit kernels and prepare fixed batch multipliers once per call.
- Normalize style names before symbolic parsing, preserve the configured BEAF/raw/exact notation, add Unicode and compact-exponent styles, and support localized decimal/group separators and optional leading plus in formatWith/compileFormatter.
- Keep the existing persistence formats, leaderboard projections, and public APIs. API, math and format metadata advance; storage and leaderboard versions remain unchanged.
- Both stock Luau analyzers pass the modular entry point; the unmodified stock new solver's whole-file standalone complexity limit remains. Studio/live persistence remain release gates.

## 5.3.0-rc.4 · 25 December 2026
- Fix critical oversized BEAF canonical serialization: preserve compact short runs when expanding them would exceed the parser byte limit. Existing readable canonical payloads retain their bytes.
- Replace the flat row parser's per-field substring/pattern work with a single numeric scan, preserving the extended stack grammar and resource limits.
- Prove componentwise Knuth-arrow comparisons, including the base-two height-two plateau and the four-coordinate copilot identity, without making unsupported total-order claims.
- Bound narrow formatting work and cache two immutable exact/tower results with bounded admission.
- Preserve approximation metadata in Compact and batch arithmetic; reject unsupported Compact save inputs before accessing fields.
- Reorganize the standalone into 35 ordered development sections, with deterministic generation and a byte-for-byte synchronization check.
- Update the historical dense allocation regression to exercise compressed coordinates and the actual hard logical bound.
- Keep public APIs, storage versions and runtime deployment unchanged. Deploy updated readers before emitting the newly supported large AL5 packets.
- Stock whole-file new-solver complexity and live Studio/DataStore verification remain release gates.

## 5.3.0-rc.3 · 25 December 2026
- Preserve finite product factors across exact promoted reciprocal pairs and use scaled binary accumulation for native temporary overflow/underflow.
- Reject unsupported binary and leaderboard writer inputs instead of silently persisting NaN; reject hostile record metatables in checked restore and binary paths.
- Add precise type annotations to internal module boundaries, resolving cascaded diagnostics under an expanded-budget new solver while retaining the original whole-module strict mode and old-solver pass.
- Run the 50-million-check expanded deterministic campaign and add product-cancellation and save-integrity stress tests.
- Keep the public API, AP/AX/AS and AL wire formats, compressed coordinate limits, BEAF grammar and display output unchanged.
- Stock new-solver whole-file analysis budget and live Studio/DataStore verification remain release gates.

## 5.3.0-rc.2 · 24 December 2026

- Added grouped positive-integer powers to the stack parser. Extended bounded decimal reduction to nested powers, nested coordinates and large integer bases. Kept one-based exactTerm and whole-row evaluateExact distinct.
- Added numerical coordinate equivalence across runs and trailing ones. Extended partial comparisons to certified base-ten towers and Adaptive row graphs. Indeterminate comparisons remain explicit.
- Expanded AL5 ranking, separated the upper interval from equal-value decisions and preserved reads of previous unranked packets. Added the Saturated field to lbinfo. Score-only recovery remains lossy.
- Added adaptive run encoding for eligible dense AL4 inputs. Short runs now decode to canonical coordinates. Preserved the existing binary tags and old reader fixtures.
- Added direct small-integer AL4 writes, small-row numerical projection, bounded compact-row caching and repeated-coordinate fast paths. Shared frequently used built-ins across the standalone module.
- Unified explicit positive precision for modern display styles. Added grouped exponents to comma display, retained symbolic input in BEAF, raw and exact display paths and removed the redundant legacy standard renderer.
- Added Version alongside VERSION and corrected the stale release ID. Kept candidate status. Added regression, reference, migration, adversarial, memory and timing scripts.

### Verification and compatibility

- 10.3 million recorded assertions passed; 86 CLI test groups passed; see the [rc.2 QA report](benchmarks/results/v5.3.0-rc.2-summary.md).
- Roll out rc.2 readers before writers. Existing AL2/AL3/AL4 and old AL5 U packets remain readable; older readers may reject new runs, syntax or projections.
- Still a release candidate: actual Studio/live DataStore checks and whole-file default type analysis remain outstanding.

## 5.3.0-rc.1

Release candidate for testing.

- Extended BEAF parser with explicit stack, nested rows, right-associated powers, widened literals and compressed repetitions.
- Added AL5 row leaderboard encoding and decoding, revision validation, explicit unranked status and exact maximum selection on score ties.
- Preserved ordinary AL3/AL4 writers and AL2/AL3/AL4 readers; optimized bounded AL3 integer paths.
- Reduced redundant native module transfers to fit CLI compilation budget.
- Recorded 61.1 million successful assertions and comparative CLI benchmarks.

Compatibility: raw brace strings can now decode as rows instead of ordinary values. Deploy readers first. Score collisions remain possible. Default full-module analyzer complexity, flat-row parse regression and real Roblox deployment validation remain open.

See [BEAF](docs/BEAF.md), [AL5](docs/AL5.md) and [QA results](benchmarks/results/v5.3.0-rc.1-summary.md).
