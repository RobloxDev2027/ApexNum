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
	CONTINUOUS_EPSILON: number,
	COORD_1: Coord,
	EMPTY_COORD: Coord,
	EXP_LIMIT: number,
	HUGE: typeof(math.huge),
	MAX_PARSE_COORD_LIMBS: number,
	MAX_SAFE_INTEGER: number,
	R: any,
	VALUE_MT: any,
	abs: typeof(math.abs),
	band: typeof(bit32.band),
	ceil: typeof(math.ceil),
	coerce: (Input)->Value,
	coordEqual: (Coord,Coord)->boolean,
	floor: typeof(math.floor),
	fromNumber: (value: number) -> Value,
	isApexValue: (any)->boolean,
	isNan: (number)->boolean,
	k_collapseCoordPair: (number,number)->number?,
	k_coordDirect: (number)->Coord,
	makeInfinity: (sign: number) -> Value,
	makeNaN: () -> Value,
	makeRawTrusted: (number,number,number,Coord?,Coord?,Coord?,number?)->Value,
	min: typeof(math.min),
	policy: {limit:number?},
	typeof_: typeof(typeof)
}): {}
	local ApexNum = imports.ApexNum
	local CONTINUOUS_EPSILON = imports.CONTINUOUS_EPSILON
	local COORD_1 = imports.COORD_1
	local EMPTY_COORD = imports.EMPTY_COORD
	local EXP_LIMIT = imports.EXP_LIMIT
	local HUGE = imports.HUGE
	local MAX_PARSE_COORD_LIMBS = imports.MAX_PARSE_COORD_LIMBS
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local R = imports.R
	local VALUE_MT = imports.VALUE_MT
	local abs = imports.abs
	local band = imports.band
	local ceil = imports.ceil
	local coerce = imports.coerce
	local coordEqual = imports.coordEqual
	local floor = imports.floor
	local fromNumber = imports.fromNumber
	local isApexValue = imports.isApexValue
	local isNan = imports.isNan
	local __k_collapseCoordPair = imports.k_collapseCoordPair
	local __k_coordDirect = imports.k_coordDirect
	local makeInfinity = imports.makeInfinity
	local makeNaN = imports.makeNaN
	local makeRawTrusted = imports.makeRawTrusted
	local min = imports.min
	local policy = imports.policy
	local typeof_ = imports.typeof_
	local collapseCoordPair = __k_collapseCoordPair
	local coordDirect = __k_coordDirect
	-- Binary v2. The leading byte selects a complete layout, never a Lua table dump.
	do
		local Binary = {VERSION=2}
		local create,read,write = buffer.create,buffer.readu8,buffer.writeu8
		local function widthKernel(n: number): number
			if n < 128 then return 1 end
			if n < 16384 then return 2 end
			if n < 2097152 then return 3 end
			if n < 268435456 then return 4 end
			if n < 34359738368 then return 5 end
			if n < 4398046511104 then return 6 end
			if n < 562949953421312 then return 7 end
			return 8
		end
		local width: typeof(widthKernel)
		width = widthKernel
		local function uintKernel(b: buffer,i: number,n: number): number
			while n >= 128 do
				write(b,i,128+n%128)
				n = floor(n/128)
				i += 1
			end
			write(b,i,n)
			return i+1
		end
		local uint: typeof(uintKernel)
		uint = uintKernel
		local function getUint(b: buffer,i: number): (number,number)
			local n,scale = 0,1
			for k=1,8 do
				local v = read(b,i)
				i += 1
				if k == 8 and v > 15 then error("integer overflow") end
				n += (v%128)*scale
				if v < 128 then
					if k > 1 and v == 0 then error("overlong integer") end
					return n,i
				end
				scale *= 128
			end
			error("invalid integer")
		end
		local function sizeKernel(n: number): number
			if n == MAX_SAFE_INTEGER or (n < 253 and n == floor(n)) then return 1 end
			return if n <= MAX_SAFE_INTEGER and n == floor(n) then 1+width(n) else 9
		end
		local size: typeof(sizeKernel)
		size = sizeKernel
		local put: (b: buffer,i: number,n: number) -> number
		put = function(b: buffer,i: number,n: number): number
			if n == MAX_SAFE_INTEGER then write(b,i,253); return i+1 end
			if n == floor(n) and n <= MAX_SAFE_INTEGER then
				if n < 253 then write(b,i,n); return i+1 end
				write(b,i,254)
				return uint(b,i+1,n)
			end
			write(b,i,255)
			buffer.writef64(b,i+1,n)
			return i+9
		end
		local function get(b: buffer,i: number): (number,number)
			local tag = read(b,i)
			if tag < 253 then return tag,i+1 end
			if tag == 253 then return MAX_SAFE_INTEGER,i+1 end
			if tag == 254 then
				local n,j = getUint(b,i+1)
				if n < 253 or n == MAX_SAFE_INTEGER then error("noncanonical integer") end
				return n,j
			end
			local n = buffer.readf64(b,i+1)
			if not (n >= 0 and n < HUGE) or (n <= MAX_SAFE_INTEGER and n == floor(n)) then error("invalid float") end
			return n,i+9
		end

		-- Dense records carry individual numbers. Runs carry lengths, never expanded indices.
		local function coordSize(c: Coord,legacy: boolean?): (number,number)
			local t = R.data[c]
			local bytes = 0
			if t then
				if #t/2 > R.maxRuns then error("too many runs") end
				bytes = width(#t+1)
				for j=2,#t,2 do bytes += size(t[j-1])+width(t[j]-(t[j-2] or 0)) end
			else
				if #c > MAX_PARSE_COORD_LIMBS then error("dense limit") end
				bytes = width(#c*2)
				local peak,previous,step = 0,0,0
				local runBytes,nruns,start = 0,0,1
				local adaptive = not legacy and #c>=3 and #c<=65536
				for j=1,#c do
					local v = c[j]
					if step < HUGE then
						local diff = v-previous
						if diff < 0 then step = HUGE elseif diff > step then step = diff end
						previous = v
					end
					local cost = size(v)
					bytes += cost
					if adaptive and (j==#c or c[j+1]~=v) then
						runBytes += cost+width(j-start+1)
						start,nruns = j+1,nruns+1
					end
					if v ~= floor(v) or v > 4294967295 then peak = HUGE elseif v > peak then peak = v end
				end
				local mode = 0
				if adaptive and nruns>0 then
					runBytes += width(2*nruns+1)
					if runBytes<bytes then bytes,mode = runBytes,-nruns end
				end
				if peak > 0 and peak < HUGE and #c >= 32 then
					local bits = 32-bit32.countlz(peak)
					local packed = 2+width(#c)+ceil(bits*#c/8)
					-- Widths 33..64 store unsigned successive differences starting at zero.
					if not legacy and step < peak then
						local delta = 32-bit32.countlz(step)
						local small = 2+width(#c)+ceil(delta*#c/8)
						if small < packed and small < bytes then return small,32+delta end
					end
					if packed < bytes then return packed,bits end
				end
				return bytes,mode
			end
			return bytes,0
		end
		local function writeCoord(b: buffer,i: number,c: Coord,bits: number): number
			if bits<0 then
				i = uint(b,i,1-2*bits)
				local start = 1
				for j=1,#c do
					if j==#c or c[j+1]~=c[j] then
						i = uint(b,put(b,i,c[j]),j-start+1)
						start = j+1
					end
				end
				return i
			end
			if bits > 0 then
				write(b,i,1)
				write(b,i+1,bits)
				i = uint(b,i+2,#c)
				local offset = i*8
				if bits > 32 then
					bits -= 32
					local previous = 0
					for j=1,#c do
						local v = c[j]
						buffer.writebits(b,offset,bits,v-previous)
						previous = v
						offset += bits
					end
					return ceil(offset/8)
				end
				for j=1,#c do
					buffer.writebits(b,offset,bits,c[j])
					offset += bits
				end
				return ceil(offset/8)
			end
			local t = R.data[c]
			if t then
				i = uint(b,i,#t+1)
				for j=2,#t,2 do
					i = put(b,i,t[j-1])
					i = uint(b,i,t[j]-(t[j-2] or 0))
				end
			else
				i = uint(b,i,#c*2)
				for j=1,#c do i = put(b,i,c[j]) end
			end
			return i
		end
		local function readCoord(b: buffer,i: number): (Coord,number)
			local code,j = getUint(b,i)
			local n = floor(code/2)
			local limit = min(policy.limit or R.cap,R.cap)
			if code == 1 then
				local bits = read(b,j)
				local delta = bits > 32
				if delta then bits -= 32 end
				n,j = getUint(b,j+1)
				if bits < 1 or bits > 32 or n < 32 or n > min(limit,MAX_PARSE_COORD_LIMBS) then error("invalid bit width or length") end
				local finish = j+ceil(n*bits/8)
				if finish > buffer.len(b) then error("truncated packed coordinate") end
				local offset = j*8
				local t = table.create(n) :: Coord
				local peak = 0
				for k=1,n do
					local v = buffer.readbits(b,offset,bits)
					if v > peak then peak = v end
					if delta and k > 1 then
						v += t[k-1]
						if v > 4294967295 then error("delta overflow") end
					end
					t[k] = v
					offset += bits
				end
				if delta and ceil(n*(32-bit32.countlz(t[n]))/8) <= ceil(n*bits/8) then error("redundant deltas") end
				local pad = finish*8-offset
				if pad > 0 and buffer.readbits(b,offset,pad) ~= 0 then error("padding") end
				if 32-bit32.countlz(peak) ~= bits or t[n] == 0 or collapseCoordPair(t[n-1],t[n]) ~= nil then error("invalid packed coordinate") end
				return table.freeze(t),finish
			end
			if n > limit or n > buffer.len(b)-j then error("coordinate size") end
			local v: number
			if code%2 == 0 then
				if n == 0 then return EMPTY_COORD,j end
				if n > MAX_PARSE_COORD_LIMBS then error("dense limit") end
				local t = table.create(n) :: Coord
				for k=1,n do v,j = get(b,j); t[k] = v end
				if v == 0 or v > MAX_SAFE_INTEGER or v ~= floor(v) then error("bad tail") end
				if n == 1 then return coordDirect(v),j end
				if collapseCoordPair(t[n-1],v) ~= nil then error("reducible tail") end
				return table.freeze(t),j
			end
			if n == 0 or n > R.maxRuns or n*2 > buffer.len(b)-j then error("run count") end
			local t: {number} = table.create(n*2,0)
			local total,k = 0,0
			for r=1,n do
				v,j = get(b,j)
				k,j = getUint(b,j)
				if v == t[2*r-3] or k == 0 or k > limit-total then error("bad run") end
				total += k
				t[r*2-1],t[r*2] = v,total
			end
			if total < 3 or v == 0 or v > MAX_SAFE_INTEGER or v ~= floor(v) then error("bad run tail") end
			local seed = if k > 1 then v else t[2*n-3]
			if collapseCoordPair(seed,v) ~= nil then error("reducible run") end
			if total<64 then return assert(R.finish(t)),j end
			return R.view(t),j
		end

		local function one(n: number): buffer
			local b = create(1)
			write(b,0,n)
			return b
		end
		-- Fixed-width integers use a length-specific tag so a truncated packet cannot change its value.
		local function octets(n: number): number
			if n < 256 then return 1 end
			if n < 65536 then return 2 end
			if n < 16777216 then return 3 end
			if n < 4294967296 then return 4 end
			if n < 1099511627776 then return 5 end
			if n < 281474976710656 then return 6 end
			return 7
		end
		local function fixed(n: number): buffer
			local v = abs(n)
			local k = octets(v)
			local b = create(k+1)
			write(b,0,(if n < 0 then 246 else 239)+k)
			if k <= 4 then
				buffer.writebits(b,8,8*k,v)
			else
				buffer.writeu32(b,1,v%4294967296)
				buffer.writebits(b,40,8*k-32,floor(v/4294967296))
			end
			return b
		end
		local function shortFloat(n: number): buffer?
			local f,e = math.frexp(n)
			if f*16777216 ~= floor(f*16777216) or e > 128 then return nil end
			local b = create(5)
			write(b,0,if n < 0 then 198 else 197)
			buffer.writef32(b,1,n)
			if buffer.readf32(b,1) == n then return b end
			return nil
		end
		local function integerKernel(n: number,legacy: boolean?): buffer
			if n >= 0 and n <= 127 then return one(n) end
			if n < 0 and n >= -64 then return one(127-n) end
			if not legacy then return fixed(n) end
			local b = create(1+width(abs(n)))
			write(b,0,if n < 0 then 193 else 192)
			uint(b,1,abs(n))
			return b
		end
		local integer: typeof(integerKernel)
		integer = integerKernel
		local function encode(x: Value,legacy: boolean?): buffer
			local m = x.Mag
			if m ~= m then return one(196) end
			if m == HUGE then return one(if x.Sign < 0 then 195 else 194) end
			local l,r,h = x.Layer,x.Rank,x.Count
			local flags = x.Flags+(if x.Sign < 0 then 4 else 0)
			if #r == 0 and #l == 0 then
				if x.Flags == 0 and m == floor(m) then return integer(m*x.Sign,legacy) end
				if not legacy and x.Flags == 0 then
					local small = shortFloat(m*x.Sign)
					if small then return small end
				end
				local b = create(1+size(m))
				write(b,0,200+flags)
				put(b,1,m)
				return b
			end
			if not legacy and #r == 0 then
				if l == COORD_1 or (#l == 1 and l[1] == 1) then
					local b = create(1+size(m))
					write(b,0,216+flags)
					put(b,1,m)
					return b
				end
				local bytes,bits = coordSize(l,legacy)
				local b = create(1+size(m)+bytes)
				write(b,0,224+flags)
				writeCoord(b,put(b,1,m),l,bits)
				return b
			end
			local sameRank = #r > 0 and coordEqual(r,l)
			local sameCount = #h > 0 and coordEqual(h,r)
			local sameLayer = not sameCount and #h > 0 and coordEqual(h,l)
			local shape = (if sameRank then 1 else 0)+(if sameCount then 2 elseif sameLayer then 4 else 0)+(if x.Phase ~= 0 then 8 else 0)
			local ls,lb = coordSize(l,legacy)
			if not legacy and shape == 3 then
				local b = create(1+size(m)+ls)
				write(b,0,232+flags)
				writeCoord(b,put(b,1,m),l,lb)
				return b
			end
			local rs,rb,hs,hb = 0,0,0,0
			if not sameRank then rs,rb = coordSize(r,legacy) end
			if not sameCount and not sameLayer then hs,hb = coordSize(h,legacy) end
			local bytes = 2+size(m)+ls+rs+hs
			if x.Phase ~= 0 then bytes += 8 end
			local b = create(bytes)
			write(b,0,208+flags)
			write(b,1,shape)
			local i = put(b,2,m)
			if x.Phase ~= 0 then buffer.writef64(b,i,x.Phase); i += 8 end
			i = writeCoord(b,i,l,lb)
			if not sameRank then i = writeCoord(b,i,r,rb) end
			if not sameCount and not sameLayer then i = writeCoord(b,i,h,hb) end
			assert(i==bytes)
			return b
		end
		local function pack(value: Input,legacy: boolean?): (buffer?,string?)
			local kind=typeof_(value)
			if kind~="number" and kind~="string" and kind~="table" then return nil,"invalid-value" end
			if type(value) == "number" and abs(value) <= MAX_SAFE_INTEGER and value == floor(value) then return integer(value,legacy),nil end
			if kind=="table" and (getmetatable(value :: any)~=VALUE_MT or not isApexValue(value)) then return nil,"invalid-value" end
			local x = coerce(value)
			if type(value) == "string" and isNan(x.Mag) and value ~= "NaN" then return nil,"invalid-text" end
			local valid,reason = ApexNum.validate(x,true)
			if not valid then return nil,reason end
			local ok,b = pcall(encode,x,legacy)
			if not ok then return nil,"unsupported-value" end
			return b,nil
		end
		function Binary.pack(value: Input): (buffer?,string?)
			-- Numeric inputs already carry their own type. Avoid an intermediate Value.
			if type(value) == "number" then
				local v = abs(value)
				if v <= MAX_SAFE_INTEGER and value == floor(value) then
					if value >= -64 and value <= 127 then
						local b = create(1)
						write(b,0,if value < 0 then 127-value else value)
						return b,nil
					end
					if v < 256 then
						local b = create(2)
						write(b,0,if value < 0 then 247 else 240)
						write(b,1,v)
						return b,nil
					end
					return fixed(value),nil
				end
				if v >= 1 and v < EXP_LIMIT then
					local small = shortFloat(value)
					if small then return small,nil end
					local b = create(10)
					write(b,0,if value < 0 then 204 else 200)
					write(b,1,255)
					buffer.writef64(b,2,v)
					return b,nil
				end
			end
			return pack(value,false)
		end
		function Binary.packV1(value: Input): (buffer?,string?)
			return pack(value,true)
		end
		local function decode(b: buffer): Value
			local tag = read(b,0)
			local length = buffer.len(b)
			if tag < 192 or tag >= 194 and tag <= 196 then
				if length ~= 1 then error("trailing bytes") end
				if tag < 128 then return fromNumber(tag) end
				if tag < 192 then return fromNumber(127-tag) end
				if tag == 196 then return makeNaN() end
				return makeInfinity(if tag == 194 then 1 else -1)
			end
			if tag <= 193 then
				local n,i = getUint(b,1)
				if i ~= length or n <= (if tag == 192 then 127 else 64) then error("invalid integer") end
				return fromNumber(if tag == 192 then n else -n)
			end
			if tag == 197 or tag == 198 then
				if length ~= 5 then error("float length") end
				local v = buffer.readf32(b,1)
				if not ((if tag == 197 then v else -v) >= 1) or v == floor(v) then error("float value") end
				return fromNumber(v)
			end
			if tag >= 240 and tag <= 253 then
				local k = tag-(if tag < 247 then 239 else 246)
				if length ~= k+1 then error("integer length") end
				local v = if k <= 4 then buffer.readbits(b,8,k*8) else buffer.readu32(b,1)+buffer.readbits(b,40,k*8-32)*4294967296
				if v > MAX_SAFE_INTEGER or v <= (if tag < 247 then 127 else 64) or octets(v) ~= k then error("integer range") end
				return fromNumber(if tag < 247 then v else -v)
			end
			if tag >= 216 and tag <= 239 then
				local m,i = get(b,1)
				local c = COORD_1
				if tag >= 224 then
					c,i = readCoord(b,i)
					if #c == 0 or (tag < 232 and #c == 1 and c[1] == 1) then error("coordinate") end
				elseif (policy.limit or R.cap) < 1 then error("depth") end
				if i ~= length then error("trailing bytes") end
				if tag < 232 then
					return makeRawTrusted(if tag%8 >= 4 then -1 else 1,tag%4,m,c,EMPTY_COORD,EMPTY_COORD,0)
				end
				local other = if tag >= 232 then c else EMPTY_COORD
				local x = makeRawTrusted(if tag%8 >= 4 then -1 else 1,tag%4,m,c,other,other,0)
				if not ApexNum.validate(x,false) then error("invalid value") end
				return x
			end
			if tag < 200 or tag >= 216 then error("unknown tag") end
			local deep = tag >= 208
			local shape = if deep then read(b,1) else 0
			if shape >= 16 or band(shape,6) == 6 then error("invalid layout") end
			local m,i = get(b,if deep then 2 else 1)
			local phase = 0
			if shape >= 8 then
				phase = buffer.readf64(b,i)
				if not (phase >= CONTINUOUS_EPSILON and 1-phase >= CONTINUOUS_EPSILON) then error("invalid phase") end
				i += 8
			end
			local l,r,h = EMPTY_COORD,EMPTY_COORD,EMPTY_COORD
			if deep then
				l,i = readCoord(b,i)
				if band(shape,1) ~= 0 then r = l else r,i = readCoord(b,i) end
				if band(shape,2) ~= 0 then h = r elseif band(shape,4) ~= 0 then h = l else h,i = readCoord(b,i) end
				if #r == 0 and #l == 0 then error("missing coordinates") end
				if (#r > 0 and coordEqual(r,l)) ~= (band(shape,1) ~= 0) then error("rank alias") end
				local expected = if #h == 0 then 0 elseif coordEqual(h,r) then 2 elseif coordEqual(h,l) then 4 else 0
				if band(shape,6) ~= expected then error("count alias") end
			elseif tag%4 == 0 and m == floor(m) then error("wrong integer tag") end
			if i ~= length then error("trailing bytes") end
			local x = makeRawTrusted(if tag%8 >= 4 then -1 else 1,tag%4,m,l,r,h,phase)
			if not ApexNum.validate(x,false) then error("invalid value") end
			return x
		end
		function Binary.unpack(b: buffer): (Value?,string?)
			if typeof_(b) ~= "buffer" or buffer.len(b) == 0 then return nil,"invalid-buffer" end
			local ok,x = pcall(decode,b)
			if not ok then return nil,"invalid-record" end
			return x,nil
		end
		ApexNum.Binary = table.freeze(Binary)
		ApexNum.toBuffer = Binary.pack
		ApexNum.fromBuffer = Binary.unpack
	end
	return {}
end
