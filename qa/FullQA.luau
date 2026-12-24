--!native
--!optimize 2
local A = require("../ApexNum")
local B = A.BEAF
local seed = 17239
local passed, failed, total = 0, 0, 0
local function rand(n)
    seed = seed * 48271 % 2147483647
    return seed % n + 1
end
local function near(x, y)
    return x == y or math.abs(x-y) <= 1e-12 * math.max(math.abs(y), 1e-300)
end
local function phase(name, count, test)
    local start, before = os.clock(), failed
    for i = 1, count do
        local previousSeed = seed
        local ok, result, detail = pcall(test, i)
        total += 1
        if ok and result == true then
            passed += 1
        else
            failed += 1
            print("FAIL", name, i, previousSeed, if ok then detail else result)
        end
    end
    print("PHASE", name, count, failed-before, os.clock()-start)
end
phase("BEAF", 8000000, function(i)
    local a,b = rand(9),rand(8)
    local s = "{"..a..","..b.."}"
    local r = assert(B.parse(s))
    local expected = string.format("%.0f", a^b)
    if i%2 == 0 then return B.evaluateExact(r)==expected,s end
    return B.compare(r,assert(B.parse("{"..expected.."}")))==0,s
end)
phase("Math",12000000,function(i)
    local a,b = rand(1000000),rand(1000000)
    local k = i%6
    local v,e
    if k==0 then v,e=A.add(a,b),a+b elseif k==1 then v,e=A.sub(a,b),a-b elseif k==2 then v,e=A.mul(a,b),a*b elseif k==3 then v,e=A.div(a,b),a/b elseif k==4 then v,e=A.pow(a,2),a^2 else v,e=A.log10(a),math.log10(a) end
    return near(A.toNumber(v),e),string.format("math %d %d %d",k,a,b)
end)
phase("Precision",8000000,function(i)
    local a,b = rand(1000000),rand(1000000)
    local x = "9007199254740992"..string.format("%07d",a)
    local y = "9007199254740992"..string.format("%07d",b)
    if i%2==0 then return A.Exact.cmp(x,y)==(if a<b then -1 elseif a>b then 1 else 0),x..","..y end
    return A.Exact.sub(A.Exact.add(x,y),y)==x,x..","..y
end)
phase("Limits",5000000,function(i)
    local d = rand(32)
    local v = A.fromRecursiveLayer(A.repeatedCoord(rand(100)+100,d),100)
    return A.isFinite(v) and #v.Layer==d,"depth "..d
end)
phase("Serialization",5000000,function(i)
    local a = rand(1000000)
    if i%3==0 then
        local s = "{"..a..",2}"
        local r = assert(B.parse(s))
        local k,p = A.lbencodeRow(r)
        return B.toString(assert(A.lbdecodeRow(k,p)))==B.toString(r),s
    end
    local k,p
    if i%3==1 then k,p=A.lbencode(a) else k,p=A.lbencodeCompact(a) end
    return A.toNumber(A.lbdecode(k,p))==a,tostring(a)
end)
phase("Comparison",5000000,function(i)
    local a,b = rand(1000000),rand(1000000)
    return A.cmp(a,b)==(if a<b then -1 elseif a>b then 1 else 0),a..","..b
end)
local invalid = {"{,}","{2,}","{2^^3}"}
phase("Malformed",4000000,function(i)
    local s = invalid[rand(#invalid)]
    return B.parse(s)==nil,s
end)
phase("Formatting",3000000,function(i)
    local a = rand(1000000)
    local v = A.new(a/100,rand(100000)+309)
    local s = A.toString(v)
    return A.eq(v,A.fromString(s)),s
end)
print("TOTAL",total,"PASS",passed,"FAIL",failed)
assert(failed==0)
