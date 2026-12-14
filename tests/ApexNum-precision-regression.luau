--!native
--!optimize 2

local Apex = if game then require(game:GetService("ReplicatedStorage").ApexNum) else require("../ApexNum")
local Passed, Failed = 0, 0

local function Check(name, callback)
	local ok, value = pcall(callback)
	if ok and value == true then
		Passed += 1
		print("[PASS] " .. name)
	else
		Failed += 1
		print("[FAIL] " .. name .. " | " .. tostring(value))
	end
end

local function Exact(value, expected)
	local valid = Apex.validate(value, true)
	return valid and Apex.isFinite(value) and not Apex.isInfinity(value) and not Apex.hasHyper(value) and Apex.toNumber(value) == expected
end

Check("built-in selfCheck", function()
	local ok, reason = Apex.selfCheck()
	assert(ok, reason)
	return true
end)

local Cases = {
	{2, 3, 2, 4},
	{2, 3, 3, 65536},
	{3, 3, 2, 7625597484987},
	{2, 4, 2, 4},
	{2, 5, 2, 4},
	{2, 64, 2, 4}
}

for _, case in ipairs(Cases) do
	local b, r, h, expected = table.unpack(case)
	local label = string.format("(%d,%d,%d)", b, r, h)
	Check("arrow native " .. label, function() return Exact(Apex.arrow(b, r, h), expected) end)
	Check("arrow values " .. label, function() return Exact(Apex.arrow(Apex.new(b), Apex.new(r), Apex.new(h)), expected) end)
	Check("arrow strings " .. label, function() return Exact(Apex.arrow(tostring(b), tostring(r), tostring(h)), expected) end)
	Check("hyper alias " .. label, function() return Exact(Apex.hyper(b, r, h), expected) end)
	Check("nested " .. label, function() return Exact(Apex.hyperNested(b, r, h), expected) end)
	if r == 3 or r == 4 then
		local name = if r == 3 then "pent" else "hex"
		Check(name .. " native " .. label, function() return Exact(Apex[name](b, h), expected) end)
		Check(name .. " values " .. label, function() return Exact(Apex[name](Apex.new(b), Apex.new(h)), expected) end)
		Check(name .. " strings " .. label, function() return Exact(Apex[name](tostring(b), tostring(h)), expected) end)
		Check("Fast." .. name .. " " .. label, function() return Exact(Apex.Fast[name](Apex.new(b), Apex.new(h)), expected) end)
	end
end

Check("pentNested small", function() return Exact(Apex.pentNested(2, 3), 65536) end)
Check("tetr remains exact", function() return Exact(Apex.tetr(2, 4), 65536) end)
Check("large pent remains finite and symbolic", function()
	local v = Apex.pent(10, 3)
	return Apex.isFinite(v) and not Apex.isInfinity(v) and Apex.hasHyper(v)
end)
Check("large hex remains finite and symbolic", function()
	local v = Apex.hex(10, 3)
	return Apex.isFinite(v) and not Apex.isInfinity(v) and Apex.hasHyper(v)
end)
Check("decimal pent remains supported", function()
	return Apex.isFinite(Apex.pent(2, 1.5))
end)
Check("true positive infinity", function() return Apex.isInfinity(Apex.div(14, 0)) and Apex.isPositive(Apex.div(14, 0)) end)
Check("true negative infinity", function() return Apex.isInfinity(Apex.div(-14, 0)) and Apex.isNegative(Apex.div(-14, 0)) end)
Check("zero divided by zero", function() return Apex.isNaN(Apex.div(0, 0)) end)
Check("negative root", function() return Apex.isNaN(Apex.sqrt(-1)) end)
Check("large finite native conversion overflow", function()
	local v = Apex.new("1e1000")
	return Apex.isFinite(v) and not Apex.isInfinity(v) and Apex.toNumber(v) == math.huge
end)

Check("large exponent addition reports rounding", function()
	local v = Apex.add("1e1000000", "1e1000000")
	local m, e = Apex.scientificParts(v)
	return Apex.isFinite(v) and Apex.isApproximate(v) and e == 1000000 and m ~= nil and math.abs(m / 2 - 1) <= 1e-10
end)

Check("large exponent addition AP2 round trip", function()
	local v = Apex.add("1e1000000", "1e1000000")
	return Apex.structuralEq(v, Apex.fromString(Apex.toString(v)))
end)

Check("no unexpected native approximation on exact integer", function()
	return not Apex.isApproximate(Apex.pent(2, 3))
end)

