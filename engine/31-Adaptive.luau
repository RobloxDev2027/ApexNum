--!strict
--!optimize 2
--!native

local Types = require("./Types")
type Coord = Types.Coord
type Value = Types.Value
type Ordinal = Types.Ordinal
type AdaptiveResult = Types.AdaptiveResult
type Expression = Types.Expression
type DecimalInput = Types.DecimalInput

-- Component installer
return function(imports: {
	ApexNum: any,
	R: any,
	k_smallTower: (number,number)->number?
}): {}
	local ApexNum = imports.ApexNum
	local R = imports.R
	local __k_smallTower = imports.k_smallTower
	local smallTower = __k_smallTower

	do
		local function adaptiveEngine(A: any)
			local E,Q,B = A.Exact,A.Rational,A.BEAF
			local G = {}
			-- Decimal ties go away from zero. Keep meaningful trailing zeroes.
			function G.significant(value: number|string|Value,digits: number): (string?,string?)
				if not (digits >= 1 and digits <= 15 and digits == math.floor(digits)) then return nil,"precision" end
				local text: string
				if type(value) == "string" then
					if #value > 10032 then return nil,"byte-budget" end
					local body,exp = string.match(value,"^([+-]?[%d.]+)[Ee]([+-]?%d+)$")
					if not body then body,exp = value,"0" end
					if not string.match(assert(body),"^[+-]?[%d.]+$") or string.find(assert(body),"%.%d*%.") then return nil,"invalid-decimal" end
					local sign,whole,frac = string.match(assert(body),"^([+-]?)(%d*)%.?(%d*)$")
					if not sign or not whole or not frac or #whole+#frac == 0 then return nil,"invalid-decimal" end
					local all = whole..frac
					local start = string.find(all,"[1-9]")
					if not start then return "0",nil end
					local power = tonumber(exp)
					if not power or math.abs(power) > 9007199254720000 then return nil,"exponent-budget" end
					power += #whole-start
					local coeff = string.sub(all,start,start+digits-1)
					if (string.byte(all,start+digits) or 0) >= 53 then coeff = E.add(coeff,"1") end
					if #coeff > digits then coeff = "1"; power += 1 end
					coeff ..= string.rep("0",digits-#coeff)
					return (if sign == "-" then "-" else "")..string.sub(coeff,1,1)..(if digits > 1 then "."..string.sub(coeff,2) else "").."e"..tostring(power),nil
				end
				if type(value) == "number" then return G.significant(tostring(value),digits) end
				text = A.formatScientific(value,digits)
				if text == "0" then return text,nil end
				local mantissa,e = string.match(text,"^(%-?%d%.?%d*)e([+-]?%d+)$")
				if not mantissa or not e then return nil,"unsupported-notation" end
				local count = #string.gsub(mantissa,"%D","")
				if count < digits then mantissa ..= (if count == 1 then "." else "")..string.rep("0",digits-count) end
				return mantissa.."e"..e,nil
			end
			local registry: {[Expression]: boolean} = setmetatable({}, {__mode="ks"}) :: any
			local function nodeKernel(op: string, text: string, a: Expression?, b: Expression?, c: Expression?): Expression
				local depth = 1+math.max(if a then a.Depth else 0,if b then b.Depth else 0,if c then c.Depth else 0)
				local x: Expression
				if not a then x = {Op=op,Text=text,Depth=depth} :: Expression
				else x = {Op=op,Text=text,Left=a,Right=b,Third=c,Depth=depth} :: Expression end
				registry[x] = true
				return table.freeze(x) :: Expression
			end
			local node: typeof(nodeKernel)
			node = nodeKernel
			local valid: (x: Expression) -> boolean
			valid = function(x: Expression): boolean return registry[x] == true end
			local scalar: (x: Expression) -> boolean
			scalar = function(x: Expression): boolean return valid(x) and x.Op ~= "run" and x.Op ~= "join" and x.Op ~= "calc" and x.Op ~= "decimal" and x.Op ~= "ratio" end
			local numeric: (x: Expression) -> boolean
			numeric = function(x: Expression): boolean return valid(x) and x.Op ~= "run" and x.Op ~= "join" end
			local symbols: {[string]: string} = {add="+",sub="-",mul="*",div="/"}
			function G.combine(op: string,a: Expression,b: Expression): (Expression?,string?)
				if not symbols[op] then return nil,"operation" end
				if not numeric(a) or not numeric(b) then return nil,"expected-scalars" end
				return node("calc",op,a,b,nil),nil
			end
			local sequence: (x: Expression) -> boolean
			sequence = function(x: Expression): boolean return valid(x) and (x.Op == "run" or x.Op == "join") end
			local function integerKernel(s: string): Expression
				assert(type(s) == "string" and #s <= 10000 and string.match(s,"^[1-9]%d*$"),"expected canonical positive integer")
				return node("int",s,nil,nil,nil)
			end
			local integer: typeof(integerKernel)
			integer = integerKernel
						-- f_0(n)=n+1, f_(a+1)(n)=f_a iterated n times from n.
			-- A limit uses (omega*(k+1))[n]=omega*k+n. Positive arguments only.
			function G.fgh(index: Ordinal,n: DecimalInput): Expression
				local digits = E.new(n)
				assert(string.match(digits,"^[1-9]%d*$"),"positive argument required")
				return node("fgh",A.Ordinal.encode(index).."@"..digits,nil,nil,nil)
			end
			local function parseFGH(text: string): (Ordinal,string)
				local index,n = string.match(text,"^([^@]+)@(%d+)$")
				return A.Ordinal.decode(assert(index)),assert(n)
			end
			local function hierarchy(text: string): (string?,string?)
				local index,n = parseFGH(text)
				if n=="1" then return "2",nil end
				for _=1,32 do
					if not A.Ordinal.isLimit(index) then break end
					index=A.Ordinal.fundamental(index,n)
				end
				if string.byte(A.Ordinal.encode(index),1)~=119 then return nil,"symbolic" end
				if index.Omega~="0" then return nil,"symbolic" end
				local k = index.Finite
				if k=="0" then return E.add(n,1),nil end
				if k=="1" then return E.add(n,n),nil end
				if k=="2" and #n<=5 and assert(tonumber(n))<=33219 then return E.mul(n,E.pow(2,assert(tonumber(n)))),nil end
				if k=="3" and n=="2" then return "2048",nil end
				return nil,"symbolic"
			end
			function G.literal(s: string): Expression
				assert(type(s)=="string","expected literal")
				if string.find(s,"/",1,true) then
					local q = Q.new(s)
					if q.Denominator~="1" then return node("ratio",Q.toString(q),nil,nil,nil) end
					s = q.Numerator
				end
				if #s<=32 and string.match(s,"^[1-9]%d*$") then return integer(s) end
				local value = A.Scientific.new(s)
				local exponent = string.match(value,"e(%d+)$")
				if exponent and (#exponent>4 or assert(tonumber(exponent))>=32) then return node("decimal",value,nil,nil,nil) end
				local ok,plain = pcall(E.new,value)
				if ok and string.match(plain,"^[1-9]%d*$") then return integer(plain) end
				return node("decimal",value,nil,nil,nil)
			end
			-- Preserve canonical wires by making simplification explicit.
			function G.simplify(x: Expression): Expression
				assert(numeric(x),"expected scalar")
				local a,b = x.Left,x.Right
				if a and b and x.Op=="calc" then
					if b.Op=="int" and b.Text=="1" and (x.Text=="mul" or x.Text=="div") then return a end
					if b.Op=="decimal" and b.Text=="0" and (x.Text=="add" or x.Text=="sub") then return a end
					if a==b and scalar(a) and x.Text=="sub" then return G.literal("0") end
					if a==b and scalar(a) and x.Text=="div" then return integer("1") end
				end
				local value = G.evaluate(x)
				return if value then G.literal(value) else x
			end

			function G.isExpression(x: any): boolean return registry[x] == true end
			function G.integer(s: string): Expression return integer(s) end
			function G.arrow(a: Expression,r: Expression,h: Expression): Expression
				assert(scalar(a) and scalar(r) and scalar(h),"expected positive scalar")
				if a.Text == "1" or h.Text == "1" then return a end
				if a.Text == "2" and h.Text == "2" then return integer("4") end
				return node("arrow","",a,r,h)
			end
			function G.row(s: string): Expression
				local row = assert(R.graphRow(s),"invalid row or wire budget")
				local text = B.toString(row)
				assert(#text <= 1048576,"row byte budget")
				return node("row",text,nil,nil,nil)
			end
			function G.run(limb: Expression,count: Expression): Expression
				assert(scalar(limb) and scalar(count),"expected positive scalar")
				return node("run","",limb,count,nil)
			end
			local function plus(a: Expression,b: Expression): Expression
				if a.Op == "int" and b.Op == "int" and math.max(#a.Text,#b.Text) < 10000 then return integer(E.add(a.Text,b.Text)) end
				return node("sum","",a,b,nil)
			end
			function G.length(x: Expression): Expression
				assert(sequence(x),"expected sequence")
				return (if x.Op == "run" then x.Right else x.Third) :: Expression
			end
			function G.join(a: Expression,b: Expression): Expression
				local n = plus(G.length(a),G.length(b))
				return node("join","",a,b,n)
			end
			-- Numeric evaluation is separate from wire construction. Never rewrite a saved graph.
			local function arrowDigits(a: string,r: string,h: string): (string?,string?)
				if a == "1" or h == "1" then return a,nil end
				if a == "2" and h == "2" then return "4",nil end
				-- Use the same certified small tower kernel as BEAF, without constructing a row.
				if r == "2" and #a <= 2 and #h == 1 then
					local small = smallTower(tonumber(a) :: number,tonumber(h) :: number)
					if small then return tostring(small),nil end
				end
				if r == "1" then
					if #h > 5 then return nil,"exact-limit" end
					local exponent = assert(tonumber(h))
					if exponent > 33219 or (#a-1)*exponent >= E.MAX_DIGITS then return nil,"exact-limit" end
					local ok,result = pcall(E.pow,a,exponent)
					if ok then return result,nil end
					return nil,"exact-limit"
				end
				if #a > 16 or #r > 16 or #h > 16 then return nil,"exact-limit" end
				local row = R.graphRow("{"..a..","..h..","..r.."}")
				if not row then return nil,"row-budget" end
				return B.evaluateExact(row)
			end
			type Evaluation = {Limit:number,Memo: {[Expression]: string}, Visits: number, Digits: number, Powers: number}
			local context: (work: number?) -> Evaluation
			context = function(work: number?): Evaluation
				return {Limit=work or 16384,Memo={},Visits=0,Digits=0,Powers=0}
			end
			local function resolve(root: Expression,ctx: Evaluation): (string?,string?)
				if root.Op == "int" then return root.Text,nil end
				local memo = ctx.Memo
				if memo[root] then return memo[root],nil end
				local stack: {Expression} = {root}
				while #stack > 0 do
					ctx.Visits += 1
					if ctx.Visits > ctx.Limit then return nil,"work-budget" end
					local x = stack[#stack]
					local a,b,c = x.Left,x.Right,x.Third
					if x.Op=="calc" and x.Text=="div" and b and not memo[b] then table.insert(stack,b)
					elseif x.Op=="calc" and x.Text=="div" and b and memo[b]=="0" then return nil,"undefined"
					elseif a and not memo[a] then table.insert(stack,a)
					elseif b and not memo[b] then table.insert(stack,b)
					elseif c and not memo[c] then table.insert(stack,c)
					else
						local result,reason = nil :: string?,nil :: string?
						if x.Op == "int" or x.Op == "ratio" then result = x.Text
						elseif x.Op == "decimal" then
							local ok,v = pcall(E.new,x.Text)
							if not ok then return nil,"exact-limit" end
							result = v
						elseif x.Op == "fgh" then
							if ctx.Powers>=128 then return nil,"work-budget" end
							ctx.Powers += 1
							local ok,v,why = pcall(hierarchy,x.Text)
							if not ok then return nil,"exact-limit" end
							result,reason = v,why
						elseif x.Op == "sum" and a and b then
							local ok,s = pcall(E.add,memo[a],memo[b])
							if ok then result = s else return nil,"exact-limit" end
						else
							ctx.Powers += 1
							if ctx.Powers > 128 then return nil,"work-budget" end
							if x.Op == "calc" and a and b then
								if #memo[a]+#memo[b] > 4096 then return nil,"work-budget" end
								local ok,q = pcall(Q[x.Text],memo[a],memo[b])
								if not ok then return nil,"exact-limit" end
								result = if q.Denominator == "1" then q.Numerator else Q.toString(q)
							elseif x.Op == "arrow" and a and b and c then
								result,reason = arrowDigits(memo[a],memo[b],memo[c])
							elseif x.Op == "row" then
								local row = R.graphRow(x.Text)
								if not row then return nil,"row-budget" end
								result,reason = B.evaluateExact(row)
							else return nil,"expected-scalar" end
						end
						if not result then return nil,reason or "symbolic" end
						ctx.Digits += #result
						if ctx.Digits > 262144 then return nil,"work-budget" end
						memo[x] = result
						stack[#stack] = nil
					end
				end
				return memo[root],nil
			end
			-- Hold only the most recent small, immutable, single-level arrow.
			local hotNode,hotDigits = nil :: Expression?,""
			function R.clearEvaluation() hotNode,hotDigits = nil,"" end
			function G.evaluate(x: Expression,work: number?): (string?,string?)
				if work~=nil then
					if type(work)~="number" or not (work>=1 and work<=16384 and work==math.floor(work)) then return nil,"invalid-budget" end
					if not numeric(x) then return nil,"expected-scalar" end
					return resolve(x,context(work))
				end
				if hotNode and x == hotNode then return hotDigits,nil end
				if not numeric(x) then return nil,"expected-scalar" end
				if x.Op == "int" then return x.Text,nil end
				local a,b,c = x.Left,x.Right,x.Third
				if x.Op == "arrow" and a and b and c and a.Op == "int" and b.Op == "int" and c.Op == "int" then
					local result,reason = arrowDigits(a.Text,b.Text,c.Text)
					if result and #result <= 128 and #a.Text+#b.Text+#c.Text <= 64 then hotNode,hotDigits = x,result end
					return result,reason
				end
				return resolve(x,context())
			end
			-- Lower to the canonical AP3 limb order only after proving each bound.
			function G.coordinate(root: Expression): (Coord?,string?)
				if not sequence(root) then return nil,"expected-sequence" end
				local limit = math.min(A.getCoordLimbLimit() or R.cap,R.cap)
				local n = G.length(root)
				local ctx: Evaluation? = nil
				if n.Op ~= "int" then ctx = context() end
				local length = if ctx then resolve(n,ctx) else n.Text
				if not length or #length > 16 or assert(tonumber(length)) > limit then return nil,"length-budget" end
				-- A chain of identical self-joins over one run has a single physical run.
				local leaf = root
				while leaf.Op == "join" and leaf.Left == leaf.Right do leaf = leaf.Left :: Expression end
				if leaf.Op == "run" then
					local a = leaf.Left :: Expression
					local limb = if a.Op == "int" then a.Text else resolve(a,ctx or context())
					if not limb or #limb > 16 or assert(tonumber(limb)) > 9007199254740991 then return nil,"limb-budget" end
					local c = A.repeatedCoord(assert(tonumber(limb)),assert(tonumber(length)))
					if not c then return nil,"noncanonical" end
					return c,nil
				end
				local stack,runs,steps = {root},{} :: {number},0
				while #stack > 0 do
					steps += 1
					if steps > 2*R.maxRuns then return nil,"traversal-budget" end
					local x = assert(table.remove(stack))
					local a,b = x.Left :: Expression,x.Right :: Expression
					if x.Op == "join" then
						table.insert(stack,b)
						table.insert(stack,a)
					else
						if a.Op ~= "int" or b.Op ~= "int" then ctx = ctx or context() end
						local limb = if ctx then resolve(a,ctx) else a.Text
						local count = if ctx then resolve(b,ctx) else b.Text
						if not limb or #limb > 16 or assert(tonumber(limb)) > 9007199254740991 then return nil,"limb-budget" end
						if not count or #count > 16 or assert(tonumber(count)) > limit-(runs[#runs] or 0) then return nil,"length-budget" end
						R.push(runs,assert(tonumber(limb)),assert(tonumber(count)))
					end
				end
				local c = R.finish(runs)
				if not c then return nil,"noncanonical" end
				return c,nil
			end
			function G.at(x: Expression,i: string): (Expression?,string?)
				if not sequence(x) or type(i) ~= "string" or #i > 10000 or not string.match(i,"^[1-9]%d*$") then return nil,"invalid-index" end
				local ctx: Evaluation? = nil
				local steps = 0
				while true do
					steps += 1
					if steps > 131072 then return nil,"traversal-budget" end
					local n = G.length(if x.Op == "run" then x else x.Left :: Expression)
					if n.Op ~= "int" and i ~= "1" then ctx = ctx or context() end
					local bound = if ctx and i ~= "1" then resolve(n,ctx) else n.Text
					if not bound then return nil,"symbolic-bound" end
					if i == "1" or E.cmp(i,bound) <= 0 then
						if x.Op == "run" then return x.Left,nil end
						x = x.Left :: Expression
					else
						if x.Op == "run" then return nil,"out-of-bounds" end
						i = E.sub(i,bound)
						x = x.Right :: Expression
					end
				end
			end
			-- One-based interval, split at join boundaries without converting positions to doubles.
			type Interval = {Root: Expression, First: string, Count: string}
			local function slice(root: Expression,first: string,count: string): (Expression?,string?)
				local todo: {Interval} = {{Root=root,First=first,Count=count}}
				local parts: {Expression} = {}
				local ctx,charge,steps = context(),0,0
				while #todo > 0 do
					local job = assert(table.remove(todo))
					local x,i,n = job.Root,job.First,job.Count
					local a,b = x.Left :: Expression,x.Right :: Expression
					local left = if x.Op == "join" then a else x
					local bound,reason = resolve(G.length(left),ctx)
					if not bound then return nil,reason or "symbolic-bound" end
					steps += 1
					charge += #i+#n+#bound
					if steps > 131072 or charge > 4194304 then return nil,"traversal-budget" end
					if E.cmp(i,bound) > 0 then
						if x.Op == "run" then return nil,"out-of-bounds" end
						table.insert(todo,{Root=b,First=E.sub(i,bound),Count=n})
					else
						local available = if i == "1" then bound else E.sub(bound,E.sub(i,"1"))
						if E.cmp(n,available) > 0 then
							if x.Op == "run" then return nil,"out-of-bounds" end
							table.insert(todo,{Root=b,First="1",Count=E.sub(n,available)})
							n = available
						end
						if i == "1" and n == bound then table.insert(parts,left)
						elseif x.Op == "run" then table.insert(parts,G.run(a,integer(n)))
						else table.insert(todo,{Root=a,First=i,Count=n} :: Interval) end
					end
				end
				while #parts > 1 do
					local nextParts: {Expression} = {}
					for j=1,#parts,2 do
						table.insert(nextParts,if parts[j+1] then G.join(parts[j],parts[j+1]) else parts[j])
					end
					parts = nextParts
				end
				return parts[1],nil
			end
			function G.slice(x: Expression,first: string,count: string): (Expression?,string?)
				if not sequence(x) then return nil,"expected-sequence" end
				for _,s in {first,count} do
					if type(s) ~= "string" or #s > 10000 or not string.match(s,"^[1-9]%d*$") then return nil,"invalid-index" end
				end
				if type(first) ~= "string" or type(count) ~= "string" then return nil,"invalid-index" end
				local ok,result,reason = pcall(slice,x,first,count)
				if not ok then return nil,"exact-limit" end
				return result,reason
			end
			-- Iterative postorder. Structural keys include only already assigned child IDs.
			function G.encode(root: Expression): (string?,string?)
				if not valid(root) then return nil,"invalid-node" end
				local stack,ids,keys,out = {root},{} :: {[Expression]: number},{} :: {[string]: number},{if root.Op == "calc" then "AX2" else "AX1"}
				local bytes,work,cost = 3,0,0
				while #stack > 0 do
					work += 1
					if work > 1000000 then return nil,"work-budget" end
					local x = stack[#stack]
					local a,b,c = x.Left,x.Right,if x.Op == "arrow" then x.Third else nil
					if a and not ids[a] then table.insert(stack,a)
					elseif b and not ids[b] then table.insert(stack,b)
					elseif c and not ids[c] then table.insert(stack,c)
					else
						if x.Op=="fgh" or x.Op=="decimal" or x.Op=="ratio" then out[1]="AX3" end
						local key = x.Op..":"..x.Text..(if x.Op == "calc" then "," else "")
						if a and b then key ..= ids[a]..","..ids[b] end
						if c then key ..= ","..ids[c] end
						if not keys[key] then
							if x.Op == "join" and a and b then cost += #G.length(a).Text+#G.length(b).Text elseif x.Op == "sum" and a and b then cost += #a.Text+#b.Text end
							if cost > 4194304 then return nil,"work-budget" end
							bytes += #key+1
							if bytes > 1048576 then return nil,"byte-budget" end
							keys[key] = #out
							table.insert(out,key)
						end
						ids[x] = keys[key]
						stack[#stack] = nil
					end
				end
				return table.concat(out,";"),nil
			end
			local function decode(text: string,maxNodes: number?,maxDepth: number?): Expression
				local nodes: {Expression} = {}
				local pos,cost = 5,0
				while pos <= #text do
					assert(#nodes < (maxNodes or 131072),"node-budget")
					local stop = string.find(text,";",pos,true) or #text+1
					local field = string.sub(text,pos,stop-1)
					local sep = assert((string.find(field,":",1,true)))
					local op,s = string.sub(field,1,sep-1),string.sub(field,sep+1)
					local x: Expression
					if op == "int" then x = integer(s)
					elseif op=="decimal" or op=="ratio" then x=G.literal(s)
					elseif op=="fgh" then x=G.fgh(parseFGH(s))
					elseif op == "row" then x = G.row(s)
					elseif op == "calc" then
						assert(#s <= 24)
						local f,i,j = string.match(s,"^(%a+),(%d+),(%d+)$")
						x = assert(G.combine(assert(f),assert(nodes[assert(tonumber(i))]),assert(nodes[assert(tonumber(j))])))
					else
						assert(#s <= 24)
						local i,j,k = string.match(s,"^(%d+),(%d+),?(%d*)$")
						local a,b = assert(nodes[assert(tonumber(i))]),assert(nodes[assert(tonumber(j))])
						if op == "arrow" then x = G.arrow(a,b,assert(nodes[assert(tonumber(k))]))
						elseif op == "run" then x = G.run(a,b)
						elseif op == "join" or op == "sum" then
							local u: Expression = assert(a)
							local v: Expression = assert(b)
							if op == "join" then u,v = G.length(a),G.length(b) else assert(scalar(a) and scalar(b)) end
							cost += #assert(u).Text+#assert(v).Text
							assert(cost <= 4194304,"work-budget")
							x = if op == "join" then G.join(a,b) else plus(a,b)
						else error("invalid-op") end
					end
					assert(x.Depth <= (maxDepth or 131072),"depth-budget")
					table.insert(nodes,x)
					pos = stop+1
				end
				local root = assert(nodes[#nodes])
				assert(G.encode(root) == text)
				return root
			end
			function G.decode(text: string,maxNodes: number?,maxDepth: number?): (Expression?,string?)
				if type(text) ~= "string" or (string.sub(text,1,4) ~= "AX1;" and string.sub(text,1,4) ~= "AX2;" and string.sub(text,1,4) ~= "AX3;") then return nil,"invalid-wire" end
				if #text > 1048576 then return nil,"byte-budget" end
				if maxNodes~=nil and (type(maxNodes)~="number" or maxNodes<1 or maxNodes>131072 or maxNodes~=math.floor(maxNodes)) then return nil,"invalid-budget" end
				if maxDepth~=nil and (type(maxDepth)~="number" or maxDepth<1 or maxDepth>131072 or maxDepth~=math.floor(maxDepth)) then return nil,"invalid-budget" end
				local ok,x = pcall(decode,text,maxNodes,maxDepth)
				if not ok then return nil,string.match(tostring(x),"(%a+%-budget)") or "invalid-or-unsupported" end
				return x,nil
			end
			-- Compare structure without expanding shared subtrees or relying on wire budgets.
			function R.graphEqual(x: Expression,y: Expression): boolean?
				if x == y then return true end
				local pending: {Expression} = {x,y}
				local visited: {[Expression]: {[Expression]: boolean}} = {}
				local visits = 0
				while #pending > 0 do
					visits += 1
					if visits > 524288 then return nil end
					local b = assert(table.remove(pending))
					local a = assert(table.remove(pending))
					if a == b then continue end
					if a.Op ~= b.Op or a.Text ~= b.Text or a.Depth ~= b.Depth then return false end
					if not a.Left then continue end
					local pairsForA = visited[a]
					if not pairsForA then pairsForA = {}; visited[a] = pairsForA end
					if pairsForA[b] then continue end
					pairsForA[b] = true
					table.insert(pending,a.Left)
					table.insert(pending,assert(b.Left))
					table.insert(pending,assert(a.Right))
					table.insert(pending,assert(b.Right))
					if a.Op == "arrow" then
						table.insert(pending,assert(a.Third))
						table.insert(pending,assert(b.Third))
					end
				end
				return true
			end
			-- Finite sums, differences and products need no expansion. A divisor must
			-- also be nonzero. Composite divisors share one bounded evaluation.
			function R.provenFinite(root: Expression): boolean
				if not numeric(root) then return false end
				if root.Op~="calc" then return true end
				local seen: {[Expression]:boolean} = {}
				local pending: {Expression} = {root}
				local ctx = context()
				local visits = 0
				while #pending>0 do
					local x = assert(table.remove(pending))
					if seen[x] or x.Op~="calc" then continue end
					seen[x]=true
					visits+=1
					if visits>16384 then return false end
					local a,b = assert(x.Left),assert(x.Right)
					if x.Text=="div" then
						if b.Op=="decimal" and b.Text=="0" then return false end
						if b.Op=="calc" then
							local n = resolve(b,ctx)
							if not n or n=="0" then return false end
						end
					end
					table.insert(pending,a)
					table.insert(pending,b)
				end
				return true
			end
			function G.compare(a: Expression,b: Expression): (number?,string?)
				if not numeric(a) or not numeric(b) then return nil,"expected-scalars" end
				if (a.Op=="decimal" or a.Op=="int") and (b.Op=="decimal" or b.Op=="int") and (a.Op=="decimal" or b.Op=="decimal") then
					return A.Scientific.cmp(a.Text,b.Text),nil
				end
				if a.Op=="calc" and b.Op=="calc" and (a==b or R.graphEqual(a,b)) and R.provenFinite(a) then return 0,nil end
				if a.Op == "calc" or b.Op == "calc" or a.Op=="ratio" or b.Op=="ratio" or a.Op=="decimal" or b.Op=="decimal" then
					local x,rx = G.evaluate(a)
					local y,ry = G.evaluate(b)
					if not x or not y then return nil,rx or ry or "indeterminate" end
					local ok,n = pcall(Q.cmp,x,y)
					if ok then return n,nil end
					return nil,"exact-limit"
				end
				if a == b then return 0,nil end
				if a.Op=="row" and b.Op=="row" then return B.compare(R.graphRow(a.Text),R.graphRow(b.Text)) end
				if a.Op == "int" and b.Op == "int" then
					if #a.Text ~= #b.Text then return if #a.Text < #b.Text then -1 else 1,nil end
					return if a.Text == b.Text then 0 elseif a.Text < b.Text then -1 else 1,nil
				end
				-- Positive integer arrows increase strictly in rank at fixed base and height,
				-- except for 1 and (2,2), already folded by G.arrow.
				if a.Op=="arrow" and b.Op=="arrow" then
					local u,v,r,s,h,k = a.Left :: Expression,b.Left :: Expression,a.Right :: Expression,b.Right :: Expression,a.Third :: Expression,b.Third :: Expression
					if u.Op=="int" and v.Op=="int" and r.Op=="int" and s.Op=="int" and h.Op=="int" and k.Op=="int" then
						local i,j,l = E.cmp(u.Text,v.Text),E.cmp(r.Text,s.Text),E.cmp(h.Text,k.Text)
						if i>=0 and j>=0 and l>=0 then return math.sign(i+j+l),nil end
						if i<=0 and j<=0 and l<=0 then return math.sign(i+j+l),nil end
					end
				end
				local x,y = G.evaluate(a),G.evaluate(b)
				if x and y then return E.cmp(x,y),nil end
				if R.graphEqual(a,b) then return 0,nil end
				return nil,"indeterminate"
			end
			function G.format(x: Expression,width: number?): string
				assert(valid(x),"invalid expression")
				local w = math.clamp(math.floor(width or 40),8,4096)
				local function draw(v: Expression,d: number): string
					if d >= 6 then return "..." end
					if v.Op=="fgh" then return "F["..string.gsub(v.Text,"@","](",1)..")" end
					if v.Op ~= "calc" and v.Text ~= "" then return string.sub(v.Text,1,w+1) end
					local a,b = draw(v.Left :: Expression,d+1),draw(v.Right :: Expression,d+1)
					if v.Op == "calc" then return "("..a.." "..symbols[v.Text].." "..b..")" end
					if v.Op == "arrow" then return a.." up("..b..") "..draw(v.Third :: Expression,d+1) end
					if v.Op == "run" then return "["..a.." x "..b.."]" end
					return "("..a..(if v.Op == "join" then " | " else " + ")..b..")"
				end
				local label = draw(x,0)
				return if #label <= w then label else string.sub(label,1,w-3).."..."
			end
			local function calculate(op: string,a: any,b: any): AdaptiveResult
				if type(a) == "number" and type(b) == "number" and math.abs(a) <= 9007199254740991 and math.abs(b) <= 9007199254740991 and a == math.floor(a) and b == math.floor(b) then
					local n = if op == "add" then a+b elseif op == "sub" then a-b elseif op == "mul" then a*b else math.huge
					if math.abs(n) <= 9007199254740991 then return {Status="exact",Kind="integer",Text=if n == 0 then "0" else tostring(n)} end
				end
				if op == "div" or (type(a) == "string" and string.find(a,"/",1,true)) or (type(b) == "string" and string.find(b,"/",1,true)) then
					local q = Q[op](a,b)
					if q.Denominator == "1" then return {Status="exact",Kind="integer",Text=q.Numerator} end
					return {Status="exact",Kind="rational",Text=Q.toString(q)}
				end
				local s = E[op](a,b)
				return {Status="exact",Kind=if string.find(s,".",1,true) then "decimal" else "integer",Text=s}
			end
			function G.calculate(op: string,a: number|string,b: number|string): AdaptiveResult
				if op ~= "add" and op ~= "sub" and op ~= "mul" and op ~= "div" then return {Status="unsupported",Kind="none",Reason="operation"} end
				local ok,x = pcall(calculate,op,a,b)
				if ok then return x end
				local msg = tostring(x)
				local status = if string.find(msg,"division by zero",1,true) then "undefined" elseif string.find(msg,"limit",1,true) or string.find(msg,"input length",1,true) then "resource" else "invalid"
				return {Status=status,Kind="none",Reason=msg}
			end
			-- Audit the actual binary operands, independent of their shortest printed forms.
			function G.precision(op: string,a: number,b: number): (number?,string)
				if not symbols[op] then return nil,"unsupported" end
				if not (math.abs(a) < math.huge and math.abs(b) < math.huge) then return nil,"invalid" end
				if op == "div" and b == 0 then return nil,"undefined" end
				local n = if op == "add" then a+b elseif op == "sub" then a-b elseif op == "mul" then a*b else a/b
				if math.abs(n) == math.huge then return nil,"overflow" end
				if n == 0 and a ~= 0 and (op == "div" or (op == "mul" and b ~= 0)) then return n,"underflow" end
				if op ~= "div" and math.max(math.abs(a),math.abs(b),math.abs(n)) <= 9007199254740991 and a == math.floor(a) and b == math.floor(b) then return n,"exact" end
				local ok,equal = pcall(function()
					local q = Q[op](E.fromBinary64(a),E.fromBinary64(b))
					return Q.eq(q,E.fromBinary64(n))
				end)
				return n,if not ok then "resource" elseif equal then "exact" else "rounded"
			end
			return table.freeze(G)
		end
		ApexNum.Adaptive = adaptiveEngine(ApexNum)
	end
	return {}
end
