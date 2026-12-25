--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Value = Types.Value
type NestedHyper = Types.NestedHyper

-- Component installer
return function(imports: {
	ApexNum: any,
	HUGE: typeof(math.huge),
	MAX_PARSE_COORD_LIMBS: number,
	MAX_SAFE_INTEGER: number,
	R: any,
	ceil: typeof(math.ceil),
	cloneValue: (x: Value) -> Value,
	fromNumber: (value: number) -> Value,
	isApexValue: (any)->boolean,
	k_DEFAULT_COORD_LIMB_LIMIT: number,
	max: typeof(math.max),
	min: typeof(math.min),
	policy: {limit:number?},
	sanitizeIntegerOption: (number?,number,number,number)->number,
	tcreate: typeof(table.create),
	tisfrozen: typeof(table.isfrozen),
	tostring_: typeof(tostring)
}): {
	k_assignInto: (Value,Value)->Value
}
	local ApexNum = imports.ApexNum
	local HUGE = imports.HUGE
	local MAX_PARSE_COORD_LIMBS = imports.MAX_PARSE_COORD_LIMBS
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local R = imports.R
	local ceil = imports.ceil
	local cloneValue = imports.cloneValue
	local fromNumber = imports.fromNumber
	local isApexValue = imports.isApexValue
	local __k_DEFAULT_COORD_LIMB_LIMIT = imports.k_DEFAULT_COORD_LIMB_LIMIT
	local max = imports.max
	local min = imports.min
	local policy = imports.policy
	local sanitizeIntegerOption = imports.sanitizeIntegerOption
	local tcreate = imports.tcreate
	local tisfrozen = imports.tisfrozen
	local tostring_ = imports.tostring_
	local DEFAULT_COORD_LIMB_LIMIT = __k_DEFAULT_COORD_LIMB_LIMIT
	function ApexNum.performanceInfo(): {[string]: any}
		local info: {[string]: any} = {
			Version = ApexNum.VERSION,
			PerformanceVersion = ApexNum.PERFORMANCE_VERSION,
			ValidationVersion = ApexNum.VALIDATION_VERSION,
			CachedSmallCoordinates = 4096,
			PreloadedSmallCoordinates = 256,
			MathCorrectnessVersion = ApexNum.MATH_CORRECTNESS_VERSION,
			AuthenticatedValues = false,
			NestedHyperDepthLimit = MAX_SAFE_INTEGER, NestedWireBytes = 1048576,
			CloneComplexity = "O(1)",
			SharedCoordinateCompareBestCase = "O(1)",
			CoordinateCompareWorstCase = "O(limbs)",
			RecursiveConstructor = "single-pass validate/canonicalize/freeze",
			DirectLayerShift = "O(1)",
			LBDecode = "dual checksum + single parse + score verification pass",
		}
		local features = "BenchmarkDetailed CopyOnWriteCoordinates FrozenCoordinates SharedEmptyCoordinate CanonicalScientificConstructor CompiledFormatters"
			.." BatchOperations FastCanonicalAP2Parse ContinuousHyper DecimalTetration DecimalPentation DecimalHexation"
			.." HyperPhaseStorage NestedHyper RecursiveHyperHeight PreservesHyperBaseLayer TrustedMulDivKernels TrustedPowKernel"
			.." DispatchFreePow10Native DispatchFreeLogExpKernels CachedMathConstants FixedRankNativeCompression SubnormalRoundTrip HyperCountFastPath"
			.." StableNearZeroMath CanonicalSpecialValues HyperBaseCaseCorrections BufferFree CompactBuffers ExactLinearParsing"
			.." ExactKaratsuba ExactNormalizedDivision ExactRationals"
		for name in string.gmatch(features,"%S+") do info[name] = true end
		return info
	end

	function ApexNum.rangeInfo(): {[string]: any}
		return {
			Version = ApexNum.VERSION,
			Representation = ApexNum.REPRESENTATION,
			FixedCoordinateCeiling = false,
			ActiveCoordinateLimbLimit = policy.limit,
			DefaultCoordinateLimbLimit = DEFAULT_COORD_LIMB_LIMIT,
			UnlimitedWhenLimitIsNil = false,
			CompressedLimbLimit = R.cap,
			DenseParseLimit = MAX_PARSE_COORD_LIMBS,
			CompressedParseRuns = R.maxRuns,
			RecommendedLimit = DEFAULT_COORD_LIMB_LIMIT,
			CoordinateCloneCost = "O(1) copy-on-write",
			CoordinateCompareCost = "O(limbs) worst-case / O(1) shared-reference best-case",
		}
	end

	function ApexNum.theoreticalForm(limbs: number?): string
		local n = sanitizeIntegerOption(limbs, policy.limit or DEFAULT_COORD_LIMB_LIMIT, 1, R.cap)
		return "C_recursive[" .. tostring_(max(1, n)) .. " limbs] independently usable for layer/rank/count"
	end

	function ApexNum.benchmark(iterationsValue: number?): {[string]: number}
		local iterations = sanitizeIntegerOption(iterationsValue, 100000, 1, 1000000)
		local a = fromNumber(123456.75)
		local b = fromNumber(9876.5)
		local huge = ApexNum.fromRecursiveLayer({10, MAX_SAFE_INTEGER, 1}, 10)
		local structural = ApexNum.toString(huge)
		local score, payload = ApexNum.lbencode(huge)
		local out: {[string]: number} = {Iterations = iterations}
		local sink: any = nil

		local function bench(name: string, count: number, fn: () -> any)
			local warm = min(count, 5000)
			for _ = 1, warm do sink = fn() end
			local t = os.clock()
			for _ = 1, count do sink = fn() end
			out[name] = os.clock() - t
		end

		bench("FromNumber", iterations, function() return fromNumber(123456.75) end)
		bench("Clone", iterations, function() return cloneValue(huge) end)
		bench("AddNative", iterations, function() return ApexNum.add(a, b) end)
		bench("SubNative", iterations, function() return ApexNum.sub(a, b) end)
		bench("MulNative", iterations, function() return ApexNum.mul(a, b) end)
		bench("DivNative", iterations, function() return ApexNum.div(a, b) end)
		bench("CompareNative", iterations, function() return ApexNum.cmp(a, b) end)
		bench("CompareRecursive", iterations, function() return ApexNum.cmp(huge, huge) end)
		bench("FormatNative", iterations, function() return ApexNum.format(a) end)

		local parseIterations = min(iterations, 100000)
		bench("ParseStructural", parseIterations, function() return ApexNum.fromString(structural) end)
		bench("ToStringStructural", parseIterations, function() return ApexNum.toString(huge) end)
		bench("LBScore", parseIterations, function() return ApexNum.lbscore(huge) end)
		bench("LBDecode", min(parseIterations, 10000), function() return ApexNum.lbdecode(score, payload) end)

		if sink == nil then out.Sink = 0 end
		return out
	end

	function ApexNum.benchmarkDetailed(iterationsValue: number?, samplesValue: number?): {[string]: any}
		local iterations = sanitizeIntegerOption(iterationsValue, 100000, 100, 1000000)
		local sampleCount = sanitizeIntegerOption(samplesValue, 5, 3, 9)
		if sampleCount % 2 == 0 then sampleCount += 1 end

		local a = fromNumber(123456.75)
		local b = fromNumber(9876.5)
		local huge = ApexNum.fromRecursiveLayer({10, MAX_SAFE_INTEGER, 1}, 10)
		local structural = ApexNum.toString(huge)
		local score, payload = ApexNum.lbencode(huge)
		local sink: any = nil
		local results: {[string]: any} = {}

		local function measure(name: string, count: number, fn: () -> any)
			local warm = min(count, 5000)
			for _ = 1, warm do sink = fn() end

			local samples: {number} = tcreate(sampleCount) :: {number}
			for sample = 1, sampleCount do
				local t = os.clock()
				for _ = 1, count do sink = fn() end
				samples[sample] = (os.clock() - t) * 1e9 / count
			end
			table.sort(samples)

			local median = samples[ceil(sampleCount / 2)]
			results[name] = {
				Iterations = count,
				Samples = sampleCount,
				MedianNs = median,
				MinNs = samples[1],
				MaxNs = samples[sampleCount],
				OpsPerSecond = if median > 0 then 1e9 / median else HUGE,
			}
		end

		measure("FromNumber", iterations, function() return fromNumber(123456.75) end)
		measure("CloneRecursive", iterations, function() return cloneValue(huge) end)
		measure("CmpNative", iterations, function() return ApexNum.cmp(a, b) end)
		measure("CmpRecursiveSelf", iterations, function() return ApexNum.cmp(huge, huge) end)
		measure("AddNative", iterations, function() return ApexNum.add(a, b) end)
		measure("SubNative", iterations, function() return ApexNum.sub(a, b) end)
		measure("MulNative", iterations, function() return ApexNum.mul(a, b) end)
		measure("DivNative", iterations, function() return ApexNum.div(a, b) end)
		measure("PowNative", iterations, function() return ApexNum.pow(2, 20) end)
		measure("FormatNative", iterations, function() return ApexNum.format(a) end)

		local parseIterations = min(iterations, 100000)
		measure("ToStringRecursive", parseIterations, function() return ApexNum.toString(huge) end)
		measure("ParseRecursive", parseIterations, function() return ApexNum.fromString(structural) end)
		measure("LBScore", parseIterations, function() return ApexNum.lbscore(huge) end)
		measure("LBEncode", min(parseIterations, 25000), function() return ApexNum.lbencode(huge) end)
		measure("LBDecode", min(parseIterations, 10000), function() return ApexNum.lbdecode(score, payload) end)

		return {
			Version = ApexNum.VERSION,
			Iterations = iterations,
			Samples = sampleCount,
			Results = results,
			SinkUsed = sink ~= nil,
		}
	end

	local function assignInto(target: Value, out: Value): Value
		if not isApexValue(target) then error("ApexNum mutation target is not an ApexNum table value", 3) end
		if tisfrozen(target) then error("ApexNum mutation target is frozen", 3) end
		target.Sign = out.Sign
		target.Mag = out.Mag
		target.Flags = out.Flags
		target.Layer = out.Layer
		target.Rank = out.Rank
		target.Count = out.Count
		target.Phase = out.Phase
		return target
	end
	return {k_assignInto = assignInto}
end
