--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Coord = Types.Coord
type Value = Types.Value
type NestedHyper = Types.NestedHyper
type Input = Types.Input
type NestedInput = Types.NestedInput
type FormatOptions = Types.FormatOptions
type FormatStyle = Types.FormatStyle
type Precision = Types.Precision

-- Component installer
return function(imports: {
	ApexNum: any,
	COORD_1: Coord,
	EMPTY_COORD: Coord,
	EXP_LIMIT: number,
	FLOAT_EPSILON: number,
	HUGE: typeof(math.huge),
	LN10: number,
	MAX_SAFE_INTEGER: number,
	R: any,
	VALUE_TOKEN: {},
	abs: typeof(math.abs),
	coerce: (Input)->Value,
	floor: typeof(math.floor),
	fromNumber: (value: number) -> Value,
	isApexValue: (any)->boolean,
	isNestedHyperValue: (any)->boolean,
	isReciprocalTrusted: (Value)->boolean,
	k_FIRST_SUFFIXES: {string},
	k_G_FORMATS: {string},
	k_SMALL_COORDS: {Coord},
	k_SUFFIX_CACHE: {[number]: string},
	k_commaInteger: (number)->string,
	k_compactIntegerForMeta: (number,number)->string,
	k_dynamicCoords: {number},
	k_formatHyperCompactTrusted: (Value,number,number)->string,
	k_generatedSuffix: (number)->string?,
	k_limbSummary: (string,Coord,number)->string,
	k_minimumMantissaChars: (number)->number,
	limbCache: any,
	log10: typeof(math.log10),
	makeNaN: () -> Value,
	max: typeof(math.max),
	min: typeof(math.min),
	policy: {limit:number?},
	sanitizeFormatBudget: (number?)->number,
	sanitizePlaces: (number?,number)->number,
	sbyte: typeof(string.byte),
	sfind: typeof(string.find),
	sformat: typeof(string.format),
	slower: typeof(string.lower),
	ssub: typeof(string.sub),
	textCache: any,
	toFiniteNumberOrNil: (Value)->number?,
	tonumber_: typeof(tonumber),
	tostring_: typeof(tostring),
	trim: (string)->string
}): {}
	local ApexNum = imports.ApexNum
	local COORD_1 = imports.COORD_1
	local EMPTY_COORD = imports.EMPTY_COORD
	local EXP_LIMIT = imports.EXP_LIMIT
	local FLOAT_EPSILON = imports.FLOAT_EPSILON
	local HUGE = imports.HUGE
	local LN10 = imports.LN10
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local R = imports.R
	local VALUE_TOKEN = imports.VALUE_TOKEN
	local abs = imports.abs
	local coerce = imports.coerce
	local floor = imports.floor
	local fromNumber = imports.fromNumber
	local isApexValue = imports.isApexValue
	local isNestedHyperValue = imports.isNestedHyperValue
	local isReciprocalTrusted = imports.isReciprocalTrusted
	local __k_FIRST_SUFFIXES = imports.k_FIRST_SUFFIXES
	local __k_G_FORMATS = imports.k_G_FORMATS
	local __k_SMALL_COORDS = imports.k_SMALL_COORDS
	local __k_SUFFIX_CACHE = imports.k_SUFFIX_CACHE
	local __k_commaInteger = imports.k_commaInteger
	local __k_compactIntegerForMeta = imports.k_compactIntegerForMeta
	local __k_dynamicCoords = imports.k_dynamicCoords
	local __k_formatHyperCompactTrusted = imports.k_formatHyperCompactTrusted
	local __k_generatedSuffix = imports.k_generatedSuffix
	local __k_limbSummary = imports.k_limbSummary
	local __k_minimumMantissaChars = imports.k_minimumMantissaChars
	local limbCache = imports.limbCache
	local log10 = imports.log10
	local makeNaN = imports.makeNaN
	local max = imports.max
	local min = imports.min
	local policy = imports.policy
	local sanitizeFormatBudget = imports.sanitizeFormatBudget
	local sanitizePlaces = imports.sanitizePlaces
	local sbyte = imports.sbyte
	local sfind = imports.sfind
	local sformat = imports.sformat
	local slower = imports.slower
	local ssub = imports.ssub
	local textCache = imports.textCache
	local toFiniteNumberOrNil = imports.toFiniteNumberOrNil
	local tonumber_ = imports.tonumber_
	local tostring_ = imports.tostring_
	local trim = imports.trim
	local FIRST_SUFFIXES = __k_FIRST_SUFFIXES
	local G_FORMATS = __k_G_FORMATS
	local SMALL_COORDS = __k_SMALL_COORDS
	local SUFFIX_CACHE = __k_SUFFIX_CACHE
	local commaInteger = __k_commaInteger
	local compactIntegerForMeta = __k_compactIntegerForMeta
	local dynamicCoords = __k_dynamicCoords
	local formatHyperCompactTrusted = __k_formatHyperCompactTrusted
	local generatedSuffix = __k_generatedSuffix
	local limbSummary = __k_limbSummary
	local minimumMantissaChars = __k_minimumMantissaChars
	do
		local metric = {[-10]="q",[-9]="r",[-8]="y",[-7]="z",[-6]="a",[-5]="f",[-4]="p",[-3]="n",[-2]="u",[-1]="m",[0]="","k","M","G","T","P","E","Z","Y","R","Q"}
		local names = {" thousand"," million"," billion"," trillion"," quadrillion"," quintillion"," sextillion"," septillion"," octillion"," nonillion"," decillion"}
		local letters = {}
		-- Diagnostic scans run only on request, outside arithmetic and display paths.
		function ApexNum.getCacheStats()
			local c = limbCache
			local texts,bytes,inputs,pairs,tails,small,alphaCount = 0,0,0,0,0,0,0
			for _,v in c.text do texts += 1; bytes += #v end
			for _ in c.canonical do inputs += 1 end
			for i,a in c.left do
				local b = c.right[i]
				if b and (c.partner[a] == b or c.partner[b] == a) then pairs += 1 end
			end
			for _ in c.tails do tails += 1 end
			small = 256+#dynamicCoords
			for _ in letters do alphaCount += 1 end
			return {EncodedCoordinates=texts,EncodedBytes=bytes,ReservedBytes=c.bytes,ReservedSlots=c.strings,FrozenInputs=inputs,ComparisonPairs=pairs,CoordinateTails=tails,SmallCoordinates=small,AlphabeticSuffixes=alphaCount,ParsedValue=textCache.value~=nil,Decimal=textCache.decimal~="",Generation=c.epoch}
		end

		-- Preserve the FIFO order of still-live strings while removing holes left by GC.
		function ApexNum.pruneCaches(): number
			local c = limbCache
			local keys,sizes,head,count = c.keys,c.sizes,c.head,c.strings
			c.keys,c.sizes,c.head,c.strings,c.bytes = setmetatable({}, {__mode="v"}),{},1,0,0
			for i=0,count-1 do
				local slot = (head+i-1)%c.textLimit+1
				local key = keys[slot]
				if key and c.text[key] then
					local n = c.strings+1
					c.keys[n],c.sizes[n],c.strings,c.bytes = key,sizes[slot],n,c.bytes+sizes[slot]
				end
			end
			return count-c.strings
		end

		function ApexNum.clearCaches()
			if ApexNum.Cache then ApexNum.Cache.clear() end
			R.clearRows()
			table.clear(R.suffixSlots)
			R.encoded = setmetatable({}, {__mode="k"})
			R.sharedText,R.depthText = nil,nil
			R.repeatLimb,R.repeatDepth,R.repeatResult = nil,nil,nil
			R.lastPayload,R.lastDecoded,R.lastExact,R.lastBuilt = nil,nil,nil,nil
			R.lbText,R.lbBinary,R.lbReads = nil,nil,nil
			R.compactInt,R.compactKey,R.compactWire = nil,nil,nil
			local c = limbCache
			-- Replace the weak indexes so their allocated capacity can be collected too.
			for _,key in {"partner","canonical"} do c[key] = setmetatable({}, {__mode="kv"}) end
			for _,key in {"order","text","flags","positions","tails"} do c[key] = setmetatable({}, {__mode="k"}) end
			for _,key in {"keys","inputs","left","right","tailKeys"} do c[key] = setmetatable({}, {__mode="v"}) end
			c.sizes,c.strings,c.bytes,c.head = {},0,0,1
			c.pairSlot,c.inputSlot,c.tailSlot = 0,0,0
			textCache.last,textCache.value,textCache.decimal,textCache.number = "",nil,"",0
			letters = {}
			for _,i in dynamicCoords do SMALL_COORDS[i] = nil end
			table.clear(dynamicCoords)

			c.epoch += 1
		end

		local scales = { [0]=1,10,100,1000,10000,100000,1000000 }
		local powers = {[0]=1}
		for i = -10,102 do powers[i] = 10 ^ (3*i) end

		local function alpha(index: number): string
			local existing = letters[index]
			if existing then return existing end
			local n, text = index, ""
			while n > 0 do
				n -= 1
				text = string.char(97 + n % 26) .. text
				n = floor(n/26)
			end
			if index <= 4096 then letters[index] = text end
			return text
		end

		local function suffix(style: string, group: number): string?
			if group == 0 then return "" end
			if style == "hud" then return if group > 0 and group <= 10 then FIRST_SUFFIXES[group] else nil end
			if style == "metric" then return metric[group] end
			if group < 1 then return nil end
			if style == "alphabetic" then return alpha(group) end
			if style == "hybrid" then return if group <= 4 then FIRST_SUFFIXES[group] else alpha(group + 22) end
			if style == "extended" then
				if group <= 999 then return SUFFIX_CACHE[group] or generatedSuffix(group) end
				if group <= ApexNum.EXTENDED_MAX_GROUP then return "~" .. alpha(group-999) end
				return nil
			end
			if style == "words" then return names[group] end
			return nil
		end

		-- Exact nested strings keep the v2.2 renderer independent of display settings.
		local legacyLimb = ApexNum.formatLimb
		local legacyComma = ApexNum.formatComma
		local legacyScientific = ApexNum.formatScientific
		local legacyEngineering = ApexNum.formatEngineering
		local repeats = {"E","EE","EEE","EEEE","EEEEE","EEEEEE","EEEEEEE","EEEEEEEE"}
		local function narrow(prefix: string, exponent: number, budget: number): string
			local e = if abs(exponent) <= MAX_SAFE_INTEGER then tostring_(abs(exponent)) else sformat("%.0f",abs(exponent))
			local head = prefix .. (if exponent < 0 then "E-" else "E")
			if #head + #e <= budget then return head .. e end
			local room = budget - #head
			if room >= 2 then
				local group = floor(log10(abs(exponent))/3)
				local label = FIRST_SUFFIXES[group]
				if label then
					local t = tostring_(math.round(abs(exponent)/powers[group])) .. label
					if #t <= room then return head .. t end
				end
			end
			return prefix .. (if exponent < 0 then "min" else "max")
		end

		local function exponentText(lg: number, prefix: string, p: number, budget: number, source: number?): string
			local exponent = floor(lg)
			local m = 10 ^ (lg-exponent)
			for pass = 1,2 do
				local head = if exponent < 0 then "E-" else "E"
				local e = abs(exponent)
				local tail = if e >= 1000 and e < 1000000 then commaInteger(e) else tostring_(e)
				local space = budget - #prefix - #head
				if #tail > space or (m ~= 1 and #tail == space) then tail = tostring_(e) end
				if #tail > space then return narrow(prefix,exponent,budget) end
				if m == 1 then return prefix .. head .. tail end
				local room = space - #tail
				local sig = min(p,max(1,room-1))
				local text = R.coefficient(m,sig,lg,source,exponent)
				if (tonumber_(text) or 0) >= 10 then
					exponent += 1
					m = 1
				elseif #text <= room then
					return prefix .. text .. head .. tail
				else
					return prefix .. head .. tail
				end
			end
			return narrow(prefix,exponent,budget)
		end

		local function depthLabel(x: Value,budget: number): string
			local l,r,h = #x.Layer,#x.Rank,#x.Count
			local simple = r == h and h == l and r >= 64 and x.Sign == 1 and not isReciprocalTrusted(x)
			if simple and R.depthWidth == budget and R.depthCount == r and R.depthText then return R.depthText end
			local prefix = if x.Sign < 0 then "-" else ""
			if isReciprocalTrusted(x) then prefix ..= "1/" end
			local room = budget-#prefix
			local n = if r > 1 then r elseif h > 1 then h else l
			local marker = if r > 1 then "R" elseif h > 1 then "C" else "L"
			if n == 0 and room < 2 then return prefix..marker end
			if r == h and h == l and r >= 64 and room >= 6 then
				local text = "RCL"..compactIntegerForMeta(n,room-3)
				if simple and #text <= room then R.depthWidth,R.depthCount,R.depthText = budget,r,text end
				if #text <= room then return prefix..text end
			end
			if room >= 8 then
				local text = "R"..tostring_(r).." C"..tostring_(h).." L"..tostring_(l)
				if #text <= room then return prefix..text end
			end
			local text = marker..compactIntegerForMeta(n,max(1,room-1))
			if #text <= room then return prefix..text end
			local power = marker.."e"..tostring_(floor(log10(max(1,n))))
			return prefix..(if #power <= room then power else marker)
		end
		function ApexNum.formatDepth(value: NestedInput, width: number?): string
			if isNestedHyperValue(value) then return ApexNum.formatNested(value,0,4,width) end
			if type(value) == "table" and (value :: any).Length and R.isRow(value) then return R.rowFormat(value,width) end
			return depthLabel(coerce(value :: Input),sanitizeFormatBudget(width))
		end
		local function innerLabel(x: Value, p: number, budget: number): string
			if #x.Rank >= 64 or #x.Count >= 64 or #x.Layer >= 64 then return depthLabel(x,budget) end
			local prefix = if x.Sign < 0 then "-" else ""
			if isReciprocalTrusted(x) then prefix ..= "1/" end
			local room = budget - #prefix
			local layer = x.Layer
			if #layer == 1 and #x.Rank == 0 and layer[1] >= 2 and layer[1] == floor(layer[1]) then
				local depth = layer[1]
				local marker = if depth <= ApexNum.MAX_REPEATED_E_DISPLAY then repeats[depth] else nil
				local top = x.Mag
				local text = if top == floor(top) and top < 1000000 then commaInteger(top) else sformat(G_FORMATS[min(p,6)],top)
				if marker and #marker+#text <= room and not sfind(text,"e",1,true) then return prefix .. marker .. text end
				if top >= 1000 and top < 1e15 then
					local g = floor(log10(top)/3)
					local digits = sformat(G_FORMATS[min(4,p)],top / powers[g])
					local rounded = tonumber_(digits)
					if rounded and rounded >= 1000 then
						text = "1" .. FIRST_SUFFIXES[g+1]
					elseif rounded then
						text = (if sfind(digits,"e",1,true) then tostring_(rounded) else digits) .. FIRST_SUFFIXES[g]
					end
				end
				if marker and #marker+#text <= room then return prefix .. marker .. text end
				local head = if marker then "E^"..tostring_(depth) else "L"..compactIntegerForMeta(depth,max(1,room-1))
				if #head+1+#text <= room then return prefix .. head .. ":" .. text end
				if #head <= room then return prefix .. head end
			else
				local body = if #x.Rank > 0 then formatHyperCompactTrusted(x,p,budget) else limbSummary("L",layer,max(1,room))
				if #x.Rank > 0 and x.Sign < 0 then body = ssub(body,2) end
				if #body <= room then return prefix .. body end
			end
			return (if x.Sign < 0 then "-" else "") .. (if isReciprocalTrusted(x) then "min" else "max")
		end

		R.innerLabel = innerLabel
		local function deep(x: Value, p: number, budget: number): string
			local label = R.rowLabel(x)
			if label then
				if #label <= budget then return label end
				if R.shortSource == label and R.shortWidth == budget and R.shortPlaces == p and R.shortEpoch == limbCache.epoch then return R.shortLabel end
				R.shortSource,R.shortWidth,R.shortPlaces,R.shortEpoch = label,budget,p,limbCache.epoch
				R.shortLabel = innerLabel(x,p,budget)
				return R.shortLabel
			end
			return innerLabel(x,p,budget)
		end
		-- Round the normalized coefficient before appending the exponent.
		local function scientificLabel(lg: number, prefix: string, p: number, budget: number): string
			local e = floor(lg)
			local m = 10^(lg-e)
			local tail = "e"..(if abs(e)>MAX_SAFE_INTEGER then "("..tostring_(e)..")" else tostring_(e))
			local room = budget-#prefix-#tail
			if room < 1 then return narrow(prefix,e,budget) end
			local digits = min(p,max(1,room-1))
			local body = if m == 1 then "1" else R.coefficient(m,digits,lg)
			if m >= 9.5 and (tonumber_(body) or 0) >= 10 then
				e += 1
				body,tail = "1","e"..(if abs(e)>MAX_SAFE_INTEGER then "("..tostring_(e)..")" else tostring_(e))
			end
			if #body+#tail+#prefix <= budget then return prefix..body..tail end
			return narrow(prefix,e,budget)
		end

		local function classic(value: any, places: number?, maxChars: number?, style: string): string
			local budget = if maxChars == nil then ApexNum.DEFAULT_MAX_FORMAT_CHARS else sanitizeFormatBudget(maxChars)
			local p = if places == nil then min(12,budget) else sanitizePlaces(places,4)
			local n: number
			local lg: number? = nil
			local prefix = ""
			if type(value) == "number" then
				n = value
			elseif type(value) == "table" and value.Length and R.isRow(value) then return R.rowFormat(value,budget)
			elseif isNestedHyperValue(value) then
				return ApexNum.formatNested(value,0,p,budget)
			else
				local x = if type(value) == "table" and value.__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
				if (x.Mag == 1e10 and R.threshold == 3 and #x.Layer == 1) or #x.Rank > 0 or #x.Layer > 1 or (#x.Layer == 1 and x.Layer[1] ~= 1) then return deep(x,p,budget) end
				if #x.Layer == 1 then
					lg = if isReciprocalTrusted(x) then -x.Mag else x.Mag
					n = x.Sign
				else
					n = x.Sign * (if isReciprocalTrusted(x) then 1/x.Mag else x.Mag)
				end
			end
			if n ~= n then return "NaN" end
			if n == 0 then return "0" end
			if n < 0 then prefix = "-" end
			local a = abs(n)
			if a == HUGE then return prefix .. (if budget >= #prefix + 8 then "Infinity" else "Inf") end
			if (lg and abs(lg) >= 1e12) or style == "exponent" then
				return exponentText(lg or log10(a),prefix,p,budget,if lg then nil else a)
			end
			if style == "standard" then
				if lg and (lg >= 303 or lg < -302) then return scientificLabel(lg,prefix,p,budget) end
				if not lg and (a >= 1e303 or a < 1e-302) then return scientificLabel(log10(a),prefix,p,budget) end
			end
			if lg and (lg < 0 or lg >= 3000) then return exponentText(lg,prefix,p,budget) end
			if not lg and a < 1000000 and style ~= "suffix" and a >= 1000 and a == floor(a) and (places == nil or p >= 6) then
				local text = commaInteger(n)
				if #text <= budget then return text end
			end
			if not lg and a < 1000 then
				if a == floor(a) and (places == nil or p >= 3) then return tostring_(n) end
				local text = R.coefficient(a,p,nil,a,0)
				if tonumber_(text) == 1000 then return if places == nil and style ~= "suffix" and budget >= #prefix+5 then prefix.."1,000" else prefix.."1K" end
				if #text+#prefix <= budget and not sfind(text,"e",1,true) then return prefix..text end
				return exponentText(log10(a),prefix,p,budget,a)
			end
			local logValue = lg or log10(a)
			if logValue >= 3000 then return exponentText(logValue,prefix,p,budget) end
			local group = floor(logValue/3)
			local unit = SUFFIX_CACHE[group] or generatedSuffix(group)
			if unit then
				local room = budget-#prefix-#unit
				local m = if lg then 10 ^ (lg-group*3) else a/powers[group]
				if room >= minimumMantissaChars(m) then
					local digits = R.coefficient(m,min(p,room),lg,if lg then nil else a,group*3)
					local number = tonumber_(digits) or m
					if number >= 1000 then
						if style == "standard" and group >= 100 then return scientificLabel((group+1)*3,prefix,p,budget) end
						local nextUnit = SUFFIX_CACHE[group+1] or generatedSuffix(group+1)
						if nextUnit and #prefix+1+#nextUnit <= budget then return prefix.."1"..nextUnit end
						return exponentText((group+1)*3,prefix,p,budget)
					end
					if number == floor(number) then digits = tostring_(number) end
					if #digits > room then
						digits = R.coefficient(m,max(1,room-1),lg,if lg then nil else a,group*3)
						if tonumber_(digits) == 1000 then return exponentText((group+1)*3,prefix,p,budget) end
					end
					if #digits <= room then return prefix .. digits .. unit end
				end
			end
			return exponentText(logValue,prefix,p,budget)
		end

		-- One scalar snapshot per formatter. Mutable Value objects are never retained.
		local function cachedLayer(draw: any, mode: string)
			local mag,sign,flags,phase,epoch = -1,0,0,0,-1
			local prevN,prevP,prevB,prevWidth,prevEpoch,prevLabel = nil,nil,nil,0,-1,""
			local places,width,limit,defaultWidth,label = nil,nil,0,0,""
			local rowLimit = policy.limit
			return function(v: any,p: number?,b: number?): string
				if type(v) == "string" and (mode == "scientific" or mode == "engineering") then v = ApexNum.fromString(v) end
				local n: number? = nil
				if type(v) == "table" and v.__ApexToken == VALUE_TOKEN then
					if v.Layer == COORD_1 and v.Rank == EMPTY_COORD then
						if v.Mag == mag and v.Sign == sign and v.Flags == flags and v.Phase == phase and p == places and b == width and limit == ApexNum.EXTENDED_MAX_GROUP and defaultWidth == ApexNum.DEFAULT_MAX_FORMAT_CHARS and epoch == limbCache.epoch and rowLimit == policy.limit then return label end
						if ((mode == "standard" and v.Mag > 309) or mode == "scientific" or mode == "engineering") and v.Mag < 1e12 and (v.Mag ~= 1e10 or R.threshold ~= 3) and v.Sign ~= 0 then
							local lg = if isReciprocalTrusted(v) then -v.Mag else v.Mag
							local digits = if p == nil then 12 else sanitizePlaces(p,4)
							local prefix = if v.Sign < 0 then "-" else ""
							if mode == "standard" then
								label = scientificLabel(lg,prefix,digits,if b then sanitizeFormatBudget(b) else ApexNum.DEFAULT_MAX_FORMAT_CHARS)
							else
								local e = floor(lg)
								local m = 10^(lg-e)
								local body: string
								if mode == "scientific" then
									body = R.coefficient(m,digits,lg)
									if (tonumber_(body) or 0) >= 10 then body,e = "1",e+1 end
								else
									local shift = e%3
									body = R.coefficient(m*(if shift == 2 then 100 elseif shift == 1 then 10 else 1),digits,lg)
									e -= shift
									if (tonumber_(body) or 0) >= 1000 then body,e = "1",e+3 end
									local rounded = tonumber_(body)
									if rounded and rounded >= 1 and rounded == floor(rounded) then body = tostring_(rounded) end
								end
								label = prefix..body.."e"..(if abs(e)>MAX_SAFE_INTEGER then "("..tostring_(e)..")" else tostring_(e))
								if b and #label > sanitizeFormatBudget(b) then label = classic(v,p,b,"exponent") end
							end
						else label = draw(v,p,b) end
						rowLimit = policy.limit
						mag,sign,flags,phase,epoch = v.Mag,v.Sign,v.Flags,v.Phase,limbCache.epoch
						places,width,limit,defaultWidth = p,b,ApexNum.EXTENDED_MAX_GROUP,ApexNum.DEFAULT_MAX_FORMAT_CHARS
						return label
					elseif v.Layer == EMPTY_COORD and v.Rank == EMPTY_COORD then
						if v.Flags == 0 then n = v.Sign*v.Mag end
					elseif mode == "standard" or mode == "suffix" or mode == "exponent" then
						local budget = if b == nil then ApexNum.DEFAULT_MAX_FORMAT_CHARS else sanitizeFormatBudget(b)
						return deep(v,if p == nil then min(12,budget) else sanitizePlaces(p,4),budget)
					end
				elseif type(v) == "number" then n = v end
				if n and abs(n) < EXP_LIMIT then
					if n == prevN and p == prevP and b == prevB and prevWidth == ApexNum.DEFAULT_MAX_FORMAT_CHARS and prevEpoch == limbCache.epoch then return prevLabel end
					prevLabel = draw(n,p,b)
					prevN,prevP,prevB,prevWidth,prevEpoch = n,p,b,ApexNum.DEFAULT_MAX_FORMAT_CHARS,limbCache.epoch
					return prevLabel
				end
				return draw(v,p,b)
			end
		end
		function R.decimalLabel(v: any,opt: FormatOptions): string?
			local style = opt.Style or opt.Notation
			if style and style~="standard" and style~="scientific" then return nil end
			local s: string
			if type(v)=="string" then s=v
			elseif type(v)=="number" then s=tostring(v)
			elseif type(v)=="table" and v.__ApexToken==VALUE_TOKEN and v.Rank==EMPTY_COORD then
				if v.Layer==EMPTY_COORD then s=tostring(ApexNum.toNumber(v))
				elseif v.Layer==COORD_1 and v.Mag<1e15 then
					local lg = if isReciprocalTrusted(v) then -v.Mag else v.Mag
					s=(if v.Sign<0 then "-" else "")..tostring(10^(lg-floor(lg))).."e"..tostring(floor(lg))
				else return nil end
			else return nil end
			local ok,text = pcall(ApexNum.Scientific.format,s,opt)
			return if ok then text else nil
		end
		local originalStandard = cachedLayer(function(v: any,p: number?,b: number?): string return classic(v,p,b,"standard") end,"standard")
		function ApexNum.formatStandard(v: any,p: number?,b: number?): string
			if (type(v)=="table" and v.Layer==COORD_1 and v.Mag>=1e6 and v.Mag<1e12) or (type(v)=="string" and #v>=9 and sfind(v,"[eE][+-]?%d%d%d%d%d%d%d")) then
				local text = R.decimalLabel(v,{SignificantDigits=p or 3,MaxChars=b})
				if text then return text end
			end
			return originalStandard(v,p,b)
		end
		function ApexNum.formatSuffix(v: any,p: number?,b: number?): string return classic(v,p,b,"suffix") end
		ApexNum.formatSuffix = cachedLayer(ApexNum.formatSuffix,"suffix")
		function ApexNum.formatExponent(v: any,p: number?,b: number?): string return classic(v,p,b,"exponent") end
		ApexNum.formatExponent = cachedLayer(ApexNum.formatExponent,"exponent")
		ApexNum.toScientific = cachedLayer(ApexNum.toScientific,"toScientific")
		ApexNum.formatLayer = ApexNum.formatStandard
		ApexNum.formatHyper = ApexNum.formatStandard

		local function bounded(f: any, v: any, p: number?, b: number?): string
			if type(v) == "string" then v = ApexNum.fromString(v) end
			local n = if type(v) == "number" then v else nil
			if type(v) == "table" and v.__ApexToken == VALUE_TOKEN and v.Layer == EMPTY_COORD and v.Rank == EMPTY_COORD then
				n = v.Sign*(if isReciprocalTrusted(v) then 1/v.Mag else v.Mag)
			end
			if n and n ~= 0 and abs(n) < HUGE and f ~= legacyComma then
				local label = R.nativeLabel(n,p,f == legacyEngineering)
				if b == nil or #label <= sanitizeFormatBudget(b) then return label end
				return classic(v,p,b,"exponent")
			end
			if type(v) == "table" and v.Length and R.isRow(v) then return R.rowFormat(v,b) end
			if type(v) ~= "number" and not isNestedHyperValue(v) then
				local x = coerce(v :: Input)
				if (x.Mag == 1e10 and R.threshold == 3 and #x.Layer == 1) or #x.Rank > 0 or #x.Layer > 1 or (#x.Layer == 1 and x.Layer[1] ~= 1) then
					return deep(x,sanitizePlaces(p,4),sanitizeFormatBudget(b))
				end
			end
			local text = f(v,p)
			if not b then return text end
			local width = sanitizeFormatBudget(b)
			if #text <= width then return text end
			return classic(v,p,width,"exponent")
		end
		function ApexNum.formatScientific(v: any,p: number?,b: number?): string return bounded(legacyScientific,v,p,b) end
		ApexNum.formatScientific = cachedLayer(ApexNum.formatScientific,"scientific")
		function ApexNum.formatEngineering(v: any,p: number?,b: number?): string return bounded(legacyEngineering,v,p,b) end
		ApexNum.formatEngineering = cachedLayer(ApexNum.formatEngineering,"engineering")
		function ApexNum.formatComma(v: any,p: number?,b: number?): string
			if type(v) == "table" and v.__ApexToken == VALUE_TOKEN and (#v.Rank >= 64 or #v.Layer >= 64 or #v.Count >= 64) then return depthLabel(v,sanitizeFormatBudget(b)) end
			if type(v) == "table" and v.Length and R.isRow(v) then return R.rowFormat(v,b) end
			if type(v) == "string" then v = ApexNum.fromString(v) end
			if R.isRow(v) then return R.rowFormat(v,b) end
			if type(v)=="table" and v.__ApexToken==VALUE_TOKEN then
				if #v.Rank>0 or #v.Layer>1 or (#v.Layer==1 and v.Layer[1]~=1) then return ApexNum.formatStandard(v,p,b) end
				if #v.Layer==0 then v = toFiniteNumberOrNil(v) or v end
			end
			if (type(v)=="table" and v.__ApexToken==VALUE_TOKEN and #v.Layer==1) or (type(v)=="number" and abs(v)>=EXP_LIMIT and abs(v)<HUGE) then
				local text = ApexNum.formatScientific(v,p,b)
				local mantissa,exponent = string.match(text,"^(.-e)(%-?%d+)$")
				if mantissa and exponent and #exponent<=17 then
					local grouped = mantissa..commaInteger(tonumber_(exponent) :: number)
					if #grouped<=sanitizeFormatBudget(b) then return grouped end
				end
				return text
			end
			if type(v) == "number" and p ~= nil and v ~= 0 and abs(v) < EXP_LIMIT then
				local body = R.nativeLabel(v,p,false)
				local rounded = tonumber_(body)
				if rounded and rounded ~= 0 and abs(rounded) <= MAX_SAFE_INTEGER then
					local text = if abs(rounded) < 1e-6 then body elseif rounded == floor(rounded) then commaInteger(rounded) else tostring_(rounded)
					local dot = sfind(text,".",1,true)
					if dot and abs(rounded) >= 1000 then text = commaInteger(tonumber_(ssub(text,1,dot-1)) :: number)..ssub(text,dot) end
					if not b or #text <= sanitizeFormatBudget(b) then return text end
					return classic(v,p,b,"exponent")
				end
			end
			local text = legacyComma(v,p)
			local rounded = if #text >= 4 then tonumber_(text) else nil
			if rounded and abs(rounded) >= 1000 and abs(rounded) <= MAX_SAFE_INTEGER and rounded == floor(rounded) then
				text = commaInteger(rounded)
			end
			local dot = sfind(text,".",1,true)
			if dot and dot >= 5 and not sfind(text,"e",1,true) then
				local integer = tonumber_(ssub(text,1,dot-1))
				if integer and abs(integer) >= 1000 and abs(integer) <= MAX_SAFE_INTEGER then text = commaInteger(integer)..ssub(text,dot) end
			end
			if b and #text > sanitizeFormatBudget(b) then return classic(v,p,b,"exponent") end
			return text
		end
		ApexNum.formatComma = cachedLayer(ApexNum.formatComma,"comma")
		function ApexNum.formatLimb(v: any,b: number?): string
			local width = sanitizeFormatBudget(b)
			if type(v) == "number" then v = fromNumber(v) end
			if type(v) == "table" and v.__ApexToken == VALUE_TOKEN and (#v.Rank >= 64 or #v.Layer >= 64 or #v.Count >= 64) then return depthLabel(v,width) end
			if type(v) == "table" and v.Length and R.isRow(v) then return R.rowFormat(v,width) end
			local text = legacyLimb(v,width)
			if #text <= width then return text end
			return classic(v,4,width,"standard")
		end

		local function fit(m: number, digits: number, room: number, limit: number, logSize: number?): (string?, boolean)
			if room < 1 then return nil,false end
			local whole = if m < 10 then 1 elseif m < 100 then 2 else 3
			if digits>0 then
				for sig=digits,1,-1 do
					local text = R.coefficient(m,sig,logSize)
					local n = tonumber_(text) :: number
					if n>=limit then return "1",true end
					if n>0 and #text<=room then return text,false end
				end
				return nil,false
			end
			for i = min(-digits,max(0,room-whole-1)),0,-1 do
				local scale = scales[i]
				local scaled = m*scale
				-- Converting stored log10 magnitudes back to decimal can shift a halfway value by a few ulps.
				local tolerance = scaled*FLOAT_EPSILON*2
				if logSize then tolerance += math.min(0.0001,math.abs(logSize)*scaled*FLOAT_EPSILON*LN10) end
				local rounded = floor(scaled + 0.5 + tolerance) / scale
				if rounded >= limit then return "1",true end
				if rounded == 0 then return nil,false end
				local text = tostring_(rounded)
				if #text <= room then return text,false end
			end
			return nil,false
		end

		local function precision(p: number?): number
			return if p==nil then -2 elseif p==0 then 0 else sanitizePlaces(p,3)
		end
		local function render(value: NestedInput, style: string, digits: number, budget: number): string
			local n, lg, negative = 0,0,false
			if type(value) == "number" then
				n = abs(value)
				negative = value < 0
			elseif type(value) == "table" and (value :: any).Length and R.isRow(value) then return R.rowFormat(value,budget)
			elseif isNestedHyperValue(value) then
				local nested = ApexNum.formatNested(value :: NestedHyper,0,if digits>0 then digits else 1-digits,budget)
				return if #nested <= budget then nested else "H..."
			else
				local x = coerce((value :: any) :: Input)
				negative = x.Sign < 0
				if (x.Mag == 1e10 and R.threshold == 3 and #x.Layer == 1) or #x.Rank > 0 or #x.Layer > 1 or (#x.Layer == 1 and (x.Layer[1] ~= 1 or x.Mag >= 1e12)) then
					local text = classic(x,if digits>0 then digits else 1-digits,budget,"standard")
					if #text <= budget then return text end
					return if negative then "-..." else "..."
				elseif #x.Layer == 1 then
					lg = if isReciprocalTrusted(x) then -x.Mag else x.Mag
				else
					n = if isReciprocalTrusted(x) then 1/x.Mag else x.Mag
				end
			end
			local prefix = if negative then "-" else ""
			local room = budget - #prefix
			if n ~= n then return "NaN" end
			if n == HUGE then return prefix .. "Inf" end
			if n > 0 then
				if n < 1000 and (style ~= "metric" or n >= 1) then
					local text, carry = fit(n,digits,room,1000)
					if text and not carry then return prefix .. text end
					if carry then n = 1000 end
				end
				lg = log10(n)
			elseif lg == 0 then return "0" end
			local group = floor(lg/3)
			if group ~= 0 then
				local unit = if style == "hud" then (if group >= 1 and group <= 10 then FIRST_SUFFIXES[group] else nil) else suffix(style,group)
				if unit then
					local scale = powers[group]
					local m = if n > 0 and scale then n/scale else 10 ^ (lg-3*group)
					local text, carry = fit(m,digits,room-#unit,1000,if n == 0 then lg else nil)
					if carry then
						group += 1
						lg = group*3
						unit = suffix(style,group)
					end
					if text and unit and #text + #unit <= room then return prefix .. text .. unit end
				end
			end
			local exponent = floor(lg)
			local ending = "e" .. tostring_(exponent)
			local text, carry = fit(10 ^ (lg-exponent),digits,room-#ending,10,lg)
			if carry then ending = "e" .. tostring_(exponent+1) end
			if text and #text+#ending <= room then return prefix .. text .. ending end
			if #ending <= room then return prefix .. "E" .. ssub(ending,2) end
			return narrow(prefix,exponent,budget)
		end

		local superscript={[0]="⁰","¹","²","³","⁴","⁵","⁶","⁷","⁸","⁹"}
		local function scientificParts(value: any,p: number?,budget: number): (string?,string?,string)
			local text=ApexNum.formatScientific(value,p,max(32,budget))
			local coefficient,exponent=string.match(text,"^([%-]?[%d%.]+)[eE]([%+%-]?%d+)$")
			return coefficient,exponent,text
		end
		local function unicodeFormat(value: any,p: number?,width: number?): string
			local budget=sanitizeFormatBudget(width or 32)
			local coefficient,exponent,text=scientificParts(value,p,budget)
			if coefficient and exponent then
				local out=table.create(#exponent)
				for i=1,#exponent do
					local digit=sbyte(exponent,i)
					out[i]=if digit==45 then "⁻" elseif digit==43 then "⁺" else superscript[digit-48]
				end
				local result=coefficient.." × 10"..table.concat(out)
				if #result<=budget then return result end
			end
			return if #text<=budget then text else ApexNum.formatScientific(value,p,budget)
		end
		local function compactExponentFormat(value: any,p: number?,width: number?): string
			local budget=sanitizeFormatBudget(width or 16)
			local coefficient,exponent,text=scientificParts(value,p,budget)
			local e=if exponent then tonumber_(exponent) else nil
			if coefficient and e and abs(e)>=1000 and abs(e)<=MAX_SAFE_INTEGER then
				local group=floor(log10(abs(e))/3)
				local unit=FIRST_SUFFIXES[group]
				if unit then
					local mantissa=abs(e)/10^(3*group)
					local digits=sanitizePlaces(p,4)
					local term=R.coefficient(mantissa,digits)
					if (tonumber_(term) or 0)>=1000 then group+=1;unit=FIRST_SUFFIXES[group];term="1" end
					if unit then
						local result=coefficient.."e"..(if e<0 then "-" else "")..term..unit
						if #result<=budget then return result end
					end
				end
			end
			return if #text<=budget then text else ApexNum.formatScientific(value,p,budget)
		end
		local styles = {"beaf","depth","standard","compact","suffix","scientific","engineering","exponent","comma","layer","hyper","limb","raw","exact","hud","extended","hybrid","alphabetic","metric","words","unicode","compactExponent"}
		local modern = {hud=true,extended=true,hybrid=true,alphabetic=true,metric=true,words=true}
		local renderers = {
			standard=ApexNum.formatStandard, compact=ApexNum.formatStandard, suffix=ApexNum.formatSuffix,
			scientific=ApexNum.formatScientific, engineering=ApexNum.formatEngineering, exponent=ApexNum.formatExponent,
			comma=ApexNum.formatComma, layer=ApexNum.formatLayer, hyper=ApexNum.formatHyper, unicode=unicodeFormat, compactExponent=compactExponentFormat,
			beaf=function(v,p,b) return R.beafFormat(v,b,p) end, raw=ApexNum.toString, exact=ApexNum.toString,
			depth=function(v,p,b) return ApexNum.formatDepth(v,b) end,
			limb=function(v,p,b) return ApexNum.formatLimb(v,b) end,
		}
		local function resolve(style: any): string
			if type(style) ~= "string" then return ApexNum.DEFAULT_FORMAT end
			if renderers[style] or modern[style] then return style end
			local lower=slower(style)
			return if lower=="compactexponent" then "compactExponent" else lower
		end
		local function budgetFor(style: string, maxChars: number?): number
			if style == "words" and maxChars == nil then return 24 end
			return sanitizeFormatBudget(maxChars)
		end
		function ApexNum.formatHUD(value: NestedInput, places: number?, maxChars: number?): string
			if type(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then
				local x = value :: Value
				if #x.Rank >= 64 or #x.Layer >= 64 or #x.Count >= 64 then return depthLabel(x,sanitizeFormatBudget(maxChars)) end
			end
			return render(value,"hud",precision(places),sanitizeFormatBudget(maxChars))
		end
		function ApexNum.format(value: any, places: number?, style: FormatStyle?, maxChars: number?): string
			local effective=if style==nil then ApexNum.DEFAULT_FORMAT elseif style=="standard" then "standard" else resolve(style)
			if type(value) == "string" and sbyte(value,1) == 65 and (ssub(value,1,4) == "AX1;" or ssub(value,1,4) == "AX2;" or ssub(value,1,4) == "AX3;") then value = ApexNum.fromString(value) end
			if type(value) == "table" and not value.__ApexToken and value.Op and (ApexNum :: any).Adaptive.isExpression(value) then return if effective == "raw" or effective == "exact" then ApexNum.toString(value) else (ApexNum :: any).Adaptive.format(value,maxChars) end
			if type(value)=="string" and (sbyte(value,1)==123 or sbyte(value,1)==66 or (sbyte(value,1) or 99)<=32) then
				local input = trim(value)
				if sbyte(input,1)==123 and (effective=="beaf" or effective=="raw" or effective=="exact") then
					value = ApexNum.BEAF.parse(input) or makeNaN()
				elseif sbyte(input,1)==123 or sbyte(input,1)==66 then value = R.readExpression(input) end
			end
			if effective == "standard" then
				if style == nil and type(value) == "string" and (sfind(value,"e",1,true) or sfind(value,"E",1,true)) then
					local n = tonumber_(value)
					if n and abs(n) >= 1e-15 and abs(n) < EXP_LIMIT then return ApexNum.formatScientific(n,places,maxChars) end
				end
				return ApexNum.formatStandard(value,places,maxChars)
			end
			if type(value) == "table" and value.Length and R.isRow(value) and effective ~= "raw" and effective ~= "exact" then return R.rowFormat(value,maxChars) end
			local key = effective
			if modern[key] then return render(value,key,precision(places),budgetFor(key,maxChars)) end
			local f = renderers[key] or ApexNum.formatStandard
			return f(value,places,maxChars)
		end
		local function decorate(text: string,options: FormatOptions,style: string): string
			if style=="raw" or style=="exact" or style=="beaf" or style=="depth" or style=="limb" then return text end
			if not string.match(text,"^[%+%-]?%d") then return text end
			local budget=budgetFor(style,options.MaxChars)
			local result=text
			if options.Locale=="de-DE" then
				result=string.gsub(result,"[.,]",function(c) return if c=="." then "," else "." end)
			elseif options.Locale=="fr-FR" then
				result=string.gsub(result,"[.,]",function(c) return if c=="." then "," else " " end)
			end
			if #result>budget then result=text end
			if options.ShowPlus and string.match(result,"^%d") and tonumber_(result)~=0 and #result<budget then result="+"..result end
			return result
		end
		function ApexNum.formatWith(value: NestedInput, options: FormatOptions?): string
			if type(options) ~= "table" then return ApexNum.format(value) end
			local style=resolve(options.Style or options.Notation)
			local opt=options
			if options.Style and options.Style~=style then opt=table.clone(options);opt.Style=style
			elseif not options.Style and options.Notation and options.Notation~=style then opt=table.clone(options);opt.Notation=style end
			local text: string?=nil
			if opt.SignificantDigits or opt.Rounding or opt.TrailingZeros or opt.Lowercase then text=R.decimalLabel(value,opt) end
			local result=text or ApexNum.format(value,opt.SignificantDigits or opt.Places or opt.Precision,(opt.Style or opt.Notation) :: any,opt.MaxChars)
			if opt.Locale or opt.ShowPlus then return decorate(result,opt,style) end
			return result
		end
		function ApexNum.compileFormatter(options: FormatOptions?): (NestedInput) -> string
			local opt: any = if type(options) == "table" then options else {}
			if opt.SignificantDigits or opt.Rounding or opt.TrailingZeros or opt.Lowercase or opt.Locale or opt.ShowPlus then
				local settings = table.clone(opt)
				return function(v: NestedInput): string return ApexNum.formatWith(v,settings) end
			end
			local style = resolve(opt.Style or opt.Notation)
			local automatic = style == "standard" and opt.Style == nil and opt.Notation == nil
			local places, width = opt.Places or opt.Precision,opt.MaxChars
			local f = renderers[style] or ApexNum.formatStandard
			local digits = precision(places)
			local budget = budgetFor(style,width)
			local custom = modern[style]
			if style=="raw" or style=="exact" then return function(v: NestedInput): string return ApexNum.format(v,places,style :: any,width) end end
			local lastNumber, lastText = nil :: number?, ""
			local lastKind = ""
			local layerRowLimit = policy.limit
			local layerMag,layerFlags,layerSign,layerText,layerLimit = -1,0,0,"",0
			local step = scales[-digits]
			local lastRounded,lastGroup = -1,-1
			local cachedUnit = ""
			local lastBudget, epoch = ApexNum.DEFAULT_MAX_FORMAT_CHARS, limbCache.epoch
			return function(value: NestedInput): string
				-- Store only an immutable number and the final label. Never retain a player's table.
				if epoch ~= limbCache.epoch or lastBudget ~= ApexNum.DEFAULT_MAX_FORMAT_CHARS then
					lastBudget,epoch = ApexNum.DEFAULT_MAX_FORMAT_CHARS,limbCache.epoch
					budget = budgetFor(style,width)
					lastNumber,lastGroup,lastRounded,lastText,cachedUnit = nil,-1,-1,"",""
					layerMag = -1
				end
				if type(value)=="string" and (automatic or sbyte(value,1)==123 or (sbyte(value,1) or 99)<=32) then
					return ApexNum.format(value,places,if automatic then nil else style :: any,width)
				end
				local key = nil
				if type(value) == "number" then key = value
				elseif type(value) == "table" and (value :: any).Length and R.isRow(value) then return R.rowFormat(value,budget)
				elseif isApexValue(value) then
					local x = value :: Value
					if x.Layer == COORD_1 and x.Rank == EMPTY_COORD then
						if layerMag == x.Mag and layerFlags == x.Flags and layerSign == x.Sign and layerLimit == ApexNum.EXTENDED_MAX_GROUP and layerRowLimit == policy.limit then return layerText end
						layerRowLimit = policy.limit
						layerText = if custom then render(x,style,digits,budget) else f(x,places,width)
						layerMag,layerFlags,layerSign,layerLimit = x.Mag,x.Flags,x.Sign,ApexNum.EXTENDED_MAX_GROUP
						return layerText
					end
					if x.Flags == 0 and #x.Layer == 0 and #x.Rank == 0 and x.Mag < EXP_LIMIT then key = x.Mag*x.Sign end
				end
				if key ~= nil and key == lastNumber and lastKind == type(value) then return lastText end
				if custom and digits<=0 and key and key >= 1000 and key < 1e15 then
					local group = if key < 1e6 then 1 elseif key < 1e9 then 2 elseif key < 1e12 then 3 else 4
					local unit = if group == lastGroup then cachedUnit else suffix(style,group)
					if unit then
						local m = key / powers[group]
						local room = budget - #unit
						local whole = if m < 10 then 1 elseif m < 100 then 2 else 3
						local scale = if room >= whole-digits+1 then step else scales[max(0,room-whole-1)]
						local scaled = m*scale
						local rounded = floor(scaled+0.5+scaled*FLOAT_EPSILON*2)/scale
						if rounded < 1000 and room >= (if rounded < 10 then 1 elseif rounded < 100 then 2 else 3) then
							if group ~= lastGroup or rounded ~= lastRounded then
								lastText = tostring_(rounded) .. unit
								lastRounded,lastGroup,cachedUnit = rounded,group,unit
							end
							lastNumber,lastKind = key,type(value)
							return lastText
						end
					end
				end
				local text = if custom then render(value,style,digits,budget) else f(value,places,width)
				if key ~= nil then
					lastNumber,lastText,lastKind = key,text,type(value)
					lastGroup,lastRounded = -1,-1
					lastBudget = ApexNum.DEFAULT_MAX_FORMAT_CHARS
				end
				return text
			end
		end
		function ApexNum.setDefaultFormat(style: FormatStyle): boolean
			if type(style) ~= "string" then return false end
			local key = resolve(style)
			if not modern[key] and not renderers[key] then return false end
			ApexNum.DEFAULT_FORMAT = key
			return true
		end
		function ApexNum.listFormats(): {string} return table.clone(styles) end
	end
	return {}
end
