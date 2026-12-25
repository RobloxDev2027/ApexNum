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
	EMPTY_COORD: Coord,
	FLAG_RECIPROCAL: number,
	HUGE: typeof(math.huge),
	MAX_SAFE_INTEGER: number,
	abs: typeof(math.abs),
	band: typeof(bit32.band),
	coerce: (Input)->Value,
	floor: typeof(math.floor),
	hasHyperTrusted: (Value)->boolean,
	isApexValue: (any)->boolean,
	isApproximateTrusted: (Value)->boolean,
	isInf: (x: number) -> boolean,
	isNan: (number)->boolean,
	isReciprocalTrusted: (Value)->boolean,
	toFiniteNumberOrNil: (Value)->number?,
	typeof_: typeof(typeof)
}): {
	isIntegerTrusted: (Value)->boolean,
	k_parityTrusted: (Value)->number?
}
	local ApexNum = imports.ApexNum
	local COORD_1 = imports.COORD_1
	local EMPTY_COORD = imports.EMPTY_COORD
	local FLAG_RECIPROCAL = imports.FLAG_RECIPROCAL
	local HUGE = imports.HUGE
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local abs = imports.abs
	local band = imports.band
	local coerce = imports.coerce
	local floor = imports.floor
	local hasHyperTrusted = imports.hasHyperTrusted
	local isApexValue = imports.isApexValue
	local isApproximateTrusted = imports.isApproximateTrusted
	local isInf = imports.isInf
	local isNan = imports.isNan
	local isReciprocalTrusted = imports.isReciprocalTrusted
	local toFiniteNumberOrNil = imports.toFiniteNumberOrNil
	local typeof_ = imports.typeof_
	local function isIntegerTrusted(x: Value): boolean
		if isApproximateTrusted(x) and #x.Rank == 0 then return false end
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
	local function parityTrusted(x: Value): number?
		if isApproximateTrusted(x) and #x.Rank == 0 then return nil end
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
	return {isIntegerTrusted = isIntegerTrusted, k_parityTrusted = parityTrusted}
end
