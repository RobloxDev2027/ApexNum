--!strict
--!optimize 2
--!native

local Types = require("./Types")
type DecimalInput = Types.DecimalInput
type Fraction = Types.Fraction
type RationalInput = Types.RationalInput

-- Component installer
return function(imports: {
	ApexNum: any
}): {}
	local ApexNum = imports.ApexNum
	-- Exact finite decimals, isolated from the existing layered AP3 representation.
	do
		local function productCache()
			type Entry = {key:string,value:string,size:number}
			local index: {[string]:string} = {}
			local queue: {[number]:Entry} = {}
			local head,count,bytes = 1,0,0
			local slots,limit,on,stats = 64,131072,false,false
			local hits,misses,evicted,rejected,elapsed = 0,0,0,0,0
			local C = {}
			local function pop()
				local entry = queue[head]
				index[entry.key],queue[head] = nil,nil
				head = head%slots+1
				count -= 1
				bytes -= entry.size
				if stats then evicted += 1 end
			end
			function C.trim(target: number?)
				local n = target or 0
				assert(n>=0 and n<=4096 and n%1==0,"invalid entry target")
				local start = if stats then os.clock() else 0
				while count>n do pop() end
				if stats then elapsed += os.clock()-start end
			end
			function C.clear()
				C.trim(0)
				index,queue,head = {},{},1
			end
			C.invalidate = C.clear
			function C.disable() on = false; C.clear() end
			function C.enable() on = true end
			function C.resetStats() hits,misses,evicted,rejected,elapsed = 0,0,0,0,0 end
			function C.configure(n:number,b:number,track:boolean?)
				assert(n>=1 and n<=4096 and n%1==0 and b>=256 and b<=8388608 and b%1==0,"invalid cache budget")
				C.clear()
				slots,limit,stats = n,b,track==true
				C.resetStats()
			end
			function C.getStats()
				return {Enabled=on,Tracking=stats,MaxEntries=slots,MaxBytes=limit,Entries=count,EstimatedBytes=bytes,Hits=hits,Misses=misses,
					HitRate=hits/math.max(1,hits+misses),Evictions=evicted,Rejected=rejected,MaintenanceSeconds=elapsed}
			end
			local function lookup(a:string,b:string): (string?,string?)
				if not on or #a+#b<96 then return nil,nil end
				if #a+#b>8192 or #a+#b+160>limit then
					if stats then rejected += 1 end
					return nil,nil
				end
				local key = tostring(#a)..":"..a..b
				local result = index[key]
				if stats then if result then hits += 1 else misses += 1 end end
				return result,key
			end
			local function admit(key:string,v:string)
				local size = #key+#v+160
				if size>limit then if stats then rejected += 1 end; return end
				local start = if stats then os.clock() else 0
				while count>=slots or bytes+size>limit do pop() end
				queue[(head+count-1)%slots+1] = {key=key,value=v,size=size}
				index[key] = v
				count += 1
				bytes += size
				if stats then elapsed += os.clock()-start end
			end
			return table.freeze(C),lookup,admit
		end

		local function installExact(LIMIT:number,work:number?)
			local WORK = work or 2000000
			assert(LIMIT>=10000 and LIMIT<=100000 and LIMIT%1==0 and WORK>=1 and WORK<=16000000 and WORK%1==0,"invalid precision budget")
			local cache,lookup,admit = productCache()
			local Exact = {}
			type DecimalInput = string | number
			type Digits = {number}
			local BASE, WIDTH = 10000000, 7
			Exact.VERSION = 3
			Exact.KARATSUBA_THRESHOLD = 48
			Exact.MAX_DIGITS = LIMIT
			Exact.MAX_LIMB_PRODUCTS = WORK
			local strip: (s: string) -> string
			strip = function(s: string): string
				if #s > 0 and string.byte(s,1) ~= 48 then return s end
				local i = string.find(s, "[1-9]")
				return if i then string.sub(s, i) else "0"
			end
			local function guard(n: number)
				assert(n <= LIMIT, "Exact digit limit exceeded")
			end
			-- A single byte scan avoids the quadratic suffix-pattern search on long
			-- zero runs. Canonicalization only examines trailing zeros for decimals.
			local function trimScale(digits: string, scale: number): (string, number)
				if scale <= 0 then return digits, scale end
				local last = #digits
				local stop = math.max(0, last - scale)
				while last > stop and string.byte(digits, last) == 48 do last -= 1 end
				if last == #digits then return digits, scale end
				return string.sub(digits, 1, last), scale - (#digits - last)
			end
			local function parse(value: DecimalInput): (number, string, number)
				if type(value) == "number" then
					assert(value == value and math.abs(value) <= 9007199254740991 and value == math.floor(value), "Exact numbers must be safe integers; use decimal strings")
					if value == 0 then return 0, "0", 0 end
					return if value < 0 then -1 else 1, tostring(math.abs(value)), 0
				end
				assert(type(value) == "string", "Expected decimal string or safe integer")
				local text = value
				local n = #text
				assert(n > 0 and n <= LIMIT + 32, "Invalid exact input length")
				local sign, first = 1, 1
				local lead = string.byte(text, 1)
				if lead == 45 then sign, first = -1, 2 elseif lead == 43 then first = 2 end
				-- Integer-only input can be validated by a linear native pattern scan.
				-- No tonumber conversion of the complete coefficient.
				if first <= n and not string.find(text, "[^0-9]", first) then
					guard(n - first + 1)
					if lead >= 49 and lead <= 57 then return 1,text,0 end
					local nonzero = string.find(text, "[1-9]", first)
					if not nonzero then return 0, "0", 0 end
					return sign, if nonzero == 1 then text else string.sub(text, nonzero), 0
				end
				local point, expPos, digitCount, firstNonzero = 0, n + 1, 0, 0
				for i = first, n do
					local c = string.byte(text, i)
					if c >= 48 and c <= 57 then
						digitCount += 1
						if c ~= 48 and firstNonzero == 0 then firstNonzero = i end
					elseif c == 46 and point == 0 then point = i
					elseif c == 69 or c == 101 then expPos = i; break
					else error("Invalid exact decimal", 2) end
				end
				assert(digitCount > 0, "Invalid exact decimal")
				guard(digitCount)
				local exponent = 0
				if expPos <= n then
					local pos, polarity = expPos + 1, 1
					local c = string.byte(text, pos)
					if c == 45 then polarity, pos = -1, pos + 1 elseif c == 43 then pos += 1 end
					assert(pos <= n, "Invalid exact exponent")
					for i = pos, n do
						local b = string.byte(text, i)
						assert(b >= 48 and b <= 57, "Invalid exact exponent")
						exponent = exponent * 10 + b - 48
						assert(exponent <= LIMIT, "Exact exponent limit exceeded")
					end
					exponent *= polarity
				end
				if firstNonzero == 0 then return 0, "0", 0 end
				local scale = (if point > 0 then expPos - point - 1 else 0) - exponent
				local digits
				if point > firstNonzero then
					digits = string.sub(text, firstNonzero, point - 1) .. string.sub(text, point + 1, expPos - 1)
				else
					digits = string.sub(text, firstNonzero, expPos - 1)
				end
				if scale < 0 then
					guard(#digits - scale)
					digits ..= string.rep("0", -scale)
					scale = 0
				end
				digits, scale = trimScale(digits, scale)
				guard(math.max(#digits, scale + 1))
				return sign, digits, scale
			end
			local function render(sign: number, digits: string, scale: number): string
				digits = strip(digits)
				if digits == "0" then return "0" end
				digits, scale = trimScale(digits, scale)
				guard(math.max(#digits, scale + 1))
				if scale > 0 then
					local point = #digits - scale
					if point <= 0 then digits = "0." .. string.rep("0", -point) .. digits
					else digits = string.sub(digits, 1, point) .. "." .. string.sub(digits, point + 1) end
				end
				return if sign < 0 then "-" .. digits else digits
			end
			local function limbs(digits: string): Digits
				local out = table.create(math.ceil(#digits / WIDTH)) :: Digits
				local i = #digits
				while i >= 7 do
					local a,b,c,d,e,f,g = string.byte(digits,i-6,i)
					out[#out+1] = a*1000000+b*100000+c*10000+d*1000+e*100+f*10+g-53333328
					i -= 7
				end
				if i > 0 then out[#out+1] = tonumber(string.sub(digits,1,i)) :: number end
				return out
			end
			local function encode(a: Digits): string
				local n = #a
				while n > 1 and a[n] == 0 do n -= 1 end
				if n <= 1 then return tostring(a[1] or 0) end
				local out = table.create(1+math.ceil((n-1)/4))
				out[1] = tostring(a[n])
				local i = n-1
				while i >= 4 do
					out[#out+1] = string.format("%07d%07d%07d%07d",a[i],a[i-1],a[i-2],a[i-3])
					i -= 4
				end
				for j=i,1,-1 do out[#out+1] = string.format("%07d",a[j]) end
				return table.concat(out)
			end
			local function compare(a: string, b: string): number
				if #a ~= #b then return if #a < #b then -1 else 1 end
				return if a == b then 0 elseif a < b then -1 else 1
			end
			-- Carry/borrow over a single 7-digit limb. Most increments preserve the
			-- untouched prefix as a string, avoiding full limb decode/encode.
			local function offsetSmall(a: string, delta: number): string
				local stop = #a
				local parts = {}
				while stop > 0 and delta ~= 0 do
					local first = math.max(1, stop - WIDTH + 1)
					local v = (tonumber(string.sub(a, first, stop)) :: number) + delta
					if first == 1 then
						assert(v >= 0, "Exact internal offset underflow")
						parts[#parts+1] = string.format("%.0f", v)
						stop, delta = 0, 0
					else
						delta = if v >= BASE then 1 elseif v < 0 then -1 else 0
						parts[#parts+1] = string.format("%07d", v - delta * BASE)
						stop = first - 1
					end
				end
				local out = table.create(#parts + 1)
				out[1] = string.sub(a, 1, stop)
				for i = #parts, 1, -1 do out[#out+1] = parts[i] end
				return strip(table.concat(out))
			end
			local function add(a: string, b: string): string
				if #a < #b then a,b=b,a end
				if #a <= 14 then return string.format("%.0f", (tonumber(a) :: number) + (tonumber(b) :: number)) end
				if #b <= WIDTH then return offsetSmall(a, tonumber(b) :: number) end
				local x, y = limbs(a), limbs(b)
				local size = math.max(#x, #y)
				local result = table.create(size + 1) :: Digits
				local carry = 0
				for i = 1, size do
					local n = (x[i] or 0) + (y[i] or 0) + carry
					carry = if n >= BASE then 1 else 0
					result[i] = n - carry * BASE
				end
				if carry ~= 0 then result[size + 1] = carry end
				return encode(result)
			end
			local function sub(a: string, b: string): string
				if a == b then return "0" end
				if #a <= 14 then return string.format("%.0f", (tonumber(a) :: number) - (tonumber(b) :: number)) end
				if #b <= WIDTH then return offsetSmall(a, -(tonumber(b) :: number)) end
				local x, y = limbs(a), limbs(b)
				local borrow = 0
				for i = 1, #x do
					local n = x[i] - (y[i] or 0) - borrow
					borrow = if n < 0 then 1 else 0
					x[i] = n + borrow * BASE
				end
				return encode(x)
			end
			local trimLimbs: (a: Digits) -> Digits
			trimLimbs = function(a: Digits): Digits
				while #a > 0 and a[#a] == 0 do a[#a] = nil :: any end
				return a
			end
			local function addLimbs(a: Digits, b: Digits): Digits
				local n = math.max(#a, #b)
				local out = table.create(n + 1) :: Digits
				local carry = 0
				for i = 1, n do
					local t = (a[i] or 0) + (b[i] or 0) + carry
					carry = if t >= BASE then 1 else 0
					out[i] = t - carry * BASE
				end
				if carry > 0 then out[n + 1] = carry end
				return trimLimbs(out)
			end
			local function subLimbs(a: Digits, b: Digits): Digits
				local borrow = 0
				for i = 1, #a do
					local t = a[i] - (b[i] or 0) - borrow
					borrow = if t < 0 then 1 else 0
					a[i] = t + borrow * BASE
				end
				assert(borrow == 0, "Exact internal limb underflow")
				return trimLimbs(a)
			end
			local function school(a: Digits, b: Digits): Digits
				if #a == 0 or #b == 0 then return {} end
				if #a > #b then a, b = b, a end
				local out = table.create(#a + #b, 0)
				-- Up to 64 products per column plus carry stay below 2^53.
				if #a <= 64 then
					if a == b then
						-- The off-diagonal terms occur twice in a square.
						for i=1,#a do
							local ai = a[i]
							out[i+i-1] += ai*ai
							local twice = ai+ai
							for j=i+1,#a do out[i+j-1] += twice*a[j] end
						end
					else
						for i=1,#a do
							local ai = a[i]
							for j=1,#b do
								local k = i+j-1
								out[k] += ai*b[j]
							end
						end
					end
					local carry = 0
					for k=1,#out do
						local total = out[k]+carry
						carry = math.floor(total/BASE)
						out[k] = total-carry*BASE
					end
					return trimLimbs(out)
				end
				for i = 1, #a do
					local ai, carry = a[i], 0
					for j = 1, #b do
						local k = i + j - 1
						local t = ai * b[j] + out[k] + carry
						carry = math.floor(t / BASE)
						out[k] = t - carry * BASE
					end
					out[i + #b] = carry
				end
				return trimLimbs(out)
			end
			local function sliceLimbs(a: Digits, first: number, last: number): Digits
				last = math.min(last, #a)
				if first > last then return {} end
				return trimLimbs(table.move(a, first, last, 1, table.create(last - first + 1) :: Digits))
			end
			local function addShift(out: Digits, a: Digits, shift: number)
				local carry = 0
				for i = 1, #a do
					local k = i + shift
					local t = out[k] + a[i] + carry
					carry = if t >= BASE then 1 else 0
					out[k] = t - carry * BASE
				end
				local k = #a + shift + 1
				while carry > 0 do
					local t = (out[k] or 0) + carry
					carry = if t >= BASE then 1 else 0
					out[k] = t - carry * BASE
					k += 1
				end
			end
			-- Balanced Karatsuba; schoolbook remains the low-overhead base case.
			local function karatsuba(a: Digits, b: Digits): Digits
				local lo, hi = math.min(#a, #b), math.max(#a, #b)
				if lo < 48 or hi > lo * 2 then return school(a, b) end
				local half = math.floor(hi / 2)
				local al, ah = sliceLimbs(a, 1, half), sliceLimbs(a, half + 1, #a)
				local bl, bh = sliceLimbs(b, 1, half), sliceLimbs(b, half + 1, #b)
				local z0, z2 = karatsuba(al, bl), karatsuba(ah, bh)
				local z1 = subLimbs(subLimbs(karatsuba(addLimbs(al, ah), addLimbs(bl, bh)), z0), z2)
				local out = table.create(#a + #b, 0)
				addShift(out, z0, 0)
				addShift(out, z1, half)
				addShift(out, z2, 2 * half)
				return trimLimbs(out)
			end
			local function mul(a: string, b: string): string
				if a == "0" or b == "0" then return "0" end
				if a == "1" then return b end
				if b == "1" then return a end
				guard(#a + #b - 1)
				-- At most 15 decimal product digits: all integer results are below 2^53.
				if #a + #b <= 15 then return tostring( (tonumber(a) :: number) * (tonumber(b) :: number)) end
				local x = limbs(a)
				local y = if a == b then x else limbs(b)
				assert(#x * #y <= WORK, "Exact multiplication work limit exceeded")
				return encode(karatsuba(x, y))
			end
			local function align(a: string, x: number, b: string, y: number): (string, string, number)
				local scale = math.max(x, y)
				guard(math.max(#a + scale - x, #b + scale - y))
				if x < scale then a ..= string.rep("0", scale - x) end
				if y < scale then b ..= string.rep("0", scale - y) end
				return a, b, scale
			end
			local function signedAdd(a: DecimalInput, b: DecimalInput, negate: boolean): string
				if type(a)=="number" and type(b)=="number" and math.abs(a)<=9007199254740991 and math.abs(b)<=9007199254740991 and a==math.floor(a) and b==math.floor(b) then
					local n = if negate then a-b else a+b
					if math.abs(n)<=9007199254740991 then return if n==0 then "0" else tostring(n) end
				end
				local sa, x, xs = parse(a)
				local sb, y, ys = parse(b)
				if negate then sb = -sb end
				if sa == 0 then return render(sb, y, ys) end
				if sb == 0 then return render(sa, x, xs) end
				local scale
				x, y, scale = align(x, xs, y, ys)
				if sa == sb then return render(sa, add(x, y), scale) end
				local c = compare(x, y)
				if c == 0 then return "0" end
				return if c > 0 then render(sa, sub(x, y), scale) else render(sb, sub(y, x), scale)
			end
			-- Normalized multi-limb long division (Knuth Algorithm D). All products
			-- are bounded by BASE^2, below the exact integer limit of binary64.
			local function mulSmall(a: Digits, d: number): Digits
				local out = table.create(#a + 1) :: Digits
				local carry = 0
				for i = 1, #a do
					local t = a[i] * d + carry
					carry = math.floor(t / BASE)
					out[i] = t - carry * BASE
				end
				if carry > 0 then out[#a + 1] = carry end
				return out
			end
			local function divSmall(a: Digits, d: number): (Digits, number)
				local r = 0
				for i = #a, 1, -1 do
					local t = r * BASE + a[i]
					local q = math.floor(t / d)
					a[i], r = q, t - q * d
				end
				return trimLimbs(a), r
			end
			local function divideLimbs(x: Digits,y: Digits,quotientOnly: boolean): (Digits,Digits)
				local n, m = #y, #x - #y
				assert((m + 1) * n <= WORK, "Exact division work limit exceeded")
				local d = math.floor(BASE / (y[n] + 1))
				local u, v = mulSmall(x, d), mulSmall(y, d)
				u[m + n + 1] = u[m + n + 1] or 0
				local q = table.create(m + 1, 0)
				local vn, vn1 = v[n], v[n - 1]
				for j = m, 0, -1 do
					local top = u[j + n + 1] * BASE + u[j + n]
					local digit = math.min(BASE - 1, math.floor(top / vn))
					local rhat = top - digit * vn
					while rhat < BASE and digit * vn1 > rhat * BASE + u[j + n - 1] do
						digit -= 1
						rhat += vn
					end
					local borrow = 0
					for i = 1, n do
						local p = digit * v[i] + borrow
						borrow = math.floor(p / BASE)
						local t = u[j + i] - (p - borrow * BASE)
						if t < 0 then t += BASE; borrow += 1 end
						u[j + i] = t
					end
					local topAfter = u[j + n + 1] - borrow
					if topAfter < 0 then
						digit -= 1
						local carry = 0
						for i = 1, n do
							local t = u[j + i] + v[i] + carry
							carry = if t >= BASE then 1 else 0
							u[j + i] = t - carry * BASE
						end
						topAfter += carry
					end
					u[j + n + 1] = topAfter
					q[j + 1] = digit
				end
				if quotientOnly then return trimLimbs(q),u end
				-- Reuse normalized dividend storage for the remainder.
				for i=#u,n+1,-1 do u[i] = nil :: any end
				local remainder,residue = divSmall(u,d)
				assert(residue == 0, "Exact internal division normalization")
				return trimLimbs(q),remainder
			end
			local function divide(a: string, b: string, zeroOnly: boolean?): (string, string)
				assert(b ~= "0", "Exact division by zero")
				if b == "1" then return a, "0" end
				if compare(a, b) < 0 then return "0", a end
				if #a <= 14 then
					local x,y = tonumber(a) :: number,tonumber(b) :: number
					local rem = math.fmod(x,y)
					local q = math.floor((x-rem)/y + 0.5)
					return tostring(q),tostring(rem)
				end
				local x, y = limbs(a), limbs(b)
				if #y == 1 then
					local q, r = divSmall(x, y[1])
					return encode(q), tostring(r)
				end
				if zeroOnly then
					-- The normalized remainder vanishes iff the true remainder vanishes.
					local q,r = divideLimbs(x,y,true)
					for i=1,#y do
						if r[i] ~= 0 then return encode(q),"1" end
					end
					return encode(q),"0"
				end
				local q,r = divideLimbs(x,y,false)
				return encode(q),encode(r)
			end
			-- Integer Newton iteration on a decimal-scaled radicand. Truncation of
			-- digits beyond the requested scale cannot alter the floor square root.
			function Exact.sqrt(a: DecimalInput, places: number?): (string, boolean)
				local sign, x, scale = parse(a)
				assert(sign >= 0, "Exact square root of negative value")
				local p = if places == nil then 34 else places
				assert(type(p) == "number" and p >= 0 and p < LIMIT and p == math.floor(p), "Invalid exact root precision")
				if sign == 0 then return "0", true end
				local shift = 2 * p - scale
				local lost = false
				if shift >= 0 then
					guard(#x + shift)
					x ..= string.rep("0", shift)
				else
					local keep = #x + shift
					if keep <= 0 then return "0", false end
					lost = string.find(x, "[1-9]", keep + 1) ~= nil
					x = string.sub(x, 1, keep)
				end
				if #x <= 14 then
					local n = tonumber(x) :: number
					local q = math.floor(math.sqrt(n))
					while (q + 1) * (q + 1) <= n do q += 1 end
					while q * q > n do q -= 1 end
					return render(1,tostring(q),p), not lost and q*q == n
				else
					-- Bound the omitted decimal tail by one unit of the prefix.
					local head = 14-#x%2
					local prefix = tonumber(string.sub(x,1,head)) :: number
					local zeros = (#x-head)/2
					local extra = math.min(7,zeros)
					local upper = math.floor(math.sqrt(prefix+1)*10^extra)+1
					local g = limbs(tostring(upper)..string.rep("0",zeros-extra))
					local dividend = limbs(x)
					local steps = 0
					while true do
						steps += 1
						assert(steps <= 64, "Exact square root work limit exceeded")
						local quotient,remainder = divideLimbs(dividend,g,true)
						local smaller = #quotient < #g
						if #quotient == #g then
							for i=#g,1,-1 do
								if quotient[i] ~= g[i] then
									smaller = quotient[i] < g[i]
									break
								end
							end
						end
						if not smaller then
							-- At convergence x is a perfect square iff x/g == g with zero remainder.
							local exact = not lost and #quotient == #g
							if exact then
								for i=1,#g do
									if quotient[i] ~= g[i] or remainder[i] ~= 0 then exact = false; break end
								end
							end
							return render(1,encode(g),p),exact
						end
						-- The quotient is disposable. Reuse its storage for the Newton mean.
						local carry = 0
						for i=1,#g do
							local total = (quotient[i] or 0)+g[i]+carry
							carry = if total >= BASE then 1 else 0
							quotient[i] = total-carry*BASE
						end
						if carry > 0 then quotient[#g+1] = carry end
						g = divSmall(quotient,2)
					end
				end
			end
			function Exact.new(value: DecimalInput): string return render(parse(value)) end
			function Exact.add(a: DecimalInput, b: DecimalInput): string return signedAdd(a, b, false) end
			function Exact.sub(a: DecimalInput, b: DecimalInput): string return signedAdd(a, b, true) end
			function Exact.neg(a: DecimalInput): string
				local sign, digits, scale = parse(a)
				return render(-sign, digits, scale)
			end
			function Exact.abs(a: DecimalInput): string
				local _, digits, scale = parse(a)
				return render(1, digits, scale)
			end
			function Exact.cmp(a: DecimalInput, b: DecimalInput): number
				if type(a)=="number" and type(b)=="number" and math.abs(a)<=9007199254740991 and math.abs(b)<=9007199254740991 and a==math.floor(a) and b==math.floor(b) then return math.sign(a-b) end
				local sa, x, xs = parse(a)
				local sb, y, ys = parse(b)
				if sa ~= sb then return if sa < sb then -1 else 1 end
				if sa == 0 then return 0 end
				local dx, dy = #x - xs, #y - ys
				if dx ~= dy then return if dx < dy then -sa else sa end
				x, y = align(x, xs, y, ys)
				return sa * compare(x, y)
			end
			function Exact.eq(a: DecimalInput, b: DecimalInput): boolean return Exact.cmp(a, b) == 0 end
			function Exact.mul(a: DecimalInput, b: DecimalInput): string
				if type(a)=="number" and type(b)=="number" and math.abs(a)<=9007199254740991 and math.abs(b)<=9007199254740991 and a==math.floor(a) and b==math.floor(b) then
					local n = a*b
					if math.abs(n)<=9007199254740991 then return if n==0 then "0" else tostring(n) end
				end
				if type(a) == "string" and type(b) == "string" and #a+#b <= 15 and string.match(a,"^[1-9]%d*$") and string.match(b,"^[1-9]%d*$") then return tostring((tonumber(a) :: number)*(tonumber(b) :: number)) end
				local key: string? = nil
				if type(a)=="string" and type(b)=="string" and #a+#b>=96 then
					local result,k = lookup(a,b)
					if result then return result end
					key = k
				end
				local sa, x, xs = parse(a)
				local sb, y, ys = parse(b)
				if sa == 0 or sb == 0 then return "0" end
				local out = render(sa * sb, mul(x, y), xs + ys)
				if key then admit(key,out) end
				return out
			end
			-- Truncation toward zero, with an explicit exactness result.
			local function decimalDivide(a: DecimalInput, b: DecimalInput, places: number?, mode: string): (string, boolean)
				local sa, x, xs = parse(a)
				local sb, y, ys = parse(b)
				assert(sb ~= 0, "Exact division by zero")
				local p = if places == nil then 34 else places
				assert(type(p) == "number" and p >= 0 and p < LIMIT and p == math.floor(p), "Invalid exact division precision")
				if sa == 0 then return "0", true end
				-- No need to append requested precision zeros to an already terminating
				-- quotient by a power of ten. This also avoids a false resource rejection.
				if y == "1" and xs - ys <= p then
					local scale = xs - ys
					if scale < 0 then guard(#x - scale); x ..= string.rep("0", -scale); scale = 0 end
					return render(sa * sb, x, scale), true
				end
				local shift = p + ys - xs
				if shift >= 0 then guard(#x + shift); x ..= string.rep("0", shift)
				else guard(#y - shift); y ..= string.rep("0", -shift) end
				local q, r = divide(x, y, mode=="towardZero")
				if r ~= "0" then
					local sign = sa * sb
					local up = mode == "floor" and sign < 0 or mode == "ceil" and sign > 0
					if mode == "halfEven" or mode == "halfUp" then
						local c = compare(add(r, r), y)
						up = c > 0 or (c == 0 and (mode == "halfUp" or (string.byte(q, #q) - 48) % 2 == 1))
					end
					if up then q = add(q, "1") end
				end
				return render(sa * sb, q, p), r == "0"
			end
			function Exact.div(a: DecimalInput, b: DecimalInput, places: number?): (string, boolean)
				return decimalDivide(a, b, places, "towardZero")
			end
			function Exact.divRounded(a: DecimalInput, b: DecimalInput, places: number?, mode: string?): (string, boolean)
				local rounding = mode or "halfEven"
				assert(rounding == "towardZero" or rounding == "floor" or rounding == "ceil" or rounding == "halfEven" or rounding == "halfUp", "Invalid rounding mode")
				return decimalDivide(a, b, places, rounding)
			end
			function Exact.divmod(a: DecimalInput, b: DecimalInput): (string, string)
				local sa, x, xs = parse(a)
				local sb, y, ys = parse(b)
				assert(sb ~= 0, "Exact division by zero")
				if sa == 0 then return "0", "0" end
				local scale
				x, y, scale = align(x, xs, y, ys)
				local q: string, r: string = divide(x, y)
				if sa ~= sb and r ~= "0" then q, r = add(q, "1"), (sub(y, r)) end
				return render(sa * sb, q, 0), render(sb, r, scale)
			end
			function Exact.mod(a: DecimalInput, b: DecimalInput): string
				local _, r = Exact.divmod(a, b)
				return r
			end
			function Exact.rem(a: DecimalInput, b: DecimalInput): string
				local sa, x, xs = parse(a)
				local sb, y, ys = parse(b)
				assert(sb ~= 0, "Exact division by zero")
				if sa == 0 then return "0" end
				local scale
				x, y, scale = align(x, xs, y, ys)
				local _, r = divide(x, y)
				return render(sa, r, scale)
			end
			function Exact.pow(a: DecimalInput, exponent: number): string
				assert(type(exponent) == "number" and exponent >= 0 and exponent <= 1000000 and exponent == math.floor(exponent), "Expected bounded nonnegative integer exponent")
				local result, factor = "1", Exact.new(a)
				if exponent == 0 then return result end
				if exponent == 1 then return factor end
				if exponent == 2 then return Exact.mul(factor,factor) end
				while exponent > 0 do
					if exponent % 2 == 1 then result = Exact.mul(result, factor) end
					exponent = math.floor(exponent / 2)
					if exponent > 0 then factor = Exact.mul(factor, factor) end
				end
				return result
			end
			-- Convert the actual IEEE-754 binary64 value, not its shortest display
			-- decimal. frexp extracts the exact 53-bit significand.
			function Exact.fromBinary64(value: number): string
				assert(type(value) == "number" and value == value and math.abs(value) < math.huge, "Expected finite binary64 number")
				if value == 0 then return "0" end
				local m,e = math.frexp(math.abs(value))
				local coefficient = m * 9007199254740992
				e -= 53
				while coefficient % 2 == 0 and e < 0 do
					coefficient *= 0.5
					e += 1
				end
				local digits = string.format("%.0f",coefficient)
				if e >= 0 then return render(if value < 0 then -1 else 1,mul(digits,Exact.pow(2,e)),0) end
				return render(if value < 0 then -1 else 1,mul(digits,Exact.pow(5,-e)),-e)
			end
			function Exact.quantize(value: DecimalInput, places: number, mode: string?): (string, boolean)
				return Exact.divRounded(value,1,places,mode)
			end
			function Exact.fma(a: DecimalInput,b: DecimalInput,c: DecimalInput): string
				return Exact.add(Exact.mul(a,b),c)
			end
			function Exact.factorial(n: number): string
				assert(type(n) == "number" and n >= 0 and n <= 10000 and n == math.floor(n),"Expected bounded nonnegative integer")
				local value: Digits = {1}
				for i=2,n do
					local carry = 0
					for j=1,#value do
						local t = value[j]*i+carry
						carry = math.floor(t/BASE)
						value[j] = t-carry*BASE
					end
					if carry > 0 then value[#value+1] = carry end
					guard((#value-1)*WIDTH+1)
				end
				local result = encode(value)
				guard(#result)
				return result
			end
			function Exact.sum(values: {DecimalInput}): string
				if #values == 0 then return "0" end
				if #values == 1 then return Exact.new(values[1]) end
				local result = Exact.add(values[1],values[2])
				for i = 3, #values do result = Exact.add(result, values[i]) end
				return result
			end
			function Exact.product(values: {DecimalInput}): string
				if #values == 0 then return "1" end
				if #values == 1 then return Exact.new(values[1]) end
				local result = Exact.mul(values[1],values[2])
				for i = 3, #values do result = Exact.mul(result, values[i]) end
				return result
			end

			-- Canonical immutable rationals. Numerator/denominator are signed integer
			-- strings, denominator strictly positive. Cross-cancellation limits growth.
			local Rational = {}
			local issued = setmetatable({} :: {[any]: boolean}, {__mode="ks"})
			type Fraction = {Numerator: string, Denominator: string}
			type RationalInput = DecimalInput | Fraction
			Rational.VERSION = 1
			local function gcd(a: string, b: string): string
				if #a <= 15 and #b <= 15 then
					local x,y = tonumber(a) :: number,tonumber(b) :: number
					while y ~= 0 do x,y = y,math.fmod(x,y) end
					return tostring(x)
				end
				local steps = 0
				while b ~= "0" do
					steps += 1
					assert(steps <= 20000, "Rational GCD work limit exceeded")
					local _, r = divide(a, b)
					a, b = b, r
				end
				return a
			end
			local intQuotient: (a: string, b: string) -> string
			intQuotient = function(a: string, b: string): string
				if b == "1" then return a end
				if a == b and a ~= "0" then return "1" end
				local q, r = divide(a, b)
				assert(r == "0", "Internal nonintegral quotient")
				return q
			end
			function Exact.gcd(a: DecimalInput, b: DecimalInput): string
				if type(a) == "string" and type(b) == "string" and #a <= 15 and #b <= 15 and string.match(a,"^%d+$") and string.match(b,"^%d+$") then return gcd(a,b) end
				local _, x, xs = parse(a)
				local _, y, ys = parse(b)
				assert(xs == 0 and ys == 0, "Exact GCD requires integers")
				return gcd(x, y)
			end
			function Exact.lcm(a: DecimalInput, b: DecimalInput): string
				local _, x, xs = parse(a)
				local _, y, ys = parse(b)
				assert(xs == 0 and ys == 0, "Exact LCM requires integers")
				if x == "0" or y == "0" then return "0" end
				local result = mul(intQuotient(x, gcd(x, y)), y)
				guard(#result)
				return result
			end
			local function fraction(n: string, d: string, sign: number, reduced: boolean?): Fraction
				assert(d ~= "0", "Rational division by zero")
				if n == "0" then d = "1" elseif not reduced and d ~= "1" then
					local g = gcd(n, d)
					if g ~= "1" then n, d = intQuotient(n, g), (intQuotient(d, g)) end
				end
				guard(math.max(#n, #d))
				local out = table.freeze({Numerator = if sign < 0 and n ~= "0" then "-" .. n else n, Denominator = d})
				issued[out] = true
				return out :: Fraction
			end
			local read: (v: RationalInput) -> Fraction
			read = function(v: RationalInput): Fraction
				if type(v) == "table" then
					assert(issued[v] == true, "Expected ApexNum rational")
					return v
				end
				return Rational.new(v)
			end
			function Rational.new(n: DecimalInput, d: DecimalInput?): Fraction
				if type(n) == "string" then assert(#n <= 2*LIMIT+65,"Invalid rational input length") end
				if type(n) == "string" and d == nil then
					local slash = string.find(n, "/", 1, true)
					if slash then n, d = string.sub(n, 1, slash - 1), string.sub(n, slash + 1) end
				end
				local sn, x, xs = parse(n)
				local sd, y, ys = parse(if d == nil then 1 else d)
				assert(sd ~= 0, "Rational division by zero")
				if sn == 0 then return fraction("0", "1", 0) end
				x, y = align(x, xs, y, ys)
				return fraction(x, y, sn * sd)
			end
			local function addRatio(a: RationalInput, b: RationalInput, negate: boolean): Fraction
				local x, y = read(a), read(b)
				local g = gcd(x.Denominator, y.Denominator)
				local dx, dy = intQuotient(x.Denominator, g), intQuotient(y.Denominator, g)
				-- Products of two seven-digit integers and their sum fit exactly in f64.
				if #x.Numerator <= 7 and #y.Numerator <= 7 and #x.Denominator <= 7 and #y.Denominator <= 7 then
					local left = (tonumber(x.Numerator) :: number)*(tonumber(dy) :: number)
					local right = (tonumber(y.Numerator) :: number)*(tonumber(dx) :: number)
					local n = if negate then left-right else left+right
					return fraction(tostring(math.abs(n)),mul(dx,y.Denominator),if n < 0 then -1 else 1)
				end
				local left, right = Exact.mul(x.Numerator, dy), Exact.mul(y.Numerator, dx)
				local sum = if negate then Exact.sub(left, right) else Exact.add(left, right)
				return Rational.new(sum, Exact.mul(dx, y.Denominator))
			end
			function Rational.add(a: RationalInput, b: RationalInput): Fraction return addRatio(a, b, false) end
			function Rational.sub(a: RationalInput, b: RationalInput): Fraction return addRatio(a, b, true) end
			local function productRatio(a: RationalInput, b: RationalInput, inverse: boolean): Fraction
				local x, y = read(a), read(b)
				local sn, xn = parse(x.Numerator)
				local sy, yn = parse(y.Numerator)
				local xd: string, yd: string = x.Denominator, y.Denominator
				if inverse then
					assert(sy ~= 0, "Rational division by zero")
					yn, yd = yd, yn
				end
				if sn == 0 or sy == 0 then return fraction("0", "1", 0) end
				local g1, g2 = gcd(xn, yd), gcd(yn, xd)
				xn, yd = intQuotient(xn, g1), (intQuotient(yd, g1))
				yn, xd = intQuotient(yn, g2), (intQuotient(xd, g2))
				return fraction(mul(xn, yn), mul(xd, yd), sn * sy,true)
			end
			function Rational.mul(a: RationalInput, b: RationalInput): Fraction return productRatio(a, b, false) end
			function Rational.div(a: RationalInput, b: RationalInput): Fraction return productRatio(a, b, true) end
			function Rational.cmp(a: RationalInput, b: RationalInput): number
				local x, y = read(a), read(b)
				if #x.Numerator <= 7 and #y.Numerator <= 7 and #x.Denominator <= 7 and #y.Denominator <= 7 then
					local lhs = (tonumber(x.Numerator) :: number)*(tonumber(y.Denominator) :: number)
					local rhs = (tonumber(y.Numerator) :: number)*(tonumber(x.Denominator) :: number)
					return if lhs < rhs then -1 elseif lhs > rhs then 1 else 0
				end
				if x.Denominator == y.Denominator then return Exact.cmp(x.Numerator, y.Numerator) end
				local g = gcd(x.Denominator, y.Denominator)
				return Exact.cmp(Exact.mul(x.Numerator, intQuotient(y.Denominator, g)), Exact.mul(y.Numerator, intQuotient(x.Denominator, g)))
			end
			function Rational.eq(a: RationalInput, b: RationalInput): boolean
				local x, y = read(a), read(b)
				return x.Numerator == y.Numerator and x.Denominator == y.Denominator
			end
			function Rational.toString(a: RationalInput): string
				local x = read(a)
				return x.Numerator .. "/" .. x.Denominator
			end
			function Rational.toDecimal(a: RationalInput, places: number?, mode: string?): (string, boolean)
				local x = read(a)
				return Exact.divRounded(x.Numerator, x.Denominator, places, mode)
			end
			return table.freeze({Exact=table.freeze(Exact),Rational=table.freeze(Rational),Cache=cache})
		end
		local default = installExact(10000)
		ApexNum.precision = installExact
		ApexNum.Exact,ApexNum.Rational,ApexNum.Cache = default.Exact,default.Rational,default.Cache
	end
	return {}
end
