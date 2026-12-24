--!native
--!optimize 2
-- Install in ServerScriptService. Optionally add rc.1 as ApexNumRC1.
local store = game:GetService("ReplicatedStorage")
local function yieldBatch() task.wait() end
local function bench(A: any)
 local B = A.BEAF
 local N = 256
 local texts,rows,keys3,wires3,keys4,wires4,keys5,wires5,values,coords,exact = {},{},{},{},{},{},{},{},{},{},{}
 for i=1,N do
  texts[i] = "{"..(i+2)..",{2,1}}"
  rows[i] = assert(B.parse(texts[i]))
  keys3[i],wires3[i] = A.lbencode(i)
  keys4[i],wires4[i] = A.lbencodeCompact(i)
  keys5[i],wires5[i] = A.lbencodeRow(rows[i],i)
  values[i] = A.new((i+101)/100,1000+i)
  coords[i] = A.fromRecursiveLayer(A.repeatedCoord(i+100,16),100)
  exact[i] = tostring(i+2)
 end
 local function measure(label: string,callback: (number)->number)
  local samples = {}
  local sink = 0
  for b=0,31 do
   local start = os.clock()
   for _=1,4 do
    for i=1,N do sink+=callback(i) end
   end
   if b>0 then samples[b]=(os.clock()-start)*1e9/(N*4) end
  end
  assert(sink==sink)
  table.sort(samples)
  print(A.VERSION,label,math.floor(samples[16]+0.5),math.floor(samples[30]+0.5),math.floor(samples[31]+0.5))
  yieldBatch()
 end
 measure("fromNumber",function(i) return A.fromNumber(i).Mag end)
 measure("fromString",function(i) return A.fromString(exact[i]).Mag end)
 measure("toNumber",function(i) return A.toNumber(i) end)
 measure("add",function(i) return A.add(i,27).Mag end)
 measure("sub",function(i) return A.sub(i,15).Mag end)
 measure("mul",function(i) return A.mul(i,31).Mag end)
 measure("div",function(i) return A.div(i,3).Mag end)
 measure("pow",function(i) return A.pow(i,2).Mag end)
 measure("log",function(i) return A.log(i,2).Mag end)
 measure("log10",function(i) return A.log10(i).Mag end)
 measure("ln",function(i) return A.ln(i).Mag end)
 measure("cmp",function(i) return A.cmp(i,42) end)
 measure("eq",function(i) return if A.eq(i,128) then 1 else 0 end)
 measure("format",function(i) return #A.format(values[i],3,"standard",80) end)
 measure("AL3.write",function(i) return (A.lbencode(i)) end)
 measure("AL3.read",function(i) return A.lbdecode(keys3[i],wires3[i]).Mag end)
 measure("AL4.write",function(i) return (A.lbencodeCompact(i)) end)
 measure("AL4.read",function(i) return A.lbdecode(keys4[i],wires4[i]).Mag end)
 measure("AL4.depth16",function(i) local _,p = A.lbencodeCompact(coords[i]); return #p end)
 measure("BEAF.parse",function(i) return B.parse(texts[i]).Length end)
 measure("BEAF.text",function(i) return #B.toString(rows[i]) end)
 measure("BEAF.exact",function(i) return #B.evaluateExact(rows[i]) end)
 measure("BEAF.compare",function(i) return (B.compare(rows[i],rows[i%N+1])) end)
 measure("AL5.write",function(i) local _,p = A.lbencodeRow(rows[i],i); return #p end)
 measure("AL5.read",function(i) return A.lbdecodeRow(keys5[i],wires5[i],i).Length end)
 measure("AL5.repeat",function(_) local _,p = A.lbencodeRow(rows[1]); return #p end)
 measure("coord",function(i) return #A.repeatedCoord(i+100,1024) end)
end
print("Version","Operation","Median ns/op","P95","P99")
local old = store:FindFirstChild("ApexNumRC1")
if old and old:IsA("ModuleScript") then bench(require(old)) end
bench(require(store:WaitForChild("ApexNum") :: ModuleScript))
