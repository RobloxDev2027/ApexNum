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
	HUGE: typeof(math.huge),
	LOG10_EXP_LIMIT: number,
	MAX_SAFE_INTEGER: number,
	VALID_FLAG_MASK: number,
	VALUE_MT: any,
	abs: typeof(math.abs),
	coerce: (Input)->Value,
	floor: typeof(math.floor),
	isApexValue: (any)->boolean,
	k_exactProduct: (number,number)->boolean,
	makeRawTrusted: (number,number,number,Coord?,Coord?,Coord?,number?)->Value,
	typeof_: typeof(typeof)
}): {}
	local ApexNum = imports.ApexNum
	local COORD_1 = imports.COORD_1
	local EMPTY_COORD = imports.EMPTY_COORD
	local EXP_LIMIT = imports.EXP_LIMIT
	local FLAG_APPROXIMATE = imports.FLAG_APPROXIMATE
	local HUGE = imports.HUGE
	local LOG10_EXP_LIMIT = imports.LOG10_EXP_LIMIT
	local MAX_SAFE_INTEGER = imports.MAX_SAFE_INTEGER
	local VALID_FLAG_MASK = imports.VALID_FLAG_MASK
	local VALUE_MT = imports.VALUE_MT
	local abs = imports.abs
	local coerce = imports.coerce
	local floor = imports.floor
	local isApexValue = imports.isApexValue
	local __k_exactProduct = imports.k_exactProduct
	local makeRawTrusted = imports.makeRawTrusted
	local typeof_ = imports.typeof_
	-- Optional 16-byte payload for plain/one-layer AP3 values. No silent
	-- compression of recursive/hyper values; the standard engine remains unchanged.
	do
		local function installCompact()
			local Compact = {}
			local exactProduct: (number,number)->boolean = __k_exactProduct
			local MAGIC = 0x41504301
			Compact.VERSION = 1
			Compact.BYTES = 16
			local function packFields(sign: number, mag: number, flags: number, layer: number): buffer
				local out = buffer.create(16)
				buffer.writef64(out, 0, mag)
				buffer.writeu32(out, 8, MAGIC)
				buffer.writei8(out, 12, sign)
				buffer.writeu8(out, 13, flags)
				buffer.writeu8(out, 14, layer)
				return out
			end
			local function plain(input: buffer): number?
				if typeof_(input) ~= "buffer" or buffer.len(input) ~= 16 then return nil end
				if buffer.readu32(input, 8) ~= MAGIC or buffer.readu8(input, 15) ~= 0 or buffer.readu8(input, 13) ~= 0 or buffer.readu8(input, 14) ~= 0 then return nil end
				local mag, sign = buffer.readf64(input, 0), buffer.readi8(input, 12)
				if sign == 0 and mag == 0 then return 0 end
				if (sign == -1 or sign == 1) and mag >= 1 and mag <= MAX_SAFE_INTEGER and (mag < EXP_LIMIT or mag == floor(mag)) then return sign * mag end
				return nil
			end
			function Compact.pack(input: Input): (buffer?, string?)
				if type(input) == "number" then
					local m = abs(input)
					if m >= 1 and m < EXP_LIMIT then return packFields(if input < 0 then -1 else 1, m, 0, 0), nil end
					if input == 0 then return packFields(0, 0, 0, 0), nil end
				end
				local kind=typeof_(input)
				if kind~="number" and kind~="string" and kind~="table" then return nil,"unsupported-value" end
				local boxed = kind == "table"
				if boxed and (getmetatable(input :: any) ~= VALUE_MT or not isApexValue(input)) then return nil, "unsupported-value" end
				local x = if boxed then input :: Value else coerce(input)
				if type(input) == "string" and x.Mag ~= x.Mag and input ~= "NaN" then return nil, "invalid-text" end
				local ok, reason = ApexNum.validate(x, true)
				if not ok then return nil, reason end
				if x.Rank ~= EMPTY_COORD or x.Count ~= EMPTY_COORD or x.Phase ~= 0 or (x.Layer ~= EMPTY_COORD and x.Layer ~= COORD_1) then return nil, "unsupported-hierarchy" end
				return packFields(x.Sign, x.Mag, x.Flags, if x.Layer == COORD_1 then 1 else 0), nil
			end
			Compact.new = Compact.pack
			function Compact.unpack(input: buffer): (Value?, string?)
				if typeof_(input) ~= "buffer" or buffer.len(input) ~= 16 then return nil, "invalid-size" end
				if buffer.readu32(input, 8) ~= MAGIC or buffer.readu8(input, 15) ~= 0 then return nil, "invalid-header" end
				local sign, flags, layer = buffer.readi8(input, 12), buffer.readu8(input, 13), buffer.readu8(input, 14)
				if sign < -1 or sign > 1 or flags > VALID_FLAG_MASK or layer > 1 then return nil, "invalid-fields" end
				local mag = buffer.readf64(input, 0)
				if mag == mag and mag < HUGE and sign ~= 0 then
					if layer == 1 then
						if mag <= LOG10_EXP_LIMIT then return nil, "noncanonical-layer" end
					elseif mag < 1 or (mag >= EXP_LIMIT and (mag > MAX_SAFE_INTEGER or mag ~= floor(mag))) then
						return nil, "invalid-magnitude"
					end
				end
				local x = makeRawTrusted(sign, flags, mag, if layer == 1 then COORD_1 else EMPTY_COORD)
				local ok, reason = ApexNum.validate(x, true)
				if not ok then return nil, reason end
				return x, nil
			end
			function Compact.isValid(input: buffer): boolean
				local x = Compact.unpack(input)
				return x ~= nil
			end
			local function operate(a: buffer, b: buffer, op: (Value, Value) -> Value, kind: number): (buffer?, string?)
				local na, nb = plain(a), plain(b)
				if na ~= nil and nb ~= nil then
					local raw = if kind == 1 then na + nb elseif kind == 2 then na - nb elseif kind == 3 then na * nb else na / nb
					local m = abs(raw)
					if m >= 1 and m < EXP_LIMIT then
						local rounded: boolean
						if kind<=2 then
							local y=if kind==1 then nb else -nb
							local t=raw-na
							rounded=(na-(raw-t))+(y-t)~=0
						elseif kind==3 then
							rounded=not exactProduct(na,nb)
						else
							rounded=raw*nb~=na or not exactProduct(raw,nb)
						end
						return packFields(if raw < 0 then -1 else 1,m,if rounded then FLAG_APPROXIMATE else 0,0),nil
					end
					if raw == 0 then return packFields(0, 0, 0, 0), nil end
				end
				local x, ex = Compact.unpack(a)
				if not x then return nil, ex end
				local y, ey = Compact.unpack(b)
				if not y then return nil, ey end
				return Compact.pack(op(x, y))
			end
			function Compact.add(a: buffer, b: buffer): (buffer?, string?) return operate(a, b, ApexNum.Fast.add, 1) end
			function Compact.sub(a: buffer, b: buffer): (buffer?, string?) return operate(a, b, ApexNum.Fast.sub, 2) end
			function Compact.mul(a: buffer, b: buffer): (buffer?, string?) return operate(a, b, ApexNum.Fast.mul, 3) end
			function Compact.div(a: buffer, b: buffer): (buffer?, string?) return operate(a, b, ApexNum.Fast.div, 4) end
			function Compact.cmp(a: buffer, b: buffer): (number?, string?)
				local na, nb = plain(a), plain(b)
				if na ~= nil and nb ~= nil then return if na < nb then -1 elseif na > nb then 1 else 0, nil end
				local x, ex = Compact.unpack(a)
				if not x then return nil, ex end
				local y, ey = Compact.unpack(b)
				if not y then return nil, ey end
				return ApexNum.Fast.cmp(x, y), nil
			end
			ApexNum.Compact = table.freeze(Compact)
		end
		installCompact()
	end
	return {}
end
