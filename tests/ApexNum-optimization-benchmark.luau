--!native
--!optimize 2

local Old = require("./ApexNumBaseline")
local New = require("../ApexNum")
local Sink

local function Cases(Apex)
	local value = Apex.new("1e1000000")
	local hyper = Apex.pent(10, 4)
	local unit = Apex.new(1)
	local target = Apex.new(0)
	local positives = table.create(64)
	local mixed = table.create(64)
	local native = table.create(64)
	for i = 1, 64 do
		positives[i] = Apex.new("1e" .. tostring(1000 + i))
		native[i] = Apex.new(i)
		mixed[i] = if i <= 32 then positives[i] else Apex.neg(positives[i - 32])
	end
	local short = {Apex.new("1e1000")}
	local E = Apex.Exact
	local large = "1"..string.rep("0",1000)
	local largePlus = "1"..string.rep("0",999).."1"
	local denseA = string.rep("98765432101234567890",50)
	local denseB = string.rep("98765432123456789019",49)
	local divA = string.rep("87654321098765432109",30)
	local divB = string.rep("91357924681357924681",15)
	return {
		{"sumLayeredPositive64", 10000, function() return Apex.sum(positives) end},
		{"meanLayeredPositive64", 10000, function() return Apex.mean(positives) end},
		{"sumNative64", 30000, function() return Apex.sum(native) end},
		{"sumLayeredMixed64", 6000, function() return Apex.sum(mixed) end},
		{"sumSingleton", 150000, function() return Apex.sum(short) end},
		{"productSingleton", 150000, function() return Apex.product(short) end},
		{"boxedHyperMulIdentity", 150000, function() return Apex.mul(hyper, unit) end},
		{"boxedHyperDivIdentity", 150000, function() return Apex.div(hyper, unit) end},
		{"parseIntoRepeatedDecimal", 150000, function() return Apex.fromStringInto(target, "12345.6789") end},
		{"fastLayeredAddNumber", 150000, function() return Apex.Fast.addNumber(value, 2) end},
		{"fastLayeredSubNumber", 150000, function() return Apex.Fast.subNumber(value, 2) end},
		{"fastLayeredMulNumber", 150000, function() return Apex.Fast.mulNumber(value, 2) end},
		{"fastLayeredDivNumber", 150000, function() return Apex.Fast.divNumber(value, 2) end},
		{"exactSmallAdd", 50000, function() return E.add(123456,789) end},
		{"exactSmallSub", 50000, function() return E.sub(123456,789) end},
		{"exactSmallMul", 50000, function() return E.mul(123456,789) end},
		{"exactSmallDivmod", 50000, function() return E.divmod(123456,789) end},
		{"exactCarry1000", 500, function() return E.add(string.rep("9",1000),1) end},
		{"exactBorrow1000", 500, function() return E.sub(large,1) end},
		{"fastLnNative", 150000, function() return Apex.Fast.ln(native[12]) end},
		{"harmonicMeanBoxed", 20000, function() return Apex.harmonicMean(native) end},
		{"geometricMeanBoxed", 20000, function() return Apex.geometricMean(native) end},
		{"exactAdd1000Digits", 250, function() return E.add(large,1) end},
		{"exactSub1000Digits", 250, function() return E.sub(largePlus,large) end},
		{"exactParse1000Digits", 250, function() return E.new(large) end},
		{"exactMultiply1000x980", 100, function() return E.mul(denseA,denseB) end},
		{"exactDivide600x300", 100, function() return E.divmod(divA,divB) end},
		{"exactDiv80Places", 10000, function() return E.div(1,3,80) end},
		{"fastNativeAdd", 150000, function() return Apex.Fast.add(native[12], native[23]) end},
		{"fastNativeSub", 150000, function() return Apex.Fast.sub(native[23], native[12]) end},
		{"fastNativeMul", 150000, function() return Apex.Fast.mul(native[12], native[23]) end},
		{"fastNativeDiv", 150000, function() return Apex.Fast.div(native[24], native[12]) end},
		{"nativeAdd", 150000, function() return Apex.add(native[12], native[23]) end},
		{"nativeMul", 150000, function() return Apex.mul(native[12], native[23]) end}
	}
end

local function Measure(fn, count)
	local start = os.clock()
	for _ = 1, count do Sink = fn() end
	return (os.clock() - start) * 1e9 / count
end

local old, new = Cases(Old), Cases(New)
print("BENCH BASELINE " .. Old.VERSION .. " CANDIDATE " .. New.VERSION)
for i, case in ipairs(old) do
	local name, count, oldFn = table.unpack(case)
	local newFn = new[i][3]
	for _ = 1, math.min(1000,count) do Sink = oldFn(); Sink = newFn() end
	local a, b = {}, {}
	for sample = 1, 7 do
		if sample % 2 == 1 then
			a[sample] = Measure(oldFn, count)
			b[sample] = Measure(newFn, count)
		else
			b[sample] = Measure(newFn, count)
			a[sample] = Measure(oldFn, count)
		end
	end
	table.sort(a)
	table.sort(b)
	print(string.format("BENCH %s old_ns=%.2f new_ns=%.2f change_pct=%.2f", name, a[4], b[4], (a[4]-b[4])/a[4]*100))
end
local E = New.Exact
local big = E.new("1e1000")
local bigger = E.add(big, 1)
local exactCases = {
	{"exactAdd1000Digits", 3000, function() return E.add(big, 1) end},
	{"exactSub1000Digits", 3000, function() return E.sub(bigger, big) end},
	{"exactMul40Digits", 15000, function() return E.mul("1234567890123456789012345678901234567890","9876543210987654321098765432109876543210") end},
	{"exactDiv80Places", 15000, function() return E.div("1", "3", 80) end}
}
for _, case in ipairs(exactCases) do
	local name, count, fn = table.unpack(case)
	local samples = {}
	for _ = 1, 500 do Sink = fn() end
	for i = 1, 5 do samples[i] = Measure(fn,count) end
	table.sort(samples)
	print(string.format("EXACT BENCH %s median_ns=%.2f",name,samples[3]))
end
local R,C = New.Rational, New.Compact
local f,g=R.new("1/3"),R.new("2/7")
local a,b=assert(C.new(123456)),assert(C.new(789))
for _, case in ipairs({
	{"exactBinary64Conversion", 10000, function() return E.fromBinary64(0.1) end},
	{"exactQuantize", 10000, function() return E.quantize("12345.67895",4,"halfEven") end},
	{"exactFMA", 10000, function() return E.fma("12.345","67.89","0.125") end},
	{"exactFactorial100", 2000, function() return E.factorial(100) end},
	{"exactSqrt34Places", 5000, function() return New.Exact.sqrt(2,34) end},
	{"rationalAdd", 5000, function() return R.add(f,g) end},
	{"rationalMul", 5000, function() return R.mul(f,g) end},
	{"compactPack", 50000, function() return C.pack(123456) end},
	{"compactUnpack", 50000, function() return C.unpack(a) end},
	{"compactAdd", 50000, function() return C.add(a,b) end}
}) do
	local name,count,fn=table.unpack(case)
	local samples={}
	for _=1,500 do Sink=fn() end
	for i=1,5 do samples[i]=Measure(fn,count) end
	table.sort(samples)
	print(string.format("NEW BENCH %s median_ns=%.2f",name,samples[3]))
end
assert(Sink ~= nil)
