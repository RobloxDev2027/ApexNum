--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Coord = Types.Coord
type Value = Types.Value
type API = Types.API

-- Component installer
return function(imports: {
	ApexNum: any,
	EMPTY_COORD: Coord,
	EXP_LIMIT: number,
	HUGE: typeof(math.huge),
	MIN_NORMAL: number,
	RANK2_VALUE: Value,
	RANK3_VALUE: Value,
	abs: typeof(math.abs),
	addTrusted: (Value,Value,boolean)->Value,
	boxResult: (number)->Value,
	cmpTrusted: (Value,Value)->number,
	coordFromNumber: (number)->Coord,
	floor: typeof(math.floor),
	fromNumber: (value: number) -> Value,
	isNan: (number)->boolean,
	isReciprocalTrusted: (Value)->boolean,
	k_RANK4_VALUE: Value,
	k_VALUE_LN10: Value,
	k_continuousArrowTrusted: (Value,Value,Value,number)->Value,
	k_divTrusted: (Value,Value)->Value,
	k_exactProduct: (number,number)->boolean,
	k_integerArrowTrusted: (Value,Value,Value)->Value,
	k_pow10TrustedValue: (Value)->Value,
	k_powTrusted: (Value,Value)->Value,
	k_roundedBox: (number)->Value,
	log10AbsTrusted: (Value)->Value,
	makeInfinity: (sign: number) -> Value,
	makeNaN: () -> Value,
	makeRawTrusted: (number,number,number,Coord?,Coord?,Coord?,number?)->Value,
	mulTrusted: (Value,Value)->Value,
	powNativeExponentTrusted: (Value,number)->Value,
	withApproxFrom1: (Value,Value)->Value
}): {}
	local ApexNum = imports.ApexNum
	local EMPTY_COORD = imports.EMPTY_COORD
	local EXP_LIMIT = imports.EXP_LIMIT
	local HUGE = imports.HUGE
	local MIN_NORMAL = imports.MIN_NORMAL
	local RANK2_VALUE = imports.RANK2_VALUE
	local RANK3_VALUE = imports.RANK3_VALUE
	local abs = imports.abs
	local addTrusted = imports.addTrusted
	local boxResult = imports.boxResult
	local cmpTrusted = imports.cmpTrusted
	local coordFromNumber = imports.coordFromNumber
	local floor = imports.floor
	local fromNumber = imports.fromNumber
	local isNan = imports.isNan
	local isReciprocalTrusted = imports.isReciprocalTrusted
	local __k_RANK4_VALUE = imports.k_RANK4_VALUE
	local __k_VALUE_LN10 = imports.k_VALUE_LN10
	local __k_continuousArrowTrusted = imports.k_continuousArrowTrusted
	local __k_divTrusted = imports.k_divTrusted
	local __k_exactProduct = imports.k_exactProduct
	local __k_integerArrowTrusted = imports.k_integerArrowTrusted
	local __k_pow10TrustedValue = imports.k_pow10TrustedValue
	local __k_powTrusted = imports.k_powTrusted
	local __k_roundedBox = imports.k_roundedBox
	local log10AbsTrusted = imports.log10AbsTrusted
	local makeInfinity = imports.makeInfinity
	local makeNaN = imports.makeNaN
	local makeRawTrusted = imports.makeRawTrusted
	local mulTrusted = imports.mulTrusted
	local powNativeExponentTrusted = imports.powNativeExponentTrusted
	local withApproxFrom1 = imports.withApproxFrom1
	local RANK4_VALUE = __k_RANK4_VALUE
	local VALUE_LN10 = __k_VALUE_LN10
	local continuousArrowTrusted = __k_continuousArrowTrusted
	local divTrusted = __k_divTrusted
	local integerArrowTrusted = __k_integerArrowTrusted
	local pow10TrustedValue = __k_pow10TrustedValue
	local powTrusted = __k_powTrusted
	local roundedBox = __k_roundedBox
	local exactProduct = __k_exactProduct
	-- Trusted zero-dispatch surface for hot loops. These functions intentionally do
	-- not coerce or validate Value operands. Use the normal API at trust boundaries.
	ApexNum.Fast = {
		TRUSTED_VALUES_ONLY = true,
		add = function(a: Value,b: Value): Value
			if a.Flags == 0 and b.Flags == 0 and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD then
				local z = (a.Mag*a.Sign)+(b.Mag*b.Sign)
				if abs(z) < HUGE then
					local x,y = a.Mag*a.Sign,b.Mag*b.Sign
					local t = z-x
					if (x-(z-t))+(y-t) ~= 0 then return roundedBox(z) end
					return boxResult(z)
				end
			end
			return addTrusted(a,b,false)
		end,
		sub = function(a: Value,b: Value): Value
			if a.Flags == 0 and b.Flags == 0 and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD then
				local z = (a.Mag*a.Sign)-(b.Mag*b.Sign)
				if abs(z) < HUGE then
					local x,y = a.Mag*a.Sign,-b.Mag*b.Sign
					local t = z-x
					if (x-(z-t))+(y-t) ~= 0 then return roundedBox(z) end
					return boxResult(z)
				end
			end
			return addTrusted(a,b,true)
		end,
		mul = function(a: Value,b: Value): Value
			if a.Flags == 0 and b.Flags == 0 and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD then
				local z = (a.Mag*a.Sign)*(b.Mag*b.Sign)
				if abs(z) < HUGE and abs(z) >= MIN_NORMAL then return if exactProduct(a.Mag,b.Mag) then boxResult(z) else roundedBox(z) end
			end
			return mulTrusted(a,b)
		end,
		div = function(a: Value,b: Value): Value
			if a.Flags == 0 and b.Flags == 0 and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD and b.Sign ~= 0 then
				local z = (a.Mag*a.Sign)/(b.Mag*b.Sign)
				if abs(z) < HUGE and abs(z) >= MIN_NORMAL then return if abs(z)*b.Mag==a.Mag and exactProduct(z,b.Mag) then boxResult(z) else roundedBox(z) end
			end
			return divTrusted(a,b)
		end,
		addNumber = ApexNum.add, subNumber = ApexNum.sub, mulNumber = function(a: Value,n: number): Value
			if a.Flags == 0 and a.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD then
				local z = a.Sign*a.Mag*n
				if abs(z) >= MIN_NORMAL and abs(z) < HUGE then return if exactProduct(a.Mag,n) then boxResult(z) else roundedBox(z) end
			end
			return ApexNum.mul(a,n)
		end, divNumber = ApexNum.div,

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
		cmp = cmpTrusted,
		eq = function(x: Value,y: Value): boolean return cmpTrusted(x,y) == 0 end,
		lt = function(x: Value,y: Value): boolean return cmpTrusted(x,y) < 0 end,
		gt = function(x: Value,y: Value): boolean return cmpTrusted(x,y) > 0 end,

		format = function(a: Value, places: number?, maxChars: number?): string return ApexNum.formatStandard(a,places,maxChars) end,
		formatDefault = function(a: Value): string return ApexNum.formatStandard(a) end,
		tetr = function(base: Value, height: Value): Value
			if base.Flags == 0 and height.Flags == 0 and base.Layer == EMPTY_COORD and height.Layer == EMPTY_COORD and base.Rank == EMPTY_COORD and height.Rank == EMPTY_COORD and base.Sign > 0 and height.Sign > 0 and base.Mag > 1 and base.Mag < EXP_LIMIT and height.Mag >= 2 and height.Mag < EXP_LIMIT and height.Mag == floor(height.Mag) then
				if base.Mag == 10 then return makeRawTrusted(1,0,1e10,coordFromNumber(height.Mag-2)) end
				return integerArrowTrusted(base,RANK2_VALUE,height)
			end
			return continuousArrowTrusted(base, RANK2_VALUE, height, 0)
		end,
		pent = function(base: Value, height: Value): Value
			if base.Flags == 0 and height.Flags == 0 and base.Layer == EMPTY_COORD and height.Layer == EMPTY_COORD and base.Rank == EMPTY_COORD and height.Rank == EMPTY_COORD and base.Sign > 0 and height.Sign > 0 and base.Mag > 1 and base.Mag < EXP_LIMIT and height.Mag >= 2 and height.Mag < EXP_LIMIT and height.Mag == floor(height.Mag) then
				return ApexNum.pent(base.Mag,height.Mag)
			end
			return continuousArrowTrusted(base, RANK3_VALUE, height, 0)
		end,
		hex = function(base: Value, height: Value): Value
			if base.Flags == 0 and height.Flags == 0 and base.Layer == EMPTY_COORD and height.Layer == EMPTY_COORD and base.Rank == EMPTY_COORD and height.Rank == EMPTY_COORD and base.Sign > 0 and height.Sign > 0 and base.Mag > 1 and base.Mag < EXP_LIMIT and height.Mag >= 2 and height.Mag < EXP_LIMIT and height.Mag == floor(height.Mag) then
				return ApexNum.hex(base.Mag,height.Mag)
			end
			return continuousArrowTrusted(base, RANK4_VALUE, height, 0)
		end,
	}
	return {}
end
