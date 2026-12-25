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
	COORD_2: Coord,
	EMPTY_COORD: Coord,
	EXP_LIMIT: number,
	FLAG_APPROXIMATE: number,
	HUGE: typeof(math.huge),
	INV_LN10: number,
	MAX_SAFE_INTEGER: number,
	MIN_NORMAL: number,
	VALUE_TOKEN: {},
	abs: typeof(math.abs),
	absTrusted: (Value)->Value,
	bor: typeof(bit32.bor),
	boxResult: (number)->Value,
	ceil: typeof(math.ceil),
	cloneValue: (x: Value) -> Value,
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
	isIntegerTrusted: (Value)->boolean,
	isNan: (number)->boolean,
	isReciprocalTrusted: (Value)->boolean,
	k_MAX_EXPLICIT_ITERATIONS: number,
	k_coordAddSmall: (Coord,number)->(Coord,boolean),
	k_coordSubSmall: (Coord,number)->(Coord,boolean),
	k_pow10NativeValue: (number)->Value,
	log1pStable: (number)->number,
	makeInfinity: (sign: number) -> Value,
	makeNaN: () -> Value,
	makeOne: () -> Value,
	makeRawTrusted: (number,number,number,Coord?,Coord?,Coord?,number?)->Value,
	makeZero: () -> Value,
	min: typeof(math.min),
	negTrusted: (Value)->Value,
	normalizeValue: (Value)->Value,
	toFiniteNumberOrNil: (Value)->number?,
	typeof_: typeof(typeof),
	withApprox: (x: Value) -> Value,
	withApproxFrom1: (Value,Value)->Value
}): {}
	local ApexNum = imports.ApexNum
	local COORD_2 = imports.COORD_2
	local EMPTY_COORD = imports.EMPTY_COORD
	local EXP_LIMIT = imports.EXP_LIMIT
	local FLAG_APPROXIMATE = imports.FLAG_APPROXIMATE
	local HUGE = imports.HUGE
	local INV_LN10 = imports.INV_LN10
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local MIN_NORMAL = imports.MIN_NORMAL
	local VALUE_TOKEN = imports.VALUE_TOKEN
	local abs = imports.abs
	local absTrusted = imports.absTrusted
	local bor = imports.bor
	local boxResult = imports.boxResult
	local ceil = imports.ceil
	local cloneValue = imports.cloneValue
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
	local isIntegerTrusted = imports.isIntegerTrusted
	local isNan = imports.isNan
	local isReciprocalTrusted = imports.isReciprocalTrusted
	local __k_MAX_EXPLICIT_ITERATIONS = imports.k_MAX_EXPLICIT_ITERATIONS
	local __k_coordAddSmall = imports.k_coordAddSmall
	local __k_coordSubSmall = imports.k_coordSubSmall
	local __k_pow10NativeValue = imports.k_pow10NativeValue
	local log1pStable = imports.log1pStable
	local makeInfinity = imports.makeInfinity
	local makeNaN = imports.makeNaN
	local makeOne = imports.makeOne
	local makeRawTrusted = imports.makeRawTrusted
	local makeZero = imports.makeZero
	local min = imports.min
	local negTrusted = imports.negTrusted
	local normalizeValue = imports.normalizeValue
	local toFiniteNumberOrNil = imports.toFiniteNumberOrNil
	local typeof_ = imports.typeof_
	local withApprox = imports.withApprox
	local withApproxFrom1 = imports.withApproxFrom1
	local MAX_EXPLICIT_ITERATIONS = __k_MAX_EXPLICIT_ITERATIONS
	local coordAddSmall = __k_coordAddSmall
	local coordSubSmall = __k_coordSubSmall
	local pow10NativeValue = __k_pow10NativeValue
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
		-- log Gamma(1+t) near either positive zero. Avoid cancelling Lanczos terms.
		local t0 = if z < 1.5 then z-1 else z-2
		if abs(t0) <= 0.01 then
			local poly = 0.125509669524743 - t0*0.11133426586956469
			poly = 0.1695571769974082 + t0*(-0.144049896768846 + t0*poly)
			poly = 0.270580808427785 + t0*(-0.207385551028674 + t0*poly)
			poly = 0.8224670334241132 + t0*(-0.4006856343865314 + t0*poly)
			local result = t0*(-0.5772156649015329 + t0*poly)
			return if z < 1.5 then result else result+log1pStable(t0)
		end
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

	ApexNum.factorial = nil :: any -- forward declaration for gamma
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

	-- Factorial ratios use the same code for native and boxed integers.
	local function stirlingTail(n: number): number
		local inv = 1/n
		local z = inv*inv
		return inv*(1/12+z*(-1/360+z*(1/1260+z*(-1/1680+z/1188))))
	end

	local function logFactorial(n: number): number
		if n < 16 then return logGammaNative(n+1) end
		return (n+0.5)*math.log(n)-n+HALF_LOG_TWO_PI+stirlingTail(n)
	end

	local function largeRatio(n: number,k: number,choose: boolean): Value
		local m = n-k
		local lg
		if m < 16 then
			lg = logFactorial(n)-logFactorial(m)
			if choose then lg -= logFactorial(k) end
		elseif choose and k >= 16 then
			-- Entropy form. Neither n! nor the difference of its two nearly equal logs is formed.
			lg = k*math.log(n/k)-m*log1pStable(-k/n)
			lg += 0.5*(math.log(n/m)-math.log(k))-HALF_LOG_TWO_PI
			lg += stirlingTail(n)-stirlingTail(k)-stirlingTail(m)
		else
			local ratio = if k <= m then log1pStable(-k/n) else math.log(m/n)
			lg = k*math.log(n)-(m+0.5)*ratio-k+stirlingTail(n)-stirlingTail(m)
			if choose then lg -= logFactorial(k) end
		end
		return withApprox(pow10NativeValue(lg*INV_LN10))
	end

	local function ratioInteger(v: Input): number?
		if type(v) == "number" then return v end
		local x = coerce(v)
		if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD then return x.Sign*x.Mag end
		return nil
	end

	local function factorialRatio(nValue: Input,kValue: Input,choose: boolean): Value
		local n,k = ratioInteger(nValue),ratioInteger(kValue)
		if not k or not (k >= 0 and k <= MAX_SAFE_INTEGER and k == floor(k)) then return makeNaN() end
		if n and n <= MAX_SAFE_INTEGER then
			if n < 0 or n ~= floor(n) then return makeNaN() end
			if k > n then return makeZero() end
			if choose then k = min(k,n-k) end
			if k == 0 then return makeOne() end
			if k == 1 then return fromNumber(n) end
			if k > 128 then return largeRatio(n,k,choose) end
			local result = 1
			for i=1,k do
				local factor = n-(i-1)
				if not choose then
					result *= factor
				elseif result <= MAX_SAFE_INTEGER and result > MAX_SAFE_INTEGER/factor then
					local a,b = factor,i
					while b > 0 do a,b = b,math.fmod(a,b) end
					result = (result/(i/a))*(factor/a)
				else
					result = result*factor/i
				end
				if result == HUGE then return largeRatio(n,k,choose) end
			end
			return fromNumber(result)
		end
		local x = coerce(nValue)
		if not (x.Sign > 0 and x.Mag < HUGE and isIntegerTrusted(x)) then return makeNaN() end
		if k == 0 then return makeOne() end
		if k == 1 then return cloneValue(x) end
		-- When n is layered and k approaches n, keep the native ratio where available.
		local nn = toFiniteNumberOrNil(x)
		if nn and nn >= MAX_SAFE_INTEGER and nn < 1e300 then
			if choose then k = min(k,nn-k) end
			if k == 0 then return makeOne() end
			return largeRatio(nn,k,choose)
		end
		local lg = ApexNum.mul(ApexNum.ln(x),k)
		if choose then lg = ApexNum.sub(lg,logFactorial(k)) end
		return withApprox(ApexNum.exp(lg))
	end

	function ApexNum.binomial(nValue: Input,kValue: Input): Value
		return factorialRatio(nValue,kValue,true)
	end

	function ApexNum.permutation(nValue: Input,kValue: Input): Value
		return factorialRatio(nValue,kValue,false)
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
			return boxResult(math.ceil(n))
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
		if isApproximateTrusted(x) and #x.Layer > 0 and not isReciprocalTrusted(x) then return makeNaN() end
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
	return {}
end
