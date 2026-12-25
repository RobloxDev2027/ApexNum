--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Ordinal = Types.Ordinal
type SaveRecord = Types.SaveRecord

-- Component installer
return function(imports: {
	ApexNum: any,
	R: any
}): {}
	local ApexNum = imports.ApexNum
	local R = imports.R
	do
		local S = {}
		local function revision(n: number): boolean
			return type(n) == "number" and n >= 1 and n <= 9007199254740991 and n == math.floor(n)
		end
		local canonical: (kind: string,value: any,reading: boolean) -> string
		canonical = function(kind: string,value: any,reading: boolean): string
			if kind=="rational" and not reading and type(value)=="table" then return ApexNum.Rational.toString(value) end
			if kind=="ordinal" then return ApexNum.Ordinal.encode(if reading then ApexNum.Ordinal.decode(value) else value) end
			if kind=="scientific" then return ApexNum.Scientific.new(value) end
			if kind == "number" then
				if not reading and type(value)=="number" then
					local x = ApexNum.fromNumber(value)
					assert(ApexNum.toNumber(x)==value and not ApexNum.isApproximate(x),"lossy native conversion")
					value=x
				end
				local x = if reading then ApexNum.fromString(value) else value
				assert(ApexNum.validate(x,true) and ApexNum.isFinite(x))
				local text = ApexNum.toLegacyString(x)
				if not reading then assert(ApexNum.structuralEq(x,ApexNum.fromString(text))) end
				return text
			end
			if kind == "graph" then
				local x = if reading then assert(ApexNum.Adaptive.decode(value)) else value
				return assert(ApexNum.Adaptive.encode(x))
			end
			assert(type(value) == "string")
			if kind == "decimal" then return ApexNum.Exact.new(value) end
			assert(kind == "rational")
			return ApexNum.Rational.toString(value)
		end
		function S.pack(kind: string,value: any,rev: number): (string?,string?)
			if not revision(rev) then return nil,"invalid-revision" end
			local ok,text = pcall(canonical,kind,value,false)
			if not ok then return nil,"invalid-or-unsupported" end
			local header = tostring(rev).."|"..kind
			if #header+#text+22 > 1048576 then return nil,"byte-budget" end
			return "AS1|"..header.."|"..R.recordHash(header,text).."|"..text,nil
		end
		function S.unpack(wire: string): (SaveRecord?,string?)
			if type(wire) ~= "string" or #wire > 1048576 then return nil,"invalid-size" end
			local rev,kind,check,pos = string.match(string.sub(wire,1,49),"^AS1|([1-9]%d*)|(%a+)|(%x+)|()")
			local n = tonumber(rev)
			if not rev or not n or not revision(n) or tostring(n) ~= rev or not kind or not check or #check ~= 16 or not pos then return nil,"invalid-header" end
			local text = string.sub(wire,pos)
			if R.recordHash(rev.."|"..kind,text) ~= check then return nil,"checksum-mismatch" end
			local ok,result = pcall(canonical,kind,text,true)
			if not ok or text ~= result then return nil,"noncanonical-or-unsupported" end
			return {Kind=kind,Text=text,Revision=n},nil
		end
		function S.restore(record: SaveRecord): (any,string?)
			if type(record)~="table" or getmetatable(record :: any)~=nil or not revision(record.Revision) or type(record.Text)~="string" or #record.Text>1048576 then return nil,"invalid-record" end
			local kind,text = record.Kind,record.Text
			if kind=="graph" then return ApexNum.Adaptive.decode(text) end
			local ok,v = pcall(canonical,kind,text,true)
			if not ok or text~=v then return nil,"invalid-record" end
			if kind=="ordinal" then return ApexNum.Ordinal.decode(text),nil end
			if kind=="number" then return ApexNum.fromString(text),nil end
			if kind=="rational" then return ApexNum.Rational.new(text),nil end
			return text,nil
		end
		function S.update(store: any,key: string,kind: string,value: any,expected: number): (string?,string?)
			if expected ~= 0 and not revision(expected) then return nil,"invalid-revision" end
			local wire,reason = S.pack(kind,value,expected+1)
			if not wire then return nil,reason end
			local refusal: string? = "no-callback"
			local ok,receipt = pcall(function()
				return store:UpdateAsync(key,function(old: any,info: any): ...any
					if old ~= nil then
						local current,err = S.unpack(old)
						if not current then refusal = err or "invalid-record"; return nil end
						if current.Kind ~= kind then refusal = "kind-mismatch"; return nil end
						if current.Revision ~= expected then refusal = "conflict"; return nil end
					elseif expected ~= 0 then refusal = "conflict"; return nil end
					refusal = nil
					if info then return wire,info:GetUserIds(),info:GetMetadata() end
					return wire
				end)
			end)
			if not ok then return nil,"store-error" end
			if refusal then return nil,refusal end
			if receipt ~= wire then return nil,"unconfirmed-write" end
			return wire,nil
		end
		ApexNum.Save = table.freeze(S)
	end
	return {}
end