for _, text in ipairs({"1e15", "1e16", "1e20", "1e1000"}) do
	local v = Apex.new(text)
	local recovered = Apex.sub(Apex.add(v, 1), v)
	print("[LIMIT] (" .. text .. " + 1) - " .. text .. " = " .. Apex.toString(recovered))
end

Check("scientific constructor preserves fractional ulp", function()
	return Apex.toNumber(Apex.new(1.0000000000000002, 1)) == 1.0000000000000002 * 10
end)

Check("scientific constructor preserves large fractional value", function()
	local expected = 1000000000000000.5
	return Apex.toNumber(Apex.new(100000000000000.05, 1)) == expected
end)

for _, exponent in ipairs({16, 20, 1000, 1000000}) do
	local large = "1e" .. tostring(exponent)
	local negative = "-" .. large
	Check("cancellation sum " .. large, function()
		local x = Apex.new(large)
		return Exact(Apex.sum({x, 1, Apex.neg(x)}), 1)
			and Exact(Apex.sum({1, negative, large}), 1)
			and Exact(Apex.sum({large, negative, 1}), 1)
			and Exact(Apex.sum({large, large, 7, negative, negative}), 7)
	end)
	Check("cancellation mean " .. large, function()
		return math.abs(Apex.toNumber(Apex.mean({large, 3, negative})) - 1) < 1e-12
	end)
end

Check("mixed infinite sum remains NaN", function()
	return Apex.isNaN(Apex.sum({Apex.POSITIVE_INFINITY, 1, Apex.NEGATIVE_INFINITY}))
end)

Check("same sign sums remain valid", function()
	return Exact(Apex.sum({1, 2, 3, 4}), 10)
end)

Check("mixed layered interpolation midpoint", function()
	return Exact(Apex.lerp(Apex.new("1e1000"), Apex.new("-1e1000"), 0.5), 0)
end)

Check("near endpoint interpolation preserves small weight", function()
	local t = 1 - 1e-12
	local actual = Apex.lerp(Apex.new("1e1000"), Apex.new(1), t)
	local log = Apex.toNumber(Apex.log10(actual))
	return Apex.isFinite(actual) and math.abs(log - (1000 + math.log10(1-t))) < 1e-10
end)

Check("large mixed multiplication rounding metadata", function()
	local v = Apex.mul(Apex.new("1e1000000"), 2)
	return Apex.isApproximate(v) and Apex.isFinite(v)
end)

Check("log zero and invalid bases", function()
	for _, f in ipairs({Apex.log10, Apex.ln, Apex.log2}) do
		for _, v in ipairs({0, "0", Apex.ZERO}) do
			local out = f(v)
			if not (Apex.isInfinity(out) and Apex.isNegative(out)) then return false end
		end
	end
	return Apex.isNegative(Apex.log(0, 3)) and Apex.isInfinity(Apex.log(0, 3))
		and Apex.isPositive(Apex.log(Apex.ZERO, 0.5)) and Apex.isInfinity(Apex.log(Apex.ZERO, 0.5))
		and Apex.isNaN(Apex.log(10, 1)) and Apex.isNaN(Apex.log(10, math.huge))
		and Apex.isNaN(Apex.log(Apex.new(10), Apex.POSITIVE_INFINITY))
		and Apex.isNegative(Apex.Fast.log10(Apex.ZERO)) and Apex.isInfinity(Apex.Fast.log10(Apex.ZERO))
		and Apex.isNegative(Apex.Fast.ln(Apex.ZERO)) and Apex.isInfinity(Apex.Fast.ln(Apex.ZERO))
end)

local Properties = 0
Check("deterministic arithmetic property matrix", function()
	for i = 1, 10000 do
		local a = (i * 7919) % 2001 - 1000
		local b = (i * 104729) % 1999 - 999
		if b == 0 then b = 1 end
		local x, y = Apex.new(a), Apex.new(b)
		local function Near(v, expected)
			Properties += 1
			local n = Apex.toNumber(v)
			assert(Apex.isFinite(v) and math.abs(n-expected) <= 1e-12 * math.max(1,math.abs(expected)), string.format("case %d: got %.17g expected %.17g",i,n,expected))
		end
		Near(Apex.add(x,y),a+b)
		Near(Apex.sub(x,y),a-b)
		Near(Apex.mul(x,y),a*b)
		Near(Apex.div(x,y),a/b)
		Near(Apex.mod(x,y),a%b)
		Near(Apex.rem(x,y),math.fmod(a,b))
		Near(Apex.Fast.add(x,y),a+b)
		Near(Apex.Fast.sub(x,y),a-b)
		Near(Apex.Fast.mul(x,y),a*b)
		Near(Apex.Fast.div(x,y),a/b)
		Near(Apex.addInto(Apex.new(0),x,y),a+b)
		Near(Apex.mulInto(Apex.new(0),x,y),a*b)
		Near(Apex.powInt(x,3),a^3)
		Near(Apex.sum({x,y,Apex.neg(x)}),b)
		Near(Apex.fromString(Apex.toString(x)),a)
	end
	return true
end)
print(string.format("PROPERTY ASSERTIONS: %d", Properties))

