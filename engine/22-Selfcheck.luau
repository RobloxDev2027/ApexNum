--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Value = Types.Value
type Input = Types.Input

-- Component installer
return function(imports: {
	ApexNum: any,
	HUGE: typeof(math.huge),
	MAX_SAFE_INTEGER: number,
	abs: typeof(math.abs),
	fromNumber: (value: number) -> Value,
	hasHyperTrusted: (Value)->boolean,
	tostring_: typeof(tostring)
}): {}
	local ApexNum = imports.ApexNum
	local HUGE = imports.HUGE
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local abs = imports.abs
	local fromNumber = imports.fromNumber
	local hasHyperTrusted = imports.hasHyperTrusted
	local tostring_ = imports.tostring_
	function ApexNum.selfCheck(): (boolean, string?)
		local recursiveRank = ApexNum.fromRecursiveLayer({10, 1000, 2}, 10)
		local cases: {{any}} = {
			{"add",5,"add",2, 3},
			{"sub",3,"sub",7, 4},
			{"mul",42,"mul",6, 7},
			{"div",42,"div",84, 2},
			{"pow",1024,"pow",2, 10},
			{"iteratedExp",0.01,"iterated-exp-negative",-2, 1, 10},
			{"mod",1,"floor-mod",-5, 3},
			{"rem",-2,"trunc-rem",-5, 3},
			{"gcd",6,"gcd",84, 30},
			{"lcm",42,"lcm",21, 6},
			{"hypot",5,"hypot",3, 4},
			{"binomial",120,"binomial",10, 3},
			{"permutation",720,"permutation",10, 3},
			{"mean",5,"mean",{2, 4, 6, 8}},
			{"arrow",1,"recursive-rank-height-zero",10, recursiveRank, 0},
			{"arrow",10,"recursive-rank-height-one",10, recursiveRank, 1},
			{"pent",65536,"pent-small-native",2, 3},
			{"arrow",7625597484987,"arrow-small-native",3, 3, 2},
			{"sum",1,"layered-sum-cancellation",{"1e1000", 1, "-1e1000"} :: {Input}},
			{"floor",-2,"floor-negative",-1.2},
			{"ceil",-1,"ceil-negative",-1.2},
			{"round",-2,"round-negative",-1.5}
		}
		for _,case in cases do
			local got = ApexNum[case[1]](table.unpack(case,4))
			if not ApexNum.eq(got,case[2]) then return false,case[3] end
		end
		-- Small higher-rank values must never be compressed into a non-native node.
		if not (ApexNum.toNumber(ApexNum.hex(ApexNum.new(2), ApexNum.new(2))) == 4) then return false, "hex-small-value" end
		if not (ApexNum.toNumber(ApexNum.Fast.pent(ApexNum.new(2), ApexNum.new(3))) == 65536) then return false, "fast-pent-small" end
		if not (ApexNum.toNumber(ApexNum.Fast.hex(ApexNum.new(2), ApexNum.new(2))) == 4) then return false, "fast-hex-small" end
		if not (ApexNum.isApproximate(ApexNum.add("1e1000000", "1e1000000"))) then return false, "layered-add-rounding-flag" end
		local fractional = ApexNum.new(1.0000000000000002, 1)
		if not (ApexNum.toNumber(fractional) > 10) then return false, "scientific-no-integer-snapping" end
		local t05 = ApexNum.tetr(10, 0.5)
		if not (abs(ApexNum.toNumber(t05) - math.sqrt(10)) < 1e-12) then return false, "decimal-tetr-half" end
		local t15 = ApexNum.tetr(2, 1.5)
		local expectedT15 = 2 ^ math.sqrt(2)
		if not (abs(ApexNum.toNumber(t15) - expectedT15) < 1e-10) then return false, "decimal-tetr-recurrence" end
		local p15 = ApexNum.pent(2, 1.5)
		if not (not ApexNum.isNaN(p15)) then return false, "decimal-pentation" end
		local normalizedCtor = ApexNum.new(1097, 294)
		if not (ApexNum.eq(normalizedCtor, ApexNum.new(1.097, 297))) then return false, "new-scientific-normalization" end
		if not (ApexNum.toScientific(normalizedCtor, 4) == "1.097e297") then return false, "new-scientific-output" end

		-- Math4 regression checks.
		if not (ApexNum.isNaN(ApexNum.ln(-2))) then return false, "ln-negative-domain" end
		if not (ApexNum.isNaN(ApexNum.log2(-2))) then return false, "log2-negative-domain" end
		if not (not ApexNum.isPositive(ApexNum.NaN)) then return false, "nan-not-positive" end
		if not (ApexNum.signum(ApexNum.NaN) ~= ApexNum.signum(ApexNum.NaN)) then return false, "nan-signum" end
		if not (ApexNum.validate(ApexNum.neg(ApexNum.NaN), true)) then return false, "neg-nan-canonical" end

		local roundedInf = ApexNum.round(ApexNum.POSITIVE_INFINITY)
		if not (ApexNum.isInfinity(roundedInf) and not ApexNum.isApproximate(roundedInf)) then return false, "round-infinity" end

		if not (ApexNum.eq(ApexNum.iteratedLog(ApexNum.fromScientific(1, -1000), 1, 10), -1000)) then return false, "iterated-log-reciprocal" end

		if not (ApexNum.parity(42) == 0 and ApexNum.parity(43) == 1) then return false, "parity" end

		if not (abs(ApexNum.toNumber(ApexNum.log1p(1e-8)) - math.log(1 + 1e-8)) < 1e-12) then return false, "log1p" end
		if not (abs(ApexNum.toNumber(ApexNum.expm1(1e-8)) - (math.exp(1e-8) - 1)) < 1e-12) then return false, "expm1" end
		if not (ApexNum.isInfinity(ApexNum.harmonicMean({ApexNum.POSITIVE_INFINITY, ApexNum.POSITIVE_INFINITY}))) then return false, "harmonic-infinity" end

		if not (ApexNum.isInfinity(ApexNum.gamma(ApexNum.POSITIVE_INFINITY))) then return false, "gamma-positive-infinity" end
		if not (ApexNum.isInfinity(ApexNum.logGamma(ApexNum.POSITIVE_INFINITY))) then return false, "loggamma-positive-infinity" end

		local tiny = 5e-324
		if tiny > 0 then
			if not (ApexNum.toNumber(ApexNum.fromNumber(tiny)) > 0) then return false, "subnormal-roundtrip" end
		end
		if not (ApexNum.isNaN(ApexNum.root(16, HUGE))) then return false, "root-infinite-degree" end
		if not (ApexNum.eq(ApexNum.mod(ApexNum.fromScientific(1, 1000), 2), 0)) then return false, "symbolic-mod-two" end

		local hugeBase = ApexNum.fromScientific(1, 3000)
		local hugeBaseHyper = ApexNum.arrow(hugeBase, 2, 100)
		if not (hasHyperTrusted(hugeBaseHyper) and #hugeBaseHyper.Layer > 0) then return false, "hyper-base-layer-preserved" end
		if not (ApexNum.parity(hugeBaseHyper) == 0) then return false, "layered-hyper-base-parity" end

		if not (ApexNum.isInfinity(ApexNum.arrow(ApexNum.POSITIVE_INFINITY, 2, 2))) then return false, "hyper-infinite-base" end
		local nonIntegerRank = ApexNum.fromRecursiveLayer({10, 1000, 2}, 1.5)
		if not (ApexNum.isNaN(ApexNum.arrow(10, nonIntegerRank, 2))) then return false, "symbolic-rank-integer-domain" end

		local recursive = ApexNum.fromRecursiveLayer({10, MAX_SAFE_INTEGER, 1}, 10)
		local valid, validationReason = ApexNum.validate(recursive, true)
		if not valid then return false, "recursive-" .. tostring_(validationReason) end

		local text = ApexNum.toString(recursive)
		local parsed = ApexNum.fromString(text)
		if not (ApexNum.structuralEq(recursive, parsed :: Value)) then return false, "string-roundtrip" end

		local score, payload = ApexNum.lbencode(recursive)
		if not (ApexNum.lbvalidateScore(score)) then return false, "lb-score" end
		local decoded = ApexNum.lbdecode(score, payload)
		if not (ApexNum.structuralEq(recursive, decoded)) then return false, "lb-roundtrip" end

		-- SpeedCore2 regression checks: optimized wrappers must remain structurally
		-- equivalent to the generic hierarchy path.
		if not (ApexNum.structuralEq(ApexNum.tetr(10, 10), ApexNum.arrow(10, 2, 10))) then return false, "speedcore2-tetr-wrapper" end
		if not (ApexNum.structuralEq(ApexNum.pent(10, 2.5), ApexNum.arrow(10, 3, 2.5))) then return false, "speedcore2-pent-wrapper" end
		if not (ApexNum.structuralEq(ApexNum.hex(10, 2.5), ApexNum.arrow(10, 4, 2.5))) then return false, "speedcore2-hex-wrapper" end
		if not (ApexNum.structuralEq(ApexNum.pow10(1000), ApexNum.pow10(fromNumber(1000)))) then return false, "speedcore2-pow10-kernel" end
		local nested = ApexNum.pentNested(10, ApexNum.pentNested(10, 3))
		if not (ApexNum.format(nested) == "PP3") then return false, "speedcore2-nested-format" end

		local ha, hb = ApexNum.fromScientific(2.345, 1000), ApexNum.fromScientific(7.89, 999)
		local aa = {ha, ApexNum.neg(ha)}
		local bb = {hb, ApexNum.neg(hb)}
		for i = 1, 2 do
			for j = 1, 2 do
				local x, y = aa[i], bb[j]
				local quotient, remainder = ApexNum.divmod(x, y)
				local want = if i == j then 2 else -3
				local ratio = ApexNum.toNumber(ApexNum.div(remainder, y))
				local expected = if i == j then 23.45 / 7.89 - 2 else 3 - 23.45 / 7.89
				if not (ApexNum.toNumber(quotient) == want and ApexNum.isApproximate(remainder) and abs(ratio - expected) < 1e-9) then return false, "log-divmod-sign" end
				if not (ApexNum.structuralEq(remainder, ApexNum.mod(x, y))) then return false, "log-mod-consistency" end
				local truncRem = ApexNum.rem(x, y)
				if not (ApexNum.isApproximate(truncRem) == true and truncRem.Sign == x.Sign and abs(ApexNum.toNumber(ApexNum.div(ApexNum.abs(truncRem), hb)) - (23.45 / 7.89 - 2)) < 1e-9) then return false, "log-rem-sign" end
			end
		end
		if not (ApexNum.isNaN(ApexNum.fract(ha)) and ApexNum.isZero(ApexNum.fract(ApexNum.fromScientific(1, 1000)))) then return false, "fract-retained-precision" end
		if not (ApexNum.formatNested(ha, 0, 4, 32) == ApexNum.formatStandard(ha, 4, 32)) then return false, "nested-ordinary-fallback" end
		if not (ApexNum.formatNested(ApexNum.pentNested(10, ApexNum.pent(10, 3)), 0, 4, 32) ~= "NaN") then return false, "nested-node-format" end
		local near = ApexNum.fromScientific(2, 1000)
		local divisor = ApexNum.fromScientific(1, 1000)
		if not (ApexNum.isNaN(ApexNum.mod(near, divisor))) then return false, "log-mod-ambiguous-boundary" end
		return true, nil
	end
	return {}
end
