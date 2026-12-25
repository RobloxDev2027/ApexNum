--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Coord = Types.Coord
type Value = Types.Value
type NestedHyper = Types.NestedHyper
type Input = Types.Input
type Row = Types.Row

-- Component installer
return function(imports: {
	ApexNum: any,
	R: any,
	VALUE_TOKEN: {},
	coerce: (Input)->Value,
	hasHyperTrusted: (Value)->boolean,
	isApproximateTrusted: (Value)->boolean,
	isNestedHyperValue: (any)->boolean,
	isReciprocalTrusted: (Value)->boolean,
	k_coordToText: (Coord,number?)->string,
	k_estimatedValueBytes: (Value)->number,
	k_formatNestedExpression: (NestedHyper,number)->string,
	sformat: typeof(string.format),
	tostring_: typeof(tostring),
	typeof_: typeof(typeof)
}): {}
	local ApexNum = imports.ApexNum
	local R = imports.R
	local VALUE_TOKEN = imports.VALUE_TOKEN
	local coerce = imports.coerce
	local hasHyperTrusted = imports.hasHyperTrusted
	local isApproximateTrusted = imports.isApproximateTrusted
	local isNestedHyperValue = imports.isNestedHyperValue
	local isReciprocalTrusted = imports.isReciprocalTrusted
	local __k_coordToText = imports.k_coordToText
	local __k_estimatedValueBytes = imports.k_estimatedValueBytes
	local __k_formatNestedExpression = imports.k_formatNestedExpression
	local sformat = imports.sformat
	local tostring_ = imports.tostring_
	local typeof_ = imports.typeof_
	local coordToText = __k_coordToText
	local estimatedValueBytes = __k_estimatedValueBytes
	local formatNestedExpression = __k_formatNestedExpression
	function ApexNum.inspect(value: any): {[string]: any}
		if type(value) == "table" and not value.__ApexToken and value.Op and (ApexNum :: any).Adaptive.isExpression(value) then
			local wire,reason = (ApexNum :: any).Adaptive.encode(value)
			return {Version=ApexNum.VERSION,Kind=value.Op,Depth=value.Depth,Symbolic=value.Op ~= "int",Bytes=if wire then #wire else nil,Reason=reason,Text=(ApexNum :: any).Adaptive.format(value)}
		end
		if R.isRow(value) then return {Version=ApexNum.VERSION,Kind="row",Symbolic=true,Length=(value :: Row).Length,Runs=(value :: Row).Runs,Text=R.rowFormat(value)} end
		if isNestedHyperValue(value) then
			local n = value :: NestedHyper
			return {
				Version = ApexNum.VERSION,
				NestedHyper = true,
				NestedDepth = n.Depth,
				Rank = ApexNum.toString(n.Rank),
				Base = ApexNum.toString(n.Base),
				Text = ApexNum.formatNested(n, 0),
				ExactString = formatNestedExpression(n, 0),
			}
		end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value :: Input)
		return {
			Version = ApexNum.VERSION,
			Sign = x.Sign,
			Magnitude = x.Mag,
			Reciprocal = isReciprocalTrusted(x),
			Approximate = isApproximateTrusted(x),
			LayerLimbs = x.Layer,
			RankLimbs = x.Rank,
			CountLimbs = x.Count,
			HyperPhase = x.Phase,
			TotalLimbs = #x.Layer + #x.Rank + #x.Count,
			EstimatedPayloadBytes = estimatedValueBytes(x),
			HasHyper = hasHyperTrusted(x),
			Text = ApexNum.format(x),
			ExactString = ApexNum.toString(x),
		}
	end

	function ApexNum.debug(value: any): string
		if isNestedHyperValue(value) then
			local n = value :: NestedHyper
			return "ApexNum[" .. ApexNum.VERSION .. "] nested-depth=" .. tostring_(n.Depth) .. " expr=" .. formatNestedExpression(n, 0)
		end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		return sformat(
			"ApexNum[%s] sign=%d mag=%.17g phase=%.17g L=%s R=%s C=%s limbs=%.0f approx=%s recip=%s",
			ApexNum.VERSION,
			x.Sign,
			x.Mag,
			x.Phase,
			coordToText(x.Layer, 10),
			coordToText(x.Rank, 10),
			coordToText(x.Count, 10),
			#x.Layer + #x.Rank + #x.Count,
			tostring_(isApproximateTrusted(x)),
			tostring_(isReciprocalTrusted(x))
		)
	end
	return {}
end
