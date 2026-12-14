--!optimize 2
--!native

--[[
    ApexNum v3.2.0 "PrecisionCore"
    =====================

    Clean production rewrite of ApexNum. v1 deliberately removes the v0.x
    compatibility surface and keeps one canonical implementation for every
    feature:

      * plain-table standard values; optional compact buffer and rational namespaces
      * immutable copy-on-write recursive coordinates
      * arbitrary finite coordinate depth with a configurable memory guard
      * native-number fast paths throughout arithmetic/comparison/formatting
      * recursive layer + hyper-rank/count hierarchy
      * one exact AP2 string format with run-length encoded coordinate limbs
      * one display formatter engine
      * one leaderboard system: safe exact-integer score + lossless payload
      * validation, structural equality, self-check, mutation helpers
      * canonical two-argument scientific constructor: new(mantissa, exponent)
      * production math helpers, batch operations, compiled formatters
      * Math4 continuous-hyper + correctness pass for decimal heights and edge cases
      * SpeedCore3 call-dispatch pass: mixed native/value fast paths + trusted Fast API
      * NestedHyper symbolic recursive-height pentation/hyperoperation support
      * SpeedCore: zero-avoidable-overhead trusted/native hot paths
      * SpeedCore2: cached constants, dispatch-free log kernels, fixed-rank native compression
      * SpeedCall: allocation-free mixed native/value paths and trusted Fast surface
      * TurboCore: direct plain-value kernels + allocation-free mutable number operations
      * stable log1p/expm1, rem/divmod, gcd/lcm, parity, means, combinatorics
      * complete mutating arithmetic helpers and diagnostics

    VALUE MODEL
    -----------
      Sign   : -1 / 0 / 1
      Mag    : non-negative scalar magnitude
      Flags  : reciprocal / approximate bits
      Layer  : frozen recursive coordinate
      Rank   : frozen recursive hyperoperation-rank coordinate
      Count  : frozen recursive integer height-minus-one coordinate
      Phase  : fractional hyper-height phase in [0,1)

    Recursive coordinate C({m,d,q,...}):
      {m}       = m
      {m,d}     = apply x -> 10^x, d times, starting from m
      {m,d,q}   = depth d is itself interpreted recursively by q
      ...       = finite recursion to any limb count allowed by memory/guard

    LEADERBOARD v2
    --------------
    lbscore() returns an EXACT Luau safe integer in [-2^53+1, 2^53-1].
    This is intentionally much lower than int64's backend ceiling: using only
    exact f64 integers removes the old 1024-quantum scheme entirely.

    lbencode() returns:
        score, payload

      score   -> OrderedDataStore
      payload -> normal DataStore

    The score is a monotonic non-inverting projection. Extremely close gigantic
    values can collide because a finite leaderboard domain cannot injectively
    represent an unbounded ApexNum domain. The payload is lossless and bound to
    the score by two independent 32-bit checksums. lbdecode(score,payload)
    reconstructs the exact structural ApexNum.

    AP2 EXACT STRING
    ----------------
      AP2|sign|flags|mag|phase|layer|rank|count

    Coordinates use compact run notation. Example:
      10,1000*255
    means 10 followed by 255 limbs equal to 1000. This makes large repeated
    stress/progression coordinates dramatically smaller and faster to store.
]]

local ApexNum = {}

ApexNum.VERSION = "3.2.0"
ApexNum.API_VERSION = 5
ApexNum.STORAGE_VERSION = 2
ApexNum.MATH_VERSION = 7
ApexNum.HIERARCHY_VERSION = 2
ApexNum.STRING_VERSION = 3
ApexNum.FORMAT_VERSION = 8
ApexNum.LB_VERSION = 2
ApexNum.REPRESENTATION = "layered-f64"
ApexNum.RELEASE_ID = "2026121401"
ApexNum.USES_TABLE_VALUES = true
ApexNum.USES_METATABLES = false
ApexNum.USES_BUFFERS = false -- standard AP2 values remain buffer-free
ApexNum.HAS_COMPACT_BUFFERS = true
ApexNum.COORDINATES_COPY_ON_WRITE = true
ApexNum.COORDINATES_FROZEN = true
ApexNum.PERFORMANCE_VERSION = 24
ApexNum.MATH_CORRECTNESS_VERSION = 17
ApexNum.VALIDATION_VERSION = 8

local MIN_NORMAL = 2.2250738585072014e-308
local MAX_SAFE_INTEGER = 9007199254740991
local DEFAULT_COORD_LIMB_LIMIT = 1024
local activeCoordLimbLimit: number? = DEFAULT_COORD_LIMB_LIMIT
local MAX_NATIVE_EXP = 308.25471555991675
local EXP_LIMIT = 9e15
local LOG10_EXP_LIMIT = math.log10(EXP_LIMIT)
local ADDITION_CUTOFF = 16
local FLOAT_EPSILON = 2.220446049250313e-16
local MAX_PARSE_COORD_LIMBS = 1000000
local MAX_EXPLICIT_ITERATIONS = 10000
local MAX_CONTINUOUS_EXPLICIT_STEPS = 64
local MAX_CONTINUOUS_RANK = 64
local CONTINUOUS_EPSILON = 1e-12
local LN10 = math.log(10)
local LN2 = math.log(2)
local INV_LN10 = 1 / LN10
local LOG10_2 = math.log10(2)
local LOG10_MAX_SAFE_INTEGER = math.log10(MAX_SAFE_INTEGER)
local HUGE = math.huge

ApexNum.MAX_SAFE_INTEGER = MAX_SAFE_INTEGER
ApexNum.DEFAULT_COORD_LIMB_LIMIT = DEFAULT_COORD_LIMB_LIMIT
ApexNum.EXP_LIMIT = EXP_LIMIT
ApexNum.MAX_PARSE_COORD_LIMBS = MAX_PARSE_COORD_LIMBS
ApexNum.MAX_EXPLICIT_ITERATIONS = MAX_EXPLICIT_ITERATIONS
ApexNum.MAX_CONTINUOUS_EXPLICIT_STEPS = MAX_CONTINUOUS_EXPLICIT_STEPS
ApexNum.MAX_CONTINUOUS_RANK = MAX_CONTINUOUS_RANK
ApexNum.CONTINUOUS_HYPER_MODE = "recursive-anchor"

local FLAG_RECIPROCAL = 0x01
local FLAG_APPROXIMATE = 0x02
local VALID_FLAG_MASK = bit32.bor(FLAG_RECIPROCAL, FLAG_APPROXIMATE)

local band = bit32.band
local bor = bit32.bor
local bnot = bit32.bnot

local abs = math.abs
local floor = math.floor
local ceil = math.ceil
local max = math.max
local min = math.min
local log10 = math.log10
local clamp = math.clamp

local typeof_ = typeof
local tonumber_ = tonumber
local tostring_ = tostring

local sfind = string.find
local ssub = string.sub
local sbyte = string.byte
local slower = string.lower
local sformat = string.format
local sgsub = string.gsub

local tcreate = table.create
local tconcat = table.concat
local tfreeze = table.freeze
local tisfrozen = table.isfrozen

-- Forward-declared display suffix lookup so the fast human parser can use it.
local SUFFIX_TO_GROUP: {[string]: number} = {}

export type Coord = {number}
local VALUE_TOKEN = tfreeze({})

export type Value = {
	__ApexNum: true,
	__ApexToken: any,
	Sign: number,
	Mag: number,
	Flags: number,
	Layer: Coord,
	Rank: Coord,
	Count: Coord,
	Phase: number,
}
local NESTED_HYPER_TOKEN = tfreeze({})
export type NestedHyper = {
	__ApexNestedHyper: true,
	__ApexNestedToken: any,
	Base: Value,
	Rank: Value,
	Height: any,
	Depth: number,
}
export type Input = number | string | Value
export type NestedInput = Input | NestedHyper
export type FormatOptions = {
	Style: string?,
	Notation: string?,
	Places: number?,
	Precision: number?,
	MaxChars: number?,
}

-- Coordinate arrays are immutable/copy-on-write. Values can share them safely,
-- making clones and sign-only transforms O(1) in coordinate limb count.
local EMPTY_COORD: Coord = tfreeze({}) :: any
local SMALL_COORDS: {Coord} = tcreate(256)
for i = 1, 256 do
	SMALL_COORDS[i] = tfreeze({i}) :: any
end

local COORD_1 = SMALL_COORDS[1]
local COORD_2 = SMALL_COORDS[2]

local function isNan(x: number): boolean
	return x ~= x
end

local function isInf(x: number): boolean
	return x == HUGE or x == -HUGE
end

local function trim(s: string): string
	local first = 1
	local last = #s
	while first <= last do
		local b = sbyte(s, first)
		if b > 32 then break end
		first += 1
	end
	while last >= first do
		local b = sbyte(s, last)
		if b > 32 then break end
		last -= 1
	end
	if first == 1 and last == #s then return s end
	if first > last then return "" end
	return ssub(s, first, last)
end

local function log1pStable(x: number): number
	local u = 1 + x
	if u == 1 then return x end
	if abs(x) > 0.5 then return math.log(u) end
	return math.log(u) - ((u - 1) - x) / u
end

local function expMinusOne(x: number): number
	if abs(x) < 0.001 then
		return x * (1 + x * (0.5 + x * (1/6 + x * (1/24 + x * (1/120 + x/720)))))
	end
	local u = math.exp(x)
	if abs(x) > 0.5 then return u - 1 end
	return (u - 1) * (x / math.log(u))
end

local function snapSafeInteger(x: number): number
	if isNan(x) or isInf(x) or abs(x) > MAX_SAFE_INTEGER then return x end
	local nearest = math.round(x)
	local tolerance = max(1, abs(x)) * FLOAT_EPSILON * 4
	if abs(x - nearest) <= tolerance then return nearest end
	return x
end

local function compressionApproxFlag(original: number, logarithm: number): number
	local reconstructed = 10 ^ logarithm
	return if reconstructed == original then 0 else FLAG_APPROXIMATE
end

function ApexNum.setCoordLimbLimit(limit: number?): boolean
	if limit == nil then
		activeCoordLimbLimit = nil
		return true
	end
	if typeof_(limit) ~= "number" or isNan(limit) or isInf(limit) or limit < 1 or limit ~= floor(limit) then
		return false
	end
	activeCoordLimbLimit = limit
	return true
end

function ApexNum.getCoordLimbLimit(): number?
	return activeCoordLimbLimit
end

local function freezeOwnedCoord(c: Coord): Coord
	if #c == 0 then return EMPTY_COORD end
	return tfreeze(c) :: any
end


local function coordIsZero(c: Coord): boolean
	return #c == 0
end

local function coordDirect(n: number): Coord
	if n <= 0 or isNan(n) then return EMPTY_COORD end
	if n == HUGE then return tfreeze({MAX_NATIVE_EXP, 1}) :: any end
	n = abs(n)

	if n <= 4096 and n == floor(n) then
		local existing = SMALL_COORDS[n]
		if existing then return existing end
		local direct = tfreeze({n}) :: any
		SMALL_COORDS[n] = direct
		return direct
	end

	if n > MAX_SAFE_INTEGER then
		return tfreeze({log10(n), 1}) :: any
	end
	return tfreeze({n}) :: any
end

local function collapseCoordPair(seed: number, depth: number): number?
	if depth ~= floor(depth) or depth < 0 or depth > 64 then return nil end
	local value = seed
	local remaining = depth
	while remaining > 0 do
		if value > LOG10_EXP_LIMIT then return nil end
		local raised = 10 ^ value
		if isInf(raised) or raised > MAX_SAFE_INTEGER then return nil end
		value = raised
		remaining -= 1
	end
	if value > MAX_SAFE_INTEGER then return nil end
	return snapSafeInteger(value)
end

-- Canonicalize an already validated/owned coordinate in one backward pass.
-- Only the deepest suffix can collapse into a direct safe integer; once one
-- pair can no longer collapse, every earlier prefix remains recursive.
local function coordCanonicalizeOwned(out: Coord, count: number): Coord
	if count <= 0 then return EMPTY_COORD end
	if count == 1 then return coordDirect(out[1]) end

	local tail = out[count]
	local collapseStart = count
	for i = count - 1, 1, -1 do
		local collapsed = collapseCoordPair(out[i], tail)
		if collapsed == nil then break end
		tail = collapsed
		collapseStart = i
	end

	if collapseStart == 1 then return coordDirect(tail) end
	if collapseStart < count then
		local compact: Coord = tcreate(collapseStart)
		table.move(out, 1, collapseStart - 1, 1, compact)
		compact[collapseStart] = tail
		return freezeOwnedCoord(compact)
	end
	return freezeOwnedCoord(out)
end

local function coordSanitizeImpl(c: Coord, trustFrozen: boolean): Coord
	if trustFrozen and tisfrozen(c) then return c end

	local count = #c
	if count <= 0 then return EMPTY_COORD end

	while count > 0 do
		local v = c[count]
		if typeof_(v) == "number" and not isNan(v) and abs(v) > 0 then break end
		count -= 1
	end
	if count == 0 then return EMPTY_COORD end

	if count == 1 then
		local v = c[1]
		if typeof_(v) ~= "number" or isNan(v) or v < 0 then return EMPTY_COORD end
		if v == HUGE then v = 1.7976931348623157e308 end
		return coordDirect(v)
	end

	local out: Coord = tcreate(count)
	for i = 1, count do
		local v = c[i]
		if typeof_(v) ~= "number" or isNan(v) or v < 0 then
			return EMPTY_COORD
		end
		out[i] = if v == HUGE then 1.7976931348623157e308 else abs(v)
	end

	return coordCanonicalizeOwned(out, count)
end

local function coordSanitize(c: Coord): Coord
	return coordSanitizeImpl(c, true)
end

local function coordSanitizeExternal(c: Coord): Coord
	return coordSanitizeImpl(c, false)
end

-- Public recursive constructors use this path so validation + canonicalization
-- happen in one traversal even for 100K+ limb stress values.
local function coordSanitizeExternalChecked(c: any, trackFlags: boolean?): (Coord?, number?)
	if type(c) ~= "table" then return nil, nil end

	local count = #c
	if activeCoordLimbLimit ~= nil and count > activeCoordLimbLimit then return nil, nil end
	local plain = getmetatable(c) == nil
	local original = count
	if count == 0 then
		if plain and next(c) ~= nil then return nil,nil end
		return EMPTY_COORD,0
	end
	while count > 0 do
		local v = c[count]
		if type(v) ~= "number" or isNan(v) or isInf(v) or v < 0 then return nil, nil end
		if v > 0 then break end
		count -= 1
	end
	-- Validate the entire key set, including keys beyond the array boundary.
	if count <= 1 or count ~= original then
		if plain then
			local seen = 0
			for k in c do
				seen += 1
				if seen > original or k ~= seen and (type(k) ~= "number" or k < 1 or k > original or k ~= math.floor(k)) then return nil,nil end
			end
			if seen ~= original then return nil,nil end
		end
		if count == 0 then return EMPTY_COORD,0 end
		if count == 1 then
			local v = c[1]
			if type(v) ~= "number" or not (v >= 0 and v < HUGE) or v ~= math.floor(v) then return nil,nil end
			local direct = coordDirect(v)
			if activeCoordLimbLimit and #direct > activeCoordLimbLimit then return nil,nil end
			return direct,nil
		end
	end
	local out: Coord = tcreate(count)
	local firstApprox = count + 1
	if plain and count == original then
		local seen = 0
		for i,v in c do
			seen += 1
			if seen > count or i ~= seen and (type(i) ~= "number" or i < 1 or i > count or i ~= math.floor(i)) then return nil,nil end
			if type(v) ~= "number" or not (v >= 0 and v < HUGE) then return nil,nil end
			if trackFlags and i < firstApprox and (v > MAX_SAFE_INTEGER or v ~= math.floor(v)) then firstApprox = i end
			out[i] = v
		end
		if seen ~= count then return nil,nil end
	else
		for i=1,count do
			local v = c[i]
			if type(v) ~= "number" or not (v >= 0 and v < HUGE) then return nil,nil end
			if trackFlags and (v > MAX_SAFE_INTEGER or v ~= math.floor(v)) then
				firstApprox,trackFlags = i,false
			end
			out[i] = v
		end
	end
	if out[count] ~= floor(out[count]) or out[count] > MAX_SAFE_INTEGER then return nil, nil end

	local canonical = coordCanonicalizeOwned(out, count)
	local canonicalLen = #canonical
	if canonicalLen > 0 and canonical[canonicalLen] ~= floor(canonical[canonicalLen]) then return nil, nil end
	if activeCoordLimbLimit ~= nil and canonicalLen > activeCoordLimbLimit then return nil, nil end
	-- A collapsed suffix ends in a checked safe integer.
	return canonical, if firstApprox < canonicalLen then FLAG_APPROXIMATE else 0
end

local function coordFromNumber(n: number): Coord
	if isNan(n) or n <= 0 then return EMPTY_COORD end
	return coordDirect(n)
end

local function coordToNumber(c: Coord): number?
	local len = #c
	if len == 0 then return 0 end
	if len == 1 then return c[1] end
	return nil
end

-- Slots hold weak references to coordinates. Each ring grows only as entries arrive.
local limbCache = {
	epoch = 0, tailLimit = 128, tailSlot = 0,
	tails = setmetatable({}, {__mode = "k"}),
	tailKeys = setmetatable({}, {__mode = "v"}),
	pairLimit = 4096, textLimit = 2048, byteLimit = 2097152, inputLimit = 2048,
	partner = setmetatable({}, {__mode = "kv"}),
	order = setmetatable({}, {__mode = "k"}),
	left = setmetatable({}, {__mode = "v"}),
	right = setmetatable({}, {__mode = "v"}),
	pairSlot = 0,
	text = setmetatable({}, {__mode = "k"}),
	keys = setmetatable({}, {__mode = "v"}),
	sizes = {}, head = 1, strings = 0, bytes = 0,
	inputs = setmetatable({}, {__mode = "v"}),
	canonical = setmetatable({}, {__mode = "kv"}),
	flags = setmetatable({}, {__mode = "k"}),
	inputSlot = 0, positions = setmetatable({}, {__mode = "k"}),
}

function limbCache.compare(a: Coord, b: Coord, result: number)
	local cache = limbCache
	local slot = cache.pairSlot % cache.pairLimit + 1
	local x, y = cache.left[slot], cache.right[slot]
	if x and cache.partner[x] == y then cache.partner[x], cache.order[x] = nil, nil end
	if y and cache.partner[y] == x then cache.partner[y], cache.order[y] = nil, nil end
	cache.left[slot], cache.right[slot] = a, b
	cache.partner[a], cache.order[a] = b, result
	cache.partner[b], cache.order[b] = a, -result
	cache.pairSlot = slot
end

function limbCache.encode(c: Coord, encoded: string)
	local cache = limbCache
	local len = #encoded
	while cache.strings >= cache.textLimit or cache.bytes + len > cache.byteLimit do
		local head = cache.head
		local key = cache.keys[head]
		if key then cache.text[key] = nil end
		cache.keys[head] = nil
		cache.bytes -= cache.sizes[head]
		cache.strings -= 1
		cache.head = head % cache.textLimit + 1
	end
	local slot = (cache.head + cache.strings - 1) % cache.textLimit + 1
	cache.keys[slot], cache.sizes[slot] = c, len
	cache.text[c] = encoded
	cache.bytes += len
	cache.strings += 1
end

-- Only plain frozen arrays have stable reads. Cache a weak reference to the checked copy.
function limbCache.read(c: any): (Coord?, number?)
	if typeof_(c) ~= "table" or not tisfrozen(c) or getmetatable(c) ~= nil or #c < 16 then
		return coordSanitizeExternalChecked(c, true)
	end
	local limit = activeCoordLimbLimit
	if limit and #c > limit then return nil, nil end
	local cache = limbCache
	local found = cache.canonical[c]
	if found then
		if limit and #found > limit then return nil, nil end
		return found, cache.flags[c]
	end
	local out, flags = coordSanitizeExternalChecked(c, true)
	if out and not cache.positions[c] then
		local slot = cache.inputSlot % cache.inputLimit + 1
		local old = cache.inputs[slot]
		if old then cache.canonical[old], cache.flags[old], cache.positions[old] = nil, nil, nil end
		cache.inputs[slot], cache.inputSlot = c, slot
		cache.positions[c] = slot
	end
	if out then cache.canonical[c], cache.flags[c] = out, flags end
	return out, flags
end

function ApexNum.getLimbCacheLimits()
	return {SmallCoordinates = 4096, ComparisonPairs = limbCache.pairLimit, EncodedCoordinates = limbCache.textLimit, EncodedBytes = limbCache.byteLimit, FrozenInputs = limbCache.inputLimit, CoordinateTails = limbCache.tailLimit, TailMaxLimbs = 1024, AlphabeticSuffixes = 4096}
end

-- Only the suffix array is shared. The public result remains independently mutable.
function limbCache.tail(c: Coord): Coord
	local n = #c
	if n == 2 then return coordDirect(c[2]) end
	local eligible = n >= 16 and n <= 1024 and table.isfrozen(c) and getmetatable(c) == nil
	if eligible then
		local hit = limbCache.tails[c]
		if hit then return hit end
	end
	local out = table.create(n-1)
	table.move(c,2,n,1,out)
	table.freeze(out)
	if eligible then
		local slot = limbCache.tailSlot % limbCache.tailLimit + 1
		local old = limbCache.tailKeys[slot]
		if old then limbCache.tails[old] = nil end
		limbCache.tailSlot,limbCache.tailKeys[slot],limbCache.tails[c] = slot,c,out
	end
	return out
end

local function coordCmp(a: Coord, b: Coord): number
	if a == b then return 0 end
	local al = #a
	local bl = #b
	if al ~= bl then
		return if al > bl then 1 else -1
	end
	if al >= 64 then
		if limbCache.partner[a] == b then return limbCache.order[a] end
		if limbCache.partner[b] == a then return -limbCache.order[b] end
	end
	for i = al, 1, -1 do
		local av, bv = a[i], b[i]
		if av ~= bv or i == 1 then
			local result = if av == bv then 0 elseif av > bv then 1 else -1
			if al - i >= 63 and tisfrozen(a) and tisfrozen(b) then
				limbCache.compare(a, b, result)
			end
			return result
		end
	end
	return 0
end

local function coordEqual(a: Coord, b: Coord): boolean
	if a == b then return true end
	local len = #a
	if len ~= #b then return false end
	if len >= 64 then return coordCmp(a, b) == 0 end
	for i = len, 1, -1 do
		if a[i] ~= b[i] then return false end
	end
	return true
end

local function coordAddOne(c: Coord): (Coord, boolean)
	local len = #c
	if len == 0 then return COORD_1, false end
	if len == 1 then
		local current = c[1]
		local nextValue = current + 1
		if nextValue <= MAX_SAFE_INTEGER then return coordDirect(nextValue), false end
		-- Crossing 2^53-1 must advance into the recursive coordinate domain
		-- instead of rounding back to the same direct f64 integer.
		local logSum = log10(current) + log1pStable(1 / current) / LN10
		return freezeOwnedCoord({logSum, 1}), true
	end
	if len == 2 and c[2] == 1 then
		-- C({m,1}) = 10^m. Adding one is log10(10^m + 1).
		local m = c[1]
		local correction = if m > 20 then 0 else log1pStable(10 ^ (-m)) / LN10
		if correction == 0 then return c, true end
		if m + correction == m then return c, true end
		return freezeOwnedCoord({m + correction, 1}), true
	end
	return c, true
end

local function coordSubOne(c: Coord): (Coord, boolean)
	local len = #c
	if len == 0 then return EMPTY_COORD, false end
	if len == 1 then
		local current = c[1]
		local n = current - 1
		if n <= 0 then return EMPTY_COORD, false end
		return coordDirect(n), false
	end
	if len == 2 and c[2] == 1 then
		-- C({m,1}) - 1, evaluated in log space. coordAddOne() uses this
		-- depth-1 representation when a direct coordinate crosses 2^53-1.
		-- At that exact bridge log10(MAX_SAFE_INTEGER + 1) rounds to the
		-- same f64 as log10(MAX_SAFE_INTEGER), so normal log-space subtraction
		-- cannot recover the predecessor. Recognize the bridge explicitly and
		-- return the exact largest safe direct coordinate.
		local m = c[1]
		local bridgeTolerance = max(1, abs(LOG10_MAX_SAFE_INTEGER)) * FLOAT_EPSILON * 4
		if abs(m - LOG10_MAX_SAFE_INTEGER) <= bridgeTolerance then
			return coordDirect(MAX_SAFE_INTEGER), true
		end
		if m > 20 then return c, true end
		local ratio = 10 ^ (-m)
		if ratio >= 1 then return EMPTY_COORD, true end
		local logDiff = m + log1pStable(-ratio) / LN10
		if logDiff <= 0 or isNan(logDiff) then return EMPTY_COORD, true end
		return coordCanonicalizeOwned({logDiff, 1}, 2), true
	end
	return c, true
end

local function coordAddSmall(c: Coord, amount: number): (Coord, boolean)
	if amount <= 0 then return c, false end
	local len = #c
	if len == 0 then
		return coordDirect(amount), amount > MAX_SAFE_INTEGER
	end
	if len == 1 then
		local sum = c[1] + amount
		if sum < HUGE then
			return coordDirect(sum), sum > MAX_SAFE_INTEGER
		end
	elseif len == 2 and c[2] == 1 then
		-- C({m,1}) = 10^m. Add a native amount in log space so layer shifts
		-- just above the exact-integer boundary keep progressing.
		local logAmount = log10(amount)
		local hi = max(c[1], logAmount)
		local lo = min(c[1], logAmount)
		local logSum = hi + log1pStable(10 ^ (lo - hi)) / LN10
		if logSum == c[1] then return c, true end
		return freezeOwnedCoord({logSum, 1}), true
	end
	-- A finite native amount is negligible compared with deeper recursive
	-- coordinates at the retained precision. Preserve order and mark the loss.
	return c, true
end

local function coordSubSmall(c: Coord, amount: number): (Coord, boolean)
	if amount <= 0 then return c, false end
	local len = #c
	if len == 0 then return EMPTY_COORD, false end
	if len == 1 then
		local n = c[1] - amount
		if n <= 0 then return EMPTY_COORD, false end
		return coordDirect(n), false
	elseif len == 2 and c[2] == 1 then
		local logAmount = log10(amount)
		if logAmount > c[1] then return EMPTY_COORD, true end
		local ratio = 10 ^ (logAmount - c[1])
		if ratio >= 1 then return EMPTY_COORD, true end
		if ratio == 0 then return c, true end
		local logDiff = c[1] + log1pStable(-ratio) / LN10
		if isNan(logDiff) or logDiff <= 0 then return EMPTY_COORD, true end
		return coordCanonicalizeOwned({logDiff, 1}, 2), true
	end
	return c, true
end

local function coordPrepend(magnitude: number, depthCoord: Coord): Coord
	local depthLen = #depthCoord
	if depthLen == 0 then return coordFromNumber(magnitude) end
	if depthLen == 1 then
		local collapsed = collapseCoordPair(abs(magnitude), depthCoord[1])
		if collapsed ~= nil then return coordDirect(collapsed) end
	end

	if depthLen >= (activeCoordLimbLimit or HUGE) then
		if depthCoord[1] >= abs(magnitude) then return depthCoord end
		local out: Coord = tcreate(depthLen)
		table.move(depthCoord, 1, depthLen, 1, out)
		out[1] = max(out[1], abs(magnitude))
		return freezeOwnedCoord(out)
	end

	local out: Coord = tcreate(depthLen + 1)
	out[1] = abs(magnitude)
	table.move(depthCoord, 1, depthLen, 2, out)
	return freezeOwnedCoord(out)
end

local function sanitizeIntegerOption(value: number?, fallback: number, low: number, high: number): number
	if value == nil or typeof_(value) ~= "number" or isNan(value) or isInf(value) then
		return fallback
	end
	return clamp(floor(value), low, high)
end

local function sanitizePlaces(value: number?, fallback: number): number
	return sanitizeIntegerOption(value, fallback, 1, 15)
end

local function sanitizeFormatBudget(value: number?): number
	return sanitizeIntegerOption(value, ApexNum.DEFAULT_MAX_FORMAT_CHARS, 4, 4096)
end

local function coordToText(c: Coord, places: number?): string
	local len = #c
	if len == 0 then return "0" end
	local p = sanitizePlaces(places, 6)
	local pattern = "%." .. tostring_(p) .. "g"

	if len == 1 then
		local n = c[1]
		if n == floor(n) and n <= MAX_SAFE_INTEGER then
			return sformat("%.0f", n)
		end
		local text = sformat(pattern, n)
		return sgsub(text, "e%+", "e")
	end

	local parts = tcreate(len)
	for i = 1, len do
		local v = c[i]
		if v == floor(v) and v <= MAX_SAFE_INTEGER then
			parts[i] = sformat("%.0f", v)
		else
			parts[i] = sgsub(sformat(pattern, v), "e%+", "e")
		end
	end
	return "R[" .. tconcat(parts, ",") .. "]"
end

local function makeRawTrusted(sign: number, flags: number, mag: number, layer: Coord?, rank: Coord?, count: Coord?, phase: number?): Value
	return {
		__ApexNum = true,
		__ApexToken = VALUE_TOKEN,
		Sign = if sign < 0 then -1 elseif sign > 0 then 1 else 0,
		Mag = mag,
		Flags = flags,
		Layer = layer or EMPTY_COORD,
		Rank = rank or EMPTY_COORD,
		Count = count or EMPTY_COORD,
		Phase = phase or 0,
	}
end

local function makeZero(): Value
	return makeRawTrusted(0, 0, 0, EMPTY_COORD, EMPTY_COORD, EMPTY_COORD)
end

local function makeOne(): Value
	return makeRawTrusted(1, 0, 1, EMPTY_COORD, EMPTY_COORD, EMPTY_COORD)
end

local function makeNaN(): Value
	return makeRawTrusted(1, 0, 0 / 0, EMPTY_COORD, EMPTY_COORD, EMPTY_COORD)
end

local function makeInfinity(sign: number): Value
	return makeRawTrusted(if sign < 0 then -1 else 1, 0, HUGE, EMPTY_COORD, EMPTY_COORD, EMPTY_COORD)
end

local function isReciprocalTrusted(x: Value): boolean return band(x.Flags, FLAG_RECIPROCAL) ~= 0 end
local function isApproximateTrusted(x: Value): boolean return band(x.Flags, FLAG_APPROXIMATE) ~= 0 end

local function isApexValue(value: any): boolean
	-- Every module-created value carries an unforgeable local token. This makes
	-- the hot coerce/isApexNum path O(1) and prevents malformed look-alike tables
	-- from reaching trusted coordinate/math code. Deep shape checks remain in
	-- validate() for diagnostics.
	return typeof_(value) == "table"
		and (value :: any).__ApexNum == true
		and (value :: any).__ApexToken == VALUE_TOKEN
end

local function isNestedHyperValue(value: any): boolean
	return typeof_(value) == "table"
		and (value :: any).__ApexNestedHyper == true
		and (value :: any).__ApexNestedToken == NESTED_HYPER_TOKEN
end

-- Coords are frozen, so an ApexNum clone only needs a new outer table.
local function cloneValue(x: Value): Value
	return {__ApexNum = true, __ApexToken = VALUE_TOKEN, Sign = x.Sign, Mag = x.Mag, Flags = x.Flags, Layer = x.Layer, Rank = x.Rank, Count = x.Count, Phase = x.Phase}
end


local function hasHyperTrusted(x: Value): boolean
	return #x.Rank > 0 and (#x.Count > 0 or x.Phase > 0)
end

local function negTrusted(x: Value): Value
	if isNan(x.Mag) then return makeNaN() end
	local s = x.Sign
	return makeRawTrusted(if s == 0 then 0 else -s, x.Flags, x.Mag, x.Layer, x.Rank, x.Count, x.Phase)
end

local function absTrusted(x: Value): Value
	if isNan(x.Mag) then return makeNaN() end
	return makeRawTrusted(if x.Sign < 0 then 1 else x.Sign, x.Flags, x.Mag, x.Layer, x.Rank, x.Count, x.Phase)
end

local function withApprox(x: Value): Value
	-- Canonical specials never carry representation flags.
	if isNan(x.Mag) or x.Mag == HUGE or x.Sign == 0 then return x end
	local flags = bor(x.Flags, FLAG_APPROXIMATE)
	if flags == x.Flags then return x end
	return makeRawTrusted(x.Sign, flags, x.Mag, x.Layer, x.Rank, x.Count, x.Phase)
end

local function withApproxFrom1(out: Value, a: Value): Value
	return if band(a.Flags,FLAG_APPROXIMATE) ~= 0 then withApprox(out) else out
end

local function withApproxFrom2(out: Value, a: Value, b: Value): Value
	return if band(bor(a.Flags,b.Flags),FLAG_APPROXIMATE) ~= 0 then withApprox(out) else out
end

local function withReciprocal(x: Value, enabled: boolean): Value
	local flags = if enabled then bor(x.Flags, FLAG_RECIPROCAL) else band(x.Flags, bnot(FLAG_RECIPROCAL))
	if flags == x.Flags then return x end
	return makeRawTrusted(x.Sign, flags, x.Mag, x.Layer, x.Rank, x.Count, x.Phase)
end

local function estimatedValueBytes(x: Value): number
	return 48 + 8 * (#x.Layer + #x.Rank + #x.Count)
end

local function normalizeValue(x: Value): Value
	local mag = x.Mag
	if isNan(mag) then return makeNaN() end

	local sign = x.Sign
	if sign == 0 then return makeZero() end
	if mag < 0 then
		mag = -mag
		sign = -sign
	end
	sign = if sign < 0 then -1 else 1

	local flags = band(x.Flags, VALID_FLAG_MASK)
	local layer = coordSanitize(x.Layer)
	local rank = coordSanitize(x.Rank)
	local count = coordSanitize(x.Count)
	local phase = x.Phase
	if isNan(phase) or isInf(phase) or phase < 0 or phase >= 1 then return makeNaN() end
	if phase < CONTINUOUS_EPSILON then phase = 0 end
	if 1 - phase < CONTINUOUS_EPSILON then
		local nextCount, countApprox = coordAddOne(count)
		count = nextCount
		phase = 0
		if countApprox then flags = bor(flags, FLAG_APPROXIMATE) end
	end

	if mag == HUGE then
		if band(flags, FLAG_RECIPROCAL) ~= 0 then return makeZero() end
		return makeInfinity(sign)
	end

	local rankZero = #rank == 0
	if rankZero then
		if #count > 0 or phase ~= 0 then
			count = EMPTY_COORD
			phase = 0
			flags = bor(flags, FLAG_APPROXIMATE)
		end
	else
		-- Hyper height is encoded as 1 + Count + Phase. Height 1 is just the
		-- base itself and is therefore canonicalized out of hyper storage.
		if #count == 0 and phase == 0 then
			rank = EMPTY_COORD
		else
			-- The symbolic hyper compressor only represents positive bases > 1.
			-- Direct base 1 collapses to 1; direct bases below 1 must be evaluated
			-- explicitly because their reciprocal representation is different.
			if #layer == 0 and mag == 1 and band(flags, FLAG_RECIPROCAL) == 0 then return makeOne() end
			if #layer == 0 and mag < 1 and band(flags, FLAG_RECIPROCAL) == 0 then return makeNaN() end
			return makeRawTrusted(sign, flags, mag, layer, rank, count, phase)
		end
	end

	if #layer == 0 and mag == 0 then return makeZero() end

	local layerLen = #layer
	if layerLen <= 1 then
		local directLayer = if layerLen == 0 then 0 else layer[1]
		if directLayer == floor(directLayer) then
			local remaining = directLayer
			while remaining > 0 and mag <= LOG10_EXP_LIMIT do
				local n = 10 ^ mag
				if isInf(n) then break end
				mag = n
				remaining -= 1
			end
			if remaining ~= directLayer then
				layer = if remaining == 0 then EMPTY_COORD else coordFromNumber(remaining)
			end
		end
	end

	if #layer == 0 and mag == 0 then return makeZero() end

	if #layer == 0 and mag < 1 then
		local inv = 1 / mag
		flags = if band(flags, FLAG_RECIPROCAL) ~= 0
			then band(flags, bnot(FLAG_RECIPROCAL))
			else bor(flags, FLAG_RECIPROCAL)

		if inv < HUGE then
			mag = inv
		else
			mag = -log10(mag)
			flags = bor(flags, FLAG_APPROXIMATE)
			layer = COORD_1
		end
	end

	if #layer == 0 and mag >= EXP_LIMIT and mag < HUGE then
		if not (mag <= MAX_SAFE_INTEGER and mag == floor(mag)) then
			local original = mag
			mag = log10(mag)
			flags = bor(flags, compressionApproxFlag(original, mag))
			layer = COORD_1
		end
	end

	-- 1 / 1 is exactly 1. Keep reciprocal as a representation property only
	-- when it actually changes the numeric value.
	if #layer == 0 and mag == 1 and band(flags, FLAG_RECIPROCAL) ~= 0 then
		flags = band(flags, bnot(FLAG_RECIPROCAL))
	end

	return makeRawTrusted(sign, flags, mag, layer, EMPTY_COORD, EMPTY_COORD)
end

local function validOptionalSign(sign: number?): boolean
	return sign == nil or sign == -1 or sign == 1
end

local function fromNumber(value: number): Value
	local magnitude = abs(value)
	if magnitude >= 1 and magnitude < EXP_LIMIT then
		return {__ApexNum = true, __ApexToken = VALUE_TOKEN, Sign = if value < 0 then -1 else 1, Mag = magnitude, Flags = 0, Layer = EMPTY_COORD, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0}
	end
	if isNan(value) then return makeNaN() end
	if value == 0 then return makeZero() end
	if value == HUGE then return makeInfinity(1) end
	if value == -HUGE then return makeInfinity(-1) end

	local sign = if value < 0 then -1 else 1
	local mag = magnitude

	if mag < 1 then
		local inv = 1 / mag
		if inv == HUGE then
			return makeRawTrusted(sign, bor(FLAG_RECIPROCAL, FLAG_APPROXIMATE), -log10(mag), COORD_1, EMPTY_COORD, EMPTY_COORD)
		end
		if inv >= EXP_LIMIT and not (inv <= MAX_SAFE_INTEGER and inv == floor(inv)) then
			local lm = log10(inv)
			local flags = bor(FLAG_RECIPROCAL, compressionApproxFlag(inv, lm))
			return makeRawTrusted(sign, flags, lm, COORD_1, EMPTY_COORD, EMPTY_COORD)
		end
		return makeRawTrusted(sign, FLAG_RECIPROCAL, inv, EMPTY_COORD, EMPTY_COORD, EMPTY_COORD)
	end

	if mag >= EXP_LIMIT and not (mag <= MAX_SAFE_INTEGER and mag == floor(mag)) then
		local lm = log10(mag)
		return makeRawTrusted(sign, compressionApproxFlag(mag, lm), lm, COORD_1, EMPTY_COORD, EMPTY_COORD)
	end

	return makeRawTrusted(sign, 0, mag, EMPTY_COORD, EMPTY_COORD, EMPTY_COORD)
end

-- Cached tiny values used by trusted kernels. They are never exposed or mutated,
-- so hot math avoids allocating a temporary ApexNum for the same constants.
local VALUE_HALF = fromNumber(0.5)
local VALUE_THIRD = fromNumber(1 / 3)
local RANK2_VALUE = fromNumber(2)
local RANK3_VALUE = fromNumber(3)
local RANK4_VALUE = fromNumber(4)
local VALUE_LN10 = fromNumber(LN10)
local VALUE_INV_LN10 = fromNumber(INV_LN10)
local VALUE_LOG10_2 = fromNumber(LOG10_2)
local VALUE_LOG2_10 = fromNumber(1 / LOG10_2)

local function fromScientific(mantissa: number, exponent: number): Value
	if isNan(mantissa) or isNan(exponent) then return makeNaN() end
	if mantissa == 0 then return makeZero() end
	if exponent == 0 then return fromNumber(mantissa) end
	if mantissa == HUGE or mantissa == -HUGE then return makeInfinity(if mantissa < 0 then -1 else 1) end
	if exponent == HUGE then return makeInfinity(if mantissa < 0 then -1 else 1) end
	if exponent == -HUGE then return makeZero() end

	-- Canonical scientific normalization happens before native multiplication.
	-- This guarantees new(1097,294), new(1.097,297), and "1097e294"
	-- converge through the same mantissa/exponent representation.
	local sign = if mantissa < 0 then -1 else 1
	local absMantissa = abs(mantissa)
	if absMantissa >= 1 and absMantissa < 10 and abs(exponent) > 308 then
		local lg = exponent + log10(absMantissa)
		local flags = if absMantissa == 1 then 0 else FLAG_APPROXIMATE
		if lg < 0 then flags = bor(flags,FLAG_RECIPROCAL) end
		return makeRawTrusted(sign,flags,abs(lg),COORD_1,EMPTY_COORD,EMPTY_COORD)
	end
	local mantissaLog = log10(absMantissa)
	local shift = floor(mantissaLog)
	local normalized: number

	if shift >= -308 and shift <= 308 then
		local scale = 10 ^ shift
		if scale > 0 and scale < HUGE then
			normalized = absMantissa / scale
		else
			normalized = 10 ^ (mantissaLog - shift)
		end
	else
		normalized = 10 ^ (mantissaLog - shift)
	end

	-- Protect the [1,10) invariant against the last ulp at a decade boundary.
	if normalized >= 10 then
		normalized /= 10
		shift += 1
	elseif normalized < 1 then
		normalized *= 10
		shift -= 1
	end

	exponent += shift
	-- Keep exact negative powers in the same representation as their reciprocals.
	if normalized == 1 and exponent <= -16 and exponent == floor(exponent) then
		return makeRawTrusted(sign,FLAG_RECIPROCAL,-exponent,COORD_1)
	end

	if exponent >= -308 and exponent <= 308 then
		local n = normalized * (10 ^ exponent)
		if sign < 0 then n = -n end
		if n ~= 0 and not isInf(n) and not isNan(n) then
			-- Preserve legitimate fractional values instead of snapping near integers.
			return fromNumber(n)
		end
	end

	local logMag = exponent + log10(normalized)
	local approximation = if normalized == 1 then 0 else FLAG_APPROXIMATE
	if logMag >= 0 then
		return makeRawTrusted(sign, approximation, logMag, COORD_1, EMPTY_COORD, EMPTY_COORD)
	end
	return makeRawTrusted(sign, bor(FLAG_RECIPROCAL, approximation), -logMag, COORD_1, EMPTY_COORD, EMPTY_COORD)
end

local function parseCoordExact(text: string): Coord?
	if text == "_" then return EMPTY_COORD end
	if #text == 0 or sbyte(text,#text) == 44 then return nil end
	if #text == 1 then
		local n = sbyte(text,1)-48
		if n >= 0 and n <= 9 then return coordDirect(n) end
		return nil
	end

	local configuredLimit = activeCoordLimbLimit
	local limit = if configuredLimit == nil then MAX_PARSE_COORD_LIMBS else min(configuredLimit, MAX_PARSE_COORD_LIMBS)
	local out: Coord = {}
	local count = 0
	local pos = 1
	local length = #text
	local nextStar = sfind(text, "*", 1, true)

	while pos <= length do
		local comma = sfind(text, ",", pos, true)
		local stop = if comma ~= nil then comma - 1 else length
		if stop < pos then return nil end

		local star = if nextStar and nextStar <= stop then nextStar else nil
		if star then nextStar = sfind(text, "*", stop + 2, true) end

		local numberStop = if star ~= nil then star - 1 else stop
		local n = tonumber_(ssub(text, pos, numberStop))
		if n == nil or isNan(n) or isInf(n) or n < 0 then return nil end

		local repeatCount = 1
		if star ~= nil then
			local r = tonumber_(ssub(text, star + 1, stop))
			if r == nil or isNan(r) or isInf(r) or r < 2 or r ~= floor(r) then return nil end
			repeatCount = r
		end

		if count + repeatCount > limit then return nil end
		if repeatCount >= 32 and comma == nil and count <= 32 then
			local filled = tcreate(count + repeatCount, n)
			table.move(out, 1, count, 1, filled)
			out = filled
		elseif repeatCount == 1 then
			out[count + 1] = n
		else
			for i = count + 1, count + repeatCount do out[i] = n end
		end
		count += repeatCount

		if comma == nil then break end
		pos = comma + 1
	end

	if count == 0 then return EMPTY_COORD end
	while count > 0 and out[count] == 0 do
		out[count] = nil
		count -= 1
	end
	if count == 0 then return EMPTY_COORD end
	if count == 1 then
		if out[1] ~= floor(out[1]) then return nil end
		local direct = coordDirect(out[1])
		if activeCoordLimbLimit ~= nil and #direct > activeCoordLimbLimit then return nil end
		return direct
	end

	if out[count] > MAX_SAFE_INTEGER or out[count] ~= floor(out[count]) then return nil end
	local canonical = coordCanonicalizeOwned(out, count)
	local canonicalLen = #canonical
	if canonicalLen > 0 and canonical[canonicalLen] ~= floor(canonical[canonicalLen]) then return nil end
	if canonicalLen == 1 and canonical[1] ~= floor(canonical[1]) then return nil end
	if activeCoordLimbLimit ~= nil and canonicalLen > activeCoordLimbLimit then return nil end
	return canonical
end

local function parseStructuralString(s: string): Value?
	if ssub(s, 1, 4) ~= "AP2|" then return nil end

	local p1 = sfind(s, "|", 5, true)
	if p1 == nil then return makeNaN() end
	local p2 = sfind(s, "|", p1 + 1, true)
	if p2 == nil then return makeNaN() end
	local p3 = sfind(s, "|", p2 + 1, true)
	if p3 == nil then return makeNaN() end
	local p4 = sfind(s, "|", p3 + 1, true)
	if p4 == nil then return makeNaN() end
	local p5 = sfind(s, "|", p4 + 1, true)
	if p5 == nil then return makeNaN() end
	local p6 = sfind(s, "|", p5 + 1, true)
	if p6 == nil then return makeNaN() end

	local sign = tonumber_(ssub(s, 5, p1 - 1))
	local flags = tonumber_(ssub(s, p1 + 1, p2 - 1))
	local mag = tonumber_(ssub(s, p2 + 1, p3 - 1))
	local phase = tonumber_(ssub(s, p3 + 1, p4 - 1))
	if sign == nil or flags == nil or mag == nil or phase == nil then return makeNaN() end
	if sign ~= -1 and sign ~= 0 and sign ~= 1 then return makeNaN() end
	if flags ~= floor(flags) or flags < 0 or flags > VALID_FLAG_MASK then return makeNaN() end
	if isNan(mag) or mag < 0 or isNan(phase) or isInf(phase) or phase < 0 or phase >= 1 then return makeNaN() end

	local layer = parseCoordExact(ssub(s, p4 + 1, p5 - 1))
	local rank = parseCoordExact(ssub(s, p5 + 1, p6 - 1))
	local count = parseCoordExact(ssub(s, p6 + 1))
	if layer == nil or rank == nil or count == nil then return makeNaN() end
	if #rank == 0 and (#count > 0 or phase ~= 0) then return makeNaN() end
	if #rank > 0 and (coordCmp(rank,COORD_2) < 0 or (#count == 0 and phase == 0)) then return makeNaN() end
	if #rank == 0 and #layer > 0 and mag > LOG10_EXP_LIMIT and mag < HUGE and sign ~= 0 then
		return makeRawTrusted(sign,flags,mag,layer)
	end

	local out = normalizeValue(makeRawTrusted(sign, flags, mag, layer, rank, count, phase))
	if out.Sign ~= sign or out.Flags ~= flags or out.Mag ~= mag or out.Phase ~= phase
		or out.Layer ~= layer or out.Rank ~= rank or out.Count ~= count then
		return makeNaN()
	end
	return out
end

-- Check each thousands group before removing separators. AP2 has its own grammar.
local function ungroupDecimal(s: string, comma: number): string?
	local first = 1
	local point = false
	for i=1,#s do
		local c = sbyte(s,i)
		if c == 44 then
			if point or i == first or i-first > 3 or i+3 > #s then return nil end
			for j=i+1,i+3 do
				local d = sbyte(s,j)
				if d < 48 or d > 57 then return nil end
			end
			local after = sbyte(s,i+4)
			if after and after >= 48 and after <= 57 then return nil end
			first = i+1
		elseif c == 46 then
			point = true
		elseif c == 69 or c == 101 or c == 43 or c == 45 then
			point,first = false,i+1
		elseif c < 48 or c > 57 then
			if i < comma or sfind(s,",",i,true) then return nil end
			break
		end
	end
	return (sgsub(s,",",""))
end

local function parseString(text: string): Value
	if typeof_(text) ~= "string" then return makeNaN() end
	local first = sbyte(text, 1)
	if not first then return makeNaN() end
	local s = text
	if first <= 32 or sbyte(s, #s) <= 32 then
		s = trim(s)
		first = sbyte(s, 1)
		if not first then return makeNaN() end
	end
	if first == 65 then return parseStructuralString(s) or makeNaN() end
	local comma = sfind(s,",",1,true)
	if comma then
		local clean = ungroupDecimal(s,comma)
		if not clean then return makeNaN() end
		s = clean
	end
	local start = if first == 45 or first == 43 then 2 else 1
	local lead = if start == 1 then first else sbyte(s, 2)
	if not lead then return makeNaN() end
	if lead == 69 or lead == 101 then
		local pos = start + 1
		while pos <= #s do
			local c = sbyte(s, pos)
			if c ~= 69 and c ~= 101 then break end
			pos += 1
		end
		local tail = ssub(s, pos)
		local top = tonumber_(tail)
		if top == nil or not (abs(top) < HUGE) then return makeNaN() end
		local sign = if first == 45 then -1 else 1
		if top < 0 then
			if pos ~= start + 1 then return makeNaN() end
			return fromScientific(sign, top)
		end
		return normalizeValue(makeRawTrusted(sign, 0, top, coordFromNumber(pos-start), EMPTY_COORD, EMPTY_COORD))
	end
	if lead == 73 or lead == 105 then
		local lower = slower(ssub(s,start))
		if lower == "inf" or lower == "infinity" then return makeInfinity(if first == 45 then -1 else 1) end
		return makeNaN()
	end
	if lead ~= 46 and (lead < 48 or lead > 57) then return makeNaN() end
	local last = sbyte(s,#s)
	if last >= 48 and last <= 57 then
		local direct = tonumber_(s)
		if direct and abs(direct) >= 1e-15 and abs(direct) <= MAX_SAFE_INTEGER then return fromNumber(direct) end
	end
	if last >= 65 and last <= 122 then
		local pos = #s
		while pos > start do
			local b = sbyte(s,pos-1)
			if b < 65 or b > 122 then break end
			pos -= 1
		end
		local suffix = ssub(s,pos)
		local group = SUFFIX_TO_GROUP[suffix] or SUFFIX_TO_GROUP[slower(suffix)]
		if group then
			local man = tonumber_(ssub(s,1,pos-1))
			if man then return fromScientific(man,group*3) end
		end
	end
	local e = sfind(s,"e",1,true) or sfind(s,"E",1,true)
	if e and e > start and e < #s then
		local head = ssub(s,1,e-1)
		local man = tonumber_(head)
		if man and not sfind(head,"E",1,true) then
			local exponent = ssub(s,e+1)
			local power = tonumber_(exponent)
			if power and abs(power) < HUGE and not sfind(exponent,"[eE]") then
				if abs(man) < HUGE and (man ~= 0 or #s < 309) then return fromScientific(man,power) end
			end
		end
	end
	local direct = tonumber_(s)
	if #s >= 309 and (direct == nil or abs(direct) < MIN_NORMAL or abs(direct) == HUGE) then
		-- Recover the significant digits before converting an oversized decimal to a double.
		local body,exp = s,0
		if e then
			local tail = ssub(s,e+1)
			local k = tonumber_(tail)
			if not k or not (abs(k) < HUGE) or sfind(tail,"[eE]") then return makeNaN() end
			body,exp = ssub(s,1,e-1),k
		end
		local digits = ssub(body,start)
		if sfind(digits,"[^%d.]") or not sfind(digits,"%d") then return makeNaN() end
		local point = sfind(digits,".",1,true)
		local whole = if point then point-1 else #digits
		if point and sfind(digits,".",point+1,true) then return makeNaN() end
		if point then digits = ssub(digits,1,point-1)..ssub(digits,point+1) end
		local pos = sfind(digits,"[1-9]")
		if not pos then return makeZero() end
		local m = tonumber_(ssub(digits,pos,pos).."."..ssub(digits,pos+1,pos+18))
		if m then return fromScientific(if first == 45 then -m else m,exp+whole-pos) end
	end
	if direct and abs(direct) < HUGE then return fromNumber(direct) end
	return makeNaN()
end

local function coerce(value: Input): Value
	local kind = typeof_(value)
	if kind == "table" then
		local t = value :: any
		if t.__ApexNum == true and t.__ApexToken == VALUE_TOKEN then return t :: Value end
		return makeNaN()
	end
	if kind == "number" then return fromNumber(value :: number) end
	if kind == "string" then return parseString(value :: string) end
	return makeNaN()
end

function ApexNum.new(value: Input?, exponent: number?): Value
	if value == nil then
		if exponent ~= nil then return makeNaN() end
		return makeZero()
	end

	local kind = typeof_(value)
	if exponent ~= nil then
		if kind ~= "number" or typeof_(exponent) ~= "number" then return makeNaN() end
		-- Scientific input is always normalized by fromScientific(). For example
		-- new(1097, 294) == new(1.097, 297), never a preserved "1097e294" form.
		return fromScientific(value :: number, exponent)
	end

	if kind == "number" then return fromNumber(value :: number) end
	if kind == "string" then return parseString(value :: string) end
	if kind == "table" and isApexValue(value) then return cloneValue(value :: Value) end
	return makeNaN()
end

function ApexNum.fromNumber(value: number): Value return fromNumber(value) end
function ApexNum.fromScientific(mantissa: number, exponent: number): Value return fromScientific(mantissa, exponent) end
-- Admit only consecutive repeats. Single-use strings never allocate a cache entry.
local textCache = {last = "", value = nil :: Value?, decimal = "", number = 0, limit = nil :: number?}
function textCache.read(text: string, borrow: boolean): Value
	if typeof_(text) ~= "string" then return makeNaN() end
	if #text > 4096 or (#text > 96 and sbyte(text,1) ~= 65) then return parseString(text) end
	local repeated = textCache.last == text and textCache.limit == activeCoordLimbLimit
	if repeated then
		local found = textCache.value
		if found then return if borrow then found else cloneValue(found) end
	else
		textCache.last,textCache.limit = text,activeCoordLimbLimit
		textCache.value = nil
	end
	local x = parseString(text)
	if repeated and x.Mag == x.Mag and #x.Layer+#x.Rank+#x.Count <= 4096 then
		textCache.value = x
		if not borrow then return cloneValue(x) end
	end
	return x
end

-- Split a large scientific exponent before native conversion can overflow or underflow.
function textCache.scientific(value: string, e: number): Value?
	local power = ssub(value,e+1)
	local ex = tonumber_(power)
	if not ex or not (math.abs(ex) > 308 and math.abs(ex) < HUGE) or string.find(power,"e",1,true) or string.find(power,"E",1,true) then return nil end
	local head = ssub(value,1,e-1)
	local m = tonumber_(head)
	if not m or not (math.abs(m) < HUGE) or string.find(head,"E",1,true) then return nil end
	textCache.last,textCache.value,textCache.limit = value,nil,activeCoordLimbLimit
	if math.abs(m) >= 1 and math.abs(m) < 1e6 and math.abs(ex) > 330 then
		local sign = if m < 0 then -1 else 1
		m = math.abs(m)
		local shift = if m < 10 then 0 elseif m < 100 then 1 elseif m < 1000 then 2 elseif m < 10000 then 3 elseif m < 100000 then 4 else 5
		local normalized = m / (10 ^ shift)
		local lg = (ex+shift) + math.log10(normalized)
		local flags = if normalized == 1 then 0 else FLAG_APPROXIMATE
		return {__ApexNum = true, __ApexToken = VALUE_TOKEN, Sign = sign, Mag = math.abs(lg), Flags = if lg < 0 then flags+FLAG_RECIPROCAL else flags, Layer = COORD_1, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0}
	end
	return fromScientific(m,ex)
end

function ApexNum.fromString(value: string): Value
	if value == textCache.decimal and value ~= "" then return fromNumber(textCache.number) end
	if textCache.last == value and textCache.value and textCache.limit == activeCoordLimbLimit then return cloneValue(textCache.value) end
	if type(value) ~= "string" then return makeNaN() end
	local first = string.byte(value,1)
	if first and first >= 43 and first <= 57 then
		if #value >= 5 and #value <= 96 and value ~= textCache.last then
			local e = string.find(value,"e",1,true)
			if e and #value-e >= 3 then
				local x = textCache.scientific(value,e)
				if x then return x end
			end
		end
		local n = tonumber(value)
		if n and math.abs(n) >= 1 and math.abs(n) <= MAX_SAFE_INTEGER then
			if #value <= 96 then textCache.decimal,textCache.number = value,n end
			return {__ApexNum = true, __ApexToken = VALUE_TOKEN, Sign = if n < 0 then -1 else 1, Mag = math.abs(n), Flags = 0, Layer = EMPTY_COORD, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0}
		end
		if n and #value <= 96 and math.abs(n) < HUGE and (math.abs(n) >= 1e-15 and math.abs(n) < 1 or not string.find(value,"e",1,true) and not string.find(value,"E",1,true)) then
			textCache.decimal,textCache.number = value,n
			return fromNumber(n)
		end
	end
	return textCache.read(value, false)
end

function ApexNum.fromLayer(layer: number, magnitude: number, sign: number?): Value
	if not validOptionalSign(sign) or isNan(layer) or layer < 0 or layer ~= floor(layer) or isInf(layer)
		or isNan(magnitude) or magnitude < 0 then
		return makeNaN()
	end
	local coord = coordFromNumber(layer)
	if activeCoordLimbLimit ~= nil and #coord > activeCoordLimbLimit then return makeNaN() end
	local flags = if layer > MAX_SAFE_INTEGER then FLAG_APPROXIMATE else 0
	return normalizeValue(makeRawTrusted(sign or 1, flags, magnitude, coord, EMPTY_COORD, EMPTY_COORD))
end

function ApexNum.fromRecursiveLayer(limbs: Coord, magnitude: number?, sign: number?): Value
	if not validOptionalSign(sign) then return makeNaN() end
	local c, flags = limbCache.read(limbs)
	if c == nil then return makeNaN() end

	local m = magnitude or 10
	if isNan(m) or m < 0 then return makeNaN() end
	if flags == nil then
		flags = if #c == 2 and c[1] ~= floor(c[1]) then FLAG_APPROXIMATE else 0
	end
	if #c > 0 and m > LOG10_EXP_LIMIT and m < HUGE and sign ~= 0 then
		return makeRawTrusted(sign or 1,flags,m,c)
	end
	return normalizeValue(makeRawTrusted(sign or 1, flags, m, c, EMPTY_COORD, EMPTY_COORD))
end


-- Convert a positive non-hyper ApexNum scalar into a recursive coordinate.
-- A value E(layerCoord)(mag) becomes coord {mag, ...layerCoordLimbs}.
local function scalarToCoord(x: Value): (Coord?, boolean)
	if x.Sign <= 0 or isReciprocalTrusted(x) or hasHyperTrusted(x) then return nil, false end
	local mag = x.Mag
	if isNan(mag) or mag == HUGE then return nil, false end
	local layer = x.Layer
	if coordIsZero(layer) then
		if mag ~= floor(mag) then return nil, false end
		return coordFromNumber(mag), isApproximateTrusted(x) or mag > MAX_SAFE_INTEGER
	end
	if mag < 0 or mag ~= floor(mag) then return nil, false end
	return coordPrepend(mag, layer), true
end

function ApexNum.fromLayerValue(layerValue: Input, magnitude: number?, sign: number?): Value
	if not validOptionalSign(sign) then return makeNaN() end
	local layerScalar = coerce(layerValue)
	if layerScalar.Sign == 0 then
		local m = magnitude or 10
		if isNan(m) or m < 0 then return makeNaN() end
		return fromNumber((sign or 1) * m)
	end
	local c, approximate = scalarToCoord(layerScalar)
	if c == nil then return makeNaN() end
	if activeCoordLimbLimit ~= nil and #c > activeCoordLimbLimit then return makeNaN() end
	local m = magnitude or 10
	if isNan(m) or m < 0 then return makeNaN() end
	local flags = if approximate then FLAG_APPROXIMATE else 0
	return normalizeValue(makeRawTrusted(if (sign or 1) < 0 then -1 else 1, flags, m, c, EMPTY_COORD, EMPTY_COORD))
end

function ApexNum.promote(value: Input, magnitude: number?): Value
	return ApexNum.fromLayerValue(value, magnitude or 10, 1)
end

function ApexNum.promoteMany(value: Input, timesValue: number, magnitude: number?): Value
	if typeof_(timesValue) ~= "number" or isNan(timesValue) or isInf(timesValue)
		or timesValue < 0 or timesValue ~= floor(timesValue) then
		return makeNaN()
	end
	local times = timesValue
	if times == 0 then return cloneValue(coerce(value)) end

	local source = coerce(value)
	local baseCoord, approximate = scalarToCoord(source)
	if baseCoord == nil then return makeNaN() end

	local m = magnitude or 10
	if isNan(m) or m <= 0 then return makeNaN() end

	local newLength = #baseCoord + times - 1
	if newLength > MAX_PARSE_COORD_LIMBS or (activeCoordLimbLimit ~= nil and newLength > activeCoordLimbLimit) then
		return makeNaN()
	end

	local coord: Coord = tcreate(newLength, m)
	table.move(baseCoord, 1, #baseCoord, times, coord)
	coord = coordCanonicalizeOwned(coord, newLength)

	local flags = if approximate or times > 1 then FLAG_APPROXIMATE else 0
	return normalizeValue(makeRawTrusted(1, flags, m, coord, EMPTY_COORD, EMPTY_COORD))
end

function ApexNum.fromRecursiveHierarchy(rankLimbs: Coord, countLimbs: Coord, layerLimbs: Coord?, magnitude: number?, sign: number?): Value
	if not validOptionalSign(sign) then return makeNaN() end
	local rank = limbCache.read(rankLimbs)
	local count = limbCache.read(countLimbs)
	local layer = limbCache.read(layerLimbs or EMPTY_COORD)
	if rank == nil or count == nil or layer == nil then return makeNaN() end
	if #rank == 0 or #count == 0 or coordCmp(rank, COORD_2) < 0 then return makeNaN() end

	local mag = magnitude or 10
	if isNan(mag) or mag <= 0 then return makeNaN() end
	return normalizeValue(makeRawTrusted(sign or 1, FLAG_APPROXIMATE, mag, layer, rank, count))
end

function ApexNum.fromContinuousHierarchy(rankLimbs: Coord, countLimbs: Coord, phase: number, layerLimbs: Coord?, magnitude: number?, sign: number?): Value
	if not validOptionalSign(sign) or typeof_(phase) ~= "number" or isNan(phase) or isInf(phase) or phase < 0 or phase >= 1 then
		return makeNaN()
	end
	local rank = limbCache.read(rankLimbs)
	local count = limbCache.read(countLimbs)
	local layer = limbCache.read(layerLimbs or EMPTY_COORD)
	if rank == nil or count == nil or layer == nil or #rank == 0 or coordCmp(rank, COORD_2) < 0 then return makeNaN() end
	if #count == 0 and phase == 0 then return makeNaN() end
	local mag = magnitude or 10
	if isNan(mag) or mag <= 0 then return makeNaN() end
	return normalizeValue(makeRawTrusted(sign or 1, FLAG_APPROXIMATE, mag, layer, rank, count, phase))
end


-- Predicates / table storage ----------------------------------------------------

function ApexNum.isApexNum(value: any): boolean
	if typeof_(value) ~= "table" then return false end
	local t = value :: any
	return t.__ApexNum == true and t.__ApexToken == VALUE_TOKEN
end

function ApexNum.isNaN(value: any): boolean
	local kind = typeof_(value)
	if kind == "number" then return isNan(value :: number) end
	if kind == "table" then
		local t = value :: any
		if t.__ApexNestedHyper == true and t.__ApexNestedToken == NESTED_HYPER_TOKEN then return false end
		if t.__ApexNum == true and t.__ApexToken == VALUE_TOKEN then return isNan(t.Mag) end
	end
	return isNan(coerce(value :: any).Mag)
end

function ApexNum.isFinite(value: any): boolean
	local kind = typeof_(value)
	if kind == "number" then
		local n = value :: number
		return not isNan(n) and not isInf(n)
	end
	if kind == "table" then
		local t = value :: any
		if t.__ApexNestedHyper == true and t.__ApexNestedToken == NESTED_HYPER_TOKEN then return true end
		if t.__ApexNum == true and t.__ApexToken == VALUE_TOKEN then
			local m = t.Mag
			return not isNan(m) and m ~= HUGE
		end
	end
	local m = coerce(value :: any).Mag
	return not isNan(m) and m ~= HUGE
end

function ApexNum.isZero(value: Input): boolean
	if typeof_(value) == "number" then return (value :: number) == 0 end
	if isApexValue(value) then return (value :: Value).Sign == 0 end
	return coerce(value).Sign == 0
end

function ApexNum.isPositive(value: Input): boolean
	if typeof_(value) == "number" then
		local n = value :: number
		return not isNan(n) and n > 0
	end
	local x = if isApexValue(value) then value :: Value else coerce(value)
	return not isNan(x.Mag) and x.Sign > 0
end

function ApexNum.isNegative(value: Input): boolean
	if typeof_(value) == "number" then
		local n = value :: number
		return not isNan(n) and n < 0
	end
	local x = if isApexValue(value) then value :: Value else coerce(value)
	return not isNan(x.Mag) and x.Sign < 0
end

function ApexNum.isInfinity(value: Input): boolean
	if typeof_(value) == "number" then return isInf(value :: number) end
	if isApexValue(value) then return (value :: Value).Mag == HUGE end
	return coerce(value).Mag == HUGE
end

function ApexNum.isApproximate(value: Input): boolean
	if typeof_(value) == "number" then return false end
	local x = if isApexValue(value) then value :: Value else coerce(value)
	return isApproximateTrusted(x)
end

function ApexNum.isReciprocal(value: Input): boolean
	if typeof_(value) == "number" then
		local n = abs(value :: number)
		return n > 0 and n < 1
	end
	local x = if isApexValue(value) then value :: Value else coerce(value)
	return isReciprocalTrusted(x)
end

function ApexNum.hasHyper(value: any): boolean
	if typeof_(value) == "table" then
		local t = value :: any
		if t.__ApexNestedHyper == true and t.__ApexNestedToken == NESTED_HYPER_TOKEN then return true end
		if t.__ApexNum == true and t.__ApexToken == VALUE_TOKEN then return hasHyperTrusted(t :: Value) end
	end
	if typeof_(value) == "string" then return hasHyperTrusted(coerce(value :: any)) end
	return false
end

function ApexNum.clone(value: Input): Value
	if typeof_(value) == "number" then return fromNumber(value :: number) end
	if isApexValue(value) then return cloneValue(value :: Value) end
	return cloneValue(coerce(value))
end

function ApexNum.estimatedBytes(value: Input): number
	return estimatedValueBytes(coerce(value))
end


function ApexNum.coordinateLimbs(value: Input): (number, number, number)
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	return #x.Layer, #x.Rank, #x.Count
end

function ApexNum.totalCoordinateLimbs(value: Input): number
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	return #x.Layer + #x.Rank + #x.Count
end

local function coreCmp(a: Value, b: Value): number
	-- Infinity is a numeric terminal value, not an ordinary direct-magnitude
	-- member of the hierarchy. It must dominate every finite absolute value.
	if a.Mag == HUGE then return if b.Mag == HUGE then 0 else 1 end
	if b.Mag == HUGE then return -1 end

	local c = coordCmp(a.Rank, b.Rank)
	if c ~= 0 then return c end
	c = coordCmp(a.Count, b.Count)
	if c ~= 0 then return c end
	if a.Phase ~= b.Phase then return if a.Phase > b.Phase then 1 else -1 end
	c = coordCmp(a.Layer, b.Layer)
	if c ~= 0 then return c end
	local am = a.Mag
	local bm = b.Mag
	if am == bm then return 0 end
	return if am > bm then 1 else -1
end

local function absCmp(a: Value, b: Value): number
	local ar = isReciprocalTrusted(a)
	local br = isReciprocalTrusted(b)
	if ar ~= br then return if ar then -1 else 1 end
	local c = coreCmp(a, b)
	return if ar then -c else c
end

local function cmpTrusted(a: Value, b: Value): number
	if isNan(a.Mag) or isNan(b.Mag) then return 0 end
	local as = a.Sign
	local bs = b.Sign
	if as ~= bs then return if as > bs then 1 else -1 end
	if as == 0 then return 0 end
	if a.Flags == 0 and b.Flags == 0 and #a.Layer == 0 and #b.Layer == 0 and #a.Rank == 0 and #b.Rank == 0 then
		return if a.Mag == b.Mag then 0 elseif a.Mag > b.Mag then as else -as
	end
	if a.Layer == b.Layer and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD then
		local ar,br = band(a.Flags,FLAG_RECIPROCAL),band(b.Flags,FLAG_RECIPROCAL)
		if ar ~= br then return if ar ~= 0 then -as else as end
		if a.Mag == b.Mag then return 0 end
		return if (a.Mag > b.Mag) == (ar == 0) then as else -as
	end
	local c = absCmp(a, b)
	return if as < 0 then -c else c
end

local function sameCore(a: Value, b: Value): boolean
	if a == b then return true end
	if a.Sign ~= b.Sign or isReciprocalTrusted(a) ~= isReciprocalTrusted(b) or a.Mag ~= b.Mag or a.Phase ~= b.Phase then return false end
	return coordEqual(a.Layer, b.Layer)
		and coordEqual(a.Rank, b.Rank)
		and coordEqual(a.Count, b.Count)
end

local function sameAbsCore(a: Value, b: Value): boolean
	if isReciprocalTrusted(a) ~= isReciprocalTrusted(b) or a.Mag ~= b.Mag or a.Phase ~= b.Phase then return false end
	return coordEqual(a.Layer, b.Layer)
		and coordEqual(a.Rank, b.Rank)
		and coordEqual(a.Count, b.Count)
end

function ApexNum.cmp(a: Input, b: Input): number
	if a == b then
		if type(a) == "number" then return if isNan(a :: number) then 0 / 0 else 0 end
		if type(a) == "table" and (a :: any).__ApexToken == VALUE_TOKEN then return if isNan((a :: Value).Mag) then 0 / 0 else 0 end
	end
	local ta = type(a)
	local tb = type(b)
	if ta == "number" and tb == "number" then
		local x = a :: number
		local y = b :: number
		if isNan(x) or isNan(y) then return 0 / 0 end
		return if x > y then 1 elseif x < y then -1 else 0
	end
	if ta == "table" and tb == "table" and (a :: any).__ApexToken == VALUE_TOKEN and (b :: any).__ApexToken == VALUE_TOKEN then
		local x = a :: Value
		local y = b :: Value
		local xm = x.Mag
		local ym = y.Mag
		if isNan(xm) or isNan(ym) then return 0 / 0 end
		if xm ~= HUGE and ym ~= HUGE and #x.Layer == 0 and #y.Layer == 0 and #x.Rank == 0 and #y.Rank == 0 then
			local xn = if x.Sign == 0 then 0 else (if band(x.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / xm else xm) * x.Sign
			local yn = if y.Sign == 0 then 0 else (if band(y.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / ym else ym) * y.Sign
			return if xn > yn then 1 elseif xn < yn then -1 else 0
		end
		return cmpTrusted(x, y)
	end
	local x = if ta == "table" and (a :: any).__ApexToken == VALUE_TOKEN then a :: Value else coerce(a)
	local y = if tb == "table" and (b :: any).__ApexToken == VALUE_TOKEN then b :: Value else coerce(b)
	if isNan(x.Mag) or isNan(y.Mag) then return 0 / 0 end
	return cmpTrusted(x, y)
end

function ApexNum.eq(a: Input, b: Input): boolean
	if a == b then
		if type(a) == "number" then return not isNan(a :: number) end
		if type(a) == "table" and (a :: any).__ApexToken == VALUE_TOKEN then return not isNan((a :: Value).Mag) end
	end
	local ta = type(a)
	local tb = type(b)
	if ta == "number" and tb == "number" then
		local x = a :: number
		local y = b :: number
		return not isNan(x) and not isNan(y) and x == y
	end
	if ta == "table" and tb == "table" and (a :: any).__ApexToken == VALUE_TOKEN and (b :: any).__ApexToken == VALUE_TOKEN then
		local x = a :: Value
		local y = b :: Value
		local xm = x.Mag
		local ym = y.Mag
		if isNan(xm) or isNan(ym) then return false end
		if xm ~= HUGE and ym ~= HUGE and #x.Layer == 0 and #y.Layer == 0 and #x.Rank == 0 and #y.Rank == 0 then
			local xn = if x.Sign == 0 then 0 else (if band(x.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / xm else xm) * x.Sign
			local yn = if y.Sign == 0 then 0 else (if band(y.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / ym else ym) * y.Sign
			return xn == yn
		end
		return sameCore(x, y)
	end
	local x = if ta == "table" and (a :: any).__ApexToken == VALUE_TOKEN then a :: Value else coerce(a)
	local y = if tb == "table" and (b :: any).__ApexToken == VALUE_TOKEN then b :: Value else coerce(b)
	return not isNan(x.Mag) and not isNan(y.Mag) and sameCore(x, y)
end

function ApexNum.neq(a: Input, b: Input): boolean
	if a == b then
		if type(a) == "number" then return isNan(a :: number) end
		if type(a) == "table" and (a :: any).__ApexToken == VALUE_TOKEN then return isNan((a :: Value).Mag) end
	end
	local ta = type(a)
	local tb = type(b)
	if ta == "number" and tb == "number" then
		local x = a :: number
		local y = b :: number
		return isNan(x) or isNan(y) or x ~= y
	end
	if ta == "table" and tb == "table" and (a :: any).__ApexToken == VALUE_TOKEN and (b :: any).__ApexToken == VALUE_TOKEN then
		local x = a :: Value
		local y = b :: Value
		local xm = x.Mag
		local ym = y.Mag
		if isNan(xm) or isNan(ym) then return true end
		if xm ~= HUGE and ym ~= HUGE and #x.Layer == 0 and #y.Layer == 0 and #x.Rank == 0 and #y.Rank == 0 then
			local xn = if x.Sign == 0 then 0 else (if band(x.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / xm else xm) * x.Sign
			local yn = if y.Sign == 0 then 0 else (if band(y.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / ym else ym) * y.Sign
			return xn ~= yn
		end
		return not sameCore(x, y)
	end
	local x = if ta == "table" and (a :: any).__ApexToken == VALUE_TOKEN then a :: Value else coerce(a)
	local y = if tb == "table" and (b :: any).__ApexToken == VALUE_TOKEN then b :: Value else coerce(b)
	return isNan(x.Mag) or isNan(y.Mag) or not sameCore(x, y)
end

function ApexNum.lt(a: Input, b: Input): boolean
	if a == b then return false end
	local ta = type(a)
	local tb = type(b)
	if ta == "number" and tb == "number" then return (a :: number) < (b :: number) end
	if ta == "table" and tb == "table" and (a :: any).__ApexToken == VALUE_TOKEN and (b :: any).__ApexToken == VALUE_TOKEN then
		local x = a :: Value
		local y = b :: Value
		local xm = x.Mag
		local ym = y.Mag
		if isNan(xm) or isNan(ym) then return false end
		if xm ~= HUGE and ym ~= HUGE and #x.Layer == 0 and #y.Layer == 0 and #x.Rank == 0 and #y.Rank == 0 then
			local xn = if x.Sign == 0 then 0 else (if band(x.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / xm else xm) * x.Sign
			local yn = if y.Sign == 0 then 0 else (if band(y.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / ym else ym) * y.Sign
			return xn < yn
		end
		return cmpTrusted(x, y) < 0
	end
	local x = if ta == "table" and (a :: any).__ApexToken == VALUE_TOKEN then a :: Value else coerce(a)
	local y = if tb == "table" and (b :: any).__ApexToken == VALUE_TOKEN then b :: Value else coerce(b)
	return not isNan(x.Mag) and not isNan(y.Mag) and cmpTrusted(x, y) < 0
end

function ApexNum.lte(a: Input, b: Input): boolean
	if a == b then
		if type(a) == "number" then return not isNan(a :: number) end
		if type(a) == "table" and (a :: any).__ApexToken == VALUE_TOKEN then return not isNan((a :: Value).Mag) end
	end
	local ta = type(a)
	local tb = type(b)
	if ta == "number" and tb == "number" then return (a :: number) <= (b :: number) end
	if ta == "table" and tb == "table" and (a :: any).__ApexToken == VALUE_TOKEN and (b :: any).__ApexToken == VALUE_TOKEN then
		local x = a :: Value
		local y = b :: Value
		local xm = x.Mag
		local ym = y.Mag
		if isNan(xm) or isNan(ym) then return false end
		if xm ~= HUGE and ym ~= HUGE and #x.Layer == 0 and #y.Layer == 0 and #x.Rank == 0 and #y.Rank == 0 then
			local xn = if x.Sign == 0 then 0 else (if band(x.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / xm else xm) * x.Sign
			local yn = if y.Sign == 0 then 0 else (if band(y.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / ym else ym) * y.Sign
			return xn <= yn
		end
		return cmpTrusted(x, y) <= 0
	end
	local x = if ta == "table" and (a :: any).__ApexToken == VALUE_TOKEN then a :: Value else coerce(a)
	local y = if tb == "table" and (b :: any).__ApexToken == VALUE_TOKEN then b :: Value else coerce(b)
	return not isNan(x.Mag) and not isNan(y.Mag) and cmpTrusted(x, y) <= 0
end

function ApexNum.gt(a: Input, b: Input): boolean
	if a == b then return false end
	local ta = type(a)
	local tb = type(b)
	if ta == "number" and tb == "number" then return (a :: number) > (b :: number) end
	if ta == "table" and tb == "table" and (a :: any).__ApexToken == VALUE_TOKEN and (b :: any).__ApexToken == VALUE_TOKEN then
		local x = a :: Value
		local y = b :: Value
		local xm = x.Mag
		local ym = y.Mag
		if isNan(xm) or isNan(ym) then return false end
		if xm ~= HUGE and ym ~= HUGE and #x.Layer == 0 and #y.Layer == 0 and #x.Rank == 0 and #y.Rank == 0 then
			local xn = if x.Sign == 0 then 0 else (if band(x.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / xm else xm) * x.Sign
			local yn = if y.Sign == 0 then 0 else (if band(y.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / ym else ym) * y.Sign
			return xn > yn
		end
		return cmpTrusted(x, y) > 0
	end
	local x = if ta == "table" and (a :: any).__ApexToken == VALUE_TOKEN then a :: Value else coerce(a)
	local y = if tb == "table" and (b :: any).__ApexToken == VALUE_TOKEN then b :: Value else coerce(b)
	return not isNan(x.Mag) and not isNan(y.Mag) and cmpTrusted(x, y) > 0
end

function ApexNum.gte(a: Input, b: Input): boolean
	if a == b then
		if type(a) == "number" then return not isNan(a :: number) end
		if type(a) == "table" and (a :: any).__ApexToken == VALUE_TOKEN then return not isNan((a :: Value).Mag) end
	end
	local ta = type(a)
	local tb = type(b)
	if ta == "number" and tb == "number" then return (a :: number) >= (b :: number) end
	if ta == "table" and tb == "table" and (a :: any).__ApexToken == VALUE_TOKEN and (b :: any).__ApexToken == VALUE_TOKEN then
		local x = a :: Value
		local y = b :: Value
		local xm = x.Mag
		local ym = y.Mag
		if isNan(xm) or isNan(ym) then return false end
		if xm ~= HUGE and ym ~= HUGE and #x.Layer == 0 and #y.Layer == 0 and #x.Rank == 0 and #y.Rank == 0 then
			local xn = if x.Sign == 0 then 0 else (if band(x.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / xm else xm) * x.Sign
			local yn = if y.Sign == 0 then 0 else (if band(y.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / ym else ym) * y.Sign
			return xn >= yn
		end
		return cmpTrusted(x, y) >= 0
	end
	local x = if ta == "table" and (a :: any).__ApexToken == VALUE_TOKEN then a :: Value else coerce(a)
	local y = if tb == "table" and (b :: any).__ApexToken == VALUE_TOKEN then b :: Value else coerce(b)
	return not isNan(x.Mag) and not isNan(y.Mag) and cmpTrusted(x, y) >= 0
end

function ApexNum.min(a: Input, b: Input): Value
	if a == b and isApexValue(a) then return cloneValue(a :: Value) end
	if type(a) == "number" and type(b) == "number" then
		local x = a :: number
		local y = b :: number
		if isNan(x) or isNan(y) then return makeNaN() end
		return fromNumber(if x <= y then x else y)
	end
	local x = if isApexValue(a) then a :: Value else coerce(a)
	local y = if isApexValue(b) then b :: Value else coerce(b)
	if isNan(x.Mag) or isNan(y.Mag) then return makeNaN() end
	return cloneValue(if cmpTrusted(x, y) <= 0 then x else y)
end

function ApexNum.max(a: Input, b: Input): Value
	if a == b and isApexValue(a) then return cloneValue(a :: Value) end
	if type(a) == "number" and type(b) == "number" then
		local x = a :: number
		local y = b :: number
		if isNan(x) or isNan(y) then return makeNaN() end
		return fromNumber(if x >= y then x else y)
	end
	local x = if isApexValue(a) then a :: Value else coerce(a)
	local y = if isApexValue(b) then b :: Value else coerce(b)
	if isNan(x.Mag) or isNan(y.Mag) then return makeNaN() end
	return cloneValue(if cmpTrusted(x, y) >= 0 then x else y)
end

function ApexNum.abs(value: Input): Value
	if typeof_(value) == "number" then return fromNumber(abs(value :: number)) end
	if isApexValue(value) then return absTrusted(value :: Value) end
	return absTrusted(coerce(value))
end

function ApexNum.neg(value: Input): Value
	if typeof_(value) == "number" then return fromNumber(-(value :: number)) end
	if isApexValue(value) then return negTrusted(value :: Value) end
	return negTrusted(coerce(value))
end

local function recipTrustedValue(x: Value): Value
	if isNan(x.Mag) then return makeNaN() end
	if x.Sign == 0 then return makeInfinity(1) end
	if x.Mag == HUGE then return makeZero() end
	if #x.Rank == 0 and (#x.Layer ~= 0 or x.Mag ~= 1) then
		return makeRawTrusted(x.Sign,bit32.bxor(x.Flags,FLAG_RECIPROCAL),x.Mag,x.Layer,x.Rank,x.Count,x.Phase)
	end
	return normalizeValue(withReciprocal(x, not isReciprocalTrusted(x)))
end

function ApexNum.recip(value: Input): Value
	if typeof_(value) == "number" then
		local n = value :: number
		if n == 0 then return makeInfinity(1) end
		local inverse = 1 / n
		if abs(inverse) == HUGE or (abs(inverse) < MIN_NORMAL and abs(n) < HUGE) then return recipTrustedValue(fromNumber(n)) end
		return fromNumber(inverse)
	end
	if isApexValue(value) then return recipTrustedValue(value :: Value) end
	return recipTrustedValue(coerce(value))
end

local function toFiniteNumberOrNil(x: Value): number?
	local mag = x.Mag
	if #x.Layer == 0 and #x.Rank == 0 and mag < HUGE then
		if x.Flags == 0 then return x.Sign * mag end
		return x.Sign * (if band(x.Flags,FLAG_RECIPROCAL) ~= 0 then 1 / mag else mag)
	end
	if isNan(mag) or mag == HUGE or hasHyperTrusted(x) then return nil end
	local layer = x.Layer
	local ln = coordToNumber(layer)
	if ln == nil or ln ~= floor(ln) or ln > 64 then return nil end

	local reciprocal = isReciprocalTrusted(x)
	local result: number

	if reciprocal then
		-- Do not construct an overflowing denominator and invert it afterward.
		-- One-layer reciprocals can directly evaluate 10^-mag, preserving native
		-- subnormals down to the f64 floor instead of spuriously returning zero.
		if ln == 0 then
			result = 1 / mag
		elseif ln == 1 then
			result = 10 ^ (-mag)
		else
			return nil
		end
		if result == 0 or isInf(result) or isNan(result) then return nil end
	else
		result = mag
		local remaining = ln
		while remaining > 0 do
			if result > MAX_NATIVE_EXP then return nil end
			result = if result == MAX_NATIVE_EXP then 1.7976931348623157e308 else 10 ^ result
			if isInf(result) then return nil end
			remaining -= 1
		end
	end

	if x.Sign < 0 then result = -result end
	if isInf(result) or isNan(result) then return nil end
	return result
end

local function nativeScientificParts(n: number): (number, number)
	local an = abs(n)
	local logValue = log10(an)
	local exponent = floor(logValue)
	local scale = 10 ^ exponent
	local mantissa: number
	if scale >= MIN_NORMAL and scale < HUGE then
		mantissa = an / scale
	else
		-- Needed for f64 subnormals where 10^-324 itself underflows to zero.
		mantissa = 10 ^ (logValue - exponent)
	end
	if mantissa >= 10 then
		mantissa /= 10
		exponent += 1
	elseif mantissa < 1 then
		mantissa *= 10
		exponent -= 1
	end
	return if n < 0 then -mantissa else mantissa, exponent
end

function ApexNum.scientificParts(value: Input): (number?, number?)
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if x.Sign == 0 then return 0, 0 end
	if isNan(x.Mag) or x.Mag == HUGE or hasHyperTrusted(x) then return nil, nil end

	local n = toFiniteNumberOrNil(x)
	if n ~= nil and abs(n) >= MIN_NORMAL then
		return nativeScientificParts(n)
	end

	local logValue: number?
	if #x.Layer == 1 and x.Layer[1] == 1 then
		logValue = if isReciprocalTrusted(x) then -x.Mag else x.Mag
	elseif #x.Layer == 0 and isReciprocalTrusted(x) then
		logValue = -log10(x.Mag)
	end

	if logValue ~= nil then
		local exponent = floor(logValue)
		local mantissa = 10 ^ (logValue - exponent)
		if x.Sign < 0 then mantissa = -mantissa end
		return mantissa, exponent
	end

	return nil, nil
end

function ApexNum.toNumber(value: Input): number
	if typeof_(value) == "number" then return value :: number end
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	local m = x.Mag
	if isNan(m) then return 0/0 end
	if x.Sign == 0 then return 0 end
	if m == HUGE then return if x.Sign<0 then -HUGE else HUGE end
	local n = toFiniteNumberOrNil(x)
	if n ~= nil then return n end
	if isReciprocalTrusted(x) then return if x.Sign<0 then -0.0 else 0.0 end
	return if x.Sign<0 then -HUGE else HUGE
end

local function log10AbsTrusted(x: Value): Value
	if x.Sign == 0 or isNan(x.Mag) then return makeNaN() end
	if x.Mag == HUGE then return makeInfinity(1) end
	if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag >= 1 and x.Mag < EXP_LIMIT then
		return makeRawTrusted(if band(x.Flags,FLAG_RECIPROCAL) == 0 then 1 else -1,band(x.Flags,FLAG_APPROXIMATE),x.Mag)
	end
	local reciprocal = isReciprocalTrusted(x)
	local out: Value

	if hasHyperTrusted(x) then
		local rank = x.Rank
		local count = x.Count
		if coordCmp(rank, COORD_2) == 0 and x.Mag == 10 and coordIsZero(x.Layer) then
			local phase = x.Phase
			if coordIsZero(count) then
				-- Height 1+phase -> one logarithm gives tetration at phase, and
				-- on our continuous anchor interval tet(10,phase)=10^phase.
				out = fromNumber(10 ^ phase)
				if isApproximateTrusted(x) then out = withApprox(out) end
			else
				local nc, approx = coordSubOne(count)
				out = makeRawTrusted(1, FLAG_APPROXIMATE, x.Mag, x.Layer, rank, nc, phase)
				if approx then out = withApprox(out) end
				out = normalizeValue(out)
			end
		else
			out = makeRawTrusted(1, bor(x.Flags, FLAG_APPROXIMATE), x.Mag, x.Layer, x.Rank, x.Count, x.Phase)
			out = withReciprocal(out, false)
		end
	else
		local layer = x.Layer
		if coordIsZero(layer) then
			out = fromNumber(log10(x.Mag))
		else
			local nl, approx = coordSubOne(layer)
			out = normalizeValue(makeRawTrusted(1, if approx then FLAG_APPROXIMATE else 0, x.Mag, nl, EMPTY_COORD, EMPTY_COORD))
		end
	end

	if isApproximateTrusted(x) then out = withApprox(out) end
	if reciprocal then return negTrusted(out) end
	return out
end

local mulTrusted: (Value, Value) -> Value
local divTrusted: (Value, Value) -> Value

function ApexNum.log10(value: Input): Value
	if typeof_(value) == "number" then
		local n = value :: number
		if n < 0 or isNan(n) then return makeNaN() end
		if n == 0 then return makeInfinity(-1) end
		return fromNumber(log10(n))
	end
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if x.Sign < 0 or isNan(x.Mag) then return makeNaN() end
	if x.Sign == 0 then return makeInfinity(-1) end
	return log10AbsTrusted(x)
end

function ApexNum.ln(value: Input): Value
	if typeof_(value) == "number" then
		local n = value :: number
		if n < 0 or isNan(n) then return makeNaN() end
		if n == 0 then return makeInfinity(-1) end
		return fromNumber(math.log(n))
	end
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if x.Sign < 0 or isNan(x.Mag) then return makeNaN() end
	if x.Sign == 0 then return makeInfinity(-1) end
	if #x.Layer == 0 and #x.Rank == 0 then
		local n = math.log(x.Mag)
		return withApproxFrom1(fromNumber(if isReciprocalTrusted(x) then -n else n),x)
	end
	return mulTrusted(log10AbsTrusted(x), VALUE_LN10)
end

function ApexNum.log(value: Input, base: Input): Value
	if typeof_(base) == "number" then
		local b = base :: number
		if b == 10 then return ApexNum.log10(value) end
		if b == 2 then return ApexNum.log2(value) end
		if b == math.exp(1) then return ApexNum.ln(value) end
		if typeof_(value) == "number" then
			local n = value :: number
			if n < 0 or b <= 0 or b == 1 or isNan(n) or isNan(b) or isInf(b) then return makeNaN() end
			if n == 0 then return makeInfinity(if b < 1 then 1 else -1) end
			return fromNumber(math.log(n) / math.log(b))
		end
	end

	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	local b = coerce(base)
	local baseIsOne = b.Sign == 1
		and not isReciprocalTrusted(b)
		and #b.Layer == 0 and #b.Rank == 0 and #b.Count == 0
		and b.Mag == 1
	if isNan(x.Mag) or isNan(b.Mag) or x.Sign < 0 or b.Sign <= 0 or b.Mag == HUGE or baseIsOne then
		return makeNaN()
	end
	if x.Sign == 0 then return makeInfinity(if isReciprocalTrusted(b) then 1 else -1) end
	if #x.Layer == 0 and #x.Rank == 0 and #b.Layer == 0 and #b.Rank == 0 and x.Mag < HUGE and b.Mag < HUGE then
		local ratio = math.log(x.Mag) / math.log(b.Mag)
		if isReciprocalTrusted(x) ~= isReciprocalTrusted(b) then ratio = -ratio end
		return withApproxFrom2(fromNumber(ratio),x,b)
	end
	return divTrusted(log10AbsTrusted(x), log10AbsTrusted(b))
end

local function pow10NativeValue(n: number): Value
	if isNan(n) then return makeNaN() end
	if n == HUGE then return makeInfinity(1) end
	if n == -HUGE then return makeZero() end
	if n >= -308 and n <= 308 then
		local native = 10 ^ n
		if native >= MIN_NORMAL and native < HUGE then return fromNumber(native) end
	end
	if n >= 0 then return makeRawTrusted(1, 0, n, COORD_1, EMPTY_COORD, EMPTY_COORD) end
	return makeRawTrusted(1, FLAG_RECIPROCAL, -n, COORD_1, EMPTY_COORD, EMPTY_COORD)
end

local function pow10TrustedValue(x: Value): Value
	if isNan(x.Mag) then return makeNaN() end
	if x.Sign == 0 then return makeOne() end
	if x.Mag == HUGE then return if x.Sign > 0 then makeInfinity(1) else makeZero() end

	local n = toFiniteNumberOrNil(x)
	if n ~= nil then
		local out: Value
		if n >= -308 and n <= 308 then
			local native = 10 ^ n
			if native >= MIN_NORMAL and native < HUGE then return withApproxFrom1(fromNumber(native), x) end
		end
		if n >= 0 then
			out = makeRawTrusted(1, 0, n, COORD_1, EMPTY_COORD, EMPTY_COORD)
		else
			out = makeRawTrusted(1, FLAG_RECIPROCAL, -n, COORD_1, EMPTY_COORD, EMPTY_COORD)
		end
		return withApproxFrom1(out, x)
	end

	local negative = x.Sign < 0
	local ax = if negative then makeRawTrusted(1, x.Flags, x.Mag, x.Layer, x.Rank, x.Count, x.Phase) else x
	if isReciprocalTrusted(ax) then return withApprox(makeOne()) end

	if hasHyperTrusted(ax) then
		if ax.Sign > 0 and ax.Mag == 10 and coordIsZero(ax.Layer) and coordCmp(ax.Rank, COORD_2) == 0 then
			local nextCount, countApprox = coordAddOne(ax.Count)
			local flags = ax.Flags
			if countApprox then flags = bor(flags, FLAG_APPROXIMATE) end
			local out = makeRawTrusted(1, flags, 10, EMPTY_COORD, ax.Rank, nextCount, ax.Phase)
			return if negative then recipTrustedValue(out) else out
		end
		local out = makeRawTrusted(1, bor(ax.Flags, FLAG_APPROXIMATE), ax.Mag, ax.Layer, ax.Rank, ax.Count, ax.Phase)
		out = withReciprocal(out, false)
		return if negative then recipTrustedValue(out) else out
	end

	local nl, approx = coordAddOne(ax.Layer)
	local flags = if approx or isApproximateTrusted(ax) then FLAG_APPROXIMATE else 0
	local out = normalizeValue(makeRawTrusted(1, flags, ax.Mag, nl, EMPTY_COORD, EMPTY_COORD))
	return if negative then recipTrustedValue(out) else out
end

function ApexNum.pow10(value: Input): Value
	if typeof_(value) == "number" then return pow10NativeValue(value :: number) end
	if isApexValue(value) then return pow10TrustedValue(value :: Value) end
	return pow10TrustedValue(coerce(value))
end

local function dominantApprox(a: Value, b: Value, resultSign: number): Value
	local source = if absCmp(a, b) >= 0 then a else b
	return makeRawTrusted(if resultSign < 0 then -1 else 1, bor(source.Flags, FLAG_APPROXIMATE), source.Mag, source.Layer, source.Rank, source.Count, source.Phase)
end

local function applyResultSign(value: Value, sign: number): Value
	return if sign < 0 then negTrusted(value) else value
end

local function finiteLog10Abs(x: Value): number?
	if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag >= 1 and x.Mag < EXP_LIMIT then
		return if band(x.Flags,FLAG_RECIPROCAL) == 0 then x.Mag else -x.Mag
	end
	return toFiniteNumberOrNil(log10AbsTrusted(x))
end

local function scaleLarge(x: Value,n: number,divide: boolean,reverse: boolean): Value?
	local m = math.abs(n)
	if x.Rank ~= EMPTY_COORD or x.Mag >= EXP_LIMIT or m < 1e-15 or not (m < EXP_LIMIT) then return nil end
	local delta = if m < 1 then -math.log10(1/m) else math.log10(m)
	if delta ~= 0 and math.abs(delta) < 1 then
		local inv = 1/delta
		if math.abs(inv) >= EXP_LIMIT then return nil end
		delta = 1/inv
	end
	local exponent = if band(x.Flags,FLAG_RECIPROCAL) == 0 then x.Mag else -x.Mag
	local a, b = exponent, delta
	if divide then
		if reverse then a, b = delta, -exponent else b = -delta end
	end
	local e = a + b
	if math.abs(e) >= EXP_LIMIT or math.abs(e) <= 308 then return nil end
	local flags = band(x.Flags,FLAG_APPROXIMATE)
	local z = e - a
	if (a - (e - z)) + (b - z) ~= 0 then flags = bor(flags, FLAG_APPROXIMATE) end
	return makeRawTrusted(if n < 0 then -x.Sign else x.Sign,if e < 0 then bor(flags,FLAG_RECIPROCAL) else flags,math.abs(e),COORD_1)
end

local function layerProduct(x: Value,y: Value,divide: boolean): Value?
	if x.Rank ~= EMPTY_COORD or y.Rank ~= EMPTY_COORD then return nil end
	local a,b = x.Mag,y.Mag
	if a >= EXP_LIMIT or b >= EXP_LIMIT then return nil end
	if x.Layer == EMPTY_COORD then
		if a < 1 then return nil end
		a = math.log10(a)
		if a > 0 and a < 1 then
			local inv = 1/a
			if inv >= EXP_LIMIT then return nil end
			a = 1/inv
		end
	elseif x.Layer ~= COORD_1 then return nil end
	if y.Layer == EMPTY_COORD then
		if b < 1 then return nil end
		b = math.log10(b)
		if b > 0 and b < 1 then
			local inv = 1/b
			if inv >= EXP_LIMIT then return nil end
			b = 1/inv
		end
	elseif y.Layer ~= COORD_1 then return nil end
	if band(x.Flags,FLAG_RECIPROCAL) ~= 0 then a = -a end
	if band(y.Flags,FLAG_RECIPROCAL) ~= 0 then b = -b end
	if divide then b = -b end
	local e = a + b
	if math.abs(e) >= EXP_LIMIT then return nil end
	local z = e - a
	local rounded = (a - (e - z)) + (b - z) ~= 0
	-- Mirror the reciprocal encoding of a sub-unit exponent without boxing it.
	if e ~= 0 and math.abs(e) < 1 then
		local inv = 1/e
		if math.abs(inv) >= EXP_LIMIT then return nil end
		e = 1/inv
	end
	local flags = band(bor(x.Flags,y.Flags),FLAG_APPROXIMATE)
	if rounded then flags = bor(flags, FLAG_APPROXIMATE) end
	if math.abs(e) > 308 then
		return makeRawTrusted(x.Sign*y.Sign,if e < 0 then bor(flags,FLAG_RECIPROCAL) else flags,math.abs(e),COORD_1)
	end
	local out = withApproxFrom2(applyResultSign(pow10NativeValue(e),x.Sign*y.Sign),x,y)
	return if rounded then withApprox(out) else out
end

local function addTrusted(x: Value, y: Value, negateY: boolean): Value
	local xm = x.Mag
	local ym = y.Mag
	if isNan(xm) or isNan(ym) then return makeNaN() end

	local xs = x.Sign
	local ys = if negateY then -y.Sign else y.Sign

	if xm == HUGE or ym == HUGE then
		if xm == HUGE and ym == HUGE and xs ~= ys then return makeNaN() end
		if xm == HUGE then return cloneValue(x) end
		return if negateY then makeRawTrusted(ys, y.Flags, ym, y.Layer, y.Rank, y.Count, y.Phase) else cloneValue(y)
	end

	if xs == 0 then
		return if negateY then makeRawTrusted(ys, y.Flags, ym, y.Layer, y.Rank, y.Count, y.Phase) else cloneValue(y)
	end
	if ys == 0 then return cloneValue(x) end

	-- A layer beyond native range forces the logarithmic path.
	if x.Layer == COORD_1 and y.Layer == COORD_1 and x.Rank == EMPTY_COORD and y.Rank == EMPTY_COORD
		and (xm > 309 or ym > 309) and xm < EXP_LIMIT and ym < EXP_LIMIT then
		local hi = if band(x.Flags,FLAG_RECIPROCAL) == 0 then xm else -xm
		local lo = if band(y.Flags,FLAG_RECIPROCAL) == 0 then ym else -ym
		local sign,source = xs,x
		if hi < lo then hi,lo,sign,source = lo,hi,ys,y end
		local gap = hi-lo
		if gap > ADDITION_CUTOFF then
			return makeRawTrusted(sign,bor(source.Flags,FLAG_APPROXIMATE),source.Mag,COORD_1)
		end
		local correction: number
		if xs == ys then
			correction = log1pStable(10 ^ (-gap))/LN10
		else
			if gap == 0 then return makeZero() end
			local delta = -gap * LN10
			correction = (if delta > -0.5 then math.log(-expMinusOne(delta)) else log1pStable(-math.exp(delta))) / LN10
		end
		local previous = hi
		hi += correction
		if math.abs(hi) > 308 then
			local flags = band(bor(x.Flags,y.Flags),FLAG_APPROXIMATE)
			-- A single f64 logarithmic magnitude cannot always retain the
			-- correction. Report the loss rather than claiming exactness.
			if hi - previous ~= correction then flags = bor(flags, FLAG_APPROXIMATE) end
			return makeRawTrusted(sign,if hi < 0 then bor(flags,FLAG_RECIPROCAL) else flags,math.abs(hi),COORD_1)
		end
		return withApproxFrom2(applyResultSign(pow10NativeValue(hi),sign),x,y)
	end
	local xn = toFiniteNumberOrNil(x)
	local yn = toFiniteNumberOrNil(y)
	if xn ~= nil and yn ~= nil and abs(xn) >= MIN_NORMAL and abs(yn) >= MIN_NORMAL then
		if negateY then yn = -yn end
		local sum = xn + yn
		if not isInf(sum) and not isNan(sum) then
			return withApproxFrom2(fromNumber(sum), x, y)
		end
	end

	local c = absCmp(x, y)
	if xs ~= ys and c == 0 then return makeZero() end

	local lx = finiteLog10Abs(x)
	local ly = finiteLog10Abs(y)
	if lx ~= nil and ly ~= nil then
		if xs == ys then
			local hi, lo = max(lx, ly), min(lx, ly)
			if hi - lo > ADDITION_CUTOFF then return dominantApprox(x, y, xs) end
			local logSum = hi + log1pStable(10 ^ (lo - hi)) / LN10
			return withApproxFrom2(applyResultSign(pow10NativeValue(logSum), xs), x, y)
		end

		local largerIsX = c > 0
		local larger = if largerIsX then x else y
		local largerSign = if largerIsX then xs else ys
		local hi = if largerIsX then lx else ly
		local lo = if largerIsX then ly else lx

		if hi - lo > ADDITION_CUTOFF then
			return makeRawTrusted(largerSign, bor(larger.Flags, FLAG_APPROXIMATE), larger.Mag, larger.Layer, larger.Rank, larger.Count, larger.Phase)
		end

		local delta = (lo - hi) * LN10
		if delta >= 0 then return makeZero() end
		local logDiff = hi + (if delta > -0.5 then math.log(-expMinusOne(delta)) else log1pStable(-math.exp(delta))) / LN10
		return withApproxFrom2(applyResultSign(pow10NativeValue(logDiff), largerSign), x, y)
	end

	if xs == ys then return dominantApprox(x, y, xs) end
	local larger = if c > 0 then x else y
	local largerSign = if c > 0 then xs else ys
	return makeRawTrusted(largerSign, bor(larger.Flags, FLAG_APPROXIMATE), larger.Mag, larger.Layer, larger.Rank, larger.Count, larger.Phase)
end

function ApexNum.add(a: Input, b: Input): Value
	local ta = type(a)
	local tb = type(b)
	if ta == "number" and tb == "number" then
		local x = a :: number
		local y = b :: number
		local sum = x + y
		if abs(sum) < HUGE or sum ~= sum or abs(x) == HUGE or abs(y) == HUGE then return fromNumber(sum) end
		return addTrusted(fromNumber(x), fromNumber(y), false)
	end
	if ta == "table" and tb == "table" and (a :: any).__ApexToken == VALUE_TOKEN and (b :: any).__ApexToken == VALUE_TOKEN then
		local x = a :: Value
		local y = b :: Value
		local xm = x.Mag
		local ym = y.Mag
		if xm < HUGE and ym < HUGE and #x.Layer == 0 and #y.Layer == 0 and #x.Rank == 0 and #y.Rank == 0 then
			if x.Flags == 0 and y.Flags == 0 then
				local raw = (xm*x.Sign) + (ym*y.Sign)
				if math.abs(raw) >= 1 and math.abs(raw) < EXP_LIMIT then
					return {__ApexNum = true, __ApexToken = VALUE_TOKEN, Sign = if raw < 0 then -1 else 1, Mag = math.abs(raw), Flags = 0, Layer = EMPTY_COORD, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0}
				end
				if abs(raw) >= MIN_NORMAL and abs(raw) < HUGE then return fromNumber(raw) end
			end
			local xn = if x.Sign == 0 then 0 else (if band(x.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / xm else xm) * x.Sign
			local yn = if y.Sign == 0 then 0 else (if band(y.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / ym else ym) * y.Sign
			local sum = xn + yn
			if abs(sum) < HUGE then return withApproxFrom2(fromNumber(sum), x, y) end
		end
		return addTrusted(x, y, false)
	end
	if ta == "table" and (a :: any).__ApexToken == VALUE_TOKEN and tb == "number" then
		local x = a :: Value
		local n = b :: number
		if n == 0 then return cloneValue(x) end
		local xm = x.Mag
		if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and xm < HUGE then
			local raw = (xm*x.Sign) + n
			if math.abs(raw) >= 1 and math.abs(raw) < EXP_LIMIT then return {__ApexNum = true, __ApexToken = VALUE_TOKEN, Sign = if raw < 0 then -1 else 1, Mag = math.abs(raw), Flags = 0, Layer = EMPTY_COORD, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0} end
		end
		if abs(n) < HUGE and xm < HUGE and #x.Layer == 0 and #x.Rank == 0 then
			local xn = if x.Sign == 0 then 0 else (if band(x.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / xm else xm) * x.Sign
			local sum = xn + n
			if abs(sum) < HUGE then return withApproxFrom1(fromNumber(sum), x) end
		end
		if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag > 309 and x.Mag < EXP_LIMIT and band(x.Flags,FLAG_RECIPROCAL) == 0 and math.abs(n) >= 1e-15 and math.abs(n) < EXP_LIMIT then
			return makeRawTrusted(x.Sign,bor(x.Flags,FLAG_APPROXIMATE),x.Mag,COORD_1)
		end
		return addTrusted(x, fromNumber(n), false)
	end
	if ta == "number" and tb == "table" and (b :: any).__ApexToken == VALUE_TOKEN then
		local n = a :: number
		local y = b :: Value
		if n == 0 then return cloneValue(y) end
		local ym = y.Mag
		if abs(n) < HUGE and ym < HUGE and #y.Layer == 0 and #y.Rank == 0 then
			local yn = if y.Sign == 0 then 0 else (if band(y.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / ym else ym) * y.Sign
			local sum = n + yn
			if abs(sum) < HUGE then return withApproxFrom1(fromNumber(sum), y) end
		end
		if y.Layer == COORD_1 and y.Rank == EMPTY_COORD and y.Mag > 309 and y.Mag < EXP_LIMIT and band(y.Flags,FLAG_RECIPROCAL) == 0 and math.abs(n) >= 1e-15 and math.abs(n) < EXP_LIMIT then
			return makeRawTrusted(y.Sign,bor(y.Flags,FLAG_APPROXIMATE),y.Mag,COORD_1)
		end
		return addTrusted(fromNumber(n), y, false)
	end
	local x = if ta == "table" and (a :: any).__ApexToken == VALUE_TOKEN then a :: Value else coerce(a)
	local y = if tb == "table" and (b :: any).__ApexToken == VALUE_TOKEN then b :: Value else coerce(b)
	return addTrusted(x, y, false)
end

function ApexNum.sub(a: Input, b: Input): Value
	local ta = type(a)
	local tb = type(b)
	if ta == "number" and tb == "number" then
		local x = a :: number
		local y = b :: number
		local diff = x - y
		if abs(diff) < HUGE or diff ~= diff or abs(x) == HUGE or abs(y) == HUGE then return fromNumber(diff) end
		return addTrusted(fromNumber(x), fromNumber(y), true)
	end
	if ta == "table" and tb == "table" and (a :: any).__ApexToken == VALUE_TOKEN and (b :: any).__ApexToken == VALUE_TOKEN then
		local x = a :: Value
		local y = b :: Value
		local xm = x.Mag
		local ym = y.Mag
		if xm < HUGE and ym < HUGE and #x.Layer == 0 and #y.Layer == 0 and #x.Rank == 0 and #y.Rank == 0 then
			if x.Flags == 0 and y.Flags == 0 then
				local raw = (xm*x.Sign) - (ym*y.Sign)
				if math.abs(raw) >= 1 and math.abs(raw) < EXP_LIMIT then
					return {__ApexNum = true, __ApexToken = VALUE_TOKEN, Sign = if raw < 0 then -1 else 1, Mag = math.abs(raw), Flags = 0, Layer = EMPTY_COORD, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0}
				end
				if abs(raw) >= MIN_NORMAL and abs(raw) < HUGE then return fromNumber(raw) end
			end
			local xn = if x.Sign == 0 then 0 else (if band(x.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / xm else xm) * x.Sign
			local yn = if y.Sign == 0 then 0 else (if band(y.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / ym else ym) * y.Sign
			local diff = xn - yn
			if abs(diff) < HUGE then return withApproxFrom2(fromNumber(diff), x, y) end
		end
		return addTrusted(x, y, true)
	end
	if ta == "table" and (a :: any).__ApexToken == VALUE_TOKEN and tb == "number" then
		local x = a :: Value
		local n = b :: number
		if n == 0 then return cloneValue(x) end
		local xm = x.Mag
		if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and xm < HUGE then
			local raw = (xm*x.Sign) - n
			if math.abs(raw) >= 1 and math.abs(raw) < EXP_LIMIT then return {__ApexNum = true, __ApexToken = VALUE_TOKEN, Sign = if raw < 0 then -1 else 1, Mag = math.abs(raw), Flags = 0, Layer = EMPTY_COORD, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0} end
		end
		if abs(n) < HUGE and xm < HUGE and #x.Layer == 0 and #x.Rank == 0 then
			local xn = if x.Sign == 0 then 0 else (if band(x.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / xm else xm) * x.Sign
			local diff = xn - n
			if abs(diff) < HUGE then return withApproxFrom1(fromNumber(diff), x) end
		end
		if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag > 309 and x.Mag < EXP_LIMIT and band(x.Flags,FLAG_RECIPROCAL) == 0 and math.abs(n) >= 1e-15 and math.abs(n) < EXP_LIMIT then
			return makeRawTrusted(x.Sign,bor(x.Flags,FLAG_APPROXIMATE),x.Mag,COORD_1)
		end
		return addTrusted(x, fromNumber(n), true)
	end
	if ta == "number" and tb == "table" and (b :: any).__ApexToken == VALUE_TOKEN then
		local n = a :: number
		local y = b :: Value
		local ym = y.Mag
		if abs(n) < HUGE and ym < HUGE and #y.Layer == 0 and #y.Rank == 0 then
			local yn = if y.Sign == 0 then 0 else (if band(y.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / ym else ym) * y.Sign
			local diff = n - yn
			if abs(diff) < HUGE then return withApproxFrom1(fromNumber(diff), y) end
		end
		if y.Layer == COORD_1 and y.Rank == EMPTY_COORD and y.Mag > 309 and y.Mag < EXP_LIMIT and band(y.Flags,FLAG_RECIPROCAL) == 0 and math.abs(n) >= 1e-15 and math.abs(n) < EXP_LIMIT then
			return makeRawTrusted(-y.Sign,bor(y.Flags,FLAG_APPROXIMATE),y.Mag,COORD_1)
		end
		return addTrusted(fromNumber(n), y, true)
	end
	local x = if ta == "table" and (a :: any).__ApexToken == VALUE_TOKEN then a :: Value else coerce(a)
	local y = if tb == "table" and (b :: any).__ApexToken == VALUE_TOKEN then b :: Value else coerce(b)
	return addTrusted(x, y, true)
end

mulTrusted = function(x: Value, y: Value): Value
	if isNan(x.Mag) or isNan(y.Mag) then return makeNaN() end
	if x.Sign == 0 or y.Sign == 0 then
		if x.Mag == HUGE or y.Mag == HUGE then return makeNaN() end
		return makeZero()
	end

	local resultSign = x.Sign * y.Sign
	if x.Mag == HUGE or y.Mag == HUGE then return makeInfinity(resultSign) end
	-- A boxed unit is an exact identity, including recursive and hyper values.
	if x.Mag == 1 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD then
		return withApproxFrom1(if x.Sign < 0 then negTrusted(y) else cloneValue(y), x)
	end
	if y.Mag == 1 and y.Layer == EMPTY_COORD and y.Rank == EMPTY_COORD then
		return withApproxFrom1(if y.Sign < 0 then negTrusted(x) else cloneValue(x), y)
	end

	if (x.Layer == COORD_1 and x.Mag > 309) or (y.Layer == COORD_1 and y.Mag > 309) then
		local direct = layerProduct(x,y,false)
		if direct then return direct end
	end
	local xn = toFiniteNumberOrNil(x)
	local yn = toFiniteNumberOrNil(y)
	if xn ~= nil and yn ~= nil and abs(xn) >= MIN_NORMAL and abs(yn) >= MIN_NORMAL then
		local product = xn * yn
		if abs(product) >= MIN_NORMAL and abs(product) < HUGE then
			return withApproxFrom2(fromNumber(product), x, y)
		end
	end

	if coreCmp(x, y) == 0 and isReciprocalTrusted(x) ~= isReciprocalTrusted(y) then
		return withApproxFrom2(fromNumber(resultSign), x, y)
	end

	local out = pow10TrustedValue(addTrusted(log10AbsTrusted(x), log10AbsTrusted(y), false))
	if isApproximateTrusted(x) or isApproximateTrusted(y) then out = withApprox(out) end
	return applyResultSign(out, resultSign)
end

function ApexNum.mul(a: Input, b: Input): Value
	local ta = type(a)
	local tb = type(b)
	if ta == "number" and tb == "number" then
		local ax = a :: number
		local bx = b :: number
		local product = ax * bx
		if (abs(product) >= MIN_NORMAL and abs(product) < HUGE) or ax == 0 or bx == 0 or product ~= product or abs(ax) == HUGE or abs(bx) == HUGE then return fromNumber(product) end
		return mulTrusted(fromNumber(ax), fromNumber(bx))
	end
	if ta == "table" and tb == "table" and (a :: any).__ApexToken == VALUE_TOKEN and (b :: any).__ApexToken == VALUE_TOKEN then
		local x = a :: Value
		local y = b :: Value
		local xm = x.Mag
		local ym = y.Mag
		if xm < HUGE and ym < HUGE and #x.Layer == 0 and #y.Layer == 0 and #x.Rank == 0 and #y.Rank == 0 then
			if x.Flags == 0 and y.Flags == 0 then
				local raw = (xm*x.Sign) * (ym*y.Sign)
				if math.abs(raw) >= 1 and math.abs(raw) < EXP_LIMIT then
					return {__ApexNum = true, __ApexToken = VALUE_TOKEN, Sign = if raw < 0 then -1 else 1, Mag = math.abs(raw), Flags = 0, Layer = EMPTY_COORD, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0}
				end
				if abs(raw) >= MIN_NORMAL and abs(raw) < HUGE then return fromNumber(raw) end
			end
			local xn = if x.Sign == 0 then 0 else (if band(x.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / xm else xm) * x.Sign
			local yn = if y.Sign == 0 then 0 else (if band(y.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / ym else ym) * y.Sign
			local product = xn * yn
			if abs(product) >= MIN_NORMAL and abs(product) < HUGE then return withApproxFrom2(fromNumber(product), x, y) end
		end
		return mulTrusted(x, y)
	end
	if ta == "table" and (a :: any).__ApexToken == VALUE_TOKEN and tb == "number" then
		local x = a :: Value
		local n = b :: number
		if n == 1 then return cloneValue(x) end
		if n == -1 then return negTrusted(x) end
		if n == 0 then return if isNan(x.Mag) or x.Mag == HUGE then makeNaN() else makeZero() end
		local xm = x.Mag
		if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and xm < HUGE then
			local raw = (xm*x.Sign) * n
			if math.abs(raw) >= 1 and math.abs(raw) < EXP_LIMIT then return {__ApexNum = true, __ApexToken = VALUE_TOKEN, Sign = if raw < 0 then -1 else 1, Mag = math.abs(raw), Flags = 0, Layer = EMPTY_COORD, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0} end
		end
		if abs(n) < HUGE and xm < HUGE and #x.Layer == 0 and #x.Rank == 0 then
			local xn = if x.Sign == 0 then 0 else (if band(x.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / xm else xm) * x.Sign
			local product = xn * n
			if abs(product) >= MIN_NORMAL and abs(product) < HUGE then return withApproxFrom1(fromNumber(product), x) end
		end
		if x.Layer == COORD_1 and x.Mag > 309 then
			local out = scaleLarge(x,n,false,false)
			if out then return out end
		end
		return mulTrusted(x, fromNumber(n))
	end
	if ta == "number" and tb == "table" and (b :: any).__ApexToken == VALUE_TOKEN then
		local n = a :: number
		local x = b :: Value
		if n == 1 then return cloneValue(x) end
		if n == -1 then return negTrusted(x) end
		if n == 0 then return if isNan(x.Mag) or x.Mag == HUGE then makeNaN() else makeZero() end
		local xm = x.Mag
		if abs(n) < HUGE and xm < HUGE and #x.Layer == 0 and #x.Rank == 0 then
			local xn = if x.Sign == 0 then 0 else (if band(x.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / xm else xm) * x.Sign
			local product = n * xn
			if abs(product) >= MIN_NORMAL and abs(product) < HUGE then return withApproxFrom1(fromNumber(product), x) end
		end
		if x.Layer == COORD_1 and x.Mag > 309 then
			local out = scaleLarge(x,n,false,true)
			if out then return out end
		end
		return mulTrusted(fromNumber(n), x)
	end
	local x = if ta == "table" and (a :: any).__ApexToken == VALUE_TOKEN then a :: Value else coerce(a)
	local y = if tb == "table" and (b :: any).__ApexToken == VALUE_TOKEN then b :: Value else coerce(b)
	return mulTrusted(x, y)
end

divTrusted = function(x: Value, y: Value): Value
	if isNan(x.Mag) or isNan(y.Mag) then return makeNaN() end
	if y.Sign == 0 then
		if x.Sign == 0 then return makeNaN() end
		return makeInfinity(x.Sign)
	end
	if x.Sign == 0 then return makeZero() end
	if x.Mag == HUGE and y.Mag == HUGE then return makeNaN() end
	if x.Mag == HUGE then return makeInfinity(x.Sign * y.Sign) end
	if y.Mag == HUGE then return makeZero() end
	if y.Mag == 1 and y.Layer == EMPTY_COORD and y.Rank == EMPTY_COORD then
		return withApproxFrom1(if y.Sign < 0 then negTrusted(x) else cloneValue(x), y)
	end
	if x.Mag == 1 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD then
		local inverse = recipTrustedValue(y)
		return withApproxFrom1(if x.Sign < 0 then negTrusted(inverse) else inverse, x)
	end

	if (x.Layer == COORD_1 and x.Mag > 309) or (y.Layer == COORD_1 and y.Mag > 309) then
		local direct = layerProduct(x,y,true)
		if direct then return direct end
	end
	local xn = toFiniteNumberOrNil(x)
	local yn = toFiniteNumberOrNil(y)
	if xn ~= nil and yn ~= nil and abs(xn) >= MIN_NORMAL and abs(yn) >= MIN_NORMAL then
		local quotient = xn / yn
		if abs(quotient) >= MIN_NORMAL and abs(quotient) < HUGE then
			return withApproxFrom2(fromNumber(quotient), x, y)
		end
	end

	if sameAbsCore(x, y) then return withApproxFrom2(fromNumber(x.Sign * y.Sign), x, y) end

	local out = pow10TrustedValue(addTrusted(log10AbsTrusted(x), log10AbsTrusted(y), true))
	if isApproximateTrusted(x) or isApproximateTrusted(y) then out = withApprox(out) end
	return applyResultSign(out, x.Sign * y.Sign)
end

function ApexNum.div(a: Input, b: Input): Value
	local ta = type(a)
	local tb = type(b)
	if ta == "number" and tb == "number" then
		local ax = a :: number
		local bx = b :: number
		if bx == 0 then
			if ax == 0 or isNan(ax) then return makeNaN() end
			return makeInfinity(if ax < 0 then -1 else 1)
		end
		local quotient = ax / bx
		if (abs(quotient) >= MIN_NORMAL and abs(quotient) < HUGE) or ax == 0 or bx == 0 or quotient ~= quotient or abs(ax) == HUGE or abs(bx) == HUGE then return fromNumber(quotient) end
		return divTrusted(fromNumber(ax), fromNumber(bx))
	end
	if ta == "table" and tb == "table" and (a :: any).__ApexToken == VALUE_TOKEN and (b :: any).__ApexToken == VALUE_TOKEN then
		local x = a :: Value
		local y = b :: Value
		local xm = x.Mag
		local ym = y.Mag
		if xm < HUGE and ym < HUGE and #x.Layer == 0 and #y.Layer == 0 and #x.Rank == 0 and #y.Rank == 0 then
			if x.Flags == 0 and y.Flags == 0 then
				local raw = (xm*x.Sign) / (ym*y.Sign)
				if math.abs(raw) >= 1 and math.abs(raw) < EXP_LIMIT then
					return {__ApexNum = true, __ApexToken = VALUE_TOKEN, Sign = if raw < 0 then -1 else 1, Mag = math.abs(raw), Flags = 0, Layer = EMPTY_COORD, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0}
				end
				if abs(raw) >= MIN_NORMAL and abs(raw) < HUGE then return fromNumber(raw) end
			end
			local xn = if x.Sign == 0 then 0 else (if band(x.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / xm else xm) * x.Sign
			local yn = if y.Sign == 0 then 0 else (if band(y.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / ym else ym) * y.Sign
			local quotient = xn / yn
			if abs(quotient) >= MIN_NORMAL and abs(quotient) < HUGE then return withApproxFrom2(fromNumber(quotient), x, y) end
		end
		return divTrusted(x, y)
	end
	if ta == "table" and (a :: any).__ApexToken == VALUE_TOKEN and tb == "number" then
		local x = a :: Value
		local n = b :: number
		if n == 1 then return cloneValue(x) end
		if n == -1 then return negTrusted(x) end
		local xm = x.Mag
		if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and xm < HUGE then
			local raw = (xm*x.Sign) / n
			if math.abs(raw) >= 1 and math.abs(raw) < EXP_LIMIT then return {__ApexNum = true, __ApexToken = VALUE_TOKEN, Sign = if raw < 0 then -1 else 1, Mag = math.abs(raw), Flags = 0, Layer = EMPTY_COORD, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0} end
		end
		if abs(n) < HUGE and xm < HUGE and #x.Layer == 0 and #x.Rank == 0 then
			local xn = if x.Sign == 0 then 0 else (if band(x.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / xm else xm) * x.Sign
			local quotient = xn / n
			if abs(quotient) >= MIN_NORMAL and abs(quotient) < HUGE then return withApproxFrom1(fromNumber(quotient), x) end
		end
		if x.Layer == COORD_1 and x.Mag > 309 then
			local out = scaleLarge(x,n,true,false)
			if out then return out end
		end
		return divTrusted(x, fromNumber(n))
	end
	if ta == "number" and tb == "table" and (b :: any).__ApexToken == VALUE_TOKEN then
		local n = a :: number
		local y = b :: Value
		local ym = y.Mag
		if abs(n) < HUGE and ym < HUGE and #y.Layer == 0 and #y.Rank == 0 then
			local yn = if y.Sign == 0 then 0 else (if band(y.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / ym else ym) * y.Sign
			local quotient = n / yn
			if abs(quotient) >= MIN_NORMAL and abs(quotient) < HUGE then return withApproxFrom1(fromNumber(quotient), y) end
		end
		if y.Layer == COORD_1 and y.Mag > 309 then
			local out = scaleLarge(y,n,true,true)
			if out then return out end
		end
		return divTrusted(fromNumber(n), y)
	end
	local x = if ta == "table" and (a :: any).__ApexToken == VALUE_TOKEN then a :: Value else coerce(a)
	local y = if tb == "table" and (b :: any).__ApexToken == VALUE_TOKEN then b :: Value else coerce(b)
	return divTrusted(x, y)
end

local isIntegerTrusted: (Value) -> boolean
local parityTrusted: (Value) -> number?

-- Keep a square or cube in registers only when the intermediate is exactly representable as a plain value.
local function smallPower(a: Value, p: number): Value?
	if (p == 2 or p == 3) and a.Flags == 0 and a.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD then
		local mag = a.Mag
		if mag >= 1 and mag < EXP_LIMIT then
			local square = mag * mag
			if p == 2 then return fromNumber(square) end
			if square < EXP_LIMIT then return fromNumber(square * (a.Sign * mag)) end
		end
	end
	return nil
end

local function powTrusted(a: Value, p: Value): Value
	if (p.Mag == 2 or p.Mag == 3) and p.Sign == 1 and p.Flags == 0 and p.Layer == EMPTY_COORD and p.Rank == EMPTY_COORD then
		local out = smallPower(a,p.Mag)
		if out then return out end
	end
	-- x^0 and 1^x are canonical identities, including NaN in the unused side.
	if p.Sign == 0 and not isNan(p.Mag) then return makeOne() end
	if not isNan(a.Mag) and a.Sign > 0 and not isReciprocalTrusted(a)
		and #a.Layer == 0 and #a.Rank == 0 and a.Mag == 1 then
		return makeOne()
	end
	if isNan(a.Mag) or isNan(p.Mag) then return makeNaN() end

	if a.Sign == 0 then return if p.Sign < 0 then makeInfinity(1) else makeZero() end

	local pn = toFiniteNumberOrNil(p)
	if a.Mag == HUGE then
		if a.Sign > 0 then return if p.Sign < 0 then makeZero() else makeInfinity(1) end
		if not isIntegerTrusted(p) then return makeNaN() end
		local exponentParity = parityTrusted(p)
		if exponentParity == nil then return makeNaN() end
		if p.Sign < 0 then return makeZero() end
		return makeInfinity(if exponentParity == 1 then -1 else 1)
	end

	local negativeResult = false
	if a.Sign < 0 then
		if not isIntegerTrusted(p) then return makeNaN() end
		local exponentParity = parityTrusted(p)
		if exponentParity == nil then return makeNaN() end
		negativeResult = exponentParity == 1
	end

	if pn ~= nil then
		if pn == 1 then return cloneValue(a) end
		if pn == -1 then return recipTrustedValue(a) end
		if pn == 2 then
			local out = mulTrusted(a, a)
			return out
		end
		if pn == 3 then
			local squared = mulTrusted(a, a)
			return mulTrusted(squared, a)
		end
	end

	local an = toFiniteNumberOrNil(a)
	if an ~= nil and pn ~= nil and abs(an) >= MIN_NORMAL then
		local native = abs(an) ^ pn
		if abs(native) >= MIN_NORMAL and abs(native) < HUGE then
			local out = withApproxFrom2(fromNumber(native), a, p)
			return if negativeResult then negTrusted(out) else out
		end
	end

	local out = pow10TrustedValue(mulTrusted(log10AbsTrusted(a), p))
	if isApproximateTrusted(a) or isApproximateTrusted(p) then out = withApprox(out) end
	if negativeResult then out = negTrusted(out) end
	return out
end

local function powNativeExponentTrusted(a: Value, p: number): Value
	if p == 2 or p == 3 then
		local out = smallPower(a,p)
		if out then return out end
	end
	if p == 0 and not isNan(p) then return makeOne() end
	if not isNan(a.Mag) and a.Sign > 0 and not isReciprocalTrusted(a) and #a.Layer == 0 and #a.Rank == 0 and a.Mag == 1 then return makeOne() end
	if isNan(a.Mag) or isNan(p) then return makeNaN() end
	if a.Sign == 0 then return if p < 0 then makeInfinity(1) else makeZero() end
	if p == 1 then return cloneValue(a) end
	if p == -1 then return recipTrustedValue(a) end
	if p == 2 then return mulTrusted(a, a) end
	if p == 3 then return mulTrusted(mulTrusted(a, a), a) end
	local integerP = not isInf(p) and p == floor(p)
	local negativeResult = false
	if a.Mag == HUGE then
		if a.Sign > 0 then return if p < 0 then makeZero() else makeInfinity(1) end
		if not integerP then return makeNaN() end
		if p < 0 then return makeZero() end
		return makeInfinity(if p % 2 ~= 0 then -1 else 1)
	end
	if a.Sign < 0 then
		if not integerP then return makeNaN() end
		negativeResult = p % 2 ~= 0
	end
	if a.Layer == COORD_1 and a.Rank == EMPTY_COORD and a.Mag > 309 and a.Mag < EXP_LIMIT and math.abs(p) < EXP_LIMIT then
		local factor = if math.abs(p) < 1 then 1/(1/p) else p
		local e = a.Mag*factor
		if math.abs(e) > 308 and math.abs(e) < EXP_LIMIT then
			local flags = if e < 0 then bit32.bxor(a.Flags,FLAG_RECIPROCAL) else a.Flags
			return makeRawTrusted(if negativeResult then -1 else 1,flags,math.abs(e),COORD_1)
		end
	end
	local an = toFiniteNumberOrNil(a)
	if an ~= nil and abs(an) >= MIN_NORMAL then
		local native = abs(an) ^ p
		if abs(native) >= MIN_NORMAL and abs(native) < HUGE then
			local out = withApproxFrom1(fromNumber(native), a)
			return if negativeResult then negTrusted(out) else out
		end
	end
	local out = pow10TrustedValue(mulTrusted(log10AbsTrusted(a), fromNumber(p)))
	if isApproximateTrusted(a) then out = withApprox(out) end
	if negativeResult then out = negTrusted(out) end
	return out
end

function ApexNum.pow(base: Input, exponent: Input): Value
	local tb = typeof_(base)
	local te = typeof_(exponent)
	if te == "number" then
		local p = exponent :: number
		if p == 0 and not isNan(p) then return makeOne() end
		if tb == "table" and (base :: any).__ApexToken == VALUE_TOKEN then return powNativeExponentTrusted(base :: Value, p) end
	end
	if tb == "number" and te == "number" then
		local a = base :: number
		local p = exponent :: number
		if p == 0 then return makeOne() end
		if a == 1 then return makeOne() end
		if isNan(a) or isNan(p) then return makeNaN() end
		if a == 0 then return if p < 0 then makeInfinity(1) else makeZero() end
		if a < 0 and (isInf(p) or p ~= floor(p)) then return makeNaN() end
		local native = a ^ p
		if isNan(native) or isInf(a) or isInf(p) or (abs(native) >= MIN_NORMAL and abs(native) < HUGE) then return fromNumber(native) end
		return powTrusted(fromNumber(a), fromNumber(p))
	end
	local a = if tb == "table" and (base :: any).__ApexToken == VALUE_TOKEN then base :: Value else coerce(base)
	local p = if te == "table" and (exponent :: any).__ApexToken == VALUE_TOKEN then exponent :: Value else coerce(exponent)
	return powTrusted(a, p)
end

function ApexNum.sqrt(value: Input): Value
	if typeof_(value) == "number" then
		local n = value :: number
		if n < 0 then return makeNaN() end
		return fromNumber(math.sqrt(n))
	end

	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if x.Sign < 0 then return makeNaN() end
	if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and x.Mag < EXP_LIMIT and x.Sign > 0 then
		local n = x.Sign*x.Mag
		return fromNumber(math.sqrt(n))
	end
	if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag > 309 then
		local e = x.Mag * (0.5)
		if e > 308 and e < EXP_LIMIT and x.Mag < EXP_LIMIT then return makeRawTrusted(1,x.Flags,e,COORD_1) end
	end
	local n = toFiniteNumberOrNil(x)
	if n ~= nil and (n == 0 or abs(n) >= MIN_NORMAL) then return withApproxFrom1(fromNumber(math.sqrt(n)), x) end
	local out = pow10TrustedValue(mulTrusted(log10AbsTrusted(x), VALUE_HALF))
	return withApproxFrom1(out, x)
end

local function cubeRoot(n: number): number
	local x = abs(n)
	if x == 0 or x == HUGE then return n end
	local a = x ^ (1/3)
	a += (x / (a*a) - a) / 3
	return if n < 0 then -a else a
end

function ApexNum.cbrt(value: Input): Value
	if typeof_(value) == "number" then
		local n = value :: number
		return fromNumber(cubeRoot(n))
	end

	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and x.Mag < EXP_LIMIT then
		local n = x.Sign*x.Mag
		return fromNumber(cubeRoot(n))
	end
	if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag > 309 then
		local e = x.Mag / 3
		if e > 308 and e < EXP_LIMIT and x.Mag < EXP_LIMIT then
			local flags = if x.Mag % 3 == 0 and x.Mag == floor(x.Mag) then x.Flags else bor(x.Flags,FLAG_APPROXIMATE)
			return makeRawTrusted(x.Sign,flags,e,COORD_1)
		end
	end
	local n = toFiniteNumberOrNil(x)
	if n ~= nil and (n == 0 or abs(n) >= MIN_NORMAL) then
		return withApproxFrom1(fromNumber(cubeRoot(n)),x)
	end

	local out = pow10TrustedValue(mulTrusted(log10AbsTrusted(x), VALUE_THIRD))
	out = withApproxFrom1(out, x)
	return if x.Sign < 0 then negTrusted(out) else out
end

function ApexNum.square(value: Input): Value
	if typeof_(value) == "number" then
		local n = value :: number
		local squared = n * n
		if isNan(squared) or isInf(n) or n == 0 or (abs(squared) >= MIN_NORMAL and abs(squared) < HUGE) then
			return fromNumber(squared)
		end
		return powTrusted(fromNumber(n), RANK2_VALUE)
	end
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if x.Sign == 0 and x.Mag == 0 then return makeZero() end
	if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and x.Mag < EXP_LIMIT then
		local n = x.Sign*x.Mag
		return fromNumber(n*n)
	end
	if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag > 309 then
		local e = x.Mag * (2)
		if e > 308 and e < EXP_LIMIT and x.Mag < EXP_LIMIT then return makeRawTrusted(1,x.Flags,e,COORD_1) end
	end
	local n = toFiniteNumberOrNil(x)
	if n ~= nil then
		local squared = n * n
		if abs(squared) >= MIN_NORMAL and abs(squared) < HUGE then return withApproxFrom1(fromNumber(squared), x) end
	end
	return withApproxFrom1(pow10TrustedValue(mulTrusted(log10AbsTrusted(x), RANK2_VALUE)), x)
end

function ApexNum.cube(value: Input): Value
	if typeof_(value) == "number" then
		local n = value :: number
		local cubed = n * n * n
		if isNan(cubed) or isInf(n) or n == 0 or (abs(cubed) >= MIN_NORMAL and abs(cubed) < HUGE) then
			return fromNumber(cubed)
		end
		return powTrusted(fromNumber(n), RANK3_VALUE)
	end
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if x.Sign == 0 and x.Mag == 0 then return makeZero() end
	if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and x.Mag < EXP_LIMIT then
		local n = x.Sign*x.Mag
		return fromNumber(n*n*n)
	end
	if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag > 309 then
		local e = x.Mag * (3)
		if e > 308 and e < EXP_LIMIT and x.Mag < EXP_LIMIT then return makeRawTrusted(x.Sign,x.Flags,e,COORD_1) end
	end
	local n = toFiniteNumberOrNil(x)
	if n ~= nil then
		local cubed = n * n * n
		if abs(cubed) >= MIN_NORMAL and abs(cubed) < HUGE then return withApproxFrom1(fromNumber(cubed), x) end
	end
	local out = withApproxFrom1(pow10TrustedValue(mulTrusted(log10AbsTrusted(x), RANK3_VALUE)), x)
	return if x.Sign < 0 then negTrusted(out) else out
end

do
	-- Multiply residues without forming an inexact product above 2^53.
	local function mulMod(a: number,b: number,d: number): number
		if d <= 94906265 then return math.fmod(a*b,d) end
		local r = 0
		while b > 0 do
			if b % 2 == 1 then r = if r >= d-a then r-(d-a) else r+a end
			b = math.floor(b/2)
			if b > 0 then a = if a >= d-a then a-(d-a) else a+a end
		end
		return r
	end

	-- Subtract exact exponents before any conversion to a native float.
	local function powerExponent(x: Value): number?
		if x.Rank ~= EMPTY_COORD or x.Flags > FLAG_RECIPROCAL or x.Sign == 0 then return nil end
		local e = x.Mag
		if x.Layer == EMPTY_COORD then
			if e < 1 or e > 1e15 then return nil end
			local k = math.round(math.log10(e))
			if e ~= 10^k and (x.Flags ~= FLAG_RECIPROCAL or 1/e ~= 10^(-k)) then return nil end
			e = k
		elseif x.Layer ~= COORD_1 or e > MAX_SAFE_INTEGER or e ~= floor(e) then
			return nil
		end
		return if x.Flags == FLAG_RECIPROCAL then -e else e
	end

	local function powerDifference(x: Value,y: Value): number?
		local a = powerExponent(x)
		if a == nil then return nil end
		local b = powerExponent(y)
		if b == nil or a < b then return nil end
		return a-b
	end

	local function decimalResidue(x: Value,y: Value,truncating: boolean): number?
		if x.Layer ~= COORD_1 or x.Rank ~= EMPTY_COORD or x.Flags ~= 0 or x.Mag < 1 or x.Mag > MAX_SAFE_INTEGER or x.Mag ~= math.floor(x.Mag) then return nil end
		local d = y.Mag
		if y.Flags ~= 0 or y.Layer ~= EMPTY_COORD or y.Rank ~= EMPTY_COORD or d < 1 or d > MAX_SAFE_INTEGER or d ~= math.floor(d) then return nil end
		if d == 1 or d == 2 then return 0 end
		local n,base,r = x.Mag,10%d,1
		while n > 0 do
			if n%2 == 1 then r = mulMod(r,base,d) end
			n = math.floor(n/2)
			if n > 0 then base = mulMod(base,base,d) end
		end
		if r == 0 then return 0 end
		if truncating or x.Sign == y.Sign then return x.Sign*r end
		return y.Sign*(d-r)
	end

	-- A single-layer logarithmic pair can retain a useful fractional quotient even
	-- when neither operand fits in f64. Reject cancellation near integer boundaries.
	-- This is an approximate residual, never an exact integer remainder guarantee.
	local function approximateLogQuotient(x: Value, y: Value): (number?, number?)
		if x.Layer ~= COORD_1 or y.Layer ~= COORD_1 or x.Rank ~= EMPTY_COORD or y.Rank ~= EMPTY_COORD then return nil, nil end
		if x.Sign == 0 or y.Sign == 0 or isNan(x.Mag) or isNan(y.Mag) or x.Mag == HUGE or y.Mag == HUGE then return nil, nil end
		local lx = if isReciprocalTrusted(x) then -x.Mag else x.Mag
		local ly = if isReciprocalTrusted(y) then -y.Mag else y.Mag
		local delta = lx - ly
		if delta < 0 or delta > 6 then return nil, nil end
		local ratio = 10 ^ delta
		local q = floor(ratio)
		local f = ratio - q
		local errorBound = 8 * FLOAT_EPSILON * (1 + LN10 * (abs(lx) + abs(ly))) * ratio
		if f <= errorBound or 1 - f <= errorBound then return nil, nil end
		return q, f
	end

	local function approximateRemainder(x: Value, y: Value, fraction: number, truncating: boolean): Value
		if truncating then
			local result = mulTrusted(y, fromNumber(if x.Sign == y.Sign then fraction else -fraction))
			return withApprox(result)
		end
		local f = if x.Sign == y.Sign then fraction else 1 - fraction
		return withApprox(mulTrusted(y, fromNumber(f)))
	end

	-- Compute a safe quotient digit by digit, including when 10^n itself is inexact in f64.
	local function decimalQuotient(x: Value,y: Value,remainder: number): Value
		local d = y.Mag
		if d == 1 then return if y.Sign < 0 then negTrusted(x) else cloneValue(x) end
		if x.Mag <= 31 then
			local q,r = 0,1
			for _=1,x.Mag do
				local term,digit = r,0
				r = 0
				for _=1,10 do
					if r >= d-term then
						r -= d-term
						digit += 1
					else
						r += term
					end
				end
				q = q*10+digit
				if q > MAX_SAFE_INTEGER then break end
			end
			if x.Sign ~= y.Sign and remainder ~= 0 then q += 1 end
			if q <= MAX_SAFE_INTEGER then return fromNumber(x.Sign*y.Sign*q) end
		end
		local q = divTrusted(x,y)
		return if remainder == 0 then q else withApprox(q)
	end

function ApexNum.mod(a: Input, b: Input): Value
	if typeof_(a) == "number" and typeof_(b) == "number" then
		local x = a :: number
		local y = b :: number
		if abs(x) < HUGE and abs(y) < HUGE and y ~= 0 then
			local r = math.fmod(x,y)
			if r ~= 0 and (r < 0) ~= (y < 0) then r += y end
			return fromNumber(r)
		end
		if isNan(x) or isNan(y) or y == 0 or isInf(x) then return makeNaN() end
		if isInf(y) then
			if x == 0 or (x > 0) == (y > 0) then return fromNumber(x) end
			return fromNumber(y)
		end
		return fromNumber(x % y)
	end

	local ax = coerce(a)
	local bx = coerce(b)
	if isNan(ax.Mag) or isNan(bx.Mag) or bx.Sign == 0 then return makeNaN() end
	if ax.Mag == HUGE then return makeNaN() end
	if ax.Sign == 0 then return makeZero() end
	if bx.Mag == HUGE then return if ax.Sign == bx.Sign then cloneValue(ax) else cloneValue(bx) end

	if bx.Layer == COORD_1 or bx.Flags == FLAG_RECIPROCAL then
		local gap = powerDifference(ax,bx)
		if gap ~= nil then return makeZero() end
	end
	if ax.Layer == COORD_1 then
		local residue = decimalResidue(ax,bx,false)
		if residue ~= nil then return fromNumber(residue) end
	end
	if isReciprocalTrusted(ax) and absCmp(ax,bx) < 0 then
		if ax.Sign ~= bx.Sign then return withApproxFrom2(addTrusted(ax,bx,false),ax,bx) end
		return cloneValue(ax)
	end
	local x = toFiniteNumberOrNil(ax)
	local y = toFiniteNumberOrNil(bx)
	if x ~= nil and y ~= nil and y ~= 0 then
		return withApproxFrom2(ApexNum.mod(x,y), ax, bx)
	end

	-- Exact symbolic integer remainders for the most common tiny divisors.
	-- These avoid returning NaN for values such as 10^1000 % 2.
	if y ~= nil and isIntegerTrusted(ax) then
		local ay = abs(y)
		if ay == 1 then return makeZero() end
		if ay == 2 then
			local parity = parityTrusted(ax)
			if parity ~= nil then
				if parity == 0 then return makeZero() end
				return fromNumber(if y < 0 then -1 else 1)
			end
		end
	end

	if sameAbsCore(ax, bx) then return makeZero() end
	if absCmp(ax, bx) < 0 then
		if ax.Sign == 0 or ax.Sign == bx.Sign then return cloneValue(ax) end
		return withApproxFrom2(addTrusted(ax, bx, false), ax, bx)
	end
	local _, fraction = approximateLogQuotient(ax, bx)
	if fraction ~= nil then return approximateRemainder(ax, bx, fraction, false) end
	return makeNaN()
end


-- Truncating remainder, distinct from mod(): rem(-5,3)=-2 while mod(-5,3)=1.
function ApexNum.rem(a: Input, b: Input): Value
	if typeof_(a) == "number" and typeof_(b) == "number" then
		local x, y = a :: number, b :: number
		if abs(x) < HUGE and abs(y) < HUGE and y ~= 0 then return fromNumber(math.fmod(x,y)) end
	end
	local ax = coerce(a)
	local bx = coerce(b)
	if isNan(ax.Mag) or isNan(bx.Mag) or bx.Sign == 0 then return makeNaN() end
	if ax.Mag == HUGE then return makeNaN() end
	if bx.Mag == HUGE then return cloneValue(ax) end
	if ax.Sign == 0 then return makeZero() end

	if bx.Layer == COORD_1 or bx.Flags == FLAG_RECIPROCAL then
		local gap = powerDifference(ax,bx)
		if gap ~= nil then return makeZero() end
	end
	if ax.Layer == COORD_1 then
		local residue = decimalResidue(ax,bx,true)
		if residue ~= nil then return fromNumber(residue) end
	end
	if isReciprocalTrusted(ax) and absCmp(ax,bx) < 0 then
		return cloneValue(ax)
	end
	local x = toFiniteNumberOrNil(ax)
	local y = toFiniteNumberOrNil(bx)
	if x ~= nil and y ~= nil then
		return withApproxFrom2(fromNumber(math.fmod(x,y)), ax, bx)
	end

	if y ~= nil and isIntegerTrusted(ax) then
		local ay = abs(y)
		if ay == 1 then return makeZero() end
		if ay == 2 then
			local parity = parityTrusted(ax)
			if parity ~= nil then
				if parity == 0 then return makeZero() end
				return fromNumber(if ax.Sign < 0 then -1 else 1)
			end
		end
	end

	if sameAbsCore(ax, bx) then return makeZero() end
	if absCmp(ax, bx) < 0 then return cloneValue(ax) end
	local _, fraction = approximateLogQuotient(ax, bx)
	if fraction ~= nil then return approximateRemainder(ax, bx, fraction, true) end
	return makeNaN()
end

-- Floor quotient + modulo pair. The remainder always matches mod().
function ApexNum.divmod(a: Input, b: Input): (Value, Value)
	if typeof_(a) == "number" and typeof_(b) == "number" then
		local x, y = a :: number, b :: number
		if abs(x) < HUGE and abs(y) < HUGE and y ~= 0 then
			local r = math.fmod(x,y)
			-- x-r can round away the remainder even for an exactly representable quotient.
			if math.abs(x) > MAX_SAFE_INTEGER and math.abs(y) >= 1 and math.abs(x/y) <= MAX_SAFE_INTEGER and r ~= 0 then
				local left,step,bit,q = math.abs(x),math.abs(y),1,0
				while step <= left*0.5 do
					step *= 2
					bit *= 2
				end
				while bit >= 1 do
					if left >= step then
						left -= step
						q += bit
					end
					step *= 0.5
					bit *= 0.5
				end
				if (x < 0) ~= (y < 0) then q,r = -q-1,r+y end
				return fromNumber(q),fromNumber(r)
			end
			local q = math.round((x-r)/y)
			if r ~= 0 and (r < 0) ~= (y < 0) then r, q = r+y, q-1 end
			if abs(q) == HUGE then return ApexNum.div(x,y), fromNumber(r) end
			return fromNumber(q), fromNumber(r)
		end
	end
	local ax = coerce(a)
	local bx = coerce(b)
	if isNan(ax.Mag) or isNan(bx.Mag) or bx.Sign == 0 or ax.Mag == HUGE then
		local nan = makeNaN()
		return nan, cloneValue(nan)
	end
	if bx.Mag == HUGE then
		if ax.Sign == 0 or ax.Sign == bx.Sign then return makeZero(), cloneValue(ax) end
		return fromNumber(-1), cloneValue(bx)
	end

	if bx.Layer == COORD_1 or bx.Flags == FLAG_RECIPROCAL then
		local gap = powerDifference(ax,bx)
		if gap ~= nil then
			local q = pow10NativeValue(gap)
			if ax.Sign ~= bx.Sign then q = negTrusted(q) end
			if gap > MAX_SAFE_INTEGER then q = withApprox(q) end
			return q,makeZero()
		end
	end
	if ax.Layer == COORD_1 then
		local residue = decimalResidue(ax,bx,false)
		if residue ~= nil then return decimalQuotient(ax,bx,residue),fromNumber(residue) end
	end
	if ax.Sign == 0 then return makeZero(),makeZero() end
	if absCmp(ax,bx) < 0 then
		return fromNumber(if ax.Sign == bx.Sign then 0 else -1),ApexNum.mod(ax,bx)
	end
	local x = toFiniteNumberOrNil(ax)
	local y = toFiniteNumberOrNil(bx)
	if x ~= nil and y ~= nil then
		local q,r = ApexNum.divmod(x,y)
		return withApproxFrom2(q,ax,bx),withApproxFrom2(r,ax,bx)
	end

	if ax.Sign == 0 then return makeZero(), makeZero() end
	if y ~= nil and abs(y) == 1 and isIntegerTrusted(ax) then
		local quotient = if y < 0 then negTrusted(ax) else cloneValue(ax)
		return quotient, makeZero()
	end
	if sameAbsCore(ax, bx) then
		local q = ax.Sign * bx.Sign
		return fromNumber(q), makeZero()
	end
	local q, fraction = approximateLogQuotient(ax, bx)
	if q ~= nil and fraction ~= nil then
		local quotient = if ax.Sign == bx.Sign then q else -q - 1
		return withApprox(fromNumber(quotient)), approximateRemainder(ax, bx, fraction, false)
	end

	local nan = makeNaN()
	return nan, cloneValue(nan)
end

end

do
	local function integer(value: Input): number?
		local n: number?
		if type(value) == "number" then n = value else
			local x = coerce(value)
			if isApproximateTrusted(x) then return nil end
			n = toFiniteNumberOrNil(x)
		end
		if not n or abs(n) > MAX_SAFE_INTEGER or n ~= floor(n) then return nil end
		return abs(n)
	end
	local function gcd(x: number,y: number): number
		while y ~= 0 do x,y = y,x%y end
		return x
	end
	function ApexNum.gcd(a: Input, b: Input): Value
		local x,y = integer(a),integer(b)
		if not x or not y then return makeNaN() end
		return fromNumber(gcd(x,y))
	end
	function ApexNum.lcm(a: Input, b: Input): Value
		local x,y = integer(a),integer(b)
		if not x or not y then return makeNaN() end
		if x == 0 or y == 0 then return makeZero() end
		local n = (x/gcd(x,y))*y
		return if n <= MAX_SAFE_INTEGER then fromNumber(n) else withApprox(fromNumber(n))
	end
end

function ApexNum.exp(value: Input): Value
	if typeof_(value) == "number" then
		local n = value :: number
		if isNan(n) then return makeNaN() end
		if n == HUGE then return makeInfinity(1) end
		if n == -HUGE then return makeZero() end
		local native = math.exp(n)
		if native >= MIN_NORMAL and native < HUGE then return fromNumber(native) end
		return pow10NativeValue(n * INV_LN10)
	end
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	local n = toFiniteNumberOrNil(x)
	if n ~= nil then return withApproxFrom1(ApexNum.exp(n),x) end
	return pow10TrustedValue(mulTrusted(x, VALUE_INV_LN10))
end

function ApexNum.exp2(value: Input): Value
	if typeof_(value) == "number" then
		local n = value :: number
		if isNan(n) then return makeNaN() end
		local native = 2 ^ n
		if native >= MIN_NORMAL and native < HUGE then return fromNumber(native) end
		return pow10NativeValue(n * LOG10_2)
	end
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	local n = toFiniteNumberOrNil(x)
	if n ~= nil then return withApproxFrom1(ApexNum.exp2(n),x) end
	return pow10TrustedValue(mulTrusted(x, VALUE_LOG10_2))
end

function ApexNum.log2(value: Input): Value
	if typeof_(value) == "number" then
		local n = value :: number
		if n < 0 or isNan(n) then return makeNaN() end
		if n == 0 then return makeInfinity(-1) end
		return fromNumber(math.log(n,2))
	end
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if x.Sign < 0 or isNan(x.Mag) then return makeNaN() end
	if x.Sign == 0 then return makeInfinity(-1) end
	if #x.Layer == 0 and #x.Rank == 0 then
		local n = math.log(x.Mag,2)
		return withApproxFrom1(fromNumber(if isReciprocalTrusted(x) then -n else n),x)
	end
	return mulTrusted(log10AbsTrusted(x), VALUE_LOG2_10)
end

function ApexNum.log1p(value: Input): Value
	if typeof_(value) == "number" then
		local n = value :: number
		if isNan(n) or n < -1 then return makeNaN() end
		if n == -1 then return makeInfinity(-1) end
		if n == HUGE then return makeInfinity(1) end
		return fromNumber(log1pStable(n))
	end

	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if isNan(x.Mag) then return makeNaN() end
	if x.Sign < 0 and not isReciprocalTrusted(x) then
		if x.Mag == 1 and #x.Layer == 0 and #x.Rank == 0 then return makeInfinity(-1) end
		return makeNaN()
	end
	if x.Mag == HUGE then return if x.Sign > 0 then makeInfinity(1) else makeNaN() end

	if isReciprocalTrusted(x) and #x.Layer > 0 and (x.Layer ~= COORD_1 or x.Mag >= 308) then return withApprox(cloneValue(x)) end
	-- Near -1 use the retained reciprocal denominator directly instead of
	-- subtracting a rounded reciprocal from 1.
	if x.Sign < 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and isReciprocalTrusted(x) and x.Mag > 1 and x.Mag < 2 then
		return withApproxFrom1(fromNumber(math.log((x.Mag - 1) / x.Mag)), x)
	end
	local n = toFiniteNumberOrNil(x)
	if n ~= nil then return withApproxFrom1(fromNumber(log1pStable(n)), x) end

	-- For |x| << 1, log(1+x) = x + O(x^2). This avoids losing x when
	-- 1+x rounds structurally back to 1.
	if isReciprocalTrusted(x) then return withApprox(cloneValue(x)) end

	-- For enormous positive x, log(1+x) and log(x) are indistinguishable at
	-- ApexNum's retained precision.
	if x.Sign > 0 then return withApprox(ApexNum.ln(x)) end
	return ApexNum.ln(ApexNum.add(1, x))
end

function ApexNum.expm1(value: Input): Value
	if typeof_(value) == "number" then
		local n = value :: number
		if isNan(n) then return makeNaN() end
		if n == HUGE then return makeInfinity(1) end
		if n == -HUGE then return fromNumber(-1) end
		local native = expMinusOne(n)
		if not isInf(native) then return fromNumber(native) end
		return ApexNum.sub(ApexNum.exp(n), 1)
	end

	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if isNan(x.Mag) then return makeNaN() end
	if x.Mag == HUGE then return if x.Sign > 0 then makeInfinity(1) else fromNumber(-1) end
	if isReciprocalTrusted(x) and #x.Layer > 0 and (x.Layer ~= COORD_1 or x.Mag >= 308) then return withApprox(cloneValue(x)) end
	local n = toFiniteNumberOrNil(x)
	if n ~= nil then return withApproxFrom1(ApexNum.expm1(n), x) end
	if isReciprocalTrusted(x) then return withApprox(cloneValue(x)) end
	if x.Sign < 0 then return withApprox(fromNumber(-1)) end
	return withApprox(ApexNum.exp(x))
end

function ApexNum.root(value: Input, degree: Input): Value
	if degree == 2 then return ApexNum.sqrt(value) end
	if degree == 3 then return ApexNum.cbrt(value) end
	if type(value) == "number" and type(degree) == "number" and degree ~= 0 and abs(degree) < HUGE and abs(value) < HUGE then
		if value < 0 and (degree % 2 ~= 1 or abs(degree) > MAX_SAFE_INTEGER) then return makeNaN() end
		local r = abs(value) ^ (1 / degree)
		if r >= MIN_NORMAL and r < HUGE then return fromNumber(if value < 0 then -r else r) end
	end
	local d = coerce(degree)
	if #d.Layer == 0 and #d.Rank == 0 and d.Flags == 0 and d.Sign == 1 then
		if d.Mag == 2 then return ApexNum.sqrt(value) end
		if d.Mag == 3 then return ApexNum.cbrt(value) end
	end
	if isNan(d.Mag) or d.Sign == 0 or d.Mag == HUGE then return makeNaN() end

	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if isNan(x.Mag) then return makeNaN() end
	if x.Sign == 0 then
		return if d.Sign < 0 then makeInfinity(1) else makeZero()
	end

	if x.Sign < 0 then
		if not isIntegerTrusted(d) or parityTrusted(d) ~= 1 then return makeNaN() end
		local out = powTrusted(absTrusted(x), recipTrustedValue(d))
		return negTrusted(out)
	end
	return powTrusted(x, recipTrustedValue(d))
end

ApexNum.nthRoot = ApexNum.root

function ApexNum.clamp(value: Input, minimum: Input, maximum: Input): Value
	if type(value) == "number" and type(minimum) == "number" and type(maximum) == "number" then
		if not (minimum <= maximum) or value ~= value then return makeNaN() end
		return fromNumber(math.clamp(value,minimum,maximum))
	end
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	local lo = coerce(minimum)
	local hi = coerce(maximum)
	if isNan(x.Mag) or isNan(lo.Mag) or isNan(hi.Mag) then return makeNaN() end
	if cmpTrusted(lo, hi) > 0 then return makeNaN() end
	if cmpTrusted(x, lo) < 0 then return cloneValue(lo) end
	if cmpTrusted(x, hi) > 0 then return cloneValue(hi) end
	return cloneValue(x)
end

function ApexNum.lerp(a: Input, b: Input, alpha: Input): Value
	if type(a) == "number" and type(b) == "number" and type(alpha) == "number" and abs(a) < HUGE and abs(b) < HUGE and alpha >= 0 and alpha <= 1 then
		if a == b or alpha == 0 then return fromNumber(a) end
		if alpha == 1 then return fromNumber(b) end
		if (a < 0) ~= (b < 0) then return fromNumber((1-alpha)*a + alpha*b) end
		return fromNumber(if alpha <= 0.5 then a + alpha*(b-a) else b + (1-alpha)*(a-b))
	end
	local t = coerce(alpha)
	if isNan(t.Mag) then return makeNaN() end
	if t.Sign == 0 then return cloneValue(coerce(a)) end
	if t.Sign > 0 and not isReciprocalTrusted(t) and #t.Layer == 0 and #t.Rank == 0 and t.Mag == 1 then return cloneValue(coerce(b)) end

	local x = coerce(a)
	local y = coerce(b)
	if isNan(x.Mag) or isNan(y.Mag) then return makeNaN() end
	if sameCore(x, y) then return cloneValue(x) end
	-- Convex interpolation must not erase a small endpoint by subtracting
	-- nearly equal large values. Use weights for opposite signs and the
	-- nearer endpoint for same-sign inputs, including layered values.
	local tn = if type(alpha) == "number" then alpha else toFiniteNumberOrNil(t)
	if tn ~= nil and tn > 0 and tn < 1 and x.Mag < HUGE and y.Mag < HUGE then
		local complement = withApproxFrom1(fromNumber(1 - tn), t)
		if x.Sign ~= y.Sign then
			if tn == 0.5 and sameAbsCore(x, y) then return makeZero() end
			return addTrusted(mulTrusted(x, complement), mulTrusted(y, t), false)
		end
		if tn > 0.5 then
			return addTrusted(y, mulTrusted(addTrusted(x, y, true), complement), false)
		end
	end
	return addTrusted(x, mulTrusted(addTrusted(y, x, true), t), false)
end

function ApexNum.inverseLerp(a: Input, b: Input, value: Input): Value
	if type(a) == "number" and type(b) == "number" and type(value) == "number" and abs(a) < HUGE and abs(b) < HUGE and abs(value) < HUGE then
		if a == b then return makeNaN() end
		local num, den = value - a, b - a
		if abs(num) == HUGE or abs(den) == HUGE then num, den = value*0.5 - a*0.5, b*0.5 - a*0.5 end
		local ratio = num / den
		if value == a or (abs(ratio) >= MIN_NORMAL and abs(ratio) < HUGE) then return fromNumber(ratio) end
	end
	local x = coerce(a)
	local y = coerce(b)
	local v = coerce(value)
	if isNan(x.Mag) or isNan(y.Mag) or isNan(v.Mag) then return makeNaN() end
	if sameCore(x, y) then return makeNaN() end
	if v.Sign == 0 and x.Sign ~= y.Sign and x.Mag < HUGE and sameAbsCore(x,y) then
		return withApproxFrom2(fromNumber(0.5),x,y)
	end
	local span = addTrusted(y, x, true)
	return divTrusted(addTrusted(v, x, true), span)
end


function ApexNum.hypot(a: Input, b: Input): Value
	if type(a) == "number" and type(b) == "number" and abs(a) < HUGE and abs(b) < HUGE then
		local hi, lo = max(abs(a),abs(b)), min(abs(a),abs(b))
		if lo == 0 then return fromNumber(hi) end
		local ratio = lo / hi
		local result = hi * math.sqrt(1 + ratio * ratio)
		if result < HUGE then return fromNumber(result) end
	end
	local x = coerce(a)
	local y = coerce(b)
	-- IEEE/libm hypot treats infinity as dominant even when the other input is NaN.
	if x.Mag == HUGE or y.Mag == HUGE then return makeInfinity(1) end
	if isNan(x.Mag) or isNan(y.Mag) then return makeNaN() end

	if x.Sign == 0 then return absTrusted(y) end
	if y.Sign == 0 then return absTrusted(x) end
	local xn = toFiniteNumberOrNil(x)
	local yn = toFiniteNumberOrNil(y)
	if xn ~= nil and yn ~= nil and math.max(abs(xn),abs(yn)) >= MIN_NORMAL then
		local ax = abs(xn)
		local ay = abs(yn)
		local hi = max(ax, ay)
		local lo = min(ax, ay)
		if hi == 0 then return makeZero() end
		local r = lo / hi
		local factor = math.sqrt(1 + r * r)
		local native = hi * factor
		if not isInf(native) then return withApproxFrom2(fromNumber(native), x, y) end
		return withApproxFrom2(ApexNum.mul(fromNumber(hi), factor), x, y)
	end

	return ApexNum.sqrt(ApexNum.add(ApexNum.square(x), ApexNum.square(y)))
end

local LANCZOS_COEFFS = {
	0.99999999999980993,
	676.5203681218851,
	-1259.1392167224028,
	771.32342877765313,
	-176.61502916214059,
	12.507343278686905,
	-0.13857109526572012,
	9.9843695780195716e-6,
	1.5056327351493116e-7,
}
local HALF_LOG_TWO_PI = 0.9189385332046727

local function sinPi(x: number): number
	local nearest = math.round(x)
	local sine = math.sin(math.pi * (x-nearest))
	return if nearest % 2 == 0 then sine else -sine
end

local function logGammaNative(z: number): number
	if z == 1 or z == 2 then return 0 end
	if isNan(z) then return 0 / 0 end
	if z == HUGE then return HUGE end
	if z == -HUGE then return 0 / 0 end
	if z <= 0 and z == floor(z) then return HUGE end
	if abs(z) < 1e-16 then return -math.log(abs(z)) end
	if z < 0.5 then
		return math.log(math.pi) - math.log(abs(sinPi(z))) - logGammaNative(1 - z)
	end
	z -= 1
	local x = LANCZOS_COEFFS[1]
	for i = 2, #LANCZOS_COEFFS do
		x += LANCZOS_COEFFS[i] / (z + i - 1)
	end
	local t = z + 7.5
	return HALF_LOG_TWO_PI + (z + 0.5) * math.log(t) - t + math.log(x)
end

function ApexNum.logGamma(value: Input): Value
	if typeof_(value) == "number" then
		local n = value :: number
		if isNan(n) or n == -HUGE then return makeNaN() end
		if n == HUGE then return makeInfinity(1) end
		if n <= 0 and n == floor(n) then return makeInfinity(1) end
		if n >= 1e305 then return ApexNum.logGamma(fromNumber(n)) end
		local lg = logGammaNative(n)
		if isNan(lg) then return makeNaN() end
		return fromNumber(lg)
	end

	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if isNan(x.Mag) then return makeNaN() end
	if x.Mag == HUGE then return if x.Sign > 0 then makeInfinity(1) else makeNaN() end

	local n = toFiniteNumberOrNil(x)
	if n ~= nil and n < 1e305 and (n == 0 or abs(n) >= MIN_NORMAL) then
		if n <= 0 and n == floor(n) then
			if isApproximateTrusted(x) then return makeNaN() end
			return makeInfinity(1)
		end
		return withApproxFrom1(fromNumber(logGammaNative(n)), x)
	end

	-- logGamma is the real log of |Gamma(x)| for negative non-integers.
	-- For |x| -> 0, |Gamma(x)| ~ 1/|x|.
	if isReciprocalTrusted(x) then
		local ax = absTrusted(x)
		return withApprox(ApexNum.neg(ApexNum.ln(ax)))
	end
	if x.Sign <= 0 then return makeNaN() end

	-- Stirling with the first correction term:
	-- log Γ(x) ~= (x-1/2)ln x - x + 1/2 ln(2π) + 1/(12x)
	local term1 = ApexNum.mul(ApexNum.sub(x, 0.5), ApexNum.ln(x))
	local term2 = ApexNum.sub(term1, x)
	local correction = ApexNum.div(1, ApexNum.mul(12, x))
	return withApprox(ApexNum.add(ApexNum.add(term2, HALF_LOG_TWO_PI), correction))
end

function ApexNum.gammaSign(value: Input): number
	if type(value) == "number" then
		if value > 0 then return 1 end
		if value ~= value or value == floor(value) then return 0 end
		return if floor(value) % 2 == 0 then 1 else -1
	end
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if isNan(x.Mag) or x.Mag == HUGE then
		return if x.Mag == HUGE and x.Sign > 0 then 1 else 0
	end
	local n = toFiniteNumberOrNil(x)
	if n ~= nil then
		if n <= 0 and n == floor(n) then return 0 end
		if n > 0 then return 1 end
		return if sinPi(n) < 0 then -1 else 1
	end
	if isReciprocalTrusted(x) then return x.Sign end
	return if x.Sign > 0 then 1 else 0
end

function ApexNum.gamma(value: Input): Value
	if typeof_(value) == "number" then
		local n = value :: number
		if n >= 1 and n <= 171 and n == floor(n) then return ApexNum.factorial(n-1) end
		if isNan(n) or n == -HUGE then return makeNaN() end
		if n == HUGE then return makeInfinity(1) end
		if n <= 0 and n == floor(n) then return makeNaN() end
		if n >= 1e305 then return ApexNum.exp(ApexNum.logGamma(n)) end
		if abs(n) < 1e-16 then return withApprox(ApexNum.recip(fromNumber(n))) end
		local lg = logGammaNative(n)
		if isNan(lg) then return makeNaN() end
		if lg < 709.782712893384 then
			local g = math.exp(lg)
			if g >= MIN_NORMAL then
				if n < 0 and sinPi(n) < 0 then g = -g end
				return fromNumber(g)
			end
		end
		local out = ApexNum.exp(lg)
		if n < 0 and sinPi(n) < 0 then out = negTrusted(out) end
		return out
	end

	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if isNan(x.Mag) then return makeNaN() end
	if x.Mag == HUGE then return if x.Sign > 0 then makeInfinity(1) else makeNaN() end

	local n = toFiniteNumberOrNil(x)
	if n ~= nil and n < 1e305 then
		if n <= 0 and n == floor(n) then return makeNaN() end
		if n >= 1 and n <= 171 and n == floor(n) then return withApproxFrom1(ApexNum.factorial(n-1),x) end
		if abs(n) < 1e-16 then return withApprox(ApexNum.recip(x)) end
		local lg = logGammaNative(n)
		local out = withApproxFrom1(ApexNum.exp(lg), x)
		if n < 0 and sinPi(n) < 0 then out = negTrusted(out) end
		return out
	end

	-- Gamma(x) ~ 1/x near zero, retaining the real sign on either side.
	if isReciprocalTrusted(x) then
		return withApprox(ApexNum.recip(x))
	end
	if x.Sign <= 0 then return makeNaN() end
	return ApexNum.exp(ApexNum.logGamma(x))
end

do
	local factorials = table.create(171,1)
	for i = 2,170 do factorials[i+1] = factorials[i]*i end
	function ApexNum.factorial(value: Input): Value
		local n = if type(value) == "number" then value elseif isApexValue(value) and not isApproximateTrusted(value :: Value) then toFiniteNumberOrNil(value :: Value) else nil
		if n and n >= 0 and n <= 170 and n == floor(n) then return fromNumber(factorials[n+1]) end
		return ApexNum.gamma(ApexNum.add(value,1))
	end
end

function ApexNum.binomial(nValue: Input, kValue: Input): Value
	if type(nValue) == "number" and type(kValue) == "number" and nValue >= 0 and nValue <= MAX_SAFE_INTEGER and nValue == floor(nValue) and kValue >= 0 and kValue <= MAX_SAFE_INTEGER and kValue == floor(kValue) then
		if kValue > nValue then return makeZero() end
		local k = min(kValue,nValue-kValue)
		if k <= 4096 then
			local result = 1
			for i = 1,k do
				local factor = nValue - (i-1)
				if result <= MAX_SAFE_INTEGER and result > MAX_SAFE_INTEGER / factor then
					local a,b = factor,i
					while b > 0 do a,b = b,a%b end
					result = (result / (i/a)) * (factor/a)
				else
					result = (result*factor)/i
				end
				if result == HUGE then break end
			end
			if result < HUGE then return fromNumber(result) end
		end
	end
	local n = coerce(nValue)
	local kApex = coerce(kValue)
	if isApproximateTrusted(kApex) then return makeNaN() end
	local k = toFiniteNumberOrNil(kApex)
	if isNan(n.Mag) or k == nil or k < 0 or k ~= floor(k) or k > MAX_SAFE_INTEGER then return makeNaN() end
	if n.Sign < 0 or not isIntegerTrusted(n) then return makeNaN() end

	local nn = toFiniteNumberOrNil(n)
	if nn ~= nil then
		if nn < 0 or nn ~= floor(nn) then return makeNaN() end
		if k > nn then return makeZero() end
		k = min(k, nn - k)
	end

	if k == 0 then return makeOne() end
	if k <= 4096 then
		local out = makeOne()
		for i = 1, k do
			out = mulTrusted(out, addTrusted(n, fromNumber(i - 1), true))
			out = divTrusted(out, fromNumber(i))
		end
		return out
	end

	-- Avoid catastrophic cancellation in logGamma(n+1)-logGamma(n-k+1)
	-- when n dwarfs k. In that regime C(n,k) ~ n^k/k! with relative error
	-- O(k^2/n), which is far more accurate at Apex precision.
	if (nn == nil) or (nn > 1e12 * k * k) then
		local logApprox = ApexNum.sub(ApexNum.mul(ApexNum.ln(n), k), ApexNum.logGamma(ApexNum.add(k, 1)))
		return withApprox(ApexNum.exp(logApprox))
	end

	-- Gamma-based continuation for large finite k. For integer n>=k this is
	-- positive; the approximation flag comes from logGamma at large magnitudes.
	local lg = ApexNum.sub(
		ApexNum.logGamma(ApexNum.add(n, 1)),
		ApexNum.add(
			ApexNum.logGamma(ApexNum.add(k, 1)),
			ApexNum.logGamma(ApexNum.add(ApexNum.sub(n, k), 1))
		)
	)
	return withApprox(ApexNum.exp(lg))
end

function ApexNum.permutation(nValue: Input, kValue: Input): Value
	if type(nValue) == "number" and type(kValue) == "number" and nValue >= 0 and nValue <= MAX_SAFE_INTEGER and nValue == floor(nValue) and kValue >= 0 and kValue <= MAX_SAFE_INTEGER and kValue == floor(kValue) then
		if kValue > nValue then return makeZero() end
		local k = kValue
		if k <= 4096 then
			local result = 1
			for i = 1,k do
				result *= nValue - (i-1)
				
				if result == HUGE then break end
			end
			if result < HUGE then return fromNumber(result) end
		end
	end
	local n = coerce(nValue)
	local kApex = coerce(kValue)
	if isApproximateTrusted(kApex) then return makeNaN() end
	local k = toFiniteNumberOrNil(kApex)
	if isNan(n.Mag) or k == nil or k < 0 or k ~= floor(k) or k > MAX_SAFE_INTEGER then return makeNaN() end
	if n.Sign < 0 or not isIntegerTrusted(n) then return makeNaN() end

	local nn = toFiniteNumberOrNil(n)
	if nn ~= nil and k > nn then return makeZero() end
	if k == 0 then return makeOne() end

	if k <= 4096 then
		local out = makeOne()
		for i = 0, k - 1 do out = mulTrusted(out, addTrusted(n, fromNumber(i), true)) end
		return out
	end

	if (nn == nil) or (nn > 1e12 * k * k) then
		return withApprox(ApexNum.exp(ApexNum.mul(ApexNum.ln(n), k)))
	end

	local lg = ApexNum.sub(
		ApexNum.logGamma(ApexNum.add(n, 1)),
		ApexNum.logGamma(ApexNum.add(ApexNum.sub(n, k), 1))
	)
	return withApprox(ApexNum.exp(lg))
end

function ApexNum.iteratedLog(value: Input, times: number, base: Input?): Value
	if typeof_(times) ~= "number" or isNan(times) or isInf(times) or times < 0 or times ~= floor(times) then return makeNaN() end
	if times == 0 then return cloneValue(coerce(value)) end
	local actualBase: Input = base or 10
	local out = coerce(value)
	if actualBase == 10 and out.Mag == HUGE and out.Sign > 0 then return cloneValue(out) end

	if typeof_(actualBase) == "number" and (actualBase :: number) == 10
		and out.Sign > 0 and not isReciprocalTrusted(out) and hasHyperTrusted(out)
		and out.Mag == 10 and coordIsZero(out.Layer) and coordCmp(out.Rank, COORD_2) == 0 then
		local countNumber = coordToNumber(out.Count)
		if countNumber == nil then
			local nextCount, approximate = coordSubSmall(out.Count, times)
			local flags = if approximate then bor(out.Flags, FLAG_APPROXIMATE) else out.Flags
			return normalizeValue(makeRawTrusted(1, flags, 10, EMPTY_COORD, out.Rank, nextCount, out.Phase))
		end
		if times <= countNumber then
			local nextCount, approximate = coordSubSmall(out.Count, times)
			local flags = if approximate then bor(out.Flags, FLAG_APPROXIMATE) else out.Flags
			return normalizeValue(makeRawTrusted(1, flags, 10, EMPTY_COORD, out.Rank, nextCount, out.Phase))
		end

		-- Count stores height-1. After removing Count logarithms we are at
		-- tetration height 1+Phase. Keep the phase and finish only the tiny
		-- remainder explicitly.
		times -= countNumber
		out = normalizeValue(makeRawTrusted(1, out.Flags, 10, EMPTY_COORD, out.Rank, EMPTY_COORD, out.Phase))
		for _ = 1, times do
			out = ApexNum.log10(out)
			if isNan(out.Mag) then break end
		end
		return out
	end

	if typeof_(actualBase) == "number" and (actualBase :: number) == 10
		and out.Sign > 0 and not isReciprocalTrusted(out) and not hasHyperTrusted(out) then
		-- Only positive non-reciprocal values can use layer removal as an exact
		-- base-10 logarithm shortcut. Reciprocals need a sign change:
		-- log10(1e-1000) = -1000, not 1/1000.
		local layerNumber = coordToNumber(out.Layer)
		if layerNumber ~= nil and layerNumber >= 1 then
			local drop = min(times, floor(layerNumber))
			out = ApexNum.layerDown(out, drop)
			times -= drop
		elseif #out.Layer >= 2 then
			return ApexNum.layerDown(out, times)
		end

		for _ = 1, times do
			out = ApexNum.log10(out)
			if isNan(out.Mag) then break end
		end
		return out
	end

	if times > MAX_EXPLICIT_ITERATIONS then return makeNaN() end
	for _ = 1, times do
		out = if typeof_(actualBase) == "number" and (actualBase :: number) == 10
			then ApexNum.log10(out)
			else ApexNum.log(out, actualBase)
		if isNan(out.Mag) then break end
	end
	return out
end

function ApexNum.iteratedExp(value: Input, times: number, base: Input?): Value
	if typeof_(times) ~= "number" or isNan(times) or isInf(times) or times < 0 or times ~= floor(times) then return makeNaN() end
	if times == 0 then return cloneValue(coerce(value)) end
	local actualBase: Input = base or 10
	local out = coerce(value)

	if typeof_(actualBase) == "number" and (actualBase :: number) == 10 then
		-- Layer addition is exactly repeated 10^x only after x is positive,
		-- non-reciprocal and non-hyper. Resolve zero/negative/tiny inputs with
		-- the real pow10 operation first, then take the O(1) fast path.
		while times > 0 and (out.Sign <= 0 or isReciprocalTrusted(out)) do
			out = ApexNum.pow10(out)
			times -= 1
			if isNan(out.Mag) then return out end
		end

		if times == 0 then return out end
		if hasHyperTrusted(out) then
			if out.Sign > 0 and not isReciprocalTrusted(out) and out.Mag == 10
				and coordIsZero(out.Layer) and coordCmp(out.Rank, COORD_2) == 0 then
				local nextCount, approximate = coordAddSmall(out.Count, times)
				local flags = if approximate then bor(out.Flags, FLAG_APPROXIMATE) else out.Flags
				return normalizeValue(makeRawTrusted(1, flags, 10, EMPTY_COORD, out.Rank, nextCount, out.Phase))
			end
			return withApprox(cloneValue(out))
		end
		return ApexNum.layerUp(out, times)
	end

	if times > MAX_EXPLICIT_ITERATIONS then return makeNaN() end
	for _ = 1, times do
		out = ApexNum.pow(actualBase, out)
		if isNan(out.Mag) then break end
	end
	return out
end

function ApexNum.layerShift(value: Input, amount: number): Value
	if typeof_(amount) ~= "number" or isNan(amount) or isInf(amount) or amount ~= floor(amount) then return makeNaN() end
	if amount >= 0 then return ApexNum.layerUp(value, amount) end
	return ApexNum.layerDown(value, -amount)
end

function ApexNum.layerAdd(value: Input, amount: number): Value
	return ApexNum.layerShift(value, amount)
end

function ApexNum.floor(value: Input): Value
	if type(value) == "number" then return fromNumber(floor(value :: number)) end
	local x = if type(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and x.Mag < EXP_LIMIT then
		local n = x.Sign*x.Mag
		return fromNumber(math.floor(n))
	end
	if isNan(x.Mag) or x.Mag == HUGE then return cloneValue(x) end
	if isIntegerTrusted(x) then return cloneValue(x) end
	local n = toFiniteNumberOrNil(x)
	if n ~= nil then return withApproxFrom1(fromNumber(floor(n)), x) end
	if isReciprocalTrusted(x) then return if x.Sign < 0 then fromNumber(-1) else makeZero() end
	return withApprox(cloneValue(x))
end

function ApexNum.ceil(value: Input): Value
	if type(value) == "number" then return fromNumber(ceil(value :: number)) end
	local x = if type(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and x.Mag < EXP_LIMIT then
		local n = x.Sign*x.Mag
		return fromNumber(math.ceil(n))
	end
	if isNan(x.Mag) or x.Mag == HUGE then return cloneValue(x) end
	if isIntegerTrusted(x) then return cloneValue(x) end
	local n = toFiniteNumberOrNil(x)
	if n ~= nil then return withApproxFrom1(fromNumber(ceil(n)), x) end
	if isReciprocalTrusted(x) then return if x.Sign < 0 then makeZero() else makeOne() end
	return withApprox(cloneValue(x))
end

function ApexNum.trunc(value: Input): Value
	if type(value) == "number" then
		local n = value :: number
		return fromNumber(if n < 0 then ceil(n) else floor(n))
	end
	local x = if type(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and x.Mag < EXP_LIMIT then
		local n = x.Sign*x.Mag
		return fromNumber(if n < 0 then math.ceil(n) else math.floor(n))
	end
	if isNan(x.Mag) or x.Mag == HUGE then return cloneValue(x) end
	if isIntegerTrusted(x) then return cloneValue(x) end
	local n = toFiniteNumberOrNil(x)
	if n ~= nil then return withApproxFrom1(fromNumber(if n < 0 then ceil(n) else floor(n)), x) end
	if isReciprocalTrusted(x) then return makeZero() end
	return withApprox(cloneValue(x))
end

function ApexNum.round(value: Input): Value
	if type(value) == "number" then
		local n = value :: number
		return fromNumber(math.round(n))
	end
	local x = if type(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and x.Mag < EXP_LIMIT then
		local n = x.Sign*x.Mag
		return fromNumber(math.round(n))
	end
	if isNan(x.Mag) or x.Mag == HUGE then return cloneValue(x) end
	if isIntegerTrusted(x) then return cloneValue(x) end
	local n = toFiniteNumberOrNil(x)
	if n ~= nil then return withApproxFrom1(fromNumber(math.round(n)), x) end
	if isReciprocalTrusted(x) then return makeZero() end
	return withApprox(cloneValue(x))
end

function ApexNum.fract(value: Input): Value
	if type(value) == "number" then
		local n = value :: number
		local t = if n < 0 then ceil(n) else floor(n)
		return fromNumber(n - t)
	end
	local x = if type(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and x.Mag < EXP_LIMIT then
		local n = x.Sign*x.Mag
		return fromNumber(n - (if n < 0 then math.ceil(n) else math.floor(n)))
	end
	if isNan(x.Mag) or x.Mag == HUGE then return makeNaN() end
	if isIntegerTrusted(x) then return makeZero() end
	if isReciprocalTrusted(x) then return cloneValue(x) end
	local n = toFiniteNumberOrNil(x)
	-- An unrepresentable non-integral logarithmic value has no recoverable unit digits.
	if n == nil then return makeNaN() end
	local t = if n < 0 then ceil(n) else floor(n)
	return withApproxFrom1(fromNumber(n - t), x)
end

function ApexNum.signum(value: Input): number
	if typeof_(value) == "number" then
		local n = value :: number
		if isNan(n) then return 0 / 0 end
		if n == 0 then return 0 end
		return if n < 0 then -1 else 1
	end
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if isNan(x.Mag) then return 0 / 0 end
	return x.Sign
end

isIntegerTrusted = function(x: Value): boolean
	if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD then return x.Mag < HUGE and x.Mag == math.floor(x.Mag) end
	if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag > 309 and x.Mag < HUGE then
		return band(x.Flags,FLAG_RECIPROCAL) == 0 and x.Mag == math.floor(x.Mag)
	end
	if isNan(x.Mag) or x.Mag == HUGE then return false end
	if x.Sign == 0 then return true end
	if isReciprocalTrusted(x) then return false end
	if #x.Layer == 0 and #x.Rank == 0 then return x.Flags == 0 and x.Mag == floor(x.Mag) end
	local n = toFiniteNumberOrNil(x)
	if n ~= nil and not isApproximateTrusted(x) then return n == floor(n) end
	if hasHyperTrusted(x) then
		if x.Phase ~= 0 then return false end
		return x.Mag > 0 and x.Mag == floor(x.Mag)
	end
	return #x.Layer > 0 and x.Mag >= 0 and x.Mag == floor(x.Mag)
end

function ApexNum.isInteger(value: Input): boolean
	if typeof_(value) == "number" then
		local n = value :: number
		return not isNan(n) and not isInf(n) and n == floor(n)
	end
	if isApexValue(value) then return isIntegerTrusted(value :: Value) end
	return isIntegerTrusted(coerce(value))
end

-- Returns 0 for even, 1 for odd, nil when parity cannot be proven from the
-- retained symbolic representation.
parityTrusted = function(x: Value): number?
	if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD then
		local m = x.Mag
		if m <= MAX_SAFE_INTEGER and m == math.floor(m) then return m%2 end
		return nil
	end
	if isNan(x.Mag) or x.Mag == HUGE or isReciprocalTrusted(x) then return nil end
	if x.Sign == 0 then return 0 end
	if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Flags == 0 and x.Mag >= 1 and x.Mag <= MAX_SAFE_INTEGER and x.Mag == floor(x.Mag) then return 0 end
	local n = toFiniteNumberOrNil(x)
	if n ~= nil and not isApproximateTrusted(x) then
		if n ~= floor(n) or abs(n) > MAX_SAFE_INTEGER then return nil end
		return abs(n % 2)
	end
	if hasHyperTrusted(x) then
		if x.Phase ~= 0 then return nil end
		local base = x.Mag
		if base == floor(base) and base > 0 then
			if #x.Layer > 0 then return 0 end
			if base % 2 == 0 then return 0 end
			return 1
		end
		return nil
	end
	if #x.Layer > 0 and x.Mag == floor(x.Mag) and x.Mag >= 0 then return 0 end
	return nil
end

function ApexNum.parity(value: Input): number?
	if typeof_(value) == "number" then
		local n = value :: number
		if isNan(n) or isInf(n) or n ~= floor(n) or abs(n) > MAX_SAFE_INTEGER then return nil end
		return abs(n % 2)
	end
	if isApexValue(value) then return parityTrusted(value :: Value) end
	return parityTrusted(coerce(value))
end

function ApexNum.isEven(value: Input): boolean
	if typeof_(value) == "number" then
		local n = value :: number
		return not isNan(n) and not isInf(n) and n == floor(n) and abs(n) <= MAX_SAFE_INTEGER and n % 2 == 0
	end
	local x = if isApexValue(value) then value :: Value else coerce(value)
	return parityTrusted(x) == 0
end

function ApexNum.isOdd(value: Input): boolean
	if typeof_(value) == "number" then
		local n = value :: number
		return not isNan(n) and not isInf(n) and n == floor(n) and abs(n) <= MAX_SAFE_INTEGER and abs(n % 2) == 1
	end
	local x = if isApexValue(value) then value :: Value else coerce(value)
	return parityTrusted(x) == 1
end

local function splitNativeHeight(h: Value): (number?, number?, number?)
	if isNan(h.Mag) or h.Mag == HUGE or h.Sign < 0 then return nil, nil, nil end
	if h.Sign == 0 then return 0, 0, 0 end
	local n = toFiniteNumberOrNil(h)
	if n == nil or n < 0 or isInf(n) or isNan(n) then return nil, nil, nil end
	local whole = floor(n)
	local frac = n - whole
	if frac < CONTINUOUS_EPSILON then frac = 0 end
	if 1 - frac < CONTINUOUS_EPSILON then
		whole += 1
		frac = 0
	end
	return n, whole, frac
end

local function coordFromHeightWhole(whole: number): (Coord?, boolean)
	if whole < 1 or whole ~= floor(whole) then return nil, false end
	local countValue = whole - 1
	if countValue <= MAX_SAFE_INTEGER then return coordFromNumber(countValue), false end
	local c = coordFromNumber(countValue)
	return c, true
end

local function compressArrowContinuous(base: Value, rankValue: Value, heightValue: Value, phaseOverride: number?): Value
	local rank, rankApprox = scalarToCoord(rankValue)
	if rank == nil or coordCmp(rank, COORD_2) < 0 then return makeNaN() end
	if base.Sign <= 0 or isReciprocalTrusted(base) or hasHyperTrusted(base) or base.Mag == HUGE then return makeNaN() end
	local baseNative = toFiniteNumberOrNil(base)
	if baseNative ~= nil and baseNative <= 1 then return makeNaN() end

	local _, whole, frac = splitNativeHeight(heightValue)
	local count: Coord?
	local heightApprox = false
	local phase = phaseOverride
	if whole ~= nil then
		if whole < 1 then return powTrusted(base, fromNumber(frac or 0)) end
		count, heightApprox = coordFromHeightWhole(whole)
		phase = phase or frac or 0
	else
		-- Symbolic huge heights cannot retain a meaningful f64 fractional part.
		-- Preserve their integer-scale hierarchy and mark the result approximate.
		local heightCoord, approx = scalarToCoord(heightValue)
		if heightCoord == nil then
			-- A positive layered non-integer still has an astronomically large
			-- floor. Its logarithmic hierarchy is a valid approximate count.
			if heightValue.Sign <= 0 or isReciprocalTrusted(heightValue) or hasHyperTrusted(heightValue) then return makeNaN() end
			heightCoord = coordPrepend(heightValue.Mag, heightValue.Layer)
			approx = true
		end
		count, heightApprox = coordSubOne(heightCoord)
		heightApprox = heightApprox or approx
		phase = phase or 0
	end
	if count == nil then return makeNaN() end

	local flags = FLAG_APPROXIMATE
	if isApproximateTrusted(base) or rankApprox or heightApprox then flags = bor(flags, FLAG_APPROXIMATE) end
	return normalizeValue(makeRawTrusted(1, flags, base.Mag, base.Layer, rank, count, phase or 0))
end

local function iteratePowerTowerTrusted(base: Value, seed: Value, steps: number): Value
	local out = seed
	for _ = 1, steps do
		local nextValue = powTrusted(base, out)
		if isNan(nextValue.Mag) then return nextValue end
		if sameCore(nextValue, out) then return nextValue end
		out = nextValue
	end
	return out
end

local function integerArrowTrusted(base: Value, rankValue: Value, heightValue: Value): Value
	local rn = toFiniteNumberOrNil(rankValue)
	local hn = toFiniteNumberOrNil(heightValue)

	if rn == 0 then return mulTrusted(base, heightValue) end
	if rn == 1 then return powTrusted(base, heightValue) end
	if heightValue.Sign == 0 then return makeOne() end
	if hn == 1 then return cloneValue(base) end

	local bn = toFiniteNumberOrNil(base)
	if bn == 1 then return makeOne() end
	if base.Mag == HUGE then return if base.Sign > 0 then makeInfinity(1) else makeNaN() end

	if hn ~= nil and bn == 0 and (rn == nil or rn >= 2) then
		return if hn % 2 == 0 then makeOne() else makeZero()
	end

	-- Reduce higher-rank integer cases whose exact results fit in a native
	-- safe integer before the symbolic compressor. H_r(2,2)=4 for r>=2;
	-- H_3(2,3)=H_2(2,4); H_3(3,2)=H_2(3,3).
	if rn == nil or rn >= 3 then
		local exact: number? = nil
		if bn == 2 and hn == 2 then exact = 4
		elseif rn == 3 and bn == 2 and hn == 3 then exact = 65536
		elseif rn == 3 and bn == 3 and hn == 2 then exact = 7625597484987 end
		if exact ~= nil then
			return withApproxFrom1(withApproxFrom2(fromNumber(exact), base, heightValue), rankValue)
		end
	end

	if rn ~= nil and hn ~= nil and rn >= 2 and hn >= 0 then
		if rn == 2 and bn == 10 and hn <= MAX_SAFE_INTEGER then
			return ApexNum.fromLayer(hn - 1, 10, 1)
		end
		if rn == 2 and bn ~= nil and (hn <= MAX_CONTINUOUS_EXPLICIT_STEPS or (bn > 0 and bn < 1 and hn <= MAX_EXPLICIT_ITERATIONS)) then
			return iteratePowerTowerTrusted(base, makeOne(), hn)
		end
	end

	if base.Sign <= 0 or isReciprocalTrusted(base) then return makeNaN() end
	return compressArrowContinuous(base, rankValue, heightValue, 0)
end

local continuousArrowTrusted: (Value, Value, Value, number) -> Value

local function continuousTetrTrusted(base: Value, heightValue: Value, depth: number): Value
	local _, whole, frac = splitNativeHeight(heightValue)
	if whole == nil or frac == nil then
		if isIntegerTrusted(heightValue) then return integerArrowTrusted(base, RANK2_VALUE, heightValue) end
		return compressArrowContinuous(base, RANK2_VALUE, heightValue, 0)
	end
	if frac == 0 then return integerArrowTrusted(base, RANK2_VALUE, heightValue) end
	if base.Sign < 0 then return makeNaN() end

	-- F(f)=a^f on [0,1], then repeatedly apply x -> a^x. This satisfies
	-- F(h+1)=a^F(h) and matches every ordinary integer tetration height.
	local seed = powNativeExponentTrusted(base, frac)
	if isNan(seed.Mag) then return seed end
	if whole == 0 then return seed end

	local bn = toFiniteNumberOrNil(base)
	if bn == 1 then return makeOne() end
	if bn == 10 then
		-- iteratedExp has an O(1)/coordinate fast path for base 10.
		return ApexNum.iteratedExp(seed, whole, 10)
	end

	if whole <= MAX_CONTINUOUS_EXPLICIT_STEPS or (bn ~= nil and bn > 0 and bn < 1 and whole <= MAX_EXPLICIT_ITERATIONS) then
		return iteratePowerTowerTrusted(base, seed, whole)
	end

	-- Keep the decimal phase symbolically instead of throwing it away.
	return compressArrowContinuous(base, RANK2_VALUE, heightValue, frac)
end

continuousArrowTrusted = function(base: Value, rankValue: Value, heightValue: Value, depth: number): Value
	if depth > MAX_CONTINUOUS_RANK then return makeNaN() end
	local rn = toFiniteNumberOrNil(rankValue)
	if rn == nil or rn ~= floor(rn) or rn < 0 then return makeNaN() end
	if rn == 0 then return mulTrusted(base, heightValue) end
	if rn == 1 then return powTrusted(base, heightValue) end
	if rn == 2 then return continuousTetrTrusted(base, heightValue, depth + 1) end

	local _, whole, frac = splitNativeHeight(heightValue)
	if whole == nil or frac == nil then
		if isIntegerTrusted(heightValue) then return integerArrowTrusted(base, rankValue, heightValue) end
		return compressArrowContinuous(base, rankValue, heightValue, 0)
	end
	if frac == 0 then return integerArrowTrusted(base, rankValue, heightValue) end
	if base.Sign < 0 then return makeNaN() end

	-- Anchor interval for every higher rank is the same a^f. For one integer
	-- step, recurse through the lower hyperoperation. Beyond that, the lower
	-- operator's height very quickly leaves native precision, so v1.3 stores the
	-- original decimal height symbolically instead of iterating a lossy value.
	if whole == 0 then return powNativeExponentTrusted(base, frac) end
	if whole == 1 and rn <= MAX_CONTINUOUS_RANK then
		local seed = powNativeExponentTrusted(base, frac)
		return continuousArrowTrusted(base, fromNumber(rn - 1), seed, depth + 1)
	end
	return compressArrowContinuous(base, rankValue, heightValue, frac)
end

local function fixedArrow(base: Input, height: Input, rankValue: Value, rankCoord: Coord, rankNative: number): Value
	-- Native/native is overwhelmingly common in game code. Handle identities and
	-- directly-compress fixed ranks before allocating/coercing temporary Values.
	if typeof_(base) == "number" and typeof_(height) == "number" then
		local bn = base :: number
		local hn = height :: number
		if isNan(bn) or isNan(hn) then return makeNaN() end
		if bn == 1 then return makeOne() end
		if hn == HUGE or hn < 0 then return makeNaN() end
		if hn == 0 then return makeOne() end
		if hn == 1 then return fromNumber(bn) end

		if rankNative == 2 and bn == 10 and hn == floor(hn) and hn <= MAX_SAFE_INTEGER then
			return makeRawTrusted(1, 0, 1e10, coordFromNumber(hn - 2))
		end

		-- Route exact small integer results through the shared evaluator before
		-- the native symbolic shortcut. Keep large and fractional nodes compact.
		if rankNative >= 3 and ((bn == 2 and hn == 2) or (rankNative == 3 and ((bn == 2 and hn == 3) or (bn == 3 and hn == 2)))) then
			return integerArrowTrusted(fromNumber(bn), rankValue, fromNumber(hn))
		end
		if rankNative >= 3 and bn > 1 and bn < HUGE and hn < HUGE then
			local whole = floor(hn)
			local frac = hn - whole
			if frac < CONTINUOUS_EPSILON then frac = 0 end
			if 1 - frac < CONTINUOUS_EPSILON then
				whole += 1
				frac = 0
			end
			if whole >= 2 and whole - 1 <= MAX_SAFE_INTEGER then
				if bn >= 1 and bn < EXP_LIMIT then
					return makeRawTrusted(1, FLAG_APPROXIMATE, bn, EMPTY_COORD, rankCoord, coordFromNumber(whole - 1), frac)
				end
				local b = fromNumber(bn)
				if b.Sign > 0 and not isReciprocalTrusted(b) and not hasHyperTrusted(b) and b.Mag ~= HUGE then
					return normalizeValue(makeRawTrusted(1, FLAG_APPROXIMATE, b.Mag, b.Layer, rankCoord, coordFromNumber(whole - 1), frac))
				end
			end
		end
	end

	local b = if typeof_(base) == "table" and (base :: any).__ApexToken == VALUE_TOKEN then base :: Value else coerce(base)
	local h = if typeof_(height) == "table" and (height :: any).__ApexToken == VALUE_TOKEN then height :: Value else coerce(height)
	if isNan(b.Mag) or isNan(h.Mag) then return makeNaN() end
	local bn = toFiniteNumberOrNil(b)
	if bn == 1 then return makeOne() end
	if h.Mag == HUGE or h.Sign < 0 then return makeNaN() end
	return continuousArrowTrusted(b, rankValue, h, 0)
end

function ApexNum.arrow(base: Input, rank: Input, right: Input): Value
	if type(base) == "number" and type(right) == "number" and base > 1 and base < EXP_LIMIT and right >= 2 and right < EXP_LIMIT and right == math.floor(right) then
		if rank == 2 and base == 10 then return makeRawTrusted(1,0,1e10,coordFromNumber(right-2)) end
		if rank == 3 or rank == 4 then
			if (base == 2 and right == 2) or (rank == 3 and ((base == 2 and right == 3) or (base == 3 and right == 2))) then
				return integerArrowTrusted(fromNumber(base), fromNumber(rank), fromNumber(right))
			end
			return makeRawTrusted(1,FLAG_APPROXIMATE,base,EMPTY_COORD,SMALL_COORDS[rank],coordFromNumber(right-1))
		end
	end
	local b = coerce(base)
	local r = coerce(rank)
	local h = coerce(right)
	if isNan(b.Mag) or isNan(r.Mag) or isNan(h.Mag) then return makeNaN() end
	if r.Mag == HUGE or r.Sign < 0 then return makeNaN() end

	local rn = toFiniteNumberOrNil(r)
	if rn ~= nil and (isApproximateTrusted(r) or rn ~= floor(rn)) then return makeNaN() end
	if rn == nil and (hasHyperTrusted(r) or not isIntegerTrusted(r)) then return makeNaN() end

	if rn == 0 then return mulTrusted(b, h) end
	if rn == 1 then return powTrusted(b, h) end
	local bn = toFiniteNumberOrNil(b)
	if bn == 1 then return makeOne() end

	if h.Mag == HUGE or h.Sign < 0 then return makeNaN() end
	if rn ~= nil then
		return continuousArrowTrusted(b, r, h, 0)
	end

	-- Recursive ranks are finite integers but cannot be iterated continuously in
	-- native rank space. Integer heights retain the full recursive compressor;
	-- decimal native heights are stored with an exact f64 phase.
	local _, whole, frac = splitNativeHeight(h)
	if whole ~= nil and frac ~= nil and frac ~= 0 then
		if whole == 0 then return powTrusted(b, fromNumber(frac)) end
		return compressArrowContinuous(b, r, h, frac)
	end
	if not isIntegerTrusted(h) then return makeNaN() end
	return integerArrowTrusted(b, r, h)
end

function ApexNum.isNestedHyper(value: any): boolean
	return isNestedHyperValue(value)
end

function ApexNum.nestedDepth(value: any): number
	return if isNestedHyperValue(value) then (value :: NestedHyper).Depth else 0
end

-- Symbolic recursive-height hyperoperation. Ordinary heights stay on arrow()'s
-- fast numeric/compressed path. Hyperstructured heights are retained as an
-- expression node so pent(x, pent(a,b)) can be represented without NaN.
function ApexNum.hyperNested(base: Input, rank: Input, height: NestedInput): any
	local b = coerce(base)
	local r = coerce(rank)
	if isNan(b.Mag) or isNan(r.Mag) or r.Sign < 0 or not isIntegerTrusted(r) then return makeNaN() end
	local rn = toFiniteNumberOrNil(r)
	if rn ~= nil and rn < 2 then
		if isNestedHyperValue(height) then return makeNaN() end
		return ApexNum.arrow(b, r, height :: Input)
	end
	if b.Sign <= 0 or isReciprocalTrusted(b) or b.Mag == HUGE then return makeNaN() end
	if isNestedHyperValue(height) then
		if (height :: NestedHyper).Depth >= 64 then return makeNaN() end
		return {
			__ApexNestedHyper = true,
			__ApexNestedToken = NESTED_HYPER_TOKEN,
			Base = cloneValue(b),
			Rank = cloneValue(r),
			Height = height,
			Depth = (height :: NestedHyper).Depth + 1,
		}
	end
	local h = coerce(height :: Input)
	if isNan(h.Mag) or h.Sign < 0 then return makeNaN() end
	if hasHyperTrusted(h) then
		return {
			__ApexNestedHyper = true,
			__ApexNestedToken = NESTED_HYPER_TOKEN,
			Base = cloneValue(b),
			Rank = cloneValue(r),
			Height = h,
			Depth = 1,
		}
	end
	if rn ~= nil then return continuousArrowTrusted(b, r, h, 0) end
	local _, whole, frac = splitNativeHeight(h)
	if whole ~= nil and frac ~= nil and frac ~= 0 then
		if whole == 0 then return powTrusted(b, fromNumber(frac)) end
		return compressArrowContinuous(b, r, h, frac)
	end
	if not isIntegerTrusted(h) then return makeNaN() end
	return integerArrowTrusted(b, r, h)
end

function ApexNum.pentNested(base: Input, height: NestedInput): any
	return ApexNum.hyperNested(base, 3, height)
end

function ApexNum.tetr(base: Input, height: Input): Value return fixedArrow(base, height, RANK2_VALUE, COORD_2, 2) end
function ApexNum.pent(base: Input, height: Input): Value return fixedArrow(base, height, RANK3_VALUE, SMALL_COORDS[3], 3) end
function ApexNum.hex(base: Input, height: Input): Value return fixedArrow(base, height, RANK4_VALUE, SMALL_COORDS[4], 4) end

ApexNum.hyper = ApexNum.arrow

function ApexNum.hyperPhase(value: Input): number
	if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then return (value :: Value).Phase end
	return coerce(value).Phase
end

function ApexNum.hyperHeight(value: Input): Value
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if not hasHyperTrusted(x) then return makeNaN() end
	local count = x.Count
	local whole: Value
	if #count == 0 then
		whole = makeOne()
	elseif #count == 1 and count[1] <= MAX_SAFE_INTEGER then
		whole = fromNumber(count[1] + 1)
	else
		-- Count stores height-1. Rebuild an Apex scalar and add one symbolically.
		local tail = limbCache.tail(count)
		whole = normalizeValue(makeRawTrusted(1, FLAG_APPROXIMATE, count[1], tail, EMPTY_COORD, EMPTY_COORD))
		whole = addTrusted(whole, fromNumber(1), false)
	end
	if x.Phase == 0 then return whole end
	return addTrusted(whole, fromNumber(x.Phase), false)
end

function ApexNum.continuousInfo(): {[string]: any}
	return {
		Mode = ApexNum.CONTINUOUS_HYPER_MODE,
		DecimalHeight = true,
		DecimalRank = false,
		MinimumHeight = 0,
		Anchor = "H_r(a,h)=a^h for 0<=h<=1",
		Recurrence = "H_r(a,h+1)=H_(r-1)(a,H_r(a,h))",
		AnalyticKneser = false,
		ExplicitStepLimit = MAX_CONTINUOUS_EXPLICIT_STEPS,
		MaxNativeContinuousRank = MAX_CONTINUOUS_RANK,
		SymbolicFractionPhase = true,
	}
end

function ApexNum.rank(value: Input): Value
	local x=coerce(value); local r=x.Rank
	if coordIsZero(r) then return fromNumber(0) end
	if #r==1 then return fromNumber(r[1]) end
	local tail = limbCache.tail(r)
	return normalizeValue(makeRawTrusted(1, FLAG_APPROXIMATE, r[1], tail, EMPTY_COORD, EMPTY_COORD))
end

function ApexNum.count(value: Input): Value
	local x=coerce(value); local c=x.Count
	if coordIsZero(c) then return fromNumber(0) end
	if #c==1 then return fromNumber(c[1]) end
	local tail = limbCache.tail(c)
	return normalizeValue(makeRawTrusted(1, FLAG_APPROXIMATE, c[1], tail, EMPTY_COORD, EMPTY_COORD))
end

function ApexNum.layer(value: Input): Value
	local x=coerce(value); local l=x.Layer
	if coordIsZero(l) then return fromNumber(0) end
	if #l==1 then return fromNumber(l[1]) end
	local tail = limbCache.tail(l)
	return normalizeValue(makeRawTrusted(1, FLAG_APPROXIMATE, l[1], tail, EMPTY_COORD, EMPTY_COORD))
end

function ApexNum.layerUp(value: Input, amount: number?): Value
	local raw = amount or 1
	if typeof_(raw) ~= "number" or isNan(raw) or isInf(raw) or raw < 0 or raw ~= floor(raw) then
		return makeNaN()
	end

	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if isNan(x.Mag) then return makeNaN() end
	if hasHyperTrusted(x) then return withApprox(cloneValue(x)) end

	local n = raw
	if n == 0 then return cloneValue(x) end

	local layer, approximate = coordAddSmall(x.Layer, n)
	if activeCoordLimbLimit ~= nil and #layer > activeCoordLimbLimit then return makeNaN() end
	if #layer > 0 and x.Mag > LOG10_EXP_LIMIT and x.Mag < HUGE then
		return makeRawTrusted(x.Sign, if approximate then bor(x.Flags,FLAG_APPROXIMATE) else x.Flags, x.Mag, layer)
	end
	local out = normalizeValue(makeRawTrusted(x.Sign, x.Flags, x.Mag, layer, EMPTY_COORD, EMPTY_COORD))
	return if approximate then withApprox(out) else out
end

function ApexNum.layerDown(value: Input, amount: number?): Value
	local raw = amount or 1
	if typeof_(raw) ~= "number" or isNan(raw) or isInf(raw) or raw < 0 or raw ~= floor(raw) then
		return makeNaN()
	end

	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if isNan(x.Mag) then return makeNaN() end
	if hasHyperTrusted(x) then return withApprox(cloneValue(x)) end

	local n = raw
	if n == 0 or #x.Layer == 0 then return cloneValue(x) end

	local layer, approximate = coordSubSmall(x.Layer, n)
	if #layer > 0 and x.Mag > LOG10_EXP_LIMIT and x.Mag < HUGE then
		return makeRawTrusted(x.Sign, if approximate then bor(x.Flags,FLAG_APPROXIMATE) else x.Flags, x.Mag, layer)
	end
	local out = normalizeValue(makeRawTrusted(x.Sign, x.Flags, x.Mag, layer, EMPTY_COORD, EMPTY_COORD))
	return if approximate then withApprox(out) else out
end

-- Formatting / exact string round-trip ------------------------------------------
--
-- There are two intentionally separate string surfaces:
--   * toString()/fromString() = exact, fast, round-trippable AP2 storage text.
--   * format()                = compact display text, lossy when hierarchy is huge.
--
-- Default display policy:
--   < 1,000,000              ordinary/comma notation
--   1e6 .. group 999         suffix notation (terminal suffix NoNiNg)
--   exponent >= 3000         E3,000 / 2E3,000 style
--   shallow direct layers    EE..., EEE... while <= maxChars
--   recursive coordinates    compact L#/HR#/HC# limb summaries
--
-- This avoids exposing recursive internals such as C(...)^... in UI text.

ApexNum.DEFAULT_FORMAT = "standard"
ApexNum.DEFAULT_MAX_FORMAT_CHARS = 9
ApexNum.SUFFIX_MAX_GROUP = 999
ApexNum.LIMB_DISPLAY_START = 2
ApexNum.MAX_REPEATED_E_DISPLAY = 8
ApexNum.EXTENDED_MAX_GROUP = 999999

export type FormatStyle = "metric" | "alphabetic" | "extended" | "hybrid" | "words" | "hud" | "standard" | "compact" | "suffix" | "scientific" | "engineering" | "exponent" | "comma" | "layer" | "hyper" | "limb" | "raw" | "exact"

local FIRST_SUFFIXES = {
	"K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No",
	"Dc", "Ud", "Dd", "Td", "Qad", "Qid", "Sxd", "Spd", "Ocd", "Nod",
	"Vg", "Uvg", "Dvg", "Tvg", "Qavg", "Qivg", "Sxvg", "Spvg", "Ovg", "Nvg",
	"Tg", "Utg", "Dtg", "Ttg", "Qatg", "Qitg", "Sxtg", "Sptg", "Octg", "Notg",
	"Qag", "Uqag", "Dqag", "Tqag", "Qaqag", "Qiqag", "Sxqag", "Spqag", "Ocqag", "Noqag",
	"Qig", "Uqig", "Dqig", "Tqig", "Qaqig", "Qiqig", "Sxqig", "Spqig", "Ocqig", "Noqig",
	"Sxg", "Usxg", "Dsxg", "Tsxg", "Qasxg", "Qisxg", "Sxsxg", "Spsxg", "Ocsxg", "Nosxg",
	"Spg", "Uspg", "Dspg", "Tspg", "Qaspg", "Qispg", "Sxspg", "Spspg", "Ocspg", "Nospg",
	"Og", "Uog", "Dog", "Tog", "Qaog", "Qiog", "Sxog", "Spog", "Ocog", "Noog",
	"Ng", "Ung", "Dng", "Tng", "Qang", "Qing", "Sxng", "Spng", "Ocng", "Nong",
	"Ce",
}

-- Groups 101..999 use an Apex compact triad. Every component is <= 2 chars so
-- a three-digit mantissa + suffix stays within the requested 9-character target.
-- The terminal group is deliberately "NoNiNg": group 999 -> 999NoNiNg.
local SUFFIX_ONES = {"", "U", "D", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No"}
local SUFFIX_HUNDREDS = {"", "Ce", "Du", "Tr", "Qr", "Qn", "Se", "St", "Ot", "Ni"}
local SUFFIX_TENS = {"", "Dc", "Vg", "Tg", "Qg", "Qx", "Sg", "Pg", "Og", "Ng"}
local SUFFIX_CACHE: {[number]: string} = tcreate(999)
local function generatedSuffix(group: number): string?
	if typeof_(group) ~= "number" or isNan(group) or isInf(group)
		or group < 1 or group > ApexNum.SUFFIX_MAX_GROUP or group ~= floor(group) then
		return nil
	end
	local cached = SUFFIX_CACHE[group]
	if cached ~= nil then return cached end

	local suffix: string
	if group <= #FIRST_SUFFIXES then
		suffix = FIRST_SUFFIXES[group]
	else
		local ones = group % 10
		local tens = floor(group / 10) % 10
		local hundreds = floor(group / 100) % 10
		suffix = SUFFIX_ONES[ones + 1] .. SUFFIX_HUNDREDS[hundreds + 1] .. SUFFIX_TENS[tens + 1]
	end

	SUFFIX_CACHE[group] = suffix
	SUFFIX_TO_GROUP[suffix] = group
	SUFFIX_TO_GROUP[slower(suffix)] = group
	return suffix
end

-- Populate reverse lookup once. 999 iterations is tiny and avoids pattern-heavy
-- suffix parsing on every fromString() call.
for suffixGroup = 1, ApexNum.SUFFIX_MAX_GROUP do
	generatedSuffix(suffixGroup)
end

function ApexNum.getSuffix(group: number): string?
	return generatedSuffix(group)
end

function ApexNum.suffixIndex(suffix: string): number?
	if typeof_(suffix) ~= "string" then return nil end
	return SUFFIX_TO_GROUP[suffix] or SUFFIX_TO_GROUP[slower(suffix)]
end

local G_FORMATS: {string} = tcreate(17)
for i = 1, 17 do
	G_FORMATS[i] = "%." .. tostring_(i) .. "g"
end

local function f64Text(x: number): string
	if isNan(x) then return "NaN" end
	if x == HUGE then return "Infinity" end
	if x == -HUGE then return "-Infinity" end
	if abs(x) < 1e16 and x == floor(x) then return if x == 0 then "0" else tostring_(x) end
	local text = sformat("%.17g", x)
	local p = sfind(text, "e+", 1, true)
	if p ~= nil then
		return ssub(text, 1, p) .. ssub(text, p + 2)
	end
	return text
end

local function coordExactText(c: Coord): string
	local len = #c
	if len == 0 then return "_" end
	if len == 1 then return f64Text(c[1]) end
	if len >= 64 then
		local cached = limbCache.text[c]
		if cached then return cached end
	end

	-- RLE is deliberately only emitted for runs >=3. Two copies are shorter as
	-- "x,x" for most values and avoid parser overhead on common tiny coords.
	local parts = tcreate(min(len, 64))
	local outCount = 0
	local i = 1
	while i <= len do
		local value = c[i]
		local j = i + 1
		while j <= len and c[j] == value do
			j += 1
		end
		local run = j - i
		outCount += 1
		local text = if value > 0 and value < 1e12 and value == floor(value) then tostring_(value) else f64Text(value)
		parts[outCount] = if run >= 3 then text .. "*" .. tostring_(run) else text
		if run == 2 then
			outCount += 1
			parts[outCount] = text
		end
		i = j
	end
	local encoded = tconcat(parts, ",", 1, outCount)
	if len >= 64 and #encoded <= 262144 and tisfrozen(c) then
		limbCache.encode(c, encoded)
	end
	return encoded
end

local function nestedRankMarker(rank: Value, places: number, budget: number): string
	local rn = toFiniteNumberOrNil(rank)
	if rn == 2 then return "T" end
	if rn == 3 then return "P" end
	if rn == 4 then return "H4:" end
	local rankBudget = max(1, budget - 2)
	local rankText = ApexNum.format(rank, places, "standard", rankBudget)
	return "H" .. rankText .. ":"
end

local function formatNestedCompact(value: NestedHyper, places: number, budget: number, depth: number): string
	if depth > 64 then return "NH64" end
	local marker = nestedRankMarker(value.Rank, places, budget)
	local heightBudget = max(1, budget - #marker)
	local heightText: string
	if isNestedHyperValue(value.Height) then
		heightText = formatNestedCompact(value.Height :: NestedHyper, places, heightBudget, depth + 1)
	else
		heightText = ApexNum.format(value.Height :: Input, places, "hyper", heightBudget)
	end
	local out = marker .. heightText
	if #out <= budget then return out end

	-- A deep symbolic nest should stay compact just like v1.3's HR/HC/L summaries.
	-- Preserve the outer operation and depth instead of emitting a long expression.
	local depthText = tostring_(value.Depth)
	local summary = marker .. "N" .. depthText
	if #summary <= budget then return summary end
	if #marker <= budget then return marker end
	return ssub(marker, 1, budget)
end

local expressionStandard: any
local function formatNestedExpression(value: NestedHyper, depth: number): string
	if depth > 64 then return "NestedHyper<depth-limit>" end
	local rankText = expressionStandard(value.Rank, 4, 12)
	local baseText = expressionStandard(value.Base, 4, 18)
	local heightText: string
	if isNestedHyperValue(value.Height) then
		heightText = formatNestedExpression(value.Height :: NestedHyper, depth + 1)
	else
		heightText = expressionStandard(value.Height :: Input, 4, 18)
	end
	local name = if rankText == "2" then "tetr" elseif rankText == "3" then "pent" elseif rankText == "4" then "hex" else "H" .. rankText
	return name .. "(" .. baseText .. "," .. heightText .. ")"
end

function ApexNum.formatNested(value: NestedInput, depth: number?, places: number?, maxChars: number?): string
	local digits = sanitizePlaces(places, 4)
	local budget = sanitizeFormatBudget(maxChars)
	-- hyperNested/pentNested can return an ordinary Value, not only a node.
	if not isNestedHyperValue(value) then return ApexNum.formatStandard(value, digits, budget) end
	return formatNestedCompact(value :: NestedHyper, digits, budget, sanitizeIntegerOption(depth, 0, 0, 65))
end

function ApexNum.toString(value: any): string
	if isNestedHyperValue(value) then return formatNestedExpression(value :: NestedHyper, 0) end
	if typeof_(value) == "number" then
		local n = value :: number
		if n == 0 then return "0" end
		if abs(n) < HUGE then
			local short = tostring_(n)
			if abs(n) >= 1e-15 and abs(n) <= MAX_SAFE_INTEGER then return short end
			local x = fromNumber(n)
			local parsed = parseString(short)
			if x.Flags == parsed.Flags and sameCore(x,parsed) then return short end
			return ApexNum.toString(x)
		end
		return f64Text(n)
	end
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	local mag = x.Mag
	if isNan(mag) then return "NaN" end
	if x.Sign == 0 then return "0" end
	if mag == HUGE then return if x.Sign < 0 then "-Infinity" else "Infinity" end

	if x.Flags == 0 and #x.Layer == 0 and #x.Rank == 0 and x.Phase == 0 then
		return tostring_(x.Sign * mag)
	end

	if x.Rank == EMPTY_COORD and x.Count == EMPTY_COORD and x.Phase == 0 then
		return (if x.Sign < 0 then "AP2|-1|" else "AP2|1|") .. tostring_(x.Flags) .. "|" .. f64Text(mag) .. "|0|" .. coordExactText(x.Layer) .. "|_|_"
	end
	return tconcat({
		"AP2",
		tostring_(x.Sign),
		tostring_(x.Flags),
		f64Text(mag),
		f64Text(x.Phase),
		coordExactText(x.Layer),
		coordExactText(x.Rank),
		coordExactText(x.Count),
	}, "|")
end

local function commaInteger(n: number): string
	local negative = n < 0
	local an = abs(n)
	if an >= 1000 and an < 1000000 and an == floor(an) then
		local digits = tostring_(an)
		return (if negative then "-" else "") .. ssub(digits,1,#digits-3) .. "," .. ssub(digits,-3)
	end
	local digits = sformat("%.0f", an)
	local length = #digits
	if length <= 3 then return (negative and "-" or "") .. digits end
	local first = length % 3
	if first == 0 then first = 3 end
	local out = tcreate(floor((length - 1) / 3) + 1)
	local count = 1
	out[count] = ssub(digits, 1, first)
	local pos = first + 1
	while pos <= length do
		count += 1
		out[count] = ssub(digits, pos, pos + 2)
		pos += 3
	end
	return (negative and "-" or "") .. tconcat(out, ",")
end

local function normalizeDisplayFloatText(text: string): string
	local p = sfind(text, "e+", 1, true)
	if p ~= nil then
		text = ssub(text, 1, p) .. ssub(text, p + 2)
	end

	if sfind(text, ".", 1, true) ~= nil
		and sfind(text, "e", 1, true) == nil
		and sfind(text, "E", 1, true) == nil
	then
		local last = #text
		while last > 0 and sbyte(text, last) == 48 do last -= 1 end
		if last > 0 and sbyte(text, last) == 46 then last -= 1 end
		if last ~= #text then text = ssub(text, 1, last) end
	end

	if text == "-0" then return "0" end
	return text
end

local function scientificMantissaText(mantissa: number, exponent: number, sig: number): (string, number)
	local text = normalizeDisplayFloatText(sformat(G_FORMATS[sig], mantissa))
	local rounded = tonumber_(text)
	if rounded ~= nil and abs(rounded) >= 10 then
		rounded /= 10
		exponent += 1
		text = normalizeDisplayFloatText(sformat(G_FORMATS[sig], rounded))
	end
	return text, exponent
end

local function engineeringMantissaText(mantissa: number, exponent: number, sig: number): (string, number)
	local text = normalizeDisplayFloatText(sformat(G_FORMATS[sig], mantissa))
	local rounded = tonumber_(text)
	if rounded ~= nil and abs(rounded) >= 1000 then
		rounded /= 1000
		exponent += 3
		text = normalizeDisplayFloatText(sformat(G_FORMATS[sig], rounded))
	end
	return text, exponent
end

local function sigBudget(n: number, budget: number, preferredSig: number?): string
	if isNan(n) then return "NaN" end
	if n == HUGE then return "Infinity" end
	if n == -HUGE then return "-Infinity" end
	budget = sanitizeIntegerOption(budget, ApexNum.DEFAULT_MAX_FORMAT_CHARS, 1, 4096)
	local preferred = sanitizePlaces(preferredSig, 6)
	local maxSig = min(15, preferred, budget + 2)

	-- Most values fit on the first or second try; skip unnecessary precision passes.
	local sig = maxSig
	local best = ""
	while sig >= 1 do
		local text = normalizeDisplayFloatText(sformat(G_FORMATS[sig], n))
		if #text <= budget then return text end
		best = text
		local over = #text - budget
		sig -= max(1, over)
	end

	if #best <= budget then return best end
	if n == 0 then return "0" end

	local e = floor(log10(abs(n)))
	local prefix = if n < 0 then "-" else ""
	local short = prefix .. "E" .. tostring_(e)
	if #short <= budget then return short end
	return ssub(short, 1, budget)
end

local function minimumMantissaChars(mantissa: number): number
	if mantissa >= 100 then return 3 end
	if mantissa >= 10 then return 2 end
	return 1
end

local function compactPositiveScalar(n: number, budget: number, allowComma: boolean): string
	if n < 1000 then return sigBudget(n, budget, min(6, budget)) end
	if allowComma and n < 1000000 and n == floor(n) then
		local comma = commaInteger(n)
		if #comma <= budget then return comma end
	end

	local group = floor(log10(n) / 3)
	if group >= 1 and group <= ApexNum.SUFFIX_MAX_GROUP then
		local suffix = generatedSuffix(group) :: string
		local mantissa = n / (10 ^ (group * 3))
		local available = budget - #suffix
		if available >= minimumMantissaChars(mantissa) then return sigBudget(mantissa, available, available) .. suffix end
	end

	local e = floor(log10(n))
	return "E" .. compactPositiveScalar(e, max(1, budget - 1), true)
end

local function compactIntegerForMeta(n: number, budget: number): string
	n = max(0, floor(n))
	if n < 1000 then return tostring_(n) end
	if n < 1000000 then
		local c = commaInteger(n)
		if #c <= budget then return c end
	end
	return compactPositiveScalar(n, budget, false)
end

local function suffixDigits(m: number, group: number, available: number, places: number): string
	local digits = sformat(G_FORMATS[min(places,available)],m)
	if #digits > available and not sfind(digits,"e",1,true) then
		digits = sigBudget(m,available,min(available, places))
	end
	local rounded = tonumber_(digits)
	if rounded and rounded >= 1000 then
		local nextSuffix = generatedSuffix(group+1)
		if nextSuffix then return "1" .. nextSuffix end
		return "E3,000"
	end
	if rounded and rounded >= 1 and rounded == floor(rounded) then digits = tostring_(rounded) end
	return digits .. (generatedSuffix(group) or "")
end

local function formatSuffixFromLog(sign: number, logValue: number, budget: number, places: number): string?
	if logValue < 6 or logValue >= 3000 then return nil end
	local group = floor(logValue / 3)
	if group < 2 or group > ApexNum.SUFFIX_MAX_GROUP then return nil end
	local suffix = generatedSuffix(group)
	if suffix == nil then return nil end
	local prefix = if sign < 0 then "-" else ""
	local available = budget - #prefix - #suffix
	local mantissa = 10 ^ (logValue - group * 3)
	if available < minimumMantissaChars(mantissa) then return nil end
	return prefix .. suffixDigits(mantissa, group, available, places)
end

local function formatExponentFromLog(sign: number, logValue: number, budget: number, places: number, reciprocal: boolean): string
	local prefix = if sign < 0 then "-" else ""
	local e: number
	local mantissa: number
	local exponentPrefix: string
	if reciprocal then
		-- x = 10^-logValue. Scientific normalization needs ceil(logValue):
		-- 5e-3000 has logValue ~= 2999.301, so it is 5E-3000, not E-2999.
		e = ceil(logValue)
		mantissa = 10 ^ (e - logValue)
		exponentPrefix = "E-"
	else
		e = floor(logValue)
		mantissa = 10 ^ (logValue - e)
		exponentPrefix = "E"
	end

	local expBudget = budget - #prefix - #exponentPrefix
	if expBudget < 1 then return prefix .. exponentPrefix end
	local expText = compactIntegerForMeta(abs(e), expBudget)

	-- Powers of ten remain maximally compact: 1e3000 -> E3,000.
	if abs(mantissa - 1) <= 1e-10 then
		return prefix .. exponentPrefix .. expText
	end

	local mantissaBudget = budget - #prefix - #exponentPrefix - #expText
	if mantissaBudget <= 0 then return prefix .. exponentPrefix .. expText end
	local mText = sigBudget(mantissa, mantissaBudget, min(places, mantissaBudget))
	local candidate = prefix .. mText .. exponentPrefix .. expText
	if #candidate <= budget then return candidate end
	return prefix .. exponentPrefix .. expText
end

local function coordDominantText(c: Coord, budget: number): string
	if #c == 0 then return "0" end
	local dominant = c[#c]
	if dominant == floor(dominant) and dominant <= MAX_SAFE_INTEGER then
		return compactIntegerForMeta(dominant, budget)
	end
	return compactPositiveScalar(dominant, budget, false)
end

local function limbSummary(marker: string, c: Coord, budget: number): string
	if #c == 0 then return marker .. "0" end
	local limbCountText = compactIntegerForMeta(#c, max(1, budget - #marker))
	if #c == 1 then
		local directBudget = max(1, budget - #marker)
		return marker .. compactIntegerForMeta(c[1], directBudget)
	end
	local head = marker .. limbCountText .. ":"
	local tailBudget = max(1, budget - #head)
	local tail = coordDominantText(c, tailBudget)
	local candidate = head .. tail
	if #candidate <= budget then return candidate end
	return marker .. limbCountText
end

local function formatHyperCompactTrusted(x: Value, places: number, budget: number): string
	local prefix = if x.Sign < 0 then "-" else ""
	local innerBudget = max(1, budget - #prefix)
	local rank = x.Rank
	local count = x.Count
	local phase = x.Phase

	local body: string
	if #rank == 1 then
		local r = rank[1]
		local marker = if r == 2 then "T" elseif r == 3 then "P" elseif r == 4 then "H4:" else "H" .. compactIntegerForMeta(r, 3) .. ":"
		if #count <= 1 then
			local whole = if #count == 0 then 1 else count[1] + 1
			local heightText: string
			if phase == 0 then
				heightText = compactIntegerForMeta(whole, max(1, innerBudget - #marker))
			else
				heightText = sigBudget(whole + phase, max(1, innerBudget - #marker), min(places, 6))
			end
			body = marker .. heightText
		else
			local head = marker .. "C"
			body = head .. compactIntegerForMeta(#count, max(1, innerBudget - #head))
			if phase ~= 0 and #body + 1 <= innerBudget then body ..= "+" end
		end
	else
		local head = "HR" .. compactIntegerForMeta(#rank, max(1, innerBudget - 3)) .. ":"
		body = head .. coordDominantText(rank, max(1, innerBudget - #head))
	end

	if #body > innerBudget then
		body = if #rank > 1 then "HR" .. compactIntegerForMeta(#rank, max(1, innerBudget - 2)) else "H" .. compactIntegerForMeta(rank[1], max(1, innerBudget - 1))
	end
	return prefix .. body
end

local function formatLayerCompactTrusted(x: Value, places: number, budget: number): string
	local sign = x.Sign
	local prefix = if sign < 0 then "-" else ""
	local reciprocal = isReciprocalTrusted(x)
	local layer = x.Layer
	local mag = x.Mag
	local innerBudget = max(1, budget - #prefix)

	if #layer >= ApexNum.LIMB_DISPLAY_START then
		return prefix .. limbSummary("L", layer, innerBudget)
	end

	local directLayer = coordToNumber(layer)
	if directLayer == nil then return prefix .. limbSummary("L", layer, innerBudget) end
	directLayer = floor(directLayer)

	if directLayer == 0 then
		local n = toFiniteNumberOrNil(x)
		if n ~= nil then
			if abs(n) < 1000000 then
				if abs(n) >= 1000 and n == floor(n) then
					local comma = commaInteger(n)
					if #comma <= budget then return comma end
				end
				return sigBudget(n, budget, places)
			end
			local an = abs(n)
			local group = floor(log10(an) / 3)
			if group >= 2 and group <= ApexNum.SUFFIX_MAX_GROUP then
				local suffix = generatedSuffix(group) :: string
				local available = budget - #prefix - #suffix
				if available >= 1 then return prefix .. suffixDigits(an / (10 ^ (group * 3)), group, available, places) end
			end
		end
		return prefix .. sigBudget(mag, innerBudget, places)
	end

	if directLayer == 1 then
		if not reciprocal then
			local suffixed = formatSuffixFromLog(sign, mag, budget, places)
			if suffixed ~= nil and #suffixed <= budget then return suffixed end
		end
		local exponent = formatExponentFromLog(sign, mag, budget, places, reciprocal)
		if #exponent <= budget then return exponent end
		return prefix .. limbSummary("L", layer, innerBudget)
	end

	-- For shallow layer counts, repeated-E notation is the cleanest representation.
	-- We only use it if it fits the complete width. Otherwise switch to L<count>:top.
	if directLayer <= 4 and not reciprocal then
		local ePrefix = string.rep("E", directLayer)
		local topBudget = innerBudget - #ePrefix
		if topBudget >= 1 then
			local top = compactPositiveScalar(mag, topBudget, true)
			local candidate = prefix .. ePrefix .. top
			if #candidate <= budget then return candidate end
		end
	end

	local countText = compactIntegerForMeta(directLayer, max(1, innerBudget - 2))
	local head = "L" .. countText .. ":"
	local top = compactPositiveScalar(mag, max(1, innerBudget - #head), false)
	local body = head .. top
	if #body > innerBudget then body = "L" .. countText end
	return prefix .. body
end

local function formatNativeNumber(n: number, places: number, budget: number): string
	if isNan(n) then return "NaN" end
	if n == 0 then return "0" end
	if n == HUGE then return "Infinity" end
	if n == -HUGE then return "-Infinity" end

	local an = abs(n)
	if an < 1000000 then
		if an >= 1000 and n == floor(n) then
			local comma = commaInteger(n)
			if #comma <= budget then return comma end
		end
		return sigBudget(n, budget, places)
	end

	local sign = if n < 0 then -1 else 1
	if an < 1e15 then
		local group = if an < 1e9 then 2 elseif an < 1e12 then 3 else 4
		local scaled = an / (if group == 2 then 1e6 elseif group == 3 then 1e9 else 1e12)
		local room = budget - (if n < 0 then 2 else 1)
		if room >= minimumMantissaChars(scaled) then
			return (if n < 0 then "-" else "") .. suffixDigits(scaled,group,room,places)
		end
	end
	local logValue = log10(an)
	local suffix = formatSuffixFromLog(sign, logValue, budget, places)
	if suffix ~= nil then return suffix end
	return formatExponentFromLog(sign, logValue, budget, places, false)
end

local function formatStandardTrusted(x: Value, places: number, budget: number): string
	local mag = x.Mag
	if isNan(mag) then return "NaN" end
	if x.Sign == 0 then return "0" end
	if mag == HUGE then return if x.Sign < 0 then "-Infinity" else "Infinity" end
	if hasHyperTrusted(x) then return formatHyperCompactTrusted(x, places, budget) end
	if #x.Layer == 0 then
		return formatNativeNumber(x.Sign * (if isReciprocalTrusted(x) then 1/mag else mag),places,budget)
	end
	return formatLayerCompactTrusted(x, places, budget)
end

function ApexNum.toScientific(value: Input, places: number?): string
	local p = sanitizePlaces(places, 4)

	if typeof_(value) == "number" then
		local n = value :: number
		if isNan(n) then return "NaN" end
		if n == 0 then return "0" end
		if isInf(n) then return if n < 0 then "-Infinity" else "Infinity" end
		local m, e = nativeScientificParts(n)
		local text: string
		text, e = scientificMantissaText(m, e, p)
		return text .. "e" .. tostring_(e)
	end

	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	local mag = x.Mag
	if isNan(mag) then return "NaN" end
	if x.Sign == 0 then return "0" end
	if mag == HUGE then return if x.Sign < 0 then "-Infinity" else "Infinity" end

	local n = toFiniteNumberOrNil(x)
	if n ~= nil and abs(n) >= MIN_NORMAL then
		local m, e = nativeScientificParts(n)
		local text: string
		text, e = scientificMantissaText(m, e, p)
		return text .. "e" .. tostring_(e)
	end

	local layer = x.Layer
	if not hasHyperTrusted(x) then
		local logValue: number? = nil
		if #layer == 1 and layer[1] == 1 then
			logValue = if isReciprocalTrusted(x) then -mag else mag
		elseif #layer == 0 and isReciprocalTrusted(x) then
			logValue = -log10(mag)
		end

		if logValue ~= nil then
			local e = floor(logValue)
			local m = 10 ^ (logValue - e)
			local prefix = if x.Sign < 0 then "-" else ""
			local text: string
			text, e = scientificMantissaText(m, e, p)
			return prefix .. text .. "e" .. tostring_(e)
		end
	end

	return formatStandardTrusted(x, p, ApexNum.DEFAULT_MAX_FORMAT_CHARS)
end

function ApexNum.formatScientific(value: NestedInput, places: number?): string
	if isNestedHyperValue(value) then return ApexNum.formatNested(value :: NestedHyper, 0, places) end
	return ApexNum.toScientific(value :: Input, places)
end

function ApexNum.formatEngineering(value: NestedInput, places: number?): string
	if isNestedHyperValue(value) then return ApexNum.formatNested(value :: NestedHyper, 0, places) end
	local p = sanitizePlaces(places,4)
	local m,e
	if type(value) == "number" and value ~= 0 and abs(value) < HUGE then
		m,e = nativeScientificParts(value)
	else
		m,e = ApexNum.scientificParts(value :: Input)
	end
	if not m or not e or m == 0 or abs(e) > MAX_SAFE_INTEGER then return ApexNum.toScientific(value :: Input,p) end
	local shift = e % 3
	local exp = e - shift
	local mantissa = m * (if shift == 2 then 100 elseif shift == 1 then 10 else 1)
	local text, adjusted = engineeringMantissaText(mantissa,exp,p)
	local rounded = tonumber_(text)
	if rounded and abs(rounded) >= 1 and rounded == floor(rounded) then text = tostring_(rounded) end
	return text .. "e" .. tostring_(adjusted)
end

function ApexNum.formatComma(value: NestedInput, places: number?): string
	if isNestedHyperValue(value) then return ApexNum.formatNested(value :: NestedHyper, 0, places) end
	local p = sanitizePlaces(places, 6)
	if typeof_(value) == "number" then
		local n = value :: number
		if not isNan(n) and not isInf(n) and n == floor(n) and abs(n) <= MAX_SAFE_INTEGER then
			return commaInteger(n)
		end
		return sigBudget(n, 24, p)
	end

	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value :: Input)
	local n = toFiniteNumberOrNil(x)
	if n == nil then return formatStandardTrusted(x, sanitizePlaces(places, 4), ApexNum.DEFAULT_MAX_FORMAT_CHARS) end
	if n == floor(n) and abs(n) <= MAX_SAFE_INTEGER then return commaInteger(n) end
	return sigBudget(n, 24, p)
end

function ApexNum.formatLimb(value: NestedInput, maxChars: number?): string
	if isNestedHyperValue(value) then return ApexNum.formatNested(value :: NestedHyper, 0, 4, maxChars) end
	local budget = sanitizeFormatBudget(maxChars)
	if typeof_(value) == "number" then return formatNativeNumber(value :: number, 4, budget) end
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value :: Input)
	local prefix = if x.Sign < 0 then "-" else ""
	local inner = max(1, budget - #prefix)
	if hasHyperTrusted(x) then
		local rank = x.Rank
		if #rank >= 2 then return prefix .. limbSummary("HR", rank, inner) end
		local count = x.Count
		if #count >= 2 then return prefix .. limbSummary("HC", count, inner) end
		return prefix .. limbSummary("H", rank, inner)
	end
	return prefix .. limbSummary("L", x.Layer, inner)
end

function ApexNum.formatStandard(value: NestedInput, places: number?, maxChars: number?): string
	if isNestedHyperValue(value) then return ApexNum.formatNested(value :: NestedHyper, 0, places, maxChars) end
	local p = sanitizePlaces(places, 4)
	local budget = sanitizeFormatBudget(maxChars)
	if typeof_(value) == "number" then return formatNativeNumber(value :: number, p, budget) end
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value :: Input)
	local mag = x.Mag
	if not isNan(mag) and mag ~= HUGE and #x.Layer == 0 and #x.Rank == 0 then
		local n = if x.Sign == 0 then 0 else (if band(x.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / mag else mag) * x.Sign
		return formatNativeNumber(n, p, budget)
	end
	return formatStandardTrusted(x, p, budget)
end


-- Display suffixes never enter the parser's reverse lookup.
do
	local metric = {[-10]="q",[-9]="r",[-8]="y",[-7]="z",[-6]="a",[-5]="f",[-4]="p",[-3]="n",[-2]="u",[-1]="m",[0]="","k","M","G","T","P","E","Z","Y","R","Q"}
	local names = {" thousand"," million"," billion"," trillion"," quadrillion"," quintillion"," sextillion"," septillion"," octillion"," nonillion"," decillion"}
	local letters = {}
	-- Diagnostic scans run only on request, outside arithmetic and display paths.
	function ApexNum.getCacheStats()
		local c = limbCache
		local texts,bytes,inputs,pairs,tails,small,alphaCount = 0,0,0,0,0,0,0
		for _,v in c.text do texts += 1 bytes += #v end
		for _ in c.canonical do inputs += 1 end
		for i,a in c.left do
			local b = c.right[i]
			if b and (c.partner[a] == b or c.partner[b] == a) then pairs += 1 end
		end
		for _ in c.tails do tails += 1 end
		for _ in SMALL_COORDS do small += 1 end
		for _ in letters do alphaCount += 1 end
		return {EncodedCoordinates=texts,EncodedBytes=bytes,ReservedBytes=c.bytes,ReservedSlots=c.strings,FrozenInputs=inputs,ComparisonPairs=pairs,CoordinateTails=tails,SmallCoordinates=small,AlphabeticSuffixes=alphaCount,ParsedValue=textCache.value~=nil,Decimal=textCache.decimal~="",Generation=c.epoch}
	end

	-- Preserve the FIFO order of still-live strings while removing holes left by GC.
	function ApexNum.pruneCaches(): number
		local c = limbCache
		local keys,sizes,head,count = c.keys,c.sizes,c.head,c.strings
		c.keys,c.sizes,c.head,c.strings,c.bytes = setmetatable({}, {__mode="v"}),{},1,0,0
		for i=0,count-1 do
			local slot = (head+i-1)%c.textLimit+1
			local key = keys[slot]
			if key and c.text[key] then
				local n = c.strings+1
				c.keys[n],c.sizes[n],c.strings,c.bytes = key,sizes[slot],n,c.bytes+sizes[slot]
			end
		end
		return count-c.strings
	end

	function ApexNum.clearCaches()
		local c = limbCache
		-- Replace the weak indexes so their allocated capacity can be collected too.
		for _,key in {"partner","canonical"} do c[key] = setmetatable({}, {__mode="kv"}) end
		for _,key in {"order","text","flags","positions","tails"} do c[key] = setmetatable({}, {__mode="k"}) end
		for _,key in {"keys","inputs","left","right","tailKeys"} do c[key] = setmetatable({}, {__mode="v"}) end
		c.sizes,c.strings,c.bytes,c.head = {},0,0,1
		c.pairSlot,c.inputSlot,c.tailSlot = 0,0,0
		textCache.last,textCache.value,textCache.decimal,textCache.number = "",nil,"",0
		letters = {}
		local core = table.create(256)
		table.move(SMALL_COORDS,1,256,1,core)
		SMALL_COORDS = core
		c.epoch += 1
	end

	local scales = { [0]=1,10,100,1000,10000,100000,1000000 }
	local powers = {[0]=1}
	for i = -10,102 do powers[i] = 10 ^ (3*i) end

	local function alpha(index: number): string
		local existing = letters[index]
		if existing then return existing end
		local n, text = index, ""
		while n > 0 do
			n -= 1
			text = string.char(97 + n % 26) .. text
			n = floor(n/26)
		end
		if index <= 4096 then letters[index] = text end
		return text
	end

	local function suffix(style: string, group: number): string?
		if group == 0 then return "" end
		if style == "hud" then return if group > 0 and group <= 10 then FIRST_SUFFIXES[group] else nil end
		if style == "metric" then return metric[group] end
		if group < 1 then return nil end
		if style == "alphabetic" then return alpha(group) end
		if style == "hybrid" then return if group <= 4 then FIRST_SUFFIXES[group] else alpha(group + 22) end
		if style == "extended" then
			if group <= 999 then return SUFFIX_CACHE[group] end
			if group <= ApexNum.EXTENDED_MAX_GROUP then return "~" .. alpha(group-999) end
			return nil
		end
		if style == "words" then return names[group] end
		return nil
	end

	-- Exact nested strings keep the v2.2 renderer independent of display settings.
	expressionStandard = ApexNum.formatStandard
	local legacyLimb = ApexNum.formatLimb
	local legacyComma = ApexNum.formatComma
	local legacyScientific = ApexNum.formatScientific
	local legacyEngineering = ApexNum.formatEngineering
	local repeats = {"E","EE","EEE","EEEE","EEEEE","EEEEEE","EEEEEEE","EEEEEEEE"}
	local function narrow(prefix: string, exponent: number, budget: number): string
		local e = if abs(exponent) <= MAX_SAFE_INTEGER then tostring_(abs(exponent)) else sformat("%.0f",abs(exponent))
		local head = prefix .. (if exponent < 0 then "E-" else "E")
		if #head + #e <= budget then return head .. e end
		local room = budget - #head
		if room >= 2 then
			local group = floor(log10(abs(exponent))/3)
			local label = FIRST_SUFFIXES[group]
			if label then
				local t = tostring_(math.round(abs(exponent)/powers[group])) .. label
				if #t <= room then return head .. t end
			end
		end
		return prefix .. (if exponent < 0 then "min" else "max")
	end

	local function exponentText(lg: number, prefix: string, p: number, budget: number): string
		local exponent = floor(lg)
		local m = 10 ^ (lg-exponent)
		for pass = 1,2 do
			local head = if exponent < 0 then "E-" else "E"
			local e = abs(exponent)
			local tail = if e >= 1000 and e < 1000000 then commaInteger(e) else tostring_(e)
			local space = budget - #prefix - #head
			if #tail > space or (m ~= 1 and #tail == space) then tail = tostring_(e) end
			if #tail > space then return narrow(prefix,exponent,budget) end
			if m == 1 then return prefix .. head .. tail end
			local room = space - #tail
			local sig = min(p,max(1,room-1))
			local text = sformat(G_FORMATS[sig],m)
			if (tonumber_(text) or 0) >= 10 then
				exponent += 1
				m = 1
			elseif #text <= room then
				return prefix .. text .. head .. tail
			else
				return prefix .. head .. tail
			end
		end
		return narrow(prefix,exponent,budget)
	end

	local function deep(x: Value, p: number, budget: number): string
		local prefix = if x.Sign < 0 then "-" else ""
		if isReciprocalTrusted(x) then prefix ..= "1/" end
		local room = budget - #prefix
		local layer = x.Layer
		if #layer == 1 and #x.Rank == 0 and layer[1] >= 2 and layer[1] == floor(layer[1]) then
			local depth = layer[1]
			local marker = if depth <= ApexNum.MAX_REPEATED_E_DISPLAY then repeats[depth] else nil
			local top = x.Mag
			local text = if top == floor(top) and top < 1000000 then commaInteger(top) else sformat(G_FORMATS[min(p,6)],top)
			if marker and #marker+#text <= room and not sfind(text,"e",1,true) then return prefix .. marker .. text end
			if top >= 1000 and top < 1e15 then
				local g = floor(log10(top)/3)
				local digits = sformat(G_FORMATS[min(4,p)],top / powers[g])
				local rounded = tonumber_(digits)
				if rounded and rounded >= 1000 then
					text = "1" .. FIRST_SUFFIXES[g+1]
				elseif rounded then
					text = (if sfind(digits,"e",1,true) then tostring_(rounded) else digits) .. FIRST_SUFFIXES[g]
				end
			end
			if marker and #marker+#text <= room then return prefix .. marker .. text end
			local head = if marker then "E^"..tostring_(depth) else "L"..compactIntegerForMeta(depth,max(1,room-1))
			if #head+1+#text <= room then return prefix .. head .. ":" .. text end
			if #head <= room then return prefix .. head end
		else
			local body = if #x.Rank > 0 then formatHyperCompactTrusted(x,p,budget) else limbSummary("L",layer,max(1,room))
			if #x.Rank > 0 and x.Sign < 0 then body = ssub(body,2) end
			if #body <= room then return prefix .. body end
		end
		return (if x.Sign < 0 then "-" else "") .. (if isReciprocalTrusted(x) then "min" else "max")
	end

	local function classic(value: any, places: number?, maxChars: number?, style: string): string
		local budget = if maxChars == nil then ApexNum.DEFAULT_MAX_FORMAT_CHARS else sanitizeFormatBudget(maxChars)
		local p = if places == nil then 4 else sanitizePlaces(places,4)
		local n: number
		local lg: number? = nil
		local prefix = ""
		if type(value) == "number" then
			n = value
		elseif isNestedHyperValue(value) then
			return ApexNum.formatNested(value,0,p,budget)
		else
			local x = coerce(value)
			if #x.Rank > 0 or #x.Layer > 1 or (#x.Layer == 1 and x.Layer[1] ~= 1) then return deep(x,p,budget) end
			if #x.Layer == 1 then
				lg = if isReciprocalTrusted(x) then -x.Mag else x.Mag
				n = x.Sign
			else
				n = x.Sign * (if isReciprocalTrusted(x) then 1/x.Mag else x.Mag)
			end
		end
		if n ~= n then return "NaN" end
		if n == 0 then return "0" end
		if n < 0 then prefix = "-" end
		local a = abs(n)
		if a == HUGE then return prefix .. (if budget >= #prefix + 8 then "Infinity" else "Inf") end
		if (lg and abs(lg) >= 1e12) or style == "exponent" then
			return exponentText(lg or log10(a),prefix,p,budget)
		end
		if lg and (lg < 0 or lg >= 3000) then return exponentText(lg,prefix,p,budget) end
		if not lg and a < 1000000 and style ~= "suffix" and a >= 1000 and a == floor(a) then
			local text = commaInteger(n)
			if #text <= budget then return text end
		end
		if not lg and a < 1000 then
			if a == floor(a) then return tostring_(n) end
			local text = sformat(G_FORMATS[p],a)
			if tonumber_(text) == 1000 then return if style ~= "suffix" and budget >= #prefix+5 then prefix.."1,000" else prefix.."1K" end
			if #text+#prefix <= budget and not sfind(text,"e",1,true) then return prefix..text end
			return exponentText(log10(a),prefix,p,budget)
		end
		local logValue = lg or log10(a)
		if logValue >= 3000 then return exponentText(logValue,prefix,p,budget) end
		local group = floor(logValue/3)
		local unit = SUFFIX_CACHE[group]
		if unit then
			local room = budget-#prefix-#unit
			local m = if lg then 10 ^ (lg-group*3) else a/powers[group]
			if room >= minimumMantissaChars(m) then
				local digits = sformat(G_FORMATS[min(p,room)],m)
				local number = tonumber_(digits) or m
				if number >= 1000 then
					local nextUnit = SUFFIX_CACHE[group+1]
					if nextUnit and #prefix+1+#nextUnit <= budget then return prefix.."1"..nextUnit end
					return exponentText((group+1)*3,prefix,p,budget)
				end
				if number == floor(number) then digits = tostring_(number) end
				if #digits > room then
					digits = sformat(G_FORMATS[max(1,room-1)],m)
					if tonumber_(digits) == 1000 then return exponentText((group+1)*3,prefix,p,budget) end
				end
				if #digits <= room then return prefix .. digits .. unit end
			end
		end
		return exponentText(logValue,prefix,p,budget)
	end

	function ApexNum.formatStandard(v: any,p: number?,b: number?): string return classic(v,p,b,"standard") end
	function ApexNum.formatSuffix(v: any,p: number?,b: number?): string return classic(v,p,b,"suffix") end
	function ApexNum.formatExponent(v: any,p: number?,b: number?): string return classic(v,p,b,"exponent") end
	ApexNum.formatLayer = ApexNum.formatStandard
	ApexNum.formatHyper = ApexNum.formatStandard

	local function bounded(f: any, v: any, p: number?, b: number?): string
		if type(v) == "number" and v ~= 0 and abs(v) < HUGE and f ~= legacyComma then
			local digits = sanitizePlaces(p,4)
			local mantissa,e = nativeScientificParts(v)
			local engineering = f == legacyEngineering
			if engineering then
				local shift = e % 3
				e -= shift
				mantissa *= (if shift == 2 then 100 elseif shift == 1 then 10 else 1)
			end
			local body = sformat(G_FORMATS[digits],mantissa)
			local rounded = tonumber_(body)
			if rounded and abs(rounded) >= (if engineering then 1000 else 10) then
				body = if v < 0 then "-1" else "1"
				e += (if engineering then 3 else 1)
			elseif rounded and engineering and sfind(body,"e",1,true) then body = tostring_(rounded) end
			local label = body .. "e" .. tostring_(e)
			if b == nil or #label <= sanitizeFormatBudget(b) then return label end
			return classic(v,p,b,"exponent")
		end
		if type(v) ~= "number" and not isNestedHyperValue(v) then
			local x = coerce(v)
			if #x.Rank > 0 or #x.Layer > 1 or (#x.Layer == 1 and x.Layer[1] ~= 1) then
				return deep(x,sanitizePlaces(p,4),sanitizeFormatBudget(b))
			end
		end
		local text = f(v,p)
		if not b then return text end
		local width = sanitizeFormatBudget(b)
		if #text <= width then return text end
		return classic(v,p,width,"exponent")
	end
	function ApexNum.formatScientific(v: any,p: number?,b: number?): string return bounded(legacyScientific,v,p,b) end
	function ApexNum.formatEngineering(v: any,p: number?,b: number?): string return bounded(legacyEngineering,v,p,b) end
	function ApexNum.formatComma(v: any,p: number?,b: number?): string
		local text = legacyComma(v,p)
		local rounded = if #text >= 4 then tonumber_(text) else nil
		if rounded and abs(rounded) >= 1000 and abs(rounded) <= MAX_SAFE_INTEGER and rounded == floor(rounded) then
			text = commaInteger(rounded)
		end
		local dot = sfind(text,".",1,true)
		if dot and dot >= 5 and not sfind(text,"e",1,true) then
			local integer = tonumber_(ssub(text,1,dot-1))
			if integer and abs(integer) >= 1000 and abs(integer) <= MAX_SAFE_INTEGER then text = commaInteger(integer)..ssub(text,dot) end
		end
		if b and #text > sanitizeFormatBudget(b) then return classic(v,p,b,"exponent") end
		return text
	end
	function ApexNum.formatLimb(v: any,b: number?): string
		local width = sanitizeFormatBudget(b)
		if type(v) == "number" then v = fromNumber(v) end
		local text = legacyLimb(v,width)
		if #text <= width then return text end
		return classic(v,4,width,"standard")
	end

	local function fit(m: number, digits: number, room: number, limit: number, logSize: number?): (string?, boolean)
		if room < 1 then return nil,false end
		local whole = if m < 10 then 1 elseif m < 100 then 2 else 3
		for i = min(digits,max(0,room-whole-1)),0,-1 do
			local scale = scales[i]
			local scaled = m*scale
			-- Converting stored log10 magnitudes back to decimal can shift a halfway value by a few ulps.
			local tolerance = scaled*FLOAT_EPSILON*2
			if logSize then tolerance += math.min(0.0001,math.abs(logSize)*scaled*FLOAT_EPSILON*LN10) end
			local rounded = floor(scaled + 0.5 + tolerance) / scale
			if rounded >= limit then return "1",true end
			if rounded == 0 then return nil,false end
			local text = tostring_(rounded)
			if #text <= room then return text,false end
		end
		return nil,false
	end

	local function render(value: NestedInput, style: string, digits: number, budget: number): string
		local n, lg, negative = 0,0,false
		if type(value) == "number" then
			n = abs(value)
			negative = value < 0
		elseif isNestedHyperValue(value) then
			local nested = ApexNum.formatNested(value :: NestedHyper,0,digits+1,budget)
			return if #nested <= budget then nested else "H..."
		else
			local x = coerce(value :: Input)
			negative = x.Sign < 0
			if #x.Rank > 0 or #x.Layer > 1 or (#x.Layer == 1 and (x.Layer[1] ~= 1 or x.Mag >= 1e12)) then
				local text = classic(x,digits+1,budget,"standard")
				if #text <= budget then return text end
				return if negative then "-..." else "..."
			elseif #x.Layer == 1 then
				lg = if isReciprocalTrusted(x) then -x.Mag else x.Mag
			else
				n = if isReciprocalTrusted(x) then 1/x.Mag else x.Mag
			end
		end
		local prefix = if negative then "-" else ""
		local room = budget - #prefix
		if n ~= n then return "NaN" end
		if n == HUGE then return prefix .. "Inf" end
		if n > 0 then
			if n < 1000 and (style ~= "metric" or n >= 1) then
				local text, carry = fit(n,digits,room,1000)
				if text and not carry then return prefix .. text end
				if carry then n = 1000 end
			end
			lg = log10(n)
		elseif lg == 0 then return "0" end
		local group = floor(lg/3)
		if group ~= 0 then
			local unit = if style == "hud" then (if group >= 1 and group <= 10 then FIRST_SUFFIXES[group] else nil) else suffix(style,group)
			if unit then
				local scale = powers[group]
				local m = if n > 0 and scale then n/scale else 10 ^ (lg-3*group)
				local text, carry = fit(m,digits,room-#unit,1000,if n == 0 then lg else nil)
				if carry then
					group += 1
					lg = group*3
					unit = suffix(style,group)
				end
				if text and unit and #text + #unit <= room then return prefix .. text .. unit end
			end
		end
		local exponent = floor(lg)
		local ending = "e" .. tostring_(exponent)
		local text, carry = fit(10 ^ (lg-exponent),digits,room-#ending,10,lg)
		if carry then ending = "e" .. tostring_(exponent+1) end
		if text and #text+#ending <= room then return prefix .. text .. ending end
		if #ending <= room then return prefix .. "E" .. ssub(ending,2) end
		return narrow(prefix,exponent,budget)
	end

	local styles = {"standard","compact","suffix","scientific","engineering","exponent","comma","layer","hyper","limb","raw","exact","hud","extended","hybrid","alphabetic","metric","words"}
	local modern = {hud=true,extended=true,hybrid=true,alphabetic=true,metric=true,words=true}
	local renderers = {
		standard=ApexNum.formatStandard, compact=ApexNum.formatStandard, suffix=ApexNum.formatSuffix,
		scientific=ApexNum.formatScientific, engineering=ApexNum.formatEngineering, exponent=ApexNum.formatExponent,
		comma=ApexNum.formatComma, layer=ApexNum.formatLayer, hyper=ApexNum.formatHyper,
		raw=ApexNum.toString, exact=ApexNum.toString,
		limb=function(v,p,b) return ApexNum.formatLimb(v,b) end,
	}
	local function resolve(style: any): string
		if type(style) ~= "string" then return ApexNum.DEFAULT_FORMAT end
		if renderers[style] or modern[style] then return style end
		return slower(style)
	end
	local function budgetFor(style: string, maxChars: number?): number
		if style == "words" and maxChars == nil then return 24 end
		return sanitizeFormatBudget(maxChars)
	end
	function ApexNum.formatHUD(value: NestedInput, places: number?, maxChars: number?): string
		return render(value,"hud",sanitizeIntegerOption(places,2,0,6),sanitizeFormatBudget(maxChars))
	end
	function ApexNum.format(value: any, places: number?, style: FormatStyle?, maxChars: number?): string
		if style == "standard" or (style == nil and ApexNum.DEFAULT_FORMAT == "standard") then
			return ApexNum.formatStandard(value,places,maxChars)
		end
		local key = resolve(style)
		if modern[key] then return render(value,key,sanitizeIntegerOption(places,2,0,6),budgetFor(key,maxChars)) end
		local f = renderers[key] or ApexNum.formatStandard
		return f(value,places,maxChars)
	end
	function ApexNum.formatWith(value: NestedInput, options: FormatOptions?): string
		if type(options) ~= "table" then return ApexNum.format(value) end
		return ApexNum.format(value,options.Places or options.Precision,(options.Style or options.Notation) :: any,options.MaxChars)
	end
	function ApexNum.compileFormatter(options: FormatOptions?): (NestedInput) -> string
		local opt: any = if type(options) == "table" then options else {}
		local style = resolve(opt.Style or opt.Notation)
		local places, width = opt.Places or opt.Precision,opt.MaxChars
		local f = renderers[style] or ApexNum.formatStandard
		local digits = sanitizeIntegerOption(places,2,0,6)
		local budget = budgetFor(style,width)
		local custom = modern[style]
		if style == "raw" or style == "exact" then return ApexNum.toString end
		local lastNumber, lastText = nil, ""
		local lastKind = ""
		local layerMag,layerFlags,layerSign,layerText,layerLimit = -1,0,0,"",0
		local step = scales[digits]
		local lastRounded,lastGroup = -1,-1
		local cachedUnit = ""
		local lastBudget, epoch = ApexNum.DEFAULT_MAX_FORMAT_CHARS, limbCache.epoch
		return function(value: NestedInput): string
			-- Store only an immutable number and the final label. Never retain a player's table.
			if epoch ~= limbCache.epoch or lastBudget ~= ApexNum.DEFAULT_MAX_FORMAT_CHARS then
				lastBudget,epoch = ApexNum.DEFAULT_MAX_FORMAT_CHARS,limbCache.epoch
				budget = budgetFor(style,width)
				lastNumber,lastGroup,lastRounded,lastText,cachedUnit = nil,-1,-1,"",""
				layerMag = -1
			end
			local key = nil
			if type(value) == "number" then key = value
			elseif isApexValue(value) then
				local x = value :: Value
				if x.Layer == COORD_1 and x.Rank == EMPTY_COORD then
					if layerMag == x.Mag and layerFlags == x.Flags and layerSign == x.Sign and layerLimit == ApexNum.EXTENDED_MAX_GROUP then return layerText end
					layerText = if custom then render(x,style,digits,budget) else f(x,places,width)
					layerMag,layerFlags,layerSign,layerLimit = x.Mag,x.Flags,x.Sign,ApexNum.EXTENDED_MAX_GROUP
					return layerText
				end
				if x.Flags == 0 and #x.Layer == 0 and #x.Rank == 0 and x.Mag < EXP_LIMIT then key = x.Mag*x.Sign end
			end
			if key ~= nil and key == lastNumber and lastKind == type(value) then return lastText end
			if custom and key and key >= 1000 and key < 1e15 then
				local group = if key < 1e6 then 1 elseif key < 1e9 then 2 elseif key < 1e12 then 3 else 4
				local unit = if group == lastGroup then cachedUnit else suffix(style,group)
				if unit then
					local m = key / powers[group]
					local room = budget - #unit
					local whole = if m < 10 then 1 elseif m < 100 then 2 else 3
					local scale = if room >= whole+digits+1 then step else scales[max(0,room-whole-1)]
					local scaled = m*scale
					local rounded = floor(scaled+0.5+scaled*FLOAT_EPSILON*2)/scale
					if rounded < 1000 and room >= (if rounded < 10 then 1 elseif rounded < 100 then 2 else 3) then
						if group ~= lastGroup or rounded ~= lastRounded then
							lastText = tostring_(rounded) .. unit
							lastRounded,lastGroup,cachedUnit = rounded,group,unit
						end
						lastNumber,lastKind = key,type(value)
						return lastText
					end
				end
			end
			local text = if custom then render(value,style,digits,budget) else f(value,places,width)
			if key ~= nil then
				lastNumber,lastText,lastKind = key,text,type(value)
				lastGroup,lastRounded = -1,-1
				lastBudget = ApexNum.DEFAULT_MAX_FORMAT_CHARS
			end
			return text
		end
	end
	function ApexNum.setDefaultFormat(style: FormatStyle): boolean
		if type(style) ~= "string" then return false end
		local key = resolve(style)
		if not modern[key] and not renderers[key] then return false end
		ApexNum.DEFAULT_FORMAT = key
		return true
	end
	function ApexNum.listFormats(): {string} return table.clone(styles) end
end

-- Trusted zero-dispatch surface for hot loops. These functions intentionally do
-- not coerce or validate Value operands. Use the normal API at trust boundaries.
ApexNum.Fast = {
	TRUSTED_VALUES_ONLY = true,
	add = function(a: Value, b: Value): Value
		local am = a.Mag
		local bm = b.Mag
		if am < HUGE and bm < HUGE and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD then
			if a.Flags == 0 and b.Flags == 0 then
				local raw = (am * a.Sign) + (bm * b.Sign)
				if abs(raw) < HUGE then return fromNumber(raw) end
			end
			local an = if a.Sign == 0 then 0 else (if band(a.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / am else am) * a.Sign
			local bn = if b.Sign == 0 then 0 else (if band(b.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / bm else bm) * b.Sign
			local sum = an + bn
			if abs(sum) < HUGE then return withApproxFrom2(fromNumber(sum), a, b) end
		end
		return addTrusted(a, b, false)
	end,
	addNumber = function(a: Value, n: number): Value
		if n == 0 then return cloneValue(a) end
		local am = a.Mag
		if not isNan(n) and not isInf(n) and not isNan(am) and am ~= HUGE and #a.Layer == 0 and #a.Rank == 0 then
			local an = if a.Sign == 0 then 0 else (if band(a.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / am else am) * a.Sign
			local sum = an + n
			if abs(sum) < HUGE then return withApproxFrom1(fromNumber(sum), a) end
		end
		if a.Layer == COORD_1 and a.Rank == EMPTY_COORD and am > 309 and am < EXP_LIMIT and band(a.Flags,FLAG_RECIPROCAL) == 0 and abs(n) >= 1e-15 and abs(n) < EXP_LIMIT then
			return makeRawTrusted(a.Sign,bor(a.Flags,FLAG_APPROXIMATE),am,COORD_1)
		end
		return addTrusted(a, fromNumber(n), false)
	end,
	sub = function(a: Value, b: Value): Value
		local am = a.Mag
		local bm = b.Mag
		if am < HUGE and bm < HUGE and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD then
			if a.Flags == 0 and b.Flags == 0 then
				local raw = (am * a.Sign) - (bm * b.Sign)
				if abs(raw) < HUGE then return fromNumber(raw) end
			end
			local an = if a.Sign == 0 then 0 else (if band(a.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / am else am) * a.Sign
			local bn = if b.Sign == 0 then 0 else (if band(b.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / bm else bm) * b.Sign
			local diff = an - bn
			if abs(diff) < HUGE then return withApproxFrom2(fromNumber(diff), a, b) end
		end
		return addTrusted(a, b, true)
	end,
	subNumber = function(a: Value, n: number): Value
		if n == 0 then return cloneValue(a) end
		local am = a.Mag
		if not isNan(n) and not isInf(n) and not isNan(am) and am ~= HUGE and #a.Layer == 0 and #a.Rank == 0 then
			local an = if a.Sign == 0 then 0 else (if band(a.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / am else am) * a.Sign
			local diff = an - n
			if abs(diff) < HUGE then return withApproxFrom1(fromNumber(diff), a) end
		end
		if a.Layer == COORD_1 and a.Rank == EMPTY_COORD and am > 309 and am < EXP_LIMIT and band(a.Flags,FLAG_RECIPROCAL) == 0 and abs(n) >= 1e-15 and abs(n) < EXP_LIMIT then
			return makeRawTrusted(a.Sign,bor(a.Flags,FLAG_APPROXIMATE),am,COORD_1)
		end
		return addTrusted(a, fromNumber(n), true)
	end,
	mul = function(a: Value, b: Value): Value
		local am = a.Mag
		local bm = b.Mag
		if am < HUGE and bm < HUGE and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD then
			if a.Flags == 0 and b.Flags == 0 then
				local raw = (am * a.Sign) * (bm * b.Sign)
				if abs(raw) >= MIN_NORMAL and abs(raw) < HUGE then return fromNumber(raw) end
			end
			local an = if a.Sign == 0 then 0 else (if band(a.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / am else am) * a.Sign
			local bn = if b.Sign == 0 then 0 else (if band(b.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / bm else bm) * b.Sign
			local product = an * bn
			if abs(product) >= MIN_NORMAL and abs(product) < HUGE then return withApproxFrom2(fromNumber(product), a, b) end
		end
		return mulTrusted(a, b)
	end,
	mulNumber = function(a: Value, n: number): Value
		if n == 1 then return cloneValue(a) end
		if n == -1 then return negTrusted(a) end
		if n == 0 then return if isNan(a.Mag) or a.Mag == HUGE then makeNaN() else makeZero() end
		local am = a.Mag
		if not isNan(n) and not isInf(n) and not isNan(am) and am ~= HUGE and #a.Layer == 0 and #a.Rank == 0 then
			local an = if a.Sign == 0 then 0 else (if band(a.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / am else am) * a.Sign
			local product = an * n
			if abs(product) >= MIN_NORMAL and abs(product) < HUGE then return withApproxFrom1(fromNumber(product), a) end
		end
		if a.Layer == COORD_1 and am > 309 then
			local out = scaleLarge(a,n,false,false)
			if out then return out end
		end
		return mulTrusted(a, fromNumber(n))
	end,
	div = function(a: Value, b: Value): Value
		local am = a.Mag
		local bm = b.Mag
		if am < HUGE and bm < HUGE and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD then
			if a.Flags == 0 and b.Flags == 0 then
				local raw = (am * a.Sign) / (bm * b.Sign)
				if abs(raw) >= MIN_NORMAL and abs(raw) < HUGE then return fromNumber(raw) end
			end
			local an = if a.Sign == 0 then 0 else (if band(a.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / am else am) * a.Sign
			local bn = if b.Sign == 0 then 0 else (if band(b.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / bm else bm) * b.Sign
			local quotient = an / bn
			if abs(quotient) >= MIN_NORMAL and abs(quotient) < HUGE then return withApproxFrom2(fromNumber(quotient), a, b) end
		end
		return divTrusted(a, b)
	end,
	divNumber = function(a: Value, n: number): Value
		if n == 1 then return cloneValue(a) end
		if n == -1 then return negTrusted(a) end
		local am = a.Mag
		if not isNan(n) and not isInf(n) and not isNan(am) and am ~= HUGE and #a.Layer == 0 and #a.Rank == 0 then
			local an = if a.Sign == 0 then 0 else (if band(a.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / am else am) * a.Sign
			local quotient = an / n
			if abs(quotient) >= MIN_NORMAL and abs(quotient) < HUGE then return withApproxFrom1(fromNumber(quotient), a) end
		end
		if a.Layer == COORD_1 and am > 309 then
			local out = scaleLarge(a,n,true,false)
			if out then return out end
		end
		return divTrusted(a, fromNumber(n))
	end,
	pow = function(a: Value, b: Value): Value return powTrusted(a, b) end,
	powNumber = function(a: Value, exponent: number): Value return powNativeExponentTrusted(a, exponent) end,
	pow10 = function(a: Value): Value return pow10TrustedValue(a) end,
	log10 = function(a: Value): Value
		if a.Sign < 0 or isNan(a.Mag) then return makeNaN() end
		if a.Sign == 0 then return makeInfinity(-1) end
		return log10AbsTrusted(a)
	end,
	ln = function(a: Value): Value
		if a.Sign < 0 or isNan(a.Mag) then return makeNaN() end
		if a.Sign == 0 then return makeInfinity(-1) end
		if a.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD then
			local n = math.log(a.Mag)
			return withApproxFrom1(fromNumber(if isReciprocalTrusted(a) then -n else n),a)
		end
		return mulTrusted(log10AbsTrusted(a), VALUE_LN10)
	end,
	cmp = function(a: Value, b: Value): number
		if a == b then return if isNan(a.Mag) then 0 / 0 else 0 end
		local am = a.Mag
		local bm = b.Mag
		if isNan(am) or isNan(bm) then return 0 / 0 end
		if #a.Layer == 0 and #b.Layer == 0 and #a.Rank == 0 and #b.Rank == 0 and band(a.Flags, FLAG_RECIPROCAL) == 0 and band(b.Flags, FLAG_RECIPROCAL) == 0 then
			local av = a.Sign * am
			local bv = b.Sign * bm
			return if av > bv then 1 elseif av < bv then -1 else 0
		end
		return cmpTrusted(a, b)
	end,
	eq = function(a: Value, b: Value): boolean
		if a == b then return not isNan(a.Mag) end
		local am = a.Mag
		local bm = b.Mag
		if isNan(am) or isNan(bm) then return false end
		if #a.Layer == 0 and #b.Layer == 0 and #a.Rank == 0 and #b.Rank == 0 and band(a.Flags, FLAG_RECIPROCAL) == 0 and band(b.Flags, FLAG_RECIPROCAL) == 0 then
			return a.Sign == b.Sign and am == bm
		end
		return sameCore(a, b)
	end,
	lt = function(a: Value, b: Value): boolean
		if a == b or isNan(a.Mag) or isNan(b.Mag) then return false end
		if #a.Layer == 0 and #b.Layer == 0 and #a.Rank == 0 and #b.Rank == 0 and band(a.Flags, FLAG_RECIPROCAL) == 0 and band(b.Flags, FLAG_RECIPROCAL) == 0 then return a.Sign * a.Mag < b.Sign * b.Mag end
		return cmpTrusted(a, b) < 0
	end,
	gt = function(a: Value, b: Value): boolean
		if a == b or isNan(a.Mag) or isNan(b.Mag) then return false end
		if #a.Layer == 0 and #b.Layer == 0 and #a.Rank == 0 and #b.Rank == 0 and band(a.Flags, FLAG_RECIPROCAL) == 0 and band(b.Flags, FLAG_RECIPROCAL) == 0 then return a.Sign * a.Mag > b.Sign * b.Mag end
		return cmpTrusted(a, b) > 0
	end,
	format = function(a: Value, places: number?, maxChars: number?): string return ApexNum.formatStandard(a,places,maxChars) end,
	formatDefault = function(a: Value): string return ApexNum.formatStandard(a) end,
	tetr = function(base: Value, height: Value): Value return continuousArrowTrusted(base, RANK2_VALUE, height, 0) end,
	pent = function(base: Value, height: Value): Value return continuousArrowTrusted(base, RANK3_VALUE, height, 0) end,
	hex = function(base: Value, height: Value): Value return continuousArrowTrusted(base, RANK4_VALUE, height, 0) end,
}


function ApexNum.inspect(value: any): {[string]: any}
	if isNestedHyperValue(value) then
		local n = value :: NestedHyper
		return {
			Version = ApexNum.VERSION,
			NestedHyper = true,
			NestedDepth = n.Depth,
			Rank = ApexNum.toString(n.Rank),
			Base = ApexNum.toString(n.Base),
			Text = ApexNum.formatNested(n, 0),
			ExactString = formatNestedExpression(n, 0),
		}
	end
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	return {
		Version = ApexNum.VERSION,
		Sign = x.Sign,
		Magnitude = x.Mag,
		Reciprocal = isReciprocalTrusted(x),
		Approximate = isApproximateTrusted(x),
		LayerLimbs = x.Layer,
		RankLimbs = x.Rank,
		CountLimbs = x.Count,
		HyperPhase = x.Phase,
		TotalLimbs = #x.Layer + #x.Rank + #x.Count,
		EstimatedPayloadBytes = estimatedValueBytes(x),
		HasHyper = hasHyperTrusted(x),
		Text = ApexNum.format(x),
		ExactString = ApexNum.toString(x),
	}
end

function ApexNum.debug(value: any): string
	if isNestedHyperValue(value) then
		local n = value :: NestedHyper
		return "ApexNum[" .. ApexNum.VERSION .. "] nested-depth=" .. tostring_(n.Depth) .. " expr=" .. formatNestedExpression(n, 0)
	end
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	return sformat(
		"ApexNum[%s] sign=%d mag=%.17g phase=%.17g L=%s R=%s C=%s limbs=%d approx=%s recip=%s",
		ApexNum.VERSION,
		x.Sign,
		x.Mag,
		x.Phase,
		coordToText(x.Layer, 10),
		coordToText(x.Rank, 10),
		coordToText(x.Count, 10),
		#x.Layer + #x.Rank + #x.Count,
		tostring_(isApproximateTrusted(x)),
		tostring_(isReciprocalTrusted(x))
	)
end

-- OrderedDataStore leaderboard ---------------------------------------------------
--
-- v2 uses ONLY Luau-safe integers. This deliberately gives up the cosmetic
-- desire to approach int64 max and removes the old 1024-quantum system.
-- Every score is exactly representable by an IEEE-754 double.
--
-- The score is monotonic/non-inverting, but many-to-one at enormous scales.
-- Exact recovery comes from the bound payload.

ApexNum.LB_SCORE_LIMIT = MAX_SAFE_INTEGER
ApexNum.LB_DATASTORE_VALUE_LIMIT = 4194304
ApexNum.LB_DEFAULT_CHUNK_BYTES = 4000000
ApexNum.LB_PAYLOAD_PREFIX = "AL2|"
ApexNum.LB_PAYLOAD_EXACT = true
ApexNum.LB_SCORE_LOSSY = true

local LB_SCORE_LIMIT = MAX_SAFE_INTEGER
local LB_HALF = floor(LB_SCORE_LIMIT / 2)

export type LBPacket = {
	Version: number,
	Score: number,
	Payload: string,
}

export type LBChunkPacket = {
	Version: number,
	Score: number,
	Chunks: {string},
}

local function unitClamp(x: number): number
	if isNan(x) or x <= 0 then return 0 end
	if x >= 1 then return 1 end
	return x
end

-- Monotonic scalar squash. It intentionally saturates/collides instead of ever
-- wrapping. This function only receives non-negative hierarchy scalars.
local function scalarOrderUnit(x: number): number
	if isNan(x) or x <= 0 then return 0 end
	if x == HUGE then return 1 end
	if x <= 1 then return x * 0.000001 end
	local lx = log10(x)
	return unitClamp(lx / (1 + lx))
end

-- Monotonic recursive-coordinate projection. Length dominates all shorter
-- coordinates; the highest recursive limb breaks ties. Lower limbs deliberately
-- collide. Ignoring them is what guarantees a coarse score can never invert two
-- coordinates merely because a higher-order component quantized to the same bin.
local function coordOrderUnit(c: Coord): number
	local len = #c
	if len == 0 then return 0 end
	if len >= 53 then return 1 end -- f64 cannot meaningfully separate 2^-53 bands
	local start = 1 - 2 ^ (-len)
	local width = 2 ^ (-(len + 1))
	return unitClamp(start + width * scalarOrderUnit(c[len]))
end

-- Height projection preserves direct Count+Phase ordering exactly within a
-- dedicated band. Recursive counts intentionally ignore Phase once resolution
-- is exhausted; collision is safe, inversion is not.
local function hyperHeightOrderUnit(count: Coord, phase: number): number
	local len = #count
	if len == 0 then
		return unitClamp(phase * 0.00001)
	end
	if len == 1 and count[1] <= 65536 then
		return unitClamp(0.00001 + 0.89999 * ((count[1] + phase) / 65537))
	end
	return unitClamp(0.90 + 0.10 * coordOrderUnit(count))
end

-- Positive non-reciprocal core ordering. Segments exactly follow coreCmp():
-- direct < layered < hyper. Within a segment, only lower-order data is used when
-- the higher-order discriminator is represented in a disjoint exact slot.
local function coreOrderUnit(x: Value): number
	local rank = x.Rank
	local layer = x.Layer

	if #rank > 0 then
		-- Hyper: 0.72 .. 1.00
		if #rank == 1 then
			local r = rank[1]
			if r == floor(r) and r >= 1 and r <= 1024 then
				local slotWidth = 0.20 / 1024
				local slot = (r - 1) * slotWidth
				return unitClamp(0.72 + slot + slotWidth * hyperHeightOrderUnit(x.Count, x.Phase))
			end
			return unitClamp(0.92 + 0.04 * scalarOrderUnit(r))
		end
		return unitClamp(0.96 + 0.04 * coordOrderUnit(rank))
	end

	if #layer > 0 then
		-- Layered: 0.24 .. 0.72
		if #layer == 1 then
			local l = layer[1]
			if l == floor(l) and l >= 1 and l <= 65536 then
				local slotWidth = 0.40 / 65536
				local slot = (l - 1) * slotWidth
				return unitClamp(0.24 + slot + slotWidth * scalarOrderUnit(x.Mag))
			end
			return unitClamp(0.64 + 0.04 * scalarOrderUnit(l))
		end
		return unitClamp(0.68 + 0.04 * coordOrderUnit(layer))
	end

	-- Direct: 0 .. 0.24. Mag is canonical >=1 for non-reciprocal values.
	return unitClamp(0.24 * scalarOrderUnit(x.Mag))
end

local function leaderboardScoreTrusted(x: Value): number
	if isNan(x.Mag) or x.Sign == 0 then return 0 end

	-- Keep infinities at the terminal safe-integer buckets regardless of the
	-- ordinary direct/layer/hyper band layout.
	if x.Mag == HUGE then
		return if x.Sign < 0 then -LB_SCORE_LIMIT else LB_SCORE_LIMIT
	end

	local core = coreOrderUnit(x)
	local bucket: number

	if isReciprocalTrusted(x) then
		-- Reciprocal order reverses the underlying core: a bigger denominator is
		-- a smaller positive value. All reciprocals remain below every >=1 value.
		bucket = 1 + floor((1 - core) * max(0, LB_HALF - 2))
		bucket = clamp(bucket, 1, LB_HALF - 1)
	else
		bucket = LB_HALF + 1 + floor(core * max(0, LB_SCORE_LIMIT - LB_HALF - 1))
		bucket = clamp(bucket, LB_HALF + 1, LB_SCORE_LIMIT)
	end

	return if x.Sign < 0 then -bucket else bucket
end

-- Two exact 32-bit rolling hashes. Multipliers stay below the f64 safe-integer
-- ceiling after each 32-bit reduction, so bit32 truncation is deterministic.
local function hashUpdateA(hash: number, text: string, first: number?, last: number?): number
	local a = first or 1
	local b = last or #text
	for i = a, b do
		hash = band(hash * 33 + sbyte(text, i), 0xffffffff)
	end
	return hash
end

local function hashUpdateB(hash: number, text: string, first: number?, last: number?): number
	local a = first or 1
	local b = last or #text
	for i = a, b do
		hash = band(hash * 65599 + sbyte(text, i), 0xffffffff)
	end
	return hash
end

local function hashPair(scoreText: string, exact: string): string
	local a = hashUpdateA(5381, scoreText)
	local b = hashUpdateB(0, scoreText)
	a = band(a * 33 + 124, 0xffffffff)
	b = band(b * 65599 + 124, 0xffffffff)
	a = hashUpdateA(a, exact)
	b = hashUpdateB(b, exact)
	return sformat("%08x%08x", a, b)
end

local function scoreText(score: number): string
	return sformat("%.0f", score)
end

local function buildPayload(score: number, x: Value): string
	local exact = ApexNum.toString(x)
	local checksum = hashPair(scoreText(score), exact)
	return ApexNum.LB_PAYLOAD_PREFIX .. checksum .. "|" .. exact
end

local function splitPayload(payload: string): (string?, string?)
	if typeof_(payload) ~= "string" or ssub(payload, 1, 4) ~= ApexNum.LB_PAYLOAD_PREFIX then
		return nil, nil
	end
	local sep = sfind(payload, "|", 5, true)
	if sep == nil then return nil, nil end
	local checksum = ssub(payload, 5, sep - 1)
	local exact = ssub(payload, sep + 1)
	if #checksum ~= 16 or #exact == 0 then return nil, nil end
	return checksum, exact
end

function ApexNum.lbscore(value: Input): number
	return leaderboardScoreTrusted(coerce(value))
end

function ApexNum.lbvalidateScore(score: number): boolean
	if typeof_(score) ~= "number" or isNan(score) or isInf(score) then return false end
	if score ~= floor(score) then return false end
	return abs(score) <= LB_SCORE_LIMIT
end

function ApexNum.lbencode(value: Input): (number, string)
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	local score = leaderboardScoreTrusted(x)
	return score, buildPayload(score, x)
end

function ApexNum.lbpayload(value: Input, score: number?): string
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	local expected = leaderboardScoreTrusted(x)
	local actual = if score == nil then expected else score
	if not ApexNum.lbvalidateScore(actual :: number) or actual ~= expected then return "" end
	return buildPayload(actual :: number, x)
end

local function validateAndDecode(score: number, payload: string): (boolean, string?, Value?)
	if not ApexNum.lbvalidateScore(score) then return false, "invalid-score", nil end

	local checksum, exact = splitPayload(payload)
	if checksum == nil or exact == nil then return false, "invalid-payload", nil end

	local expected = hashPair(scoreText(score), exact)
	if checksum ~= expected then return false, "checksum-mismatch", nil end

	local value = parseString(exact)
	if isNan(value.Mag) and exact ~= "NaN" then return false, "decode-failed", nil end
	if leaderboardScoreTrusted(value) ~= score then return false, "score-payload-mismatch", nil end

	return true, nil, value
end

function ApexNum.lbvalidate(score: number, payload: string): (boolean, string?)
	local ok, reason = validateAndDecode(score, payload)
	return ok, reason
end

function ApexNum.lbdecode(score: number, payload: string): Value
	local ok, _, value = validateAndDecode(score, payload)
	if not ok or value == nil then return makeNaN() end
	return value
end

function ApexNum.lbpack(value: Input): LBPacket
	local score, payload = ApexNum.lbencode(value)
	return {Version = 2, Score = score, Payload = payload}
end

function ApexNum.lbunpack(packet: LBPacket): Value
	if typeof_(packet) ~= "table" or packet.Version ~= 2 then return makeNaN() end
	return ApexNum.lbdecode(packet.Score, packet.Payload)
end

function ApexNum.lbchunk(payload: string, chunkBytes: number?): {string}
	if typeof_(payload) ~= "string" then return {} end
	local requested = chunkBytes or ApexNum.LB_DEFAULT_CHUNK_BYTES
	if typeof_(requested) ~= "number" or isNan(requested) or isInf(requested) then
		requested = ApexNum.LB_DEFAULT_CHUNK_BYTES
	end
	local size = clamp(floor(requested), 1024, ApexNum.LB_DEFAULT_CHUNK_BYTES)
	local length = #payload
	if length == 0 then return {""} end

	local count = ceil(length / size)
	local chunks = tcreate(count)
	local offset = 1
	for i = 1, count do
		local finish = min(length, offset + size - 1)
		chunks[i] = ssub(payload, offset, finish)
		offset = finish + 1
	end
	return chunks
end

function ApexNum.lbjoin(chunks: {string}): string?
	if type(chunks) ~= "table" or getmetatable(chunks) ~= nil then return nil end
	local n = #chunks
	if n == 0 then return nil end
	local seen = 0
	for k,v in chunks do
		if type(k) ~= "number" or k < 1 or k > n or k ~= floor(k) or type(v) ~= "string" then return nil end
		seen += 1
	end
	if seen ~= n then return nil end
	return tconcat(chunks,"",1,n)
end

function ApexNum.lbencodeChunks(value: Input, chunkBytes: number?): (number, {string})
	local score, payload = ApexNum.lbencode(value)
	return score, ApexNum.lbchunk(payload, chunkBytes)
end

function ApexNum.lbdecodeChunks(score: number, chunks: {string}): Value
	local payload = ApexNum.lbjoin(chunks)
	if payload == nil then return makeNaN() end
	return ApexNum.lbdecode(score, payload)
end

function ApexNum.lbpackChunks(value: Input, chunkBytes: number?): LBChunkPacket
	local score, chunks = ApexNum.lbencodeChunks(value, chunkBytes)
	return {Version = 2, Score = score, Chunks = chunks}
end

function ApexNum.lbunpackChunks(packet: LBChunkPacket): Value
	if typeof_(packet) ~= "table" or packet.Version ~= 2 then return makeNaN() end
	return ApexNum.lbdecodeChunks(packet.Score, packet.Chunks)
end

function ApexNum.lbinfo(value: Input): {[string]: any}
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	local score, payload = ApexNum.lbencode(x)
	local valid, reason = ApexNum.lbvalidate(score, payload)
	return {
		Version = ApexNum.LB_VERSION,
		Score = score,
		ScoreLimit = LB_SCORE_LIMIT,
		SafeInteger = score == floor(score) and abs(score) <= MAX_SAFE_INTEGER,
		PayloadBytes = #payload,
		FitsSingleDataStoreValue = #payload <= ApexNum.LB_DATASTORE_VALUE_LIMIT,
		RecommendedChunks = max(1, ceil(#payload / ApexNum.LB_DEFAULT_CHUNK_BYTES)),
		Valid = valid,
		ValidationError = reason,
		OrderedScoreLossy = true,
		PayloadLossless = true,
		MonotonicNonInverting = true,
	}
end

-- Batch / production helpers ---------------------------------------------------

do
	-- Keep the accumulator unboxed. Replay through the original kernels on range promotion.
	local function sumNative(values: {Input}): number?
		local total, correction = 0, 0
		for i = 1,#values do
			local item = values[i]
			local n: number
			if type(item) == "number" then
				n = item
			elseif type(item) == "table" and (item :: any).__ApexNum == true and (item :: any).__ApexToken == VALUE_TOKEN then
				local x = item :: Value
				if x.Layer ~= EMPTY_COORD or x.Rank ~= EMPTY_COORD then return nil end
				if x.Flags == 0 then n = x.Sign*x.Mag
				elseif x.Flags == FLAG_RECIPROCAL then n = x.Sign/x.Mag
				else return nil end
			else return nil end
			local nextTotal = total + n
			if not (math.abs(nextTotal) < HUGE) then return nil end
			if math.abs(total) >= math.abs(n) then correction += (total-nextTotal)+n else correction += (n-nextTotal)+total end
			total = nextTotal
		end
		-- Nonfinite terms and overflow propagate into the compensated result.
		local result = total + correction
		if math.abs(result) < HUGE then return result end
		return nil
	end

	local function productNative(values: {Input}): number?
		local total = 1
		for i = 1,#values do
			local item = values[i]
			local n: number
			if type(item) == "number" then
				n = item
			elseif type(item) == "table" and (item :: any).__ApexNum == true and (item :: any).__ApexToken == VALUE_TOKEN then
				local x = item :: Value
				if x.Layer ~= EMPTY_COORD or x.Rank ~= EMPTY_COORD then return nil end
				if x.Flags == 0 then n = x.Sign*x.Mag
				elseif x.Flags == FLAG_RECIPROCAL then n = x.Sign/x.Mag
				else return nil end
			else return nil end
			local product = total*n
			local magnitude = math.abs(product)
			if not (magnitude < HUGE) or (magnitude < MIN_NORMAL and total ~= 0 and n ~= 0) then return nil end
			total = product
		end
		if math.abs(total) < HUGE then return total end
		return nil
	end

local function sumFallback(values: {Input}): Value
	-- Keep already-boxed inputs borrowed until we actually need writable
	-- storage. Non-native coercions are materialized once; mixed-sign sorting
	-- never mutates the caller's array.
	local size = #values
	local items: {Value}? = nil
	local positive, negative = false, false
	for i = 1, size do
		local item = values[i]
		local x = coerce(item)
		if isNan(x.Mag) then return makeNaN() end
		if items ~= nil then
			items[i] = x
		elseif x ~= item then
			items = tcreate(size)
			for j = 1, i - 1 do items[j] = values[j] :: Value end
			items[i] = x
		end
		if x.Sign > 0 then positive = true elseif x.Sign < 0 then negative = true end
	end
	local out = makeZero()
	local boxed = items or (values :: {Value})
	if not positive or not negative then
		for i = 1, size do out = addTrusted(out, boxed[i], false) end
		return out
	end
	if items == nil then
		items = tcreate(size)
		for i = 1, size do items[i] = boxed[i] end
	end
	table.sort(items, function(a: Value, b: Value): boolean
		if a.Sign == 0 then return false end
		if b.Sign == 0 then return true end
		return absCmp(a, b) > 0
	end)
	local i = 1
	while i <= #items do
		local first = items[i]
		if first.Sign == 0 then break end
		if first.Mag == HUGE then
			-- Infinity is not cancellable, even with equal opposite sign.
			out = addTrusted(out, first, false)
			i += 1
		else
			local j = i + 1
			local balance = first.Sign
			local approximate = isApproximateTrusted(first)
			while j <= #items and items[j].Sign ~= 0 and sameAbsCore(first, items[j]) do
				balance += items[j].Sign
				approximate = approximate or isApproximateTrusted(items[j])
				j += 1
			end
			if balance ~= 0 then
				local term = makeRawTrusted(if balance < 0 then -1 else 1, first.Flags, first.Mag, first.Layer, first.Rank, first.Count, first.Phase)
				if approximate then term = withApprox(term) end
				if abs(balance) > 1 then term = mulTrusted(term, fromNumber(abs(balance))) end
				out = addTrusted(out, term, false)
			end
			i = j
		end
	end
	return out
end

function ApexNum.sum(values: {Input}): Value
	if typeof_(values) ~= "table" then return makeNaN() end
	if #values == 1 then
		local item = values[1]
		local x = coerce(item)
		return if x == item then cloneValue(x) else x
	end
	local fast = sumNative(values)
	if fast then return fromNumber(fast) end
	return sumFallback(values)
end

function ApexNum.product(values: {Input}): Value
	if typeof_(values) ~= "table" then return makeNaN() end
	if #values == 1 then
		local item = values[1]
		local x = coerce(item)
		return if x == item then cloneValue(x) else x
	end
	local fast = productNative(values)
	if fast then return fromNumber(fast) end
	local out = cloneValue(coerce(values[1]))
	for i = 2, #values do out = mulTrusted(out, coerce(values[i])) end
	return out
end


function ApexNum.mean(values: {Input}): Value
	if typeof_(values) ~= "table" or #values == 0 then return makeNaN() end
	if #values == 1 then
		local item = values[1]
		local x = coerce(item)
		return if x == item then cloneValue(x) else x
	end
	local total = sumNative(values)
	if total then
		if math.abs(total) >= 1 and math.abs(total) < EXP_LIMIT then return fromNumber(total / #values) end
		return ApexNum.div(fromNumber(total), #values)
	end
	return ApexNum.div(sumFallback(values), #values)
end
end

function ApexNum.geometricMean(values: {Input}): Value
	if typeof_(values) ~= "table" or #values == 0 then return makeNaN() end
	if #values == 1 then
		local x = coerce(values[1])
		return if x.Sign < 0 then makeNaN() else cloneValue(x)
	end
	local sum, err = 0, 0
	for i=1,#values do
		local n = values[i]
		if type(n) ~= "number" or not (n > 0 and n < HUGE) then break end
		local term = math.log(n)
		local nextSum = sum + term
		if not (abs(nextSum) < HUGE) then break end
		if abs(sum) >= abs(term) then err += (sum-nextSum)+term else err += (term-nextSum)+sum end
		sum = nextSum
		if i == #values then
			local result = math.exp((sum+err)/#values)
			if result >= MIN_NORMAL and result < HUGE then return fromNumber(result) end
		end
	end
	local terms: {Input} = tcreate(#values)
	local hasZero = false
	local hasInfinity = false
	for i = 1, #values do
		local x = coerce(values[i])
		if isNan(x.Mag) or x.Sign < 0 then return makeNaN() end
		if x.Sign == 0 then
			hasZero = true
		elseif x.Mag == HUGE then
			hasInfinity = true
		else
			terms[#terms+1] = ApexNum.ln(x)
		end
	end
	if hasZero and hasInfinity then return makeNaN() end
	if hasZero then return makeZero() end
	if hasInfinity then return makeInfinity(1) end
	return ApexNum.exp(ApexNum.div(ApexNum.sum(terms), #values))
end

function ApexNum.harmonicMean(values: {Input}): Value
	if typeof_(values) ~= "table" or #values == 0 then return makeNaN() end
	local sum, err = 0, 0
	for i=1,#values do
		local n = values[i]
		if type(n) ~= "number" or not (n > 0 and n < HUGE) then break end
		local term = 1/n
		local nextSum = sum + term
		if not (abs(nextSum) < HUGE) then break end
		if abs(sum) >= abs(term) then err += (sum-nextSum)+term else err += (term-nextSum)+sum end
		sum = nextSum
		if i == #values then
			local result = #values/(sum+err)
			if result >= MIN_NORMAL and result < HUGE then return fromNumber(result) end
		end
	end
	local terms: {Input} = tcreate(#values)
	local allInfinite = true
	local infiniteSign = 0
	for i = 1, #values do
		local x = coerce(values[i])
		if isNan(x.Mag) or x.Sign == 0 then return makeNaN() end
		if x.Mag == HUGE then
			if infiniteSign == 0 then
				infiniteSign = x.Sign
			elseif infiniteSign ~= x.Sign then
				infiniteSign = 2 -- mixed signs: no unique extended-real mean
			end
		else
			allInfinite = false
		end
		terms[i] = recipTrustedValue(x)
	end
	local reciprocalSum = ApexNum.sum(terms)
	if reciprocalSum.Sign == 0 then
		if allInfinite and (infiniteSign == 1 or infiniteSign == -1) then
			return makeInfinity(infiniteSign)
		end
		return makeNaN()
	end
	return ApexNum.div(#values, reciprocalSum)
end

function ApexNum.batchAdd(values: {Input}, amount: Input): {Value}
	if typeof_(values) ~= "table" then return {} end
	local out: {Value} = tcreate(#values)
	if type(amount) == "number" then
		local rhs = amount :: number
		for i = 1,#values do
			local item = values[i]
			local n: number? = nil
			if type(item) == "number" then
				n = item
			elseif type(item) == "table" and (item :: any).__ApexToken == VALUE_TOKEN then
				local x = item :: Value
				if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD then n = x.Mag*x.Sign end
			end
			if n then
				local result = n + rhs
				if math.abs(result) >= 1 and math.abs(result) < EXP_LIMIT then
					out[i] = {__ApexNum = true, __ApexToken = VALUE_TOKEN, Sign = if result < 0 then -1 else 1, Mag = math.abs(result), Flags = 0, Layer = EMPTY_COORD, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0}
					continue
				end
			end
			out[i] = ApexNum.add(item,rhs)
		end
		return out
	end
	local rhs = coerce(amount)
	for i = 1, #values do out[i] = addTrusted(coerce(values[i]), rhs, false) end
	return out
end

function ApexNum.batchMul(values: {Input}, multiplier: Input): {Value}
	if typeof_(values) ~= "table" then return {} end
	local out: {Value} = tcreate(#values)
	if type(multiplier) == "number" then
		local rhs = multiplier :: number
		for i = 1,#values do
			local item = values[i]
			local n: number? = nil
			if type(item) == "number" then
				n = item
			elseif type(item) == "table" and (item :: any).__ApexToken == VALUE_TOKEN then
				local x = item :: Value
				if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD then n = x.Mag*x.Sign end
			end
			if n then
				local result = n * rhs
				if math.abs(result) >= 1 and math.abs(result) < EXP_LIMIT then
					out[i] = {__ApexNum = true, __ApexToken = VALUE_TOKEN, Sign = if result < 0 then -1 else 1, Mag = math.abs(result), Flags = 0, Layer = EMPTY_COORD, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0}
					continue
				end
			end
			out[i] = ApexNum.mul(item,rhs)
		end
		return out
	end
	local rhs = coerce(multiplier)
	for i = 1, #values do out[i] = mulTrusted(coerce(values[i]), rhs) end
	return out
end

function ApexNum.freeze(value: Input): Value
	local out = cloneValue(coerce(value))
	return tfreeze(out) :: any
end

function ApexNum.isFrozen(value: any): boolean
	return isApexValue(value) and tisfrozen(value)
end

function ApexNum.depth(value: Input): number
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	return max(#x.Layer, #x.Rank, #x.Count)
end

function ApexNum.complexity(value: Input): string
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	if isNan(x.Mag) then return "nan" end
	if x.Mag == HUGE then return "infinity" end
	if x.Sign == 0 then return "zero" end
	if hasHyperTrusted(x) then
		if #x.Rank >= 2 or #x.Count >= 2 then return "recursive-hyper" end
		return "hyper"
	end
	if #x.Layer >= 2 then return "recursive-layer" end
	if #x.Layer == 1 then return "layer" end
	if isReciprocalTrusted(x) then return "reciprocal" end
	return "direct"
end

function ApexNum.memoryEstimate(value: Input): number
	return ApexNum.estimatedBytes(value)
end

function ApexNum.stats(value: Input): {[string]: any}
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	return {
		Type = ApexNum.complexity(x),
		Sign = x.Sign,
		Magnitude = x.Mag,
		LayerLimbs = #x.Layer,
		RankLimbs = #x.Rank,
		CountLimbs = #x.Count,
		HyperPhase = x.Phase,
		TotalLimbs = #x.Layer + #x.Rank + #x.Count,
		Depth = max(#x.Layer, #x.Rank, #x.Count),
		EstimatedBytes = ApexNum.estimatedBytes(x),
		Approximate = isApproximateTrusted(x),
		Reciprocal = isReciprocalTrusted(x),
		Frozen = tisfrozen(x),
	}
end

function ApexNum.explain(value: Input): string
	local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
	local kind = ApexNum.complexity(x)
	return "ApexNum<" .. kind .. "> sign=" .. tostring_(x.Sign)
		.. " mag=" .. tostring_(x.Mag)
		.. " phase=" .. tostring_(x.Phase)
		.. " limbs=" .. tostring_(#x.Layer) .. "/" .. tostring_(#x.Rank) .. "/" .. tostring_(#x.Count)
		.. " approx=" .. tostring_(isApproximateTrusted(x))
		.. " bytes~" .. tostring_(ApexNum.estimatedBytes(x))
end

function ApexNum.lbcompare(a: Input, b: Input): number
	return ApexNum.cmp(a, b)
end

-- Validation / diagnostics ------------------------------------------------------

local function coordInvariant(c: any, name: string, deep: boolean): (boolean, string?)
	if typeof_(c) ~= "table" then return false, name .. "-not-table" end
	if not tisfrozen(c) then return false, name .. "-not-frozen" end

	if getmetatable(c) ~= nil then return false,name.."-metatable" end
	local len = #c
	if deep then
		local seen = 0
		for k in c do
			if type(k) ~= "number" or k < 1 or k > len or k ~= floor(k) then return false,name.."-invalid-key" end
			seen += 1
		end
		if seen ~= len then return false,name.."-sparse" end
	end
	if len > 0 and c[len] == 0 then return false, name .. "-trailing-zero" end

	for i = 1, len do
		local limb = c[i]
		if typeof_(limb) ~= "number" then return false, name .. "-non-number-limb" end
		if isNan(limb) or isInf(limb) or limb < 0 then return false, name .. "-invalid-limb" end
	end

	if len == 1 then
		if c[1] > MAX_SAFE_INTEGER then return false, name .. "-uncanonical-direct" end
		if c[1] ~= floor(c[1]) then return false, name .. "-fractional-direct-coordinate" end
	end

	if len > 1 and (c[len] > MAX_SAFE_INTEGER or c[len] ~= floor(c[len])) then return false,name.."-invalid-depth" end
	if deep and len > 0 then
		local canonical = coordSanitizeExternal(c :: Coord)
		if not coordEqual(c :: Coord, canonical) then
			return false, name .. "-noncanonical"
		end
	end

	return true, nil
end

function ApexNum.validate(value: any, deep: boolean?): (boolean, string?)
	if typeof_(value) ~= "table" then return false, "not-table" end
	local x = value :: any
	if x.__ApexNum ~= true then return false, "missing-tag" end
	if x.__ApexToken ~= VALUE_TOKEN then return false, "foreign-or-forged-value" end
	if typeof_(x.Sign) ~= "number" then return false, "invalid-sign-type" end
	if x.Sign ~= -1 and x.Sign ~= 0 and x.Sign ~= 1 then return false, "invalid-sign" end
	if typeof_(x.Mag) ~= "number" then return false, "invalid-mag-type" end
	if typeof_(x.Flags) ~= "number" or x.Flags ~= floor(x.Flags) or x.Flags < 0 then
		return false, "invalid-flags"
	end
	if x.Flags > VALID_FLAG_MASK then return false, "unknown-flags" end
	if typeof_(x.Phase) ~= "number" or isNan(x.Phase) or isInf(x.Phase) or x.Phase < 0 or x.Phase >= 1 then
		return false, "invalid-hyper-phase"
	end

	local doDeep = deep == true
	local ok, reason = coordInvariant(x.Layer, "layer", doDeep)
	if not ok then return false, reason end
	ok, reason = coordInvariant(x.Rank, "rank", doDeep)
	if not ok then return false, reason end
	ok, reason = coordInvariant(x.Count, "count", doDeep)
	if not ok then return false, reason end

	local mag = x.Mag
	if isNan(mag) then
		if x.Sign ~= 1 or x.Flags ~= 0 or x.Phase ~= 0 or #x.Layer ~= 0 or #x.Rank ~= 0 or #x.Count ~= 0 then
			return false, "noncanonical-nan"
		end
		return true, nil
	end

	if mag < 0 then return false, "negative-mag" end

	if x.Sign == 0 then
		if mag ~= 0 or x.Flags ~= 0 or x.Phase ~= 0 or #x.Layer ~= 0 or #x.Rank ~= 0 or #x.Count ~= 0 then
			return false, "noncanonical-zero"
		end
		return true, nil
	end

	if mag == 0 and #x.Layer == 0 and #x.Rank == 0 and #x.Count == 0 then
		return false, "zero-mag-with-sign"
	end

	if mag == HUGE then
		if x.Flags ~= 0 or x.Phase ~= 0 or #x.Layer ~= 0 or #x.Rank ~= 0 or #x.Count ~= 0 then
			return false, "noncanonical-infinity"
		end
		return true, nil
	end

	local rankEmpty = #x.Rank == 0
	if rankEmpty then
		if #x.Count > 0 or x.Phase ~= 0 then return false, "rank-count-phase-mismatch" end
	else
		if coordCmp(x.Rank,COORD_2) < 0 then return false,"invalid-hyper-rank" end
		if #x.Count == 0 and x.Phase == 0 then return false, "noncanonical-hyper-height-one" end
	end

	return true, nil
end

function ApexNum.assertValid(value: any, deep: boolean?): Value
	local ok, reason = ApexNum.validate(value, deep)
	if not ok then error("Invalid ApexNum: " .. tostring_(reason), 2) end
	return value :: Value
end

function ApexNum.structuralEq(a: Input, b: Input): boolean
	local x = coerce(a)
	local y = coerce(b)
	if x == y then return true end
	if x.Sign ~= y.Sign or x.Flags ~= y.Flags or x.Phase ~= y.Phase then return false end
	if x.Mag ~= y.Mag then
		if not (isNan(x.Mag) and isNan(y.Mag)) then return false end
	end
	return coordEqual(x.Layer, y.Layer)
		and coordEqual(x.Rank, y.Rank)
		and coordEqual(x.Count, y.Count)
end

function ApexNum.selfCheck(): (boolean, string?)
	local function check(condition: boolean, label: string): (boolean, string?)
		if not condition then return false, label end
		return true, nil
	end

	local ok, reason = check(ApexNum.eq(ApexNum.add(2, 3), 5), "add")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.eq(ApexNum.sub(7, 4), 3), "sub")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.eq(ApexNum.mul(6, 7), 42), "mul")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.eq(ApexNum.div(84, 2), 42), "div")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.eq(ApexNum.pow(2, 10), 1024), "pow")
	if not ok then return false, reason end
	-- Small higher-rank values must never be compressed into a non-native node.
	ok, reason = check(ApexNum.toNumber(ApexNum.pent(2, 3)) == 65536, "pent-small-native")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.toNumber(ApexNum.hex(ApexNum.new(2), ApexNum.new(2))) == 4, "hex-small-value")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.toNumber(ApexNum.arrow(3, 3, 2)) == 7625597484987, "arrow-small-native")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.toNumber(ApexNum.Fast.pent(ApexNum.new(2), ApexNum.new(3))) == 65536, "fast-pent-small")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.toNumber(ApexNum.Fast.hex(ApexNum.new(2), ApexNum.new(2))) == 4, "fast-hex-small")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.isApproximate(ApexNum.add("1e1000000", "1e1000000")), "layered-add-rounding-flag")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.toNumber(ApexNum.sum({"1e1000", 1, "-1e1000"})) == 1, "layered-sum-cancellation")
	if not ok then return false, reason end
	local fractional = ApexNum.new(1.0000000000000002, 1)
	ok, reason = check(ApexNum.toNumber(fractional) > 10, "scientific-no-integer-snapping")
	if not ok then return false, reason end
	local t05 = ApexNum.tetr(10, 0.5)
	ok, reason = check(abs(ApexNum.toNumber(t05) - math.sqrt(10)) < 1e-12, "decimal-tetr-half")
	if not ok then return false, reason end
	local t15 = ApexNum.tetr(2, 1.5)
	local expectedT15 = 2 ^ math.sqrt(2)
	ok, reason = check(abs(ApexNum.toNumber(t15) - expectedT15) < 1e-10, "decimal-tetr-recurrence")
	if not ok then return false, reason end
	local p15 = ApexNum.pent(2, 1.5)
	ok, reason = check(not ApexNum.isNaN(p15), "decimal-pentation")
	if not ok then return false, reason end
	local normalizedCtor = ApexNum.new(1097, 294)
	ok, reason = check(ApexNum.eq(normalizedCtor, ApexNum.new(1.097, 297)), "new-scientific-normalization")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.toScientific(normalizedCtor, 4) == "1.097e297", "new-scientific-output")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.toNumber(ApexNum.floor(-1.2)) == -2, "floor-negative")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.toNumber(ApexNum.ceil(-1.2)) == -1, "ceil-negative")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.toNumber(ApexNum.round(-1.5)) == -2, "round-negative")
	if not ok then return false, reason end

	-- Math4 regression checks.
	ok, reason = check(ApexNum.isNaN(ApexNum.ln(-2)), "ln-negative-domain")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.isNaN(ApexNum.log2(-2)), "log2-negative-domain")
	if not ok then return false, reason end
	ok, reason = check(not ApexNum.isPositive(ApexNum.NaN), "nan-not-positive")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.signum(ApexNum.NaN) ~= ApexNum.signum(ApexNum.NaN), "nan-signum")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.validate(ApexNum.neg(ApexNum.NaN), true), "neg-nan-canonical")
	if not ok then return false, reason end

	local roundedInf = ApexNum.round(ApexNum.POSITIVE_INFINITY)
	ok, reason = check(ApexNum.isInfinity(roundedInf) and not ApexNum.isApproximate(roundedInf), "round-infinity")
	if not ok then return false, reason end

	ok, reason = check(ApexNum.eq(ApexNum.iteratedExp(-2, 1, 10), 0.01), "iterated-exp-negative")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.eq(ApexNum.iteratedLog(ApexNum.fromScientific(1, -1000), 1, 10), -1000), "iterated-log-reciprocal")
	if not ok then return false, reason end

	ok, reason = check(ApexNum.eq(ApexNum.mod(-5, 3), 1), "floor-mod")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.eq(ApexNum.rem(-5, 3), -2), "trunc-rem")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.eq(ApexNum.gcd(84, 30), 6), "gcd")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.eq(ApexNum.lcm(21, 6), 42), "lcm")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.parity(42) == 0 and ApexNum.parity(43) == 1, "parity")
	if not ok then return false, reason end

	ok, reason = check(abs(ApexNum.toNumber(ApexNum.log1p(1e-8)) - math.log(1 + 1e-8)) < 1e-12, "log1p")
	if not ok then return false, reason end
	ok, reason = check(abs(ApexNum.toNumber(ApexNum.expm1(1e-8)) - (math.exp(1e-8) - 1)) < 1e-12, "expm1")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.eq(ApexNum.hypot(3, 4), 5), "hypot")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.isInfinity(ApexNum.harmonicMean({ApexNum.POSITIVE_INFINITY, ApexNum.POSITIVE_INFINITY})), "harmonic-infinity")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.eq(ApexNum.binomial(10, 3), 120), "binomial")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.eq(ApexNum.permutation(10, 3), 720), "permutation")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.eq(ApexNum.mean({2, 4, 6, 8}), 5), "mean")
	if not ok then return false, reason end

	ok, reason = check(ApexNum.isInfinity(ApexNum.gamma(ApexNum.POSITIVE_INFINITY)), "gamma-positive-infinity")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.isInfinity(ApexNum.logGamma(ApexNum.POSITIVE_INFINITY)), "loggamma-positive-infinity")
	if not ok then return false, reason end

	local tiny = 5e-324
	if tiny > 0 then
		ok, reason = check(ApexNum.toNumber(ApexNum.fromNumber(tiny)) > 0, "subnormal-roundtrip")
		if not ok then return false, reason end
	end
	ok, reason = check(ApexNum.isNaN(ApexNum.root(16, HUGE)), "root-infinite-degree")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.eq(ApexNum.mod(ApexNum.fromScientific(1, 1000), 2), 0), "symbolic-mod-two")
	if not ok then return false, reason end

	local hugeBase = ApexNum.fromScientific(1, 3000)
	local hugeBaseHyper = ApexNum.arrow(hugeBase, 2, 100)
	ok, reason = check(hasHyperTrusted(hugeBaseHyper) and #hugeBaseHyper.Layer > 0, "hyper-base-layer-preserved")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.parity(hugeBaseHyper) == 0, "layered-hyper-base-parity")
	if not ok then return false, reason end

	local recursiveRank = ApexNum.fromRecursiveLayer({10, 1000, 2}, 10)
	ok, reason = check(ApexNum.eq(ApexNum.arrow(10, recursiveRank, 0), 1), "recursive-rank-height-zero")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.eq(ApexNum.arrow(10, recursiveRank, 1), 10), "recursive-rank-height-one")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.isInfinity(ApexNum.arrow(ApexNum.POSITIVE_INFINITY, 2, 2)), "hyper-infinite-base")
	if not ok then return false, reason end
	local nonIntegerRank = ApexNum.fromRecursiveLayer({10, 1000, 2}, 1.5)
	ok, reason = check(ApexNum.isNaN(ApexNum.arrow(10, nonIntegerRank, 2)), "symbolic-rank-integer-domain")
	if not ok then return false, reason end

	local recursive = ApexNum.fromRecursiveLayer({10, MAX_SAFE_INTEGER, 1}, 10)
	local valid, validationReason = ApexNum.validate(recursive, true)
	if not valid then return false, "recursive-" .. tostring_(validationReason) end

	local text = ApexNum.toString(recursive)
	local parsed = ApexNum.fromString(text)
	ok, reason = check(ApexNum.structuralEq(recursive, parsed), "string-roundtrip")
	if not ok then return false, reason end

	local score, payload = ApexNum.lbencode(recursive)
	ok, reason = check(ApexNum.lbvalidateScore(score), "lb-score")
	if not ok then return false, reason end
	local decoded = ApexNum.lbdecode(score, payload)
	ok, reason = check(ApexNum.structuralEq(recursive, decoded), "lb-roundtrip")
	if not ok then return false, reason end

	-- SpeedCore2 regression checks: optimized wrappers must remain structurally
	-- equivalent to the generic hierarchy path.
	ok, reason = check(ApexNum.structuralEq(ApexNum.tetr(10, 10), ApexNum.arrow(10, 2, 10)), "speedcore2-tetr-wrapper")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.structuralEq(ApexNum.pent(10, 2.5), ApexNum.arrow(10, 3, 2.5)), "speedcore2-pent-wrapper")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.structuralEq(ApexNum.hex(10, 2.5), ApexNum.arrow(10, 4, 2.5)), "speedcore2-hex-wrapper")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.structuralEq(ApexNum.pow10(1000), ApexNum.pow10(fromNumber(1000))), "speedcore2-pow10-kernel")
	if not ok then return false, reason end
	local nested = ApexNum.pentNested(10, ApexNum.pentNested(10, 3))
	ok, reason = check(ApexNum.format(nested) == "PP3", "speedcore2-nested-format")
	if not ok then return false, reason end

	local ha, hb = ApexNum.fromScientific(2.345, 1000), ApexNum.fromScientific(7.89, 999)
	local aa = {ha, ApexNum.neg(ha)}
	local bb = {hb, ApexNum.neg(hb)}
	for i = 1, 2 do
		for j = 1, 2 do
			local x, y = aa[i], bb[j]
			local quotient, remainder = ApexNum.divmod(x, y)
			local want = if i == j then 2 else -3
			local ratio = ApexNum.toNumber(ApexNum.div(remainder, y))
			local expected = if i == j then 23.45 / 7.89 - 2 else 3 - 23.45 / 7.89
			ok, reason = check(ApexNum.toNumber(quotient) == want and ApexNum.isApproximate(remainder) and abs(ratio - expected) < 1e-9, "log-divmod-sign")
			if not ok then return false, reason end
			ok, reason = check(ApexNum.structuralEq(remainder, ApexNum.mod(x, y)), "log-mod-consistency")
			if not ok then return false, reason end
			local truncRem = ApexNum.rem(x, y)
			ok, reason = check(ApexNum.isApproximate(truncRem) and truncRem.Sign == x.Sign and abs(ApexNum.toNumber(ApexNum.div(ApexNum.abs(truncRem), hb)) - (23.45 / 7.89 - 2)) < 1e-9, "log-rem-sign")
			if not ok then return false, reason end
		end
	end
	ok, reason = check(ApexNum.isNaN(ApexNum.fract(ha)) and ApexNum.isZero(ApexNum.fract(ApexNum.fromScientific(1, 1000))), "fract-retained-precision")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.formatNested(ha, 0, 4, 32) == ApexNum.formatStandard(ha, 4, 32), "nested-ordinary-fallback")
	if not ok then return false, reason end
	ok, reason = check(ApexNum.formatNested(ApexNum.pentNested(10, ApexNum.pent(10, 3)), 0, 4, 32) ~= "NaN", "nested-node-format")
	if not ok then return false, reason end
	local near = ApexNum.fromScientific(2, 1000)
	local divisor = ApexNum.fromScientific(1, 1000)
	ok, reason = check(ApexNum.isNaN(ApexNum.mod(near, divisor)), "log-mod-ambiguous-boundary")
	if not ok then return false, reason end
	return true, nil
end

function ApexNum.performanceInfo(): {[string]: any}
	return {
		Version = ApexNum.VERSION,
		PerformanceVersion = ApexNum.PERFORMANCE_VERSION,
		ValidationVersion = ApexNum.VALIDATION_VERSION,
		BenchmarkDetailed = true,
		CopyOnWriteCoordinates = true,
		FrozenCoordinates = true,
		SharedEmptyCoordinate = true,
		CachedSmallCoordinates = 4096,
		PreloadedSmallCoordinates = 256,
		CanonicalScientificConstructor = true,
		CompiledFormatters = true,
		BatchOperations = true,
		MathCorrectnessVersion = ApexNum.MATH_CORRECTNESS_VERSION,
		AuthenticatedValues = true,
		FastCanonicalAP2Parse = true,
		ContinuousHyper = true,
		DecimalTetration = true,
		DecimalPentation = true,
		DecimalHexation = true,
		HyperPhaseStorage = true,
		NestedHyper = true,
		RecursiveHyperHeight = true,
		NestedHyperDepthLimit = 64,
		PreservesHyperBaseLayer = true,
		TrustedMulDivKernels = true,
		TrustedPowKernel = true,
		DispatchFreePow10Native = true,
		DispatchFreeLogExpKernels = true,
		CachedMathConstants = true,
		FixedRankNativeCompression = true,
		SubnormalRoundTrip = true,
		HyperCountFastPath = true,
		StableNearZeroMath = true,
		CanonicalSpecialValues = true,
		HyperBaseCaseCorrections = true,
		CloneComplexity = "O(1)",
		SharedCoordinateCompareBestCase = "O(1)",
		CoordinateCompareWorstCase = "O(limbs)",
		RecursiveConstructor = "single-pass validate/canonicalize/freeze",
		DirectLayerShift = "O(1)",
		LBDecode = "dual checksum + single parse + score verification pass",
		BufferFree = true, -- standard representation
		CompactBuffers = true,
		ExactLinearParsing = true,
		ExactKaratsuba = true,
		ExactNormalizedDivision = true,
		ExactRationals = true,
	}
end

function ApexNum.rangeInfo(): {[string]: any}
	return {
		Version = ApexNum.VERSION,
		Representation = ApexNum.REPRESENTATION,
		FixedCoordinateCeiling = false,
		ActiveCoordinateLimbLimit = activeCoordLimbLimit,
		DefaultCoordinateLimbLimit = DEFAULT_COORD_LIMB_LIMIT,
		UnlimitedWhenLimitIsNil = true,
		RecommendedLimit = DEFAULT_COORD_LIMB_LIMIT,
		CoordinateCloneCost = "O(1) copy-on-write",
		CoordinateCompareCost = "O(limbs) worst-case / O(1) shared-reference best-case",
	}
end

function ApexNum.theoreticalForm(limbs: number?): string
	local n = sanitizeIntegerOption(limbs, activeCoordLimbLimit or DEFAULT_COORD_LIMB_LIMIT, 1, 1000000000)
	return "C_recursive[" .. tostring_(max(1, n)) .. " limbs] independently usable for layer/rank/count"
end

function ApexNum.benchmark(iterationsValue: number?): {[string]: number}
	local iterations = sanitizeIntegerOption(iterationsValue, 100000, 1, 1000000)
	local a = fromNumber(123456.75)
	local b = fromNumber(9876.5)
	local huge = ApexNum.fromRecursiveLayer({10, MAX_SAFE_INTEGER, 1}, 10)
	local structural = ApexNum.toString(huge)
	local score, payload = ApexNum.lbencode(huge)
	local out: {[string]: number} = {Iterations = iterations}
	local sink: any = nil

	local function bench(name: string, count: number, fn: () -> any)
		local warm = min(count, 5000)
		for _ = 1, warm do sink = fn() end
		local t = os.clock()
		for _ = 1, count do sink = fn() end
		out[name] = os.clock() - t
	end

	bench("FromNumber", iterations, function() return fromNumber(123456.75) end)
	bench("Clone", iterations, function() return cloneValue(huge) end)
	bench("AddNative", iterations, function() return ApexNum.add(a, b) end)
	bench("SubNative", iterations, function() return ApexNum.sub(a, b) end)
	bench("MulNative", iterations, function() return ApexNum.mul(a, b) end)
	bench("DivNative", iterations, function() return ApexNum.div(a, b) end)
	bench("CompareNative", iterations, function() return ApexNum.cmp(a, b) end)
	bench("CompareRecursive", iterations, function() return ApexNum.cmp(huge, huge) end)
	bench("FormatNative", iterations, function() return ApexNum.format(a) end)

	local parseIterations = min(iterations, 100000)
	bench("ParseStructural", parseIterations, function() return ApexNum.fromString(structural) end)
	bench("ToStringStructural", parseIterations, function() return ApexNum.toString(huge) end)
	bench("LBScore", parseIterations, function() return ApexNum.lbscore(huge) end)
	bench("LBDecode", min(parseIterations, 10000), function() return ApexNum.lbdecode(score, payload) end)

	if sink == nil then out.Sink = 0 end
	return out
end

function ApexNum.benchmarkDetailed(iterationsValue: number?, samplesValue: number?): {[string]: any}
	local iterations = sanitizeIntegerOption(iterationsValue, 100000, 100, 1000000)
	local sampleCount = sanitizeIntegerOption(samplesValue, 5, 3, 9)
	if sampleCount % 2 == 0 then sampleCount += 1 end

	local a = fromNumber(123456.75)
	local b = fromNumber(9876.5)
	local huge = ApexNum.fromRecursiveLayer({10, MAX_SAFE_INTEGER, 1}, 10)
	local structural = ApexNum.toString(huge)
	local score, payload = ApexNum.lbencode(huge)
	local sink: any = nil
	local results: {[string]: any} = {}

	local function measure(name: string, count: number, fn: () -> any)
		local warm = min(count, 5000)
		for _ = 1, warm do sink = fn() end

		local samples: {number} = tcreate(sampleCount)
		for sample = 1, sampleCount do
			local t = os.clock()
			for _ = 1, count do sink = fn() end
			samples[sample] = (os.clock() - t) * 1e9 / count
		end
		table.sort(samples)

		local median = samples[ceil(sampleCount / 2)]
		results[name] = {
			Iterations = count,
			Samples = sampleCount,
			MedianNs = median,
			MinNs = samples[1],
			MaxNs = samples[sampleCount],
			OpsPerSecond = if median > 0 then 1e9 / median else HUGE,
		}
	end

	measure("FromNumber", iterations, function() return fromNumber(123456.75) end)
	measure("CloneRecursive", iterations, function() return cloneValue(huge) end)
	measure("CmpNative", iterations, function() return ApexNum.cmp(a, b) end)
	measure("CmpRecursiveSelf", iterations, function() return ApexNum.cmp(huge, huge) end)
	measure("AddNative", iterations, function() return ApexNum.add(a, b) end)
	measure("SubNative", iterations, function() return ApexNum.sub(a, b) end)
	measure("MulNative", iterations, function() return ApexNum.mul(a, b) end)
	measure("DivNative", iterations, function() return ApexNum.div(a, b) end)
	measure("PowNative", iterations, function() return ApexNum.pow(2, 20) end)
	measure("FormatNative", iterations, function() return ApexNum.format(a) end)

	local parseIterations = min(iterations, 100000)
	measure("ToStringRecursive", parseIterations, function() return ApexNum.toString(huge) end)
	measure("ParseRecursive", parseIterations, function() return ApexNum.fromString(structural) end)
	measure("LBScore", parseIterations, function() return ApexNum.lbscore(huge) end)
	measure("LBEncode", min(parseIterations, 25000), function() return ApexNum.lbencode(huge) end)
	measure("LBDecode", min(parseIterations, 10000), function() return ApexNum.lbdecode(score, payload) end)

	return {
		Version = ApexNum.VERSION,
		Iterations = iterations,
		Samples = sampleCount,
		Results = results,
		SinkUsed = sink ~= nil,
	}
end

local function assignInto(target: Value, out: Value): Value
	if not isApexValue(target) then error("ApexNum mutation target is not an ApexNum table value", 3) end
	if tisfrozen(target) then error("ApexNum mutation target is frozen", 3) end
	target.Sign = out.Sign
	target.Mag = out.Mag
	target.Flags = out.Flags
	target.Layer = out.Layer
	target.Rank = out.Rank
	target.Count = out.Count
	target.Phase = out.Phase
	return target
end

do
	local function writeNative(target: Value, value: number, preserveApprox: boolean): Value
		local approx = if preserveApprox then FLAG_APPROXIMATE else 0
		if math.abs(value) >= 1 and math.abs(value) < EXP_LIMIT then
			target.Sign = if value < 0 then -1 else 1
			target.Mag = math.abs(value)
			target.Flags = approx
			target.Layer, target.Rank, target.Count, target.Phase = EMPTY_COORD, EMPTY_COORD, EMPTY_COORD, 0
			return target
		end
		if isNan(value) then
			target.Sign = 1
			target.Mag = 0 / 0
			target.Flags = 0
			target.Layer = EMPTY_COORD
		elseif value == 0 then
			target.Sign = 0
			target.Mag = 0
			target.Flags = 0
			target.Layer = EMPTY_COORD
		elseif value == HUGE or value == -HUGE then
			target.Sign = if value < 0 then -1 else 1
			target.Mag = HUGE
			target.Flags = 0
			target.Layer = EMPTY_COORD
		else
			local sign = if value < 0 then -1 else 1
			local mag = abs(value)
			local flags = approx
			local layer = EMPTY_COORD
			if mag < 1 then
				local inv = 1 / mag
				flags = bor(flags, FLAG_RECIPROCAL)
				if inv == HUGE then
					mag = -log10(mag)
					flags = bor(flags, FLAG_APPROXIMATE)
					layer = COORD_1
				elseif inv >= EXP_LIMIT and not (inv <= MAX_SAFE_INTEGER and inv == floor(inv)) then
					local lm = log10(inv)
					flags = bor(flags, compressionApproxFlag(inv, lm))
					mag = lm
					layer = COORD_1
				else
					mag = inv
				end
			elseif mag >= EXP_LIMIT and not (mag <= MAX_SAFE_INTEGER and mag == floor(mag)) then
				local original = mag
				mag = log10(mag)
				flags = bor(flags, compressionApproxFlag(original, mag))
				layer = COORD_1
			end
			target.Sign = sign
			target.Mag = mag
			target.Flags = flags
			target.Layer = layer
		end
		target.Rank = EMPTY_COORD
		target.Count = EMPTY_COORD
		target.Phase = 0
		return target
	end

	local function mutable(target: Value): boolean
		return type(target) == "table" and target.__ApexNum == true and target.__ApexToken == VALUE_TOKEN and not tisfrozen(target)
	end

	local function directNative(target: Value): number?
		local mag = target.Mag
		if isNan(mag) or mag == HUGE or #target.Layer ~= 0 or #target.Rank ~= 0 then return nil end
		if target.Sign == 0 then return 0 end
		local n = if band(target.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / mag else mag
		return target.Sign * n
	end

	local function operand(v: Input): number?
		local kind = type(v)
		if kind == "number" then return v :: number end
		if kind == "table" and (v :: any).__ApexToken == VALUE_TOKEN then
			local x = v :: Value
			if x.Flags == 0 and #x.Layer == 0 and #x.Rank == 0 then return x.Sign * x.Mag end
			if not isApproximateTrusted(x) then return directNative(x) end
		end
		return nil
	end

	-- Squaring is exact for integer products up to the safe-integer limit.
	-- Outside this range keep the pow kernel's single rounding and logarithmic promotion.
	function ApexNum.powInt(base: Input, exponent: number): Value
		if type(exponent) ~= "number" or math.abs(exponent) > MAX_SAFE_INTEGER or exponent ~= math.floor(exponent) then return makeNaN() end
		if exponent == 0 then return makeOne() end
		local value = operand(base)
		if value and math.abs(value) >= 1 and math.abs(value) <= MAX_SAFE_INTEGER and value == math.floor(value) then
			local factor, result, remaining = value, 1, math.abs(exponent)
			while remaining > 0 do
				if remaining % 2 == 1 then
					result *= factor
					if math.abs(result) > MAX_SAFE_INTEGER then break end
				end
				remaining = math.floor(remaining/2)
				if remaining == 0 then return fromNumber(if exponent < 0 then 1/result else result) end
				factor *= factor
				if math.abs(factor) > MAX_SAFE_INTEGER then break end
			end
		end
		return ApexNum.pow(base,exponent)
	end

	-- One result allocation on the ordinary path. Luau still rounds the two operations separately.
	local function combine(a: Input,b: Input,c: Input): number?
		local x,y,z = operand(a),operand(b),operand(c)
		if x and y and z and math.abs(z) < EXP_LIMIT then
			local product = x*y
			if math.abs(product) >= 1 and math.abs(product) < EXP_LIMIT then return product+z end
		end
		return nil
	end
	function ApexNum.mulAdd(a: Input,b: Input,c: Input): Value
		local n = combine(a,b,c)
		if n then return fromNumber(n) end
		return ApexNum.add(ApexNum.mul(a,b),c)
	end
	function ApexNum.mulAddInto(out: Value,a: Input,b: Input,c: Input): Value
		local n = combine(a,b,c)
		if n and mutable(out) then return writeNative(out,n,false) end
		return assignInto(out,ApexNum.mulAdd(a,b,c))
	end

	-- For short, dense numeric batches keep a bounded alias set, empty between calls.
	local slots: {[any]: boolean} = {}
	local function refill(out: {Value},values: {Input},scalar: number,multiply: boolean,size: number): boolean
		for i=1,size do
			local target,item = out[i],values[i]
			if type(item) ~= "number" or type(target) ~= "table" or getmetatable(target) ~= nil or target.__ApexToken ~= VALUE_TOKEN or target.__ApexNum ~= true or table.isfrozen(target) or slots[target] then
				table.clear(slots)
				return false
			end
			slots[target] = true
		end
		table.clear(slots)
		for i=1,size do
			local target,item = out[i],values[i] :: number
			local n = if multiply then item*scalar else item+scalar
			if math.abs(n) >= 1 and math.abs(n) < EXP_LIMIT then
				target.Mag = math.abs(n)
				target.Sign = if n < 0 then -1 else 1
				target.Flags,target.Phase = 0,0
				target.Layer,target.Rank,target.Count = EMPTY_COORD,EMPTY_COORD,EMPTY_COORD
			elseif multiply then
				ApexNum.mulInto(target,item,scalar)
			else
				ApexNum.addInto(target,item,scalar)
			end
		end
		return true
	end

	-- Never overwrite a live input or reuse the same result table in two slots.
	local function batchInto(out: {Value},values: {Input},rhs: Input,multiply: boolean): {Value}
		if type(out) ~= "table" or tisfrozen(out) or type(values) ~= "table" then error("Expected a writable output array and an input array",3) end
		local size,previous = #values,#out
		if previous == size and size <= 1024 and type(rhs) == "number" and getmetatable(out) == nil and getmetatable(values) == nil and refill(out,values,rhs,multiply,size) then return out end
		local used = {}
		if type(rhs) == "table" then used[rhs] = true end
		for i=1,size do
			local item = values[i]
			if type(item) == "table" then used[item] = true end
		end
		local scalar = if type(rhs) == "number" then rhs else nil
		local boxed = if not scalar then coerce(rhs) else nil
		for i=1,size do
			local target,item = out[i],values[i]
			local reuse = target and not used[target] and mutable(target)
			if reuse then used[target] = true end
			if scalar then
				if reuse and type(item) == "number" then
					local n = if multiply then item*scalar else item+scalar
					if math.abs(n) >= 1 and math.abs(n) < EXP_LIMIT then
						writeNative(target,n,false)
						continue
					end
				end
				if reuse then
					if multiply then ApexNum.mulInto(target,item,scalar) else ApexNum.addInto(target,item,scalar) end
				else
					out[i] = if multiply then ApexNum.mul(item,scalar) else ApexNum.add(item,scalar)
				end
			else
				local x = coerce(item)
				local result = if multiply then mulTrusted(x,boxed :: Value) else addTrusted(x,boxed :: Value,false)
				out[i] = if reuse then assignInto(target,result) else result
			end
		end
		for i=size+1,previous do out[i] = nil :: any end
		return out
	end
	function ApexNum.batchAddInto(out: {Value},values: {Input},rhs: Input): {Value} return batchInto(out,values,rhs,false) end
	function ApexNum.batchMulInto(out: {Value},values: {Input},rhs: Input): {Value} return batchInto(out,values,rhs,true) end

	function ApexNum.fromStringInto(target: Value, text: string): Value
		if text == textCache.decimal and text ~= "" then return ApexNum.fromNumberInto(target,textCache.number) end
		if textCache.last == text and textCache.value and textCache.limit == activeCoordLimbLimit then return assignInto(target,textCache.value) end
		if type(text) == "string" and sbyte(text,1) ~= 65 then
			if #text >= 5 and #text <= 96 and text ~= textCache.last then
				local e = string.find(text,"e",1,true)
				if e and #text-e >= 3 then
					local x = textCache.scientific(text,e)
					if x then return assignInto(target,x) end
				end
			end
			local n = tonumber(text)
			if n and math.abs(n) >= 1e-15 and math.abs(n) <= MAX_SAFE_INTEGER then
				if #text <= 96 then textCache.decimal,textCache.number = text,n end
				return ApexNum.fromNumberInto(target,n)
			end
		end
		return assignInto(target, textCache.read(text, true))
	end

	function ApexNum.fromNumberInto(target: Value, n: number): Value
		if not mutable(target) then return assignInto(target, fromNumber(n)) end
		return writeNative(target, n, false)
	end

	function ApexNum.addInto(target: Value, a: Input, b: Input): Value
		if mutable(target) then
			local x, y = operand(a), operand(b)
			if x ~= nil and y ~= nil and abs(x) < HUGE and abs(y) < HUGE then
				local result = x + y
				if abs(result) < HUGE then return writeNative(target, result, false) end
			end
		end
		return assignInto(target, ApexNum.add(a, b))
	end

	function ApexNum.subInto(target: Value, a: Input, b: Input): Value
		if mutable(target) then
			local x, y = operand(a), operand(b)
			if x ~= nil and y ~= nil and abs(x) < HUGE and abs(y) < HUGE then
				local result = x - y
				if abs(result) < HUGE then return writeNative(target, result, false) end
			end
		end
		return assignInto(target, ApexNum.sub(a, b))
	end

	function ApexNum.mulInto(target: Value, a: Input, b: Input): Value
		if mutable(target) then
			local x, y = operand(a), operand(b)
			if x ~= nil and y ~= nil and abs(x) < HUGE and abs(y) < HUGE then
				local result = x * y
				if abs(result) < HUGE and (abs(result) >= MIN_NORMAL or x == 0 or y == 0) then return writeNative(target, result, false) end
			end
		end
		return assignInto(target, ApexNum.mul(a, b))
	end

	function ApexNum.divInto(target: Value, a: Input, b: Input): Value
		if mutable(target) then
			local x, y = operand(a), operand(b)
			if x ~= nil and y ~= nil and abs(x) < HUGE and abs(y) < HUGE then
				local result = x / y
				if abs(result) < HUGE and (abs(result) >= MIN_NORMAL or x == 0 or y == 0) then return writeNative(target, result, false) end
			end
		end
		return assignInto(target, ApexNum.div(a, b))
	end

	function ApexNum.set(target: Value, value: Input): Value return assignInto(target, coerce(value)) end

	function ApexNum.addeq(target: Value, value: Input): Value
		if not mutable(target) then return assignInto(target, ApexNum.add(target, value)) end
		if typeof_(value) == "number" then
			local n = value :: number
			local current = directNative(target)
			if current ~= nil and not isNan(n) and not isInf(n) then
				local sum = current + n
				if not isNan(sum) and not isInf(sum) then return writeNative(target, sum, isApproximateTrusted(target)) end
			end
		end
		if isApexValue(value) then return ApexNum.addInto(target, target, value) end
		return assignInto(target, ApexNum.add(target, value))
	end

	function ApexNum.subeq(target: Value, value: Input): Value
		if not mutable(target) then return assignInto(target, ApexNum.sub(target, value)) end
		if typeof_(value) == "number" then
			local n = value :: number
			local current = directNative(target)
			if current ~= nil and not isNan(n) and not isInf(n) then
				local diff = current - n
				if not isNan(diff) and not isInf(diff) then return writeNative(target, diff, isApproximateTrusted(target)) end
			end
		end
		if isApexValue(value) then return ApexNum.subInto(target, target, value) end
		return assignInto(target, ApexNum.sub(target, value))
	end

	function ApexNum.muleq(target: Value, value: Input): Value
		if not mutable(target) then return assignInto(target, ApexNum.mul(target, value)) end
		if typeof_(value) == "number" then
			local n = value :: number
			local current = directNative(target)
			if current ~= nil and not isNan(n) and not isInf(n) then
				local product = current * n
				if abs(product) < HUGE and (abs(product) >= MIN_NORMAL or current == 0 or n == 0) then return writeNative(target, product, isApproximateTrusted(target)) end
			end
		end
		if isApexValue(value) then return ApexNum.mulInto(target, target, value) end
		return assignInto(target, ApexNum.mul(target, value))
	end

	function ApexNum.diveq(target: Value, value: Input): Value
		if not mutable(target) then return assignInto(target, ApexNum.div(target, value)) end
		if typeof_(value) == "number" then
			local n = value :: number
			local current = directNative(target)
			if current ~= nil and not isNan(n) and not isInf(n) and n ~= 0 then
				local quotient = current / n
				if abs(quotient) < HUGE and (abs(quotient) >= MIN_NORMAL or current == 0) then return writeNative(target, quotient, isApproximateTrusted(target)) end
			end
		end
		if isApexValue(value) then return ApexNum.divInto(target, target, value) end
		return assignInto(target, ApexNum.div(target, value))
	end

	function ApexNum.poweq(target: Value, value: Input): Value
		if not mutable(target) then return assignInto(target, ApexNum.pow(target, value)) end
		if typeof_(value) == "number" then
			local p = value :: number
			if p == 3 or p == -1 or p == 1 or p == 0 or isApproximateTrusted(target) then
				return assignInto(target,powNativeExponentTrusted(target,p))
			end
			local current = directNative(target)
			if current ~= nil and not isNan(p) and not isInf(p) and (current >= 0 or p == floor(p)) then
				local result = current ^ p
				if abs(result) < HUGE and (abs(result) >= MIN_NORMAL or current == 0) then return writeNative(target, result, isApproximateTrusted(target)) end
			end
		end
		return assignInto(target, ApexNum.pow(target, value))
	end

	function ApexNum.modeq(target: Value, value: Input): Value return assignInto(target, ApexNum.mod(target, value)) end
	function ApexNum.remeq(target: Value, value: Input): Value return assignInto(target, ApexNum.rem(target, value)) end
	function ApexNum.mineq(target: Value, value: Input): Value return assignInto(target, ApexNum.min(target, value)) end
	function ApexNum.maxeq(target: Value, value: Input): Value return assignInto(target, ApexNum.max(target, value)) end

	-- Allocation-free trusted mutable hot-loop operations for direct/native values.
	ApexNum.Fast.addNumberEq = function(target: Value, n: number): Value
		local current = directNative(target)
		if current ~= nil and not isNan(n) and not isInf(n) then
			local sum = current + n
			if not isNan(sum) and not isInf(sum) then return writeNative(target, sum, isApproximateTrusted(target)) end
		end
		return assignInto(target, ApexNum.Fast.addNumber(target, n))
	end
	ApexNum.Fast.subNumberEq = function(target: Value, n: number): Value
		local current = directNative(target)
		if current ~= nil and not isNan(n) and not isInf(n) then
			local diff = current - n
			if not isNan(diff) and not isInf(diff) then return writeNative(target, diff, isApproximateTrusted(target)) end
		end
		return assignInto(target, ApexNum.Fast.subNumber(target, n))
	end
	ApexNum.Fast.mulNumberEq = function(target: Value, n: number): Value
		local current = directNative(target)
		if current ~= nil and not isNan(n) and not isInf(n) then
			local product = current * n
			if abs(product) < HUGE and (abs(product) >= MIN_NORMAL or current == 0 or n == 0) then return writeNative(target, product, isApproximateTrusted(target)) end
		end
		return assignInto(target, ApexNum.Fast.mulNumber(target, n))
	end
	ApexNum.Fast.divNumberEq = function(target: Value, n: number): Value
		local current = directNative(target)
		if current ~= nil and not isNan(n) and not isInf(n) and n ~= 0 then
			local quotient = current / n
			if abs(quotient) < HUGE and (abs(quotient) >= MIN_NORMAL or current == 0) then return writeNative(target, quotient, isApproximateTrusted(target)) end
		end
		return assignInto(target, ApexNum.Fast.divNumber(target, n))
	end
	ApexNum.Fast.powNumberEq = function(target: Value, p: number): Value
		if p == 3 or p == -1 or p == 1 or p == 0 or isApproximateTrusted(target) then
			return assignInto(target,powNativeExponentTrusted(target,p))
		end
		local current = directNative(target)
		if current ~= nil and not isNan(p) and not isInf(p) and (current >= 0 or p == floor(p)) then
			local result = current ^ p
			if abs(result) < HUGE and (abs(result) >= MIN_NORMAL or current == 0) then return writeNative(target, result, isApproximateTrusted(target)) end
		end
		return assignInto(target, ApexNum.Fast.powNumber(target, p))
	end
end


function ApexNum.getReleaseInfo(): {[string]: any}
	return {
		Version = ApexNum.VERSION,
		ApiVersion = ApexNum.API_VERSION,
		StorageVersion = ApexNum.STORAGE_VERSION,
		MathVersion = ApexNum.MATH_VERSION,
		HierarchyVersion = ApexNum.HIERARCHY_VERSION,
		StringVersion = ApexNum.STRING_VERSION,
		FormatVersion = ApexNum.FORMAT_VERSION,
		LBVersion = ApexNum.LB_VERSION,
		Representation = ApexNum.REPRESENTATION,
		UsesTableValues = true,
		UsesBuffers = false,
		CompactBuffers = true,
		ExactArithmeticVersion = 3,
		RationalArithmetic = true,
		CopyOnWriteCoordinates = true,
		FrozenCoordinates = true,
		ActiveCoordinateLimbLimit = activeCoordLimbLimit,
		DefaultCoordinateLimbLimit = DEFAULT_COORD_LIMB_LIMIT,
		LBScoreLimit = ApexNum.LB_SCORE_LIMIT,
		LBExactPayload = true,
		CanonicalScientificConstructor = true,
		TwoArgumentNew = true,
		CompiledFormatters = true,
		ProductionMath = true,
		MathCorrectness = true,
		MathCorrectnessVersion = ApexNum.MATH_CORRECTNESS_VERSION,
		AuthenticatedValues = true,
		FastCanonicalAP2Parse = true,
		PreservesHyperBaseLayer = true,
		TrustedMulDivKernels = true,
		SubnormalRoundTrip = true,
		HyperCountFastPath = true,
		StableNearZeroMath = true,
		ContinuousHyper = true,
		DecimalTetration = true,
		DecimalPentation = true,
		DecimalHexation = true,
		DecimalArbitraryArrowHeight = true,
		HyperPhaseStorage = true,
		ContinuousMode = ApexNum.CONTINUOUS_HYPER_MODE,
		AP2Only = true,
		LB2 = true,
		BatchOperations = true,
		TurboCore = true,
		DirectPlainValueKernels = true,
		AllocationFreeNativeMutation = true,
		FastMutableNumberOps = true,
		ReleaseId = ApexNum.RELEASE_ID,
	}
end

local function freezeConstant(x: Value): Value
	return tfreeze(x) :: any
end

ApexNum.ZERO = freezeConstant(makeZero())
ApexNum.ONE = freezeConstant(fromNumber(1))
ApexNum.TEN = freezeConstant(fromNumber(10))
ApexNum.NaN = freezeConstant(makeNaN())
ApexNum.POSITIVE_INFINITY = freezeConstant(makeInfinity(1))
ApexNum.NEGATIVE_INFINITY = freezeConstant(makeInfinity(-1))


-- Exact finite decimals, isolated from the existing layered AP2 representation.
do
	local function installExact()
	local Exact = {}
	type DecimalInput = string | number
	type Digits = {number}
	local BASE, WIDTH, LIMIT, WORK = 10000000, 7, 10000, 2000000
	Exact.VERSION = 3
	Exact.KARATSUBA_THRESHOLD = 48
	Exact.MAX_DIGITS = LIMIT
	Exact.MAX_LIMB_PRODUCTS = WORK
	local function strip(s: string): string
		local i = string.find(s, "[1-9]")
		return if i then string.sub(s, i) else "0"
	end
	local function guard(n: number)
		assert(n <= LIMIT, "Exact digit limit exceeded")
	end
	-- A single byte scan avoids the quadratic suffix-pattern search on long
	-- zero runs. Canonicalization only examines trailing zeros for decimals.
	local function trimScale(digits: string, scale: number): (string, number)
		if scale <= 0 then return digits, scale end
		local last = #digits
		local stop = math.max(0, last - scale)
		while last > stop and string.byte(digits, last) == 48 do last -= 1 end
		if last == #digits then return digits, scale end
		return string.sub(digits, 1, last), scale - (#digits - last)
	end
	local function parse(value: DecimalInput): (number, string, number)
		if type(value) == "number" then
			assert(value == value and math.abs(value) <= 9007199254740991 and value == math.floor(value), "Exact numbers must be safe integers; use decimal strings")
			if value == 0 then return 0, "0", 0 end
			return if value < 0 then -1 else 1, string.format("%.0f", math.abs(value)), 0
		end
		assert(type(value) == "string", "Expected decimal string or safe integer")
		local text = value
		local n = #text
		assert(n > 0 and n <= LIMIT + 32, "Invalid exact input length")
		local sign, first = 1, 1
		local lead = string.byte(text, 1)
		if lead == 45 then sign, first = -1, 2 elseif lead == 43 then first = 2 end
		-- Integer-only input can be validated by a linear native pattern scan.
		-- No tonumber conversion of the complete coefficient.
		if first <= n and not string.find(text, "[^0-9]", first) then
			guard(n - first + 1)
			local nonzero = string.find(text, "[1-9]", first)
			if not nonzero then return 0, "0", 0 end
			return sign, if nonzero == 1 then text else string.sub(text, nonzero), 0
		end
		local point, expPos, digitCount, firstNonzero = 0, n + 1, 0, 0
		for i = first, n do
			local c = string.byte(text, i)
			if c >= 48 and c <= 57 then
				digitCount += 1
				if c ~= 48 and firstNonzero == 0 then firstNonzero = i end
			elseif c == 46 and point == 0 then point = i
			elseif c == 69 or c == 101 then expPos = i; break
			else error("Invalid exact decimal", 2) end
		end
		assert(digitCount > 0, "Invalid exact decimal")
		guard(digitCount)
		local exponent = 0
		if expPos <= n then
			local pos, polarity = expPos + 1, 1
			local c = string.byte(text, pos)
			if c == 45 then polarity, pos = -1, pos + 1 elseif c == 43 then pos += 1 end
			assert(pos <= n, "Invalid exact exponent")
			for i = pos, n do
				local b = string.byte(text, i)
				assert(b >= 48 and b <= 57, "Invalid exact exponent")
				exponent = exponent * 10 + b - 48
				assert(exponent <= LIMIT, "Exact exponent limit exceeded")
			end
			exponent *= polarity
		end
		if firstNonzero == 0 then return 0, "0", 0 end
		local scale = (if point > 0 then expPos - point - 1 else 0) - exponent
		local digits
		if point > firstNonzero then
			digits = string.sub(text, firstNonzero, point - 1) .. string.sub(text, point + 1, expPos - 1)
		else
			digits = string.sub(text, firstNonzero, expPos - 1)
		end
		if scale < 0 then
			guard(#digits - scale)
			digits ..= string.rep("0", -scale)
			scale = 0
		end
		digits, scale = trimScale(digits, scale)
		guard(math.max(#digits, scale + 1))
		return sign, digits, scale
	end
	local function render(sign: number, digits: string, scale: number): string
		digits = strip(digits)
		if digits == "0" then return "0" end
		digits, scale = trimScale(digits, scale)
		guard(math.max(#digits, scale + 1))
		if scale > 0 then
			local point = #digits - scale
			if point <= 0 then digits = "0." .. string.rep("0", -point) .. digits
			else digits = string.sub(digits, 1, point) .. "." .. string.sub(digits, point + 1) end
		end
		return if sign < 0 then "-" .. digits else digits
	end
	local function limbs(digits: string): Digits
		local out = table.create(math.ceil(#digits / WIDTH))
		for i = #digits, 1, -WIDTH do out[#out + 1] = tonumber(string.sub(digits, math.max(1, i - WIDTH + 1), i)) :: number end
		return out
	end
	local function encode(a: Digits): string
		local n = #a
		while n > 1 and a[n] == 0 do n -= 1 end
		local out = table.create(n)
		out[1] = tostring(a[n] or 0)
		for i = n - 1, 1, -1 do out[n - i + 1] = string.format("%07d", a[i]) end
		return table.concat(out)
	end
	local function compare(a: string, b: string): number
		if #a ~= #b then return if #a < #b then -1 else 1 end
		return if a == b then 0 elseif a < b then -1 else 1
	end
	-- Carry/borrow over a single 7-digit limb. Most increments preserve the
	-- untouched prefix as a string, avoiding full limb decode/encode.
	local function offsetSmall(a: string, delta: number): string
		local stop = #a
		local parts = {}
		while stop > 0 and delta ~= 0 do
			local first = math.max(1, stop - WIDTH + 1)
			local v = (tonumber(string.sub(a, first, stop)) :: number) + delta
			if first == 1 then
				assert(v >= 0, "Exact internal offset underflow")
				parts[#parts+1] = string.format("%.0f", v)
				stop, delta = 0, 0
			else
				delta = if v >= BASE then 1 elseif v < 0 then -1 else 0
				parts[#parts+1] = string.format("%07d", v - delta * BASE)
				stop = first - 1
			end
		end
		local out = table.create(#parts + 1)
		out[1] = string.sub(a, 1, stop)
		for i = #parts, 1, -1 do out[#out+1] = parts[i] end
		return strip(table.concat(out))
	end
	local function add(a: string, b: string): string
		if #a < #b then a,b=b,a end
		if #a <= 14 then return string.format("%.0f", (tonumber(a) :: number) + (tonumber(b) :: number)) end
		if #b <= WIDTH then return offsetSmall(a, tonumber(b) :: number) end
		local x, y = limbs(a), limbs(b)
		local size = math.max(#x, #y)
		local result = table.create(size + 1)
		local carry = 0
		for i = 1, size do
			local n = (x[i] or 0) + (y[i] or 0) + carry
			carry = if n >= BASE then 1 else 0
			result[i] = n - carry * BASE
		end
		if carry ~= 0 then result[size + 1] = carry end
		return encode(result)
	end
	local function sub(a: string, b: string): string
		if a == b then return "0" end
		if #a <= 14 then return string.format("%.0f", (tonumber(a) :: number) - (tonumber(b) :: number)) end
		if #b <= WIDTH then return offsetSmall(a, -(tonumber(b) :: number)) end
		local x, y = limbs(a), limbs(b)
		local borrow = 0
		for i = 1, #x do
			local n = x[i] - (y[i] or 0) - borrow
			borrow = if n < 0 then 1 else 0
			x[i] = n + borrow * BASE
		end
		return encode(x)
	end
	local function trimLimbs(a: Digits): Digits
		while #a > 0 and a[#a] == 0 do a[#a] = nil :: any end
		return a
	end
	local function addLimbs(a: Digits, b: Digits): Digits
		local n = math.max(#a, #b)
		local out = table.create(n + 1)
		local carry = 0
		for i = 1, n do
			local t = (a[i] or 0) + (b[i] or 0) + carry
			carry = if t >= BASE then 1 else 0
			out[i] = t - carry * BASE
		end
		if carry > 0 then out[n + 1] = carry end
		return trimLimbs(out)
	end
	local function subLimbs(a: Digits, b: Digits): Digits
		local borrow = 0
		for i = 1, #a do
			local t = a[i] - (b[i] or 0) - borrow
			borrow = if t < 0 then 1 else 0
			a[i] = t + borrow * BASE
		end
		assert(borrow == 0, "Exact internal limb underflow")
		return trimLimbs(a)
	end
	local function school(a: Digits, b: Digits): Digits
		if #a == 0 or #b == 0 then return {} end
		if #a > #b then a, b = b, a end
		local out = table.create(#a + #b, 0)
		for i = 1, #a do
			local ai, carry = a[i], 0
			for j = 1, #b do
				local k = i + j - 1
				local t = ai * b[j] + out[k] + carry
				carry = math.floor(t / BASE)
				out[k] = t - carry * BASE
			end
			out[i + #b] = carry
		end
		return trimLimbs(out)
	end
	local function sliceLimbs(a: Digits, first: number, last: number): Digits
		last = math.min(last, #a)
		if first > last then return {} end
		return trimLimbs(table.move(a, first, last, 1, table.create(last - first + 1)))
	end
	local function addShift(out: Digits, a: Digits, shift: number)
		local carry = 0
		for i = 1, #a do
			local k = i + shift
			local t = out[k] + a[i] + carry
			carry = if t >= BASE then 1 else 0
			out[k] = t - carry * BASE
		end
		local k = #a + shift + 1
		while carry > 0 do
			local t = (out[k] or 0) + carry
			carry = if t >= BASE then 1 else 0
			out[k] = t - carry * BASE
			k += 1
		end
	end
	-- Balanced Karatsuba; schoolbook remains the low-overhead base case.
	local function karatsuba(a: Digits, b: Digits): Digits
		local lo, hi = math.min(#a, #b), math.max(#a, #b)
		if lo < 48 or hi > lo * 2 then return school(a, b) end
		local half = math.floor(hi / 2)
		local al, ah = sliceLimbs(a, 1, half), sliceLimbs(a, half + 1, #a)
		local bl, bh = sliceLimbs(b, 1, half), sliceLimbs(b, half + 1, #b)
		local z0, z2 = karatsuba(al, bl), karatsuba(ah, bh)
		local z1 = subLimbs(subLimbs(karatsuba(addLimbs(al, ah), addLimbs(bl, bh)), z0), z2)
		local out = table.create(#a + #b, 0)
		addShift(out, z0, 0)
		addShift(out, z1, half)
		addShift(out, z2, 2 * half)
		return trimLimbs(out)
	end
	local function mul(a: string, b: string): string
		if a == "0" or b == "0" then return "0" end
		if a == "1" then return b end
		if b == "1" then return a end
		guard(#a + #b - 1)
		-- At most 15 decimal product digits: all integer results are below 2^53.
		if #a + #b <= 15 then return string.format("%.0f", (tonumber(a) :: number) * (tonumber(b) :: number)) end
		local x, y = limbs(a), limbs(b)
		assert(#x * #y <= WORK, "Exact multiplication work limit exceeded")
		return encode(karatsuba(x, y))
	end
	local function align(a: string, x: number, b: string, y: number): (string, string, number)
		local scale = math.max(x, y)
		guard(math.max(#a + scale - x, #b + scale - y))
		if x < scale then a ..= string.rep("0", scale - x) end
		if y < scale then b ..= string.rep("0", scale - y) end
		return a, b, scale
	end
	local function signedAdd(a: DecimalInput, b: DecimalInput, negate: boolean): string
		local sa, x, xs = parse(a)
		local sb, y, ys = parse(b)
		if negate then sb = -sb end
		if sa == 0 then return render(sb, y, ys) end
		if sb == 0 then return render(sa, x, xs) end
		local scale
		x, y, scale = align(x, xs, y, ys)
		if sa == sb then return render(sa, add(x, y), scale) end
		local c = compare(x, y)
		if c == 0 then return "0" end
		return if c > 0 then render(sa, sub(x, y), scale) else render(sb, sub(y, x), scale)
	end
	-- Normalized multi-limb long division (Knuth Algorithm D). All products
	-- are bounded by BASE^2, below the exact integer limit of binary64.
	local function mulSmall(a: Digits, d: number): Digits
		local out = table.create(#a + 1)
		local carry = 0
		for i = 1, #a do
			local t = a[i] * d + carry
			carry = math.floor(t / BASE)
			out[i] = t - carry * BASE
		end
		if carry > 0 then out[#a + 1] = carry end
		return out
	end
	local function divSmall(a: Digits, d: number): (Digits, number)
		local r = 0
		for i = #a, 1, -1 do
			local t = r * BASE + a[i]
			local q = math.floor(t / d)
			a[i], r = q, t - q * d
		end
		return trimLimbs(a), r
	end
	local function divide(a: string, b: string): (string, string)
		assert(b ~= "0", "Exact division by zero")
		if b == "1" then return a, "0" end
		if compare(a, b) < 0 then return "0", a end
		if #a <= 14 then
			local x,y = tonumber(a) :: number,tonumber(b) :: number
			local rem = math.fmod(x,y)
			local q = math.floor((x-rem)/y + 0.5)
			return string.format("%.0f",q),string.format("%.0f",rem)
		end
		local x, y = limbs(a), limbs(b)
		if #y == 1 then
			local q, r = divSmall(x, y[1])
			return encode(q), tostring(r)
		end
		local n, m = #y, #x - #y
		assert((m + 1) * n <= WORK, "Exact division work limit exceeded")
		local d = math.floor(BASE / (y[n] + 1))
		local u, v = mulSmall(x, d), mulSmall(y, d)
		u[m + n + 1] = u[m + n + 1] or 0
		local q = table.create(m + 1, 0)
		local vn, vn1 = v[n], v[n - 1]
		for j = m, 0, -1 do
			local top = u[j + n + 1] * BASE + u[j + n]
			local digit = math.min(BASE - 1, math.floor(top / vn))
			local rhat = top - digit * vn
			while rhat < BASE and digit * vn1 > rhat * BASE + u[j + n - 1] do
				digit -= 1
				rhat += vn
			end
			local borrow = 0
			for i = 1, n do
				local p = digit * v[i] + borrow
				borrow = math.floor(p / BASE)
				local t = u[j + i] - (p - borrow * BASE)
				if t < 0 then t += BASE; borrow += 1 end
				u[j + i] = t
			end
			local topAfter = u[j + n + 1] - borrow
			if topAfter < 0 then
				digit -= 1
				local carry = 0
				for i = 1, n do
					local t = u[j + i] + v[i] + carry
					carry = if t >= BASE then 1 else 0
					u[j + i] = t - carry * BASE
				end
				topAfter += carry
			end
			u[j + n + 1] = topAfter
			q[j + 1] = digit
		end
		local rem = table.move(u, 1, n, 1, table.create(n))
		local remainder, residue = divSmall(rem, d)
		assert(residue == 0, "Exact internal division normalization")
		return encode(q), encode(remainder)
	end
	-- Integer Newton iteration on a decimal-scaled radicand. Truncation of
	-- digits beyond the requested scale cannot alter the floor square root.
	function Exact.sqrt(a: DecimalInput, places: number?): (string, boolean)
		local sign, x, scale = parse(a)
		assert(sign >= 0, "Exact square root of negative value")
		local p = if places == nil then 34 else places
		assert(type(p) == "number" and p >= 0 and p < LIMIT and p == math.floor(p), "Invalid exact root precision")
		if sign == 0 then return "0", true end
		local shift = 2 * p - scale
		local lost = false
		if shift >= 0 then
			guard(#x + shift)
			x ..= string.rep("0", shift)
		else
			local keep = #x + shift
			if keep <= 0 then return "0", false end
			lost = string.find(x, "[1-9]", keep + 1) ~= nil
			x = string.sub(x, 1, keep)
		end
		local root: string
		if #x <= 14 then
			local n = tonumber(x) :: number
			local q = math.floor(math.sqrt(n))
			while (q + 1) * (q + 1) <= n do q += 1 end
			while q * q > n do q -= 1 end
			root = string.format("%.0f", q)
		else
			local g = "1" .. string.rep("0", math.ceil(#x / 2))
			local steps = 0
			while true do
				steps += 1
				assert(steps <= 64, "Exact square root work limit exceeded")
				local quotient = divide(x, g)
				local half = divSmall(limbs(add(g, quotient)), 2)
				local nextRoot = encode(half)
				if compare(nextRoot, g) >= 0 then root = g; break end
				g = nextRoot
			end
		end
		return render(1, root, p), not lost and mul(root, root) == x
	end
	function Exact.new(value: DecimalInput): string return render(parse(value)) end
	function Exact.add(a: DecimalInput, b: DecimalInput): string return signedAdd(a, b, false) end
	function Exact.sub(a: DecimalInput, b: DecimalInput): string return signedAdd(a, b, true) end
	function Exact.neg(a: DecimalInput): string
		local sign, digits, scale = parse(a)
		return render(-sign, digits, scale)
	end
	function Exact.abs(a: DecimalInput): string
		local _, digits, scale = parse(a)
		return render(1, digits, scale)
	end
	function Exact.cmp(a: DecimalInput, b: DecimalInput): number
		local sa, x, xs = parse(a)
		local sb, y, ys = parse(b)
		if sa ~= sb then return if sa < sb then -1 else 1 end
		if sa == 0 then return 0 end
		local dx, dy = #x - xs, #y - ys
		if dx ~= dy then return if dx < dy then -sa else sa end
		x, y = align(x, xs, y, ys)
		return sa * compare(x, y)
	end
	function Exact.eq(a: DecimalInput, b: DecimalInput): boolean return Exact.cmp(a, b) == 0 end
	function Exact.mul(a: DecimalInput, b: DecimalInput): string
		local sa, x, xs = parse(a)
		local sb, y, ys = parse(b)
		if sa == 0 or sb == 0 then return "0" end
		return render(sa * sb, mul(x, y), xs + ys)
	end
	-- Truncation toward zero, with an explicit exactness result.
	local function decimalDivide(a: DecimalInput, b: DecimalInput, places: number?, mode: string): (string, boolean)
		local sa, x, xs = parse(a)
		local sb, y, ys = parse(b)
		assert(sb ~= 0, "Exact division by zero")
		local p = if places == nil then 34 else places
		assert(type(p) == "number" and p >= 0 and p < LIMIT and p == math.floor(p), "Invalid exact division precision")
		if sa == 0 then return "0", true end
		-- No need to append requested precision zeros to an already terminating
		-- quotient by a power of ten. This also avoids a false resource rejection.
		if y == "1" and xs - ys <= p then
			local scale = xs - ys
			if scale < 0 then guard(#x - scale); x ..= string.rep("0", -scale); scale = 0 end
			return render(sa * sb, x, scale), true
		end
		local shift = p + ys - xs
		if shift >= 0 then guard(#x + shift); x ..= string.rep("0", shift)
		else guard(#y - shift); y ..= string.rep("0", -shift) end
		local q, r = divide(x, y)
		if r ~= "0" then
			local sign = sa * sb
			local up = mode == "floor" and sign < 0 or mode == "ceil" and sign > 0
			if mode == "halfEven" or mode == "halfUp" then
				local c = compare(add(r, r), y)
				up = c > 0 or (c == 0 and (mode == "halfUp" or (string.byte(q, #q) - 48) % 2 == 1))
			end
			if up then q = add(q, "1") end
		end
		return render(sa * sb, q, p), r == "0"
	end
	function Exact.div(a: DecimalInput, b: DecimalInput, places: number?): (string, boolean)
		return decimalDivide(a, b, places, "towardZero")
	end
	function Exact.divRounded(a: DecimalInput, b: DecimalInput, places: number?, mode: string?): (string, boolean)
		local rounding = mode or "halfEven"
		assert(rounding == "towardZero" or rounding == "floor" or rounding == "ceil" or rounding == "halfEven" or rounding == "halfUp", "Invalid rounding mode")
		return decimalDivide(a, b, places, rounding)
	end
	function Exact.divmod(a: DecimalInput, b: DecimalInput): (string, string)
		local sa, x, xs = parse(a)
		local sb, y, ys = parse(b)
		assert(sb ~= 0, "Exact division by zero")
		if sa == 0 then return "0", "0" end
		local scale
		x, y, scale = align(x, xs, y, ys)
		local q, r = divide(x, y)
		if sa ~= sb and r ~= "0" then q, r = add(q, "1"), sub(y, r) end
		return render(sa * sb, q, 0), render(sb, r, scale)
	end
	function Exact.mod(a: DecimalInput, b: DecimalInput): string
		local _, r = Exact.divmod(a, b)
		return r
	end
	function Exact.rem(a: DecimalInput, b: DecimalInput): string
		local sa, x, xs = parse(a)
		local sb, y, ys = parse(b)
		assert(sb ~= 0, "Exact division by zero")
		if sa == 0 then return "0" end
		local scale
		x, y, scale = align(x, xs, y, ys)
		local _, r = divide(x, y)
		return render(sa, r, scale)
	end
	function Exact.pow(a: DecimalInput, exponent: number): string
		assert(type(exponent) == "number" and exponent >= 0 and exponent <= 1000000 and exponent == math.floor(exponent), "Expected bounded nonnegative integer exponent")
		local result, factor = "1", Exact.new(a)
		while exponent > 0 do
			if exponent % 2 == 1 then result = Exact.mul(result, factor) end
			exponent = math.floor(exponent / 2)
			if exponent > 0 then factor = Exact.mul(factor, factor) end
		end
		return result
	end
	-- Convert the actual IEEE-754 binary64 value, not its shortest display
	-- decimal. frexp extracts the exact 53-bit significand.
	function Exact.fromBinary64(value: number): string
		assert(type(value) == "number" and value == value and math.abs(value) < math.huge, "Expected finite binary64 number")
		if value == 0 then return "0" end
		local m,e = math.frexp(math.abs(value))
		local coefficient = m * 9007199254740992
		e -= 53
		while coefficient % 2 == 0 and e < 0 do
			coefficient *= 0.5
			e += 1
		end
		local digits = string.format("%.0f",coefficient)
		if e >= 0 then return render(if value < 0 then -1 else 1,mul(digits,Exact.pow(2,e)),0) end
		return render(if value < 0 then -1 else 1,mul(digits,Exact.pow(5,-e)),-e)
	end
	function Exact.quantize(value: DecimalInput, places: number, mode: string?): (string, boolean)
		return Exact.divRounded(value,1,places,mode)
	end
	function Exact.fma(a: DecimalInput,b: DecimalInput,c: DecimalInput): string
		return Exact.add(Exact.mul(a,b),c)
	end
	function Exact.factorial(n: number): string
		assert(type(n) == "number" and n >= 0 and n <= 10000 and n == math.floor(n),"Expected bounded nonnegative integer")
		local value: Digits = {1}
		for i=2,n do
			local carry = 0
			for j=1,#value do
				local t = value[j]*i+carry
				carry = math.floor(t/BASE)
				value[j] = t-carry*BASE
			end
			if carry > 0 then value[#value+1] = carry end
			guard((#value-1)*WIDTH+1)
		end
		local result = encode(value)
		guard(#result)
		return result
	end
	function Exact.sum(values: {DecimalInput}): string
		local result = "0"
		for i = 1, #values do result = Exact.add(result, values[i]) end
		return result
	end
	function Exact.product(values: {DecimalInput}): string
		local result = "1"
		for i = 1, #values do result = Exact.mul(result, values[i]) end
		return result
	end

	-- Canonical immutable rationals. Numerator/denominator are signed integer
	-- strings, denominator strictly positive. Cross-cancellation limits growth.
	local Rational = {}
	local issued: {[any]: boolean} = setmetatable({}, {__mode = "k"})
	type Fraction = {Numerator: string, Denominator: string}
	type RationalInput = DecimalInput | Fraction
	Rational.VERSION = 1
	local function gcd(a: string, b: string): string
		local steps = 0
		while b ~= "0" do
			steps += 1
			assert(steps <= 20000, "Rational GCD work limit exceeded")
			local _, r = divide(a, b)
			a, b = b, r
		end
		return a
	end
	local function intQuotient(a: string, b: string): string
		local q, r = divide(a, b)
		assert(r == "0", "Internal nonintegral quotient")
		return q
	end
	function Exact.gcd(a: DecimalInput, b: DecimalInput): string
		local _, x, xs = parse(a)
		local _, y, ys = parse(b)
		assert(xs == 0 and ys == 0, "Exact GCD requires integers")
		return gcd(x, y)
	end
	function Exact.lcm(a: DecimalInput, b: DecimalInput): string
		local _, x, xs = parse(a)
		local _, y, ys = parse(b)
		assert(xs == 0 and ys == 0, "Exact LCM requires integers")
		if x == "0" or y == "0" then return "0" end
		local result = mul(intQuotient(x, gcd(x, y)), y)
		guard(#result)
		return result
	end
	local function fraction(n: string, d: string, sign: number): Fraction
		assert(d ~= "0", "Rational division by zero")
		if n == "0" then d = "1" else
			local g = gcd(n, d)
			n, d = intQuotient(n, g), intQuotient(d, g)
		end
		guard(math.max(#n, #d))
		local out = table.freeze({Numerator = if sign < 0 and n ~= "0" then "-" .. n else n, Denominator = d})
		issued[out] = true
		return out
	end
	local function read(v: RationalInput): Fraction
		if type(v) == "table" then
			assert(issued[v] == true, "Expected ApexNum rational")
			return v
		end
		return Rational.new(v)
	end
	function Rational.new(n: DecimalInput, d: DecimalInput?): Fraction
		if type(n) == "string" and d == nil then
			local slash = string.find(n, "/", 1, true)
			if slash then n, d = string.sub(n, 1, slash - 1), string.sub(n, slash + 1) end
		end
		local sn, x, xs = parse(n)
		local sd, y, ys = parse(if d == nil then 1 else d)
		assert(sd ~= 0, "Rational division by zero")
		if sn == 0 then return fraction("0", "1", 0) end
		x, y = align(x, xs, y, ys)
		return fraction(x, y, sn * sd)
	end
	local function addRatio(a: RationalInput, b: RationalInput, negate: boolean): Fraction
		local x, y = read(a), read(b)
		local g = gcd(x.Denominator, y.Denominator)
		local dx, dy = intQuotient(x.Denominator, g), intQuotient(y.Denominator, g)
		local left, right = Exact.mul(x.Numerator, dy), Exact.mul(y.Numerator, dx)
		local sum = if negate then Exact.sub(left, right) else Exact.add(left, right)
		return Rational.new(sum, Exact.mul(dx, y.Denominator))
	end
	function Rational.add(a: RationalInput, b: RationalInput): Fraction return addRatio(a, b, false) end
	function Rational.sub(a: RationalInput, b: RationalInput): Fraction return addRatio(a, b, true) end
	local function productRatio(a: RationalInput, b: RationalInput, inverse: boolean): Fraction
		local x, y = read(a), read(b)
		local sn, xn = parse(x.Numerator)
		local sy, yn = parse(y.Numerator)
		local xd, yd = x.Denominator, y.Denominator
		if inverse then
			assert(sy ~= 0, "Rational division by zero")
			yn, yd = yd, yn
		end
		if sn == 0 or sy == 0 then return fraction("0", "1", 0) end
		local g1, g2 = gcd(xn, yd), gcd(yn, xd)
		xn, yd = intQuotient(xn, g1), intQuotient(yd, g1)
		yn, xd = intQuotient(yn, g2), intQuotient(xd, g2)
		return fraction(mul(xn, yn), mul(xd, yd), sn * sy)
	end
	function Rational.mul(a: RationalInput, b: RationalInput): Fraction return productRatio(a, b, false) end
	function Rational.div(a: RationalInput, b: RationalInput): Fraction return productRatio(a, b, true) end
	function Rational.cmp(a: RationalInput, b: RationalInput): number
		local x, y = read(a), read(b)
		if x.Denominator == y.Denominator then return Exact.cmp(x.Numerator, y.Numerator) end
		local g = gcd(x.Denominator, y.Denominator)
		return Exact.cmp(Exact.mul(x.Numerator, intQuotient(y.Denominator, g)), Exact.mul(y.Numerator, intQuotient(x.Denominator, g)))
	end
	function Rational.eq(a: RationalInput, b: RationalInput): boolean
		local x, y = read(a), read(b)
		return x.Numerator == y.Numerator and x.Denominator == y.Denominator
	end
	function Rational.toString(a: RationalInput): string
		local x = read(a)
		return x.Numerator .. "/" .. x.Denominator
	end
	function Rational.toDecimal(a: RationalInput, places: number?, mode: string?): (string, boolean)
		local x = read(a)
		return Exact.divRounded(x.Numerator, x.Denominator, places, mode)
	end
	ApexNum.Rational = table.freeze(Rational)
	ApexNum.Exact = table.freeze(Exact)
	end
	installExact()
end

-- Optional 16-byte payload for plain/one-layer AP2 values. No silent
-- compression of recursive/hyper values; the standard engine remains unchanged.
do
	local function installCompact()
	local Compact = {}
	local MAGIC = 0x41504301
	Compact.VERSION = 1
	Compact.BYTES = 16
	local function packFields(sign: number, mag: number, flags: number, layer: number): buffer
		local out = buffer.create(16)
		buffer.writef64(out, 0, mag)
		buffer.writeu32(out, 8, MAGIC)
		buffer.writei8(out, 12, sign)
		buffer.writeu8(out, 13, flags)
		buffer.writeu8(out, 14, layer)
		return out
	end
	local function plain(input: buffer): number?
		if typeof_(input) ~= "buffer" or buffer.len(input) ~= 16 then return nil end
		if buffer.readu32(input, 8) ~= MAGIC or buffer.readu8(input, 15) ~= 0 or buffer.readu8(input, 13) ~= 0 or buffer.readu8(input, 14) ~= 0 then return nil end
		local mag, sign = buffer.readf64(input, 0), buffer.readi8(input, 12)
		if sign == 0 and mag == 0 then return 0 end
		if (sign == -1 or sign == 1) and mag >= 1 and mag <= MAX_SAFE_INTEGER and (mag < EXP_LIMIT or mag == floor(mag)) then return sign * mag end
		return nil
	end
	function Compact.pack(input: Input): (buffer?, string?)
		if type(input) == "number" then
			local m = abs(input)
			if m >= 1 and m < EXP_LIMIT then return packFields(if input < 0 then -1 else 1, m, 0, 0), nil end
			if input == 0 then return packFields(0, 0, 0, 0), nil end
		end
		local x = coerce(input)
		if x.Rank ~= EMPTY_COORD or x.Count ~= EMPTY_COORD or x.Phase ~= 0 or (x.Layer ~= EMPTY_COORD and x.Layer ~= COORD_1) then return nil, "unsupported-hierarchy" end
		local ok, reason = ApexNum.validate(x, true)
		if not ok then return nil, reason end
		return packFields(x.Sign, x.Mag, x.Flags, if x.Layer == COORD_1 then 1 else 0), nil
	end
	Compact.new = Compact.pack
	function Compact.unpack(input: buffer): (Value?, string?)
		if typeof_(input) ~= "buffer" or buffer.len(input) ~= 16 then return nil, "invalid-size" end
		if buffer.readu32(input, 8) ~= MAGIC or buffer.readu8(input, 15) ~= 0 then return nil, "invalid-header" end
		local sign, flags, layer = buffer.readi8(input, 12), buffer.readu8(input, 13), buffer.readu8(input, 14)
		if sign < -1 or sign > 1 or flags > VALID_FLAG_MASK or layer > 1 then return nil, "invalid-fields" end
		local mag = buffer.readf64(input, 0)
		if mag == mag and mag < HUGE and sign ~= 0 then
			if layer == 1 then
				if mag <= LOG10_EXP_LIMIT then return nil, "noncanonical-layer" end
			elseif mag < 1 or (mag >= EXP_LIMIT and (mag > MAX_SAFE_INTEGER or mag ~= floor(mag))) then
				return nil, "invalid-magnitude"
			end
		end
		local x = makeRawTrusted(sign, flags, mag, if layer == 1 then COORD_1 else EMPTY_COORD)
		local ok, reason = ApexNum.validate(x, true)
		if not ok then return nil, reason end
		return x, nil
	end
	function Compact.isValid(input: buffer): boolean
		local x = Compact.unpack(input)
		return x ~= nil
	end
	local function operate(a: buffer, b: buffer, op: (Value, Value) -> Value, kind: number): (buffer?, string?)
		local na, nb = plain(a), plain(b)
		if na ~= nil and nb ~= nil then
			local raw = if kind == 1 then na + nb elseif kind == 2 then na - nb elseif kind == 3 then na * nb else na / nb
			local m = abs(raw)
			if m >= 1 and m < EXP_LIMIT then return packFields(if raw < 0 then -1 else 1, m, 0, 0), nil end
			if raw == 0 then return packFields(0, 0, 0, 0), nil end
		end
		local x, ex = Compact.unpack(a)
		if not x then return nil, ex end
		local y, ey = Compact.unpack(b)
		if not y then return nil, ey end
		return Compact.pack(op(x, y))
	end
	function Compact.add(a: buffer, b: buffer): (buffer?, string?) return operate(a, b, ApexNum.Fast.add, 1) end
	function Compact.sub(a: buffer, b: buffer): (buffer?, string?) return operate(a, b, ApexNum.Fast.sub, 2) end
	function Compact.mul(a: buffer, b: buffer): (buffer?, string?) return operate(a, b, ApexNum.Fast.mul, 3) end
	function Compact.div(a: buffer, b: buffer): (buffer?, string?) return operate(a, b, ApexNum.Fast.div, 4) end
	function Compact.cmp(a: buffer, b: buffer): (number?, string?)
		local na, nb = plain(a), plain(b)
		if na ~= nil and nb ~= nil then return if na < nb then -1 elseif na > nb then 1 else 0, nil end
		local x, ex = Compact.unpack(a)
		if not x then return nil, ex end
		local y, ey = Compact.unpack(b)
		if not y then return nil, ey end
		return ApexNum.Fast.cmp(x, y), nil
	end
	ApexNum.Compact = table.freeze(Compact)
	end
	installCompact()
end

return ApexNum
