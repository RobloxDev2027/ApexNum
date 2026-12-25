--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Value = Types.Value

-- Component installer
return function(imports: {
	ApexNum: any,
	fromNumber: (value: number) -> Value,
	k_DEFAULT_COORD_LIMB_LIMIT: number,
	makeInfinity: (sign: number) -> Value,
	makeNaN: () -> Value,
	makeZero: () -> Value,
	policy: {limit:number?},
	tfreeze: typeof(table.freeze)
}): {}
	local ApexNum = imports.ApexNum
	local fromNumber = imports.fromNumber
	local __k_DEFAULT_COORD_LIMB_LIMIT = imports.k_DEFAULT_COORD_LIMB_LIMIT
	local makeInfinity = imports.makeInfinity
	local makeNaN = imports.makeNaN
	local makeZero = imports.makeZero
	local policy = imports.policy
	local tfreeze = imports.tfreeze
	local DEFAULT_COORD_LIMB_LIMIT = __k_DEFAULT_COORD_LIMB_LIMIT
	function ApexNum.getReleaseInfo(): {[string]: any}
		local info: {[string]: any} = {
			Version = ApexNum.VERSION,
			ApiVersion = ApexNum.API_VERSION,
			StorageVersion = ApexNum.STORAGE_VERSION,
			MathVersion = ApexNum.MATH_VERSION,
			HierarchyVersion = ApexNum.HIERARCHY_VERSION,
			StringVersion = ApexNum.STRING_VERSION,
			FormatVersion = ApexNum.FORMAT_VERSION,
			LBVersion = ApexNum.LB_VERSION,
			Representation = ApexNum.REPRESENTATION,
			UsesBuffers = false,
			ExactArithmeticVersion = 3,
			ActiveCoordinateLimbLimit = policy.limit,
			DefaultCoordinateLimbLimit = DEFAULT_COORD_LIMB_LIMIT,
			LBScoreLimit = ApexNum.LB_SCORE_LIMIT,
			ProductionMath = false,
			MathCorrectness = false, AdaptiveVersion = 3, ExtendedGraphWire = "AX3", GraphWire = "AX1",
			ArithmeticGraphWire = "AX2", SaveWire = "AS1",
			MathCorrectnessVersion = ApexNum.MATH_CORRECTNESS_VERSION, AuthenticatedValues = false,
			BinaryVersion = 2,
			ContinuousMode = ApexNum.CONTINUOUS_HYPER_MODE,
			AP2Only = false,
			ReleaseId = ApexNum.RELEASE_ID,
		}
		local features = "UsesTableValues CompactBuffers RationalArithmetic CopyOnWriteCoordinates FrozenCoordinates LBExactPayload"
			.." CanonicalScientificConstructor TwoArgumentNew CompiledFormatters Experimental ExtendedSlices NativePrecisionAudit"
			.." ModuleTaggedValues CompactLeaderboard BitPackedCoordinates FastCanonicalAP2Parse PreservesHyperBaseLayer TrustedMulDivKernels"
			.." SubnormalRoundTrip HyperCountFastPath StableNearZeroMath ContinuousHyper DecimalTetration DecimalPentation"
			.." DecimalHexation DecimalArbitraryArrowHeight HyperPhaseStorage AP3 LB3 LB2"
			.." BatchOperations TurboCore DirectPlainValueKernels AllocationFreeNativeMutation FastMutableNumberOps LB4"
			.." LB5 GroupedBEAFPowers BoundedTowerRanking"
		for name in string.gmatch(features,"%S+") do info[name] = true end
		return info
	end

	local function freezeConstant(x: Value): Value
		return tfreeze(x) :: any
	end

	ApexNum.ZERO = freezeConstant(makeZero())
	ApexNum.ONE = freezeConstant(fromNumber(1))
	ApexNum.TEN = freezeConstant(fromNumber(10))
	ApexNum.NaN = freezeConstant(makeNaN())
	ApexNum.POSITIVE_INFINITY = freezeConstant(makeInfinity(1))
	ApexNum.NEGATIVE_INFINITY = freezeConstant(makeInfinity(-1))
	return {}
end
