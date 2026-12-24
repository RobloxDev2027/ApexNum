# Limb limits — v5.3.0-rc.2

| Boundary | Value |
|---|---:|
| Default logical entries per row or coordinate | 1,024 |
| Hard logical limit for compressed runs | 3,000,000,000,000,000 |
| Distinct outer runs | 65,536 |
| Simultaneously open frames including grouped powers | 8,192 |
| Extended parser atom budget | 262,144 |
| Digits in one literal or certified result | 10,000 |
| Input bytes or total AL5 packet bytes | 1,048,576 each |
| Longer linear numerical reduction | 64 fields and 64 steps |

A.setCoordLimbLimit(nil) removes the configurable limit. Hard limits remain. Only compressed logical depth was tested at three quadrillion. The parser and AL5 have separate byte budgets, so a maximally sized expression may lack room for the AL5 header. Preserve symbolic data with B.parse before evaluating it. Ordinary fromString can reduce the expression irreversibly.

## Capped and uncapped examples

```luau
local A = require(game.ReplicatedStorage.ApexNum)
local previous = A.getCoordLimbLimit()

local ok, why = pcall(function()
    assert(A.setCoordLimbLimit(1024))
    assert(A.repeatedCoord(100, 1024))
    assert(A.repeatedCoord(100, 1025) == nil)

    assert(A.setCoordLimbLimit(nil))
    local max = A.MAX_COMPRESSED_LIMBS
    local coord = assert(A.repeatedCoord(100, max))
    local value = A.fromRecursiveLayer(coord, 100)
    assert(A.isFinite(value) and #value.Layer == max)
    assert(value.Layer[max] == 100)

    local score3, packet3 = A.lbencode(value)
    local score4, packet4 = A.lbencodeCompact(value)
    assert(A.structuralEq(value, assert(A.lbtrydecode(score3, packet3))))
    assert(A.structuralEq(value, assert(A.lbtrydecode(score4, packet4))))
    print(#packet3, #packet4) -- 59 30
    assert(A.repeatedCoord(100, max + 1) == nil)
end)
assert(A.setCoordLimbLimit(previous))
assert(ok, tostring(why))
```

The configurable policy is shared by the required module. Change it only in controlled initialization or isolated tests, never leave it changed after a test. Physical codec bounds are independent; the decoder can restore a packet that exceeds the current construction policy. Do not iterate or materialize the entire compressed coordinate.

| Logical depth | rc.1 AL4 bytes | rc.2 AL4 bytes |
|---:|---:|---:|
| 2 | 21 | 21 |
| 16 | 40 | 21 |
| 63 | 96 | 21 |
| 64 | 21 | 21 |
| 1,024 | 22 | 22 |
| 3,000,000,000,000,000 | 30 | 30 |

At maximum depth AL3 remained 59 bytes, AL4 remained 30 bytes and depth plus one was rejected. The 16-limb case used 47.5% fewer bytes. The new run encoder compares candidate lengths for eligible dense inputs. Legacy short dense packets still decode. Install rc.2 readers first because rc.1 cannot read the new short runs, grouped syntax or newly scored AL5 projections.

[QA verification](../benchmarks/results/v5.3.0-rc.2-summary.md) · [BEAF](BEAF.md)
