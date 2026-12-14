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

print(string.format("ApexNum %s | %d/%d PASS | %d FAIL", Apex.VERSION, Passed, Passed + Failed, Failed))
assert(Failed == 0, "Precision regression failures")
