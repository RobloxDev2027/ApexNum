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
	FLAG_APPROXIMATE: number,
	HUGE: typeof(math.huge),
	LOG10_EXP_LIMIT: number,
	MAX_PARSE_COORD_LIMBS: number,
	MAX_SAFE_INTEGER: number,
	R: any,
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
	isNan: (number)->boolean,
	isReciprocalTrusted: (Value)->boolean,
	k_coordCanonicalizeOwned: (Coord,number)->Coord,
	k_coordPrepend: (number,Coord)->Coord,
	k_validOptionalSign: (number?)->boolean,
	limbCache: any,
	makeInfinity: (sign: number) -> Value,
	makeNaN: () -> Value,
	makeRawTrusted: (number,number,number,Coord?,Coord?,Coord?,number?)->Value,
	min: typeof(math.min),
	normalizeValue: (Value)->Value,
	policy: {limit:number?},
	tcreate: typeof(table.create),
	typeof_: typeof(typeof)
}): {
	k_scalarToCoord: (Value)->(Coord?,boolean)
}
	local ApexNum = imports.ApexNum
	local COORD_2 = imports.COORD_2
	local EMPTY_COORD = imports.EMPTY_COORD
	local FLAG_APPROXIMATE = imports.FLAG_APPROXIMATE
	local HUGE = imports.HUGE
	local LOG10_EXP_LIMIT = imports.LOG10_EXP_LIMIT
	local MAX_PARSE_COORD_LIMBS = imports.MAX_PARSE_COORD_LIMBS
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local R = imports.R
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
	local isNan = imports.isNan
	local isReciprocalTrusted = imports.isReciprocalTrusted
	local __k_coordCanonicalizeOwned = imports.k_coordCanonicalizeOwned
	local __k_coordPrepend = imports.k_coordPrepend
	local __k_validOptionalSign = imports.k_validOptionalSign
	local limbCache = imports.limbCache
	local makeInfinity = imports.makeInfinity
	local makeNaN = imports.makeNaN
	local makeRawTrusted = imports.makeRawTrusted
	local min = imports.min
	local normalizeValue = imports.normalizeValue
	local policy = imports.policy
	local tcreate = imports.tcreate
	local typeof_ = imports.typeof_
	local coordCanonicalizeOwned = __k_coordCanonicalizeOwned
	local coordPrepend = __k_coordPrepend
	local validOptionalSign = __k_validOptionalSign
	function ApexNum.fromLayer(layer: number, magnitude: number, sign: number?): Value
		if not validOptionalSign(sign) or isNan(layer) or layer < 0 or layer ~= floor(layer) or isInf(layer)
			or isNan(magnitude) or magnitude < 0 then
			return makeNaN()
		end
		local coord = coordFromNumber(layer)
		if policy.limit ~= nil and #coord > policy.limit then return makeNaN() end
		local flags = if layer > MAX_SAFE_INTEGER then FLAG_APPROXIMATE else 0
		return normalizeValue(makeRawTrusted(sign or 1, flags, magnitude, coord, EMPTY_COORD, EMPTY_COORD))
	end

	function ApexNum.fromRecursiveLayer(limbs: Coord, magnitude: number?, sign: number?): Value
		if not validOptionalSign(sign) then return makeNaN() end
		local c, flags = limbCache.read(limbs)
		if c == nil then return makeNaN() end

		local m = magnitude or 10
		if isNan(m) or m < 0 then return makeNaN() end
		if flags == nil then
			flags = if #c == 2 and c[1] ~= floor(c[1]) then FLAG_APPROXIMATE else 0
		end
		if #c > 0 and m > LOG10_EXP_LIMIT and m < HUGE and sign ~= 0 then
			return makeRawTrusted(sign or 1,flags,m,c)
		end
		return normalizeValue(makeRawTrusted(sign or 1, flags, m, c, EMPTY_COORD, EMPTY_COORD))
	end

	-- Convert a positive non-hyper ApexNum scalar into a recursive coordinate.
	-- A value E(layerCoord)(mag) becomes coord {mag, ...layerCoordLimbs}.
	local function scalarToCoord(x: Value): (Coord?, boolean)
		if x.Sign <= 0 or isReciprocalTrusted(x) or hasHyperTrusted(x) then return nil, false end
		local mag = x.Mag
		if isNan(mag) or mag == HUGE then return nil, false end
		local layer = x.Layer
		if coordIsZero(layer) then
			if mag ~= floor(mag) then return nil, false end
			return coordFromNumber(mag), isApproximateTrusted(x) or mag > MAX_SAFE_INTEGER
		end
		if mag < 0 or mag ~= floor(mag) then return nil, false end
		return coordPrepend(mag, layer), true
	end

	function ApexNum.fromLayerValue(layerValue: Input, magnitude: number?, sign: number?): Value
		if not validOptionalSign(sign) then return makeNaN() end
		local layerScalar = coerce(layerValue)
		if layerScalar.Sign == 0 then
			local m = magnitude or 10
			if isNan(m) or m < 0 then return makeNaN() end
			return fromNumber((sign or 1) * m)
		end
		local c, approximate = scalarToCoord(layerScalar)
		if c == nil then return makeNaN() end
		if policy.limit ~= nil and #c > policy.limit then return makeNaN() end
		local m = magnitude or 10
		if isNan(m) or m < 0 then return makeNaN() end
		local flags = if approximate then FLAG_APPROXIMATE else 0
		return normalizeValue(makeRawTrusted(if (sign or 1) < 0 then -1 else 1, flags, m, c, EMPTY_COORD, EMPTY_COORD))
	end

	function ApexNum.promote(value: Input, magnitude: number?): Value
		return ApexNum.fromLayerValue(value, magnitude or 10, 1)
	end

	function ApexNum.promoteMany(value: Input, timesValue: number, magnitude: number?): Value
		if typeof_(timesValue) ~= "number" or isNan(timesValue) or isInf(timesValue)
			or timesValue < 0 or timesValue ~= floor(timesValue) then
			return makeNaN()
		end
		local times = timesValue
		if times == 0 then return cloneValue(coerce(value)) end

		local source = coerce(value)
		local baseCoord, approximate = scalarToCoord(source)
		if baseCoord == nil then return makeNaN() end

		local m = magnitude or 10
		if isNan(m) or m <= 0 then return makeNaN() end

		if times > R.cap+1 then return makeNaN() end
		local newLength = #baseCoord + (times - 1)
		if newLength > 63 and (#baseCoord <= 4096 or R.data[baseCoord]) then
			if m == HUGE or newLength > min(policy.limit or R.cap,R.cap) then return makeNaN() end
			local joined = R.join(m,times-1,baseCoord,0)
			if not joined then return makeNaN() end
			return normalizeValue(makeRawTrusted(1,if approximate or times > 1 then FLAG_APPROXIMATE else 0,m,joined,EMPTY_COORD,EMPTY_COORD))
		end
		if newLength > MAX_PARSE_COORD_LIMBS or (policy.limit ~= nil and newLength > policy.limit) then
			return makeNaN()
		end

		local coord: Coord = tcreate(newLength, m)
		table.move(baseCoord, 1, #baseCoord, times, coord)
		coord = coordCanonicalizeOwned(coord, newLength)

		local flags = if approximate or times > 1 then FLAG_APPROXIMATE else 0
		return normalizeValue(makeRawTrusted(1, flags, m, coord, EMPTY_COORD, EMPTY_COORD))
	end

	function ApexNum.fromRecursiveHierarchy(rankLimbs: Coord, countLimbs: Coord, layerLimbs: Coord?, magnitude: number?, sign: number?): Value
		if not validOptionalSign(sign) then return makeNaN() end
		if rawequal(rankLimbs,countLimbs) and rawequal(rankLimbs,layerLimbs) and R.data[rankLimbs] then
			local m = magnitude or 10
			if (policy.limit and #rankLimbs > policy.limit) or not (m > 0) then return makeNaN() end
			if m == HUGE then return makeInfinity(sign or 1) end
			return makeRawTrusted(sign or 1,FLAG_APPROXIMATE,m,rankLimbs,rankLimbs,rankLimbs)
		end
		local rank = limbCache.read(rankLimbs)
		local count = if rawequal(rankLimbs,countLimbs) then rank else limbCache.read(countLimbs)
		local layer = if not layerLimbs then EMPTY_COORD elseif rawequal(layerLimbs,rankLimbs) then rank elseif rawequal(layerLimbs,countLimbs) then count else limbCache.read(layerLimbs)
		if rank == nil or count == nil or layer == nil then return makeNaN() end
		if #rank == 0 or #count == 0 or coordCmp(rank, COORD_2) < 0 then return makeNaN() end

		local mag = magnitude or 10
		if isNan(mag) or mag <= 0 then return makeNaN() end
		return normalizeValue(makeRawTrusted(sign or 1, FLAG_APPROXIMATE, mag, layer, rank, count))
	end

	function ApexNum.fromContinuousHierarchy(rankLimbs: Coord, countLimbs: Coord, phase: number, layerLimbs: Coord?, magnitude: number?, sign: number?): Value
		if not validOptionalSign(sign) or typeof_(phase) ~= "number" or isNan(phase) or isInf(phase) or phase < 0 or phase >= 1 then
			return makeNaN()
		end
		local rank = limbCache.read(rankLimbs)
		local count = limbCache.read(countLimbs)
		local layer = limbCache.read(layerLimbs or EMPTY_COORD)
		if rank == nil or count == nil or layer == nil or #rank == 0 or coordCmp(rank, COORD_2) < 0 then return makeNaN() end
		if #count == 0 and phase == 0 then return makeNaN() end
		local mag = magnitude or 10
		if isNan(mag) or mag <= 0 then return makeNaN() end
		return normalizeValue(makeRawTrusted(sign or 1, FLAG_APPROXIMATE, mag, layer, rank, count, phase))
	end
	return {k_scalarToCoord = scalarToCoord}
end
