--!strict
--!optimize 2
-- Use an isolated place in Studio. This temporarily changes coordinate policy, without yielding.
local A: any = require(game:GetService("ReplicatedStorage"):WaitForChild("ApexNum") :: ModuleScript)
local B = A.BEAF
local old = A.getCoordLimbLimit()
local function run()
 assert(A.VERSION=="5.3.0-rc.3" and A.Version==A.VERSION and A.getReleaseInfo().Version==A.VERSION)
 assert(A.setCoordLimbLimit(1024))
 assert(A.selfCheck())
 local example = assert(B.parse("{3,{2,3}}"))
 local other = assert(B.parse("{{2,3}^2^2}"))
 print("Coordinates", (B.exactTerm(example,1)), (B.exactTerm(example,2)))
 print("Whole row", (B.evaluateExact(example)))
 print("4096 example", (B.exactTerm(other,1)))
 assert(B.exactTerm(example,1)=="3" and B.exactTerm(example,2)=="8")
 assert(B.evaluateExact(example)=="6561" and B.exactTerm(other,1)=="4096")
 local groups,ranked,calls = 0,0,0
 local function roundtrip(value: any,encode: any): number
  local score,p = encode(value)
  assert(A.lbvalidateScore(score) and A.lbvalidate(score,p))
  local decoded,why = A.lbtrydecode(score,p)
  assert(decoded and A.isFinite(decoded) and A.structuralEq(value,decoded),why or "structure")
  return #p
 end
 local inputs: {any} = {0,1,-1,100,-100,1e-300,1e100,1e308,"1e309","1e1000","1e1000000","1e1000000000","1e1000000000000","9007199254740991"}
 for _,input in inputs do
  roundtrip(input,A.lbencode)
  roundtrip(input,A.lbencodeCompact)
  groups+=2
 end
 local cap = A.MAX_COMPRESSED_LIMBS
 assert(cap==3000000000000000)
 for _,n in {1024,0} do
  local limit: number? = if n==0 then nil else n
  assert(A.setCoordLimbLimit(limit) and A.getCoordLimbLimit()==limit)
  for _,d in {1,2,16,64,128,256,512,1024,1025,2048,4096,10000,100000,1000000,1000000000,1000000000000,cap-1,cap,cap+1} do
   local c = A.repeatedCoord(100,d)
   if d>(limit or cap) then assert(c==nil)
   else
    assert(c and #c==d)
    local v = A.fromRecursiveLayer(c,100)
    assert(A.isFinite(v) and #v.Layer==d and v.Layer[d]==100)
    local l3,l4 = roundtrip(v,A.lbencode),roundtrip(v,A.lbencodeCompact)
    if d==cap then assert(l3<=59 and l4<=30) end
    if d==16 then assert(l4<=21) end
    print("Depth",n,d,l3,l4,A.format(v,3,"standard",80))
   end
   groups+=1
  end
 end
 local samples = {"{1,2}","{2,3}","{10,10}","{10,10,2}","{10,10,3}","{10,10,10}","{1,2,3,4,5}","{1,2,3,4,5,6,7,8,9,10}","{10,10,10,10,10,10,10,10}","{10,100,1000,10000}","{10,10^10,3}","{10,10,10^10}","{10,10^10^10,3}","{10,10,3,4^5,6}","{10,10^100,10^1000}"}
 for _,s in samples do
  local row = assert(B.parse(s))
  local score,p,status = A.lbencode(row)
  local key,q = A.lbencodeCompact(s)
  assert(key==score and p==q and p:sub(1,4)=="AL5|")
  local back,err,rev = A.lbdecodeRow(score,p,1)
  assert(back and rev==1 and A.structuralEq(row,back),err)
  assert(A.structuralEq(row,A.lbdecode(score,p)))
  local nextKey,nextPayload = A.lbencode(back)
  assert(nextKey==score and nextPayload==p and not A.lbdecodeRow(score,p.."X"))
  assert(B.toString(row)==A.formatBEAF(back,32) and A.formatBEAF(back,64)==B.toString(row))
  if score then ranked+=1; assert(A.lbvalidateScore(score)) else assert(status=="unranked") end
  print("AL5",B.toString(back),score or status,#p)
  groups+=1
 end
 local styles = A.listFormats()
 assert(#styles==20)
 for _,s in {"1.234567e1000","1.234567e1000000000","{10,10,3}","{1,2,3,4,5,6,7,8,9,10}","{10,10^10,3}"} do
  local value = A.fromString(s)
  for _,style in styles do
   local t = A.format(value,3,style,80)
   assert(type(t)=="string" and #t>0 and t~="NaN",style)
   if style~="exact" and style~="raw" then assert(#t<=80) end
   calls+=1
  end
  groups+=1
 end
 assert(groups==86 and calls==100)
 print("Original groups",groups,"formats",calls,"ranked",ranked,"unranked",15-ranked)
 for _,limit in {1,8,16,63,64,128,1023,1024,1025,4096} do
  assert(A.setCoordLimbLimit(limit))
  assert(B.parse("{10*"..limit.."}") and not B.parse("{10*"..(limit+1).."}"))
  assert(A.repeatedCoord(100,limit) and not A.repeatedCoord(100,limit+1))
 end
 assert(A.setCoordLimbLimit(nil))
 local huge = assert(B.parse("{10^2*"..cap.."}"))
 local score,p = A.lbencode(huge)
 assert(not B.parse("{10*"..(cap+1).."}"))
 assert(A.setCoordLimbLimit(1024))
 assert(not B.parse(B.toString(huge)))
 local restored = assert(A.lbdecodeRow(score,p))
 assert(A.structuralEq(huge,restored) and B.at(restored,cap)==100)
 local k,w = A.lbencode("{10,10,1025}")
 local nk,nw,changed = A.lbencodeMax(k,w,"{10,11,1025}")
 assert(nk==k and changed and nw~=w and A.lbdecodeRow(nk,nw,2))
 assert(A.format("{10,10^10,3}",3,"beaf",80)=="{10,10^10,3}")
 print("Additional checks passed",A.VERSION)
 return true
end
local ok,why = pcall(run)
assert(A.setCoordLimbLimit(old) and A.getCoordLimbLimit()==old,"Failed to restore policy")
assert(ok,tostring(why))
print("Restored limit",old)
