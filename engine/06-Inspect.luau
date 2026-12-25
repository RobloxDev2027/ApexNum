--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Value = Types.Value
type Input = Types.Input
type NestedInput = Types.NestedInput

-- Component installer
return function(imports: {
	ApexNum: any,
	HUGE: typeof(math.huge),
	NESTED_HYPER_TOKEN: {},
	R: any,
	VALUE_MT: any,
	VALUE_TOKEN: {},
	abs: typeof(math.abs),
	cloneValue: (x: Value) -> Value,
	coerce: (Input)->Value,
	fromNumber: (value: number) -> Value,
	hasHyperTrusted: (Value)->boolean,
	isApexValue: (any)->boolean,
	isApproximateTrusted: (Value)->boolean,
	isInf: (x: number) -> boolean,
	isNan: (number)->boolean,
	isNestedHyperValue: (any)->boolean,
	isReciprocalTrusted: (Value)->boolean,
	k_estimatedValueBytes: (Value)->number,
	typeof_: typeof(typeof)
}): {}
	local ApexNum = imports.ApexNum
	local HUGE = imports.HUGE
	local NESTED_HYPER_TOKEN = imports.NESTED_HYPER_TOKEN
	local R = imports.R
	local VALUE_MT = imports.VALUE_MT
	local VALUE_TOKEN = imports.VALUE_TOKEN
	local abs = imports.abs
	local cloneValue = imports.cloneValue
	local coerce = imports.coerce
	local fromNumber = imports.fromNumber
	local hasHyperTrusted = imports.hasHyperTrusted
	local isApexValue = imports.isApexValue
	local isApproximateTrusted = imports.isApproximateTrusted
	local isInf = imports.isInf
	local isNan = imports.isNan
	local isNestedHyperValue = imports.isNestedHyperValue
	local isReciprocalTrusted = imports.isReciprocalTrusted
	local __k_estimatedValueBytes = imports.k_estimatedValueBytes
	local typeof_ = imports.typeof_
	local estimatedValueBytes = __k_estimatedValueBytes
	-- Predicates / table storage ----------------------------------------------------

	function ApexNum.isApexNum(value: any): boolean
		if typeof_(value) ~= "table" then return false end
		local t = value :: any
		return t.__ApexToken == VALUE_TOKEN and getmetatable(t) == VALUE_MT
	end

	function ApexNum.isNaN(value: any): boolean
		local kind = typeof_(value)
		if kind == "number" then return isNan(value :: number) end
		if kind == "table" then
			local t = value :: any
			if t.__ApexToken == VALUE_TOKEN then return isNan(t.Mag) end
			if t.Length and R.isRow(t) then return false end
			if t.__ApexToken ~= VALUE_TOKEN and t.Op and (ApexNum :: any).Adaptive.isExpression(t) then return false end
			if t.__ApexNestedHyper == true and t.__ApexNestedToken == NESTED_HYPER_TOKEN then return false end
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
			if t.__ApexToken == VALUE_TOKEN then
				local m = t.Mag
				return not isNan(m) and m ~= HUGE
			end
			if t.Length and R.isRow(t) then return true end
			if t.__ApexToken ~= VALUE_TOKEN and t.Op and (ApexNum :: any).Adaptive.isExpression(t) then
				if t.Op == "calc" then return R.provenFinite(t) end
				return t.Op ~= "run" and t.Op ~= "join"
			end
			if t.__ApexNestedHyper == true and t.__ApexNestedToken == NESTED_HYPER_TOKEN then return true end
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

	function ApexNum.isInfinity(value: NestedInput): boolean
		if type(value) == "table" and (value :: any).__ApexToken ~= VALUE_TOKEN and (isNestedHyperValue(value) or R.isRow(value)) then return false end
		if typeof_(value) == "number" then return isInf(value :: number) end
		if isApexValue(value) then return (value :: Value).Mag == HUGE end
		return coerce(value :: Input).Mag == HUGE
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
			if t.__ApexToken == VALUE_TOKEN then return hasHyperTrusted(t :: Value) end
			if t.__ApexNestedHyper == true and t.__ApexNestedToken == NESTED_HYPER_TOKEN then return true end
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
	return {}
end
