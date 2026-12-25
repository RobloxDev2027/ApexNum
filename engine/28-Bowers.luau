--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Value = Types.Value
type NestedHyper = Types.NestedHyper
type Input = Types.Input
type Row = Types.Row

-- Component installer
return function(imports: {
	ApexNum: any,
	EXP_LIMIT: number,
	FLAG_APPROXIMATE: number,
	HUGE: typeof(math.huge),
	MAX_SAFE_INTEGER: number,
	R: any,
	VALUE_TOKEN: {},
	coerce: (Input)->Value,
	floor: typeof(math.floor),
	fromNumber: (value: number) -> Value,
	hasHyperTrusted: (Value)->boolean,
	isNan: (number)->boolean,
	isApexValue: (any)->boolean,
	isNestedHyperValue: (any)->boolean,
	k_compactIntegerForMeta: (number,number)->string,
	k_parseString: (string)->Value,
	k_smallTower: (number,number)->number?,
	limbCache: any,
	makeNaN: () -> Value,
	max: typeof(math.max),
	min: typeof(math.min),
	policy: {limit:number?},
	sanitizeFormatBudget: (number?)->number,
	sbyte: typeof(string.byte),
	sfind: typeof(string.find),
	ssub: typeof(string.sub),
	tonumber_: typeof(tonumber),
	tostring_: typeof(tostring),
	trim: (string)->string,
	withApprox: (x: Value)->Value
}): {}
	local ApexNum = imports.ApexNum
	local EXP_LIMIT = imports.EXP_LIMIT
	local FLAG_APPROXIMATE = imports.FLAG_APPROXIMATE
	local HUGE = imports.HUGE
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local R = imports.R
	local VALUE_TOKEN = imports.VALUE_TOKEN
	local coerce = imports.coerce
	local floor = imports.floor
	local fromNumber = imports.fromNumber
	local hasHyperTrusted = imports.hasHyperTrusted
	local isNan = imports.isNan
	local isApexValue = imports.isApexValue
	local isNestedHyperValue = imports.isNestedHyperValue
	local __k_compactIntegerForMeta = imports.k_compactIntegerForMeta
	local __k_parseString = imports.k_parseString
	local __k_smallTower = imports.k_smallTower
	local limbCache = imports.limbCache
	local makeNaN = imports.makeNaN
	local max = imports.max
	local min = imports.min
	local policy = imports.policy
	local sanitizeFormatBudget = imports.sanitizeFormatBudget
	local sbyte = imports.sbyte
	local sfind = imports.sfind
	local ssub = imports.ssub
	local tonumber_ = imports.tonumber_
	local tostring_ = imports.tostring_
	local trim = imports.trim
	local withApprox = imports.withApprox
	local compactIntegerForMeta = __k_compactIntegerForMeta
	local parseString = __k_parseString
	local smallTower = __k_smallTower
	-- Linear Bowers rows have independent symbolic storage. A row is never a numeric score.
	do
		local B: any = {}
		local exactRow,exactText,exactReason = nil :: Row?,nil :: string?,nil :: string?
		local priorExactRow,priorExactText,priorExactReason = nil :: Row?,nil :: string?,nil :: string?
		local towerRow,towerRank,towerHeight = nil :: Row?,nil :: string?,nil :: string?
		local priorTowerRow,priorTowerRank,priorTowerHeight = nil :: Row?,nil :: string?,nil :: string?
		local lastLabel,lastRow = "",nil :: any
		type Certified = {Base:string,Height:string,Rank:string}
		local certifiedRow,priorCertifiedRow=nil :: Row?,nil :: Row?
		local certifiedTuple,priorCertifiedTuple=nil :: Certified?,nil :: Certified?
		local termRow,termIndex,termDigits,termExponent,termReason=nil :: Row?,0,nil :: string?,nil :: number?,nil :: string?
		local priorTermRow,priorTermIndex,priorTermDigits,priorTermExponent,priorTermReason=nil :: Row?,0,nil :: string?,nil :: number?,nil :: string?
		local rows: any = setmetatable({}, {__mode="ks"})
		-- Two compact immutable rows suffice for alternating parser/comparison calls.
		local priorText,priorRow,priorLimit = "",nil :: any,nil :: number?
		local parsedText,parsedRow,parsedLimit,parsedEpoch = "",nil :: any,nil :: number?,-1
		function R.clearRows()
			exactRow,exactText,exactReason = nil,nil,nil
			priorExactRow,priorExactText,priorExactReason = nil,nil,nil
			towerRow,towerRank,towerHeight = nil,nil,nil
			priorTowerRow,priorTowerRank,priorTowerHeight = nil,nil,nil
			termRow,termIndex,termDigits,termExponent,termReason=nil,0,nil,nil,nil
			priorTermRow,priorTermIndex,priorTermDigits,priorTermExponent,priorTermReason=nil,0,nil,nil,nil
			lastRow,lastLabel = nil,""
			certifiedRow,priorCertifiedRow,certifiedTuple,priorCertifiedTuple=nil,nil,nil,nil
			parsedText,parsedRow,parsedLimit,parsedEpoch = "",nil,nil,-1
			priorText,priorRow,priorLimit = "",nil,nil
			R.textRow,R.rowString,R.wireRow,R.wirePayload,R.wireKey,R.wireRevision = nil,nil,nil,nil,nil,nil
			R.clearEvaluation()
		end
		-- Only extended rows need a parallel spelling map. Zero privately marks
		-- a positive coordinate outside the safe integer range.
		local powers: any = setmetatable({}, {__mode="ks"})
		-- 0 is private and means that safe-integer reduction was inconclusive.
		local function safePower(base: number,e: number): number
			if base == 1 then return 1 end
			if base == 0 or e == 0 or e > 52 then return 0 end
			local product = 1
			while e > 0 do
				if e%2 == 1 then product *= base end
				if product > MAX_SAFE_INTEGER then return 0 end
				e = floor(e/2)
				if e > 0 then base *= base end
			end
			return product
		end
		-- Exact reduction is opt-in. Small operands stay native. Large results use
		-- decimal strings and a shared work allowance per expression.
		local function certifiedPower(b: any,h: any,ctx: any): any
			if b==1 or h==1 then return b end
			if b==0 or h==0 or type(h)~="number" or h>33219 then return 0 end
			if type(b)=="number" then
				local n = safePower(b,h)
				if n~=0 then return n end
			end
			local digits = tostring_(b)
			if (#digits-1)*h>=10000 then return 0 end
			ctx.left -= min(10000,#digits*h)
			if ctx.left<0 then return 0 end
			if b==10 and h<10000 then return "1"..string.rep("0",h) end
			local ok,v = pcall(ApexNum.Exact.pow,digits,h)
			return if ok and #v<=10000 then v else 0
		end
		local function certifiedArrow(b: any,h: any,r: any,ctx: any): any
			if b==1 or h==1 then return b end
			if b==2 and h==2 then return 4 end
			if b==0 or h==0 or r==0 then return 0 end
			if r==1 then return certifiedPower(b,h,ctx) end
			if r==3 and b==2 and h==3 then return 65536 end
			if r==3 and h==2 then r,h = 2,b end
			if r~=2 or type(h)~="number" or h>5 then return 0 end
			local value = b
			for _=2,h do
				value = certifiedPower(b,value,ctx)
				if value==0 then break end
			end
			return value
		end
		local function nestedValue(f: any,ctx: any): any
			local b,h,r = f[1],f[2],f[3]
			if b == 1 or not h or h == 1 then return b end
			if b == 2 and (h == 2 or f.active > 3) then return 4 end
			if f.active > 3 or b == 0 or h == 0 then return 0 end
			if ctx then return certifiedArrow(b,h,r or 1,ctx) end
			if not r or r == 1 then return safePower(b,h) end
			if r == 2 then return smallTower(b,h) or 0 end
			if r == 3 and b == 2 and h == 3 then return 65536 end
			if r == 3 and b == 3 and h == 2 then return 7625597484987 end
			return 0
		end
		-- Only the outer row stores spelling. Inner frames keep the first three
		-- coordinates and last active index without copying nested substrings.
		local function nestedRow(text: string,limit: number,ctx: any?): Row?
			local runs: {number} = {}
			local labels: any = {}
			local stack: any = {}
			local f: any = {start=2,n=0,active=0}
			local pos,depth,work,k = 2,1,0,0
			local atom: any = nil
			while pos <= #text do
				local c = sbyte(text,pos)
				if atom == nil then
					work += 1
					if work > 262144 then return nil end
					if c == 123 or c == 40 then
						if depth >= 8192 then return nil end
						stack[depth] = f
						depth += 1
						pos += 1
						f = {start=pos,n=0,active=0,group=c==40}
					elseif c >= 49 and c <= 57 then
						local first = pos
						repeat pos += 1 until pos > #text or sbyte(text,pos)<48 or sbyte(text,pos)>57
						if pos-first > 10000 then return nil end
						local n = if pos-first > 16 then 0 else assert(tonumber_(ssub(text,first,pos-1)))
						atom = if n>0 and n<=MAX_SAFE_INTEGER then n elseif ctx then ssub(text,first,pos-1) else 0
					else return nil end
				elseif c == 94 then
					if not f.chain then f.chain = {} end
					table.insert(f.chain,atom)
					pos += 1
					atom = nil
				else
					local v: any = atom
					if f.chain then
						for i=#f.chain,1,-1 do
							if ctx and depth==1 and i==1 and f.chain[i]==10 and type(v)=="number" and v>=10000 and v<=1e10 then ctx.exponent = v end
							v = if ctx then certifiedPower(f.chain[i],v,ctx) else safePower(f.chain[i],v)
						end
						f.chain = nil
					end
					if f.group then
						if c~=41 then return nil end
						atom = v
						depth -= 1
						f = stack[depth]
						pos += 1
						continue
					end
					local last,count = pos-1,1
					if c == 42 then
						if depth==1 then f.hasRuns = true end
						pos += 1
						local first = pos
						while pos <= #text and sbyte(text,pos)>=48 and sbyte(text,pos)<=57 do pos += 1 end
						if pos==first or pos-first>16 or sbyte(text,first)==48 or pos>#text then return nil end
						count = assert(tonumber_(ssub(text,first,pos-1)))
						c = sbyte(text,pos)
					end
					if count > limit-f.n or (c~=44 and c~=125) then return nil end
					for i=f.n+1,min(3,f.n+count) do f[i] = v end
					f.n += count
					if v ~= 1 then f.active = f.n end
					if depth == 1 and ctx then
						ctx.value = v
						return nil
					end
					if depth == 1 then
						local field = ssub(text,f.start,last)
						local label = if sfind(field,"^",1,true) or sbyte(field,1)==123 or sbyte(field,1)==40 or v==0 then field else nil
						if k==0 or runs[k-1]~=v or labels[k-1]~=label then
							k += 2
							if k > 2*R.maxRuns then return nil end
							runs[k-1],labels[k-1] = v,label
						end
						runs[k] = f.n
					end
					pos += 1
					if c == 44 then
						f.start = pos
						atom = nil
					elseif depth == 1 then
						if pos ~= #text+1 then return nil end
						local row = table.freeze({Length=f.n :: number,Runs=k/2})
						-- With no outer counts or merged fields, this is already canonical.
						if #text<=128 and not f.hasRuns and f.n==k/2 then labels.text = text end
						rows[row],powers[row] = table.freeze(runs),table.freeze(labels)
						return row :: Row
					else
						atom = nestedValue(f,ctx)
						depth -= 1
						f = stack[depth]
					end
				end
			end
			return nil
		end
		function R.sameRow(a: Row,b: Row): boolean
			if a == b then return true end
			if a.Length ~= b.Length or a.Runs ~= b.Runs then return false end
			local x,y = rows[a],rows[b]
			local p,q = powers[a],powers[b]
			if (p==nil) ~= (q==nil) then return false end
			for j=1,#x,2 do
				if x[j] ~= y[j] or x[j+1] ~= y[j+1] or (p and p[j]~=q[j]) then return false end
			end
			return true
		end
		local function parseRow(text: string, budget: number?): Row?
			if type(text)~="string" or #text>1048576 then return nil end
			if sfind(text,"%s") then
				if sfind(text,"%d%s+%d") then return nil end
				text = string.gsub(text,"%s+","")
			end
			if sbyte(text,1)~=123 or sbyte(text,-1)~=125 then return nil end
			-- Bowers two-dimensional special case {a,b [2] 2} reduces to b copies of a.
			if #text<=96 and string.find(text,"[",1,true) then
				local a,b = string.match(text,"^{%s*([1-9]%d*)%s*,%s*([1-9]%d*)%s*%[2%]%s*2%s*}$")
				if not a or not b or #a>16 or #b>16 or assert(tonumber(b))<3 then return nil end
				text = "{"..a.."*"..b.."}"
			end
			local runs: {number} = {}
			local pos,k,total = 2,0,0
			local limit = min(budget or R.cap,R.cap)
			local size=#text
			-- The common flat grammar uses one numeric scan; only the extended
			-- grammar needs stack frames, labels, substrings and patterns.
			if sfind(text,"[{^(]",2) then
				local row = nestedRow(text,limit)
				if row and size<=128 then parsedText,parsedRow,parsedLimit,parsedEpoch = text,row,budget,limbCache.epoch end
				return row
			end
			while pos < size do
				local c=sbyte(text,pos)
				if c<49 or c>57 then return nil end
				local v=c-48
				local first=pos
				pos+=1
				c=sbyte(text,pos)
				while c>=48 and c<=57 do
					if pos-first>=16 then return nestedRow(text,limit) end
					v=v*10+(c-48)
					pos+=1
					c=sbyte(text,pos)
				end
				if v>MAX_SAFE_INTEGER then return nestedRow(text,limit) end
				local n=1
				if c==42 then
					pos+=1
					c=sbyte(text,pos)
					if c<49 or c>57 then return nil end
					n=c-48
					first=pos
					pos+=1
					c=sbyte(text,pos)
					while c>=48 and c<=57 do
						if pos-first>=16 then return nil end
						n=n*10+(c-48)
						pos+=1
						c=sbyte(text,pos)
					end
				end
				if n>limit-total or (c~=44 and (c~=125 or pos~=size)) then return nil end
				if k==0 or runs[k-1]~=v then
					k+=2
					if k>2*R.maxRuns then return nil end
					runs[k-1]=v
				end
				total+=n
				runs[k]=total
				if c==125 then break end
				pos+=1
				if pos==size then return nil end
			end
			if #runs == 0 then return nil end
			local row = table.freeze({Length=runs[#runs],Runs=#runs/2})
			rows[row] = table.freeze(runs)
			if #text <= 128 then
				parsedText,parsedRow,parsedLimit,parsedEpoch = text,row,budget,limbCache.epoch
			end
			return row :: Row
		end
		function B.parse(text: string)
			if parsedRow and text==parsedText and parsedLimit==policy.limit and parsedEpoch==limbCache.epoch then return parsedRow end
			if priorRow and text==priorText and priorLimit==policy.limit then return priorRow end
			local key,previous,limit = parsedText,parsedRow,parsedLimit
			local row = parseRow(text,policy.limit)
			if row and parsedRow==row then priorText,priorRow,priorLimit = key,previous,limit end
			return row
		end
		-- AX1 never expands the logical row. Its physical and wire budgets still apply.
		function R.graphRow(text: string)
			if parsedRow and text == parsedText and parsedEpoch == limbCache.epoch then return parsedRow end
			return parseRow(text,R.cap)
		end
		local function runIndex(row,i): number?
			local t = rows[row]
			if not t or type(i) ~= "number" or i < 1 or i > t[#t] or i ~= floor(i) then return nil end
			local l,h = 1,#t/2
			while l < h do
				local m = floor((l+h)/2)
				if t[m*2] < i then l = m+1 else h = m end
			end
			return l*2-1
		end
		function B.at(row,i)
			local j = runIndex(row,i)
			if not j then return nil end
			local v = rows[row][j]
			return if v == 0 then nil else v
		end
		function B.term(row,i): string?
			local j = runIndex(row,i)
			if not j then return nil end
			local labels = powers[row]
			return (labels and labels[j]) or tostring_(rows[row][j])
		end
		local function runCountText(v: string,n: number,label: boolean,compact: boolean): string?
			if n>=4 or (label and n>1 and #v>2) then return tostring_(n) end
			if compact and n>1 then
				local count=tostring_(n)
				if #v+1+#count < (#v+1)*n-1 then return count end
			end
			return nil
		end
		local function rowTextLength(t: {number},labels: any,compact: boolean,limit: number): number
			local size=1
			for j=2,#t,2 do
				local n=t[j]-(t[j-2] or 0)
				local label=labels and labels[j-1]
				local v=label or tostring_(t[j-1])
				local count=runCountText(v,n,label~=nil,compact)
				size+=if count then #v+2+#count else (#v+1)*n
				if size>limit then return size end
			end
			return size
		end
		function B.toString(row: Row): string?
			if R.textRow and row==R.textRow then return R.rowString end
			local t = rows[row]
			if not t then return nil end
			local labels = powers[row]
			if labels and labels.text then return labels.text end
			-- Keep existing canonical bytes when they fit. Compact short runs only
			-- when the old spelling would exceed the parser's hard byte budget.
			local compact=(#t>2048 or labels~=nil) and rowTextLength(t,labels,false,1048576)>1048576
			local out = table.create(#t/2)
			for j=2,#t,2 do
				local n = t[j]-(t[j-2] or 0)
				local label=labels and labels[j-1]
				local v = label or tostring_(t[j-1])
				local count=runCountText(v,n,label~=nil,compact)
				out[j/2] = if count then v.."*"..count else v..string.rep(","..v,n-1)
			end
			local body = "{"..table.concat(out,",").."}"
			if #body<=512 then R.textRow,R.rowString = row,body end
			return body
		end
		function B.format(row: Row,width: number?): string?
			local t=rows[row]
			if not t then return nil end
			local w = sanitizeFormatBudget(width)
			if row.Runs <= w and rowTextLength(t,powers[row],false,w)<=w then
				return B.toString(row)
			end
			local label = "B"..compactIntegerForMeta(row.Length,w-1)
			return if #label <= w then label else "B..."
		end
		-- ApexNum linear convention: {a,b}=a^b and {a,b,r}=a up-arrow^r b.
		-- Strip a whole terminal run of ones without materializing it.
		local function parameters(t: {number}): (number,number,number,number)
			local n = t[#t]
			local tail = #t-1
			while n > 2 and t[tail] == 1 do
				n = max(2,t[tail-1] or 0)
				tail -= 2
			end
			local base = t[1]
			local height = if n == 1 then 1 elseif t[2] >= 2 then base else t[3]
			local rank = if n < 3 then 1 else t[tail]
			return base,height,rank,n
		end
		local function arrowValue(base: number,rank: number,height: number): (Value?,string?)
			local x = ApexNum.arrow(base,rank,height)
			if isNan(x.Mag) or x.Mag == HUGE then return nil,"unsupported-arrow" end
			return x,nil
		end
		function B.evaluate(row: Row): (Value?,string?)
			local t = rows[row]
			if not t then return nil,"invalid-row" end
			local base,height,rank,len = parameters(t)
			if base == 1 then return fromNumber(1),nil end
			if base == 0 then return nil,"symbolic-power" end
			if height == 1 then return fromNumber(base),nil end
			-- With a higher entry active, reducing entry 3 to one resets height to
			-- the base. For base two every remaining height-two reduction gives 4.
			if base == 2 and (height == 2 or len >= 4) then return fromNumber(4),nil end
			if powers[row] and table.find(t,0) then return nil,"symbolic-power" end
			if rank == 2 and len == 3 then
				local small = smallTower(base,height)
				if small then return fromNumber(small),nil end
			end
			if len <= 3 then return arrowValue(base,rank,height) end
			if len > 64 then return nil,"symbolic-length" end
			local a = table.create(len) :: {number}
			local first = 1
			for j=2,#t,2 do
				local last = min(len,t[j])
				for i=first,last do a[i] = t[j-1] end
				if last == len then break end
				first = last+1
			end
			local steps = 64
			local function solve(v: {number}): (Value?,string?)
				local n = #v
				while true do
					while n > 2 and v[n] == 1 do (v :: {number?})[n] = nil; n -= 1 end
					local p = v[2]
					if p == 1 then return fromNumber(base),nil end
					if n <= 3 then return arrowValue(base,v[3] or 1,p) end
					if steps == 0 then return nil,"step-budget" end
					steps -= 1
					local k = 3
					while v[k] == 1 do k += 1 end
					local copilot = base
					if p > 2 then
						local sub = table.clone(v)
						sub[2] -= 1
						local x,reason = solve(sub)
						if not x then return nil,reason end
						if x.Flags ~= 0 or #x.Layer > 0 or #x.Rank > 0 or x.Mag > MAX_SAFE_INTEGER or x.Mag ~= floor(x.Mag) then return nil,"symbolic-copilot" end
						copilot = x.Mag
					end
					for i=2,k-2 do v[i] = base end
					v[k-1],v[k] = copilot,v[k]-1
				end
			end
			return solve(a)
		end

		-- A coordinate and the value of a whole row are different queries.
		local function certifiedTerm(row: Row,index: number): (string?,number?,string?)
			local j=runIndex(row,index)
			if not j then return nil,nil,"invalid-index" end
			local n=rows[row][j]
			if n~=0 then return tostring_(n),nil,nil end
			if row==termRow and j==termIndex then return termDigits,termExponent,termReason end
			if row==priorTermRow and j==priorTermIndex then return priorTermDigits,priorTermExponent,priorTermReason end
			local term: string=powers[row][j]
			local digits,exponent,reason=nil :: string?,nil :: number?,nil :: string?
			if string.match(term,"^%d+$") then digits=term
			else
				local ctx: any={left=40000,value=0}
				nestedRow("{"..term.."}",R.cap,ctx)
				if ctx.value~=0 then digits=tostring_(ctx.value)
				else exponent=ctx.exponent; reason=if ctx.left<0 then "work-budget" else "symbolic-term" end
			end
			if #term<=128 and (not digits or #digits<=4096) and (row==parsedRow or row==priorRow or row==R.textRow or powers[row].text~=nil) then
				priorTermRow,priorTermIndex,priorTermDigits,priorTermExponent,priorTermReason=termRow,termIndex,termDigits,termExponent,termReason
				termRow,termIndex,termDigits,termExponent,termReason=row,j,digits,exponent,reason
			end
			return digits,exponent,reason
		end
		function B.exactTerm(row: Row,index: number): (string?,string?)
			local digits,_,reason=certifiedTerm(row,index)
			return digits,reason
		end
		local function evaluateExactRow(row: Row): (string?,string?)
			local t = rows[row]
			if not t then return nil,"invalid-row" end
			local b,h,r,len = parameters(t)
			if b==1 then return "1",nil end
			if h==1 then return B.exactTerm(row,1) end
			if b==2 and (h==2 or len>3) then return "4",nil end
			if len>3 then return nil,"symbolic-row" end
			if h==0 or r==0 then return nil,"symbolic-power" end
			local base: any = b
			if b==0 then
				base = B.exactTerm(row,1)
				if not base then return nil,"symbolic-power" end
			end
			local v: any = if b>0 and r==1 then safePower(b,h) elseif r==2 then smallTower(b,h) or 0 else 0
			if v==0 then v = certifiedArrow(base,h,r,{left=40000}) end
			if v==0 then return nil,"exact-limit" end
			local text = tostring_(v)
			return text,nil
		end
		local function smallMemoRow(row: Row): boolean
			return row==parsedRow or row==priorRow or row==R.textRow or (row.Runs<=32 and (not powers[row] or powers[row].text~=nil))
		end
		function B.evaluateExact(row: Row): (string?,string?)
			if exactRow and row==exactRow then return exactText,exactReason end
			if priorExactRow and row==priorExactRow then return priorExactText,priorExactReason end
			local text,reason=evaluateExactRow(row)
			if rows[row] and (not text or #text<=4096) and smallMemoRow(row) then
				priorExactRow,priorExactText,priorExactReason=exactRow,exactText,exactReason
				exactRow,exactText,exactReason=row,text,reason
			end
			return text,reason
		end
		-- Normalize H_r(10,2) to H_(r-1)(10,10). Heights are bounded by
		-- 10^^3, strictly below H_r(10,10), so consecutive rank bands cannot overlap.
		local function parameterText(row: Row,n: number,i: number,allowExponent: boolean?): string?
			if n~=0 then return tostring_(n) end
			local digits,exponent=certifiedTerm(row,i)
			if digits then return digits end
			if exponent and (i<=2 or allowExponent) then return "~"..tostring_(exponent) end
			return nil
		end
		local function towerKey(row: Row): (string?,string?)
			local b,h,r,n = parameters(rows[row])
			if b==0 and h==1 then
				local t = parameterText(row,0,1)
				if t and sbyte(t,1)==126 then b,h,n = 10,tonumber_(ssub(t,2)) :: number,2 end
			end
			if b~=10 or h==1 then return nil,nil end
			if n==2 and h>=10000 and h<=1e10 then
				if h==1e10 then return "2","3" end
				return "1",tostring_(h)
			end
			if n<3 then return nil,nil end
			if n>3 then
				if n==4 and h==2 and B.at(row,3)==1 and B.at(row,4)==2 then return "10","10" end
				-- When the last higher pilot disappears, rank is at least H_10(10).
				-- Require certified, positive coordinates throughout this upper interval.
				if h>=3 and not table.find(rows[row],0) then return "upper",nil end
				return nil,nil
			end
			local rank = parameterText(row,r,3)
			local height = parameterText(row,h,2)
			if not rank or not height then return nil,nil end
			if h==2 then
				if r==2 then return nil,nil end
				return ApexNum.Exact.sub(rank,1),"10"
			end
			return rank,height
		end
		function R.towerKey(row: Row): (string?,string?)
			if towerRow and row==towerRow then return towerRank,towerHeight end
			if priorTowerRow and row==priorTowerRow then return priorTowerRank,priorTowerHeight end
			local rank,height=towerKey(row)
			if smallMemoRow(row) and (not rank or #rank<=4096) and (not height or #height<=4096) then
				priorTowerRow,priorTowerRank,priorTowerHeight=towerRow,towerRank,towerHeight
				towerRow,towerRank,towerHeight=row,rank,height
			end
			return rank,height
		end
		local function digitOrder(x: string,y: string): number
			if x==y then return 0 end
			local a,b = sbyte(x,1)==126,sbyte(y,1)==126
			if a~=b then return if a then 1 else -1 end
			if #x>#y or (#x==#y and x>y) then return 1 end
			return -1
		end
		local function numericCoordinate(text: string): Input
			if sbyte(text,1)==126 then return "1e"..ssub(text,2) end
			local n=tonumber_(text)
			return if n and n<=MAX_SAFE_INTEGER then n else text
		end
		function B.evaluateApprox(row: Row): (Value?,string?)
			local value,reason=B.evaluate(row)
			if value then return value,reason end
			local t=rows[row]
			if not t then return nil,"invalid-row" end
			local b,h,r,len=parameters(t)
			if len>3 then return nil,reason end
			local bs=parameterText(row,b,1,true)
			local hs=if len==1 then "1" else parameterText(row,h,2,true)
			local rs=if len<3 then "1" else parameterText(row,r,3,true)
			if not bs or not hs or not rs then return nil,"symbolic-coordinate" end
			local x: any
			if hs=="1" then x=coerce(numericCoordinate(bs))
			else x=ApexNum.arrow(numericCoordinate(bs),numericCoordinate(rs),numericCoordinate(hs)) end
			if not isApexValue(x) or isNan(x.Mag) or x.Mag==HUGE then return nil,"unsupported-approximation" end
			return withApprox(x),nil
		end
		local function sameCoordinates(a: Row,b: Row): boolean
			local x,y = rows[a],rows[b]
			local i,j = 1,1
			while i<=#x and j<=#y do
				if x[i]~=y[j] or x[i]==0 then return false end
				local u,v = x[i+1],y[j+1]
				if u<=v then i+=2 end
				if v<=u then j+=2 end
			end
			while i<=#x and x[i]==1 do i+=2 end
			while j<=#y and y[j]==1 do j+=2 end
			return i>#x and j>#y
		end
		local function simpleParameters(row: Row): (number,number,number,boolean)
			local b,h,r,n=parameters(rows[row])
			if n==4 and h==2 and B.at(row,3)==1 and B.at(row,4)==2 then
				return b,b,b,b>=2
			end
			return b,h,r,n<=3 and b>=2 and h>=2 and r>=1
		end
		local function monotoneCompare(a: Row,b: Row): number?
			local ab,ah,ar,ac=simpleParameters(a)
			local bb,bh,br,bc=simpleParameters(b)
			if not ac or not bc then return nil end
			if ab==bb and ah==bh and (ar==br or (ab==2 and ah==2)) then return 0 end
			-- For positive integer base >=2 and height >=2, Knuth arrows
			-- are componentwise increasing, with the sole rank plateau (2,2).
			if ab<=bb and ah<=bh and ar<=br then return -1 end
			if ab>=bb and ah>=bh and ar>=br then return 1 end
			return nil
		end
		local function certifiedParametersCore(row: Row): (string?,string?,string?)
			local b,h,r,n=parameters(rows[row])
			local bs=parameterText(row,b,1,true)
			if not bs or bs=="1" then return nil,nil,nil end
			if n==4 and h==2 and B.at(row,3)==1 and B.at(row,4)==2 then return bs,bs,bs end
			if n<2 or n>3 then return nil,nil,nil end
			local hs=parameterText(row,h,2,true)
			local rs=if n==2 then "1" else parameterText(row,r,3,true)
			if not hs or hs=="1" or not rs then return nil,nil,nil end
			return bs,hs,rs
		end
		local function certifiedParameters(row: Row): (string?,string?,string?)
			local hit=if row==certifiedRow then certifiedTuple elseif row==priorCertifiedRow then priorCertifiedTuple else nil
			if hit then return hit.Base,hit.Height,hit.Rank end
			local b,h,r=certifiedParametersCore(row)
			if b and h and r and smallMemoRow(row) and #b+#h+#r<=4096 then
				priorCertifiedRow,priorCertifiedTuple=certifiedRow,certifiedTuple
				certifiedRow,certifiedTuple=row,{Base=b,Height=h,Rank=r}
			end
			return b,h,r
		end
		local function certifiedMonotone(a: Row,b: Row): number?
			local ab,ah,ar=certifiedParameters(a)
			local bb,bh,br=certifiedParameters(b)
			if not ab or not ah or not ar or not bb or not bh or not br then return nil end
			local cb,ch,cr=digitOrder(ab,bb),digitOrder(ah,bh),digitOrder(ar,br)
			if cb==0 and ch==0 and (cr==0 or (ab=="2" and ah=="2")) then return 0 end
			if cb<=0 and ch<=0 and cr<=0 then return -1 end
			if cb>=0 and ch>=0 and cr>=0 then return 1 end
			return nil
		end
		function B.compare(a: Row,b: Row): (number?,string?)
			if not rows[a] or not rows[b] then return nil,"invalid-row" end
			if R.sameRow(a,b) then return 0,nil end
			local proven=monotoneCompare(a,b)
			if proven~=nil then return proven,nil end
			local x,y = B.evaluateExact(a),B.evaluateExact(b)
			if x and y then return digitOrder(x,y),nil end
			if sameCoordinates(a,b) then return 0,nil end
			local ar,ah = R.towerKey(a)
			local br,bh = R.towerKey(b)
			if ar=="upper" and br=="upper" then return nil,"indeterminate" end
			if ar=="upper" and br then return 1,nil end
			if br=="upper" and ar then return -1,nil end
			if ar and ah and br and bh then return if ar==br then digitOrder(ah,bh) else digitOrder(ar,br),nil end
			if x and br then return -1,nil end
			if y and ar then return 1,nil end
			local extended=certifiedMonotone(a,b)
			if extended~=nil then return extended,nil end
			return nil,"indeterminate"
		end
		-- Promotion changes notation only. The arithmetic representation stays intact.
		local threshold = 4
		R.threshold = threshold
		local lastBase,lastHeight,lastRank,lastFlags,lastText = 0,0,0,0,""
		function ApexNum.setBEAFThreshold(height: number): boolean
			if type(height) ~= "number" or height < 3 or height > MAX_SAFE_INTEGER or height ~= floor(height) then return false end
			threshold,R.threshold = height,height
			limbCache.epoch += 1
			return true
		end
		function ApexNum.getBEAFThreshold(): number return threshold end
		function R.rowLabel(x: Value, force: boolean?): string?
			if x.Sign ~= 1 or x.Phase ~= 0 or (policy.limit and policy.limit < 3) then return nil end
			local b,h,r = x.Mag,0,0
			if x.Flags == 0 and b == 1e10 and #x.Layer == 1 and #x.Rank == 0 and #x.Count == 0 then
				b,h,r = 10,x.Layer[1]+2,2
			elseif x.Flags == FLAG_APPROXIMATE and #x.Layer == 0 and #x.Rank == 1 and #x.Count == 1 then
				h,r = x.Count[1]+1,x.Rank[1]
				if b < 2 or b > MAX_SAFE_INTEGER or b ~= floor(b) or r < 2 or r > MAX_SAFE_INTEGER or r ~= floor(r) then return nil end
			else return nil end
			if h < 2 or h > MAX_SAFE_INTEGER or h ~= floor(h) or (r == 2 and h < threshold and not force) then return nil end
			if b == lastBase and h == lastHeight and r == lastRank and x.Flags == lastFlags then return lastText end
			-- A canonical base-ten tower is exactly the inverse of arrow's fast path.
			-- Check other shapes against the actual kernel, including its small exceptions.
			if (r ~= 2 or b ~= 10 or x.Flags ~= 0 or h >= EXP_LIMIT) and not ApexNum.structuralEq(x,ApexNum.arrow(b,r,h)) then return nil end
			lastText = "{"..tostring_(b)..","..tostring_(h)..","..tostring_(r).."}"
			lastBase,lastHeight,lastRank,lastFlags = b,h,r,x.Flags
			return lastText
		end
		function B.isRow(value) return rows[value] ~= nil end
		function B.fromValue(value)
			local text = R.rowLabel(coerce(value),true)
			if not text then return nil end
			if lastLabel ~= text or not lastRow then lastLabel,lastRow = text,B.parse(text) end
			return lastRow
		end
		function B.resolve(row)
			if not rows[row] then return makeNaN() end
			local value = B.evaluate(row)
			return value or row
		end
		function ApexNum.isSymbolic(value: any): boolean
			if type(value) == "table" and value.__ApexToken == VALUE_TOKEN then return false end
			return isNestedHyperValue(value) or rows[value] ~= nil or (type(value) == "table" and value.Op ~= nil and value.Op ~= "int" and (ApexNum :: any).Adaptive.isExpression(value))
		end
		R.isRow,R.rowText,R.rowFormat = B.isRow,B.toString,B.format
		function R.numericRow(text)
			local row = B.parse(text)
			if row then return B.evaluate(row) or makeNaN() end
			return makeNaN()
		end
		-- Nested heights are expressions, not flat Bowers rows. Store each component
		-- using its numeric representation so threshold changes never affect BN1.
		function R.expression(node: any,checkpoint:(()->())?): string
			local out = {"BN1"}
			local size,anchor,window,span = 3,node,1,0
			local i = 1
			while true do
				if checkpoint and i%512==0 then checkpoint() end
				out[2*i] = R.storage(node.Base)
				out[2*i+1] = R.storage(node.Rank)
				size += #out[2*i]+#out[2*i+1]+2
				if size > 1048576 then error("BN1 byte budget exceeded",2) end
				node = node.Height
				if not isNestedHyperValue(node) then
					out[2*i+2] = if rows[node] then B.toString(node) else R.storage(node)
					if size+1+#out[2*i+2] > 1048576 then error("BN1 byte budget exceeded",2) end
					return table.concat(out,";")
				end
				-- Brent cycle detection keeps auxiliary state constant.
				if node == anchor then error("cyclic BN1 expression",2) end
				span += 1
				if span == window then anchor,window,span = node,window*2,0 end
				i += 1
			end
		end
		function R.readExpression(text,checkpoint:(()->())?)
			if #text > 1048576 then return makeNaN() end
			if sbyte(text,1) == 123 then
				local row = B.parse(text)
				return if row then B.resolve(row) else makeNaN()
			end
			if ssub(text,1,4) ~= "BN1;" then return makeNaN() end
			local pos,n = 1,0
			while true do
				local sep = sfind(text,";",pos,true)
				if not sep then break end
				n += 1
				if n > 524287 or sep == pos then return makeNaN() end
				if checkpoint and n%2048==0 then checkpoint() end
				pos = sep+1
			end
			if n < 3 or n%2 == 0 then return makeNaN() end
			local fields = string.split(text,";")
			local tail = fields[#fields]
			local h: any = if sbyte(tail,1) == 123 then B.parse(tail) else parseString(tail)
			if not h or (not rows[h] and not hasHyperTrusted(h)) then return makeNaN() end
			for i=#fields-2,2,-2 do
				if checkpoint and (#fields-i)%1024==0 then checkpoint() end
				h = ApexNum.hyperNested(parseString(fields[i]),parseString(fields[i+1]),h)
				if not isNestedHyperValue(h) then return makeNaN() end
			end
			return if R.expression(h,checkpoint) == text then h else makeNaN()
		end
		-- Cooperative codecs are opt-in. Keep the chain and numeric policy stable during callbacks.
		function ApexNum.encodeNested(x: NestedHyper,checkpoint:()->()): string
			assert(isNestedHyperValue(x) and type(checkpoint)=="function","expected nested value and callback")
			return R.expression(x,checkpoint)
		end
		function ApexNum.decodeNested(s:string,checkpoint:()->()): NestedHyper?
			if type(s)~="string" or ssub(s,1,4)~="BN1;" or type(checkpoint)~="function" then return nil end
			local ok,v = pcall(R.readExpression,s,checkpoint)
			return if ok and isNestedHyperValue(v) then v else nil
		end
		function ApexNum.formatBEAF(value: any, width: number?, places: number?): string
			if type(value) == "string" then value = B.parse(trim(value)) or ApexNum.fromString(value) end
			if rows[value] then return if width then B.format(value,width) else B.toString(value) end
			if isNestedHyperValue(value) then return ApexNum.formatNested(value,0,4,width) end
			local x = coerce(value)
			local text = R.rowLabel(x,true)
			if text and (not width or #text <= sanitizeFormatBudget(width)) then return text end
			return ApexNum.formatStandard(x,places,width)
		end
		R.beafFormat = ApexNum.formatBEAF
		ApexNum.BEAF = table.freeze(B)
	end
	return {}
end
