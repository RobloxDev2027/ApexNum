# Changelog

## 5.3.0-rc.1

Release candidate for testing.

- Extended BEAF parser with explicit stack, nested rows, right-associated powers, widened literals and compressed repetitions.
- Added AL5 row leaderboard encoding and decoding, revision validation, explicit unranked status and exact maximum selection on score ties.
- Preserved ordinary AL3/AL4 writers and AL2/AL3/AL4 readers; optimized bounded AL3 integer paths.
- Reduced redundant native module transfers to fit CLI compilation budget.
- Recorded 61.1 million successful assertions and comparative CLI benchmarks.

Compatibility: raw brace strings can now decode as rows instead of ordinary values. Deploy readers first. Score collisions remain possible. Default full-module analyzer complexity, flat-row parse regression and real Roblox deployment validation remain open.

See [BEAF](docs/BEAF.md), [AL5](docs/AL5.md) and [QA results](benchmarks/results/v5.3.0-rc.1-summary.md).
