--!native
--!optimize 2
do
local A = require("../ApexNum")
local B = A.BEAF
local failures,checks=0,0
local function check(ok,label)
 checks+=1
 if not ok then failures+=1; print("FAIL",label) end
end
assert(A.setCoordLimbLimit(nil))
local fields=table.create(40000)
for i=1,40000 do fields[i]=tostring(123456789000000+i).."*3" end
local input="{"..table.concat(fields,",").."}"
local row=assert(B.parse(input))
local text=assert(B.toString(row))
local restored=B.parse(text)
check(#text<=1048576,"canonical output stays inside parser byte limit")
check(restored~=nil and A.structuralEq(row,restored),"large compressed row canonical round trip")
local ok,score,wire=pcall(A.lbencodeRow,row,1)
check(ok and A.lbdecodeRow(score,wire,1)~=nil,"large compressed row AL5 round trip")
check(B.format(row,9)=="B120,000","bounded format of large compressed row")
assert(A.setCoordLimbLimit(1024))
local function compare(a,b,expected)
 local x,y=assert(B.parse(a)),assert(B.parse(b))
 check(B.compare(x,y)==expected,a.." compare "..b)
 check(B.compare(y,x)==-expected,b.." reverse")
end
compare("{2,100,2}","{2,101,2}",-1)
compare("{3,20,3}","{4,20,3}",-1)
compare("{3,20,2}","{3,21,3}",-1)
compare("{2,2,100}","{2,2,1000}",0)
compare("{3,2,1,2}","{3,3,3}",0)
print("checks",checks,"failures",failures)
assert(failures==0)
end
do
local A=require("../ApexNum")
local C=A.Compact
local failures,checks=0,0
local function check(ok,why)
 checks+=1
 if not ok then failures+=1;print("FAIL",why) end
end
for _,pair in {{10,3},{1e14,1.1},{1.1,2.3},{4,2},{5,0},{-10,3},{1000000000000000,1.25}} do
 local a,b=pair[1],pair[2]
 for _,op in {"add","sub","mul","div"} do
  local value,why=C[op](assert(C.pack(a)),assert(C.pack(b)))
  check(value~=nil and A.structuralEq(assert(C.unpack(value)),A[op](A.new(a),A.new(b))),op.." "..a.." "..b.." "..tostring(why))
 end
end
for _,bad in {false,true,buffer.create(1),function() end,{},setmetatable({}, {__index=function() error("hostile") end})} do
 local ok,x=pcall(C.pack,bad)
 check(ok and x==nil,"reject unsupported compact input "..typeof(bad))
end
local ok,x=pcall(C.pack,nil)
check(ok and x==nil,"reject nil compact input")
for _,rhs in {1.1,2.3,-3.4,10,1e-14} do
 local values={1.1,2.3,-3.4,1e14,1000000000000000,10,A.new(1.1),A.new(3.4)}
 for _,op in {"add","mul"} do
  local result=(if op=="add" then A.batchAdd else A.batchMul)(values,rhs)
  for i,v in values do check(A.structuralEq(result[i],A[op](v,rhs)),"batch "..op.." "..i.." "..rhs) end
 end
end
print("checks",checks,"failures",failures)
assert(failures==0)
end
