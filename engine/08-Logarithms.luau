--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Coord = Types.Coord
type Value = Types.Value
type Input = Types.Input

-- Component installer
return function(imports: {
	ApexNum: any,
	COORD_1: Coord,
	COORD_2: Coord,
	EMPTY_COORD: Coord,
	EXP_LIMIT: number,
	FLAG_APPROXIMATE: number,
	FLAG_RECIPROCAL: number,
	HUGE: typeof(math.huge),
	MAX_NATIVE_EXP: number,
	MIN_NORMAL: number,
	VALUE_TOKEN: {},
	abs: typeof(math.abs),
	band: typeof(bit32.band),
	bor: typeof(bit32.bor),
	coerce: (Input)->Value,
	coordCmp: (Coord,Coord)->number,
	coordIsZero: (Coord)->boolean,
	coordToNumber: (Coord)->number?,
	floor: typeof(math.floor),
	fromNumber: (value: number) -> Value,
	hasHyperTrusted: (Value)->boolean,
	isApexValue: (any)->boolean,
	isApproximateTrusted: (Value)->boolean,
	isInf: (x: number) -> boolean,
	isNan: (number)->boolean,
	isReciprocalTrusted: (Value)->boolean,
	k_coordSubOne: (Coord)->(Coord,boolean),
	k_withReciprocal: (Value,boolean)->Value,
	log10: typeof(math.log10),
	makeInfinity: (sign: number) -> Value,
	makeNaN: () -> Value,
	makeRawTrusted: (number,number,number,Coord?,Coord?,Coord?,number?)->Value,
	makeZero: () -> Value,
	negTrusted: (Value)->Value,
	normalizeValue: (Value)->Value,
	typeof_: typeof(typeof),
	withApprox: (x: Value) -> Value
}): {
	k_nativeScientificParts: (number)->(number,number),
	log10AbsTrusted: (Value)->Value,
	recipTrustedValue: (Value)->Value,
	toFiniteNumberOrNil: (Value)->number?
}
	local ApexNum = imports.ApexNum
	local COORD_1 = imports.COORD_1
	local COORD_2 = imports.COORD_2
	local EMPTY_COORD = imports.EMPTY_COORD
	local EXP_LIMIT = imports.EXP_LIMIT
	local FLAG_APPROXIMATE = imports.FLAG_APPROXIMATE
	local FLAG_RECIPROCAL = imports.FLAG_RECIPROCAL
	local HUGE = imports.HUGE
	local MAX_NATIVE_EXP = imports.MAX_NATIVE_EXP
	local MIN_NORMAL = imports.MIN_NORMAL
	local VALUE_TOKEN = imports.VALUE_TOKEN
	local abs = imports.abs
	local band = imports.band
	local bor = imports.bor
	local coerce = imports.coerce
	local coordCmp = imports.coordCmp
	local coordIsZero = imports.coordIsZero
	local coordToNumber = imports.coordToNumber
	local floor = imports.floor
	local fromNumber = imports.fromNumber
	local hasHyperTrusted = imports.hasHyperTrusted
	local isApexValue = imports.isApexValue
	local isApproximateTrusted = imports.isApproximateTrusted
	local isInf = imports.isInf
	local isNan = imports.isNan
	local isReciprocalTrusted = imports.isReciprocalTrusted
	local __k_coordSubOne = imports.k_coordSubOne
	local __k_withReciprocal = imports.k_withReciprocal
	local log10 = imports.log10
	local makeInfinity = imports.makeInfinity
	local makeNaN = imports.makeNaN
	local makeRawTrusted = imports.makeRawTrusted
	local makeZero = imports.makeZero
	local negTrusted = imports.negTrusted
	local normalizeValue = imports.normalizeValue
	local typeof_ = imports.typeof_
	local withApprox = imports.withApprox
	local coordSubOne = __k_coordSubOne
	local withReciprocal = __k_withReciprocal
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
		if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD then return x.Sign*m end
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
	return {k_nativeScientificParts = nativeScientificParts, log10AbsTrusted = log10AbsTrusted, recipTrustedValue = recipTrustedValue, toFiniteNumberOrNil = toFiniteNumberOrNil}
end
