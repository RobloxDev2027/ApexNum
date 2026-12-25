# Serialization — v5.5.0-rc.1

| Format | Writer | Reader | Contents |
|---|---|---|---|
| AL2 | Historical | `lbtrydecode` | Legacy packets |
| AL3 | `lbencode(value)` | `lbtrydecode` | Numeric storage text and checksum |
| AL4 | `lbencodeCompact(value)` | `lbtrydecode` | Printable binary, including eligible compressed coordinates |
| AL5 | `lbencodeRow(row, revision)` | `lbdecodeRow(score, payload, expectedRevision)` | Canonical symbolic row, revision, projected score or U, checksum |

Both generic encoders dispatch parsed rows and raw brace strings to AL5 (default revision 1). The explicit legacy `lbencode(value, kind)` typed Save wrapper uses placeholder score zero; its payload is not a ranked numeric packet.

## Ordinary round trips

```luau
local A = require(game.ReplicatedStorage.ApexNum)
local value = A.new("1.5e8194723663")
local score, payload = A.lbencode(value)
local decoded, reason = A.lbtrydecode(score, payload)
assert(decoded, reason)
assert(A.structuralEq(value, decoded))

local compactScore, compactPayload = A.lbencodeCompact(value)
local compactValue, compactReason = A.lbtrydecode(compactScore, compactPayload)
assert(compactValue, compactReason)
assert(A.structuralEq(value, compactValue))
print(#payload, #compactPayload)
```

`lbtrydecode` returns nil and a reason on invalid input; the legacy `lbdecode` normally returns a NaN sentinel for invalid packets. `lbvalidate(score,payload)` validates a pair, and `lbvalidateScore(score)` checks whether a score is a safe finite integer. Numeric scores are limited to ±9,007,199,254,740,991.

## AL5 row round trip

```luau
local B = A.BEAF
local row = assert(B.parse("{3,{2,3}}"))
local score, payload, status = A.lbencodeRow(row, 2)
local restored, reason, revision = A.lbdecodeRow(score, payload, 2)
assert(restored, reason)
assert(revision == 2 and A.structuralEq(row, restored))
print(B.toString(restored), score or status)
```

AL5 unranked status means nil score, not zero. Retain the payload in a normal DataStore. Scores may collide; only payloads preserve the representation. Numeric and row streams must be separate. Checksums detect accidental corruption; they are not authentication. Use the [AL5 protocol](AL5.md) for rank boundaries and tie resolution.

## AL4 compression and migration

rc.2 can choose run encoding even for shorter eligible dense inputs. In the repeated-limb fixture, depth 16 changed from 40 to 21 bytes and depth 63 from 96 to 21 bytes. Maximum compressed depth is 3 quadrillion; see [limb limits](Limits.md). These are particular measured payloads, not guaranteed sizes for arbitrary coordinates.

Deploy current readers before enabling current writers. Preserve the original score and payload, check decoded structural equality and explicitly re-encode to migrate. Old AL5 U packets remain valid with nil score. Old AL2 readers are retained; rc.2 did not add a separate AL2 fixture corpus. Rollback to rc.1 may require retaining rc.1-format backups. No automatic store migration or cross-store transaction is provided.

## Other persistence APIs

- `toString` / `fromString`: structural ordinary numeric text; use `BEAF.parse` for symbolic rows.
- `Binary.pack` / `Binary.unpack`: binary representation with validation.
- `lbpack` / `lbunpack`: combined leaderboard packet.
- `lbencodeMax`: pure numeric or row maximum selection with explicit failure reason; `encodeMax` and `updateMax` remain numeric only.
- `Save.pack` / `Save.unpack`: typed records.

[Recorded QA](../benchmarks/results/v5.5.0-rc.1-summary.md)

## Checked inputs

Binary pack and Save.restore return nil and a reason for invalid or unsupported values. Binary writers reject foreign/metatable-backed impostors before reading numerical fields. Numeric leaderboard writers reject unsupported input types instead of encoding them as NaN; explicitly supplied NaN remains supported. The canonical AL3, AL4, AL5 and AS1 encodings are unchanged.

Canonical serialization prevents oversized canonical row expansion by preserving compact short runs when ordinary rendering would exceed the one-megabyte parse limit. Existing readable canonical packets remain compatible; current readers are required for newly supported large AL5 packets.
