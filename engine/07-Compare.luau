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
	EMPTY_COORD: Coord,
	EXP_LIMIT: number,
	FLAG_RECIPROCAL: number,
	HUGE: typeof(math.huge),
	MAX_NATIVE_EXP: number,
	VALUE_TOKEN: {},
	abs: typeof(math.abs),
	absTrusted: (Value)->Value,
	band: typeof(bit32.band),
	cloneValue: (x: Value) -> Value,
	coerce: (Input)->Value,
	coordCmp: (Coord,Coord)->number,
	fromNumber: (value: number) -> Value,
	isApexValue: (any)->boolean,
	isNan: (number)->boolean,
	isReciprocalTrusted: (Value)->boolean,
	makeNaN: () -> Value,
	negTrusted: (Value)->Value,
	typeof_: typeof(typeof)
}): {
	absCmp: (Value,Value)->number,
	cmpTrusted: (Value,Value)->number,
	k_coreCmp: (Value,Value)->number,
	sameAbsCore: (Value,Value)->boolean,
	sameCore: (Value,Value)->boolean
}
	local ApexNum = imports.ApexNum
	local EMPTY_COORD = imports.EMPTY_COORD
	local EXP_LIMIT = imports.EXP_LIMIT
	local FLAG_RECIPROCAL = imports.FLAG_RECIPROCAL
	local HUGE = imports.HUGE
	local MAX_NATIVE_EXP = imports.MAX_NATIVE_EXP
	local VALUE_TOKEN = imports.VALUE_TOKEN
	local abs = imports.abs
	local absTrusted = imports.absTrusted
	local band = imports.band
	local cloneValue = imports.cloneValue
	local coerce = imports.coerce
	local coordCmp = imports.coordCmp
	local fromNumber = imports.fromNumber
	local isApexValue = imports.isApexValue
	local isNan = imports.isNan
	local isReciprocalTrusted = imports.isReciprocalTrusted
	local makeNaN = imports.makeNaN
	local negTrusted = imports.negTrusted
	local typeof_ = imports.typeof_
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
		-- Adjacent exponential layers overlap when the lower exponent itself exceeds 2^53.
		if #a.Layer == 1 and #b.Layer == 1 and a.Layer[1] ~= b.Layer[1] then
			local lower,higher,order = a,b,1
			if a.Layer[1] > b.Layer[1] then lower,higher,order = b,a,-1 end
			if lower.Mag >= EXP_LIMIT and higher.Layer[1]-lower.Layer[1] == 1 and higher.Mag <= MAX_NATIVE_EXP then
				local expanded = 10^higher.Mag
				if lower.Mag == expanded then return 0 end
				return if lower.Mag > expanded then order else -order
			end
		end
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
		if isNan(a.Mag) or isNan(b.Mag) then return 0/0 end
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
		if a.Sign ~= b.Sign or isReciprocalTrusted(a) ~= isReciprocalTrusted(b) or a.Phase ~= b.Phase then return false end
		return coreCmp(a,b) == 0
	end

	local function sameAbsCore(a: Value, b: Value): boolean
		if isReciprocalTrusted(a) ~= isReciprocalTrusted(b) or a.Phase ~= b.Phase then return false end
		return coreCmp(a,b) == 0
	end

	-- Use structural ordering for boxed reciprocals. Inverting twice can erase one ULP.
	local function compareInputs(a: Input, b: Input): number
		if type(a) == "number" and type(b) == "number" then
			if a == b then return 0 end
			if a > b then return 1 end
			return if a < b then -1 else 0/0
		end
		local x = if type(a) == "table" and a.__ApexToken == VALUE_TOKEN then a else coerce(a)
		local y = if type(b) == "table" and b.__ApexToken == VALUE_TOKEN then b else coerce(b)
		if x == y then return if x.Mag == x.Mag then 0 else 0/0 end
		if x.Flags == 0 and y.Flags == 0 and x.Layer == EMPTY_COORD and y.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and y.Rank == EMPTY_COORD then
			local m,n = x.Sign*x.Mag,y.Sign*y.Mag
			if m == n then return 0 end
			if m > n then return 1 end
			return if m < n then -1 else 0/0
		end
		return cmpTrusted(x,y)
	end
	ApexNum.cmp = compareInputs
	function ApexNum.eq(a: Input,b: Input): boolean return compareInputs(a,b) == 0 end
	function ApexNum.neq(a: Input,b: Input): boolean return compareInputs(a,b) ~= 0 end
	function ApexNum.lt(a: Input,b: Input): boolean return compareInputs(a,b) < 0 end
	function ApexNum.lte(a: Input,b: Input): boolean return compareInputs(a,b) <= 0 end
	function ApexNum.gt(a: Input,b: Input): boolean return compareInputs(a,b) > 0 end
	function ApexNum.gte(a: Input,b: Input): boolean return compareInputs(a,b) >= 0 end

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
	return {absCmp = absCmp, cmpTrusted = cmpTrusted, k_coreCmp = coreCmp, sameAbsCore = sameAbsCore, sameCore = sameCore}
end
