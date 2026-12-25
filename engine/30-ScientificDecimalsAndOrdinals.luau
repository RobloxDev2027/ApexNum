--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Ordinal = Types.Ordinal
type FormatOptions = Types.FormatOptions
type DecimalInput = Types.DecimalInput
type Precision = Types.Precision

-- Component installer
return function(imports: {
	ApexNum: any
}): {}
	local ApexNum = imports.ApexNum
	local function scientific(E: any)
	-- Decimal invariant: sign, nonzero coefficient without trailing zeroes,
	-- signed exponent of the leading digit. Exponents never pass through binary64.
	local function split(s: string): (number,string,string)
		assert(type(s) == "string" and #s <= 2*E.MAX_DIGITS+4,"decimal byte limit")
		local i = string.find(s,"[Ee]")
		local body = if i then string.sub(s,1,i-1) else s
		local exp = if i then string.sub(s,i+1) else "0"
		assert(string.match(exp,"^[+-]?%d+$"),"invalid exponent")
		exp = E.new(exp)
		local sign = if string.sub(body,1,1) == "-" then -1 else 1
		local start = if string.find(body,"^[+-]") then 2 else 1
		local dot = string.find(body,".",start,true)
		local digits = if dot then string.sub(body,start,dot-1)..string.sub(body,dot+1) else string.sub(body,start)
		assert(#digits <= E.MAX_DIGITS,"coefficient digit limit")
		assert(#digits > 0 and not string.find(digits,"%D"),"invalid decimal")
		local first = string.find(digits,"[1-9]")
		if not first then return 0,"0","0" end
		local last = #digits
		while string.byte(digits,last) == 48 do last -= 1 end
		local whole = if dot then dot-start else #digits
		return sign,string.sub(digits,first,last),E.add(exp,whole-first)
	end
	local point: (d: string,k: number) -> string
	point = function(d: string,k: number): string
		if k >= #d then return d..string.rep("0",k-#d) end
		return string.sub(d,1,k).."."..string.sub(d,k+1)
	end
	local function normalized(sign: number,d: string,e: string): string
		if sign == 0 then return "0" end
		return (if sign < 0 then "-" else "")..point(d,1).."e"..e
	end
	local D = {}
	function D.new(s: string): string return normalized(split(s)) end
	function D.cmp(a: string,b: string): number
		local x,p,e = split(a)
		local y,q,f = split(b)
		if x ~= y then return math.sign(x-y) end
		local c = E.cmp(e,f)
		if c ~= 0 then return x*c end
		return if p == q then 0 elseif p < q then -x else x
	end
	function D.mul(a: string,b: string): string
		local x,p,e = split(a)
		local y,q,f = split(b)
		if x*y == 0 then return "0" end
		local d = E.mul(p,q)
		local exp = E.add(E.add(e,f),#d-#p-#q+1)
		return D.new(normalized(x*y,d,exp))
	end
	function D.add(a: string,b: string): string
		local x,p,e = split(a)
		local y,q,f = split(b)
		if x == 0 then return normalized(y,q,f) end
		if y == 0 then return normalized(x,p,e) end
		local u,v = E.sub(e,#p-1),E.sub(f,#q-1)
		local low = if E.cmp(u,v)<0 then u else v
		local dx,dy = E.sub(u,low),E.sub(v,low)
		assert(#dx <= 6 and #dy <= 6 and assert(tonumber(dx))<=E.MAX_DIGITS and assert(tonumber(dy))<=E.MAX_DIGITS,"alignment limit")
		local t = E.add((if x<0 then "-" else "")..p.."e"..dx,(if y<0 then "-" else "")..q.."e"..dy)
		if t == "0" then return "0" end
		return D.new(t.."e"..low)
	end
	function D.sub(a: string,b: string): string
		local y,q,f = split(b)
		return D.add(a,normalized(-y,q,f))
	end
	local units = {"","K","M","B","T","Qa","Qi","Sx","Sp","Oc","No","Dc"}
	local function roundDigits(d: string,n: number,mode: string,sign: number): (string,number)
		assert(mode == "towardZero" or mode == "halfEven" or mode == "halfUp" or mode == "ceil" or mode == "floor","invalid rounding")
		if #d <= n then return d,0 end
		local part = string.sub(d,1,n)
		local nextDigit = string.byte(d,n+1)-48
		local up = (mode == "ceil" and sign>0) or (mode == "floor" and sign<0)
		if mode == "halfEven" or mode == "halfUp" then
			up = nextDigit>5 or (nextDigit==5 and (mode=="halfUp" or #d>n+1 or string.byte(d,n)%2==1))
		end
		if up then part = E.add(part,1) end
		if #part > n then return "1",1 end
		return part,0
	end
	local label: (d: string,k: number,n: number,pad: boolean) -> string
	label = function(d: string,k: number,n: number,pad: boolean): string
		if pad then d ..= string.rep("0",n-#d) end
		local s = point(d,k)
		if not pad and #d>k then s = string.gsub(string.gsub(s,"0+$",""),"%.$","") end
		return s
	end
	function D.format(s: string,options: FormatOptions?): string
		local opt: FormatOptions = options or {}
		local n = opt.SignificantDigits or opt.Precision or opt.Places or 3
		assert(n>=1 and n<=256 and n==math.floor(n),"invalid significant digits")
		local mode = opt.Rounding or "towardZero"
		local sign,d,e = split(s)
		local prefix = if sign<0 then "-" else ""
		local coeff,carry = roundDigits(d,n,mode,sign)
		if carry>0 then e=E.add(e,1) end
		local pad = opt.TrailingZeros == true
		local body: string
		if #e<=2 and E.cmp(e,0)>=0 and E.cmp(e,35)<=0 and (opt.Style or opt.Notation)~="scientific" then
			local p = assert(tonumber(e))
			body = label(coeff,p%3+1,n,pad)..units[math.floor(p/3)+1]
		else
			local exponent = e
			local m = if string.sub(e,1,1)=="-" then string.sub(e,2) else e
			if #m>=7 and #m<=36 and (opt.Style or opt.Notation)~="scientific" then
				local z = string.gsub(m,"0+$","")
				local places = n+(#m-1)%3
				local h,c = roundDigits(z,places,mode,if m==e then 1 else -1)
				local p = #m-1+c
				if p<36 then exponent = (if m==e then "" else "-")..label(h,p%3+1,n+p%3,pad)..units[math.floor(p/3)+1] end
			end
			body = label(coeff,1,n,pad).."E"..exponent
		end
		local result = prefix..body
		if opt.Lowercase then result = string.lower(result) end
		if opt.MaxChars and #result>opt.MaxChars then return string.sub("...",1,math.max(0,opt.MaxChars)) end
		return result
	end
	return table.freeze(D)
	end
	local E = ApexNum.Exact
	ApexNum.Scientific = scientific(E)
	local factory = ApexNum.precision
	function ApexNum.precision(digits:number,work:number?): Precision
		local p = factory(digits,work)
		return table.freeze({Exact=p.Exact,Rational=p.Rational,Cache=p.Cache,Scientific=scientific(p.Exact)}) :: any
	end
	-- Descending Cantor normal forms. Private terms prevent forged or mutated indices.
	type Term = {e:Ordinal,c:string}
	type Meta = {terms:{Term},wire:string,depth:number}
	local issued: {[Ordinal]:Meta} = setmetatable({}, {__mode="ks"}) :: any
	local O = {}
	local info: (x:Ordinal) -> Meta
	info = function(x:Ordinal): Meta return assert(issued[x],"expected ordinal") end
	local natural: (x:DecimalInput) -> string
	natural = function(x:DecimalInput): string
		local n = E.new(x)
		assert(string.match(n,"^%d+$"),"natural coefficient required")
		return n
	end
	local function make(t:{Term}): Ordinal
		assert(#t<=512,"ordinal term budget")
		local w,n,d,size,high = "0","0",0,2,false
		for _,v in t do
			local child = info(v.e)
			d = math.max(d,child.depth+1)
			size += #child.wire+#v.c+2
			if child.wire=="w0+0" then n=v.c elseif child.wire=="w0+1" then w=v.c else high=true end
		end
		assert(d<=64 and size<=65536,"ordinal budget")
		local wire = "w"..w.."+"..n
		if high then
			local parts: {string} = {}
			for i,v in t do parts[i]=v.c.."("..info(v.e).wire..")" end
			wire = "["..table.concat(parts).."]"
		end
		local x: Ordinal = {Omega=w,Finite=n}
		issued[x] = {terms=t,depth=d,wire=wire}
		return table.freeze(x) :: Ordinal
	end
	local zero = make({})
	local one = make({{e=zero,c="1"}})
	function O.new(w:DecimalInput,n:DecimalInput): Ordinal
		local a,b = natural(w),natural(n)
		local t: {Term} = {}
		if a~="0" then table.insert(t,{e=one,c=a}) end
		if b~="0" then table.insert(t,{e=zero,c=b}) end
		return make(t)
	end
	function O.cmp(x:Ordinal,y:Ordinal): number
		local a,b = info(x),info(y)
		if a.wire==b.wire then return 0 end
		for i=1,math.min(#a.terms,#b.terms) do
			local u,v = a.terms[i],b.terms[i]
			local k = O.cmp(u.e,v.e)
			if k~=0 then return k end
			if u.c~=v.c then return E.cmp(u.c,v.c) end
		end
		return math.sign(#a.terms-#b.terms)
	end
	function O.add(x:Ordinal,y:Ordinal): Ordinal
		local a,b = info(x).terms,info(y).terms
		if #b==0 then return x end
		local t: {Term} = {}
		for _,v in a do
			local k = O.cmp(v.e,b[1].e)
			if k<0 then break end
			if k==0 then
				table.insert(t,{e=v.e,c=E.add(v.c,b[1].c)})
				for i=2,#b do table.insert(t,b[i]) end
				return make(t)
			end
			table.insert(t,v)
		end
		for _,v in b do table.insert(t,v) end
		return make(t)
	end
	function O.omegaPow(x:Ordinal): Ordinal return make({{e=x,c="1"}}) end
	function O.mul(x:Ordinal,y:Ordinal): Ordinal
		local a,b = info(x).terms,info(y).terms
		if #a==0 then return zero end
		local t: {Term} = {}
		for _,v in b do
			if #info(v.e).terms==0 then
				table.insert(t,{e=a[1].e,c=E.mul(a[1].c,v.c)})
				for i=2,#a do table.insert(t,a[i]) end
			else
				table.insert(t,{e=O.add(a[1].e,v.e),c=v.c})
			end
		end
		return make(t)
	end
	function O.pow(x:Ordinal,k:number): Ordinal
		info(x)
		assert(k>=0 and k<=9007199254740991 and k%1==0,"finite natural power required")
		local r = one
		while k>0 do
			if k%2==1 then r=O.mul(r,x) end
			k=math.floor(k/2)
			if k>0 then x=O.mul(x,x) end
		end
		return r
	end
	function O.isSuccessor(x:Ordinal): boolean return info(x)~=nil and x.Finite~="0" end
	function O.isLimit(x:Ordinal): boolean return #info(x).terms>0 and x.Finite=="0" end
	local function drop(x:Ordinal): Ordinal
		local t = table.clone(info(x).terms)
		local last = t[#t]
		if last.c=="1" then table.remove(t) else t[#t]={e=last.e,c=E.sub(last.c,1)} end
		return make(t)
	end
	function O.fundamental(x:Ordinal,n:DecimalInput): Ordinal
		assert(O.isLimit(x),"nonzero limit required")
		local t = info(x).terms
		local e,k = t[#t].e,natural(n)
		if O.isSuccessor(e) then
			if k=="0" then return drop(x) end
			return O.add(drop(x),make({{e=drop(e),c=k}}))
		end
		return O.add(drop(x),O.omegaPow(O.fundamental(e,k)))
	end
	function O.encode(x:Ordinal): string return info(x).wire end
	function O.decode(s:string): Ordinal
		assert(type(s)=="string" and #s<=65536,"ordinal byte limit")
		local p = 1
		local digits: () -> string
	digits = function(): string
			local i,j = string.find(s,"%d+",p)
			assert(i==p and j,"expected digits")
			local start = p
			p = (j :: number)+1
			return string.sub(s,start,p-1)
		end
		local function take(c:string)
			assert(string.sub(s,p,p)==c,"invalid ordinal delimiter")
			p += 1
		end
		local read: (depth:number) -> Ordinal
		read = function(depth:number): Ordinal
			assert(depth<=64,"ordinal depth budget")
			if string.byte(s,p)==119 then
				p += 1
				local w = digits()
				take("+")
				return O.new(w,digits())
			end
			take("[")
			local t: {Term} = {}
			while string.byte(s,p)~=93 do
				assert(#t<512,"ordinal term budget")
				local c = natural(digits())
				assert(c~="0","zero coefficient")
				take("(")
				local e = read(depth+1)
				take(")")
				assert(#t==0 or O.cmp(t[#t].e,e)>0,"unordered ordinal")
				table.insert(t,{e=e,c=c})
			end
			p += 1
			return make(t)
		end
		local x = read(0)
		assert(info(x).wire==s,"noncanonical ordinal")
		return x
	end
	ApexNum.Ordinal = table.freeze(O)
	return {}
end
