--!native
--!optimize 2
local A = if game then require(game:GetService("ReplicatedStorage").ApexNum) else require("../ApexNum")
local E = A.Exact
local Cases = {}
local function near(v, expected)
	local n = A.toNumber(v)
	return A.isFinite(v) and math.abs(n-expected) <= 1e-10 * math.max(1, math.abs(expected))
end
local function integer(n) return if n==0 then "0" else string.format("%.0f",n) end
local function pick(i, functions)
	return functions[i % #functions + 1]
end
local function inputs(i)
	local a = i * 7919 % 2001 - 1000
	local b = i * 104729 % 1999 - 999
	return a, if b == 0 then 1 else b
end
local function group(name, fn) Cases[#Cases+1] = {name,fn} end

group("arithmetic", function(i)
	local a,b = inputs(i)
	local x,y = A.new(a), A.new(b)
	local op = i%4
	if op==0 then return near(A.add(x,y),a+b) elseif op==1 then return near(A.sub(x,y),a-b) elseif op==2 then return near(A.mul(x,y),a*b) else return near(A.div(x,y),a/b) end
end)
group("comparison and signs",function(i)
	local a,b = inputs(i)
	local x,y = A.new(a),A.new(b)
	local c = if a<b then -1 elseif a>b then 1 else 0
	return A.cmp(x,y)==c and A.eq(x,y)==(a==b) and A.neq(x,y)==(a~=b) and A.lt(x,y)==(a<b) and A.lte(x,y)==(a<=b) and A.gt(x,y)==(a>b) and A.gte(x,y)==(a>=b) and near(A.min(x,y),math.min(a,b)) and near(A.max(x,y),math.max(a,b)) and A.signum(x)==math.sign(a)
end)
group("rounding and integer predicates",function(i)
	local a = inputs(i)
	local n = a/8
	local x = A.new(n)
	local t = if n<0 then math.ceil(n) else math.floor(n)
	return near(A.floor(x),math.floor(n)) and near(A.ceil(x),math.ceil(n)) and near(A.trunc(x),t) and near(A.round(x),math.round(n)) and near(A.fract(x),n-t) and A.isInteger(x)==(n==t) and A.isEven(x)==(n==t and n%2==0) and A.isOdd(x)==(n==t and n%2==1)
end)
group("powers and roots",function(i)
	local n = i%1000+1
	local op = i%6
	if op==0 then return near(A.sqrt(A.new(n*n)),n) elseif op==1 then return near(A.cbrt(A.new(-n^3)),-n) elseif op==2 then return near(A.powInt(A.new(-n),3),-n^3) elseif op==3 then return near(A.square(n),n*n) elseif op==4 then return near(A.cube(n),n^3) else return near(A.root(A.new(n^4),4),n) end
end)
group("logarithms",function(i)
	local n = i%1000+1
	local x = A.new(n)
	local op = i%4
	if op==0 then return near(A.log10(x),math.log10(n)) elseif op==1 then return near(A.ln(x),math.log(n)) elseif op==2 then return near(A.log2(x),math.log(n,2)) else return near(A.log(x,3),math.log(n,3)) end
end)
group("exponentials and stable near-zero",function(i)
	local n = (i%201-100)/10
	local x = A.new(n)
	local op = i%5
	if op==0 then return near(A.exp(x),math.exp(n)) elseif op==1 then return near(A.exp2(x),2^n) elseif op==2 then return near(A.pow10(x),10^n) elseif op==3 then return near(A.expm1(x),math.exp(n)-1) else local t=n/20; return near(A.log1p(A.new(t)),math.log(1+t)) end
end)
group("remainder and division",function(i)
	local a,b = inputs(i)
	local x,y = A.new(a),A.new(b)
	local q,r = A.divmod(x,y)
	return near(q,math.floor(a/b)) and near(r,a%b) and near(A.mod(x,y),a%b) and near(A.rem(x,y),math.fmod(a,b))
end)
group("combinatorics and integer math",function(i)
	local a,b = inputs(i)
	a,b = math.abs(a),math.abs(b)
	local x,y = a,b
	while y~=0 do x,y=y,x%y end
	local n = i%12+2
	return near(A.gcd(a,b),x) and near(A.lcm(a,b),if a==0 then 0 else a/x*b) and near(A.binomial(n,2),n*(n-1)/2) and near(A.permutation(n,2),n*(n-1)) and near(A.factorial(i%5),({1,1,2,6,24})[i%5+1])
end)
group("aggregate functions",function(i)
	local a,b = inputs(i)
	local x,y = math.abs(a)+1,math.abs(b)+1
	return near(A.sum({a,b,-a}),b) and near(A.mean({a,b}), (a+b)/2) and near(A.product({a,b,2}),a*b*2) and near(A.geometricMean({x,y}),math.sqrt(x*y)) and near(A.harmonicMean({x,y}),2/(1/x+1/y))
end)
group("batch arithmetic",function(i)
	local a,b = inputs(i)
	local x = {A.new(a),A.new(b),A.new(1)}
	local out = {A.new(0),A.new(0),A.new(0)}
	local v = A.batchAdd(x,b)
	A.batchMulInto(out,x,2)
	return near(v[1],a+b) and near(v[2],b+b) and near(out[1],2*a) and near(out[2],2*b) and near(out[3],2) and near(x[1],a)
end)
group("mutation and alias safety",function(i)
	local a,b = inputs(i)
	local x,y = A.new(a),A.new(b)
	local out = A.new(0)
	local op=i%5
	if op==0 then A.addInto(out,x,y);return near(out,a+b) elseif op==1 then A.subInto(out,x,y);return near(out,a-b) elseif op==2 then A.mulInto(out,x,y);return near(out,a*b) elseif op==3 then A.divInto(out,x,y);return near(out,a/b) else A.addeq(x,y);return near(x,a+b) and near(y,b) end
end)
group("trusted Fast math",function(i)
	local a,b = inputs(i)
	local x,y=A.new(a),A.new(b)
	local op=i%6
	if op==0 then return near(A.Fast.add(x,y),a+b) elseif op==1 then return near(A.Fast.subNumber(x,b),a-b) elseif op==2 then return near(A.Fast.mul(x,y),a*b) elseif op==3 then return near(A.Fast.divNumber(x,b),a/b) elseif op==4 then return A.Fast.cmp(x,y)==A.cmp(x,y) else return A.Fast.eq(x,y)==A.eq(x,y) end
end)
group("constructors and parsing",function(i)
	local a = inputs(i)
	local x=A.new(a)
	local out=A.new(0)
	A.fromStringInto(out,integer(a))
	return A.structuralEq(out,x) and A.structuralEq(A.fromString(integer(a)),x) and near(A.fromScientific(a,1),a*10) and A.validate(x,true)
end)
group("layered magnitude arithmetic",function(i)
	local exp=1000+i%10000
	local x=A.new("1e"..exp)
	local y=A.new("1e"..(exp+1))
	local n=i%9+1
	return A.isFinite(x) and A.lt(x,y) and near(A.log10(A.mul(x,y)),2*exp+1) and near(A.div(y,x),10) and A.structuralEq(A.Fast.addNumber(x,n),A.add(x,n)) and A.structuralEq(A.Fast.subNumber(x,n),A.sub(x,n))
end)
group("special values and zero domains",function(i)
	local v=if i%3==0 then A.new("1e-1000") elseif i%3==1 then A.new("-1e-1000") else A.new(i)
	local q,r=A.divmod(A.ZERO,v)
	return A.isZero(A.mod(A.ZERO,v)) and A.isZero(A.rem(A.ZERO,v)) and A.isZero(q) and A.isZero(r) and A.isNaN(A.div(A.ZERO,A.ZERO)) and A.isNaN(A.mul(A.ZERO,A.POSITIVE_INFINITY)) and A.isInfinity(A.log10(A.ZERO)) and A.isNegative(A.log10(A.ZERO))
end)
group("hyperoperations",function(i)
	local op=i%6
	if op==0 then return near(A.tetr(2,3),16) elseif op==1 then return near(A.pent(2,3),65536) elseif op==2 then return near(A.hex(2,2),4) elseif op==3 then return near(A.arrow(2,i%60+3,2),4) elseif op==4 then return A.isFinite(A.pent(10,i%15+3)) else return A.structuralEq(A.pent(2,3),A.Fast.pent(A.new(2),A.new(3))) end
end)
local formatter=A.compileFormatter({Style="standard",Places=2})
group("formatting and cache",function(i)
	local a=inputs(i)
	local v=A.new(a*1000)
	local f=A.format(v,2,"standard")
	return type(f)=="string" and #f>0 and f==formatter(v) and type(A.format(v,2,"scientific"))=="string" and type(A.formatEngineering(v,2))=="string"
end)
group("AP2 roundtrip",function(i)
	local a=inputs(i)
	local v=if i%3==0 then A.new("1e"..(1000+i%500)) elseif i%3==1 then A.new("-1e-"..(1000+i%500)) else A.new(a)
	local t=A.toString(v)
	return A.structuralEq(v,A.fromString(t)) and A.validate(v,true)
end)
group("leaderboard payload",function(i)
	local a=inputs(i)
	local v=if i%2==0 then A.new(a) else A.new("1e"..(1000+i%300))
	local score,payload=A.lbencode(v)
	return A.structuralEq(v,A.lbdecode(score,payload)) and A.lbjoin(A.lbchunk(payload,1024))==payload and A.structuralEq(v,A.lbunpack(A.lbpack(v)))
end)
group("exact decimal add and subtract",function(i)
	local a,b=inputs(i)
	return E.add(integer(a),integer(b))==integer(a+b) and E.sub(integer(a),integer(b))==integer(a-b) and E.add("0.1","0.2")=="0.3" and E.sub(E.add("1e1000",a),"1e1000")==integer(a)
end)
group("exact multiplication and powers",function(i)
	local a,b=inputs(i)
	return E.mul(integer(a),integer(b))==integer(a*b) and E.pow(integer(a),3)==integer(a^3) and E.mul("0.125","0.008")=="0.001"
end)
group("exact division and remainder",function(i)
	local a,b=inputs(i)
	local q,r=E.divmod(a,b)
	local t,exact=E.div(a,b,0)
	local trunc=if a/b<0 then math.ceil(a/b) else math.floor(a/b)
	return q==integer(math.floor(a/b)) and r==integer(a%b) and t==(if trunc==0 then "0" else integer(trunc)) and exact==(a%b==0) and E.rem(a,b)==integer(math.fmod(a,b))
end)
group("exact large decimal retention",function(i)
	local zeros= i%128+20
	local big="1"..string.rep("0",zeros)
	local offset=i%9+1
	local v=E.add(big,offset)
	return v=="1"..string.rep("0",zeros-1)..offset and E.sub(v,big)==tostring(offset) and E.cmp(v,big)==1 and E.new("-000.0100")=="-0.01"
end)
group("interpolation and geometry",function(i)
	local a,b=inputs(i)
	local t=(i%101)/100
	return near(A.lerp(a,b,t),a+(b-a)*t) and near(A.hypot(a,b),math.sqrt(a*a+b*b)) and near(A.clamp(a,-100,100),math.clamp(a,-100,100)) and (a==b or near(A.inverseLerp(a,b,a+(b-a)*t),t))
end)
group("hierarchy and cancellation",function(i)
	local n=i%100+20
	local x=A.fromLayer(1,n)
	local y=A.fromLayerValue(1,n)
	return A.eq(x,y) and near(A.log10(x),n) and near(A.sum({x,1,A.neg(x)}),1) and A.structuralEq(A.clone(x),x)
end)

local passed,failed=0,0
local perGroup=40000
for _,case in ipairs(Cases) do
	local name,fn=table.unpack(case)
	local successes=0
	for i=1,perGroup do
		local ok,result=pcall(fn,i)
		if ok and result==true then successes+=1;passed+=1
		else
			failed+=1
			if failed<=25 then print("FAIL "..name.." case "..i.." "..tostring(result)) end
		end
	end
	print(string.format("STRESS %s %d/%d",name,successes,perGroup))
end
print(string.format("STRESS TOTAL %d/%d PASS | %d FAIL | %d GROUPS",passed,passed+failed,failed,#Cases))
assert(#Cases==25 and passed+failed==1000000 and failed==0,"Stress failures")
