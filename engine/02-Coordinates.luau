--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Coord = Types.Coord

-- Component installer
return function(imports: {
	ApexNum: any,
	FLAG_APPROXIMATE: number,
	FLOAT_EPSILON: number,
	HUGE: typeof(math.huge),
	LN10: number,
	LOG10_EXP_LIMIT: number,
	MAX_NATIVE_EXP: number,
	MAX_PARSE_COORD_LIMBS: number,
	MAX_SAFE_INTEGER: number,
	abs: typeof(math.abs),
	clamp: typeof(math.clamp),
	floor: typeof(math.floor),
	k_LOG10_MAX_SAFE_INTEGER: number,
	log10: typeof(math.log10),
	max: typeof(math.max),
	min: typeof(math.min),
	policy: {limit:number?},
	sbyte: typeof(string.byte),
	sformat: typeof(string.format),
	sgsub: typeof(string.gsub),
	ssub: typeof(string.sub),
	tconcat: typeof(table.concat),
	tcreate: typeof(table.create),
	tfreeze: typeof(table.freeze),
	tisfrozen: typeof(table.isfrozen),
	tostring_: typeof(tostring),
	typeof_: typeof(typeof)
}): {
	COORD_1: Coord,
	COORD_2: Coord,
	EMPTY_COORD: Coord,
	R: any,
	coordCmp: (Coord,Coord)->number,
	coordEqual: (Coord,Coord)->boolean,
	coordFromNumber: (number)->Coord,
	coordIsZero: (Coord)->boolean,
	coordToNumber: (Coord)->number?,
	isInf: (x: number) -> boolean,
	isNan: (number)->boolean,
	k_SMALL_COORDS: {Coord},
	k_collapseCoordPair: (number,number)->number?,
	k_compressionApproxFlag: (number,number)->number,
	k_coordAddOne: (Coord)->(Coord,boolean),
	k_coordAddSmall: (Coord,number)->(Coord,boolean),
	k_coordCanonicalizeOwned: (Coord,number)->Coord,
	k_coordDirect: (number)->Coord,
	k_coordPrepend: (number,Coord)->Coord,
	k_coordSanitize: (Coord)->Coord,
	k_coordSubOne: (Coord)->(Coord,boolean),
	k_coordSubSmall: (Coord,number)->(Coord,boolean),
	k_coordToText: (Coord,number?)->string,
	k_dynamicCoords: {number},
	k_expMinusOne: (number)->number,
	limbCache: any,
	log1pStable: (number)->number,
	sanitizeFormatBudget: (number?)->number,
	sanitizeIntegerOption: (number?,number,number,number)->number,
	sanitizePlaces: (number?,number)->number,
	trim: (string)->string
}
	local ApexNum = imports.ApexNum
	local FLAG_APPROXIMATE = imports.FLAG_APPROXIMATE
	local FLOAT_EPSILON = imports.FLOAT_EPSILON
	local HUGE = imports.HUGE
	local LN10 = imports.LN10
	local LOG10_EXP_LIMIT = imports.LOG10_EXP_LIMIT
	local MAX_NATIVE_EXP = imports.MAX_NATIVE_EXP
	local MAX_PARSE_COORD_LIMBS = imports.MAX_PARSE_COORD_LIMBS
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local abs = imports.abs
	local clamp = imports.clamp
	local floor = imports.floor
	local __k_LOG10_MAX_SAFE_INTEGER = imports.k_LOG10_MAX_SAFE_INTEGER
	local log10 = imports.log10
	local max = imports.max
	local min = imports.min
	local policy = imports.policy
	local sbyte = imports.sbyte
	local sformat = imports.sformat
	local sgsub = imports.sgsub
	local ssub = imports.ssub
	local tconcat = imports.tconcat
	local tcreate = imports.tcreate
	local tfreeze = imports.tfreeze
	local tisfrozen = imports.tisfrozen
	local tostring_ = imports.tostring_
	local typeof_ = imports.typeof_
	local LOG10_MAX_SAFE_INTEGER = __k_LOG10_MAX_SAFE_INTEGER
	-- making clones and sign-only transforms O(1) in coordinate limb count.
	local EMPTY_COORD: Coord = tfreeze({}) :: any
	local dynamicCoords: {number} = {}
	local SMALL_COORDS: {Coord} = tcreate(256) :: {Coord}
	for i = 1, 256 do
		SMALL_COORDS[i] = tfreeze({i}) :: any
	end

	local COORD_1 = SMALL_COORDS[1]
	local COORD_2 = SMALL_COORDS[2]

	local function isNan(x: number): boolean
		return x ~= x
	end

	local isInf: (x: number) -> boolean
	isInf = function(x: number): boolean
		return x == HUGE or x == -HUGE
	end

	local function trim(s: string): string
		local first = 1
		local last = #s
		while first <= last do
			local b = sbyte(s, first)
			if b > 32 then break end
			first += 1
		end
		while last >= first do
			local b = sbyte(s, last)
			if b > 32 then break end
			last -= 1
		end
		if first == 1 and last == #s then return s end
		if first > last then return "" end
		return ssub(s, first, last)
	end

	local function log1pStable(x: number): number
		local u = 1 + x
		if u == 1 then return x end
		if abs(x) > 0.5 then return math.log(u) end
		return math.log(u) - ((u - 1) - x) / u
	end

	local function expMinusOne(x: number): number
		if abs(x) < 0.001 then
			return x * (1 + x * (0.5 + x * (1/6 + x * (1/24 + x * (1/120 + x/720)))))
		end
		local u = math.exp(x)
		if abs(x) > 0.5 then return u - 1 end
		return (u - 1) * (x / math.log(u))
	end

	local function snapSafeInteger(x: number): number
		if isNan(x) or isInf(x) or abs(x) > MAX_SAFE_INTEGER then return x end
		local nearest = math.round(x)
		local tolerance = max(1, abs(x)) * FLOAT_EPSILON * 4
		if abs(x - nearest) <= tolerance then return nearest end
		return x
	end

	local function compressionApproxFlag(original: number, logarithm: number): number
		local reconstructed = 10 ^ logarithm
		return if reconstructed == original then 0 else FLAG_APPROXIMATE
	end

	function ApexNum.setCoordLimbLimit(limit: number?): boolean
		if limit == nil then
			policy.limit = nil
			return true
		end
		if typeof_(limit) ~= "number" or isNan(limit) or isInf(limit) or limit < 1 or limit ~= floor(limit) then
			return false
		end
		policy.limit = limit
		return true
	end

	function ApexNum.getCoordLimbLimit(): number?
		return policy.limit
	end

	local function freezeOwnedCoord(c: Coord): Coord
		if #c == 0 then return EMPTY_COORD end
		return tfreeze(c) :: any
	end

	local function coordIsZero(c: Coord): boolean
		return #c == 0
	end

	local function coordDirect(n: number): Coord
		if n <= 0 or isNan(n) then return EMPTY_COORD end
		if n == HUGE then return tfreeze({MAX_NATIVE_EXP, 1}) :: any end
		n = abs(n)

		if n <= 4096 and n == floor(n) then
			local existing = SMALL_COORDS[n]
			if existing then return existing end
			local direct = tfreeze({n}) :: any
			SMALL_COORDS[n] = direct
			dynamicCoords[#dynamicCoords+1] = n
			return direct
		end

		if n > MAX_SAFE_INTEGER then
			return tfreeze({log10(n), 1}) :: any
		end
		return tfreeze({n}) :: any
	end

	local function collapseCoordPair(seed: number, depth: number): number?
		if depth ~= floor(depth) or depth < 0 or depth > 64 then return nil end
		local value = seed
		local remaining = depth
		while remaining > 0 do
			if value > LOG10_EXP_LIMIT then return nil end
			local raised = 10 ^ value
			if isInf(raised) or raised > MAX_SAFE_INTEGER then return nil end
			value = raised
			remaining -= 1
		end
		if value > MAX_SAFE_INTEGER then return nil end
		return snapSafeInteger(value)
	end

	-- Private weak keys authenticate immutable views, including against table.clone.
	local R: any = {data=setmetatable({}, {__mode="ks"}), cap=3000000000000000, maxRuns=65536}
	ApexNum.MAX_COMPRESSED_LIMBS = R.cap
	function R.push(t: Coord, v: number, n: number)
		if n <= 0 then return end
		local k = #t
		local last = t[k] or 0
		if k == 0 or t[k-1] ~= v then
			k += 2
			t[k-1] = v
		end
		t[k] = last+n
	end
	function R.index(c,i)
		local t = R.data[c]
		if not t or type(i) ~= "number" or i < 1 or i > t[#t] or i ~= floor(i) then return nil end
		local l,h = 1,#t/2
		while l < h do
			local mid = floor((l+h)/2)
			if i <= t[mid*2] then h = mid else l = mid+1 end
		end
		return t[l*2-1]
	end
	function R.next(c: Coord,i: number?): (number?,number?)
		local j = (i or 0)+1
		if j <= #c then return j,c[j] end
		return nil,nil
	end
	R.mt = table.freeze({
		__index=R.index,
		__len=function(c) local t = R.data[c]; return if t then t[#t] else 0 end,
		__iter=function(c) return R.next,c,0 end,
	})
	function R.view(t: Coord)
		local c: any = table.freeze(setmetatable({},R.mt))
		R.data[c] = table.freeze(t)
		return c
	end
	function R.finish(t: {number}): Coord?
		local k = #t
		if k > 0 and t[k-1] == 0 then t[k],t[k-1] = nil,nil; k -= 2 end
		if k == 0 then return EMPTY_COORD end
		local tail = t[k-1]
		if tail ~= floor(tail) then return nil end
		if t[k] == 1 then return coordDirect(tail) end
		if tail > MAX_SAFE_INTEGER then return nil end
		while k > 0 do
			t[k] -= 1
			if t[k] == (t[k-2] or 0) then t[k],t[k-1] = nil,nil; k -= 2 end
			if k == 0 then return coordDirect(tail) end
			local v = collapseCoordPair(t[k-1],tail)
			if v == nil then break end
			tail = v
		end
		R.push(t,tail,1)
		if t[#t] < 64 then
			local out = table.create(t[#t]) :: Coord
			for j=2,#t,2 do
				for i=(t[j-2] or 0)+1,t[j] do out[i] = t[j-1] end
			end
			return table.freeze(out)
		end
		return R.view(t)
	end
	function R.join(v,n,c,skip)
		local t = {}
		R.push(t,v,n)
		local src = R.data[c]
		if src then
			for j=2,#src,2 do R.push(t,src[j-1],src[j]-max(skip,src[j-2] or 0)) end
		else
			for j=skip+1,#c do R.push(t,c[j],1) end
		end
		return R.finish(t)
	end
	function R.compare(a,b)
		local i,j = #a,#b
		while i > 0 and j > 0 do
			if a[i-1] ~= b[j-1] then return if a[i-1] > b[j-1] then 1 else -1 end
			local x,y = a[i-2] or 0,b[j-2] or 0
			if x >= y then i -= 2 end
			if y >= x then j -= 2 end
		end
		return 0
	end
	function R.bytes(c: Coord)
		local t = R.data[c]
		return 8*(if t then #t else #c)
	end
	function ApexNum.repeatedCoord(limb: number, depth: number): Coord?
		if type(depth) ~= "number" or depth < 1 or depth > min(policy.limit or R.cap,R.cap) or depth ~= floor(depth) then return nil end
		if type(limb) ~= "number" or not (limb >= 0 and limb <= MAX_SAFE_INTEGER) or limb ~= floor(limb) then return nil end
		-- Reuse one frozen result after checking the live depth policy.
		if R.repeatLimb == limb and R.repeatDepth == depth then return R.repeatResult end
		local result = if depth>=64 and limb>LOG10_EXP_LIMIT then R.view({limb,depth}) else R.finish({limb,depth})
		R.repeatLimb,R.repeatDepth,R.repeatResult = limb,depth,result
		return result
	end
	function ApexNum.materializeCoord(c: Coord, first: number, count: number): Coord?
		if type(c) ~= "table" or type(first) ~= "number" or type(count) ~= "number" or first ~= floor(first) or count ~= floor(count) or count < 0 or count > MAX_PARSE_COORD_LIMBS or first < 1 or first > #c-count+1 then return nil end
		local out = table.create(count) :: Coord
		for i=1,count do out[i] = c[first+i-1] end
		return out
	end

	-- Canonicalize an already validated/owned coordinate in one backward pass.
	-- Only the deepest suffix can collapse into a direct safe integer; once one
	-- pair can no longer collapse, every earlier prefix remains recursive.
	local function coordCanonicalizeOwned(out: Coord, count: number): Coord
		if count <= 0 then return EMPTY_COORD end
		if count == 1 then return coordDirect(out[1]) end

		local tail = out[count]
		local collapseStart = count
		for i = count - 1, 1, -1 do
			local collapsed = collapseCoordPair(out[i], tail)
			if collapsed == nil then break end
			tail = collapsed
			collapseStart = i
		end

		if collapseStart == 1 then return coordDirect(tail) end
		if collapseStart < count then
			local compact: Coord = tcreate(collapseStart) :: Coord
			table.move(out, 1, collapseStart - 1, 1, compact)
			compact[collapseStart] = tail
			return freezeOwnedCoord(compact)
		end
		return if tisfrozen(out) then out else freezeOwnedCoord(out)
	end

	local function coordSanitize(c: Coord): Coord
		if tisfrozen(c) then return c end

		local count = #c
		if count <= 0 then return EMPTY_COORD end

		while count > 0 do
			local v = c[count]
			if typeof_(v) == "number" and not isNan(v) and abs(v) > 0 then break end
			count -= 1
		end
		if count == 0 then return EMPTY_COORD end

		if count == 1 then
			local v = c[1]
			if typeof_(v) ~= "number" or isNan(v) or v < 0 then return EMPTY_COORD end
			if v == HUGE then v = 1.7976931348623157e308 end
			return coordDirect(v)
		end

		local out: Coord = tcreate(count) :: Coord
		for i = 1, count do
			local v = c[i]
			if typeof_(v) ~= "number" or isNan(v) or v < 0 then
				return EMPTY_COORD
			end
			out[i] = if v == HUGE then 1.7976931348623157e308 else abs(v)
		end

		return coordCanonicalizeOwned(out, count)
	end

	-- Public recursive constructors use this path so validation + canonicalization
	-- happen in one traversal even for 100K+ limb stress values.
	local function coordSanitizeExternalChecked(c: any, trackFlags: boolean?): (Coord?, number?)
		if type(c) ~= "table" then return nil, nil end

		local count = #c
		if policy.limit ~= nil and count > policy.limit then return nil, nil end
		local packed = R.data[c]
		if packed then
			for i=1,#packed,2 do
				if packed[i] > MAX_SAFE_INTEGER or packed[i] ~= floor(packed[i]) then return c,FLAG_APPROXIMATE end
			end
			return c,0
		end
		if getmetatable(c :: any) == R.mt then return nil,nil end
		local plain = getmetatable(c :: any) == nil
		if plain and count >= 64 then
			local t = {}
			for i=1,count do
				local v = c[i]
				if type(v) ~= "number" or not (v >= 0 and v < HUGE) then return nil,nil end
				R.push(t,v,1)
				if #t > min(count/2,8192) then break end
			end
			if t[#t] == count and #t <= min(count/2,8192) then
				local seen = 0
				for _ in c do seen += 1 end
				if seen ~= count then return nil,nil end
				local result = R.finish(t)
				if result == nil then return nil,nil end
				return coordSanitizeExternalChecked(result,trackFlags)
			end
		end
		local original = count
		if count == 0 then
			if plain and next(c) ~= nil then return nil,nil end
			return EMPTY_COORD,0
		end
		while count > 0 do
			local v = c[count]
			if type(v) ~= "number" or isNan(v) or isInf(v) or v < 0 then return nil, nil end
			if v > 0 then break end
			count -= 1
		end
		-- Validate the entire key set, including keys beyond the array boundary.
		if count <= 1 or count ~= original then
			if plain then
				local seen = 0
				for k in c do
					seen += 1
					if seen > original or k ~= seen and (type(k) ~= "number" or k < 1 or k > original or k ~= math.floor(k)) then return nil,nil end
				end
				if seen ~= original then return nil,nil end
			end
			if count == 0 then return EMPTY_COORD,0 end
			if count == 1 then
				local v = c[1]
				if type(v) ~= "number" or not (v >= 0 and v < HUGE) or v ~= math.floor(v) then return nil,nil end
				local direct = coordDirect(v)
				if policy.limit and #direct > policy.limit then return nil,nil end
				return direct,nil
			end
		end
		local reuse = plain and count == original and tisfrozen(c)
		local out: Coord = if reuse then c else tcreate(count) :: Coord
		local firstApprox = count + 1
		if plain and count == original then
			local seen = 0
			for i,v in c do
				seen += 1
				if seen > count or i ~= seen and (type(i) ~= "number" or i < 1 or i > count or i ~= math.floor(i)) then return nil,nil end
				if type(v) ~= "number" or not (v >= 0 and v < HUGE) then return nil,nil end
				if trackFlags and i < firstApprox and (v > MAX_SAFE_INTEGER or v ~= math.floor(v)) then firstApprox = i end
				if not reuse then out[i] = v end
			end
			if seen ~= count then return nil,nil end
		else
			for i=1,count do
				local v = c[i]
				if type(v) ~= "number" or not (v >= 0 and v < HUGE) then return nil,nil end
				if trackFlags and (v > MAX_SAFE_INTEGER or v ~= math.floor(v)) then
					firstApprox,trackFlags = i,false
				end
				out[i] = v
			end
		end
		if out[count] ~= floor(out[count]) or out[count] > MAX_SAFE_INTEGER then return nil, nil end

		local canonical = coordCanonicalizeOwned(out, count)
		local canonicalLen = #canonical
		if canonicalLen > 0 and canonical[canonicalLen] ~= floor(canonical[canonicalLen]) then return nil, nil end
		if policy.limit ~= nil and canonicalLen > policy.limit then return nil, nil end
		-- A collapsed suffix ends in a checked safe integer.
		return canonical, if firstApprox < canonicalLen then FLAG_APPROXIMATE else 0
	end

	local function coordFromNumber(n: number): Coord
		if isNan(n) or n <= 0 then return EMPTY_COORD end
		return coordDirect(n)
	end

	local function coordToNumber(c: Coord): number?
		local len = #c
		if len == 0 then return 0 end
		if len == 1 then return c[1] end
		return nil
	end

	-- Slots hold weak references to coordinates. Each ring grows only as entries arrive.
	local limbCache = {
		epoch = 0, tailLimit = 128, tailSlot = 0,
		tails = setmetatable({}, {__mode="ks"}),
		tailKeys = (setmetatable({}, {__mode = "v"}) :: any) :: {[number]: Coord},
		pairLimit = 4096, textLimit = 2048, byteLimit = 2097152, inputLimit = 2048,
		partner = setmetatable({}, {__mode = "kv"}),
		order = setmetatable({}, {__mode="ks"}),
		left = setmetatable({}, {__mode = "v"}),
		right = setmetatable({}, {__mode = "v"}),
		pairSlot = 0,
		text = (setmetatable({}, {__mode="ks"}) :: any) :: {[Coord]: string},
		keys = (setmetatable({}, {__mode = "v"}) :: any) :: {[number]: Coord},
		sizes = {}, head = 1, strings = 0, bytes = 0,
		inputs = setmetatable({}, {__mode = "v"}),
		canonical = setmetatable({}, {__mode = "kv"}),
		flags = setmetatable({}, {__mode="ks"}),
		inputSlot = 0, positions = setmetatable({}, {__mode="ks"}),
	}

	function limbCache.compare(a: Coord, b: Coord, result: number)
		local cache = limbCache
		local slot = cache.pairSlot % cache.pairLimit + 1
		local x, y = cache.left[slot], cache.right[slot]
		if x and cache.partner[x] == y then cache.partner[x], cache.order[x] = nil, nil end
		if y and cache.partner[y] == x then cache.partner[y], cache.order[y] = nil, nil end
		cache.left[slot], cache.right[slot] = a, b
		cache.partner[a], cache.order[a] = b, result
		cache.partner[b], cache.order[b] = a, -result
		cache.pairSlot = slot
	end

	function limbCache.encode(c: Coord, encoded: string)
		local cache = limbCache
		local len = #encoded
		while cache.strings >= cache.textLimit or cache.bytes + len > cache.byteLimit do
			local head = cache.head
			local key = cache.keys[head]
			if key then cache.text[key] = nil end
			cache.keys[head] = nil
			cache.bytes -= cache.sizes[head]
			cache.strings -= 1
			cache.head = head % cache.textLimit + 1
		end
		local slot = (cache.head + cache.strings - 1) % cache.textLimit + 1
		cache.keys[slot], cache.sizes[slot] = c, len
		cache.text[c] = encoded
		cache.bytes += len
		cache.strings += 1
	end

	-- Only plain frozen arrays have stable reads. Cache a weak reference to the checked copy.
	function limbCache.read(c: any): (Coord?, number?)
		if typeof_(c) ~= "table" or not tisfrozen(c) or getmetatable(c :: any) ~= nil or #c < 16 or #c > 4096 then
			return coordSanitizeExternalChecked(c, true)
		end
		local limit = policy.limit
		if limit and #c > limit then return nil, nil end
		local cache = limbCache
		local found = cache.canonical[c]
		if found then
			if limit and #found > limit then return nil, nil end
			return found, cache.flags[c]
		end
		local out, flags = coordSanitizeExternalChecked(c, true)
		if out and not cache.positions[c] then
			local slot = cache.inputSlot % cache.inputLimit + 1
			local old = cache.inputs[slot]
			if old then cache.canonical[old], cache.flags[old], cache.positions[old] = nil, nil, nil end
			cache.inputs[slot], cache.inputSlot = c, slot
			cache.positions[c] = slot
		end
		if out then cache.canonical[c], cache.flags[c] = out, flags end
		return out, flags
	end

	function ApexNum.getLimbCacheLimits()
		return {SmallCoordinates = 4096, ComparisonPairs = limbCache.pairLimit, EncodedCoordinates = limbCache.textLimit, EncodedBytes = limbCache.byteLimit, FrozenInputs = limbCache.inputLimit, CoordinateTails = limbCache.tailLimit, TailMaxLimbs = 1024, AlphabeticSuffixes = 4096}
	end

	-- Only the suffix array is shared. The public result remains independently mutable.
	function limbCache.tail(c: Coord): Coord
		local n = #c
		if R.data[c] then return R.join(0,0,c,1) end
		if n == 2 then return coordDirect(c[2]) end
		local eligible = n >= 16 and n <= 1024 and table.isfrozen(c) and getmetatable(c :: any) == nil
		if eligible then
			local hit = limbCache.tails[c]
			if hit then return hit end
		end
		local out = table.create(n-1) :: Coord
		table.move(c,2,n,1,out)
		table.freeze(out)
		if eligible then
			local slot = limbCache.tailSlot % limbCache.tailLimit + 1
			local old = limbCache.tailKeys[slot]
			if old then limbCache.tails[old] = nil end
			limbCache.tailSlot,limbCache.tailKeys[slot],limbCache.tails[c] = slot,c,out
		end
		return out
	end

	local function coordCmp(a: Coord, b: Coord): number
		if a == b then return 0 end
		local al = #a
		local bl = #b
		if al ~= bl then
			return if al > bl then 1 else -1
		end
		if al >= 64 and R.data[a] and R.data[b] then return R.compare(R.data[a],R.data[b]) end
		if al >= 64 then
			if limbCache.partner[a] == b then return limbCache.order[a] end
			if limbCache.partner[b] == a then return -limbCache.order[b] end
		end
		for i = al, 1, -1 do
			local av, bv = a[i], b[i]
			if av ~= bv or i == 1 then
				local result = if av == bv then 0 elseif av > bv then 1 else -1
				if al <= 4096 and al - i >= 63 and tisfrozen(a) and tisfrozen(b) then
					limbCache.compare(a, b, result)
				end
				return result
			end
		end
		return 0
	end

	local function coordEqual(a: Coord, b: Coord): boolean
		if a == b then return true end
		local len = #a
		if len ~= #b then return false end
		if len >= 64 then return coordCmp(a, b) == 0 end
		for i = len, 1, -1 do
			if a[i] ~= b[i] then return false end
		end
		return true
	end

	local function coordAddOne(c: Coord): (Coord, boolean)
		local len = #c
		if len == 0 then return COORD_1, false end
		if len == 1 then
			local current = c[1]
			local nextValue = current + 1
			if nextValue <= MAX_SAFE_INTEGER then return coordDirect(nextValue), false end
			-- Crossing 2^53-1 must advance into the recursive coordinate domain
			-- instead of rounding back to the same direct f64 integer.
			local logSum = log10(current) + log1pStable(1 / current) / LN10
			return freezeOwnedCoord({logSum, 1}), true
		end
		if len == 2 and c[2] == 1 then
			-- C({m,1}) = 10^m. Adding one is log10(10^m + 1).
			local m = c[1]
			local correction = if m > 20 then 0 else log1pStable(10 ^ (-m)) / LN10
			if correction == 0 then return c, true end
			if m + correction == m then return c, true end
			return freezeOwnedCoord({m + correction, 1}), true
		end
		return c, true
	end

	local function coordSubOne(c: Coord): (Coord, boolean)
		local len = #c
		if len == 0 then return EMPTY_COORD, false end
		if len == 1 then
			local current = c[1]
			local n = current - 1
			if n <= 0 then return EMPTY_COORD, false end
			return coordDirect(n), false
		end
		if len == 2 and c[2] == 1 then
			-- C({m,1}) - 1, evaluated in log space. coordAddOne() uses this
			-- depth-1 representation when a direct coordinate crosses 2^53-1.
			-- At that exact bridge log10(MAX_SAFE_INTEGER + 1) rounds to the
			-- same f64 as log10(MAX_SAFE_INTEGER), so normal log-space subtraction
			-- cannot recover the predecessor. Recognize the bridge explicitly and
			-- return the exact largest safe direct coordinate.
			local m = c[1]
			local bridgeTolerance = max(1, abs(LOG10_MAX_SAFE_INTEGER)) * FLOAT_EPSILON * 4
			if abs(m - LOG10_MAX_SAFE_INTEGER) <= bridgeTolerance then
				return coordDirect(MAX_SAFE_INTEGER), true
			end
			if m > 20 then return c, true end
			local ratio = 10 ^ (-m)
			if ratio >= 1 then return EMPTY_COORD, true end
			local logDiff = m + log1pStable(-ratio) / LN10
			if logDiff <= 0 or isNan(logDiff) then return EMPTY_COORD, true end
			return coordCanonicalizeOwned({logDiff, 1}, 2), true
		end
		return c, true
	end

	local function coordAddSmall(c: Coord, amount: number): (Coord, boolean)
		if amount <= 0 then return c, false end
		local len = #c
		if len == 0 then
			return coordDirect(amount), amount > MAX_SAFE_INTEGER
		end
		if len == 1 then
			local sum = c[1] + amount
			if sum < HUGE then
				return coordDirect(sum), sum > MAX_SAFE_INTEGER
			end
		elseif len == 2 and c[2] == 1 then
			-- C({m,1}) = 10^m. Add a native amount in log space so layer shifts
			-- just above the exact-integer boundary keep progressing.
			local logAmount = log10(amount)
			local hi = max(c[1], logAmount)
			local lo = min(c[1], logAmount)
			local logSum = hi + log1pStable(10 ^ (lo - hi)) / LN10
			if logSum == c[1] then return c, true end
			return freezeOwnedCoord({logSum, 1}), true
		end
		-- A finite native amount is negligible compared with deeper recursive
		-- coordinates at the retained precision. Preserve order and mark the loss.
		return c, true
	end

	local function coordSubSmall(c: Coord, amount: number): (Coord, boolean)
		if amount <= 0 then return c, false end
		local len = #c
		if len == 0 then return EMPTY_COORD, false end
		if len == 1 then
			local n = c[1] - amount
			if n <= 0 then return EMPTY_COORD, false end
			return coordDirect(n), false
		elseif len == 2 and c[2] == 1 then
			local logAmount = log10(amount)
			if logAmount > c[1] then return EMPTY_COORD, true end
			local ratio = 10 ^ (logAmount - c[1])
			if ratio >= 1 then return EMPTY_COORD, true end
			if ratio == 0 then return c, true end
			local logDiff = c[1] + log1pStable(-ratio) / LN10
			if isNan(logDiff) or logDiff <= 0 then return EMPTY_COORD, true end
			return coordCanonicalizeOwned({logDiff, 1}, 2), true
		end
		return c, true
	end

	local function coordPrepend(magnitude: number, depthCoord: Coord): Coord
		local depthLen = #depthCoord
		if depthLen == 0 then return coordFromNumber(magnitude) end
		if depthLen == 1 then
			local collapsed = collapseCoordPair(abs(magnitude), depthCoord[1])
			if collapsed ~= nil then return coordDirect(collapsed) end
		end

		if R.data[depthCoord] then
			local full = depthLen >= min(policy.limit or R.cap,R.cap)
			if full and depthCoord[1] >= abs(magnitude) then return depthCoord end
			return R.join(abs(magnitude),1,depthCoord,if full then 1 else 0)
		end
		if depthLen >= (policy.limit or HUGE) then
			if depthCoord[1] >= abs(magnitude) then return depthCoord end
			local out: Coord = tcreate(depthLen) :: Coord
			table.move(depthCoord, 1, depthLen, 1, out)
			out[1] = max(out[1], abs(magnitude))
			return freezeOwnedCoord(out)
		end

		local out: Coord = tcreate(depthLen + 1) :: Coord
		out[1] = abs(magnitude)
		table.move(depthCoord, 1, depthLen, 2, out)
		return freezeOwnedCoord(out)
	end

	local function sanitizeIntegerOptionKernel(value: number?, fallback: number, low: number, high: number): number
		if value == nil or typeof_(value) ~= "number" or isNan(value) or isInf(value) then
			return fallback
		end
		return clamp(floor(value), low, high)
	end
	local sanitizeIntegerOption: typeof(sanitizeIntegerOptionKernel)
	sanitizeIntegerOption = sanitizeIntegerOptionKernel

	local function sanitizePlaces(value: number?, fallback: number): number
		return sanitizeIntegerOption(value, fallback, 1, 15)
	end

	local function sanitizeFormatBudget(value: number?): number
		return sanitizeIntegerOption(value, ApexNum.DEFAULT_MAX_FORMAT_CHARS, 4, 4096)
	end

	local function coordToText(c: Coord, places: number?): string
		local len = #c
		if len == 0 then return "0" end
		local p = sanitizePlaces(places, 6)
		local pattern = "%." .. tostring_(p) .. "g"

		if len == 1 then
			local n = c[1]
			if n == floor(n) and n <= MAX_SAFE_INTEGER then
				return sformat("%.0f", n)
			end
			local text = sformat(pattern, n)
			return (sgsub(text, "e%+", "e"))
		end

		if R.data[c] then return R.encode(c) end
		local parts = tcreate(len)
		for i = 1, len do
			local v = c[i]
			if v == floor(v) and v <= MAX_SAFE_INTEGER then
				parts[i] = sformat("%.0f", v)
			else
				parts[i] = sgsub(sformat(pattern, v), "e%+", "e")
			end
		end
		return "R[" .. tconcat(parts, ",") .. "]"
	end
	return {COORD_1 = COORD_1, COORD_2 = COORD_2, EMPTY_COORD = EMPTY_COORD, R = R, coordCmp = coordCmp, coordEqual = coordEqual, coordFromNumber = coordFromNumber, coordIsZero = coordIsZero, coordToNumber = coordToNumber, isInf = isInf, isNan = isNan, k_SMALL_COORDS = SMALL_COORDS, k_collapseCoordPair = collapseCoordPair, k_compressionApproxFlag = compressionApproxFlag, k_coordAddOne = coordAddOne, k_coordAddSmall = coordAddSmall, k_coordCanonicalizeOwned = coordCanonicalizeOwned, k_coordDirect = coordDirect, k_coordPrepend = coordPrepend, k_coordSanitize = coordSanitize, k_coordSubOne = coordSubOne, k_coordSubSmall = coordSubSmall, k_coordToText = coordToText, k_dynamicCoords = dynamicCoords, k_expMinusOne = expMinusOne, limbCache = limbCache, log1pStable = log1pStable, sanitizeFormatBudget = sanitizeFormatBudget, sanitizeIntegerOption = sanitizeIntegerOption, sanitizePlaces = sanitizePlaces, trim = trim}
end
