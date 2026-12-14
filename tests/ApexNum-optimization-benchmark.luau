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
		{"fastLayeredMulNumber", 150000, function() return Apex.Fast.mulNumber(value, 2) end},
		{"fastLayeredDivNumber", 150000, function() return Apex.Fast.divNumber(value, 2) end},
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
	for _ = 1, 1000 do Sink = oldFn(); Sink = newFn() end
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
assert(Sink ~= nil)
