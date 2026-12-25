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
	EMPTY_COORD: Coord,
	HUGE: typeof(math.huge),
	MAX_SAFE_INTEGER: number,
	R: any,
	VALUE_TOKEN: {},
	abs: typeof(math.abs),
	coerce: (Input)->Value,
	coordEqual: (Coord,Coord)->boolean,
	floor: typeof(math.floor),
	fromNumber: (value: number) -> Value,
	isInf: (x: number) -> boolean,
	isNan: (number)->boolean,
	isNestedHyperValue: (any)->boolean,
	k_SUFFIX_TO_GROUP: {[string]: number},
	k_parseString: (string)->Value,
	limbCache: any,
	max: typeof(math.max),
	min: typeof(math.min),
	sameCore: (Value,Value)->boolean,
	sanitizeFormatBudget: (number?)->number,
	sanitizeIntegerOption: (number?,number,number,number)->number,
	sanitizePlaces: (number?,number)->number,
	sbyte: typeof(string.byte),
	sfind: typeof(string.find),
	sformat: typeof(string.format),
	slower: typeof(string.lower),
	ssub: typeof(string.sub),
	tconcat: typeof(table.concat),
	tcreate: typeof(table.create),
	tisfrozen: typeof(table.isfrozen),
	toFiniteNumberOrNil: (Value)->number?,
	tostring_: typeof(tostring),
	trim: (string)->string,
	typeof_: typeof(typeof)
}): {
	k_FIRST_SUFFIXES: {string},
	k_G_FORMATS: {string},
	k_SUFFIX_CACHE: {[number]: string},
	k_formatNestedExpression: (NestedHyper,number)->string,
	k_generatedSuffix: (number)->string?
}
	local ApexNum = imports.ApexNum
	local EMPTY_COORD = imports.EMPTY_COORD
	local HUGE = imports.HUGE
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local R = imports.R
	local VALUE_TOKEN = imports.VALUE_TOKEN
	local abs = imports.abs
	local coerce = imports.coerce
	local coordEqual = imports.coordEqual
	local floor = imports.floor
	local fromNumber = imports.fromNumber
	local isInf = imports.isInf
	local isNan = imports.isNan
	local isNestedHyperValue = imports.isNestedHyperValue
	local __k_SUFFIX_TO_GROUP = imports.k_SUFFIX_TO_GROUP
	local __k_parseString = imports.k_parseString
	local limbCache = imports.limbCache
	local max = imports.max
	local min = imports.min
	local sameCore = imports.sameCore
	local sanitizeFormatBudget = imports.sanitizeFormatBudget
	local sanitizeIntegerOption = imports.sanitizeIntegerOption
	local sanitizePlaces = imports.sanitizePlaces
	local sbyte = imports.sbyte
	local sfind = imports.sfind
	local sformat = imports.sformat
	local slower = imports.slower
	local ssub = imports.ssub
	local tconcat = imports.tconcat
	local tcreate = imports.tcreate
	local tisfrozen = imports.tisfrozen
	local toFiniteNumberOrNil = imports.toFiniteNumberOrNil
	local tostring_ = imports.tostring_
	local trim = imports.trim
	local typeof_ = imports.typeof_
	local SUFFIX_TO_GROUP = __k_SUFFIX_TO_GROUP
	local parseString = __k_parseString
	-- Formatting / exact string round-trip ------------------------------------------
	--
	-- There are two intentionally separate string surfaces:
	--   * toString()/fromString() = exact, fast, round-trippable AP3 storage text.
	--   * format()                = compact display text, lossy when hierarchy is huge.
	--
	-- Default display policy:
	--   < 1,000,000              ordinary/comma notation
	--   1e6 .. group 100         short suffix notation
	--   exponent >= 303          scientific in standard mode
	--   shallow direct layers    EE..., EEE... while <= maxChars
	--   recursive coordinates    compact L#/HR#/HC# limb summaries
	--
	-- This avoids exposing recursive internals such as C(...)^... in UI text.

	ApexNum.DEFAULT_FORMAT = "standard"
	ApexNum.SUFFIX_MAX_GROUP = 999
	ApexNum.LIMB_DISPLAY_START = 2
	ApexNum.MAX_REPEATED_E_DISPLAY = 8
	ApexNum.EXTENDED_MAX_GROUP = 999999

	local FIRST_SUFFIXES = {
		"K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No",
		"Dc", "Ud", "Dd", "Td", "Qad", "Qid", "Sxd", "Spd", "Ocd", "Nod",
		"Vg", "Uvg", "Dvg", "Tvg", "Qavg", "Qivg", "Sxvg", "Spvg", "Ovg", "Nvg",
		"Tg", "Utg", "Dtg", "Ttg", "Qatg", "Qitg", "Sxtg", "Sptg", "Octg", "Notg",
		"Qag", "Uqag", "Dqag", "Tqag", "Qaqag", "Qiqag", "Sxqag", "Spqag", "Ocqag", "Noqag",
		"Qig", "Uqig", "Dqig", "Tqig", "Qaqig", "Qiqig", "Sxqig", "Spqig", "Ocqig", "Noqig",
		"Sxg", "Usxg", "Dsxg", "Tsxg", "Qasxg", "Qisxg", "Sxsxg", "Spsxg", "Ocsxg", "Nosxg",
		"Spg", "Uspg", "Dspg", "Tspg", "Qaspg", "Qispg", "Sxspg", "Spspg", "Ocspg", "Nospg",
		"Og", "Uog", "Dog", "Tog", "Qaog", "Qiog", "Sxog", "Spog", "Ocog", "Noog",
		"Ng", "Ung", "Dng", "Tng", "Qang", "Qing", "Sxng", "Spng", "Ocng", "Nong",
		"Ce",
	}

	-- Groups 101..999 use an Apex compact triad. Every component is <= 2 chars so
	-- a three-digit mantissa + suffix stays within the requested 9-character target.
	-- The terminal group is deliberately "NoNiNg": group 999 -> 999NoNiNg.
	local SUFFIX_ONES = {"", "U", "D", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No"}
	local SUFFIX_HUNDREDS = {"", "Ce", "Du", "Tr", "Qr", "Qn", "Se", "St", "Ot", "Ni"}
	local SUFFIX_TENS = {"", "Dc", "Vg", "Tg", "Qg", "Qx", "Sg", "Pg", "Og", "Ng"}
	local SUFFIX_CACHE: {[number]: string} = tcreate(100) :: {[number]: string}
	R.suffixSlots = table.create(64)
	local function generatedSuffix(group: number): string?
		if typeof_(group) ~= "number" or isNan(group) or isInf(group)
			or group < 1 or group > ApexNum.SUFFIX_MAX_GROUP or group ~= floor(group) then
			return nil
		end
		local cached = SUFFIX_CACHE[group]
		if cached ~= nil then return cached end

		local suffix: string
		if group <= #FIRST_SUFFIXES then
			suffix = FIRST_SUFFIXES[group]
		else
			local slot = group%64+1
			local prior = R.suffixSlots[slot]
			if prior and prior[1] == group then return prior[2] end
			local ones = group % 10
			local tens = floor(group / 10) % 10
			local hundreds = floor(group / 100) % 10
			suffix = SUFFIX_ONES[ones + 1] .. SUFFIX_HUNDREDS[hundreds + 1] .. SUFFIX_TENS[tens + 1]
			if prior then
				prior[1],prior[2],prior[3] = group,suffix,slower(suffix)
			else
				R.suffixSlots[slot] = {group,suffix,slower(suffix)} :: {number|string}
			end
			return suffix
		end

		SUFFIX_CACHE[group] = suffix
		SUFFIX_TO_GROUP[suffix] = group
		SUFFIX_TO_GROUP[slower(suffix)] = group
		return suffix
	end

	-- Populate only common suffixes. Decode the other triads on demand.
	for suffixGroup = 1,#FIRST_SUFFIXES do generatedSuffix(suffixGroup) end

	function ApexNum.getSuffix(group: number): string?
		return generatedSuffix(group)
	end

	function ApexNum.suffixIndex(suffix: string): number?
		if typeof_(suffix) ~= "string" then return nil end
		if #suffix > 6 then return nil end
		local lower = slower(suffix)
		local found = SUFFIX_TO_GROUP[lower]
		if found then return found end
		for i,unit in SUFFIX_ONES do
			local pos = #unit+1
			if ssub(lower,1,pos-1) ~= slower(unit) then continue end
			local mid,tail = ssub(lower,pos,pos+1),ssub(lower,pos+2)
			for h=2,10 do
				if mid ~= slower(SUFFIX_HUNDREDS[h]) then continue end
				for j=1,10 do
					if tail == slower(SUFFIX_TENS[j]) then
						local group = (h-1)*100+(j-1)*10+i-1
						local slot = R.suffixSlots[group%64+1]
						if slot and slot[1] == group and slot[3] == lower then return group end
						local canonical = generatedSuffix(group)
						if canonical and slower(canonical) == lower then return group end
					end
				end
			end
		end
		return nil
	end

	local G_FORMATS: {string} = tcreate(17) :: {string}
	for i = 1, 17 do
		G_FORMATS[i] = "%." .. tostring_(i) .. "g"
	end

	local function f64Text(x: number): string
		if isNan(x) then return "NaN" end
		if x == HUGE then return "Infinity" end
		if x == -HUGE then return "-Infinity" end
		if abs(x) < 1e16 and x == floor(x) then return if x == 0 then "0" else tostring_(x) end
		local text = sformat("%.17g", x)
		local p = sfind(text, "e+", 1, true)
		if p ~= nil then
			return ssub(text, 1, p) .. ssub(text, p + 2)
		end
		return text
	end

	function R.encode(c)
		local t = R.data[c]
		if #t == 2 then return f64Text(t[1]).."*"..tostring_(t[2]) end
		local out = table.create(#t/2)
		for j=2,#t,2 do
			local n = t[j]-(t[j-2] or 0)
			local v = f64Text(t[j-1])
			out[j/2] = if n >= 3 then v.."*"..tostring_(n) elseif n == 2 then v..","..v else v
		end
		return tconcat(out,",")
	end
	local function coordExactText(c: Coord): string
		if R.data[c] then return R.encode(c) end
		local len = #c
		if len == 0 then return "_" end
		if len == 1 then return f64Text(c[1]) end
		if len >= 64 then
			local cached = limbCache.text[c]
			if cached then return cached end
		end

		-- RLE is deliberately only emitted for runs >=3. Two copies are shorter as
		-- "x,x" for most values and avoid parser overhead on common tiny coords.
		local chunks = if len > 4096 then {} else nil
		local parts = tcreate(min(len, 64))
		local outCount = 0
		local i = 1
		while i <= len do
			local value = c[i]
			local j = i + 1
			while j <= len and c[j] == value do
				j += 1
			end
			local run = j - i
			outCount += 1
			local text = if value > 0 and value < 1e12 and value == floor(value) then tostring_(value) else f64Text(value)
			parts[outCount] = if run >= 3 then text .. "*" .. tostring_(run) else text
			if run == 2 then
				outCount += 1
				parts[outCount] = text
			end
			if chunks and outCount >= 4096 then
				chunks[#chunks+1] = tconcat(parts,",",1,outCount)
				table.clear(parts)
				outCount = 0
			end
			i = j
		end
		local encoded = tconcat(parts, ",", 1, outCount)
		if chunks then
			if outCount > 0 then chunks[#chunks+1] = encoded end
			encoded = tconcat(chunks,",")
		end
		if len >= 64 and #encoded <= 262144 and tisfrozen(c) then
			limbCache.encode(c, encoded)
		end
		return encoded
	end

	local function nestedRankMarker(rank: Value, places: number, budget: number): string
		local rn = toFiniteNumberOrNil(rank)
		if rn == 2 then return "T" end
		if rn == 3 then return "P" end
		if rn == 4 then return "H4:" end
		local rankBudget = max(1, budget - 2)
		local rankText = ApexNum.format(rank, places, "standard", rankBudget)
		return "H" .. rankText .. ":"
	end

	local function formatNestedCompact(value: NestedHyper, places: number, budget: number, depth: number): string
		if depth > 64 then return "NH..." end
		local marker = nestedRankMarker(value.Rank, places, budget)
		local heightBudget = max(1, budget - #marker)
		local heightText: string
		if isNestedHyperValue(value.Height) then
			heightText = formatNestedCompact(value.Height :: NestedHyper, places, heightBudget, depth + 1)
		else
			heightText = if R.isRow(value.Height) then R.rowFormat(value.Height,heightBudget) else R.innerLabel(value.Height,places,heightBudget)
		end
		local out = marker .. heightText
		if #out <= budget then return out end

		-- A deep symbolic nest should stay compact just like v1.3's HR/HC/L summaries.
		-- Preserve the outer operation and depth instead of emitting a long expression.
		local depthText = tostring_(value.Depth)
		local summary = marker .. "N" .. depthText
		if #summary <= budget then return summary end
		if #marker <= budget then return marker end
		return ssub(marker, 1, budget)
	end

	local function formatNestedExpression(value: NestedHyper, depth: number): string
		if depth > 64 then return "NestedHyper<depth-limit>" end
		local rankText = ApexNum.formatStandard(value.Rank, 4, 12)
		local baseText = ApexNum.formatStandard(value.Base, 4, 18)
		local heightText: string
		if isNestedHyperValue(value.Height) then
			heightText = formatNestedExpression(value.Height :: NestedHyper, depth + 1)
		else
			heightText = ApexNum.formatStandard(value.Height :: Input, 4, 18)
		end
		local name = if rankText == "2" then "tetr" elseif rankText == "3" then "pent" elseif rankText == "4" then "hex" else "H" .. rankText
		return name .. "(" .. baseText .. "," .. heightText .. ")"
	end

	function ApexNum.formatNested(value: NestedInput, depth: number?, places: number?, maxChars: number?): string
		local digits = sanitizePlaces(places, 4)
		local budget = sanitizeFormatBudget(maxChars)
		-- hyperNested/pentNested can return an ordinary Value, not only a node.
		if not isNestedHyperValue(value) then return ApexNum.formatStandard(value, digits, budget) end
		return formatNestedCompact(value :: NestedHyper, digits, budget, sanitizeIntegerOption(depth, 0, 0, 65))
	end

	-- Only the single most recent short, immutable text is retained for each run view.
	R.encoded = setmetatable({}, {__mode="k"})
	function R.field(c)
		local t = R.data[c]
		if not t then return coordExactText(c) end
		local hit = R.encoded[c]
		if hit then return hit end
		local str = R.encode(c)
		if #str <= 256 then R.encoded[c] = str end
		return str
	end
	function R.write(x: Value): string
		local l,r,h = x.Layer,x.Rank,x.Count
		if l == r and r == h and l ~= EMPTY_COORD and R.data[l] then
			local hit = R.sharedText
			if hit and hit.coord == l and hit.sign == x.Sign and hit.flags == x.Flags and hit.mag == x.Mag and hit.phase == x.Phase then return hit.text end
			local text = (if x.Sign < 0 then "AP3|-1|" else "AP3|1|")..tostring_(x.Flags).."|"..f64Text(x.Mag).."|"..f64Text(x.Phase).."|"..R.field(l).."|=|="
			if #text <= 256 and #R.data[l] <= 32 then
				local slot = hit or {}
				slot.coord,slot.sign,slot.flags,slot.mag,slot.phase,slot.text = l,x.Sign,x.Flags,x.Mag,x.Phase,text
				R.sharedText = slot
			end
			return text
		end
		local layer = R.field(l)
		local rank = if #r > 0 and (r == l or (#r >= 64 and R.data[r] and R.data[l] and coordEqual(r,l))) then "=" else R.field(r)
		local count = if #h > 0 and (h == r or (#h >= 64 and R.data[h] and R.data[r] and coordEqual(h,r))) then "=" elseif #h > 0 and (h == l or (#h >= 64 and R.data[h] and R.data[l] and coordEqual(h,l))) then "^" else R.field(h)
		if #r > 0 and layer == rank then rank = "=" end
		if #h > 0 and (count == rank or rank == "=" and count == layer) then count = "="
		elseif #h > 0 and count == layer then count = "^" end
		return (if x.Sign < 0 then "AP3|-1|" elseif x.Sign == 0 then "AP3|0|" else "AP3|1|")..tostring_(x.Flags).."|"..f64Text(x.Mag).."|"..f64Text(x.Phase).."|"..layer.."|"..rank.."|"..count
	end
	function R.storage(value: any): string
		if isNestedHyperValue(value) then return formatNestedExpression(value :: NestedHyper, 0) end
		if typeof_(value) == "number" then
			local n = value :: number
			if n == 0 then return "0" end
			if abs(n) < HUGE then
				local short = tostring_(n)
				if abs(n) >= 1e-15 and abs(n) <= MAX_SAFE_INTEGER then return short end
				local x = fromNumber(n)
				local parsed = parseString(short)
				if x.Flags == parsed.Flags and sameCore(x,parsed) then return short end
				return R.storage(x)
			end
			return f64Text(n)
		end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		local mag = x.Mag
		if isNan(mag) then return "NaN" end
		if x.Sign == 0 then return "0" end
		if mag == HUGE then return if x.Sign < 0 then "-Infinity" else "Infinity" end

		if x.Flags == 0 and #x.Layer == 0 and #x.Rank == 0 and x.Phase == 0 then
			return tostring_(x.Sign * mag)
		end

		return R.write(x)
	end

	-- For numeric saves that must remain readable by pre-4.5 builds.
	function ApexNum.toLegacyString(value: Input): string
		return R.storage(value)
	end
	function ApexNum.toString(value: any): string
		if type(value) == "string" and sbyte(value,1) == 65 and (ssub(value,1,4) == "AX1;" or ssub(value,1,4) == "AX2;" or ssub(value,1,4) == "AX3;") then value = ApexNum.fromString(value) end
		if type(value) == "string" and (sbyte(value,1) == 123 or sbyte(value,1) == 66) then value = R.readExpression(trim(value)) end
		if type(value) == "table" then
			if value.__ApexToken == VALUE_TOKEN then
				local l,r = #value.Layer,#value.Rank
				if l == 0 and r == 0 and value.Flags == 0 and value.Phase == 0 and value.Mag < HUGE then
					return if value.Sign == 0 then "0" else tostring_(value.Sign*value.Mag)
				end
				if l+r > 0 and value.Mag < HUGE and value.Sign ~= 0 then
					if (l == 1 and r == 0 and value.Mag == 1e10) or (l == 0 and r == 1) then
						local text = R.rowLabel(value)
						if text then return text end
					end
					return R.write(value)
				end
			elseif value.Op and (ApexNum :: any).Adaptive.isExpression(value) then return (assert(((ApexNum :: any).Adaptive.encode(value)),"Graph serialization budget"))
			elseif value.Length and R.isRow(value) then return R.rowText(value)
			elseif isNestedHyperValue(value) then return R.expression(value) end
		end
		return R.storage(value)
	end
	return {k_FIRST_SUFFIXES = FIRST_SUFFIXES, k_G_FORMATS = G_FORMATS, k_SUFFIX_CACHE = SUFFIX_CACHE, k_formatNestedExpression = formatNestedExpression, k_generatedSuffix = generatedSuffix}
end
