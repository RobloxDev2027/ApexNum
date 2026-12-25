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
	FLOAT_EPSILON: number,
	HUGE: typeof(math.huge),
	LN10: number,
	MAX_SAFE_INTEGER: number,
	R: any,
	VALUE_TOKEN: {},
	abs: typeof(math.abs),
	coerce: (Input)->Value,
	floor: typeof(math.floor),
	hasHyperTrusted: (Value)->boolean,
	isInf: (x: number) -> boolean,
	isNan: (number)->boolean,
	isNestedHyperValue: (any)->boolean,
	isReciprocalTrusted: (Value)->boolean,
	k_G_FORMATS: {string},
	k_generatedSuffix: (number)->string?,
	k_nativeScientificParts: (number)->(number,number),
	log10: typeof(math.log10),
	max: typeof(math.max),
	min: typeof(math.min),
	sanitizeFormatBudget: (number?)->number,
	sanitizeIntegerOption: (number?,number,number,number)->number,
	sanitizePlaces: (number?,number)->number,
	sbyte: typeof(string.byte),
	sfind: typeof(string.find),
	sformat: typeof(string.format),
	ssub: typeof(string.sub),
	tconcat: typeof(table.concat),
	tcreate: typeof(table.create),
	toFiniteNumberOrNil: (Value)->number?,
	tonumber_: typeof(tonumber),
	tostring_: typeof(tostring),
	typeof_: typeof(typeof)
}): {
	k_commaInteger: (number)->string,
	k_compactIntegerForMeta: (number,number)->string,
	k_formatHyperCompactTrusted: (Value,number,number)->string,
	k_limbSummary: (string,Coord,number)->string,
	k_minimumMantissaChars: (number)->number
}
	local ApexNum = imports.ApexNum
	local EMPTY_COORD = imports.EMPTY_COORD
	local FLOAT_EPSILON = imports.FLOAT_EPSILON
	local HUGE = imports.HUGE
	local LN10 = imports.LN10
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local R = imports.R
	local VALUE_TOKEN = imports.VALUE_TOKEN
	local abs = imports.abs
	local coerce = imports.coerce
	local floor = imports.floor
	local hasHyperTrusted = imports.hasHyperTrusted
	local isInf = imports.isInf
	local isNan = imports.isNan
	local isNestedHyperValue = imports.isNestedHyperValue
	local isReciprocalTrusted = imports.isReciprocalTrusted
	local __k_G_FORMATS = imports.k_G_FORMATS
	local __k_generatedSuffix = imports.k_generatedSuffix
	local __k_nativeScientificParts = imports.k_nativeScientificParts
	local log10 = imports.log10
	local max = imports.max
	local min = imports.min
	local sanitizeFormatBudget = imports.sanitizeFormatBudget
	local sanitizeIntegerOption = imports.sanitizeIntegerOption
	local sanitizePlaces = imports.sanitizePlaces
	local sbyte = imports.sbyte
	local sfind = imports.sfind
	local sformat = imports.sformat
	local ssub = imports.ssub
	local tconcat = imports.tconcat
	local tcreate = imports.tcreate
	local toFiniteNumberOrNil = imports.toFiniteNumberOrNil
	local tonumber_ = imports.tonumber_
	local tostring_ = imports.tostring_
	local typeof_ = imports.typeof_
	local G_FORMATS = __k_G_FORMATS
	local generatedSuffix = __k_generatedSuffix
	local nativeScientificParts = __k_nativeScientificParts
	local function commaInteger(n: number): string
		local negative = n < 0
		local an = abs(n)
		if an >= 1000 and an < 1000000 and an == floor(an) then
			local digits = tostring_(an)
			return (if negative then "-" else "") .. ssub(digits,1,#digits-3) .. "," .. ssub(digits,-3)
		end
		local digits = sformat("%.0f", an)
		local length = #digits
		if length <= 3 then return (negative and "-" or "") .. digits end
		local first = length % 3
		if first == 0 then first = 3 end
		local out = tcreate(floor((length - 1) / 3) + 1)
		local count = 1
		out[count] = ssub(digits, 1, first)
		local pos = first + 1
		while pos <= length do
			count += 1
			out[count] = ssub(digits, pos, pos + 2)
			pos += 3
		end
		return (negative and "-" or "") .. tconcat(out, ",")
	end

	local function normalizeDisplayFloatText(text: string): string
		local p = sfind(text, "e+", 1, true)
		if p ~= nil then
			text = ssub(text, 1, p) .. ssub(text, p + 2)
		end

		if sfind(text, ".", 1, true) ~= nil
			and sfind(text, "e", 1, true) == nil
			and sfind(text, "E", 1, true) == nil
		then
			local last = #text
			while last > 0 and sbyte(text, last) == 48 do last -= 1 end
			if last > 0 and sbyte(text, last) == 46 then last -= 1 end
			if last ~= #text then text = ssub(text, 1, last) end
		end

		if text == "-0" then return "0" end
		return text
	end

	-- Round once. Allow at most one millionth of a display unit for log
	-- reconstruction error near a midpoint. The stored magnitude never changes.
	function R.coefficient(m: number, p: number, lg: number?, source: number?, offset: number?): string
		if m == 0 then return "0" end
		if m < 1 and p <= 12 then
			local e = floor(log10(m))
			if e >= -4 then
				local scale = 10^(p-1-e)
				local z = m*scale
				if abs(z-floor(z)-0.5) <= z*FLOAT_EPSILON*2 then
					return tostring_(tonumber_(R.nativeLabel(m,p,false)))
				end
				return tostring_(floor(z+0.5)/scale)
			end
		end
		if p > 12 or m < 1 or m >= 1000 then return sformat(G_FORMATS[p],m) end
		local whole = if m < 10 then 1 elseif m < 100 then 2 else 3
		local scale = 10^abs(p-whole)
		local z = if p >= whole then m*scale else m/scale
		local integer = floor(z)
		local tolerance = if lg then min(1e-6,z*FLOAT_EPSILON*(2+abs(lg)*LN10)) else z*FLOAT_EPSILON*2
		-- Re-read the original decimal around native ties. Neighbouring doubles
		-- may have landed on the same scaled coefficient after division.
		if source and abs(z-integer-0.5) <= tolerance then
			local label = R.nativeLabel(source,p,false)
			local pos = sfind(label,"e",1,true) :: number
			local shift = (tonumber_(ssub(label,pos+1)) :: number)-(offset or 0)
			return tostring_(tonumber_(ssub(label,1,pos)..tostring_(shift)))
		end
		if z-integer >= 0.5-tolerance then integer += 1 end
		return tostring_(if p >= whole then integer/scale else integer*scale)
	end

	-- Take the shortest native decimal apart without recomputing its logarithm.
	-- A discarded digit of five carries away from zero on either sign.
	function R.nativeLabel(n: number, places: number?, engineering: boolean): string
		local s = tostring_(abs(n))
		local mark = sfind(s,"e",1,true)
		local e = 0
		if mark then
			e = tonumber_(ssub(s,mark+1)) :: number
			s = ssub(s,1,mark-1)
		end
		local dot = sfind(s,".",1,true)
		e += (dot or (#s+1))-2
		if dot then s = ssub(s,1,dot-1)..ssub(s,dot+1) end
		local first = sfind(s,"[1-9]") :: number
		if first > 1 then s = ssub(s,first); e -= first-1 end
		if places ~= nil then
			local p = sanitizePlaces(places,4)
			if #s > p then
				if sbyte(s,p+1) >= 53 then
					s = tostring_((tonumber_(ssub(s,1,p)) :: number)+1)
					if #s > p then e += 1; s = "1" end
				else s = ssub(s,1,p) end
			end
		end
		local last = #s
		while last > 1 and sbyte(s,last) == 48 do last -= 1 end
		if last < #s then s = ssub(s,1,last) end
		local shift = if engineering then e%3 else 0
		local whole = 1+shift
		if #s < whole then s ..= string.rep("0",whole-#s)
		elseif #s > whole then s = ssub(s,1,whole).."."..ssub(s,whole+1) end
		return (if n < 0 then "-" else "")..s.."e"..tostring_(e-shift)
	end

	local function engineeringMantissaText(mantissa: number, exponent: number, sig: number): (string, number)
		local text = normalizeDisplayFloatText(sformat(G_FORMATS[sig], mantissa))
		local rounded = tonumber_(text)
		if rounded ~= nil and abs(rounded) >= 1000 then
			rounded /= 1000
			exponent += 3
			text = normalizeDisplayFloatText(sformat(G_FORMATS[sig], rounded))
		end
		return text, exponent
	end

	local function sigBudget(n: number, budget: number, preferredSig: number?): string
		if isNan(n) then return "NaN" end
		if n == HUGE then return "Infinity" end
		if n == -HUGE then return "-Infinity" end
		budget = sanitizeIntegerOption(budget, ApexNum.DEFAULT_MAX_FORMAT_CHARS, 1, 4096)
		local preferred = sanitizePlaces(preferredSig, 6)
		local maxSig = min(15, preferred, budget + 2)

		-- Most values fit on the first or second try; skip unnecessary precision passes.
		local sig = maxSig
		local best = ""
		while sig >= 1 do
			local text = normalizeDisplayFloatText(sformat(G_FORMATS[sig], n))
			if #text <= budget then return text end
			best = text
			local over = #text - budget
			sig -= max(1, over)
		end

		if #best <= budget then return best end
		if n == 0 then return "0" end

		local e = floor(log10(abs(n)))
		local prefix = if n < 0 then "-" else ""
		local short = prefix .. "E" .. tostring_(e)
		if #short <= budget then return short end
		return ssub(short, 1, budget)
	end

	local function minimumMantissaChars(mantissa: number): number
		if mantissa >= 100 then return 3 end
		if mantissa >= 10 then return 2 end
		return 1
	end

	local function compactPositiveScalar(n: number, budget: number, allowComma: boolean): string
		if n < 1000 then return sigBudget(n, budget, min(6, budget)) end
		if allowComma and n < 1000000 and n == floor(n) then
			local comma = commaInteger(n)
			if #comma <= budget then return comma end
		end

		local group = floor(log10(n) / 3)
		if group >= 1 and group <= ApexNum.SUFFIX_MAX_GROUP then
			local suffix = generatedSuffix(group) :: string
			local mantissa = n / (10 ^ (group * 3))
			local available = budget - #suffix
			if available >= minimumMantissaChars(mantissa) then return sigBudget(mantissa, available, available) .. suffix end
		end

		local e = floor(log10(n))
		return "E" .. compactPositiveScalar(e, max(1, budget - 1), true)
	end

	local compactIntegerForMeta: (n: number, budget: number) -> string
	compactIntegerForMeta = function(n: number, budget: number): string
		n = max(0, floor(n))
		if n < 1000 then return tostring_(n) end
		if n < 1000000 then
			local c = commaInteger(n)
			if #c <= budget then return c end
		end
		return compactPositiveScalar(n, budget, false)
	end

	local coordDominantText: (c: Coord, budget: number) -> string
	coordDominantText = function(c: Coord, budget: number): string
		if #c == 0 then return "0" end
		local dominant = c[#c]
		if dominant == floor(dominant) and dominant <= MAX_SAFE_INTEGER then
			return compactIntegerForMeta(dominant, budget)
		end
		return compactPositiveScalar(dominant, budget, false)
	end

	local function limbSummary(marker: string, c: Coord, budget: number): string
		if #c == 0 then return marker .. "0" end
		local limbCountText = compactIntegerForMeta(#c, max(1, budget - #marker))
		if #c == 1 then
			local directBudget = max(1, budget - #marker)
			return marker .. compactIntegerForMeta(c[1], directBudget)
		end
		local head = marker .. limbCountText .. ":"
		local tailBudget = max(1, budget - #head)
		local tail = coordDominantText(c, tailBudget)
		local candidate = head .. tail
		if #candidate <= budget then return candidate end
		return marker .. limbCountText
	end

	local function formatHyperCompactTrusted(x: Value, places: number, budget: number): string
		local prefix = if x.Sign < 0 then "-" else ""
		local innerBudget = max(1, budget - #prefix)
		local rank = x.Rank
		local count = x.Count
		local phase = x.Phase

		local body: string
		if #rank == 1 then
			local r = rank[1]
			local marker = if r == 2 then "T" elseif r == 3 then "P" elseif r == 4 then "H4:" else "H" .. compactIntegerForMeta(r, 3) .. ":"
			if #count <= 1 then
				local whole = if #count == 0 then 1 else count[1] + 1
				local heightText: string
				if phase == 0 then
					heightText = compactIntegerForMeta(whole, max(1, innerBudget - #marker))
				else
					heightText = sigBudget(whole + phase, max(1, innerBudget - #marker), min(places, 6))
				end
				body = marker .. heightText
			else
				local head = marker .. "C"
				body = head .. compactIntegerForMeta(#count, max(1, innerBudget - #head))
				if phase ~= 0 and #body + 1 <= innerBudget then body ..= "+" end
			end
		else
			local head = "HR" .. compactIntegerForMeta(#rank, max(1, innerBudget - 3)) .. ":"
			body = head .. coordDominantText(rank, max(1, innerBudget - #head))
		end

		if #body > innerBudget then
			body = if #rank > 1 then "HR" .. compactIntegerForMeta(#rank, max(1, innerBudget - 2)) else "H" .. compactIntegerForMeta(rank[1], max(1, innerBudget - 1))
		end
		return prefix .. body
	end

	function ApexNum.toScientific(value: Input, places: number?): string

		if typeof_(value) == "number" then
			local n = value :: number
			if isNan(n) then return "NaN" end
			if n == 0 then return "0" end
			if isInf(n) then return if n < 0 then "-Infinity" else "Infinity" end
			return R.nativeLabel(n,places,false)
		end

		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		local mag = x.Mag
		if isNan(mag) then return "NaN" end
		if x.Sign == 0 then return "0" end
		if mag == HUGE then return if x.Sign < 0 then "-Infinity" else "Infinity" end

		local n = toFiniteNumberOrNil(x)
		if n ~= nil and n ~= 0 and x.Layer == EMPTY_COORD then
			return R.nativeLabel(n,places,false)
		end

		local layer = x.Layer
		if not hasHyperTrusted(x) then
			local logValue: number? = nil
			if #layer == 1 and layer[1] == 1 then
				logValue = if isReciprocalTrusted(x) then -mag else mag
			elseif #layer == 0 and isReciprocalTrusted(x) then
				logValue = -log10(mag)
			end

			if logValue ~= nil then
				local e = floor(logValue)
				local m = 10 ^ (logValue - e)
				local prefix = if x.Sign < 0 then "-" else ""
				local text: string
				text = R.coefficient(m,sanitizePlaces(places,12),logValue)
				if (tonumber_(text) or 0) >= 10 then text,e = "1",e+1 end
				return prefix .. text .. "e" .. (if abs(e)>MAX_SAFE_INTEGER then "("..tostring_(e)..")" else tostring_(e))
			end
		end

		return ApexNum.formatStandard(x,sanitizePlaces(places,4),ApexNum.DEFAULT_MAX_FORMAT_CHARS)
	end

	function ApexNum.formatScientific(value: NestedInput, places: number?): string
		if isNestedHyperValue(value) then return ApexNum.formatNested(value :: NestedHyper, 0, places) end
		return ApexNum.toScientific(value :: Input, places)
	end

	function ApexNum.formatEngineering(value: NestedInput, places: number?): string
		if isNestedHyperValue(value) then return ApexNum.formatNested(value :: NestedHyper, 0, places) end
		local p = sanitizePlaces(places,4)
		local m,e
		if type(value) == "number" and value ~= 0 and abs(value) < HUGE then
			m,e = nativeScientificParts(value)
		else
			m,e = ApexNum.scientificParts(value :: Input)
		end
		if not m or not e or m == 0 or abs(e) > MAX_SAFE_INTEGER then return ApexNum.toScientific(value :: Input,p) end
		local shift = e % 3
		local exp = e - shift
		local mantissa = m * (if shift == 2 then 100 elseif shift == 1 then 10 else 1)
		local text, adjusted = engineeringMantissaText(mantissa,exp,p)
		local rounded = tonumber_(text)
		if rounded and abs(rounded) >= 1 and rounded == floor(rounded) then text = tostring_(rounded) end
		return text .. "e" .. tostring_(adjusted)
	end

	function ApexNum.formatComma(value: NestedInput, places: number?): string
		if isNestedHyperValue(value) then return ApexNum.formatNested(value :: NestedHyper, 0, places) end
		local p = sanitizePlaces(places, 6)
		if typeof_(value) == "number" then
			local n = value :: number
			if not isNan(n) and not isInf(n) and n == floor(n) and abs(n) <= MAX_SAFE_INTEGER then
				return commaInteger(n)
			end
			return sigBudget(n, 24, p)
		end

		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value :: Input)
		local n = toFiniteNumberOrNil(x)
		if n == nil then return ApexNum.formatStandard(x, sanitizePlaces(places, 4), ApexNum.DEFAULT_MAX_FORMAT_CHARS) end
		if n == floor(n) and abs(n) <= MAX_SAFE_INTEGER then return commaInteger(n) end
		return sigBudget(n, 24, p)
	end

	function ApexNum.formatLimb(value: NestedInput, maxChars: number?): string
		if isNestedHyperValue(value) then return ApexNum.formatNested(value :: NestedHyper, 0, 4, maxChars) end
		local budget = sanitizeFormatBudget(maxChars)
		if typeof_(value) == "number" then return ApexNum.formatStandard(value,4,budget) end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value :: Input)
		local prefix = if x.Sign < 0 then "-" else ""
		local inner = max(1, budget - #prefix)
		if hasHyperTrusted(x) then
			local rank = x.Rank
			if #rank >= 2 then return prefix .. limbSummary("HR", rank, inner) end
			local count = x.Count
			if #count >= 2 then return prefix .. limbSummary("HC", count, inner) end
			return prefix .. limbSummary("H", rank, inner)
		end
		return prefix .. limbSummary("L", x.Layer, inner)
	end

	-- Display suffixes never enter the parser's reverse lookup.
	return {k_commaInteger = commaInteger, k_compactIntegerForMeta = compactIntegerForMeta, k_formatHyperCompactTrusted = formatHyperCompactTrusted, k_limbSummary = limbSummary, k_minimumMantissaChars = minimumMantissaChars}
end
