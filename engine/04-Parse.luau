--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Coord = Types.Coord
type Value = Types.Value
type NestedHyper = Types.NestedHyper
type Input = Types.Input
type Row = Types.Row
type Expression = Types.Expression

-- Component installer
return function(imports: {
	ApexNum: any,
	COORD_1: Coord,
	COORD_2: Coord,
	EMPTY_COORD: Coord,
	FLAG_APPROXIMATE: number,
	FLAG_RECIPROCAL: number,
	HUGE: typeof(math.huge),
	LOG10_EXP_LIMIT: number,
	MAX_PARSE_COORD_LIMBS: number,
	MAX_SAFE_INTEGER: number,
	MIN_NORMAL: number,
	R: any,
	VALID_FLAG_MASK: number,
	VALUE_MT: any,
	VALUE_TOKEN: {},
	abs: typeof(math.abs),
	cloneValue: (x: Value) -> Value,
	coordCmp: (Coord,Coord)->number,
	coordFromNumber: (number)->Coord,
	floor: typeof(math.floor),
	fromNumber: (value: number) -> Value,
	isApexValue: (any)->boolean,
	isInf: (x: number) -> boolean,
	isNan: (number)->boolean,
	k_SUFFIX_TO_GROUP: {[string]: number},
	k_coordCanonicalizeOwned: (Coord,number)->Coord,
	k_coordDirect: (number)->Coord,
	k_fromScientific: (number,number)->Value,
	makeInfinity: (sign: number) -> Value,
	makeNaN: () -> Value,
	makeRawTrusted: (number,number,number,Coord?,Coord?,Coord?,number?)->Value,
	makeZero: () -> Value,
	min: typeof(math.min),
	normalizeValue: (Value)->Value,
	policy: {limit:number?},
	sbyte: typeof(string.byte),
	sfind: typeof(string.find),
	sgsub: typeof(string.gsub),
	slower: typeof(string.lower),
	ssub: typeof(string.sub),
	tcreate: typeof(table.create),
	tonumber_: typeof(tonumber),
	tostring_: typeof(tostring),
	trim: (string)->string,
	typeof_: typeof(typeof)
}): {
	coerce: (Input)->Value,
	k_parseString: (string)->Value,
	textCache: any
}
	local ApexNum = imports.ApexNum
	local COORD_1 = imports.COORD_1
	local COORD_2 = imports.COORD_2
	local EMPTY_COORD = imports.EMPTY_COORD
	local FLAG_APPROXIMATE = imports.FLAG_APPROXIMATE
	local FLAG_RECIPROCAL = imports.FLAG_RECIPROCAL
	local HUGE = imports.HUGE
	local LOG10_EXP_LIMIT = imports.LOG10_EXP_LIMIT
	local MAX_PARSE_COORD_LIMBS = imports.MAX_PARSE_COORD_LIMBS
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local MIN_NORMAL = imports.MIN_NORMAL
	local R = imports.R
	local VALID_FLAG_MASK = imports.VALID_FLAG_MASK
	local VALUE_MT = imports.VALUE_MT
	local VALUE_TOKEN = imports.VALUE_TOKEN
	local abs = imports.abs
	local cloneValue = imports.cloneValue
	local coordCmp = imports.coordCmp
	local coordFromNumber = imports.coordFromNumber
	local floor = imports.floor
	local fromNumber = imports.fromNumber
	local isApexValue = imports.isApexValue
	local isInf = imports.isInf
	local isNan = imports.isNan
	local __k_SUFFIX_TO_GROUP = imports.k_SUFFIX_TO_GROUP
	local __k_coordCanonicalizeOwned = imports.k_coordCanonicalizeOwned
	local __k_coordDirect = imports.k_coordDirect
	local __k_fromScientific = imports.k_fromScientific
	local makeInfinity = imports.makeInfinity
	local makeNaN = imports.makeNaN
	local makeRawTrusted = imports.makeRawTrusted
	local makeZero = imports.makeZero
	local min = imports.min
	local normalizeValue = imports.normalizeValue
	local policy = imports.policy
	local sbyte = imports.sbyte
	local sfind = imports.sfind
	local sgsub = imports.sgsub
	local slower = imports.slower
	local ssub = imports.ssub
	local tcreate = imports.tcreate
	local tonumber_ = imports.tonumber_
	local tostring_ = imports.tostring_
	local trim = imports.trim
	local typeof_ = imports.typeof_
	local SUFFIX_TO_GROUP = __k_SUFFIX_TO_GROUP
	local coordCanonicalizeOwned = __k_coordCanonicalizeOwned
	local coordDirect = __k_coordDirect
	local fromScientific = __k_fromScientific
	local function parseCoordExact(text: string, dense: boolean?): Coord?
		if text == "_" then return EMPTY_COORD end
		if #text == 0 or sbyte(text,#text) == 44 then return nil end
		if #text == 1 then
			local n = sbyte(text,1)-48
			if n >= 0 and n <= 9 then return coordDirect(n) end
			return nil
		end

		local configuredLimit = policy.limit
		local limit = if configuredLimit == nil then MAX_PARSE_COORD_LIMBS else min(configuredLimit, MAX_PARSE_COORD_LIMBS)
		local count = 0
		local pos = 1
		local length = #text
		local nextStar = sfind(text, "*", 1, true)
		if nextStar and not dense and length <= 48 and not sfind(text,",",1,true) then
			local v = tonumber_(ssub(text,1,nextStar-1))
			local digits = ssub(text,nextStar+1)
			local n = tonumber_(digits)
			if not v or not (v >= 0 and v < HUGE) or not n or #digits > 16 or n < 2 or n > min(configuredLimit or R.cap,R.cap) or tostring_(n) ~= digits or n ~= floor(n) then return nil end
			if n >= 64 and v > 64 and v <= MAX_SAFE_INTEGER and v == floor(v) then return R.view({v,n}) end
			return R.finish({v,n})
		end
		local out: Coord = {}
		local runs = if nextStar and not dense then {} else nil
		if runs then limit = min(configuredLimit or R.cap,R.cap) end

		while pos <= length do
			local comma = sfind(text, ",", pos, true)
			local stop = if comma ~= nil then comma - 1 else length
			if stop < pos then return nil end

			local star = if nextStar and nextStar <= stop then nextStar else nil
			if star then nextStar = sfind(text, "*", stop + 2, true) end

			local numberStop = if star ~= nil then star - 1 else stop
			local n = tonumber_(ssub(text, pos, numberStop))
			if n == nil or isNan(n) or isInf(n) or n < 0 then return nil end

			local repeatCount = 1
			if star ~= nil then
				local digits = ssub(text,star+1,stop)
				if #digits > 16 or not string.match(digits,"^[1-9]%d*$") then return nil end
				local r = tonumber_(digits)
				if r == nil or isNan(r) or isInf(r) or r < 2 or r ~= floor(r) then return nil end
				repeatCount = r
			end

			if count + repeatCount > limit then return nil end
			if runs then
				R.push(runs,n,repeatCount)
				if #runs > 2*R.maxRuns then return parseCoordExact(text,true) end
			elseif repeatCount >= 32 and comma == nil and count <= 32 then
				local filled = tcreate(count + repeatCount, n)
				table.move(out, 1, count, 1, filled)
				out = filled
			elseif repeatCount == 1 then
				out[count + 1] = n
			else
				for i = count + 1, count + repeatCount do out[i] = n end
			end
			count += repeatCount

			if comma == nil then break end
			pos = comma + 1
		end

		if runs then
			local result = R.finish(runs)
			if result and #result <= limit then return result end
			return nil
		end
		if count == 0 then return EMPTY_COORD end
		while count > 0 and out[count] == 0 do
			(out :: {number?})[count] = nil
			count -= 1
		end
		if count == 0 then return EMPTY_COORD end
		if count == 1 then
			if out[1] ~= floor(out[1]) then return nil end
			local direct = coordDirect(out[1])
			if policy.limit ~= nil and #direct > policy.limit then return nil end
			return direct
		end

		if out[count] > MAX_SAFE_INTEGER or out[count] ~= floor(out[count]) then return nil end
		local canonical = coordCanonicalizeOwned(out, count)
		local canonicalLen = #canonical
		if canonicalLen > 0 and canonical[canonicalLen] ~= floor(canonical[canonicalLen]) then return nil end
		if canonicalLen == 1 and canonical[1] ~= floor(canonical[1]) then return nil end
		if policy.limit ~= nil and canonicalLen > policy.limit then return nil end
		return canonical
	end

	local function parseStructuralString(s: string): Value?
		local tag = ssub(s,1,4)
		local v3 = tag == "AP3|"
		if not v3 and tag ~= "AP2|" then return nil end

		local p1 = sfind(s, "|", 5, true)
		if p1 == nil then return makeNaN() end
		local p2 = sfind(s, "|", p1 + 1, true)
		if p2 == nil then return makeNaN() end
		local p3 = sfind(s, "|", p2 + 1, true)
		if p3 == nil then return makeNaN() end
		local p4 = sfind(s, "|", p3 + 1, true)
		if p4 == nil then return makeNaN() end
		local p5 = sfind(s, "|", p4 + 1, true)
		if p5 == nil then return makeNaN() end
		local p6 = sfind(s, "|", p5 + 1, true)
		if p6 == nil then return makeNaN() end

		local sign = tonumber_(ssub(s, 5, p1 - 1))
		local flags = tonumber_(ssub(s, p1 + 1, p2 - 1))
		local mag = tonumber_(ssub(s, p2 + 1, p3 - 1))
		local phase = tonumber_(ssub(s, p3 + 1, p4 - 1))
		if sign == nil or flags == nil or mag == nil or phase == nil then return makeNaN() end
		if sign ~= -1 and sign ~= 0 and sign ~= 1 then return makeNaN() end
		if flags ~= floor(flags) or flags < 0 or flags > VALID_FLAG_MASK then return makeNaN() end
		if isNan(mag) or mag < 0 or isNan(phase) or isInf(phase) or phase < 0 or phase >= 1 then return makeNaN() end

		local layer = parseCoordExact(ssub(s, p4 + 1, p5 - 1))
		-- The compressed coordinate is already validated. Keep the canonical AP3
		-- round-trip check in parseString while avoiding three repeated sanitizations.
		if v3 and layer and R.data[layer] and phase == 0 and sign ~= 0 and mag < HUGE
			and p6 == p5+2 and #s == p6+1 and sbyte(s,p5+1)==61 and sbyte(s,p6+1)==61 then
			return makeRawTrusted(sign,flags,mag,layer,layer,layer,0)
		end
		local r = ssub(s,p5+1,p6-1)
		local h = ssub(s,p6+1)
		local rank = if v3 and r == "=" then layer else parseCoordExact(r)
		local count = if v3 and h == "=" then rank elseif v3 and h == "^" then layer else parseCoordExact(h)
		if layer == nil or rank == nil or count == nil then return makeNaN() end
		if #rank == 0 and (#count > 0 or phase ~= 0) then return makeNaN() end
		if #rank > 0 and (coordCmp(rank,COORD_2) < 0 or (#count == 0 and phase == 0)) then return makeNaN() end
		if #rank == 0 and #layer > 0 and mag > LOG10_EXP_LIMIT and mag < HUGE and sign ~= 0 then
			return makeRawTrusted(sign,flags,mag,layer)
		end

		local out = normalizeValue(makeRawTrusted(sign, flags, mag, layer, rank, count, phase))
		if out.Sign ~= sign or out.Flags ~= flags or out.Mag ~= mag or out.Phase ~= phase
			or out.Layer ~= layer or out.Rank ~= rank or out.Count ~= count then
			return makeNaN()
		end
		return out
	end

	-- Check each thousands group before removing separators. AP2 has its own grammar.
	local function ungroupDecimal(s: string, comma: number): string?
		local first = 1
		local point = false
		for i=1,#s do
			local c = sbyte(s,i)
			if c == 44 then
				if point or i == first or i-first > 3 or i+3 > #s then return nil end
				for j=i+1,i+3 do
					local d = sbyte(s,j)
					if d < 48 or d > 57 then return nil end
				end
				local after = sbyte(s,i+4)
				if after and after >= 48 and after <= 57 then return nil end
				first = i+1
			elseif c == 46 then
				point = true
			elseif c == 69 or c == 101 or c == 43 or c == 45 then
				point,first = false,i+1
			elseif c < 48 or c > 57 then
				if i < comma or sfind(s,",",i,true) then return nil end
				break
			end
		end
		return (sgsub(s,",",""))
	end

	local function parseString(text: string): Value
		if typeof_(text) ~= "string" or #text > 100663296 then return makeNaN() end
		local first = sbyte(text, 1)
		if not first then return makeNaN() end
		local s = text
		if first <= 32 or sbyte(s, #s) <= 32 then
			s = trim(s)
			first = sbyte(s, 1)
			if not first then return makeNaN() end
		end
		if first == 123 then return R.numericRow(s) end
		if first == 65 then
			local x = parseStructuralString(s)
			if not x then return makeNaN() end
			if sbyte(s,3) == 51 then
				if x.Sign == 0 or not (x.Mag < HUGE) or (x.Flags == 0 and #x.Layer == 0 and #x.Rank == 0) then return makeNaN() end
				if R.write(x) ~= s then return makeNaN() end
			end
			return x
		end
		local comma = sfind(s,",",1,true)
		if comma then
			local clean = ungroupDecimal(s,comma)
			if not clean then return makeNaN() end
			s = clean
		end
		local start = if first == 45 or first == 43 then 2 else 1
		local lead = if start == 1 then first else sbyte(s, 2)
		if not lead then return makeNaN() end
		if lead == 69 or lead == 101 then
			local pos = start + 1
			while pos <= #s do
				local c = sbyte(s, pos)
				if c ~= 69 and c ~= 101 then break end
				pos += 1
			end
			local tail = ssub(s, pos)
			local top = tonumber_(tail)
			if top == nil or not (abs(top) < HUGE) or sfind(tail,"%s") or sfind(tail,"^[+-]?0[xX]") then return makeNaN() end
			local sign = if first == 45 then -1 else 1
			if top < 0 then
				if pos ~= start + 1 then return makeNaN() end
				return fromScientific(sign, top)
			end
			return normalizeValue(makeRawTrusted(sign, 0, top, coordFromNumber(pos-start), EMPTY_COORD, EMPTY_COORD))
		end
		if lead == 73 or lead == 105 then
			local lower = slower(ssub(s,start))
			if lower == "inf" or lower == "infinity" then return makeInfinity(if first == 45 then -1 else 1) end
			return makeNaN()
		end
		if lead ~= 46 and (lead < 48 or lead > 57) then return makeNaN() end
		if sfind(s,"%s") or sfind(s,"^[+-]?0[xX]") then return makeNaN() end
		local last = sbyte(s,#s)
		if last >= 48 and last <= 57 then
			local direct = tonumber_(s)
			if direct and abs(direct) >= 1e-15 and abs(direct) <= MAX_SAFE_INTEGER then return fromNumber(direct) end
		end
		if last >= 65 and last <= 122 then
			local pos = #s
			while pos > start do
				local b = sbyte(s,pos-1)
				if b < 65 or b > 122 then break end
				pos -= 1
			end
			local suffix = ssub(s,pos)
			local group = SUFFIX_TO_GROUP[suffix] or (ApexNum :: any).suffixIndex(suffix)
			if group then
				local man = tonumber_(ssub(s,1,pos-1))
				if man then return fromScientific(man,group*3) end
			end
		end
		local e = sfind(s,"e",1,true) or sfind(s,"E",1,true)
		if e and e > start and e < #s then
			local head = ssub(s,1,e-1)
			local man = tonumber_(head)
			if man and not sfind(head,"E",1,true) then
				local exponent = ssub(s,e+1)
				local power = tonumber_(exponent)
				if power and abs(power) < HUGE and string.match(exponent,"^[+-]?%d+$") then
					if abs(man) < HUGE and (man ~= 0 or #s < 309) then return fromScientific(man,power) end
				end
			end
		end
		local direct = tonumber_(s)
		if #s >= 309 and (direct == nil or abs(direct) < MIN_NORMAL or abs(direct) == HUGE) then
			-- Recover the significant digits before converting an oversized decimal to a double.
			local body,exp = s,0
			if e then
				local tail = ssub(s,e+1)
				local k = tonumber_(tail)
				if not k or not (abs(k) < HUGE) or not string.match(tail,"^[+-]?%d+$") then return makeNaN() end
				body,exp = ssub(s,1,e-1),k
			end
			local digits = ssub(body,start)
			if sfind(digits,"[^%d.]") or not sfind(digits,"%d") then return makeNaN() end
			local point = sfind(digits,".",1,true)
			local whole = if point then point-1 else #digits
			if point and sfind(digits,".",point+1,true) then return makeNaN() end
			if point then digits = ssub(digits,1,point-1)..ssub(digits,point+1) end
			local pos = sfind(digits,"[1-9]")
			if not pos then return makeZero() end
			local m = tonumber_(ssub(digits,pos,pos).."."..ssub(digits,pos+1,pos+18))
			if m then return fromScientific(if first == 45 then -m else m,exp+whole-pos) end
		end
		if direct and abs(direct) < HUGE then return fromNumber(direct) end
		return makeNaN()
	end

	local function coerce(value: Input): Value
		local kind = typeof_(value)
		if kind == "table" then
			local t = value :: any
			if t.__ApexToken == VALUE_TOKEN then return t :: Value end
			return makeNaN()
		end
		if kind == "number" then return fromNumber(value :: number) end
		if kind == "string" then return parseString(value :: string) end
		return makeNaN()
	end

	function ApexNum.new(value: Input?, exponent: number?): Value
		if value == nil then
			if exponent ~= nil then return makeNaN() end
			return makeZero()
		end

		local kind = typeof_(value)
		if exponent ~= nil then
			if kind ~= "number" or typeof_(exponent) ~= "number" then return makeNaN() end
			-- Scientific input is always normalized by fromScientific(). For example
			-- new(1097, 294) == new(1.097, 297), never a preserved "1097e294" form.
			return fromScientific(value :: number, exponent)
		end

		if kind == "number" then return fromNumber(value :: number) end
		if kind == "string" then return parseString(value :: string) end
		if kind == "table" and isApexValue(value) then return cloneValue(value :: Value) end
		return makeNaN()
	end

	ApexNum.fromNumber = fromNumber
	ApexNum.fromScientific = fromScientific
	-- Admit only consecutive repeats. Single-use strings never allocate a cache entry.
	local textCache = {last = "", value = nil :: Value?, decimal = "", number = 0, limit = nil :: number?}
	function textCache.read(text: string, borrow: boolean): Value
		if typeof_(text) ~= "string" or #text > 100663296 then return makeNaN() end
		if #text > 4096 or (#text > 96 and sbyte(text,1) ~= 65) then return parseString(text) end
		local repeated = textCache.last == text and textCache.limit == policy.limit
		if repeated then
			local found = textCache.value
			if found then return if borrow then found else cloneValue(found) end
		else
			textCache.last,textCache.limit = text,policy.limit
			textCache.value = nil
		end
		local x = parseString(text)
		if repeated and x.Mag == x.Mag and (#x.Layer+#x.Rank+#x.Count <= 4096 or #text <= 512) then
			textCache.value = x
			if not borrow then return cloneValue(x) end
		end
		return x
	end

	-- Split a large scientific exponent before native conversion can overflow or underflow.
	function textCache.scientific(value: string, e: number): Value?
		local power = ssub(value,e+1)
		local ex = tonumber_(power)
		if not ex or not (math.abs(ex) > 308 and math.abs(ex) < HUGE) or not string.match(power,"^[+-]?%d+$") then return nil end
		local head = ssub(value,1,e-1)
		local m = tonumber_(head)
		if not m or not (math.abs(m) < HUGE) or string.find(head,"[^%d.+%-]") then return nil end
		textCache.last,textCache.value,textCache.limit = value,nil,policy.limit
		if math.abs(m) >= 1 and math.abs(m) < 1e6 and math.abs(ex) > 330 then
			local sign = if m < 0 then -1 else 1
			m = math.abs(m)
			local shift = if m < 10 then 0 elseif m < 100 then 1 elseif m < 1000 then 2 elseif m < 10000 then 3 elseif m < 100000 then 4 else 5
			local normalized = m / (10 ^ shift)
			local lg = (ex+shift) + math.log10(normalized)
			local flags = if normalized == 1 and math.abs(lg) <= MAX_SAFE_INTEGER then 0 else FLAG_APPROXIMATE
			return (setmetatable({__ApexToken = VALUE_TOKEN, Sign = sign, Mag = math.abs(lg), Flags = if lg < 0 then flags+FLAG_RECIPROCAL else flags, Layer = COORD_1, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0},VALUE_MT) :: any) :: Value
		end
		return fromScientific(m,ex)
	end

	function ApexNum.fromString(value: string): Value | Row | NestedHyper | Expression
		if value == textCache.decimal and value ~= "" then return fromNumber(textCache.number) end
		if textCache.last == value and textCache.value and textCache.limit == policy.limit then return cloneValue(textCache.value) end
		if type(value) ~= "string" or #value > 100663296 then return makeNaN() end
		local first = string.byte(value,1)
		if first and first <= 32 then value = trim(value); first = sbyte(value,1) end
		if first == 65 and (ssub(value,1,4) == "AX1;" or ssub(value,1,4) == "AX2;" or ssub(value,1,4) == "AX3;") then
			return (ApexNum :: any).Adaptive.decode(value) or makeNaN()
		end
		if first == 123 or first == 66 then return R.readExpression(trim(value)) end
		if first and first >= 43 and first <= 57 then
			if (first == 48 or first == 43 or first == 45) and string.find(value,"^[+-]?0[xX]") then return makeNaN() end
			local n = tonumber(value)
			if (not n or math.abs(n)>MAX_SAFE_INTEGER or math.abs(n)<1) and #value >= 5 and #value <= 96 and value ~= textCache.last then
				local e = string.find(value,"e",1,true)
				if e and #value-e >= 3 then
					local x = textCache.scientific(value,e)
					if x then return x end
				end
			end
			if n and math.abs(n) >= 1 and math.abs(n) <= MAX_SAFE_INTEGER then
				if #value <= 96 then textCache.decimal,textCache.number = value,n end
				return (setmetatable({__ApexToken = VALUE_TOKEN, Sign = if n < 0 then -1 else 1, Mag = math.abs(n), Flags = 0, Layer = EMPTY_COORD, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0},VALUE_MT) :: any) :: Value
			end
			if n and #value <= 96 and math.abs(n) < HUGE and (math.abs(n) >= 1e-15 and math.abs(n) < 1 or not string.find(value,"e",1,true) and not string.find(value,"E",1,true)) then
				textCache.decimal,textCache.number = value,n
				return fromNumber(n)
			end
		end
		return textCache.read(value, false)
	end
	return {coerce = coerce, k_parseString = parseString, textCache = textCache}
end
