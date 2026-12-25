--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Value = Types.Value
type Expression = Types.Expression
type ContextOptions = Types.ContextOptions
type Outcome = Types.Outcome
type Context = Types.Context

-- Component installer
return function(imports: {
	ApexNum: any
}): {}
	local ApexNum = imports.ApexNum
	local G,E,Q,D = ApexNum.Adaptive,ApexNum.Exact,ApexNum.Rational,ApexNum.Scientific
	local budget: (n: number?,default: number,cap: number) -> number
	budget = function(n: number?,default: number,cap: number): number
		if n==nil then return default end
		assert(type(n)=="number" and n==math.floor(n) and n>=1 and n<=cap,"invalid resource budget")
		return n
	end
	local function resultKernel(status: string,kind: string,value: any,reason: string?): Outcome
		return {Status=status,Kind=kind,Value=value,Reason=reason}
	end
	local result: typeof(resultKernel)
	result = resultKernel
	local function lift(x: any): Expression
		if G.isExpression(x) then return x end
		if type(x)=="table" then
			if ApexNum.BEAF.isRow(x) then return G.row(ApexNum.BEAF.toString(x)) end
			if x.__ApexNum then
				assert(ApexNum.validate(x,true) and ApexNum.isFinite(x) and not ApexNum.isApproximate(x) and #x.Layer==0 and #x.Rank==0,"unsupported layered operand")
				if ApexNum.isReciprocal(x) then
					local q = Q.new(x.Sign,E.fromBinary64(x.Mag))
					return G.literal(Q.toString(q))
				end
				x=x.Sign*x.Mag
			else x=Q.toString(x) end
		end
		if type(x)=="number" then x=E.fromBinary64(x) end
		return G.literal(x)
	end
	function ApexNum.context(options: ContextOptions?): Context
		local o: ContextOptions = options or {}
		local policy = o.Policy or "Adaptive"
		assert(policy=="Adaptive" or policy=="Exact" or policy=="Fast" or policy=="Balanced" or policy=="High","unknown policy")
		local digits = budget(o.MaxDigits,10000,10000)
		local bytes = budget(o.MaxBytes,1048576,1048576)
		local nodes = budget(o.MaxNodes,65536,131072)
		local depth = budget(o.MaxDepth,16384,131072)
		local work = budget(o.MaxWork,16384,16384)
		local places = if o.Places==0 then 0 else budget(o.Places,if policy=="High" then 80 else 34,9999)
		local mode = o.Rounding or "halfEven"
		assert(mode=="towardZero" or mode=="halfUp" or mode=="halfEven" or mode=="floor" or mode=="ceil","unknown rounding")
		local function withinDigits(text: string): boolean
			if digits>=10000 or #text<=digits then return true end
			local count = 0
			for i=1,#text do
				local c = string.byte(text,i)
				if c>=48 and c<=57 then count+=1 end
				if count>digits then return false end
			end
			return true
		end
		local function checked(x: any): any
			if type(x)=="string" then
				assert(#x<=bytes,"byte limit")
				assert(withinDigits(x),"digit limit")
			elseif type(x)=="number" then
				assert(math.abs(x)<math.huge,"nonfinite")
				if x~=math.floor(x) or math.abs(x)>9007199254740991 then return checked(E.fromBinary64(x)) end
				if digits<16 then assert(math.abs(x)<10^digits,"digit limit") end
			elseif type(x)=="table" then
				local node = lift(x)
				assert(node.Depth<=depth,"depth limit")
				if node.Op=="decimal" then
					if node.Text=="0" then return checked("0") end
					return checked((string.gsub(node.Text,"e0$","")))
				end
				if node.Op=="int" or node.Op=="ratio" then return checked(node.Text) end
				if node.Text~="" and node.Op~="calc" then checked(node.Text) end
				return node
			else error("invalid operand") end
			return x
		end
		local function finish(v: string,kind: string): Outcome
			if kind=="rational" and (policy=="Balanced" or policy=="High") then
				local text,exact = Q.toDecimal(v,places,mode)
				checked(text)
				return result(if exact then "exact" else "rounded","decimal",text,nil)
			end
			checked(v)
			return result("exact",kind,v,nil)
		end
		local function evaluate(node: Expression): (string?,string?)
			if not G.isExpression(node) then return nil,"invalid expression" end
			if node.Depth>depth then return nil,"depth-budget" end
			local v,why = G.evaluate(node,work)
			if v and (#v>bytes or not withinDigits(v)) then return nil,"output-budget" end
			return v,why
		end
		local function calculate(op: string,a: any,b: any): Outcome
			if op~="add" and op~="sub" and op~="mul" and op~="div" and op~="cmp" then return result("unsupported","none",nil,"operation") end
			if type(a)=="number" and type(b)=="number" and math.abs(a)<math.huge and math.abs(b)<math.huge then
				if digits<16 then checked(a); checked(b) end
				if op=="div" and b==0 then return result("undefined","none",nil,"division by zero") end
				if op=="cmp" then return result("exact","integer",math.sign(a-b),nil) end
				local additive = op=="add" or op=="sub"
				local z = if op=="add" then a+b elseif op=="sub" then a-b elseif op=="mul" then a*b else a/b
				if digits>=16 and math.abs(z)<=9007199254740991 and math.abs(a)<=9007199254740991 and math.abs(b)<=9007199254740991 and a==math.floor(a) and b==math.floor(b) and (op~="div" or math.fmod(a,b)==0) then
					return result("exact","integer",if z==0 then 0 else z,nil)
				end
				if digits>=16 and policy=="Fast" and math.abs(z)<math.huge and (z~=0 or additive or a==0 or b==0) then return result("approximate","binary64",z,nil) end
			end
			a,b=checked(a),checked(b)
			if type(a)~="table" and type(b)~="table" then
				if op=="cmp" then
					local x,y = tostring(a),tostring(b)
					if not string.find(x,"/",1,true) and not string.find(y,"/",1,true) then return result("exact","integer",D.cmp(x,y),nil) end
					return result("exact","integer",Q.cmp(a,b),nil)
				end
				local res = G.calculate(op,a,b)
				if res.Status=="exact" then
					return finish(res.Text,res.Kind)
				end
				if res.Status=="undefined" then return result("undefined","none",nil,"division by zero") end
				if op~="div" and not string.find(tostring(a),"/",1,true) and not string.find(tostring(b),"/",1,true) then
					local ok,s = pcall(D[op],tostring(a),tostring(b))
					if ok then return finish(s,"scientific") end
				end
			end
			local left,right = lift(a),lift(b)
			if op=="cmp" then
				if left.Op=="run" or left.Op=="join" or right.Op=="run" or right.Op=="join" then return result("unsupported","none",nil,"sequence") end
				local x,lwhy = evaluate(left)
				local y,rwhy = evaluate(right)
				if lwhy=="undefined" or rwhy=="undefined" then return result("undefined","none",nil,"undefined operand") end
				if x and y then return result("exact","integer",Q.cmp(x,y),nil) end
				if left.Op~="calc" and (left==right or (left.Op==right.Op and left.Text==right.Text and not left.Left and not right.Left)) then return result("exact","integer",0,nil) end
				return result("indeterminate","none",nil,"unproven")
			end
			local node,why = G.combine(op,left,right)
			if not node then return result("unsupported","none",nil,why) end
			assert(node.Depth<=depth,"depth limit")
			local v,reason = evaluate(node)
			if v then return finish(v,if string.find(v,"/",1,true) then "rational" elseif string.find(v,".",1,true) then "decimal" else "integer") end
			if reason=="output-budget" then return result("resource","none",nil,reason) end
			if reason=="undefined" or (op=="div" and right.Op=="decimal" and right.Text=="0") then return result("undefined","none",nil,"division by zero") end
			return result("symbolic","graph",node,reason)
		end
		local safe: (op: string,a: any,b: any) -> Outcome
		safe = function(op: string,a: any,b: any): Outcome
			local ok,r = pcall(calculate,op,a,b)
			if ok then return r end
			local msg = tostring(r)
			local code = if string.find(msg,"limit",1,true) or string.find(msg,"budget",1,true) then "resource" elseif string.find(msg,"unsupported",1,true) then "unsupported" else "invalid"
			return result(code,"none",nil,msg)
		end
		local function decode(text: string): (Expression?,string?)
			if type(text)~="string" or #text>bytes then return nil,"byte-budget" end
			return G.decode(text,nodes,depth)
		end
		return table.freeze({calculate=safe,evaluate=evaluate,decode=decode}) :: Context
	end
	return {}
end
