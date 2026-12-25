--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Coord = Types.Coord
type Value = Types.Value
type Input = Types.Input
type Row = Types.Row
type LBPacket = Types.LBPacket
type LBChunkPacket = Types.LBChunkPacket

-- Component installer
return function(imports: {
	ApexNum: any,
	COORD_1: Coord,
	EMPTY_COORD: Coord,
	EXP_LIMIT: number,
	HUGE: typeof(math.huge),
	MAX_SAFE_INTEGER: number,
	R: any,
	VALUE_TOKEN: {},
	abs: typeof(math.abs),
	band: typeof(bit32.band),
	ceil: typeof(math.ceil),
	clamp: typeof(math.clamp),
	cloneValue: (x: Value) -> Value,
	cmpTrusted: (Value,Value)->number,
	coerce: (Input)->Value,
	floor: typeof(math.floor),
	fromNumber: (value: number) -> Value,
	isApexValue: (any)->boolean,
	isInf: (x: number) -> boolean,
	isNan: (number)->boolean,
	isReciprocalTrusted: (Value)->boolean,
	k_coordDirect: (number)->Coord,
	log10: typeof(math.log10),
	makeNaN: () -> Value,
	makeRawTrusted: (number,number,number,Coord?,Coord?,Coord?,number?)->Value,
	max: typeof(math.max),
	min: typeof(math.min),
	policy: {limit:number?},
	sbyte: typeof(string.byte),
	sformat: typeof(string.format),
	ssub: typeof(string.sub),
	tconcat: typeof(table.concat),
	tcreate: typeof(table.create),
	textCache: any,
	trim: (string)->string,
	typeof_: typeof(typeof)
}): {}
	local ApexNum = imports.ApexNum
	local COORD_1 = imports.COORD_1
	local EMPTY_COORD = imports.EMPTY_COORD
	local EXP_LIMIT = imports.EXP_LIMIT
	local HUGE = imports.HUGE
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local R = imports.R
	local VALUE_TOKEN = imports.VALUE_TOKEN
	local abs = imports.abs
	local band = imports.band
	local ceil = imports.ceil
	local clamp = imports.clamp
	local cloneValue = imports.cloneValue
	local cmpTrusted = imports.cmpTrusted
	local coerce = imports.coerce
	local floor = imports.floor
	local fromNumber = imports.fromNumber
	local isApexValue = imports.isApexValue
	local isInf = imports.isInf
	local isNan = imports.isNan
	local isReciprocalTrusted = imports.isReciprocalTrusted
	local __k_coordDirect = imports.k_coordDirect
	local log10 = imports.log10
	local makeNaN = imports.makeNaN
	local makeRawTrusted = imports.makeRawTrusted
	local max = imports.max
	local min = imports.min
	local policy = imports.policy
	local sbyte = imports.sbyte
	local sformat = imports.sformat
	local ssub = imports.ssub
	local tconcat = imports.tconcat
	local tcreate = imports.tcreate
	local textCache = imports.textCache
	local trim = imports.trim
	local typeof_ = imports.typeof_
	-- OrderedDataStore leaderboard ---------------------------------------------------
	--
	-- v3 uses ONLY Luau-safe integers. This deliberately gives up the cosmetic
	-- desire to approach int64 max and removes the old 1024-quantum system.
	-- Every score is exactly representable by an IEEE-754 double.
	--
	-- The score is monotonic/non-inverting, but many-to-one at enormous scales.
	-- Exact recovery comes from the bound payload.

	ApexNum.LB_SCORE_LIMIT = MAX_SAFE_INTEGER
	ApexNum.LB_DATASTORE_VALUE_LIMIT = 4194304
	ApexNum.LB_DEFAULT_CHUNK_BYTES = 4000000
	ApexNum.LB_PAYLOAD_PREFIX = "AL3|"
	ApexNum.LB_PAYLOAD_EXACT = true
	ApexNum.LB_SCORE_LOSSY = true

	local LB_SCORE_LIMIT = MAX_SAFE_INTEGER
	local LB_HALF = floor(LB_SCORE_LIMIT / 2)

	local unitClamp: (x: number) -> number

	unitClamp = function(x: number): number
		if isNan(x) or x <= 0 then return 0 end
		if x >= 1 then return 1 end
		return x
	end

	-- Monotonic scalar squash. It intentionally saturates/collides instead of ever
	-- wrapping. This function only receives non-negative hierarchy scalars.
	local function scalarOrderUnit(x: number,legacy: boolean?): number
		if isNan(x) or x <= 0 then return 0 end
		if x == HUGE then return 1 end
		if x <= 1 then return x * 0.000001 end
		local lx = log10(x)
		return if legacy then unitClamp(lx/(1+lx)) else max(0.000001,unitClamp(lx/(1+lx)))
	end

	-- Monotonic recursive-coordinate projection. Length dominates all shorter
	-- coordinates; the highest recursive limb breaks ties. Lower limbs deliberately
	-- collide. Ignoring them is what guarantees a coarse score can never invert two
	-- coordinates merely because a higher-order component quantized to the same bin.
	local function coordOrderUnit(c: Coord, legacy: boolean?): number
		local len = #c
		if len == 0 then return 0 end
		if not legacy and len >= 2 then
			-- Separate 2..1,000,001 by depth and dominant limb. Logarithmic bands above.
			if len <= 1000001 then
				local top = c[len]
				return 0.75 + (len-2 + top/(1+top))*0.000000125
			end
			return min(0.999999999999,0.875 + 0.124999999999 * log10(len/1000001)/log10(R.cap/1000001))
		end
		if len >= 53 then return 1 end -- f64 cannot meaningfully separate 2^-53 bands
		local start = 1 - 2 ^ (-len)
		local width = 2 ^ (-(len + 1))
		return unitClamp(start + width * scalarOrderUnit(c[len],legacy))
	end

	-- Height projection preserves direct Count+Phase ordering exactly within a
	-- dedicated band. Recursive counts intentionally ignore Phase once resolution
	-- is exhausted; collision is safe, inversion is not.
	local function hyperHeightOrderUnit(count: Coord, phase: number, legacy: boolean?): number
		local len = #count
		if len == 0 then
			return unitClamp(phase * 0.00001)
		end
		if len == 1 and count[1] <= 65536 then
			return unitClamp(0.00001 + 0.89999 * ((count[1] + phase) / 65537))
		end
		return unitClamp(0.90 + 0.10 * coordOrderUnit(count,legacy))
	end

	-- Positive non-reciprocal core ordering. Segments exactly follow coreCmp():
	-- direct < layered < hyper. Within a segment, only lower-order data is used when
	-- the higher-order discriminator is represented in a disjoint exact slot.
	local function coreOrderUnit(x: Value, legacy: boolean?, oldScale: boolean?): number
		local rank = x.Rank
		local layer = x.Layer

		if #rank > 0 then
			-- Hyper: 0.72 .. 1.00
			if #rank == 1 then
				local r = rank[1]
				if r == floor(r) and r >= 1 and r <= 1024 then
					local slotWidth = 0.20 / 1024
					local slot = (r - 1) * slotWidth
					return unitClamp(0.72 + slot + slotWidth * hyperHeightOrderUnit(x.Count, x.Phase,legacy))
				end
				return unitClamp(0.92 + 0.04 * scalarOrderUnit(r,legacy))
			end
			return unitClamp(0.96 + 0.04 * coordOrderUnit(rank,legacy))
		end

		if #layer > 0 then
			-- Layered: 0.24 .. 0.72
			if #layer == 1 then
				local l,mag = layer[1],x.Mag
				-- Use the same score band for equivalent adjacent powers.
				if not legacy and not oldScale and mag >= EXP_LIMIT and l < MAX_SAFE_INTEGER then
					l,mag = l+1,log10(mag)
				end
				if l == floor(l) and l >= 1 and l <= 65536 then
					local slotWidth = 0.40 / 65536
					local slot = (l - 1) * slotWidth
					return unitClamp(0.24 + slot + slotWidth * scalarOrderUnit(mag,legacy))
				end
				return unitClamp(0.64 + 0.04 * scalarOrderUnit(l,legacy))
			end
			return unitClamp(0.68 + 0.04 * coordOrderUnit(layer,legacy))
		end

		-- Direct: 0 .. 0.24. Mag is canonical >=1 for non-reciprocal values.
		return unitClamp(0.24 * scalarOrderUnit(x.Mag,legacy))
	end

	local function leaderboardScoreTrusted(x: Value, legacy: boolean?, oldScale: boolean?): number
		if isNan(x.Mag) or x.Sign == 0 then return 0 end

		-- Keep infinities at the terminal safe-integer buckets regardless of the
		-- ordinary direct/layer/hyper band layout.
		if x.Mag == HUGE then
			return if x.Sign < 0 then -LB_SCORE_LIMIT else LB_SCORE_LIMIT
		end

		local core = coreOrderUnit(x,legacy,oldScale)
		local bucket: number

		if isReciprocalTrusted(x) then
			-- Reciprocal order reverses the underlying core: a bigger denominator is
			-- a smaller positive value. All reciprocals remain below every >=1 value.
			bucket = 1 + floor((1 - core) * max(0, LB_HALF - 2))
			bucket = clamp(bucket, 1, LB_HALF - 1)
		else
			bucket = LB_HALF + 1 + floor(core * max(0, LB_SCORE_LIMIT - LB_HALF - 1))
			bucket = clamp(bucket, LB_HALF + 1, if legacy then LB_SCORE_LIMIT else LB_SCORE_LIMIT-1)
		end

		return if x.Sign < 0 then -bucket else bucket
	end

	-- Earlier AL3 and AL4 packets retain the original checksum and score.
	local function scoreMatches(x: Value,score: number,legacy: boolean?): boolean
		if leaderboardScoreTrusted(x,legacy) == score then return true end
		return not legacy and x.Mag >= EXP_LIMIT and #x.Layer == 1 and #x.Rank == 0
			and leaderboardScoreTrusted(x,false,true) == score
	end

	-- Two exact 32-bit rolling hashes. Multipliers stay below the f64 safe-integer
	-- ceiling after each 32-bit reduction, so bit32 truncation is deterministic.
	local function hashWords(score: string, exact: string, legacy: boolean?): (number,number)
		local a: number = if legacy then 5381 else 177624
		local b: number = if legacy then 0 else 51
		for i=1,#score do
			local v = sbyte(score,i)
			a = band(a*33+v,0xffffffff)
			b = band(b*65599+v,0xffffffff)
		end
		a = band(a*33+124,0xffffffff)
			b = band(b*65599+124,0xffffffff)
		for i=1,#exact do
			local v = sbyte(exact,i)
			a = band(a*33+v,0xffffffff)
			b = band(b*65599+v,0xffffffff)
		end
		return a,b
	end
	local function hashPair(score: string, exact: string, legacy: boolean?): string
		local a,b = hashWords(score,exact,legacy)
		return sformat("%08x%08x",a,b)
	end
	R.recordHash = hashPair

	local function scoreText(score: number): string
		return if score == 0 then "0" else tostring(score)
	end

	-- AL4 stores a Binary v2 record as little-endian six-bit groups. All characters are JSON safe.
	local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
	local lbReverse = table.create(256,-1)
	for i=1,64 do lbReverse[sbyte(alphabet,i)+1] = i-1 end
	local function printable(b: buffer): string
		local bits = buffer.len(b)*8
		local out = buffer.create(ceil(bits/6))
		local j = 0
		for i=0,bits-6,6 do
			buffer.writeu8(out,j,(sbyte(alphabet,1+buffer.readbits(b,i,6))))
			j += 1
		end
		if bits%6 ~= 0 then buffer.writeu8(out,j,(sbyte(alphabet,1+buffer.readbits(b,j*6,bits%6)))) end
		return buffer.tostring(out)
	end

	local function unprint(payload: string): buffer?
		local n = #payload-14
		if n < 2 or n%4 == 1 then return nil end
		local b = buffer.create(floor(n*6/8))
		local remaining = buffer.len(b)*8
		for i=15,#payload do
			local v = lbReverse[sbyte(payload,i)+1]
			local bits = min(6,remaining)
			if v < 0 or (bits < 6 and v >= 2^bits) then return nil end
			buffer.writebits(b,6*(i-15),bits,v)
			remaining -= bits
		end
		return b
	end

	local function compactHash(score: number, body: string): string
		local a,b = hashWords(scoreText(score),body,false)
		local digit: (v: number) -> number
		digit = function(v: number): number
			return (sbyte(alphabet,1+band(v,63)))
		end
		local shift = bit32.rshift
		return string.char(digit(a),digit(shift(a,6)),digit(shift(a,12)),digit(shift(a,18)),digit(shift(a,24)),
			digit(shift(a,30)+band(b,15)*4),digit(shift(b,4)),digit(shift(b,10)),digit(shift(b,16)),digit(shift(b,22)),digit(shift(b,28)))

	end

	-- Limit admission during streams of unique records. Bulk reset avoids rehashing on every eviction.
	local function remember(index: any, key: any, x: Value, score: number, payload: string): any
		if index and index.pause > 0 then
			index.pause -= 1
			return index
		end
		if #payload > 256 then return index end
		if (#x.Layer > 128 and not R.data[x.Layer]) or (#x.Rank > 128 and not R.data[x.Rank]) or (#x.Count > 128 and not R.data[x.Count]) then return index end
		if not index then index = {map=setmetatable({}, {__mode="k"}),count=0,pause=0} end
		if index.count >= 128 then
			table.clear(index.map)
			index.count = 0
			index.pause = 1023
			return index
		end
		index.count += 1
		index.map[key] = {x=cloneValue(x),score=score,payload=payload,limit=policy.limit}
		return index
	end

	local function matches(item: any,x: Value): boolean
		local y = item.x
		return item.limit == policy.limit and y.Sign == x.Sign and y.Mag == x.Mag and y.Flags == x.Flags and y.Phase == x.Phase
			and y.Layer == x.Layer and y.Rank == x.Rank and y.Count == x.Count
	end

	-- AL5 reconstructs rows through the parser. The wire checksum
	-- detects accidental damage. It is not an authorization mechanism.
	local function rowInput(value: any): boolean
		return if type(value)=="string" then sbyte(value,1)==123 or string.find(value,"^%s+{")~=nil else type(value)=="table" and rawget(value,"Length")~=nil and R.isRow(value)
	end
	-- Direct integers use exactly the same band and checksum as boxed
	-- values. The bounded range has canonical decimal spelling.
	local function integerScore(n: number): number
		if n==0 then return 0 end
		local core = 0.24*scalarOrderUnit(abs(n),false)
		local key = LB_HALF+1+floor(core*(LB_SCORE_LIMIT-LB_HALF-1))
		return if n<0 then -key else key
	end
	local function rowScore(row: Row): number?
		local digits = ApexNum.BEAF.evaluateExact(row)
		if not digits then
			local rank,height = R.towerKey(row)
			if rank=="upper" then return LB_SCORE_LIMIT-1 end
			if not rank or not height then return nil end
			local r = if #rank>16 then MAX_SAFE_INTEGER else min(MAX_SAFE_INTEGER,tonumber(rank) :: number)
			local h = if sbyte(height,1)==126 or #height>16 then MAX_SAFE_INTEGER else min(MAX_SAFE_INTEGER,tonumber(height) :: number)
			-- The full coordinates remain in the payload for tie comparisons.
			local direct = __k_coordDirect
			if r==1 then return leaderboardScoreTrusted(makeRawTrusted(1,0,h,COORD_1)) end
			if r==2 then return leaderboardScoreTrusted(makeRawTrusted(1,0,1e10,direct(h-2))) end
			return leaderboardScoreTrusted(makeRawTrusted(1,0,10,EMPTY_COORD,direct(r),direct(h-1)))
		end
		if #digits<=15 then return integerScore(tonumber(digits) :: number) end
		local x = ApexNum.fromString(digits)
		if not ApexNum.isFinite(x) or x.Sign ~= 1 then return nil end
		return leaderboardScoreTrusted(x)
	end
	function ApexNum.lbencodeRow(value: any,revision: number?): (number?,string,string?)
		local rev = if revision==nil then 1 else revision
		assert(ApexNum.lbvalidateScore(rev) and rev>=1,"invalid revision")
		local row = if type(value)=="string" then ApexNum.BEAF.parse(trim(value)) else value
		assert(R.isRow(row),"invalid BEAF row")
		if R.wireRow==row and R.wireRevision==rev then
			return R.wireKey,R.wirePayload,if R.wireKey then nil else "unranked"
		end
		local body = R.rowText(row)
		local score = rowScore(row)
		local header = tostring(rev).."|"..(if score then scoreText(score) else "U")
		assert(#body+#header+22<=1048576,"AL5 byte budget")
		local payload = "AL5|"..header.."|"..hashPair(header,body).."|"..body
		if #payload<=512 then R.wireRow,R.wirePayload,R.wireKey,R.wireRevision = row,payload,score,rev end
		return score,payload,if score then nil else "unranked"
	end
	function ApexNum.lbdecodeRow(score: number?,payload: string,expected: number?): (Row?,string?,number?)
		if score~=nil and not ApexNum.lbvalidateScore(score) then return nil,"invalid-score",nil end
		if type(payload)~="string" or #payload>1048576 then return nil,"invalid-size",nil end
		local rev,key,check,pos = string.match(ssub(payload,1,60),"^AL5|([1-9]%d*)|([%dU]+)|(%x+)|()")
		local n = tonumber(rev)
		if not n or not key or not check or not pos or #check~=16 or not ApexNum.lbvalidateScore(n) or tostring(n)~=rev then return nil,"invalid-header",nil end
		if expected~=nil and expected~=n then return nil,"revision-mismatch",nil end
		if key~=(if score then scoreText(score) else "U") then return nil,"score-payload-mismatch",nil end
		local text = ssub(payload,pos)
		if hashPair(tostring(n).."|"..key,text)~=check then return nil,"checksum-mismatch",nil end
		local row = R.graphRow(text)
		if not row or R.rowText(row)~=text then return nil,"invalid-row",nil end
		-- A legacy U record is a valid unranked snapshot even when rc.2 can rank it.
		-- A numeric claim always requires independent reprojection.
		if score~=nil and rowScore(row)~=score then return nil,"projection-mismatch",nil end
		return row,nil,n
	end
	local isAL5: (payload: any) -> boolean
	isAL5 = function(payload: any): boolean
		return type(payload)=="string" and sbyte(payload,3)==53 and ssub(payload,1,4)=="AL5|"
	end
	function ApexNum.lbencodeCompact(value: any): (number?,string,...string?)
		local inputKind=typeof_(value)
		if inputKind~="number" and inputKind~="string" and inputKind~="table" then error("unsupported leaderboard value",2) end
		if type(value)~="number" and rowInput(value) then return ApexNum.lbencodeRow(value) end
		if type(value) == "table" and not ApexNum.validate(value,true) then error("unsupported leaderboard value",2) end
		if type(value)=="number" and abs(value)<1e12 and value==floor(value) then
			if R.compactInt==value then return R.compactKey,R.compactWire end
			local key = integerScore(value)
			local body = printable((ApexNum :: any).toBuffer(value))
			local wire = "AL4"..compactHash(key,body)..body
			R.compactInt,R.compactKey,R.compactWire = value,key,wire
			return key,wire
		end
		local cache = R.lbBinary
		local item = cache and cache.pause == 0 and cache.map[value]
		if item and type(value) == "number" and item.limit == policy.limit then return item.score,item.payload end
		local x = if type(value) == "table" and value.__ApexToken == VALUE_TOKEN then value :: Value else coerce(value :: Input)
		if type(value) == "string" and x.Mag ~= x.Mag and value ~= "NaN" then error("invalid numeric leaderboard text",2) end
		if item and matches(item,x) then return item.score,item.payload end
		local cacheable = type(value) ~= "string" and x.Mag == x.Mag and (type(value) == "number" or isApexValue(value))
		local score = leaderboardScoreTrusted(x)
		local raw = assert((ApexNum :: any).toBuffer(if type(value) == "number" then value else x))
		local body = printable(raw)
		local payload = "AL4"..compactHash(score,body)..body
		if cacheable then R.lbBinary = remember(R.lbBinary,value,x,score,payload) end
		return score,payload
	end

	local function buildPayload(score: number, x: Value): string
		local exact = R.storage(x)
		if R.lastExact == exact and R.lastScore == score then return R.lastBuilt end
		local payload = "AL3|"..hashPair(scoreText(score),exact).."|"..exact
		if #exact <= 512 then R.lastExact,R.lastScore,R.lastBuilt = exact,score,payload end
		return payload
	end

	function ApexNum.lbscore(value: Input|Row): number?
		if rowInput(value) then return rowScore(if type(value)=="string" then assert(ApexNum.BEAF.parse(trim(value))) else value) end
		return leaderboardScoreTrusted(coerce(value :: Input))
	end

	function ApexNum.lbvalidateScore(score: number): boolean
		if typeof_(score) ~= "number" or isNan(score) or isInf(score) then return false end
		if score ~= floor(score) then return false end
		return abs(score) <= LB_SCORE_LIMIT
	end

	function ApexNum.lbencode(value: any,kind: string?): (number?,string,...string?)
		if type(value)~="number" and not kind and rowInput(value) then return ApexNum.lbencodeRow(value) end
		-- Explicit unranked mode. Never guess the numeric ordering of a graph.
		if kind then return 0,(assert(ApexNum.Save.pack(kind,value,1))) end
		local inputKind=typeof_(value)
		if inputKind~="number" and inputKind~="string" and inputKind~="table" then error("unsupported leaderboard value",2) end
		if type(value) == "table" and not ApexNum.validate(value,true) then error("unsupported leaderboard value",2) end
		if type(value)=="number" and abs(value)<1e12 and value==floor(value) then
			local digits = scoreText(value)
			if R.lastExact==digits then return R.lastScore,R.lastBuilt end
			local key = integerScore(value)
			local wire = "AL3|"..hashPair(scoreText(key),digits).."|"..digits
			R.lastExact,R.lastScore,R.lastBuilt = digits,key,wire
			return key,wire
		end
		local cache = R.lbText
		local item = cache and cache.pause == 0 and cache.map[value]
		if item and type(value) == "number" and item.limit == policy.limit then return item.score,item.payload end
		local x = if type(value) == "table" and value.__ApexToken == VALUE_TOKEN then value else coerce(value)
		if type(value) == "string" and x.Mag ~= x.Mag and value ~= "NaN" then error("invalid numeric leaderboard text",2) end
		if item and matches(item,x) then return item.score,item.payload end
		local cacheable = type(value) ~= "string" and x.Mag == x.Mag and (type(value) == "number" or isApexValue(value))
		local score = leaderboardScoreTrusted(x)
		local payload = buildPayload(score, x)
		if cacheable then R.lbText = remember(R.lbText,value,x,score,payload) end
		return score,payload
	end

	function ApexNum.lbpayload(value: Input, score: number?): string
		local inputKind=typeof_(value)
		if inputKind~="number" and inputKind~="string" and inputKind~="table" then error("unsupported leaderboard value",2) end
		if rowInput(value) then local key,wire = ApexNum.lbencodeRow(value); return if score==nil or key==score then wire else "" end
		if type(value) == "table" and not ApexNum.validate(value,true) then error("unsupported leaderboard value",2) end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if type(value) == "string" and x.Mag ~= x.Mag and value ~= "NaN" then error("invalid numeric leaderboard text",2) end
		local expected = leaderboardScoreTrusted(x)
		local actual = if score == nil then expected else score
		if not ApexNum.lbvalidateScore(actual :: number) or actual ~= expected then return "" end
		return buildPayload(actual :: number, x)
	end

	local function validateAndDecode(score: number, payload: string): (boolean, string?, Value?)
		if not ApexNum.lbvalidateScore(score) then return false, "invalid-score", nil end

		if type(payload) ~= "string" or #payload < 16 or #payload > 100663318 then return false,"invalid-payload",nil end
		if R.lastPayload == payload and R.decodedScore == score and R.decodedLimit == policy.limit then
			return true,nil,cloneValue(R.lastDecoded)
		end
		local item = R.lbReads and R.lbReads.pause == 0 and R.lbReads.map[payload]
		if item and item.score == score and item.limit == policy.limit then return true,nil,cloneValue(item.x) end
		if sbyte(payload,3) == 52 and ssub(payload,1,3) == "AL4" then
			if compactHash(score,ssub(payload,15)) ~= ssub(payload,4,14) then return false,"checksum-mismatch",nil end
			local raw = unprint(payload)
			if not raw then return false,"invalid-payload",nil end
			local v = (ApexNum :: any).fromBuffer(raw)
			if not v or not scoreMatches(v,score,false) then return false,"score-payload-mismatch",nil end
			if #payload <= 533 then
				R.lastPayload,R.decodedScore,R.decodedLimit,R.lastDecoded = payload,score,policy.limit,cloneValue(v)
				R.lbReads = remember(R.lbReads,payload,v,score,payload)
			end
			return true,nil,v
		end
		if #payload < 22 or sbyte(payload,21) ~= 124 then return false,"invalid-payload",nil end
		local tag = ssub(payload,1,4)
		local legacy = tag == "AL2|"
		if not legacy and tag ~= "AL3|" then return false,"invalid-payload",nil end
		local exact = ssub(payload,22)
		if hashPair(scoreText(score),exact,legacy) ~= ssub(payload,5,20) then return false,"checksum-mismatch",nil end
		if not legacy and #exact<=13 then
			local n = tonumber(exact)
			if n and abs(n)<1e12 and n==floor(n) and scoreText(n)==exact then
				if integerScore(n)~=score then return false,"score-payload-mismatch",nil end
				return true,nil,fromNumber(n)
			end
		end
		local value = textCache.read(exact,false)
		if isNan(value.Mag) and exact ~= "NaN" then return false,"decode-failed",nil end
		if not scoreMatches(value,score,legacy) then return false,"score-payload-mismatch",nil end
		if not legacy and ssub(exact,1,4) ~= "AP3|" and R.storage(value) ~= exact then return false,"noncanonical",nil end
		if #payload <= 533 then
			R.lastPayload,R.decodedScore,R.decodedLimit,R.lastDecoded = payload,score,policy.limit,cloneValue(value)
			R.lbReads = remember(R.lbReads,payload,value,score,payload)
		end
		return true, nil, value
	end

	function ApexNum.lbvalidate(score: number, payload: string): (boolean, string?)
		if isAL5(payload) then local row,reason = ApexNum.lbdecodeRow(score,payload); return row~=nil,reason end
		-- Validation alone never needs an editable copy of an already checked value.
		if type(payload) == "string" and payload == R.lastPayload and score == R.decodedScore and policy.limit == R.decodedLimit then return true,nil end
		local ok, reason = validateAndDecode(score, payload)
		return ok, reason
	end

	function ApexNum.lbdecode(score: number, payload: string,kind: string?): any
		if not kind and isAL5(payload) then return ApexNum.lbdecodeRow(score,payload) or makeNaN() end
		if kind then
			if score~=0 then return nil,"unranked-score" end
			local rec,why = ApexNum.Save.unpack(payload)
			if not rec then return nil,why end
			if rec.Kind~=kind or rec.Revision~=1 then return nil,"kind-or-version" end
			return ApexNum.Save.restore(rec)
		end
		local ok, _, value = validateAndDecode(score, payload)
		if not ok or value == nil then return makeNaN() end
		return value
	end

	-- A packet is stored as one value. A score by itself cannot break a collision.
	function ApexNum.lbtrydecode(score: number, payload: string): (any,string?)
		if isAL5(payload) then local row,reason = ApexNum.lbdecodeRow(score,payload); return row,reason end
		local _,reason,x = validateAndDecode(score,payload)
		return x,reason
	end

	local function checkedCandidate(value: Input): (Value?,string?)
		if rowInput(value) then return nil,"use-row-comparison" end
		local x = coerce(value)
		if not (ApexNum :: any).validate(x,true) or isNan(x.Mag) then return nil,"invalid-candidate" end
		local limit = policy.limit or R.cap
		if #x.Layer > limit or #x.Rank > limit or #x.Count > limit then return nil,"depth-limit" end
		return x,nil
	end

	local function chooseMax(old: LBPacket?, x: Value, compact: boolean?): (LBPacket?,boolean,string?)
		if old ~= nil then
			if type(old) ~= "table" or getmetatable(old :: any) ~= nil then return nil,false,"invalid-record" end
			local p = old.Payload
			local v = old.Version
			if type(p) ~= "string" or not ((v == 4 and ssub(p,1,3) == "AL4") or (v == 3 and ssub(p,1,4) == "AL3|") or (v == 2 and ssub(p,1,4) == "AL2|")) then
				return nil,false,"invalid-version"
			end
			local ok,why,prior = validateAndDecode(old.Score,p)
			if not ok or prior == nil or isNan(prior.Mag) then return nil,false,why or "invalid-previous" end
			if cmpTrusted(x,prior) <= 0 then return old,false,nil end
		end
		local use4 = if compact == nil then old ~= nil and old.Version == 4 else compact
		local writer = if use4 then ApexNum.lbencodeCompact else ApexNum.lbencode
		local ok,score,payload = pcall(writer,x)
		if not ok then return nil,false,"encode-failed" end
		local valid,reason,decoded = validateAndDecode(score,payload)
		if not valid or decoded == nil or not (ApexNum :: any).structuralEq(x,decoded) then return nil,false,reason or "lossy-encoding" end
		local result = if old then table.clone(old) else {} :: any
		result.Version,result.Score,result.Payload = if use4 then 4 else 3,score,payload
		return result,true,nil
	end

	function ApexNum.encodeMax(old: LBPacket?, candidate: Input, compact: boolean?): (LBPacket?,boolean,string?)
		local x,reason = checkedCandidate(candidate)
		if x == nil then return nil,false,reason end
		return chooseMax(old,x,compact)
	end

	-- A score collision must not discard an exact improvement. Numeric
	-- packets and AL5 rows use separate maximum-update domains.
	local function rowMax(oldScore: number?,oldPayload: string?,candidate: any): (number?,string?,boolean,string?)
		local row = if type(candidate)=="string" then ApexNum.BEAF.parse(trim(candidate)) else candidate
		if not R.isRow(row) then return nil,nil,false,"invalid-row" end
		local revision = 1
		if oldPayload~=nil or oldScore~=nil then
			if not oldPayload or not oldScore or not isAL5(oldPayload) then return nil,nil,false,"expected-ranked-AL5" end
			local prior,why,rev = ApexNum.lbdecodeRow(oldScore,oldPayload)
			if not prior or not rev then return nil,nil,false,why end
			local cmp,reason = ApexNum.BEAF.compare(row,prior)
			if not cmp then return nil,nil,false,reason end
			if cmp<=0 then return oldScore,oldPayload,false,nil end
			if rev>=MAX_SAFE_INTEGER then return nil,nil,false,"revision-limit" end
			revision = rev+1
		end
		local ok,key,wire,status = pcall(ApexNum.lbencodeRow,row,revision)
		if not ok then return nil,nil,false,"encode-failed" end
		if not key then return nil,nil,false,status end
		if oldScore and key<oldScore then return nil,nil,false,"order-conflict" end
		return key,wire,true,nil
	end
	function ApexNum.lbencodeMax(oldScore: number?, oldPayload: string?, candidate: Input|Row, compact: boolean?): (number?,string?,boolean,string?)
		if rowInput(candidate) then return rowMax(oldScore,oldPayload,candidate) end
		local old: LBPacket? = nil
		if oldScore ~= nil or oldPayload ~= nil then
			if oldScore == nil or type(oldPayload) ~= "string" then return nil,nil,false,"incomplete-record" end
			old = {Version=if sbyte(oldPayload,3)==52 then 4 elseif sbyte(oldPayload,3)==50 then 2 else 3,Score=oldScore,Payload=oldPayload}
		end
		local packet,changed,reason = ApexNum.encodeMax(old,candidate :: Input,compact)
		if packet == nil then return nil,nil,false,reason end
		return packet.Score,packet.Payload,changed,nil
	end

	-- Server only. Snapshot the candidate before yielding and reconsider the latest record on every retry.
	function ApexNum.updateMax(store: any, key: string, candidate: Input, compact: boolean?): (LBPacket?,boolean,string?)
		local x,reason = checkedCandidate(candidate)
		if x == nil then return nil,false,reason end
		local snapshot = cloneValue(x)
		local winner: LBPacket? = nil
		local changed = false
		local ok,err = pcall(function()
			return store:UpdateAsync(key,function(previous: any, info: any): (LBPacket?,any?,any?)
				winner,changed,reason = chooseMax(previous,snapshot,compact)
				if not changed or not winner then return nil,nil,nil end
				if info then return winner,info:GetUserIds(),info:GetMetadata() end
				return winner,nil,nil
			end)
		end)
		if not ok then return nil,false,"store-error: "..tostring(err) end
		if winner == nil then return nil,false,reason or "no-result" end
		if changed and (type(err) ~= "table" or err.Version ~= winner.Version or err.Score ~= winner.Score or err.Payload ~= winner.Payload) then return nil,false,"unconfirmed-write" end
		return winner,changed,nil
	end

	function ApexNum.lbpack(value: Input, compact: boolean?): LBPacket
		if rowInput(value) then local score,payload = ApexNum.lbencodeRow(value); return {Version=5,Score=score,Payload=payload} end
		if compact then
			local score,payload = ApexNum.lbencodeCompact(value)
			return {Version=4,Score=score,Payload=payload}
		end
		local score, payload = ApexNum.lbencode(value)
		return {Version = 3, Score = score, Payload = payload}
	end

	function ApexNum.lbunpack(packet: LBPacket): Value
		if type(packet)=="table" and packet.Version==5 and isAL5(packet.Payload) then return ApexNum.lbdecode(packet.Score,packet.Payload) end
		if typeof_(packet) ~= "table" or (packet.Version ~= 2 and packet.Version ~= 3 and packet.Version ~= 4 and packet.Version ~= 5) then return makeNaN() end
		if packet.Version == 5 then return makeNaN() end
		if packet.Version == 4 then
			if type(packet.Payload) ~= "string" or ssub(packet.Payload,1,3) ~= "AL4" then return makeNaN() end
			return ApexNum.lbdecode(packet.Score,packet.Payload)
		end
		if type(packet.Payload) ~= "string" or ssub(packet.Payload,1,4) ~= (if packet.Version == 2 then "AL2|" else "AL3|") then return makeNaN() end
		return ApexNum.lbdecode(packet.Score, packet.Payload)
	end

	function ApexNum.lbchunk(payload: string, chunkBytes: number?): {string}
		if typeof_(payload) ~= "string" then return {} end
		local requested = chunkBytes or ApexNum.LB_DEFAULT_CHUNK_BYTES
		if typeof_(requested) ~= "number" or isNan(requested) or isInf(requested) then
			requested = ApexNum.LB_DEFAULT_CHUNK_BYTES
		end
		local size = clamp(floor(requested), 1024, ApexNum.LB_DEFAULT_CHUNK_BYTES)
		local length = #payload
		if length == 0 then return {""} end

		local count = ceil(length / size)
		local chunks = tcreate(count) :: {string}
		local offset = 1
		for i = 1, count do
			local finish = min(length, offset + size - 1)
			chunks[i] = ssub(payload, offset, finish)
			offset = finish + 1
		end
		return chunks
	end

	function ApexNum.lbjoin(chunks: {string}): string?
		if type(chunks) ~= "table" or getmetatable(chunks :: any) ~= nil then return nil end
		local n = #chunks
		if n == 0 then return nil end
		local seen = 0
		for k,v in chunks do
			if type(k) ~= "number" or k < 1 or k > n or k ~= floor(k) or type(v) ~= "string" then return nil end
			seen += 1
		end
		if seen ~= n then return nil end
		return tconcat(chunks,"",1,n)
	end

	function ApexNum.lbencodeChunks(value: Input, chunkBytes: number?, compact: boolean?): (number, {string})
		local packet = ApexNum.lbpack(value,compact)
		local score,payload = packet.Score,packet.Payload
		return score, ApexNum.lbchunk(payload, chunkBytes)
	end

	function ApexNum.lbdecodeChunks(score: number, chunks: {string}): Value
		local payload = ApexNum.lbjoin(chunks)
		if payload == nil then return makeNaN() end
		return ApexNum.lbdecode(score, payload)
	end

	function ApexNum.lbpackChunks(value: Input, chunkBytes: number?, compact: boolean?): LBChunkPacket
		local score, chunks = ApexNum.lbencodeChunks(value, chunkBytes, compact)
		return {Version = if rowInput(value) then 5 elseif compact then 4 else 3, Score = score, Chunks = chunks}
	end

	function ApexNum.lbunpackChunks(packet: LBChunkPacket): Value
		if typeof_(packet) ~= "table" or (packet.Version ~= 2 and packet.Version ~= 3 and packet.Version ~= 4 and packet.Version ~= 5) then return makeNaN() end
		local payload = ApexNum.lbjoin(packet.Chunks)
		if not payload then return makeNaN() end
		return ApexNum.lbunpack({Version=packet.Version,Score=packet.Score,Payload=payload})
	end

	function ApexNum.lbinfo(value: Input): {[string]: any}
		local score, payload = ApexNum.lbencode(value)
		local valid, reason = ApexNum.lbvalidate(score, payload)
		return {
			Version = if isAL5(payload) then 5 else ApexNum.LB_VERSION,
			Ranked = score~=nil,
			Saturated = isAL5(payload) and score==LB_SCORE_LIMIT-1,
			Score = score,
			ScoreLimit = LB_SCORE_LIMIT,
			SafeInteger = score~=nil and score == floor(score) and abs(score) <= MAX_SAFE_INTEGER,
			PayloadBytes = #payload,
			FitsSingleDataStoreValue = #payload <= ApexNum.LB_DATASTORE_VALUE_LIMIT,
			RecommendedChunks = max(1, ceil(#payload / ApexNum.LB_DEFAULT_CHUNK_BYTES)),
			Valid = valid,
			ValidationError = reason,
			OrderedScoreLossy = true,
			PayloadLossless = true,
			MonotonicNonInverting = score~=nil,
		}
	end
	return {}
end
