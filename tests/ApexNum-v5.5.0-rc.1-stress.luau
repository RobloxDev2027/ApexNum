--!native
--!optimize 2
local A=require("../ApexNum")
local B=A.BEAF
local checks,seed=0,772255
local function rand(maximum) seed=seed*48271%2147483647; return seed%maximum+1 end
local function check(ok,why) checks+=1;assert(ok,why) end
for i=1,100000 do
 local a,b=rand(100000000)/2^rand(20),rand(100000000)/2^rand(20)
 if i%3==0 then a=-a end
 if i%5==0 then b=-b end
 -- All native narrow values have the same representability check.
 local values={a,math.abs(a),rand(100000000),A.new(a)}
 local result=A.batchMul(values,b)
 for j,v in values do check(A.structuralEq(result[j],A.mul(v,b)),"batch parity") end
 check(A.structuralEq(A.product({a,b}),A.mul(a,b)),"product pair exactness")
end
for i=1,50000 do
 local a=A.Exact.add("9007199254740992",tostring(rand(1000000)))
 local b=A.Exact.add(a,1)
 local t1,t2
 if i%3==0 then t1,t2="{"..a..",3,2}","{"..b..",3,2}"
 elseif i%3==1 then t1,t2="{3,"..a..",2}","{3,"..b..",2}"
 else t1,t2="{3,3,"..a.."}","{3,3,"..b.."}" end
 local x,y=assert(B.parse(t1)),assert(B.parse(t2))
 check(B.compare(x,y)==-1 and B.compare(y,x)==1,"arbitrary-coordinate monotone order")
 if i%100==0 then
  local s,p=A.lbencodeRow(x,2)
  check(A.structuralEq(x,assert(A.lbdecodeRow(s,p,2))),"AL5 roundtrip")
 end
end
for i=1,10000 do
 local exponent=rand(9000000)
 if i%2==0 then exponent=-exponent end
 local text="1.234567e"..exponent
 local value=A.new(text)
 local width=rand(77)+3
 for _,style in {"unicode","compactExponent"} do
  local out=A.format(value,4,style,width)
  check(#out<=width and #out>0 and out~="NaN","new format byte budget")
  local opts={Style=style,Places=4,MaxChars=width,Locale="fr-FR",ShowPlus=true}
  local o=A.formatWith(value,opts)
  local f=A.compileFormatter(opts)
  check(o==f(value) and #o<=width,"compiled localized width and parity")
 end
end
print("stress checks",checks,"failures",0)
