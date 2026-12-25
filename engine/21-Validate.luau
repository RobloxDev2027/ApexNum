--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Coord = Types.Coord
type Value = Types.Value
type Input = Types.Input
type NestedInput = Types.NestedInput
type Expression = Types.Expression

-- Component installer
return function(imports: {
	ApexNum: any,
	COORD_2: Coord,
	FLAG_RECIPROCAL: number,
	HUGE: typeof(math.huge),
	MAX_SAFE_INTEGER: number,
	R: any,
	VALID_FLAG_MASK: number,
	VALUE_MT: any,
	VALUE_TOKEN: {},
	band: typeof(bit32.band),
	coerce: (Input)->Value,
	coordCmp: (Coord,Coord)->number,
	coordEqual: (Coord,Coord)->boolean,
	floor: typeof(math.floor),
	isInf: (x: number) -> boolean,
	isNan: (number)->boolean,
	isNestedHyperValue: (any)->boolean,
	k_collapseCoordPair: (number,number)->number?,
	tisfrozen: typeof(table.isfrozen),
	tostring_: typeof(tostring),
	typeof_: typeof(typeof)
}): {}
	local ApexNum = imports.ApexNum
	local COORD_2 = imports.COORD_2
	local FLAG_RECIPROCAL = imports.FLAG_RECIPROCAL
	local HUGE = imports.HUGE
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local R = imports.R
	local VALID_FLAG_MASK = imports.VALID_FLAG_MASK
	local VALUE_MT = imports.VALUE_MT
	local VALUE_TOKEN = imports.VALUE_TOKEN
	local band = imports.band
	local coerce = imports.coerce
	local coordCmp = imports.coordCmp
	local coordEqual = imports.coordEqual
	local floor = imports.floor
	local isInf = imports.isInf
	local isNan = imports.isNan
	local isNestedHyperValue = imports.isNestedHyperValue
	local __k_collapseCoordPair = imports.k_collapseCoordPair
	local tisfrozen = imports.tisfrozen
	local tostring_ = imports.tostring_
	local typeof_ = imports.typeof_
	local collapseCoordPair = __k_collapseCoordPair
	-- Validation / diagnostics ------------------------------------------------------

	local function coordInvariant(c: any, name: string, deep: boolean): (boolean, string?)
		if typeof_(c) ~= "table" then return false, name .. "-not-table" end
		if not tisfrozen(c) then return false, name .. "-not-frozen" end

		if R.data[c] then return true,nil end
		if getmetatable(c :: any) ~= nil then return false,name.."-metatable" end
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
		-- Canonicalization starts at the tail. If this pair cannot collapse, no prefix changes.
		if deep and len > 1 and collapseCoordPair(c[len-1],c[len]) ~= nil then return false,name.."-noncanonical" end
		return true, nil
	end

	function ApexNum.validate(value: any, deep: boolean?): (boolean, string?)
		if typeof_(value) ~= "table" then return false, "not-table" end
		if getmetatable(value) ~= VALUE_MT then return false,"foreign-metatable" end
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
		if rankEmpty and #x.Layer == 0 then
			if mag < 1 or mag > MAX_SAFE_INTEGER then return false,"noncanonical-magnitude" end
			if mag == 1 and band(x.Flags,FLAG_RECIPROCAL) ~= 0 then return false,"reciprocal-unit" end
		end
		if rankEmpty then
			if #x.Count > 0 or x.Phase ~= 0 then return false, "rank-count-phase-mismatch" end
		else
			if coordCmp(x.Rank,COORD_2) < 0 then return false,"invalid-hyper-rank" end
			if #x.Count == 0 and x.Phase == 0 then return false, "noncanonical-hyper-height-one" end
		end

		return true, nil
	end

	function ApexNum.fromTable(value: any): (Value?,string?)
		local ok,why = ApexNum.validate(value,true)
		if not ok then return nil,why end
		return ApexNum.clone(value),nil
	end
	function ApexNum.assertValid(value: any, deep: boolean?): Value
		local ok, reason = ApexNum.validate(value, deep)
		if not ok then error("Invalid ApexNum: " .. tostring_(reason), 2) end
		return value :: Value
	end

	function ApexNum.structuralEq(a: NestedInput | Expression, b: NestedInput | Expression): boolean
		if type(a) == "table" and (a :: any).__ApexToken ~= VALUE_TOKEN or type(b) == "table" and (b :: any).__ApexToken ~= VALUE_TOKEN then
			local G = (ApexNum :: any).Adaptive
			if G.isExpression(a) or G.isExpression(b) then
				if not G.isExpression(a) or not G.isExpression(b) then return false end
				local equal = R.graphEqual(a,b)
				if equal == nil then error("Graph comparison work budget exceeded",2) end
				return equal
			end
			if R.isRow(a) or R.isRow(b) then return R.isRow(a) and R.isRow(b) and R.sameRow(a,b) end
			if isNestedHyperValue(a) or isNestedHyperValue(b) then return isNestedHyperValue(a) and isNestedHyperValue(b) and R.expression(a) == R.expression(b) end
		end
		local x = coerce(a :: Input)
		local y = coerce(b :: Input)
		if x == y then return true end
		if x.Sign ~= y.Sign or x.Flags ~= y.Flags or x.Phase ~= y.Phase then return false end
		if x.Mag ~= y.Mag then
			if not (isNan(x.Mag) and isNan(y.Mag)) then return false end
		end
		return coordEqual(x.Layer, y.Layer)
			and coordEqual(x.Rank, y.Rank)
			and coordEqual(x.Count, y.Count)
	end
	return {}
end