Check("zero layer scalar constructors", function()
	for _, v in ipairs({0, "0", Apex.ZERO}) do
		if not Exact(Apex.fromLayerValue(v, 14), 14) then return false end
		if not Exact(Apex.fromLayerValue(v, 14, -1), -14) then return false end
		if not Exact(Apex.fromLayerValue(v, 0), 0) then return false end
	end
	return Apex.isNaN(Apex.fromLayerValue(0, -1))
end)

Check("boxed unit preserves recursive and hyper values", function()
	local unit = Apex.new(1)
	local minus = Apex.new(-1)
	for _, value in ipairs({Apex.new("1e1000000"), Apex.fromLayer(3, 100), Apex.pent(10, 4), Apex.hex(10, 3), Apex.new("1e-1000")}) do
		if not Apex.structuralEq(value, Apex.mul(value, unit)) then return false end
		if not Apex.structuralEq(value, Apex.mul(unit, value)) then return false end
		if not Apex.structuralEq(value, Apex.div(value, unit)) then return false end
		if not Apex.structuralEq(Apex.neg(value), Apex.mul(value, minus)) then return false end
		if not Apex.structuralEq(Apex.recip(value), Apex.div(unit, value)) then return false end
		if not Apex.structuralEq(value, Apex.Fast.mul(value, unit)) then return false end
		if not Apex.structuralEq(value, Apex.Fast.div(value, unit)) then return false end
		if not Apex.structuralEq(value, Apex.product({value})) then return false end
		if not Apex.structuralEq(value, Apex.sum({value})) then return false end
	end
	return Apex.isNaN(Apex.mul(Apex.ZERO, Apex.POSITIVE_INFINITY)) and Apex.isNaN(Apex.div(Apex.POSITIVE_INFINITY, Apex.POSITIVE_INFINITY))
end)

Check("reduction edge cases and no aliasing", function()
	local value = Apex.new("1e1000")
	local sum = Apex.sum({value})
	local product = Apex.product({value})
	Apex.set(sum, 2)
	Apex.set(product, 3)
	return Apex.eq(value, "1e1000") and Exact(Apex.sum({}), 0) and Exact(Apex.product({}), 1)
		and Apex.isNaN(Apex.mean({})) and Apex.isNaN(Apex.sum({"1e1000", Apex.NaN}))
		and Apex.isNaN(Apex.sum({Apex.POSITIVE_INFINITY, Apex.NEGATIVE_INFINITY}))
		and Apex.isInfinity(Apex.sum({Apex.POSITIVE_INFINITY, "1e1000"}))
		and Exact(Apex.sum({"1e1000", "1e1000", 0, "-1e1000", "-1e1000", 11}), 11)
end)

Check("cached mutable parsing is independent", function()
	local out = Apex.new(0)
	for _, str in ipairs({"12345.6789", "0.125", "-14", "1e-1000", "1e1000", "1e-16", "bad!"}) do
		for _ = 1, 5 do
			Apex.fromStringInto(out, str)
			local expected = Apex.fromString(str)
			if not Apex.structuralEq(out, expected) then return false end
			Apex.set(out, 999)
			if not Apex.structuralEq(Apex.fromString(str), expected) then return false end
		end
	end
	return true
end)

Check("large Fast mixed kernels agree with standard", function()
	for _, value in ipairs({"1e1000", "1e1000000", "-1e1000", "1e-1000"}) do
		local x = Apex.new(value)
		for _, n in ipairs({-10, -1, 0, 0.125, 1, 2, 10, math.huge, 0/0}) do
			if not Apex.structuralEq(Apex.Fast.mulNumber(x,n), Apex.mul(x,n)) then return false end
			if not Apex.structuralEq(Apex.Fast.divNumber(x,n), Apex.div(x,n)) then return false end
		end
	end
	return true
end)

print(string.format("ApexNum %s | %d/%d PASS | %d FAIL", Apex.VERSION, Passed, Passed + Failed, Failed))
assert(Failed == 0, "Precision regression failures")
