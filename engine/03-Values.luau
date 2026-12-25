--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Coord = Types.Coord
type Value = Types.Value

-- Component installer
return function(imports: {
	CONTINUOUS_EPSILON: number,
	COORD_1: Coord,
	EMPTY_COORD: Coord,
	EXP_LIMIT: number,
	FLAG_APPROXIMATE: number,
	FLAG_RECIPROCAL: number,
	HUGE: typeof(math.huge),
	INV_LN10: number,
	LN10: number,
	LOG10_EXP_LIMIT: number,
	MAX_SAFE_INTEGER: number,
	NESTED_HYPER_TOKEN: {},
	R: any,
	VALID_FLAG_MASK: number,
	VALUE_MT: any,
	VALUE_TOKEN: {},
	abs: typeof(math.abs),
	band: typeof(bit32.band),
	bor: typeof(bit32.bor),
	coordFromNumber: (number)->Coord,
	floor: typeof(math.floor),
	isInf: (x: number) -> boolean,
	isNan: (number)->boolean,
	k_LOG10_2: number,
	k_compressionApproxFlag: (number,number)->number,
	k_coordAddOne: (Coord)->(Coord,boolean),
	k_coordSanitize: (Coord)->Coord,
	log10: typeof(math.log10),
	typeof_: typeof(typeof)
}): {
	RANK2_VALUE: Value,
	RANK3_VALUE: Value,
	absTrusted: (Value)->Value,
	cloneValue: (x: Value) -> Value,
	fromNumber: (value: number) -> Value,
	hasHyperTrusted: (Value)->boolean,
	isApexValue: (any)->boolean,
	isApproximateTrusted: (Value)->boolean,
	isNestedHyperValue: (any)->boolean,
	isReciprocalTrusted: (Value)->boolean,
	k_RANK4_VALUE: Value,
	k_VALUE_HALF: Value,
	k_VALUE_INV_LN10: Value,
	k_VALUE_LN10: Value,
	k_VALUE_LOG10_2: Value,
	k_VALUE_LOG2_10: Value,
	k_VALUE_THIRD: Value,
	k_estimatedValueBytes: (Value)->number,
	k_fromScientific: (number,number)->Value,
	k_validOptionalSign: (number?)->boolean,
	k_withReciprocal: (Value,boolean)->Value,
	makeInfinity: (sign: number) -> Value,
	makeNaN: () -> Value,
	makeOne: () -> Value,
	makeRawTrusted: (number,number,number,Coord?,Coord?,Coord?,number?)->Value,
	makeZero: () -> Value,
	negTrusted: (Value)->Value,
	normalizeValue: (Value)->Value,
	withApprox: (x: Value) -> Value,
	withApproxFrom1: (Value,Value)->Value,
	withApproxFrom2: (Value,Value,Value)->Value
}
	local CONTINUOUS_EPSILON = imports.CONTINUOUS_EPSILON
	local COORD_1 = imports.COORD_1
	local EMPTY_COORD = imports.EMPTY_COORD
	local EXP_LIMIT = imports.EXP_LIMIT
	local FLAG_APPROXIMATE = imports.FLAG_APPROXIMATE
	local FLAG_RECIPROCAL = imports.FLAG_RECIPROCAL
	local HUGE = imports.HUGE
	local INV_LN10 = imports.INV_LN10
	local LN10 = imports.LN10
	local LOG10_EXP_LIMIT = imports.LOG10_EXP_LIMIT
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local NESTED_HYPER_TOKEN = imports.NESTED_HYPER_TOKEN
	local R = imports.R
	local VALID_FLAG_MASK = imports.VALID_FLAG_MASK
	local VALUE_MT = imports.VALUE_MT
	local VALUE_TOKEN = imports.VALUE_TOKEN
	local abs = imports.abs
	local band = imports.band
	local bor = imports.bor
	local coordFromNumber = imports.coordFromNumber
	local floor = imports.floor
	local isInf = imports.isInf
	local isNan = imports.isNan
	local __k_LOG10_2 = imports.k_LOG10_2
	local __k_compressionApproxFlag = imports.k_compressionApproxFlag
	local __k_coordAddOne = imports.k_coordAddOne
	local __k_coordSanitize = imports.k_coordSanitize
	local log10 = imports.log10
	local typeof_ = imports.typeof_
	local LOG10_2 = __k_LOG10_2
	local bnot = bit32.bnot
	local compressionApproxFlag = __k_compressionApproxFlag
	local coordAddOne = __k_coordAddOne
	local coordSanitize = __k_coordSanitize
	local function makeRawTrusted(sign: number, flags: number, mag: number, layer: Coord?, rank: Coord?, count: Coord?, phase: number?): Value
		return (setmetatable({__ApexToken = VALUE_TOKEN,
			Sign = if sign < 0 then -1 elseif sign > 0 then 1 else 0,
			Mag = mag,
			Flags = flags,
			Layer = layer or EMPTY_COORD,
			Rank = rank or EMPTY_COORD,
			Count = count or EMPTY_COORD,
			Phase = phase or 0,
		},VALUE_MT) :: any) :: Value
	end

	local makeZero: () -> Value
	makeZero = function(): Value
		return makeRawTrusted(0, 0, 0, EMPTY_COORD, EMPTY_COORD, EMPTY_COORD)
	end

	local makeOne: () -> Value
	makeOne = function(): Value
		return makeRawTrusted(1, 0, 1, EMPTY_COORD, EMPTY_COORD, EMPTY_COORD)
	end

	local makeNaN: () -> Value
	makeNaN = function(): Value
		return makeRawTrusted(1, 0, 0 / 0, EMPTY_COORD, EMPTY_COORD, EMPTY_COORD)
	end

	local makeInfinity: (sign: number) -> Value
	makeInfinity = function(sign: number): Value
		return makeRawTrusted(if sign < 0 then -1 else 1, 0, HUGE, EMPTY_COORD, EMPTY_COORD, EMPTY_COORD)
	end

	local function isReciprocalTrusted(x: Value): boolean return band(x.Flags, FLAG_RECIPROCAL) ~= 0 end
	local function isApproximateTrusted(x: Value): boolean return band(x.Flags, FLAG_APPROXIMATE) ~= 0 end

	local function isApexValue(value: any): boolean
		-- The token marks the originating module. This makes
		-- the hot coerce/isApexNum path O(1) and prevents malformed look-alike tables
		-- from reaching trusted coordinate/math code. Deep shape checks remain in
		-- validate() for diagnostics.
		return typeof_(value) == "table"
			and (value :: any).__ApexToken == VALUE_TOKEN
	end

	local function isNestedHyperValue(value: any): boolean
		return typeof_(value) == "table"
			and (value :: any).__ApexNestedHyper == true
			and (value :: any).__ApexNestedToken == NESTED_HYPER_TOKEN
	end

	-- Coords are frozen, so an ApexNum clone only needs a new outer table.
	local cloneValue: (x: Value) -> Value
	cloneValue = function(x: Value): Value
		return (setmetatable({__ApexToken = VALUE_TOKEN, Sign = x.Sign, Mag = x.Mag, Flags = x.Flags, Layer = x.Layer, Rank = x.Rank, Count = x.Count, Phase = x.Phase},VALUE_MT) :: any) :: Value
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

	local withApprox: (x: Value) -> Value
	withApprox = function(x: Value): Value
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
		return 48 + R.bytes(x.Layer) + R.bytes(x.Rank) + R.bytes(x.Count)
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

	local fromNumber: (value: number) -> Value
	fromNumber = function(value: number): Value
		local magnitude = abs(value)
		if magnitude >= 1 and magnitude < EXP_LIMIT then
			return (setmetatable({__ApexToken = VALUE_TOKEN, Sign = if value < 0 then -1 else 1, Mag = magnitude, Flags = 0, Layer = EMPTY_COORD, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0},VALUE_MT) :: any) :: Value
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
			return makeRawTrusted(sign, if 1/inv == mag then FLAG_RECIPROCAL else bor(FLAG_RECIPROCAL,FLAG_APPROXIMATE), inv, EMPTY_COORD, EMPTY_COORD, EMPTY_COORD)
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
			local flags = if absMantissa == 1 and abs(exponent) <= MAX_SAFE_INTEGER then 0 else FLAG_APPROXIMATE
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
		if normalized == 1 and exponent >= -MAX_SAFE_INTEGER and exponent <= -16 and exponent == floor(exponent) then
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
		local approximation = if normalized == 1 and abs(exponent) <= MAX_SAFE_INTEGER then 0 else FLAG_APPROXIMATE
		if logMag >= 0 then
			return makeRawTrusted(sign, approximation, logMag, COORD_1, EMPTY_COORD, EMPTY_COORD)
		end
		return makeRawTrusted(sign, bor(FLAG_RECIPROCAL, approximation), -logMag, COORD_1, EMPTY_COORD, EMPTY_COORD)
	end
	return {RANK2_VALUE = RANK2_VALUE, RANK3_VALUE = RANK3_VALUE, absTrusted = absTrusted, cloneValue = cloneValue, fromNumber = fromNumber, hasHyperTrusted = hasHyperTrusted, isApexValue = isApexValue, isApproximateTrusted = isApproximateTrusted, isNestedHyperValue = isNestedHyperValue, isReciprocalTrusted = isReciprocalTrusted, k_RANK4_VALUE = RANK4_VALUE, k_VALUE_HALF = VALUE_HALF, k_VALUE_INV_LN10 = VALUE_INV_LN10, k_VALUE_LN10 = VALUE_LN10, k_VALUE_LOG10_2 = VALUE_LOG10_2, k_VALUE_LOG2_10 = VALUE_LOG2_10, k_VALUE_THIRD = VALUE_THIRD, k_estimatedValueBytes = estimatedValueBytes, k_fromScientific = fromScientific, k_validOptionalSign = validOptionalSign, k_withReciprocal = withReciprocal, makeInfinity = makeInfinity, makeNaN = makeNaN, makeOne = makeOne, makeRawTrusted = makeRawTrusted, makeZero = makeZero, negTrusted = negTrusted, normalizeValue = normalizeValue, withApprox = withApprox, withApproxFrom1 = withApproxFrom1, withApproxFrom2 = withApproxFrom2}
end
