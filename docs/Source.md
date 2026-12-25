# ApexNum engine architecture

ApexNum v5.5 has 33 real, independently typed component installers. The dynamic shared kernel registry and 68 redundant handoff aliases were replaced by explicit typed component imports and outputs. The optimized standalone uses a lexical link of the same installer bodies, with immutable local kernel bindings and no component-call or import-table overhead. Components retain local hot-path bindings. The public API table is initialized once in ordered dependency order; the mutable representation state and policy are shared within one engine instance, not across independent instances.

## Development and deployment

- `engine/Types.luau` defines the public types.
- `engine/Bootstrap.luau` initializes the shared API table and built-in function bindings.
- `engine/manifest.json` defines the dependency order and explicit imported/exported kernels.
- `engine/Main.luau` is the modular CLI entry point.
- `ApexNum.luau` is the deterministic standalone build, lexically linked from the same installers without runtime requires, installer calls or import tables.
- The standalone Roblox model embeds the generated standalone. The optional modular model contains the same 33 components plus Types and Bootstrap as ModuleScript children, with Roblox Instance requires.

```sh
python3 tools/build.py
python3 tools/build.py --check
python3 tools/build_models.py
luau-analyze engine/Main.luau
luau-analyze --solver=old engine/Main.luau
luau-compile --codegen -O2 ApexNum.luau
```

Edit the real component files; the build verifies dependency ownership and generates both entry points. The previous ordered source fragments are superseded.

| Group | Responsibility |
|---|---|
| Config, Coordinates, Values, Parse, Construct, Inspect | Representation and normalization |
| Compare, Logarithms, Arithmetic, Integers, Powers, Special, Hyper | Numerical kernels |
| Strings, Display, Format, Fast | Presentation and trusted operations |
| Diagnostics, Leaderboard, Batch, Validate, SelfCheck, Benchmarks, Mutable, Release | Integration and verification |
| Exact, Compact, Bowers, Binary | Exact arithmetic, BEAF, packed persistence |
| Scientific Decimals and Ordinals, Adaptive, Save, Precision Contexts | Advanced and symbolic arithmetic |

Both unmodified stock strict Luau analyzers pass the modular entry point and dependencies. The generated standalone passes stock old strict analysis and native compilation; the stock new whole-file constraint budget is still exceeded. The lexical standalone also produces unresolved types in diagnostic extended-budget new analysis. The modular source, rather than a patched analyzer, is the strict new-solver verification target. No modified analyzer or relaxed strict mode is required by the modular source. Actual Roblox Studio deployment remains to be validated.
