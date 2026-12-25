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
	LN10: number,
	MIN_NORMAL: number,
	VALUE_MT: any,
	VALUE_TOKEN: {},
	abs: typeof(math.abs),
	absCmp: (Value,Value)->number,
	band: typeof(bit32.band),
	bor: typeof(bit32.bor),
	cloneValue: (x: Value) -> Value,
	coerce: (Input)->Value,
	coordCmp: (Coord,Coord)->number,
	coordIsZero: (Coord)->boolean,
	fromNumber: (value: number) -> Value,
	hasHyperTrusted: (Value)->boolean,
	isApexValue: (any)->boolean,
	isApproximateTrusted: (Value)->boolean,
	isInf: (x: number) -> boolean,
	isNan: (number)->boolean,
	isReciprocalTrusted: (Value)->boolean,
	k_ADDITION_CUTOFF: number,
	k_VALUE_LN10: Value,
	k_coordAddOne: (Coord)->(Coord,boolean),
	k_coreCmp: (Value,Value)->number,
	k_expMinusOne: (number)->number,
	k_withReciprocal: (Value,boolean)->Value,
	log10: typeof(math.log10),
	log10AbsTrusted: (Value)->Value,
	log1pStable: (number)->number,
	makeInfinity: (sign: number) -> Value,
	makeNaN: () -> Value,
	makeOne: () -> Value,
	makeRawTrusted: (number,number,number,Coord?,Coord?,Coord?,number?)->Value,
	makeZero: () -> Value,
	max: typeof(math.max),
	min: typeof(math.min),
	negTrusted: (Value)->Value,
	normalizeValue: (Value)->Value,
	recipTrustedValue: (Value)->Value,
	sameAbsCore: (Value,Value)->boolean,
	toFiniteNumberOrNil: (Value)->number?,
	typeof_: typeof(typeof),
	withApprox: (x: Value) -> Value,
	withApproxFrom1: (Value,Value)->Value,
	withApproxFrom2: (Value,Value,Value)->Value
}): {
	addTrusted: (Value,Value,boolean)->Value,
	boxResult: (number)->Value,
	k_applyResultSign: (Value,number)->Value,
	k_divTrusted: (Value,Value)->Value,
	k_exactProduct: (number,number)->boolean,
	k_oddSignificand: (number)->number,
	k_pow10NativeValue: (number)->Value,
	k_pow10TrustedValue: (Value)->Value,
	k_roundedBox: (number)->Value,
	mulTrusted: (Value,Value)->Value
}
	local ApexNum = imports.ApexNum
	local COORD_1 = imports.COORD_1
	local COORD_2 = imports.COORD_2
	local EMPTY_COORD = imports.EMPTY_COORD
	local EXP_LIMIT = imports.EXP_LIMIT
	local FLAG_APPROXIMATE = imports.FLAG_APPROXIMATE
	local FLAG_RECIPROCAL = imports.FLAG_RECIPROCAL
	local HUGE = imports.HUGE
	local LN10 = imports.LN10
	local MIN_NORMAL = imports.MIN_NORMAL
	local VALUE_MT = imports.VALUE_MT
	local VALUE_TOKEN = imports.VALUE_TOKEN
	local abs = imports.abs
	local absCmp = imports.absCmp
	local band = imports.band
	local bor = imports.bor
	local cloneValue = imports.cloneValue
	local coerce = imports.coerce
	local coordCmp = imports.coordCmp
	local coordIsZero = imports.coordIsZero
	local fromNumber = imports.fromNumber
	local hasHyperTrusted = imports.hasHyperTrusted
	local isApexValue = imports.isApexValue
	local isApproximateTrusted = imports.isApproximateTrusted
	local isInf = imports.isInf
	local isNan = imports.isNan
	local isReciprocalTrusted = imports.isReciprocalTrusted
	local __k_ADDITION_CUTOFF = imports.k_ADDITION_CUTOFF
	local __k_VALUE_LN10 = imports.k_VALUE_LN10
	local __k_coordAddOne = imports.k_coordAddOne
	local __k_coreCmp = imports.k_coreCmp
	local __k_expMinusOne = imports.k_expMinusOne
	local __k_withReciprocal = imports.k_withReciprocal
	local log10 = imports.log10
	local log10AbsTrusted = imports.log10AbsTrusted
	local log1pStable = imports.log1pStable
	local makeInfinity = imports.makeInfinity
	local makeNaN = imports.makeNaN
	local makeOne = imports.makeOne
	local makeRawTrusted = imports.makeRawTrusted
	local makeZero = imports.makeZero
	local max = imports.max
	local min = imports.min
	local negTrusted = imports.negTrusted
	local normalizeValue = imports.normalizeValue
	local recipTrustedValue = imports.recipTrustedValue
	local sameAbsCore = imports.sameAbsCore
	local toFiniteNumberOrNil = imports.toFiniteNumberOrNil
	local typeof_ = imports.typeof_
	local withApprox = imports.withApprox
	local withApproxFrom1 = imports.withApproxFrom1
	local withApproxFrom2 = imports.withApproxFrom2
	local ADDITION_CUTOFF = __k_ADDITION_CUTOFF
	local VALUE_LN10 = __k_VALUE_LN10
	local coordAddOne = __k_coordAddOne
	local coreCmp = __k_coreCmp
	local expMinusOne = __k_expMinusOne
	local withReciprocal = __k_withReciprocal
	type mulTrustedFn = (Value, Value) -> Value
	local mulTrusted: mulTrustedFn
	type divTrustedFn = (Value, Value) -> Value
	local divTrusted: divTrustedFn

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

	local scaleLarge: (x: Value,n: number,divide: boolean,reverse: boolean) -> Value?
	scaleLarge = function(x: Value,n: number,divide: boolean,reverse: boolean): Value?
		local m = math.abs(n)
		if x.Rank ~= EMPTY_COORD or m < 1e-15 or not (m < EXP_LIMIT) then return nil end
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
		if math.abs(e) <= 308 then return nil end
		local flags = band(x.Flags,FLAG_APPROXIMATE)
		local z = e - a
		if (a - (e - z)) + (b - z) ~= 0 then flags = bor(flags, FLAG_APPROXIMATE) end
		return makeRawTrusted(if n < 0 then -x.Sign else x.Sign,if e < 0 then bor(flags,FLAG_RECIPROCAL) else flags,math.abs(e),COORD_1)
	end

	local function layerProduct(x: Value,y: Value,divide: boolean): Value?
		if x.Rank ~= EMPTY_COORD or y.Rank ~= EMPTY_COORD then return nil end
		local a,b = x.Mag,y.Mag

		if x.Layer == EMPTY_COORD then
			if a < 1 then return nil end
			a = math.log10(a)
			if a > 0 and a < 1 then
				local inv = 1/a
				if inv >= EXP_LIMIT then return nil end
				a = 1/inv
			end
		elseif x.Layer == COORD_2 and a <= 308 then a = 10^a
		elseif x.Layer ~= COORD_1 then return nil end
		if y.Layer == EMPTY_COORD then
			if b < 1 then return nil end
			b = math.log10(b)
			if b > 0 and b < 1 then
				local inv = 1/b
				if inv >= EXP_LIMIT then return nil end
				b = 1/inv
			end
		elseif y.Layer == COORD_2 and b <= 308 then b = 10^b
		elseif y.Layer ~= COORD_1 then return nil end
		if band(x.Flags,FLAG_RECIPROCAL) ~= 0 then a = -a end
		if band(y.Flags,FLAG_RECIPROCAL) ~= 0 then b = -b end
		if divide then b = -b end
		local e = a + b
		if math.abs(e) >= HUGE then return nil end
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

	-- A dyadic product is exact iff its normalized odd significand fits 53 bits
	-- and its low bit survives subnormal rounding. Only used on normal outputs.
	local function oddSignificand(v: number): number
		local m = math.frexp(abs(v))*9007199254740992
		local lo = m%4294967296
		if lo == 0 then return bit32.rshift(m/4294967296,bit32.countrz(m/4294967296)) end
		return m / 2^bit32.countrz(lo)
	end
	local function exactProduct(a: number,b: number): boolean
		if a == 0 or b == 0 or abs(a) == 1 or abs(b) == 1 then return true end
		local x,y = abs(a),abs(b)
		if x*y <= 9007199254740991 and x == math.floor(x) and y == math.floor(y) then return true end
		return oddSignificand(x)*oddSignificand(y) < 9007199254740992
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
			and (xm > 309 or ym > 309) then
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
				local t = sum-xn
				if (xn-(sum-t))+(yn-t) ~= 0 then return withApprox(fromNumber(sum)) end
				return withApproxFrom2(fromNumber(sum), x, y)
			end
		end

		local c = absCmp(x, y)
		if xs ~= ys and c == 0 then return makeZero() end
		if x.Rank == EMPTY_COORD and y.Rank == EMPTY_COORD and (xm >= EXP_LIMIT or ym >= EXP_LIMIT)
			and #x.Layer > 0 and #y.Layer > 0 then
			return dominantApprox(x,y,if c >= 0 then xs else ys)
		end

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

	mulTrusted = (function(x: Value, y: Value): Value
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
				if not exactProduct(xn,yn) then return withApprox(fromNumber(product)) end
				return withApproxFrom2(fromNumber(product), x, y)
			end
		end

		if coreCmp(x, y) == 0 and isReciprocalTrusted(x) ~= isReciprocalTrusted(y) then
			return withApproxFrom2(fromNumber(resultSign), x, y)
		end

		local out = pow10TrustedValue(addTrusted(log10AbsTrusted(x), log10AbsTrusted(y), false))
		if isApproximateTrusted(x) or isApproximateTrusted(y) then out = withApprox(out) end
		return applyResultSign(out, resultSign)
	end) :: mulTrustedFn

	divTrusted = (function(x: Value, y: Value): Value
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
		if x.Mag == 1 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and (#y.Layer>0 or #y.Rank>0) then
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
				if quotient*yn~=xn or not exactProduct(quotient,yn) then return withApprox(fromNumber(quotient)) end
				return withApproxFrom2(fromNumber(quotient), x, y)
			end
		end

		if sameAbsCore(x, y) then return withApproxFrom2(fromNumber(x.Sign * y.Sign), x, y) end

		local out = pow10TrustedValue(addTrusted(log10AbsTrusted(x), log10AbsTrusted(y), true))
		if isApproximateTrusted(x) or isApproximateTrusted(y) then out = withApprox(out) end
		return applyResultSign(out, x.Sign * y.Sign)
	end) :: divTrustedFn

	-- Keep direct results in registers until the final table allocation.
	local function boxResult(n: number): Value
		local m = abs(n)
		if m >= 1 and m < EXP_LIMIT then
			return (setmetatable({__ApexToken=VALUE_TOKEN,Sign=if n<0 then -1 else 1,Mag=m,Flags=0,Layer=EMPTY_COORD,Rank=EMPTY_COORD,Count=EMPTY_COORD,Phase=0},VALUE_MT) :: any) :: Value
		end
		return fromNumber(n)
	end

	local roundedBox: (n: number) -> Value
	roundedBox = function(n: number): Value
		local out = boxResult(n)
		if out.Sign~=0 and out.Mag<HUGE then out.Flags=bor(out.Flags,FLAG_APPROXIMATE) end
		return out
	end
	local nativeBox: (v: Input) -> number?
	nativeBox = function(v: Input): number?
		if type(v)~="table" or v.__ApexToken~=VALUE_TOKEN or v.Layer~=EMPTY_COORD or v.Rank~=EMPTY_COORD then return nil end
		return if band(v.Flags,FLAG_RECIPROCAL)==0 then v.Sign*v.Mag else v.Sign/v.Mag
	end
	local function inherited(a: Input,b: Input): boolean
		return (type(a)=="table" and band(a.Flags,FLAG_APPROXIMATE)~=0) or (type(b)=="table" and band(b.Flags,FLAG_APPROXIMATE)~=0)
	end
	function ApexNum.add(a: Input,b: Input): Value
		if type(a)=="number" and type(b)=="number" and math.floor(a)==a and math.floor(b)==b then
			local z = a+b
			if abs(z)<EXP_LIMIT then return boxResult(z) end
		end
		local x = if type(a)=="number" then a else nativeBox(a)
		local y = if type(b)=="number" then b else nativeBox(b)
		if x and y then
			local z = x+y
			if abs(z) < HUGE or abs(x) == HUGE or abs(y) == HUGE then
				if inherited(a,b) then return roundedBox(z) end
				local t = z-x
				if (x-(z-t)) + (y-t) ~= 0 and abs(z) < HUGE then return roundedBox(z) end
				return boxResult(z)
			end
		end
		return addTrusted(coerce(a),coerce(b),false)
	end

	function ApexNum.sub(a: Input,b: Input): Value
		if type(a)=="number" and type(b)=="number" and math.floor(a)==a and math.floor(b)==b then
			local z = a-b
			if abs(z)<EXP_LIMIT then return boxResult(z) end
		end
		local x = if type(a)=="number" then a else nativeBox(a)
		local y = if type(b)=="number" then b else nativeBox(b)
		if x and y then
			local z = x-y
			if abs(z) < HUGE or abs(x) == HUGE or abs(y) == HUGE then
				if inherited(a,b) then return roundedBox(z) end
				local t = z-x
				if (x-(z-t)) + (-y-t) ~= 0 and abs(z) < HUGE then return roundedBox(z) end
				return boxResult(z)
			end
		end
		return addTrusted(coerce(a),coerce(b),true)
	end

	function ApexNum.mul(a: Input,b: Input): Value
		if type(a)=="number" and type(b)=="number" and math.floor(a)==a and math.floor(b)==b then
			local z = a*b
			if abs(z)<EXP_LIMIT then return boxResult(z) end
		end
		local x = if type(a)=="number" then a else nativeBox(a)
		local y = if type(b)=="number" then b else nativeBox(b)
		if x and y then
			local z = x*y
			if (abs(z) >= MIN_NORMAL and abs(z) < HUGE) or x == 0 or y == 0 then
				if inherited(a,b) then return roundedBox(z) end
				if abs(z)<=9007199254740991 and math.floor(x)==x and math.floor(y)==y then return boxResult(z) end
				return if exactProduct(x,y) then boxResult(z) else roundedBox(z)
			end
		end
		if y and (type(b)=="number" or (type(b)=="table" and b.Flags==0)) and type(a) == "table" and a.__ApexToken == VALUE_TOKEN and a.Layer == COORD_1 and a.Mag > 309 then
			local scaled = scaleLarge(a,y,false,false)
			if scaled then return scaled end
		end
		return mulTrusted(coerce(a),coerce(b))
	end

	function ApexNum.div(a: Input,b: Input): Value
		local x = if type(a)=="number" then a else nativeBox(a)
		local y = if type(b)=="number" then b else nativeBox(b)
		if x and y and y ~= 0 then
			local z = x/y
			if (abs(z) >= MIN_NORMAL and abs(z) < HUGE) or x == 0 then
				if inherited(a,b) then return roundedBox(z) end
				if x == 0 or abs(y)==1 or abs(y)==2 or (abs(x) >= MIN_NORMAL and z*y == x and exactProduct(z,y)) then return boxResult(z) end
				return roundedBox(z)
			end
		end
		if y and (type(b)=="number" or (type(b)=="table" and b.Flags==0)) and type(a) == "table" and a.__ApexToken == VALUE_TOKEN and a.Layer == COORD_1 and a.Mag > 309 then
			local scaled = scaleLarge(a,y,true,false)
			if scaled then return scaled end
		end
		return divTrusted(coerce(a),coerce(b))
	end
	return {addTrusted = addTrusted, boxResult = boxResult, k_applyResultSign = applyResultSign, k_divTrusted = divTrusted, k_exactProduct = exactProduct, k_oddSignificand = oddSignificand, k_pow10NativeValue = pow10NativeValue, k_pow10TrustedValue = pow10TrustedValue, k_roundedBox = roundedBox, mulTrusted = mulTrusted}
end
