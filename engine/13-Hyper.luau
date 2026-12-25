--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Coord = Types.Coord
type Value = Types.Value
type NestedHyper = Types.NestedHyper
type Input = Types.Input
type NestedInput = Types.NestedInput

-- Component installer
return function(imports: {
	ApexNum: any,
	CONTINUOUS_EPSILON: number,
	COORD_2: Coord,
	EMPTY_COORD: Coord,
	EXP_LIMIT: number,
	FLAG_APPROXIMATE: number,
	HUGE: typeof(math.huge),
	LOG10_EXP_LIMIT: number,
	MAX_SAFE_INTEGER: number,
	NESTED_HYPER_TOKEN: {},
	R: any,
	RANK2_VALUE: Value,
	RANK3_VALUE: Value,
	VALUE_TOKEN: {},
	addTrusted: (Value,Value,boolean)->Value,
	bor: typeof(bit32.bor),
	cloneValue: (x: Value) -> Value,
	coerce: (Input)->Value,
	coordCmp: (Coord,Coord)->number,
	coordFromNumber: (number)->Coord,
	coordIsZero: (Coord)->boolean,
	floor: typeof(math.floor),
	fromNumber: (value: number) -> Value,
	hasHyperTrusted: (Value)->boolean,
	isApproximateTrusted: (Value)->boolean,
	isInf: (x: number) -> boolean,
	isIntegerTrusted: (Value)->boolean,
	isNan: (number)->boolean,
	isNestedHyperValue: (any)->boolean,
	isReciprocalTrusted: (Value)->boolean,
	k_MAX_CONTINUOUS_EXPLICIT_STEPS: number,
	k_MAX_CONTINUOUS_RANK: number,
	k_MAX_EXPLICIT_ITERATIONS: number,
	k_RANK4_VALUE: Value,
	k_SMALL_COORDS: {Coord},
	k_coordAddSmall: (Coord,number)->(Coord,boolean),
	k_coordPrepend: (number,Coord)->Coord,
	k_coordSubOne: (Coord)->(Coord,boolean),
	k_coordSubSmall: (Coord,number)->(Coord,boolean),
	k_powTrusted: (Value,Value)->Value,
	k_scalarToCoord: (Value)->(Coord?,boolean),
	limbCache: any,
	makeInfinity: (sign: number) -> Value,
	makeNaN: () -> Value,
	makeOne: () -> Value,
	makeRawTrusted: (number,number,number,Coord?,Coord?,Coord?,number?)->Value,
	makeZero: () -> Value,
	mulTrusted: (Value,Value)->Value,
	normalizeValue: (Value)->Value,
	policy: {limit:number?},
	powNativeExponentTrusted: (Value,number)->Value,
	sameCore: (Value,Value)->boolean,
	toFiniteNumberOrNil: (Value)->number?,
	typeof_: typeof(typeof),
	withApprox: (x: Value) -> Value,
	withApproxFrom1: (Value,Value)->Value,
	withApproxFrom2: (Value,Value,Value)->Value
}): {
	k_continuousArrowTrusted: (Value,Value,Value,number)->Value,
	k_integerArrowTrusted: (Value,Value,Value)->Value,
	k_smallTower: (number,number)->number?
}
	local ApexNum = imports.ApexNum
	local CONTINUOUS_EPSILON = imports.CONTINUOUS_EPSILON
	local COORD_2 = imports.COORD_2
	local EMPTY_COORD = imports.EMPTY_COORD
	local EXP_LIMIT = imports.EXP_LIMIT
	local FLAG_APPROXIMATE = imports.FLAG_APPROXIMATE
	local HUGE = imports.HUGE
	local LOG10_EXP_LIMIT = imports.LOG10_EXP_LIMIT
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local NESTED_HYPER_TOKEN = imports.NESTED_HYPER_TOKEN
	local R = imports.R
	local RANK2_VALUE = imports.RANK2_VALUE
	local RANK3_VALUE = imports.RANK3_VALUE
	local VALUE_TOKEN = imports.VALUE_TOKEN
	local addTrusted = imports.addTrusted
	local bor = imports.bor
	local cloneValue = imports.cloneValue
	local coerce = imports.coerce
	local coordCmp = imports.coordCmp
	local coordFromNumber = imports.coordFromNumber
	local coordIsZero = imports.coordIsZero
	local floor = imports.floor
	local fromNumber = imports.fromNumber
	local hasHyperTrusted = imports.hasHyperTrusted
	local isApproximateTrusted = imports.isApproximateTrusted
	local isInf = imports.isInf
	local isIntegerTrusted = imports.isIntegerTrusted
	local isNan = imports.isNan
	local isNestedHyperValue = imports.isNestedHyperValue
	local isReciprocalTrusted = imports.isReciprocalTrusted
	local __k_MAX_CONTINUOUS_EXPLICIT_STEPS = imports.k_MAX_CONTINUOUS_EXPLICIT_STEPS
	local __k_MAX_CONTINUOUS_RANK = imports.k_MAX_CONTINUOUS_RANK
	local __k_MAX_EXPLICIT_ITERATIONS = imports.k_MAX_EXPLICIT_ITERATIONS
	local __k_RANK4_VALUE = imports.k_RANK4_VALUE
	local __k_SMALL_COORDS = imports.k_SMALL_COORDS
	local __k_coordAddSmall = imports.k_coordAddSmall
	local __k_coordPrepend = imports.k_coordPrepend
	local __k_coordSubOne = imports.k_coordSubOne
	local __k_coordSubSmall = imports.k_coordSubSmall
	local __k_powTrusted = imports.k_powTrusted
	local __k_scalarToCoord = imports.k_scalarToCoord
	local limbCache = imports.limbCache
	local makeInfinity = imports.makeInfinity
	local makeNaN = imports.makeNaN
	local makeOne = imports.makeOne
	local makeRawTrusted = imports.makeRawTrusted
	local makeZero = imports.makeZero
	local mulTrusted = imports.mulTrusted
	local normalizeValue = imports.normalizeValue
	local policy = imports.policy
	local powNativeExponentTrusted = imports.powNativeExponentTrusted
	local sameCore = imports.sameCore
	local toFiniteNumberOrNil = imports.toFiniteNumberOrNil
	local typeof_ = imports.typeof_
	local withApprox = imports.withApprox
	local withApproxFrom1 = imports.withApproxFrom1
	local withApproxFrom2 = imports.withApproxFrom2
	local MAX_CONTINUOUS_EXPLICIT_STEPS = __k_MAX_CONTINUOUS_EXPLICIT_STEPS
	local MAX_CONTINUOUS_RANK = __k_MAX_CONTINUOUS_RANK
	local MAX_EXPLICIT_ITERATIONS = __k_MAX_EXPLICIT_ITERATIONS
	local RANK4_VALUE = __k_RANK4_VALUE
	local SMALL_COORDS = __k_SMALL_COORDS
	local coordAddSmall = __k_coordAddSmall
	local coordPrepend = __k_coordPrepend
	local coordSubOne = __k_coordSubOne
	local coordSubSmall = __k_coordSubSmall
	local powTrusted = __k_powTrusted
	local scalarToCoord = __k_scalarToCoord
	local function splitNativeHeight(h: Value): (number?, number?, number?)
		if isNan(h.Mag) or h.Mag == HUGE or h.Sign < 0 then return nil, nil, nil end
		if h.Sign == 0 then return 0, 0, 0 end
		local n = toFiniteNumberOrNil(h)
		if n == nil or n < 0 or isInf(n) or isNan(n) then return nil, nil, nil end
		local whole = floor(n)
		local frac = n - whole
		if frac < CONTINUOUS_EPSILON then frac = 0 end
		if 1 - frac < CONTINUOUS_EPSILON then
			whole += 1
			frac = 0
		end
		return n, whole, frac
	end

	local function coordFromHeightWhole(whole: number): (Coord?, boolean)
		if whole < 1 or whole ~= floor(whole) then return nil, false end
		local countValue = whole - 1
		if countValue <= MAX_SAFE_INTEGER then return coordFromNumber(countValue), false end
		local c = coordFromNumber(countValue)
		return c, true
	end

	local function compressArrowContinuous(base: Value, rankValue: Value, heightValue: Value, phaseOverride: number?): Value
		local rank, rankApprox = scalarToCoord(rankValue)
		if rank == nil or coordCmp(rank, COORD_2) < 0 then return makeNaN() end
		if base.Sign <= 0 or isReciprocalTrusted(base) or hasHyperTrusted(base) or base.Mag == HUGE then return makeNaN() end
		local baseNative = toFiniteNumberOrNil(base)
		if baseNative ~= nil and baseNative <= 1 then return makeNaN() end

		local _, whole, frac = splitNativeHeight(heightValue)
		local count: Coord?
		local heightApprox = false
		local phase = phaseOverride
		if whole ~= nil then
			if whole < 1 then return powTrusted(base, fromNumber(frac or 0)) end
			count, heightApprox = coordFromHeightWhole(whole)
			phase = phase or frac or 0
		else
			-- Symbolic huge heights cannot retain a meaningful f64 fractional part.
			-- Preserve their integer-scale hierarchy and mark the result approximate.
			local heightCoord, approx = scalarToCoord(heightValue)
			if heightCoord == nil then
				-- A positive layered non-integer still has an astronomically large
				-- floor. Its logarithmic hierarchy is a valid approximate count.
				if heightValue.Sign <= 0 or isReciprocalTrusted(heightValue) or hasHyperTrusted(heightValue) then return makeNaN() end
				heightCoord = coordPrepend(heightValue.Mag, heightValue.Layer)
				approx = true
			end
			if heightCoord == nil then return makeNaN() end
			count, heightApprox = coordSubOne(heightCoord)
			heightApprox = heightApprox or approx
			phase = phase or 0
		end
		if count == nil then return makeNaN() end

		local flags = FLAG_APPROXIMATE
		if isApproximateTrusted(base) or rankApprox or heightApprox then flags = bor(flags, FLAG_APPROXIMATE) end
		return normalizeValue(makeRawTrusted(1, flags, base.Mag, base.Layer, rank, count, phase or 0))
	end

	local function iteratePowerTowerTrusted(base: Value, seed: Value, steps: number): Value
		local out = seed
		for _ = 1, steps do
			local nextValue = powTrusted(base, out)
			if isNan(nextValue.Mag) then return nextValue end
			if sameCore(nextValue, out) then return nextValue end
			out = nextValue
		end
		return out
	end

	-- Small towers whose exact integer result fits binary64.
	local function smallTowerKernel(base: number, height: number): number?
		if base < 2 or base > 13 or base ~= floor(base) then return nil end
		if height == 2 then return base^base end
		if height == 3 then
			if base == 2 then return 16 end
			if base == 3 then return 7625597484987 end
		end
		if height == 4 and base == 2 then return 65536 end
		return nil
	end
	local smallTower: typeof(smallTowerKernel)
	smallTower = smallTowerKernel

	local function integerArrowTrusted(base: Value, rankValue: Value, heightValue: Value): Value
		local rn = toFiniteNumberOrNil(rankValue)
		local hn = toFiniteNumberOrNil(heightValue)

		if rn == 0 then return mulTrusted(base, heightValue) end
		if rn == 1 then return powTrusted(base, heightValue) end
		if heightValue.Sign == 0 then return makeOne() end
		if hn == 1 then return cloneValue(base) end

		local bn = toFiniteNumberOrNil(base)
		if bn == 1 then return makeOne() end
		if base.Mag == HUGE then return if base.Sign > 0 then makeInfinity(1) else makeNaN() end

		if hn ~= nil and bn == 0 and (rn == nil or rn >= 2) then
			return if hn % 2 == 0 then makeOne() else makeZero()
		end

		-- Reduce higher-rank integer cases whose exact results fit in a native
		-- safe integer before the symbolic compressor. H_r(2,2)=4 for r>=2;
		-- H_3(2,3)=H_2(2,4); H_3(3,2)=H_2(3,3).
		if rn == nil or rn >= 3 then
			local exact: number? = nil
			if bn == 2 and hn == 2 then exact = 4
			elseif rn == 3 and bn == 2 and hn == 3 then exact = 65536
			elseif rn == 3 and bn == 3 and hn == 2 then exact = 7625597484987 end
			if exact ~= nil then
				return withApproxFrom1(withApproxFrom2(fromNumber(exact), base, heightValue), rankValue)
			end
		end

		if rn ~= nil and hn ~= nil and rn >= 2 and hn >= 0 then
			if rn == 2 and bn and base.Flags == 0 and heightValue.Flags == 0 and rankValue.Flags == 0 then
				local small = smallTower(bn,hn)
				if small then return fromNumber(small) end
				if bn ~= 10 and bn >= 2 and bn <= 13 and bn == floor(bn) and hn >= 3 and hn <= MAX_CONTINUOUS_EXPLICIT_STEPS then
					return iteratePowerTowerTrusted(base,fromNumber(bn^bn),hn-2)
				end
			end
			if rn == 2 and bn == 10 and hn <= MAX_SAFE_INTEGER then
				return ApexNum.fromLayer(hn - 1, 10, 1)
			end
			if rn == 2 and bn ~= nil and (hn <= MAX_CONTINUOUS_EXPLICIT_STEPS or (bn > 0 and bn < 1 and hn <= MAX_EXPLICIT_ITERATIONS)) then
				return iteratePowerTowerTrusted(base, makeOne(), hn)
			end
		end

		if base.Sign <= 0 or isReciprocalTrusted(base) then return makeNaN() end
		return compressArrowContinuous(base, rankValue, heightValue, 0)
	end

	type continuousArrowTrustedFn = (Value, Value, Value, number) -> Value
	local continuousArrowTrusted: continuousArrowTrustedFn

	local function continuousTetrTrusted(base: Value, heightValue: Value, depth: number): Value
		local _, whole, frac = splitNativeHeight(heightValue)
		if whole == nil or frac == nil then
			if isIntegerTrusted(heightValue) then return integerArrowTrusted(base, RANK2_VALUE, heightValue) end
			return compressArrowContinuous(base, RANK2_VALUE, heightValue, 0)
		end
		if frac == 0 then return integerArrowTrusted(base, RANK2_VALUE, heightValue) end
		if base.Sign < 0 then return makeNaN() end

		-- F(f)=a^f on [0,1], then repeatedly apply x -> a^x. This satisfies
		-- F(h+1)=a^F(h) and matches every ordinary integer tetration height.
		local seed = powNativeExponentTrusted(base, frac)
		if isNan(seed.Mag) then return seed end
		if whole == 0 then return seed end

		local bn = toFiniteNumberOrNil(base)
		if bn == 1 then return makeOne() end
		if bn == 10 then
			-- iteratedExp has an O(1)/coordinate fast path for base 10.
			return ApexNum.iteratedExp(seed, whole, 10)
		end

		if whole <= MAX_CONTINUOUS_EXPLICIT_STEPS or (bn ~= nil and bn > 0 and bn < 1 and whole <= MAX_EXPLICIT_ITERATIONS) then
			return iteratePowerTowerTrusted(base, seed, whole)
		end

		-- Keep the decimal phase symbolically instead of throwing it away.
		return compressArrowContinuous(base, RANK2_VALUE, heightValue, frac)
	end

	continuousArrowTrusted = (function(base: Value, rankValue: Value, heightValue: Value, depth: number): Value
		if depth > MAX_CONTINUOUS_RANK then return makeNaN() end
		local rn = toFiniteNumberOrNil(rankValue)
		if rn == nil or rn ~= floor(rn) or rn < 0 then return makeNaN() end
		if rn == 0 then return mulTrusted(base, heightValue) end
		if rn == 1 then return powTrusted(base, heightValue) end
		if rn == 2 then return continuousTetrTrusted(base, heightValue, depth + 1) end

		local _, whole, frac = splitNativeHeight(heightValue)
		if whole == nil or frac == nil then
			if isIntegerTrusted(heightValue) then return integerArrowTrusted(base, rankValue, heightValue) end
			return compressArrowContinuous(base, rankValue, heightValue, 0)
		end
		if frac == 0 then return integerArrowTrusted(base, rankValue, heightValue) end
		if base.Sign < 0 then return makeNaN() end

		-- Anchor interval for every higher rank is the same a^f. For one integer
		-- step, recurse through the lower hyperoperation. Beyond that, the lower
		-- operator's height very quickly leaves native precision, so v1.3 stores the
		-- original decimal height symbolically instead of iterating a lossy value.
		if whole == 0 then return powNativeExponentTrusted(base, frac) end
		if whole == 1 and rn <= MAX_CONTINUOUS_RANK then
			local seed = powNativeExponentTrusted(base, frac)
			return continuousArrowTrusted(base, fromNumber(rn - 1), seed, depth + 1)
		end
		return compressArrowContinuous(base, rankValue, heightValue, frac)
	end) :: continuousArrowTrustedFn

	local function fixedArrow(base: Input, height: Input, rankValue: Value, rankCoord: Coord, rankNative: number): Value
		-- Native/native is overwhelmingly common in game code. Handle identities and
		-- directly-compress fixed ranks before allocating/coercing temporary Values.
		if typeof_(base) == "number" and typeof_(height) == "number" then
			local bn = base :: number
			local hn = height :: number
			if isNan(bn) or isNan(hn) then return makeNaN() end
			if bn == 1 then return makeOne() end
			if hn == HUGE or hn < 0 then return makeNaN() end
			if hn == 0 then return makeOne() end
			if hn == 1 then return fromNumber(bn) end

			if rankNative == 2 and hn <= 4 then
				local small = smallTower(bn,hn)
				if small then return fromNumber(small) end
			end
			if rankNative == 2 and bn == 10 and hn == floor(hn) and hn <= MAX_SAFE_INTEGER then
				return makeRawTrusted(1, 0, 1e10, coordFromNumber(hn - 2))
			end

			-- Route exact small integer results through the shared evaluator before
			-- the native symbolic shortcut. Keep large and fractional nodes compact.
			if rankNative >= 3 and ((bn == 2 and hn == 2) or (rankNative == 3 and ((bn == 2 and hn == 3) or (bn == 3 and hn == 2)))) then
				return integerArrowTrusted(fromNumber(bn), rankValue, fromNumber(hn))
			end
			if rankNative >= 3 and bn > 1 and bn < HUGE and hn < HUGE then
				local whole = floor(hn)
				local frac = hn - whole
				if frac < CONTINUOUS_EPSILON then frac = 0 end
				if 1 - frac < CONTINUOUS_EPSILON then
					whole += 1
					frac = 0
				end
				if whole >= 2 and whole - 1 <= MAX_SAFE_INTEGER then
					if bn >= 1 and bn < EXP_LIMIT then
						return makeRawTrusted(1, FLAG_APPROXIMATE, bn, EMPTY_COORD, rankCoord, coordFromNumber(whole - 1), frac)
					end
					local b = fromNumber(bn)
					if b.Sign > 0 and not isReciprocalTrusted(b) and not hasHyperTrusted(b) and b.Mag ~= HUGE then
						return normalizeValue(makeRawTrusted(1, FLAG_APPROXIMATE, b.Mag, b.Layer, rankCoord, coordFromNumber(whole - 1), frac))
					end
				end
			end
		end

		local b = if typeof_(base) == "table" and (base :: any).__ApexToken == VALUE_TOKEN then base :: Value else coerce(base)
		if isNestedHyperValue(height) or (type(height) == "table" and (height :: any).Length and R.isRow(height)) then return R.nested(b,rankValue,height) end
		local h = if typeof_(height) == "table" and (height :: any).__ApexToken == VALUE_TOKEN then height :: Value else coerce(height)
		if isNan(b.Mag) or isNan(h.Mag) then return makeNaN() end
		local bn = toFiniteNumberOrNil(b)
		if bn == 1 then return makeOne() end
		if h.Mag == HUGE or h.Sign < 0 then return makeNaN() end
		if hasHyperTrusted(h) then return R.nested(b,rankValue,h) end
		return continuousArrowTrusted(b, rankValue, h, 0)
	end

	function ApexNum.arrow(base: Input, rank: Input, right: Input): Value
		if type(base) == "number" and type(right) == "number" and base > 1 and base < EXP_LIMIT and right >= 2 and right < EXP_LIMIT and right == math.floor(right) then
			if rank == 3 or rank == 4 then
				if (base == 2 and right == 2) or (rank == 3 and ((base == 2 and right == 3) or (base == 3 and right == 2))) then
					return integerArrowTrusted(fromNumber(base), fromNumber(rank :: number), fromNumber(right))
				end
				return makeRawTrusted(1,FLAG_APPROXIMATE,base,EMPTY_COORD,SMALL_COORDS[rank :: number],coordFromNumber(right-1))
			elseif rank == 2 then
				if base == 10 then return makeRawTrusted(1,0,1e10,coordFromNumber(right-2)) end
				if right <= 4 then
					local small = smallTower(base,right)
					if small then return fromNumber(small) end
				end
			end
		end
		local b = coerce(base)
		local r = coerce(rank)
		if isNestedHyperValue(right) or (type(right) == "table" and (right :: any).Length and R.isRow(right)) then return R.nested(b,r,right) end
		local h = coerce(right)
		if isNan(b.Mag) or isNan(r.Mag) or isNan(h.Mag) then return makeNaN() end
		if r.Mag == HUGE or r.Sign < 0 then return makeNaN() end

		local rn = toFiniteNumberOrNil(r)
		if rn ~= nil and (isApproximateTrusted(r) or rn ~= floor(rn)) then return makeNaN() end
		if rn == nil and (hasHyperTrusted(r) or not isIntegerTrusted(r)) then return makeNaN() end

		if rn == 0 then return mulTrusted(b, h) end
		if rn == 1 then return powTrusted(b, h) end
		if hasHyperTrusted(h) and toFiniteNumberOrNil(b) ~= 1 then return R.nested(b,r,h) end
		local bn = toFiniteNumberOrNil(b)
		if bn == 1 then return makeOne() end

		if h.Mag == HUGE or h.Sign < 0 then return makeNaN() end
		if rn ~= nil then
			return continuousArrowTrusted(b, r, h, 0)
		end

		-- Recursive ranks are finite integers but cannot be iterated continuously in
		-- native rank space. Integer heights retain the full recursive compressor;
		-- decimal native heights are stored with an exact f64 phase.
		local _, whole, frac = splitNativeHeight(h)
		if whole ~= nil and frac ~= nil and frac ~= 0 then
			if whole == 0 then return powTrusted(b, fromNumber(frac)) end
			return compressArrowContinuous(b, r, h, frac)
		end
		if not isIntegerTrusted(h) then return makeNaN() end
		return integerArrowTrusted(b, r, h)
	end

	function ApexNum.isNestedHyper(value: any): boolean
		return isNestedHyperValue(value)
	end

	function ApexNum.nestedDepth(value: any): number
		return if isNestedHyperValue(value) then (value :: NestedHyper).Depth else 0
	end

	-- Symbolic recursive-height hyperoperation. Ordinary heights stay on arrow()'s
	-- fast numeric/compressed path. Hyperstructured heights are retained as an
	-- expression node so pent(x, pent(a,b)) can be represented without NaN.
	function ApexNum.hyperNested(base: Input, rank: Input, height: NestedInput): any
		if type(base) == "number" and type(rank) == "number" and type(height) == "number" and rank >= 2 and rank <= 4 and base > 1 and base < EXP_LIMIT and height >= 2 and height < EXP_LIMIT and height == floor(height) then
			return ApexNum.arrow(base,rank,height)
		end
		local b = coerce(base)
		local r = coerce(rank)
		if isNan(b.Mag) or isNan(r.Mag) or r.Sign < 0 or not isIntegerTrusted(r) then return makeNaN() end
		local rn = toFiniteNumberOrNil(r)
		if rn ~= nil and rn < 2 then
			if isNestedHyperValue(height) or R.isRow(height) then return makeNaN() end
			return ApexNum.arrow(b, r, height :: Input)
		end
		if b.Sign <= 0 or isReciprocalTrusted(b) or b.Mag == HUGE then return makeNaN() end
		if toFiniteNumberOrNil(b) == 1 then return makeOne() end
		if R.isRow(height) then
			return {__ApexNestedHyper=true,__ApexNestedToken=NESTED_HYPER_TOKEN,Base=if type(base)=="table" then cloneValue(b) else b,Rank=if type(rank)=="table" then cloneValue(r) else r,Height=height,Depth=1}
		end
		if isNestedHyperValue(height) then
			if (height :: NestedHyper).Depth >= MAX_SAFE_INTEGER then error("BN1 depth exhausted",2) end
			return {
				__ApexNestedHyper = true,
				__ApexNestedToken = NESTED_HYPER_TOKEN,
				Base = if type(base)=="table" then cloneValue(b) else b,
				Rank = if type(rank)=="table" then cloneValue(r) else r,
				Height = height,
				Depth = (height :: NestedHyper).Depth + 1,
			}
		end
		local h = coerce(height :: Input)
		if isNan(h.Mag) or h.Sign < 0 then return makeNaN() end
		if hasHyperTrusted(h) then
			return {
				__ApexNestedHyper = true,
				__ApexNestedToken = NESTED_HYPER_TOKEN,
				Base = if type(base)=="table" then cloneValue(b) else b,
				Rank = if type(rank)=="table" then cloneValue(r) else r,
				Height = h,
				Depth = 1,
			}
		end
		if rn ~= nil then return continuousArrowTrusted(b, r, h, 0) end
		local _, whole, frac = splitNativeHeight(h)
		if whole ~= nil and frac ~= nil and frac ~= 0 then
			if whole == 0 then return powTrusted(b, fromNumber(frac)) end
			return compressArrowContinuous(b, r, h, frac)
		end
		if not isIntegerTrusted(h) then return makeNaN() end
		return integerArrowTrusted(b, r, h)
	end

	R.nested = ApexNum.hyperNested
	function ApexNum.pentNested(base: Input, height: NestedInput): any
		return ApexNum.hyperNested(base, 3, height)
	end

	function ApexNum.tetr(base: Input, height: Input): Value return fixedArrow(base, height, RANK2_VALUE, COORD_2, 2) end
	function ApexNum.pent(base: Input, height: Input): Value return fixedArrow(base, height, RANK3_VALUE, SMALL_COORDS[3], 3) end
	function ApexNum.hex(base: Input, height: Input): Value return fixedArrow(base, height, RANK4_VALUE, SMALL_COORDS[4], 4) end

	ApexNum.hyper = ApexNum.arrow

	function ApexNum.hyperPhase(value: Input): number
		if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then return (value :: Value).Phase end
		return coerce(value).Phase
	end

	function ApexNum.hyperHeight(value: Input): Value
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if not hasHyperTrusted(x) then return makeNaN() end
		local count = x.Count
		local whole: Value
		if #count == 0 then
			whole = makeOne()
		elseif #count == 1 and count[1] <= MAX_SAFE_INTEGER then
			whole = fromNumber(count[1] + 1)
		else
			-- Count stores height-1. Rebuild an Apex scalar and add one symbolically.
			local tail = limbCache.tail(count)
			whole = normalizeValue(makeRawTrusted(1, FLAG_APPROXIMATE, count[1], tail, EMPTY_COORD, EMPTY_COORD))
			whole = addTrusted(whole, fromNumber(1), false)
		end
		if x.Phase == 0 then return whole end
		return addTrusted(whole, fromNumber(x.Phase), false)
	end

	function ApexNum.continuousInfo(): {[string]: any}
		return {
			Mode = ApexNum.CONTINUOUS_HYPER_MODE,
			DecimalHeight = true,
			DecimalRank = false,
			MinimumHeight = 0,
			Anchor = "H_r(a,h)=a^h for 0<=h<=1",
			Recurrence = "H_r(a,h+1)=H_(r-1)(a,H_r(a,h))",
			AnalyticKneser = false,
			ExplicitStepLimit = MAX_CONTINUOUS_EXPLICIT_STEPS,
			MaxNativeContinuousRank = MAX_CONTINUOUS_RANK,
			SymbolicFractionPhase = true,
		}
	end

	function ApexNum.rank(value: Input): Value
		local x=coerce(value); local r=x.Rank
		if coordIsZero(r) then return fromNumber(0) end
		if #r==1 then return fromNumber(r[1]) end
		local tail = limbCache.tail(r)
		return normalizeValue(makeRawTrusted(1, FLAG_APPROXIMATE, r[1], tail, EMPTY_COORD, EMPTY_COORD))
	end

	function ApexNum.count(value: Input): Value
		local x=coerce(value); local c=x.Count
		if coordIsZero(c) then return fromNumber(0) end
		if #c==1 then return fromNumber(c[1]) end
		local tail = limbCache.tail(c)
		return normalizeValue(makeRawTrusted(1, FLAG_APPROXIMATE, c[1], tail, EMPTY_COORD, EMPTY_COORD))
	end

	function ApexNum.layer(value: Input): Value
		local x=coerce(value); local l=x.Layer
		if coordIsZero(l) then return fromNumber(0) end
		if #l==1 then return fromNumber(l[1]) end
		local tail = limbCache.tail(l)
		return normalizeValue(makeRawTrusted(1, FLAG_APPROXIMATE, l[1], tail, EMPTY_COORD, EMPTY_COORD))
	end

	function ApexNum.layerUp(value: Input, amount: number?): Value
		local raw = amount or 1
		if typeof_(raw) ~= "number" or isNan(raw) or isInf(raw) or raw < 0 or raw ~= floor(raw) then
			return makeNaN()
		end

		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if isNan(x.Mag) then return makeNaN() end
		if hasHyperTrusted(x) then return withApprox(cloneValue(x)) end

		local n = raw
		if n == 0 then return cloneValue(x) end

		local layer, approximate = coordAddSmall(x.Layer, n)
		if policy.limit ~= nil and #layer > policy.limit then return makeNaN() end
		if #layer > 0 and x.Mag > LOG10_EXP_LIMIT and x.Mag < HUGE then
			return makeRawTrusted(x.Sign, if approximate then bor(x.Flags,FLAG_APPROXIMATE) else x.Flags, x.Mag, layer)
		end
		local out = normalizeValue(makeRawTrusted(x.Sign, x.Flags, x.Mag, layer, EMPTY_COORD, EMPTY_COORD))
		return if approximate then withApprox(out) else out
	end

	function ApexNum.layerDown(value: Input, amount: number?): Value
		local raw = amount or 1
		if typeof_(raw) ~= "number" or isNan(raw) or isInf(raw) or raw < 0 or raw ~= floor(raw) then
			return makeNaN()
		end

		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if isNan(x.Mag) then return makeNaN() end
		if hasHyperTrusted(x) then return withApprox(cloneValue(x)) end

		local n = raw
		if n == 0 or #x.Layer == 0 then return cloneValue(x) end

		local layer, approximate = coordSubSmall(x.Layer, n)
		if #layer > 0 and x.Mag > LOG10_EXP_LIMIT and x.Mag < HUGE then
			return makeRawTrusted(x.Sign, if approximate then bor(x.Flags,FLAG_APPROXIMATE) else x.Flags, x.Mag, layer)
		end
		local out = normalizeValue(makeRawTrusted(x.Sign, x.Flags, x.Mag, layer, EMPTY_COORD, EMPTY_COORD))
		return if approximate then withApprox(out) else out
	end
	return {k_continuousArrowTrusted = continuousArrowTrusted, k_integerArrowTrusted = integerArrowTrusted, k_smallTower = smallTower}
end
