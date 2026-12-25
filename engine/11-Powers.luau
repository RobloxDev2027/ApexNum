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
	EXP_LIMIT: number,
	FLAG_APPROXIMATE: number,
	FLAG_RECIPROCAL: number,
	FLOAT_EPSILON: number,
	HUGE: typeof(math.huge),
	INV_LN10: number,
	LN10: number,
	LOG10_EXP_LIMIT: number,
	MAX_SAFE_INTEGER: number,
	MIN_NORMAL: number,
	RANK2_VALUE: Value,
	RANK3_VALUE: Value,
	VALUE_TOKEN: {},
	abs: typeof(math.abs),
	absCmp: (Value,Value)->number,
	absTrusted: (Value)->Value,
	addTrusted: (Value,Value,boolean)->Value,
	bor: typeof(bit32.bor),
	boxResult: (number)->Value,
	cloneValue: (x: Value) -> Value,
	cmpTrusted: (Value,Value)->number,
	coerce: (Input)->Value,
	floor: typeof(math.floor),
	fromNumber: (value: number) -> Value,
	isApproximateTrusted: (Value)->boolean,
	isInf: (x: number) -> boolean,
	isIntegerTrusted: (Value)->boolean,
	isNan: (number)->boolean,
	isReciprocalTrusted: (Value)->boolean,
	k_LOG10_2: number,
	k_VALUE_HALF: Value,
	k_VALUE_INV_LN10: Value,
	k_VALUE_LOG10_2: Value,
	k_VALUE_LOG2_10: Value,
	k_VALUE_THIRD: Value,
	k_applyResultSign: (Value,number)->Value,
	k_divTrusted: (Value,Value)->Value,
	k_expMinusOne: (number)->number,
	k_parityTrusted: (Value)->number?,
	k_pow10NativeValue: (number)->Value,
	k_pow10TrustedValue: (Value)->Value,
	log10AbsTrusted: (Value)->Value,
	log1pStable: (number)->number,
	makeInfinity: (sign: number) -> Value,
	makeNaN: () -> Value,
	makeOne: () -> Value,
	makeRawTrusted: (number,number,number,Coord?,Coord?,Coord?,number?)->Value,
	makeZero: () -> Value,
	max: typeof(math.max),
	min: typeof(math.min),
	mulTrusted: (Value,Value)->Value,
	negTrusted: (Value)->Value,
	recipTrustedValue: (Value)->Value,
	sameAbsCore: (Value,Value)->boolean,
	sameCore: (Value,Value)->boolean,
	toFiniteNumberOrNil: (Value)->number?,
	typeof_: typeof(typeof),
	withApprox: (x: Value) -> Value,
	withApproxFrom1: (Value,Value)->Value,
	withApproxFrom2: (Value,Value,Value)->Value
}): {
	k_powTrusted: (Value,Value)->Value,
	powNativeExponentTrusted: (Value,number)->Value
}
	local ApexNum = imports.ApexNum
	local COORD_1 = imports.COORD_1
	local EMPTY_COORD = imports.EMPTY_COORD
	local EXP_LIMIT = imports.EXP_LIMIT
	local FLAG_APPROXIMATE = imports.FLAG_APPROXIMATE
	local FLAG_RECIPROCAL = imports.FLAG_RECIPROCAL
	local FLOAT_EPSILON = imports.FLOAT_EPSILON
	local HUGE = imports.HUGE
	local INV_LN10 = imports.INV_LN10
	local LN10 = imports.LN10
	local LOG10_EXP_LIMIT = imports.LOG10_EXP_LIMIT
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local MIN_NORMAL = imports.MIN_NORMAL
	local RANK2_VALUE = imports.RANK2_VALUE
	local RANK3_VALUE = imports.RANK3_VALUE
	local VALUE_TOKEN = imports.VALUE_TOKEN
	local abs = imports.abs
	local absCmp = imports.absCmp
	local absTrusted = imports.absTrusted
	local addTrusted = imports.addTrusted
	local bor = imports.bor
	local boxResult = imports.boxResult
	local cloneValue = imports.cloneValue
	local cmpTrusted = imports.cmpTrusted
	local coerce = imports.coerce
	local floor = imports.floor
	local fromNumber = imports.fromNumber
	local isApproximateTrusted = imports.isApproximateTrusted
	local isInf = imports.isInf
	local isIntegerTrusted = imports.isIntegerTrusted
	local isNan = imports.isNan
	local isReciprocalTrusted = imports.isReciprocalTrusted
	local __k_LOG10_2 = imports.k_LOG10_2
	local __k_VALUE_HALF = imports.k_VALUE_HALF
	local __k_VALUE_INV_LN10 = imports.k_VALUE_INV_LN10
	local __k_VALUE_LOG10_2 = imports.k_VALUE_LOG10_2
	local __k_VALUE_LOG2_10 = imports.k_VALUE_LOG2_10
	local __k_VALUE_THIRD = imports.k_VALUE_THIRD
	local __k_applyResultSign = imports.k_applyResultSign
	local __k_divTrusted = imports.k_divTrusted
	local __k_expMinusOne = imports.k_expMinusOne
	local __k_parityTrusted = imports.k_parityTrusted
	local __k_pow10NativeValue = imports.k_pow10NativeValue
	local __k_pow10TrustedValue = imports.k_pow10TrustedValue
	local log10AbsTrusted = imports.log10AbsTrusted
	local log1pStable = imports.log1pStable
	local makeInfinity = imports.makeInfinity
	local makeNaN = imports.makeNaN
	local makeOne = imports.makeOne
	local makeRawTrusted = imports.makeRawTrusted
	local makeZero = imports.makeZero
	local max = imports.max
	local min = imports.min
	local mulTrusted = imports.mulTrusted
	local negTrusted = imports.negTrusted
	local recipTrustedValue = imports.recipTrustedValue
	local sameAbsCore = imports.sameAbsCore
	local sameCore = imports.sameCore
	local toFiniteNumberOrNil = imports.toFiniteNumberOrNil
	local typeof_ = imports.typeof_
	local withApprox = imports.withApprox
	local withApproxFrom1 = imports.withApproxFrom1
	local withApproxFrom2 = imports.withApproxFrom2
	local LOG10_2 = __k_LOG10_2
	local VALUE_HALF = __k_VALUE_HALF
	local VALUE_INV_LN10 = __k_VALUE_INV_LN10
	local VALUE_LOG10_2 = __k_VALUE_LOG10_2
	local VALUE_LOG2_10 = __k_VALUE_LOG2_10
	local VALUE_THIRD = __k_VALUE_THIRD
	local applyResultSign = __k_applyResultSign
	local divTrusted = __k_divTrusted
	local expMinusOne = __k_expMinusOne
	local parityTrusted = __k_parityTrusted
	local pow10NativeValue = __k_pow10NativeValue
	local pow10TrustedValue = __k_pow10TrustedValue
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
		if a.Layer == COORD_1 and a.Rank == EMPTY_COORD and a.Mag > 309 and math.abs(p) < EXP_LIMIT then
			local factor = p
			local e = a.Mag*factor
			if math.abs(e) > 308 and math.abs(e) < HUGE then
				local flags = if e < 0 then bit32.bxor(a.Flags,FLAG_RECIPROCAL) else a.Flags
				if p ~= floor(p) or (math.abs(e)>MAX_SAFE_INTEGER and math.abs(p) ~= 2) then flags = bor(flags,FLAG_APPROXIMATE) end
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
		if a.Layer == COORD_1 and a.Mag > 309 and p.Layer == EMPTY_COORD and p.Rank == EMPTY_COORD and p.Flags == 0 and p.Mag <= MAX_SAFE_INTEGER then
			return powNativeExponentTrusted(a,p.Mag*p.Sign)
		end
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
			if e > 308 and e < HUGE then return makeRawTrusted(1,x.Flags,e,COORD_1) end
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
			if e > 308 and e < HUGE then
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
				return boxResult(squared)
			end
			return powTrusted(fromNumber(n), RANK2_VALUE)
		end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if x.Sign == 0 and x.Mag == 0 then return makeZero() end
		if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and x.Mag < EXP_LIMIT then
			return boxResult(x.Mag*x.Mag)
		end
		if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag > 309 then
			local e = x.Mag * (2)
			if e > 308 and e < HUGE then return makeRawTrusted(1,x.Flags,e,COORD_1) end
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
			if e > 308 and e < HUGE then return makeRawTrusted(x.Sign,if e > MAX_SAFE_INTEGER then bor(x.Flags,FLAG_APPROXIMATE) else x.Flags,e,COORD_1) end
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

		if type(a) == "table" and type(b) == "table" and a.__ApexToken == VALUE_TOKEN and b.__ApexToken == VALUE_TOKEN
			and a.Flags == 0 and b.Flags == 0 and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD
			and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD and b.Sign ~= 0 and a.Mag < HUGE and b.Mag < HUGE then
			local x,y = a.Mag*a.Sign,b.Mag*b.Sign
			local r = math.fmod(x,y)
			if r ~= 0 and (r < 0) ~= (y < 0) then r += y end
			return fromNumber(r)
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
		if isApproximateTrusted(ax) and ax.Layer == COORD_1 and not isReciprocalTrusted(ax)
			and ax.Mag >= LOG10_EXP_LIMIT and bx.Layer == EMPTY_COORD and bx.Rank == EMPTY_COORD and bx.Mag <= MAX_SAFE_INTEGER then
			return makeNaN()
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
		if type(a) == "table" and type(b) == "table" and a.__ApexToken == VALUE_TOKEN and b.__ApexToken == VALUE_TOKEN
			and a.Flags == 0 and b.Flags == 0 and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD
			and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD and b.Sign ~= 0 and a.Mag < HUGE and b.Mag < HUGE then
			local x,y = a.Mag*a.Sign,b.Mag*b.Sign
			return fromNumber(math.fmod(x,y))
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
		if isApproximateTrusted(ax) and ax.Layer == COORD_1 and not isReciprocalTrusted(ax)
			and ax.Mag >= LOG10_EXP_LIMIT and bx.Layer == EMPTY_COORD and bx.Rank == EMPTY_COORD and bx.Mag <= MAX_SAFE_INTEGER then
			return makeNaN()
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
		if type(a) == "table" and type(b) == "table" and a.__ApexToken == VALUE_TOKEN and b.__ApexToken == VALUE_TOKEN
			and a.Flags == 0 and b.Flags == 0 and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD
			and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD and b.Sign ~= 0 and a.Mag < HUGE and b.Mag < HUGE then
			local x,y = a.Mag*a.Sign,b.Mag*b.Sign
			return ApexNum.divmod(x,y)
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
		if isApproximateTrusted(ax) and ax.Layer == COORD_1 and not isReciprocalTrusted(ax)
			and ax.Mag >= LOG10_EXP_LIMIT and bx.Layer == EMPTY_COORD and bx.Rank == EMPTY_COORD and bx.Mag <= MAX_SAFE_INTEGER then
			return makeNaN(),makeNaN()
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
		local function integerKernel(value: Input): number?
			local n: number?
			if type(value) == "number" then n = value
			elseif type(value) == "table" and value.__ApexToken == VALUE_TOKEN and value.Flags == 0 and value.Layer == EMPTY_COORD and value.Rank == EMPTY_COORD then
				local mag = value.Mag
				return if mag <= MAX_SAFE_INTEGER and mag == floor(mag) then mag else nil
			else
				local x = coerce(value)
				if isApproximateTrusted(x) then return nil end
				n = toFiniteNumberOrNil(x)
			end
			if not n or abs(n) > MAX_SAFE_INTEGER or n ~= floor(n) then return nil end
			return abs(n)
		end
		local integer: typeof(integerKernel)
		integer = integerKernel
		local function gcd(x: number,y: number): number
			while y ~= 0 do x,y = y,math.fmod(x,y) end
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
		if type(value) == "table" and type(degree) == "table" and value.__ApexToken == VALUE_TOKEN and degree.__ApexToken == VALUE_TOKEN
			and value.Flags == 0 and degree.Flags == 0 and value.Rank == EMPTY_COORD and degree.Rank == EMPTY_COORD
			and value.Layer == EMPTY_COORD and degree.Layer == EMPTY_COORD and degree.Mag < HUGE and value.Mag < HUGE then
			return ApexNum.root(value.Sign*value.Mag,degree.Sign*degree.Mag)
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

		-- Divide the stored exponent once. Multiplying by a rounded reciprocal can lose whole decades.
		if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag > 308 and d.Layer == EMPTY_COORD and d.Rank == EMPTY_COORD and d.Flags == 0 then
			if x.Sign < 0 and (d.Mag ~= floor(d.Mag) or d.Mag%2 ~= 1) then return makeNaN() end
			local e = x.Mag/d.Mag
			if e > 308 then
				local flags = if d.Sign < 0 then bit32.bxor(x.Flags,FLAG_RECIPROCAL) else x.Flags
				if math.fmod(x.Mag,d.Mag) ~= 0 then flags = bor(flags,FLAG_APPROXIMATE) end
				return makeRawTrusted(x.Sign,flags,e,COORD_1)
			end
			local signed = if isReciprocalTrusted(x) then -d.Sign*e else d.Sign*e
			local result = applyResultSign(pow10NativeValue(signed),x.Sign)
			return if math.fmod(x.Mag,d.Mag) ~= 0 then withApprox(result) else withApproxFrom1(result,x)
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
		if type(a) == "table" and type(b) == "table" and type(alpha) == "number" and a.__ApexToken == VALUE_TOKEN and b.__ApexToken == VALUE_TOKEN and a.Flags == 0 and b.Flags == 0 and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD then
			a,b = a.Sign*a.Mag,b.Sign*b.Mag
		end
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
		if type(a) == "table" and type(b) == "table" and type(value) == "number" and a.__ApexToken == VALUE_TOKEN and b.__ApexToken == VALUE_TOKEN and a.Flags == 0 and b.Flags == 0 and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD then
			a,b = a.Sign*a.Mag,b.Sign*b.Mag
		end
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
	return {k_powTrusted = powTrusted, powNativeExponentTrusted = powNativeExponentTrusted}
end
