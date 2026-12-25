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
	COORD_1: Coord,
	EMPTY_COORD: Coord,
	EXP_LIMIT: number,
	FLAG_APPROXIMATE: number,
	FLAG_RECIPROCAL: number,
	HUGE: typeof(math.huge),
	MAX_SAFE_INTEGER: number,
	MIN_NORMAL: number,
	VALUE_MT: any,
	VALUE_TOKEN: {},
	abs: typeof(math.abs),
	addTrusted: (Value,Value,boolean)->Value,
	band: typeof(bit32.band),
	bor: typeof(bit32.bor),
	coerce: (Input)->Value,
	floor: typeof(math.floor),
	fromNumber: (value: number) -> Value,
	isApproximateTrusted: (Value)->boolean,
	isInf: (x: number) -> boolean,
	isNan: (number)->boolean,
	k_assignInto: (Value,Value)->Value,
	k_compressionApproxFlag: (number,number)->number,
	k_exactProduct: (number,number)->boolean,
	log10: typeof(math.log10),
	makeNaN: () -> Value,
	makeOne: () -> Value,
	mulTrusted: (Value,Value)->Value,
	policy: {limit:number?},
	powNativeExponentTrusted: (Value,number)->Value,
	textCache: any,
	tisfrozen: typeof(table.isfrozen),
	typeof_: typeof(typeof)
}): {}
	local ApexNum = imports.ApexNum
	local COORD_1 = imports.COORD_1
	local EMPTY_COORD = imports.EMPTY_COORD
	local EXP_LIMIT = imports.EXP_LIMIT
	local FLAG_APPROXIMATE = imports.FLAG_APPROXIMATE
	local FLAG_RECIPROCAL = imports.FLAG_RECIPROCAL
	local HUGE = imports.HUGE
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local MIN_NORMAL = imports.MIN_NORMAL
	local VALUE_MT = imports.VALUE_MT
	local VALUE_TOKEN = imports.VALUE_TOKEN
	local abs = imports.abs
	local addTrusted = imports.addTrusted
	local band = imports.band
	local bor = imports.bor
	local coerce = imports.coerce
	local floor = imports.floor
	local fromNumber = imports.fromNumber
	local isApproximateTrusted = imports.isApproximateTrusted
	local isInf = imports.isInf
	local isNan = imports.isNan
	local __k_assignInto = imports.k_assignInto
	local __k_compressionApproxFlag = imports.k_compressionApproxFlag
	local __k_exactProduct = imports.k_exactProduct
	local log10 = imports.log10
	local makeNaN = imports.makeNaN
	local makeOne = imports.makeOne
	local mulTrusted = imports.mulTrusted
	local policy = imports.policy
	local powNativeExponentTrusted = imports.powNativeExponentTrusted
	local textCache = imports.textCache
	local tisfrozen = imports.tisfrozen
	local typeof_ = imports.typeof_
	local assignInto = __k_assignInto
	local compressionApproxFlag = __k_compressionApproxFlag
	do
		local exactProduct = __k_exactProduct
		local sumRounded: (x: number,y: number,z: number) -> boolean
		sumRounded = function(x: number,y: number,z: number): boolean
			local t = z-x
			return (x-(z-t))+(y-t) ~= 0
		end
		local quotientRounded: (x: number,y: number,z: number) -> boolean
		quotientRounded = function(x: number,y: number,z: number): boolean
			if x==0 or abs(y)==1 or abs(y)==2 then return false end
			return abs(x)<MIN_NORMAL or z*y~=x or not exactProduct(z,y)
		end
		local function writeNative(target: Value, value: number, preserveApprox: boolean): Value
			local approx = if preserveApprox then FLAG_APPROXIMATE else 0
			if math.abs(value) >= 1 and math.abs(value) < EXP_LIMIT then
				target.Sign = if value < 0 then -1 else 1
				target.Mag = math.abs(value)
				target.Flags = approx
				target.Layer, target.Rank, target.Count, target.Phase = EMPTY_COORD, EMPTY_COORD, EMPTY_COORD, 0
				return target
			end
			if isNan(value) then
				target.Sign = 1
				target.Mag = 0 / 0
				target.Flags = 0
				target.Layer = EMPTY_COORD
			elseif value == 0 then
				target.Sign = 0
				target.Mag = 0
				target.Flags = 0
				target.Layer = EMPTY_COORD
			elseif value == HUGE or value == -HUGE then
				target.Sign = if value < 0 then -1 else 1
				target.Mag = HUGE
				target.Flags = 0
				target.Layer = EMPTY_COORD
			else
				local sign = if value < 0 then -1 else 1
				local mag = abs(value)
				local flags = approx
				local layer = EMPTY_COORD
				if mag < 1 then
					local inv = 1 / mag
					flags = bor(flags, FLAG_RECIPROCAL)
					if inv == HUGE then
						mag = -log10(mag)
						flags = bor(flags, FLAG_APPROXIMATE)
						layer = COORD_1
					elseif inv >= EXP_LIMIT and not (inv <= MAX_SAFE_INTEGER and inv == floor(inv)) then
						local lm = log10(inv)
						flags = bor(flags, compressionApproxFlag(inv, lm))
						mag = lm
						layer = COORD_1
					else
						if 1/inv~=mag then flags=bor(flags,FLAG_APPROXIMATE) end
						mag = inv
					end
				elseif mag >= EXP_LIMIT and not (mag <= MAX_SAFE_INTEGER and mag == floor(mag)) then
					local original = mag
					mag = log10(mag)
					flags = bor(flags, compressionApproxFlag(original, mag))
					layer = COORD_1
				end
				target.Sign = sign
				target.Mag = mag
				target.Flags = flags
				target.Layer = layer
			end
			target.Rank = EMPTY_COORD
			target.Count = EMPTY_COORD
			target.Phase = 0
			return target
		end

		local mutable: (target: Value) -> boolean
		mutable = function(target: Value): boolean
			return type(target) == "table" and target.__ApexToken == VALUE_TOKEN and not tisfrozen(target)
		end

		local function directNative(target: Value): number?
			local mag = target.Mag
			if isNan(mag) or mag == HUGE or #target.Layer ~= 0 or #target.Rank ~= 0 then return nil end
			if target.Sign == 0 then return 0 end
			local n = if band(target.Flags, FLAG_RECIPROCAL) ~= 0 then 1 / mag else mag
			return target.Sign * n
		end

		local function operand(v: Input): number?
			local kind = type(v)
			if kind == "number" then return v :: number end
			if kind == "table" and (v :: any).__ApexToken == VALUE_TOKEN then
				local x = v :: Value
				if x.Flags == 0 and #x.Layer == 0 and #x.Rank == 0 then return x.Sign * x.Mag end
				if not isApproximateTrusted(x) then return directNative(x) end
			end
			return nil
		end

		-- Squaring is exact for integer products up to the safe-integer limit.
		-- Outside this range keep the pow kernel's single rounding and logarithmic promotion.
		function ApexNum.powInt(base: Input, exponent: number): Value
			if type(exponent) ~= "number" or math.abs(exponent) > MAX_SAFE_INTEGER or exponent ~= math.floor(exponent) then return makeNaN() end
			if exponent == 0 then return makeOne() end
			local value = operand(base)
			if value and math.abs(value) >= 1 and math.abs(value) <= MAX_SAFE_INTEGER and value == math.floor(value) then
				local factor, result, remaining = value, 1, math.abs(exponent)
				while remaining > 0 do
					if remaining % 2 == 1 then
						result *= factor
						if math.abs(result) > MAX_SAFE_INTEGER then break end
					end
					remaining = math.floor(remaining/2)
					if remaining == 0 then return fromNumber(if exponent < 0 then 1/result else result) end
					factor *= factor
					if math.abs(factor) > MAX_SAFE_INTEGER then break end
				end
			end
			return ApexNum.pow(base,exponent)
		end

		-- One result allocation on the ordinary path. Luau still rounds the two operations separately.
		local function combine(a: Input,b: Input,c: Input): number?
			local x,y,z = operand(a),operand(b),operand(c)
			if x and y and z and math.abs(z) < EXP_LIMIT then
				local product = x*y
				if math.abs(product) >= 1 and math.abs(product) < EXP_LIMIT then
					local sum = product+z
					if not exactProduct(x,y) or sumRounded(product,z,sum) then return nil end
					return sum
				end
			end
			return nil
		end
		function ApexNum.mulAdd(a: Input,b: Input,c: Input): Value
			local n = combine(a,b,c)
			if n then return fromNumber(n) end
			return ApexNum.add(ApexNum.mul(a,b),c)
		end
		function ApexNum.mulAddInto(out: Value,a: Input,b: Input,c: Input): Value
			local n = combine(a,b,c)
			if n and mutable(out) then return writeNative(out,n,false) end
			return assignInto(out,ApexNum.mulAdd(a,b,c))
		end

		-- For short, dense numeric batches keep a bounded alias set, empty between calls.
		local slots: {[any]: boolean} = {}
		local function refill(out: {Value},values: {Input},scalar: number,multiply: boolean,size: number): boolean
			for i=1,size do
				local target,item = out[i],values[i]
				if type(item) ~= "number" or type(target) ~= "table" or getmetatable(target :: any) ~= VALUE_MT or target.__ApexToken ~= VALUE_TOKEN or target.__ApexNum ~= true or table.isfrozen(target) or slots[target] then
					table.clear(slots)
					return false
				end
				slots[target] = true
			end
			table.clear(slots)
			for i=1,size do
				local target,item = out[i],values[i] :: number
				local n = if multiply then item*scalar else item+scalar
				if math.abs(n) >= 1 and math.abs(n) < EXP_LIMIT then
					target.Mag = math.abs(n)
					target.Sign = if n < 0 then -1 else 1
					target.Flags,target.Phase = if (if multiply then not exactProduct(item,scalar) else sumRounded(item,scalar,n)) then FLAG_APPROXIMATE else 0,0
					target.Layer,target.Rank,target.Count = EMPTY_COORD,EMPTY_COORD,EMPTY_COORD
				elseif multiply then
					ApexNum.mulInto(target,item,scalar)
				else
					ApexNum.addInto(target,item,scalar)
				end
			end
			return true
		end

		-- Never overwrite a live input or reuse the same result table in two slots.
		local function batchInto(out: {Value},values: {Input},rhs: Input,multiply: boolean): {Value}
			if type(out) ~= "table" or tisfrozen(out) or type(values) ~= "table" then error("Expected a writable output array and an input array",3) end
			local size,previous = #values,#out
			if previous == size and size <= 1024 and type(rhs) == "number" and getmetatable(out :: any) == nil and getmetatable(values :: any) == nil and refill(out,values,rhs,multiply,size) then return out end
			local used = {}
			if type(rhs) == "table" then used[rhs] = true end
			for i=1,size do
				local item = values[i]
				if type(item) == "table" then used[item] = true end
			end
			local scalar = operand(rhs)
			local boxed = if not scalar then coerce(rhs) else nil
			for i=1,size do
				local target,item = out[i],values[i]
				local reuse = target and not used[target] and mutable(target)
				if reuse then used[target] = true end
				if scalar then
					if reuse and type(item) == "number" then
						local n = if multiply then item*scalar else item+scalar
						if math.abs(n) >= 1 and math.abs(n) < EXP_LIMIT then
							writeNative(target,n,(if multiply then not exactProduct(item,scalar) else sumRounded(item,scalar,n)))
							continue
						end
					end
					if reuse then
						if multiply then ApexNum.mulInto(target,item,scalar) else ApexNum.addInto(target,item,scalar) end
					else
						out[i] = if multiply then ApexNum.mul(item,scalar) else ApexNum.add(item,scalar)
					end
				else
					local x = coerce(item)
					local result = if multiply then mulTrusted(x,boxed :: Value) else addTrusted(x,boxed :: Value,false)
					out[i] = if reuse then assignInto(target,result) else result
				end
			end
			for i=size+1,previous do out[i] = nil :: any end
			return out
		end
		function ApexNum.batchAddInto(out: {Value},values: {Input},rhs: Input): {Value} return batchInto(out,values,rhs,false) end
		function ApexNum.batchMulInto(out: {Value},values: {Input},rhs: Input): {Value} return batchInto(out,values,rhs,true) end

		function ApexNum.fromStringInto(target: Value, text: string): Value
			if text == textCache.decimal and text ~= "" then return ApexNum.fromNumberInto(target,textCache.number) end
			if textCache.last == text and textCache.value and textCache.limit == policy.limit then return assignInto(target,textCache.value) end
			if type(text)=="string" and #text<=96 and string.match(text,"^[+-]?%d+$") then
				local n = tonumber(text)
				if n and abs(n)<=MAX_SAFE_INTEGER then
					textCache.decimal,textCache.number = text,n
					return ApexNum.fromNumberInto(target,n)
				end
			end
			return assignInto(target, textCache.read(text, true))
		end

		function ApexNum.fromNumberInto(target: Value, n: number): Value
			if not mutable(target) then return assignInto(target, fromNumber(n)) end
			return writeNative(target, n, false)
		end

		-- Share the four write paths to keep native code within the module budget.
		local function arithmeticInto(target:Value,a:Input,b:Input,op:string,update:boolean): Value
			if mutable(target) then
				local own = update and type(b)=="number"
				local x,y = if own then directNative(target) else operand(a),operand(b)
				if x and y and abs(x)<HUGE and abs(y)<HUGE then
					local rounded = own and isApproximateTrusted(target)
					if op=="add" or op=="sub" then
						local rhs = if op=="add" then y else -y
						local z = x+rhs
						if abs(z)<HUGE then return writeNative(target,z,rounded or sumRounded(x,rhs,z)) end
					elseif op=="mul" then
						local z = x*y
						if abs(z)<HUGE and (abs(z)>=MIN_NORMAL or x==0 or y==0) then return writeNative(target,z,rounded or not exactProduct(x,y)) end
					elseif y~=0 then
						local z = x/y
						if abs(z)<HUGE and (abs(z)>=MIN_NORMAL or x==0) then return writeNative(target,z,rounded or quotientRounded(x,y,z)) end
					end
				end
			end
			return assignInto(target,ApexNum[op](a,b))
		end
		function ApexNum.set(target:Value,value:Input):Value return assignInto(target,coerce(value)) end
		function ApexNum.addInto(t:Value,a:Input,b:Input):Value return arithmeticInto(t,a,b,"add",false) end
		function ApexNum.addeq(t:Value,b:Input):Value return arithmeticInto(t,t,b,"add",true) end
		function ApexNum.subInto(t:Value,a:Input,b:Input):Value return arithmeticInto(t,a,b,"sub",false) end
		function ApexNum.subeq(t:Value,b:Input):Value return arithmeticInto(t,t,b,"sub",true) end
		function ApexNum.mulInto(t:Value,a:Input,b:Input):Value return arithmeticInto(t,a,b,"mul",false) end
		function ApexNum.muleq(t:Value,b:Input):Value return arithmeticInto(t,t,b,"mul",true) end
		function ApexNum.divInto(t:Value,a:Input,b:Input):Value return arithmeticInto(t,a,b,"div",false) end
		function ApexNum.diveq(t:Value,b:Input):Value return arithmeticInto(t,t,b,"div",true) end
		function ApexNum.poweq(target: Value, value: Input): Value
			if not mutable(target) then return assignInto(target, ApexNum.pow(target, value)) end
			if typeof_(value) == "number" then
				local p = value :: number
				if p == 3 or p == -1 or p == 1 or p == 0 or isApproximateTrusted(target) then
					return assignInto(target,powNativeExponentTrusted(target,p))
				end
				local current = directNative(target)
				if current ~= nil and not isNan(p) and not isInf(p) and (current >= 0 or p == floor(p)) then
					local result = current ^ p
					if abs(result) < HUGE and (abs(result) >= MIN_NORMAL or current == 0) then return writeNative(target, result, isApproximateTrusted(target)) end
				end
			end
			return assignInto(target, ApexNum.pow(target, value))
		end

		function ApexNum.modeq(target: Value, value: Input): Value return assignInto(target, ApexNum.mod(target, value)) end
		function ApexNum.remeq(target: Value, value: Input): Value return assignInto(target, ApexNum.rem(target, value)) end
		function ApexNum.mineq(target: Value, value: Input): Value return assignInto(target, ApexNum.min(target, value)) end
		function ApexNum.maxeq(target: Value, value: Input): Value return assignInto(target, ApexNum.max(target, value)) end

		-- Allocation-free trusted mutable hot-loop operations for direct/native values.
		ApexNum.Fast.addNumberEq = ApexNum.addeq
		ApexNum.Fast.subNumberEq = ApexNum.subeq
		ApexNum.Fast.mulNumberEq = ApexNum.muleq
		ApexNum.Fast.divNumberEq = ApexNum.diveq
		ApexNum.Fast.powNumberEq = function(target: Value, p: number): Value
			if p == 3 or p == -1 or p == 1 or p == 0 or isApproximateTrusted(target) then
				return assignInto(target,powNativeExponentTrusted(target,p))
			end
			local current = directNative(target)
			if current ~= nil and not isNan(p) and not isInf(p) and (current >= 0 or p == floor(p)) then
				local result = current ^ p
				if abs(result) < HUGE and (abs(result) >= MIN_NORMAL or current == 0) then return writeNative(target, result, isApproximateTrusted(target)) end
			end
			return assignInto(target, ApexNum.Fast.powNumber(target, p))
		end
	end
	return {}
end
