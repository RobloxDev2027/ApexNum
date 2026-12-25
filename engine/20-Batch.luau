--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Coord = Types.Coord
type Value = Types.Value
type Input = Types.Input

-- Component installer
return function(imports: {
	ApexNum: any,
	EMPTY_COORD: Coord,
	EXP_LIMIT: number,
	FLAG_APPROXIMATE: number,
	FLAG_RECIPROCAL: number,
	HUGE: typeof(math.huge),
	MIN_NORMAL: number,
	R: any,
	VALUE_MT: any,
	VALUE_TOKEN: {},
	abs: typeof(math.abs),
	absCmp: (Value,Value)->number,
	addTrusted: (Value,Value,boolean)->Value,
	cloneValue: (x: Value) -> Value,
	coerce: (Input)->Value,
	fromNumber: (value: number) -> Value,
	hasHyperTrusted: (Value)->boolean,
	isApexValue: (any)->boolean,
	isApproximateTrusted: (Value)->boolean,
	isNan: (number)->boolean,
	isReciprocalTrusted: (Value)->boolean,
	k_exactProduct: (number,number)->boolean,
	k_oddSignificand: (number)->number,
	makeInfinity: (sign: number) -> Value,
	makeNaN: () -> Value,
	makeOne: () -> Value,
	makeRawTrusted: (number,number,number,Coord?,Coord?,Coord?,number?)->Value,
	makeZero: () -> Value,
	max: typeof(math.max),
	min: typeof(math.min),
	mulTrusted: (Value,Value)->Value,
	negTrusted: (Value)->Value,
	recipTrustedValue: (Value)->Value,
	sameAbsCore: (Value,Value)->boolean,
	tcreate: typeof(table.create),
	tfreeze: typeof(table.freeze),
	tisfrozen: typeof(table.isfrozen),
	tostring_: typeof(tostring),
	typeof_: typeof(typeof),
	withApprox: (x: Value) -> Value
}): {}
	local ApexNum = imports.ApexNum
	local EMPTY_COORD = imports.EMPTY_COORD
	local EXP_LIMIT = imports.EXP_LIMIT
	local FLAG_APPROXIMATE = imports.FLAG_APPROXIMATE
	local FLAG_RECIPROCAL = imports.FLAG_RECIPROCAL
	local HUGE = imports.HUGE
	local MIN_NORMAL = imports.MIN_NORMAL
	local R = imports.R
	local VALUE_MT = imports.VALUE_MT
	local VALUE_TOKEN = imports.VALUE_TOKEN
	local abs = imports.abs
	local absCmp = imports.absCmp
	local addTrusted = imports.addTrusted
	local cloneValue = imports.cloneValue
	local coerce = imports.coerce
	local fromNumber = imports.fromNumber
	local hasHyperTrusted = imports.hasHyperTrusted
	local isApexValue = imports.isApexValue
	local isApproximateTrusted = imports.isApproximateTrusted
	local isNan = imports.isNan
	local isReciprocalTrusted = imports.isReciprocalTrusted
	local __k_exactProduct = imports.k_exactProduct
	local oddSignificand = imports.k_oddSignificand
	local makeInfinity = imports.makeInfinity
	local makeNaN = imports.makeNaN
	local makeOne = imports.makeOne
	local makeRawTrusted = imports.makeRawTrusted
	local makeZero = imports.makeZero
	local max = imports.max
	local min = imports.min
	local mulTrusted = imports.mulTrusted
	local negTrusted = imports.negTrusted
	local recipTrustedValue = imports.recipTrustedValue
	local sameAbsCore = imports.sameAbsCore
	local tcreate = imports.tcreate
	local tfreeze = imports.tfreeze
	local tisfrozen = imports.tisfrozen
	local tostring_ = imports.tostring_
	local typeof_ = imports.typeof_
	local withApprox = imports.withApprox
	-- Batch / production helpers ---------------------------------------------------

	do
		-- Keep the accumulator unboxed. Replay through the original kernels on range promotion.
		local function sumNative(values: {Input}): (number?, boolean?)
			local total, correction = 0, 0
			local rounded=false
			for i = 1,#values do
				local item = values[i]
				local n: number
				if type(item) == "number" then
					n = item
				elseif type(item) == "table" and (item :: any).__ApexToken == VALUE_TOKEN then
					local x = item :: Value
					if x.Layer ~= EMPTY_COORD or x.Rank ~= EMPTY_COORD then return nil,nil end
					if x.Flags == 0 then n = x.Sign*x.Mag
					elseif x.Flags == FLAG_RECIPROCAL then n = x.Sign/x.Mag
					else return nil,nil end
				else return nil,nil end
				local nextTotal = total + n
				if not (math.abs(nextTotal) < HUGE) then return nil,nil end
				local delta=if math.abs(total)>=math.abs(n) then (total-nextTotal)+n else (n-nextTotal)+total
				local nextCorrection=correction+delta
				local t=nextCorrection-correction
				if (correction-(nextCorrection-t))+(delta-t)~=0 then rounded=true end
				correction,total=nextCorrection,nextTotal
			end
			-- Nonfinite terms and overflow propagate into the compensated result.
			local result = total + correction
			if math.abs(result) < HUGE then return result,rounded or correction ~= result-total end
			return nil,nil
		end

		local function productNative(values: {Input}): (number?,boolean?)
			local total = 1
			local rounded=false
			for i = 1,#values do
				local item = values[i]
				local n: number
				if type(item) == "number" then
					n = item
				elseif type(item) == "table" and (item :: any).__ApexToken == VALUE_TOKEN then
					local x = item :: Value
					if x.Layer ~= EMPTY_COORD or x.Rank ~= EMPTY_COORD then return nil,nil end
					if x.Flags == 0 then n = x.Sign*x.Mag
					elseif x.Flags == FLAG_RECIPROCAL then n = x.Sign/x.Mag
					else return nil,nil end
				else return nil,nil end
				local product = total*n
				local magnitude = math.abs(product)
				if not (magnitude < HUGE) or (magnitude < MIN_NORMAL and total ~= 0 and n ~= 0) then return nil,nil end
				if not rounded and not (magnitude<EXP_LIMIT and total==math.floor(total) and n==math.floor(n)) and not __k_exactProduct(total,n) then rounded=true end
				total = product
			end
			if math.abs(total) < HUGE then return total,rounded end
			return nil,nil
		end

		local function scaledFiniteProduct(values: {Input}): Value?
			local mantissa,exponent=1,0
			local zero,rounded=false,false
			local exactProduct: (number,number)->boolean=__k_exactProduct
			for i=1,#values do
				local item=values[i]
				local n: number
				if type(item)=="number" then n=item
				elseif type(item)=="table" and item.__ApexToken==VALUE_TOKEN and item.Layer==EMPTY_COORD and item.Rank==EMPTY_COORD then
					if item.Flags==0 then n=item.Sign*item.Mag
					elseif item.Flags==FLAG_RECIPROCAL then n=item.Sign/item.Mag
					else return nil end
				else return nil end
				if not (abs(n)<HUGE) then return nil end
				if n==0 then zero=true
				else
					local m,e=math.frexp(n)
					if not exactProduct(mantissa,m) then rounded=true end
					mantissa*=m
					exponent+=e
					if abs(mantissa)<0.5 then mantissa*=2;exponent-=1 end
				end
			end
			if zero then return makeZero() end
			if exponent>=-1073 and exponent<=1024 then
				local result=math.ldexp(mantissa,exponent)
				if result~=0 and abs(result)<HUGE then
					local m,e=math.frexp(result)
					local out=fromNumber(result)
					return if rounded or m~=mantissa or e~=exponent then withApprox(out) else out
				end
			end
			return nil
		end

	local function reciprocalProduct(values: {Input}): Value
		local boxed: {Value}=tcreate(#values) :: {Value}
		local direct,inverse=false,false
		for i=1,#values do
			local x=coerce(values[i])
			if isNan(x.Mag) then return makeNaN() end
			boxed[i]=x
			if x.Sign~=0 and x.Mag<HUGE and (#x.Layer>0 or #x.Rank>0) then
				if isReciprocalTrusted(x) then inverse=true else direct=true end
			end
		end
		local skipped: {[number]:boolean}={}
		if direct and inverse then
			-- Pair only matching represented magnitudes before a dominating
			-- hierarchy can erase an unrelated finite factor.
			local terms: {{Index:number,Key:Value,Inverse:boolean}}={}
			for i,x in boxed do
				if x.Sign~=0 and x.Mag<HUGE and (#x.Layer>0 or #x.Rank>0) then
					local reciprocal=isReciprocalTrusted(x)
					terms[#terms+1]={Index=i,Key=if reciprocal then recipTrustedValue(x) else x,Inverse=reciprocal}
				end
			end
			table.sort(terms,function(a,b) return absCmp(a.Key,b.Key)>0 end)
			local i=1
			while i<=#terms do
				local first=terms[i]
				local pendingDirect: {number}={}
				local pendingInverse: {number}={}
				local j=i
				while j<=#terms and sameAbsCore(first.Key,terms[j].Key) do
					local term=terms[j]
					local stack=if term.Inverse then pendingInverse else pendingDirect
					stack[#stack+1]=term.Index
					j+=1
				end
				for k=1,min(#pendingDirect,#pendingInverse) do
					skipped[pendingDirect[k]]=true
					skipped[pendingInverse[k]]=true
				end
				i=j
			end
		end
		local result: Value?=nil
		local negative,approximate=false,false
		for i,x in boxed do
			if skipped[i] then
				if x.Sign<0 then negative=not negative end
				approximate=approximate or isApproximateTrusted(x)
			else
				result=if result then mulTrusted(result,x) else cloneValue(x)
			end
		end
		local out=result or makeOne()
		if negative then out=negTrusted(out) end
		if approximate then out=withApprox(out) end
		return out
	end
	local function sumFallback(values: {Input}): Value
		-- Keep already-boxed inputs borrowed until we actually need writable
		-- storage. Non-native coercions are materialized once; mixed-sign sorting
		-- never mutates the caller's array.
		local size = #values
		local items: {Value}? = nil
		local positive, negative = false, false
		for i = 1, size do
			local item = values[i]
			local x = coerce(item)
			if isNan(x.Mag) then return makeNaN() end
			if items ~= nil then
				items[i] = x
			elseif x ~= item then
				local copy: {Value} = tcreate(size) :: {Value}
				for j = 1, i - 1 do copy[j] = values[j] :: Value end
				copy[i] = x
				items = copy
			end
			if x.Sign > 0 then positive = true elseif x.Sign < 0 then negative = true end
		end
		local out = makeZero()
		local boxed = items or (values :: {Value})
		if not positive or not negative then
			for i = 1, size do out = addTrusted(out, boxed[i], false) end
			return out
		end
		if items == nil then
			local copy: {Value} = tcreate(size) :: {Value}
			for i = 1, size do copy[i] = boxed[i] end
			items = copy
		end
		local sorted = items :: {Value}
		table.sort(sorted, function(a: Value, b: Value): boolean
			if a.Sign == 0 then return false end
			if b.Sign == 0 then return true end
			return absCmp(a, b) > 0
		end)
		local i = 1
		while i <= #sorted do
			local first = sorted[i]
			if first.Sign == 0 then break end
			if first.Mag == HUGE then
				-- Infinity is not cancellable, even with equal opposite sign.
				out = addTrusted(out, first, false)
				i += 1
			else
				local j = i + 1
				local balance = first.Sign
				local approximate = isApproximateTrusted(first)
				while j <= #sorted and sorted[j].Sign ~= 0 and sameAbsCore(first, sorted[j]) do
					balance += sorted[j].Sign
					approximate = approximate or isApproximateTrusted(sorted[j])
					j += 1
				end
				if balance ~= 0 then
					local term = makeRawTrusted(if balance < 0 then -1 else 1, first.Flags, first.Mag, first.Layer, first.Rank, first.Count, first.Phase)
					if approximate then term = withApprox(term) end
					if abs(balance) > 1 then term = mulTrusted(term, fromNumber(abs(balance))) end
					out = addTrusted(out, term, false)
				end
				i = j
			end
		end
		return out
	end

	function ApexNum.sum(values: {Input}): Value
		if typeof_(values) ~= "table" then return makeNaN() end
		if #values == 1 then
			local item = values[1]
			local x = coerce(item)
			return if x == item then cloneValue(x) else x
		end
		local fast,lost = sumNative(values)
		if fast then return if lost then withApprox(fromNumber(fast)) else fromNumber(fast) end
		return sumFallback(values)
	end

	function ApexNum.product(values: {Input}): Value
		if typeof_(values) ~= "table" then return makeNaN() end
		if #values == 1 then
			local item = values[1]
			local x = coerce(item)
			return if x == item then cloneValue(x) else x
		end
		local fast,rounded = productNative(values)
		if fast then local out=fromNumber(fast); return if rounded then withApprox(out) else out end
		local scaled=scaledFiniteProduct(values)
		if scaled then return scaled end
		return reciprocalProduct(values)
	end

	function ApexNum.mean(values: {Input}): Value
		if typeof_(values) ~= "table" or #values == 0 then return makeNaN() end
		if #values == 1 then
			local item = values[1]
			local x = coerce(item)
			return if x == item then cloneValue(x) else x
		end
		local total,lost = sumNative(values)
		if total then
			if lost then return withApprox(ApexNum.div(total,#values)) end
			return ApexNum.div(total,#values)
		end
		return ApexNum.div(sumFallback(values), #values)
	end
	end

	local function positiveTerm(item: Input): number?
		if type(item) == "number" then return if item > 0 and item < HUGE then item else nil end
		if type(item) == "table" and item.__ApexToken == VALUE_TOKEN and item.Sign == 1 and item.Layer == EMPTY_COORD and item.Rank == EMPTY_COORD and item.Mag < HUGE then
			if item.Flags == 0 then return item.Mag end
			if item.Flags == FLAG_RECIPROCAL then return 1/item.Mag end
		end
		return nil
	end

	function ApexNum.geometricMean(values: {Input}): Value
		if typeof_(values) ~= "table" or #values == 0 then return makeNaN() end
		if #values == 1 then
			local x = coerce(values[1])
			return if x.Sign < 0 then makeNaN() else cloneValue(x)
		end
		local sum,err=0,0
		local first: number?=nil
		local identical=true
		for i=1,#values do
			local n=positiveTerm(values[i])
			if not n then break end
			if first==nil then first=n elseif n~=first then identical=false end
			if i==#values then
				if identical then return fromNumber(n) end
				if i==2 and first then
					local prod=first*n
					if prod>=MIN_NORMAL and prod<HUGE and __k_exactProduct(first,n) then
						local root=math.sqrt(prod)
						if root*root==prod and __k_exactProduct(root,root) then return fromNumber(root) end
					end
				end
			end
			local term = math.log(n)
			local nextSum = sum + term
			if not (abs(nextSum) < HUGE) then break end
			if abs(sum) >= abs(term) then err += (sum-nextSum)+term else err += (term-nextSum)+sum end
			sum = nextSum
			if i == #values then
				local result = math.exp((sum+err)/#values)
				if result >= MIN_NORMAL and result < HUGE then return withApprox(fromNumber(result)) end
			end
		end
		local terms: {Input} = tcreate(#values) :: {Input}
		local hasZero = false
		local hasInfinity = false
		for i = 1, #values do
			local x = coerce(values[i])
			if isNan(x.Mag) or x.Sign < 0 then return makeNaN() end
			if x.Sign == 0 then
				hasZero = true
			elseif x.Mag == HUGE then
				hasInfinity = true
			else
				terms[#terms+1] = ApexNum.ln(x)
			end
		end
		if hasZero and hasInfinity then return makeNaN() end
		if hasZero then return makeZero() end
		if hasInfinity then return makeInfinity(1) end
		return ApexNum.exp(ApexNum.div(ApexNum.sum(terms), #values))
	end

	function ApexNum.harmonicMean(values: {Input}): Value
		if typeof_(values) ~= "table" or #values == 0 then return makeNaN() end
		local sum,err=0,0
		local first: number?=nil
		local identical,rounded=true,false
		for i=1,#values do
			local n=positiveTerm(values[i])
			if not n then break end
			if first==nil then first=n elseif n~=first then identical=false end
			if i==#values and identical then return fromNumber(n) end
			local term=1/n
			if term*n~=1 or not __k_exactProduct(term,n) then rounded=true end
			local nextSum=sum+term
			if not (abs(nextSum)<HUGE) then break end
			local delta=if abs(sum)>=abs(term) then (sum-nextSum)+term else (term-nextSum)+sum
			local nextErr=err+delta
			local t=nextErr-err
			if (err-(nextErr-t))+(delta-t)~=0 then rounded=true end
			sum,err=nextSum,nextErr
			if i==#values then
				local denominator=sum+err
				local result=#values/denominator
				if result>=MIN_NORMAL and result<HUGE then
					local out=fromNumber(result)
					return if rounded or err~=denominator-sum or result*denominator~=#values or not __k_exactProduct(result,denominator) then withApprox(out) else out
				end
			end
		end
		local terms: {Input} = tcreate(#values) :: {Input}
		local allInfinite = true
		local infiniteSign = 0
		for i = 1, #values do
			local x = coerce(values[i])
			if isNan(x.Mag) or x.Sign == 0 then return makeNaN() end
			if x.Mag == HUGE then
				if infiniteSign == 0 then
					infiniteSign = x.Sign
				elseif infiniteSign ~= x.Sign then
					infiniteSign = 2 -- mixed signs: no unique extended-real mean
				end
			else
				allInfinite = false
			end
			terms[i] = recipTrustedValue(x)
		end
		local reciprocalSum = ApexNum.sum(terms)
		if reciprocalSum.Sign == 0 then
			if allInfinite and (infiniteSign == 1 or infiniteSign == -1) then
				return makeInfinity(infiniteSign)
			end
			return makeNaN()
		end
		return ApexNum.div(#values, reciprocalSum)
	end

	function ApexNum.batchAdd(values: {Input}, amount: Input): {Value}
		if typeof_(values) ~= "table" then return {} end
		local out: {Value} = tcreate(#values) :: {Value}
		if type(amount) == "table" and amount.__ApexToken == VALUE_TOKEN and amount.Flags == 0 and amount.Layer == EMPTY_COORD and amount.Rank == EMPTY_COORD then amount = amount.Mag*amount.Sign end
		if type(amount) == "number" then
			local rhs = amount :: number
			for i = 1,#values do
				local item = values[i]
				local n: number? = nil
				if type(item) == "number" then
					n = item
				elseif type(item) == "table" and (item :: any).__ApexToken == VALUE_TOKEN then
					local x = item :: Value
					if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD then n = x.Mag*x.Sign end
				end
				if n then
					local result = n + rhs
					if math.abs(result) >= 1 and math.abs(result) < EXP_LIMIT then
						out[i] = (setmetatable({__ApexToken = VALUE_TOKEN, Sign = if result < 0 then -1 else 1, Mag = math.abs(result), Flags = if (n-(result-(result-n)))+(rhs-(result-n))~=0 then FLAG_APPROXIMATE else 0, Layer = EMPTY_COORD, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0},VALUE_MT) :: any) :: Value
						continue
					end
				end
				out[i] = ApexNum.add(item,rhs)
			end
			return out
		end
		local rhs = coerce(amount)
		for i = 1, #values do out[i] = addTrusted(coerce(values[i]), rhs, false) end
		return out
	end

	function ApexNum.batchMul(values: {Input}, multiplier: Input): {Value}
		if typeof_(values) ~= "table" then return {} end
		local out: {Value} = tcreate(#values) :: {Value}
		if type(multiplier) == "table" and multiplier.__ApexToken == VALUE_TOKEN and multiplier.Flags == 0 and multiplier.Layer == EMPTY_COORD and multiplier.Rank == EMPTY_COORD then multiplier = multiplier.Mag*multiplier.Sign end
		if type(multiplier) == "number" then
			local rhs = multiplier :: number
			local rhsAbs=abs(rhs)
			local rhsInteger=rhs==math.floor(rhs)
			local rhsOdd=if rhsAbs>0 and rhsAbs<HUGE then oddSignificand(rhs) else 0
			for i = 1,#values do
				local item = values[i]
				local n: number? = nil
				if type(item) == "number" then
					n = item
				elseif type(item) == "table" and (item :: any).__ApexToken == VALUE_TOKEN then
					local x = item :: Value
					if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD then n = x.Mag*x.Sign end
				end
				if n then
					local result = n * rhs
					if math.abs(result) >= 1 and math.abs(result) < EXP_LIMIT then
						out[i] = (setmetatable({__ApexToken = VALUE_TOKEN, Sign = if result < 0 then -1 else 1, Mag = math.abs(result), Flags = if rhsAbs==1 or abs(n)==1 or (rhsInteger and n==math.floor(n)) or oddSignificand(n)*rhsOdd<9007199254740992 then 0 else FLAG_APPROXIMATE, Layer = EMPTY_COORD, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0},VALUE_MT) :: any) :: Value
						continue
					end
				end
				out[i] = ApexNum.mul(item,rhs)
			end
			return out
		end
		local rhs = coerce(multiplier)
		for i = 1, #values do out[i] = mulTrusted(coerce(values[i]), rhs) end
		return out
	end

	function ApexNum.freeze(value: Input): Value
		local out = cloneValue(coerce(value))
		return tfreeze(out) :: any
	end

	function ApexNum.isFrozen(value: any): boolean
		return isApexValue(value) and tisfrozen(value)
	end

	function ApexNum.depth(value: Input): number
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		return max(#x.Layer, #x.Rank, #x.Count)
	end

	function ApexNum.complexity(value: Input): string
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if isNan(x.Mag) then return "nan" end
		if x.Mag == HUGE then return "infinity" end
		if x.Sign == 0 then return "zero" end
		if hasHyperTrusted(x) then
			if #x.Rank >= 2 or #x.Count >= 2 then return "recursive-hyper" end
			return "hyper"
		end
		if #x.Layer >= 2 then return "recursive-layer" end
		if #x.Layer == 1 then return "layer" end
		if isReciprocalTrusted(x) then return "reciprocal" end
		return "direct"
	end

	function ApexNum.memoryEstimate(value: Input): number
		return ApexNum.estimatedBytes(value)
	end

	function ApexNum.stats(value: Input): {[string]: any}
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		return {
			Type = ApexNum.complexity(x),
			Sign = x.Sign,
			Magnitude = x.Mag,
			LayerLimbs = #x.Layer,
			RankLimbs = #x.Rank,
			CountLimbs = #x.Count,
			HyperPhase = x.Phase,
			TotalLimbs = #x.Layer + #x.Rank + #x.Count,
			Depth = max(#x.Layer, #x.Rank, #x.Count),
			EstimatedBytes = ApexNum.estimatedBytes(x),
			Approximate = isApproximateTrusted(x),
			Reciprocal = isReciprocalTrusted(x),
			Frozen = tisfrozen(x),
		}
	end

	function ApexNum.explain(value: Input): string
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		local kind = ApexNum.complexity(x)
		return "ApexNum<" .. kind .. "> sign=" .. tostring_(x.Sign)
			.. " mag=" .. tostring_(x.Mag)
			.. " phase=" .. tostring_(x.Phase)
			.. " limbs=" .. tostring_(#x.Layer) .. "/" .. tostring_(#x.Rank) .. "/" .. tostring_(#x.Count)
			.. " approx=" .. tostring_(isApproximateTrusted(x))
			.. " bytes~" .. tostring_(ApexNum.estimatedBytes(x))
	end

	function ApexNum.lbcompare(a: any, b: any)
		local x = if type(a)=="string" and string.find(a,"^%s*{") then ApexNum.BEAF.parse(a) else a
		local y = if type(b)=="string" and string.find(b,"^%s*{") then ApexNum.BEAF.parse(b) else b
		if x==nil or y==nil then return nil,"invalid-row" end
		if R.isRow(x) or R.isRow(y) then
			if not R.isRow(x) or not R.isRow(y) then return nil,"mixed-domains" end
			return ApexNum.BEAF.compare(x,y)
		end
		return ApexNum.cmp(a,b)
	end
	return {}
end
