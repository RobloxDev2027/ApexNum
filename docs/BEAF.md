# BEAF — v5.5.0-rc.1

## Exact coordinates and whole rows

```luau
local A = require(game.ReplicatedStorage.ApexNum)
local B = A.BEAF
local row = assert(B.parse("{3,{2,3}}"))
local first, firstError = B.exactTerm(row, 1)
local second, secondError = B.exactTerm(row, 2)
local whole, rowError = B.evaluateExact(row)
assert(first and second and whole, firstError or secondError or rowError)
print(first, second, whole) -- 3 8 6561

local power = assert(B.parse("{{2,3}^2^2}"))
local digits = B.exactTerm(power, 1)
print(digits) -- 4096
```

Indices start at 1. The first row represents 3 raised to the power 8. The second contains a single term equal to 8 raised to the power 4. Exact methods return decimal strings plus an optional error. A direct print of all returned values can include nil on success. Assigning the first result to a local or wrapping the call in another pair of parentheses prints just the digits.

## BEAF methods

| Method | Use |
|---|---|
| B.parse(text) | Read an immutable symbolic row with Length and Runs. Invalid input returns nil. |
| B.term(row, i) | Read the stored spelling of the term at a logical index. |
| B.at(row, i) | Read a certified safe positive integer, if available. |
| B.exactTerm(row, i) | Evaluate a single coordinate within the work budget. |
| B.evaluateExact(row) | Request decimal digits for the entire integer. An unresolved result carries a reason. |
| B.evaluate(row) | Request a numerical ApexNum value. Layered or approximate arithmetic can apply. |
| B.evaluateApprox(row) | Explicitly project certified simple symbolic coordinates; promoted results are marked approximate. |
| B.resolve(row) | Return the numerical result if available, otherwise the symbolic row. |
| B.compare(a,b) | Return −1, 0, 1 or nil plus a reason. Never interpret nil as equality. |
| A.structuralEq(a,b) | Check representation and spelling independently of mathematical reduction. |
| B.toString(row) | Serialize the normalized row without evaluating its coordinates. |
| B.format(row,width) | Request a bounded label. A short B label reports logical length. |

## Grammar and limits

A row is a nonempty comma-separated list of positive integers, nested rows or powers. Parentheses group one expression. The caret associates to the right. A trailing *count repeats the whole term. Whitespace between tokens is optional. Whitespace inside a numeral, zero, negative signs, decimals, empty fields and leading zeroes are rejected. The existing special form {a,b [2] 2} for b at least 3 reduces to b copies of a. This is a limited linear Bowers implementation with ApexNum extensions. General multidimensional arrays are outside its scope.

The identity {a}=a and the rule {a,b}=a^b determine the small cases. In {a,b,r}, r counts up-arrows. A leading 1 reduces to 1. A second coordinate of 1 returns the base. Terminal ones beyond the second position are neutral. A row that starts with 2,2 reduces to 4. The numerical evaluator applies a bounded linear recurrence for longer rows. Nested group parsing uses an explicit stack. The evaluator can decline work even for finite expressions.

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

A.setCoordLimbLimit(nil) removes the configurable limit. Hard limits remain. Only compressed logical depth was tested at three quadrillion. Canonical serialization preserves normal row spelling and compacts short repeated runs if their expanded spelling would exceed the one-megabyte parser boundary. The parser and AL5 still have separate byte budgets, so a maximally sized expression may lack room for the AL5 header. Preserve symbolic data with B.parse before evaluating it. Ordinary fromString can reduce the expression irreversibly.

## Formatting

A.format(text,3,"beaf",80) keeps caret and parenthesis spelling. Pass a Row directly to keep its structure across display styles. Raw and exact return complete structural text and may exceed the display budget. Standard display can reduce brace strings. For example, {1,2,3,4,5,6,7,8,9,10} evaluates to 1. Use A.formatBEAF(row) for the full row and B.format(row,width) for a width-limited label.

An explicit positive precision requests significant digits for the modern suffix and HUD styles. A missing precision keeps their previous default of up to two decimal places. Explicit zero keeps whole-coefficient rounding. Exact decimal rounding options are implemented by Scientific.format and the standard/scientific formatWith path. For 1.234567e1000 with precision 3 and width 80, standard and metric give 1.23e1000, extended gives 12.3TTrTg and comma gives 1.23e1,000. A narrow budget can force a shorter fallback. Use listFormats() for the 20 style names.

## Explicit numerical approximation

```luau
local B = require(game.ReplicatedStorage.ApexNum).BEAF
local row = assert(B.parse("{10^10000}"))
local value, reason = B.evaluateApprox(row)
assert(value, reason)
```

`evaluateApprox` is opt-in. It projects certified simple rows into the finite layered representation, explicitly marking promoted results approximate. It can decline unsupported coordinates or ranks. `parse`, `evaluateExact`, `evaluate` and `resolve` retain their existing symbolic behavior. Preserve the original row for exact storage.

## Proven comparisons

For positive integer bases and heights at least two, three-coordinate Knuth-arrow rows can be compared when all three certified safe coordinates are componentwise ordered. Rank changes at base two and height two are an equality plateau. The literal four-field reduction `{b,2,1,2} = {b,b,b}` also participates in these proofs.

```luau
local B = require(game.ReplicatedStorage.ApexNum).BEAF
local a = assert(B.parse("{2,100,2}"))
local b = assert(B.parse("{2,101,2}"))
print((B.compare(a,b))) -- -1
print((B.compare(assert(B.parse("{3,2,1,2}")), assert(B.parse("{3,3,3}"))))) -- 0
```

The componentwise proof also accepts certified decimal coordinates beyond 2^53 and bounded certified powers of ten, without converting them to rounded binary64 coordinates. This does not assign a total order or invent scores for unresolved rows. Cross-coordinate comparisons without a proof remain indeterminate.

## How AL5 ordering works

Exact positive integers use the existing numerical projection. Some distinct integers share a score. The secondary comparison checks decimal digits. Larger supported base-ten expressions use a bounded rank and height key. At rank r, write H_r(h) for 10 with r up-arrows followed by h. H_r(2) reduces to H_(r−1)(10) for r above 1. At r at least 2 the maximum admitted height is 10↑↑3. It is below H_r(10), so H_r(height) is below H_(r+1)(3). This separates the admitted rank intervals. Positive decimal powers up to 10^(10^10) use the same boundary. Oversized key coordinates saturate at the safe integer limit in the score and retain their certified digits or exponent for comparison.

For base 10 with prime at least 3, four or more active fields and all coordinates certified in the safe range, the projection uses one upper interval. Under the linear recurrence, with prime 2 the last higher pilot reduces to at least H_10(10). With prime at least 3, the final reduction of a higher pilot places a copilot of at least that size in the rank position. This exceeds the admitted three-field rank range. The separate small case {10,2,1,2} reduces to {10,10,10}.

The upper interval has score 9007199254740990. Check A.lbinfo(row).Saturated. This interval supplies no relative ordering within it. Different upper rows can return nil and indeterminate from B.compare. Other unresolved rows can still return nil and unranked from lbencode. Never substitute zero, expression length or a textual sort. No complete comparison theorem for arbitrary BEAF expressions is claimed.

The linear notation reference is [Jonathan Bowers, Array Notation](https://polytope.net/hedrondude/array.htm). The grouped grammar, work limits and score projections are specific to ApexNum.

See [AL5 protocol](AL5.md), [limb limits](Limits.md), and [recorded verification](../benchmarks/results/v5.5.0-rc.1-summary.md).
