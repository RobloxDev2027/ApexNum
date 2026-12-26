--!strict
--!optimize 2
--!native

export type Coord = {number}
export type Value = {
	__ApexNum: true,
	__ApexToken: any,
	Sign: number,
	Mag: number,
	Flags: number,
	Layer: Coord,
	Rank: Coord,
	Count: Coord,
	Phase: number,
}
export type NestedHyper = {
	__ApexNestedHyper: true,
	__ApexNestedToken: any,
	Base: Value,
	Rank: Value,
	Height: any,
	Depth: number,
}
export type Input = number | string | Value
export type Row = {Length: number, Runs: number}
export type NestedInput = Input | NestedHyper | Row
export type Ordinal = {Omega:string,Finite:string}
export type FormatOptions = {
	SignificantDigits: number?,
	Rounding: string?,
	TrailingZeros: boolean?,
	Lowercase: boolean?,
	Style: string?,
	Notation: string?,
	Places: number?,
	Precision: number?,
	MaxChars: number?,
	Locale: string?,
	ShowPlus: boolean?,
}
export type FormatStyle = "beaf" | "depth" | "metric" | "alphabetic" | "extended" | "hybrid" | "words" | "hud" | "standard" | "compact" | "suffix" | "scientific" | "engineering" | "exponent" | "comma" | "layer" | "hyper" | "limb" | "raw" | "exact" | "unicode" | "compactExponent"
export type RowPacket = {Version:number,Score:number?,Payload:string}
export type RowChunks = {Version:number,Score:number?,Chunks:{string}}
export type LBPacket = {
	Version: number,
	Score: number,
	Payload: string,
}
export type LBChunkPacket = {
	Version: number,
	Score: number,
	Chunks: {string},
}
export type AdaptiveResult = {Status: string, Kind: string, Text: string?, Reason: string?}
export type Expression = {Op: string, Text: string, Left: Expression?, Right: Expression?, Third: Expression?, Depth: number}
export type OperatorTerm = {Rank: Expression, Count: Expression}
export type OperatorProgram = {Base: Expression, Seed: Expression, Terms: {OperatorTerm}}
export type OperatorStats = {PhysicalTerms: number, MaxExpressionDepth: number}
export type OperatorAPI = {
	create: (Expression,Expression,{OperatorTerm},number?)->(OperatorProgram?,string?),
	isProgram: (any)->boolean, stats: (OperatorProgram)->OperatorStats,
	evaluate: (OperatorProgram,number?)->(string?,string?), compare: (OperatorProgram,OperatorProgram)->(number?,string?),
	encode: (OperatorProgram)->(string?,string?), decode: (string)->(OperatorProgram?,string?), format: (OperatorProgram,number?)->string,
}
export type SaveRecord = {Kind: string, Text: string, Revision: number}
export type DecimalInput = number | string
export type Fraction = {Numerator:string,Denominator:string}
export type RationalInput = Fraction | DecimalInput
export type ContextOptions = {
	Policy: ("Adaptive"|"Balanced"|"High"|"Exact"|"Fast")?, Places:number?, Rounding:string?,
	MaxBytes:number?, MaxNodes:number?, MaxDepth:number?, MaxWork:number?, MaxDigits:number?,
}
export type Outcome = {Status:string,Kind:string,Value:(number|string|Expression)?,Reason:string?}
export type Operand = DecimalInput | Expression | Fraction | Row | Value
export type Context = {
	calculate: (string,Operand,Operand)->Outcome,
	evaluate: (Expression)->(string?,string?), decode: (string)->(Expression?,string?),
}
export type ExactAPI = {
		KARATSUBA_THRESHOLD: number,
		MAX_DIGITS: number,
		MAX_LIMB_PRODUCTS: number,
		VERSION: number,
		abs: (a: DecimalInput) -> string,
		add: (a: DecimalInput, b: DecimalInput) -> string,
		cmp: (a: DecimalInput, b: DecimalInput) -> number,
		div: (a: DecimalInput, b: DecimalInput, places: number?) -> (string, boolean),
		divRounded: (a: DecimalInput, b: DecimalInput, places: number?, mode: string?) -> (string, boolean),
		divmod: (a: DecimalInput, b: DecimalInput) -> (string, string),
		eq: (a: DecimalInput, b: DecimalInput) -> boolean,
		factorial: (n: number) -> string,
		fma: (a: DecimalInput,b: DecimalInput,c: DecimalInput) -> string,
		fromBinary64: (value: number) -> string,
		gcd: (a: DecimalInput, b: DecimalInput) -> string,
		lcm: (a: DecimalInput, b: DecimalInput) -> string,
		mod: (a: DecimalInput, b: DecimalInput) -> string,
		mul: (a: DecimalInput, b: DecimalInput) -> string,
		neg: (a: DecimalInput) -> string,
		new: (value: DecimalInput) -> string,
		pow: (a: DecimalInput, exponent: number) -> string,
		product: (values: {DecimalInput}) -> string,
		quantize: (value: DecimalInput, places: number, mode: string?) -> (string, boolean),
		rem: (a: DecimalInput, b: DecimalInput) -> string,
		sqrt: (a: DecimalInput, places: number?) -> (string, boolean),
		sub: (a: DecimalInput, b: DecimalInput) -> string,
		sum: (values: {DecimalInput}) -> string,
	}
export type RationalAPI = {
		VERSION: number,
		add: (a: RationalInput, b: RationalInput) -> Fraction,
		cmp: (a: RationalInput, b: RationalInput) -> number,
		div: (a: RationalInput, b: RationalInput) -> Fraction,
		eq: (a: RationalInput, b: RationalInput) -> boolean,
		mul: (a: RationalInput, b: RationalInput) -> Fraction,
		new: (n: DecimalInput, d: DecimalInput?) -> Fraction,
		sub: (a: RationalInput, b: RationalInput) -> Fraction,
		toDecimal: (a: RationalInput, places: number?, mode: string?) -> (string, boolean),
		toString: (a: RationalInput) -> string,
	}
export type CacheAPI = {
 enable:()->(),disable:()->(),clear:()->(),invalidate:()->(),trim:(number?)->(),
 configure:(number,number,boolean?)->(),getStats:()->{[string]:number|boolean},resetStats:()->()
}
export type ScientificAPI = {
		new: (string)->string, cmp: (string,string)->number, mul: (string,string)->string,
		add: (string,string)->string, sub: (string,string)->string, format: (string,FormatOptions?)->string,
	}
export type Precision = {Scientific:ScientificAPI,Exact:ExactAPI,Rational:RationalAPI,Cache:CacheAPI}
export type API = {
 encodeNested: (NestedHyper,()->())->string,
 decodeNested: (string,()->())->NestedHyper?,
 Cache: CacheAPI,
 precision: (number,number?)->Precision,
	fromTable: (any)->(Value?,string?),
	context: (ContextOptions?)->Context,
	Ordinal: {
		mul:(Ordinal,Ordinal)->Ordinal, pow:(Ordinal,number)->Ordinal, omegaPow:(Ordinal)->Ordinal,
		isSuccessor:(Ordinal)->boolean, isLimit:(Ordinal)->boolean,
		new: (DecimalInput,DecimalInput)->Ordinal, cmp: (Ordinal,Ordinal)->number, add: (Ordinal,Ordinal)->Ordinal,
		fundamental: (Ordinal,DecimalInput)->Ordinal, encode: (Ordinal)->string, decode: (string)->Ordinal,
	},
	Scientific: ScientificAPI,
	API_VERSION: number,
	Adaptive: {
		Operators: OperatorAPI,
		fgh: (Ordinal,DecimalInput)->Expression,
		literal: (string)->Expression,
		simplify: (Expression)->Expression,
		significant: (value: number|string|Value,digits: number) -> (string?,string?),
		combine: (op: string,a: Expression,b: Expression) -> (Expression?,string?),
		isExpression: (x: any) -> boolean,
		integer: (s: string) -> Expression,
		arrow: (a: Expression,r: Expression,h: Expression) -> Expression,
		row: (s: string) -> Expression,
		run: (limb: Expression,count: Expression) -> Expression,
		length: (x: Expression) -> Expression,
		join: (a: Expression,b: Expression) -> Expression,
		evaluate: (x: Expression) -> (string?,string?),
		coordinate: (root: Expression) -> (Coord?,string?),
		at: (x: Expression,i: string) -> (Expression?,string?),
		slice: (x: Expression,first: string,count: string) -> (Expression?,string?),
		encode: (root: Expression) -> (string?,string?),
		decode: (text: string) -> (Expression?,string?),
		compare: (a: Expression,b: Expression) -> (number?,string?),
		format: (x: Expression,width: number?) -> string,
		calculate: (op: string,a: number|string,b: number|string) -> AdaptiveResult,
		precision: (op: string,a: number,b: number) -> (number?,string),
	},
	BEAF: {setParseMemoEnabled: (boolean) -> boolean, isRow: (any) -> boolean, fromValue: (Input) -> Row?, resolve: (Row) -> (Value | Row), parse: (string) -> (Row?,string?), at: (Row,number) -> number?, term: (Row,number) -> string?, exactTerm: (Row,number) -> (string?,string?), compare: (Row,Row) -> (number?,string?), toString: (Row) -> string?, evaluateExact: (Row) -> (string?,string?), evaluate: (Row) -> (Value?,string?), evaluateApprox: (Row) -> (Value?,string?), format: (Row,number?) -> string?},
	Binary: {VERSION: number, packV1: (Input) -> (buffer?,string?), pack: (Input) -> (buffer?,string?), unpack: (buffer) -> (Value?,string?)},
	CONTINUOUS_HYPER_MODE: string,
	COORDINATES_COPY_ON_WRITE: boolean,
	COORDINATES_FROZEN: boolean,
	Compact: {
		BYTES: number,
		VERSION: number,
		add: (a: buffer, b: buffer) -> (buffer?, string?),
		cmp: (a: buffer, b: buffer) -> (number?, string?),
		div: (a: buffer, b: buffer) -> (buffer?, string?),
		isValid: (input: buffer) -> boolean,
		mul: (a: buffer, b: buffer) -> (buffer?, string?),
		new: (input: Input) -> (buffer?, string?),
		pack: (input: Input) -> (buffer?, string?),
		sub: (a: buffer, b: buffer) -> (buffer?, string?),
		unpack: (input: buffer) -> (Value?, string?),
	},
	DEFAULT_COORD_LIMB_LIMIT: number,
	DEFAULT_FORMAT: string,
	DEFAULT_MAX_FORMAT_CHARS: number,
	EXP_LIMIT: number,
	EXTENDED_MAX_GROUP: number,
	Exact: ExactAPI,
	FORMAT_VERSION: number,
	Fast: {
		TRUSTED_VALUES_ONLY: boolean,
		add: (a: Value,b: Value) -> Value,
		addNumber: (Value,number) -> Value,
		addNumberEq: (target: Value, n: number) -> Value,
		cmp: (Value,Value) -> number,
		div: (a: Value,b: Value) -> Value,
		divNumber: (Value,number) -> Value,
		divNumberEq: (target: Value, n: number) -> Value,
		eq: (x: Value,y: Value) -> boolean,
		format: (a: Value, places: number?, maxChars: number?) -> string,
		formatDefault: (a: Value) -> string,
		gt: (x: Value,y: Value) -> boolean,
		hex: (base: Value, height: Value) -> Value,
		ln: (a: Value) -> Value,
		log10: (a: Value) -> Value,
		lt: (x: Value,y: Value) -> boolean,
		mul: (a: Value,b: Value) -> Value,
		mulNumber: (Value,number) -> Value,
		mulNumberEq: (target: Value, n: number) -> Value,
		pent: (base: Value, height: Value) -> Value,
		pow: (a: Value, b: Value) -> Value,
		pow10: (a: Value) -> Value,
		powNumber: (a: Value, exponent: number) -> Value,
		powNumberEq: (target: Value, p: number) -> Value,
		sub: (a: Value,b: Value) -> Value,
		subNumber: (Value,number) -> Value,
		subNumberEq: (target: Value, n: number) -> Value,
		tetr: (base: Value, height: Value) -> Value,
	},
	HAS_COMPACT_BUFFERS: boolean,
	HIERARCHY_VERSION: number,
	LB_DATASTORE_VALUE_LIMIT: number,
	LB_DEFAULT_CHUNK_BYTES: number,
	LB_PAYLOAD_EXACT: boolean,
	LB_PAYLOAD_PREFIX: string,
	LB_SCORE_LIMIT: number,
	LB_SCORE_LOSSY: boolean,
	LB_VERSION: number,
	LIMB_DISPLAY_START: number,
	MATH_CORRECTNESS_VERSION: number,
	MATH_VERSION: number,
	MAX_COMPRESSED_LIMBS: number,
	MAX_CONTINUOUS_EXPLICIT_STEPS: number,
	MAX_CONTINUOUS_RANK: number,
	MAX_EXPLICIT_ITERATIONS: number,
	MAX_PARSE_COORD_LIMBS: number,
	MAX_REPEATED_E_DISPLAY: number,
	MAX_SAFE_INTEGER: number,
	NEGATIVE_INFINITY: Value,
	NaN: Value,
	ONE: Value,
	PERFORMANCE_VERSION: number,
	POSITIVE_INFINITY: Value,
	RELEASE_ID: string,
	REPRESENTATION: string,
	Rational: RationalAPI,
	STORAGE_VERSION: number,
	STRING_VERSION: number,
	SUFFIX_MAX_GROUP: number,
	Save: {
		restore: (SaveRecord)->(any,string?),
		pack: (kind: string,value: any,rev: number) -> (string?,string?),
		unpack: (wire: string) -> (SaveRecord?,string?),
		update: (store: any,key: string,kind: string,value: any,expected: number) -> (string?,string?),
	},
	TEN: Value,
	USES_BUFFERS: boolean,
	USES_METATABLES: boolean,
	USES_TABLE_VALUES: boolean,
	VALIDATION_VERSION: number,
	VERSION: string,
	Version: string,
	ZERO: Value,
	abs: (value: Input) -> Value,
	add: (a: Input,b: Input) -> Value,
	addInto: (target: Value, a: Input, b: Input) -> Value,
	addeq: (target: Value, value: Input) -> Value,
	arrow: ((Input,Input,number) -> Value) & ((Input,Input,(Value | Row | NestedHyper | string)) -> (Value | NestedHyper)),
	assertValid: (value: any, deep: boolean?) -> Value,
	batchAdd: (values: {Input}, amount: Input) -> {Value},
	batchAddInto: (out: {Value},values: {Input},rhs: Input) -> {Value},
	batchMul: (values: {Input}, multiplier: Input) -> {Value},
	batchMulInto: (out: {Value},values: {Input},rhs: Input) -> {Value},
	benchmark: (iterationsValue: number?) -> {[string]: number},
	benchmarkDetailed: (iterationsValue: number?, samplesValue: number?) -> {[string]: any},
	binomial: (nValue: Input,kValue: Input) -> Value,
	cbrt: (value: Input) -> Value,
	ceil: (value: Input) -> Value,
	clamp: (value: Input, minimum: Input, maximum: Input) -> Value,
	clearCaches: () -> (),
	clone: (value: Input) -> Value,
	cmp: (Input,Input) -> number,
	compileFormatter: (options: FormatOptions?) -> (NestedInput | Expression | OperatorProgram) -> string,
	complexity: (value: Input) -> string,
	continuousInfo: () -> {[string]: any},
	coordinateLimbs: (value: Input) -> (number, number, number),
	count: (value: Input) -> Value,
	cube: (value: Input) -> Value,
	debug: (value: any) -> string,
	depth: (value: Input) -> number,
	div: (a: Input,b: Input) -> Value,
	divInto: (target: Value, a: Input, b: Input) -> Value,
	diveq: (target: Value, value: Input) -> Value,
	divmod: (a: Input, b: Input) -> (Value, Value),
	encodeMax: (old: LBPacket?, candidate: Input, compact: boolean?) -> (LBPacket?,boolean,string?),
	eq: (a: Input,b: Input) -> boolean,
	estimatedBytes: (value: Input) -> number,
	exp: (value: Input) -> Value,
	exp2: (value: Input) -> Value,
	explain: (value: Input) -> string,
	expm1: (value: Input) -> Value,
	factorial: (value: Input) -> Value,
	floor: (value: Input) -> Value,
	format: (value: any, places: number?, style: FormatStyle?, maxChars: number?) -> string,
	formatBEAF: (value: any, width: number?, places: number?) -> string,
	formatComma: (v: any,p: number?,b: number?) -> string,
	formatDepth: (value: NestedInput, width: number?) -> string,
	formatEngineering: (v: any,p: number?,b: number?) -> string,
	formatExponent: (v: any,p: number?,b: number?) -> string,
	formatHUD: (value: NestedInput, places: number?, maxChars: number?) -> string,
	formatHyper: (v: any,p: number?,b: number?) -> string,
	formatLayer: (v: any,p: number?,b: number?) -> string,
	formatLimb: (v: any,b: number?) -> string,
	formatNested: (value: NestedInput, depth: number?, places: number?, maxChars: number?) -> string,
	formatScientific: (v: any,p: number?,b: number?) -> string,
	formatStandard: (v: any,p: number?,b: number?) -> string,
	formatSuffix: (v: any,p: number?,b: number?) -> string,
	formatWith: (value: NestedInput | Expression | OperatorProgram, options: FormatOptions?) -> string,
	fract: (value: Input) -> Value,
	freeze: (value: Input) -> Value,
	fromBuffer: (buffer) -> (Value?,string?),
	fromContinuousHierarchy: (rankLimbs: Coord, countLimbs: Coord, phase: number, layerLimbs: Coord?, magnitude: number?, sign: number?) -> Value,
	fromLayer: (layer: number, magnitude: number, sign: number?) -> Value,
	fromLayerValue: (layerValue: Input, magnitude: number?, sign: number?) -> Value,
	fromNumber: (number) -> Value,
	fromNumberInto: (target: Value, n: number) -> Value,
	fromRecursiveHierarchy: (rankLimbs: Coord, countLimbs: Coord, layerLimbs: Coord?, magnitude: number?, sign: number?) -> Value,
	fromRecursiveLayer: (limbs: Coord, magnitude: number?, sign: number?) -> Value,
	fromScientific: (number,number) -> Value,
	fromString: (value: string) -> Value | Row | NestedHyper | Expression | OperatorProgram,
	tryParse: (text: any,maxBytes: number?,preserveRow: boolean?) -> (any,string?),
	getSerializedSize: (value: any,wire: string?) -> (number?,string?),
	fromStringInto: (target: Value, text: string) -> Value,
	gamma: (value: Input) -> Value,
	gammaSign: (value: Input) -> number,
	gcd: (a: Input, b: Input) -> Value,
	geometricMean: (values: {Input}) -> Value,
	getBEAFThreshold: () -> number,
	getCacheStats: () -> {[string]: number | boolean},
	getCoordLimbLimit: () -> number?,
	getLimbCacheLimits: () -> {[string]: number},
	getReleaseInfo: () -> {[string]: any},
	getSuffix: (group: number) -> string?,
	gt: (a: Input,b: Input) -> boolean,
	gte: (a: Input,b: Input) -> boolean,
	harmonicMean: (values: {Input}) -> Value,
	hasHyper: (value: any) -> boolean,
	hex: ((Input,number) -> Value) & ((Input,(Value | Row | NestedHyper | string)) -> (Value | NestedHyper)),
	hyper: ((Input,Input,number) -> Value) & ((Input,Input,(Value | Row | NestedHyper | string)) -> (Value | NestedHyper)),
	hyperHeight: (value: Input) -> Value,
	hyperNested: (base: Input, rank: Input, height: NestedInput) -> any,
	hyperPhase: (value: Input) -> number,
	hypot: (a: Input, b: Input) -> Value,
	inspect: (value: any) -> {[string]: any},
	inverseLerp: (a: Input, b: Input, value: Input) -> Value,
	isApexNum: (value: any) -> boolean,
	isApproximate: (value: Input) -> boolean,
	isEven: (value: Input) -> boolean,
	isFinite: (value: any) -> boolean,
	isFrozen: (value: any) -> boolean,
	isInfinity: (value: NestedInput) -> boolean,
	isInfinite: (value:any) -> boolean,
	isValid: (value:any,deep:boolean?) -> boolean,
	isExact: (value:any) -> boolean,
	isInteger: (value: Input | Row) -> boolean,
	isNaN: (value: any) -> boolean,
	isNegative: (value: Input) -> boolean,
	isNestedHyper: (value: any) -> boolean,
	isOdd: (value: Input) -> boolean,
	isPositive: (value: Input | Row) -> boolean,
	isReciprocal: (value: Input) -> boolean,
	isSymbolic: (value: any) -> boolean,
	isZero: (value: Input | Row) -> boolean,
	iteratedExp: (value: Input, times: number, base: Input?) -> Value,
	iteratedLog: (value: Input, times: number, base: Input?) -> Value,
	layer: (value: Input) -> Value,
	layerAdd: (value: Input, amount: number) -> Value,
	layerDown: (value: Input, amount: number?) -> Value,
	layerShift: (value: Input, amount: number) -> Value,
	layerUp: (value: Input, amount: number?) -> Value,
	lbchunk: (payload: string, chunkBytes: number?) -> {string},
	lbcompare: ((Value|number,Value|number)->number) & ((Input|Row|Expression|OperatorProgram,Input|Row|Expression|OperatorProgram)->(number?,string?)),
	lbencodeRow: (Row|string,number?)->(number?,string,string?),
	lbdecodeRow: (number?,string,number?)->(Row?,string?,number?),
	lbdecode: ((number?,string)->(Value|Row)) & ((number,string,string)->(any,string?)),
	lbdecodeChunks: (score: number?, chunks: {string}) -> Value|Row,
	lbencode: ((Row|string)->(number?,string,string?)) & ((Value|number)->(number,string)) & ((any,string)->(number,string)),
	lbencodeChunks: (value: Input|Row, chunkBytes: number?, compact: boolean?) -> (number?, {string}),
	lbencodeCompact: ((Row|string)->(number?,string,string?)) & ((Value|number)->(number,string)),
	lbencodeMax: (oldScore: number?, oldPayload: string?, candidate: Input|Row, compact: boolean?) -> (number?,string?,boolean,string?),
	lbinfo: (value: Input|Row) -> {[string]: any},
	lbjoin: (chunks: {string}) -> string?,
	lbpack: ((Row|string,boolean?)->RowPacket) & ((Value|number,boolean?)->LBPacket),
	lbpackChunks: ((Row|string,number?,boolean?)->RowChunks) & ((Value|number,number?,boolean?)->LBChunkPacket),
	lbpayload: (value: Input|Row, score: number?) -> string,
	lbscore: (value: any) -> number?,
	lbtrydecodeBounded: (score: number?,payload: string,maxBytes: number?,kind: string?) -> (any,string?),
	lbtrydecode: (score: number?, payload: string) -> ((Value|Row)?,string?),
	lbunpack: (packet: LBPacket|RowPacket) -> Value|Row,
	lbunpackChunks: (packet: LBChunkPacket|RowChunks) -> Value|Row,
	lbvalidate: (score: number?, payload: string) -> (boolean, string?),
	lbvalidateScore: (score: number) -> boolean,
	lcm: (a: Input, b: Input) -> Value,
	lerp: (a: Input, b: Input, alpha: Input) -> Value,
	listFormats: () -> {string},
	ln: (value: Input) -> Value,
	log: (value: Input, base: Input) -> Value,
	log10: (value: Input) -> Value,
	log1p: (value: Input) -> Value,
	log2: (value: Input) -> Value,
	logGamma: (value: Input) -> Value,
	lt: (a: Input,b: Input) -> boolean,
	lte: (a: Input,b: Input) -> boolean,
	materializeCoord: (c: Coord, first: number, count: number) -> Coord?,
	max: (a: Input, b: Input) -> Value,
	maxeq: (target: Value, value: Input) -> Value,
	mean: (values: {Input}) -> Value,
	memoryEstimate: (value: Input) -> number,
	min: (a: Input, b: Input) -> Value,
	mineq: (target: Value, value: Input) -> Value,
	mod: (a: Input, b: Input) -> Value,
	modeq: (target: Value, value: Input) -> Value,
	mul: (a: Input,b: Input) -> Value,
	mulAdd: (a: Input,b: Input,c: Input) -> Value,
	mulAddInto: (out: Value,a: Input,b: Input,c: Input) -> Value,
	mulInto: (target: Value, a: Input, b: Input) -> Value,
	muleq: (target: Value, value: Input) -> Value,
	neg: (value: Input) -> Value,
	neq: (a: Input,b: Input) -> boolean,
	nestedDepth: (value: any) -> number,
	new: (value: Input?, exponent: number?) -> Value,
	nthRoot: (value: Input, degree: Input) -> Value,
	parity: (value: Input) -> number?,
	pent: ((Input,number) -> Value) & ((Input,(Value | Row | NestedHyper | string)) -> (Value | NestedHyper)),
	pentNested: (base: Input, height: NestedInput) -> any,
	performanceInfo: () -> {[string]: any},
	permutation: (nValue: Input,kValue: Input) -> Value,
	pow: (base: Input, exponent: Input) -> Value,
	pow10: (value: Input) -> Value,
	powInt: (base: Input, exponent: number) -> Value,
	poweq: (target: Value, value: Input) -> Value,
	product: (values: {Input}) -> Value,
	promote: (value: Input, magnitude: number?) -> Value,
	promoteMany: (value: Input, timesValue: number, magnitude: number?) -> Value,
	pruneCaches: () -> number,
	rangeInfo: () -> {[string]: any},
	rank: (value: Input) -> Value,
	recip: (value: Input) -> Value,
	rem: (a: Input, b: Input) -> Value,
	remeq: (target: Value, value: Input) -> Value,
	repeatedCoord: (limb: number, depth: number) -> Coord?,
	root: (value: Input, degree: Input) -> Value,
	round: (value: Input) -> Value,
	scientificParts: (value: Input) -> (number?, number?),
	selfCheck: () -> (boolean, string?),
	set: (target: Value, value: Input) -> Value,
	setBEAFThreshold: (height: number) -> boolean,
	setCoordLimbLimit: (limit: number?) -> boolean,
	setDefaultFormat: (style: FormatStyle) -> boolean,
	signum: (value: Input) -> number,
	sqrt: (value: Input) -> Value,
	square: (value: Input) -> Value,
	stats: (value: Input) -> {[string]: any},
	structuralEq: (a: NestedInput | Expression | OperatorProgram, b: NestedInput | Expression | OperatorProgram) -> boolean,
	sub: (a: Input,b: Input) -> Value,
	subInto: (target: Value, a: Input, b: Input) -> Value,
	subeq: (target: Value, value: Input) -> Value,
	suffixIndex: (suffix: string) -> number?,
	sum: (values: {Input}) -> Value,
	tetr: ((Input,number) -> Value) & ((Input,(Value | Row | NestedHyper | string)) -> (Value | NestedHyper)),
	theoreticalForm: (limbs: number?) -> string,
	toBuffer: (Input) -> (buffer?,string?),
	toLegacyString: (value: Input) -> string,
	toNumber: (value: Input) -> number,
	toScientific: (value: Input, places: number?) -> string,
	toString: (value: any) -> string,
	totalCoordinateLimbs: (value: Input) -> number,
	trunc: (value: Input) -> Value,
	updateMax: (store: any, key: string, candidate: Input, compact: boolean?) -> (LBPacket?,boolean,string?),
	validate: (value: any, deep: boolean?) -> (boolean, string?),
}


local ApexNum: any = {}
local tfreeze = table.freeze
local HUGE = math.huge
local abs = math.abs
local clamp = math.clamp
local floor = math.floor
local log10 = math.log10
local max = math.max
local min = math.min
local sbyte = string.byte
local sformat = string.format
local sgsub = string.gsub
local ssub = string.sub
local tconcat = table.concat
local tcreate = table.create
local tisfrozen = table.isfrozen
local tostring_ = tostring
local typeof_ = typeof
local band = bit32.band
local bor = bit32.bor
local sfind = string.find
local slower = string.lower
local tonumber_ = tonumber
local ceil = math.ceil

-- Config
local slot_CONTINUOUS_EPSILON: number
local slot_EXP_LIMIT: number
local slot_FLAG_APPROXIMATE: number
local slot_FLAG_RECIPROCAL: number
local slot_FLOAT_EPSILON: number
local slot_INV_LN10: number
local slot_LN10: number
local slot_LOG10_EXP_LIMIT: number
local slot_MAX_NATIVE_EXP: number
local slot_MAX_PARSE_COORD_LIMBS: number
local slot_MAX_SAFE_INTEGER: number
local slot_MIN_NORMAL: number
local slot_NESTED_HYPER_TOKEN: {}
local slot_VALID_FLAG_MASK: number
local slot_VALUE_MT: any
local slot_VALUE_TOKEN: {}
local slot_k_ADDITION_CUTOFF: number
local slot_k_DEFAULT_COORD_LIMB_LIMIT: number
local slot_k_LOG10_2: number
local slot_k_LOG10_MAX_SAFE_INTEGER: number
local slot_k_MAX_CONTINUOUS_EXPLICIT_STEPS: number
local slot_k_MAX_CONTINUOUS_RANK: number
local slot_k_MAX_EXPLICIT_ITERATIONS: number
local slot_k_SUFFIX_TO_GROUP: {[string]: number}
local slot_policy: {limit:number?}
do
	ApexNum.DEFAULT_MAX_FORMAT_CHARS = 9
	ApexNum.format = nil :: any

	ApexNum.VERSION = "5.7.0-rc.3"
	ApexNum.Version = ApexNum.VERSION
	ApexNum.API_VERSION = 19
	ApexNum.STORAGE_VERSION = 3
	ApexNum.MATH_VERSION = 13
	ApexNum.HIERARCHY_VERSION = 3
	ApexNum.STRING_VERSION = 8
	ApexNum.FORMAT_VERSION = 17
	ApexNum.LB_VERSION = 3
	ApexNum.REPRESENTATION = "layered-f64"
	ApexNum.RELEASE_ID = "20261225-570rc3"
	ApexNum.USES_TABLE_VALUES = true
	ApexNum.USES_METATABLES = true -- frozen coordinate and value metatables
	ApexNum.USES_BUFFERS = false -- standard AP3 values remain buffer-free
	ApexNum.HAS_COMPACT_BUFFERS = true
	ApexNum.COORDINATES_COPY_ON_WRITE = true
	ApexNum.COORDINATES_FROZEN = true
	ApexNum.PERFORMANCE_VERSION = 39
	ApexNum.MATH_CORRECTNESS_VERSION = 29
	ApexNum.VALIDATION_VERSION = 16

	local MIN_NORMAL = 2.2250738585072014e-308
	local MAX_SAFE_INTEGER = 9007199254740991
	local DEFAULT_COORD_LIMB_LIMIT = 1024
	local policy = {limit = DEFAULT_COORD_LIMB_LIMIT :: number?}
	local MAX_NATIVE_EXP = 308.25471555991675
	local EXP_LIMIT = 9e15
	local LOG10_EXP_LIMIT = math.log10(EXP_LIMIT)
	local ADDITION_CUTOFF = 16
	local FLOAT_EPSILON = 2.220446049250313e-16
	local MAX_PARSE_COORD_LIMBS = 1000000
	local MAX_EXPLICIT_ITERATIONS = 10000
	local MAX_CONTINUOUS_EXPLICIT_STEPS = 64
	local MAX_CONTINUOUS_RANK = 64
	local CONTINUOUS_EPSILON = 1e-12
	local LN10 = math.log(10)
	local INV_LN10 = 1 / LN10
	local LOG10_2 = math.log10(2)
	local LOG10_MAX_SAFE_INTEGER = math.log10(MAX_SAFE_INTEGER)

	ApexNum.MAX_SAFE_INTEGER = MAX_SAFE_INTEGER
	ApexNum.DEFAULT_COORD_LIMB_LIMIT = DEFAULT_COORD_LIMB_LIMIT
	ApexNum.EXP_LIMIT = EXP_LIMIT
	ApexNum.MAX_PARSE_COORD_LIMBS = MAX_PARSE_COORD_LIMBS
	ApexNum.MAX_EXPLICIT_ITERATIONS = MAX_EXPLICIT_ITERATIONS
	ApexNum.MAX_CONTINUOUS_EXPLICIT_STEPS = MAX_CONTINUOUS_EXPLICIT_STEPS
	ApexNum.MAX_CONTINUOUS_RANK = MAX_CONTINUOUS_RANK
	ApexNum.CONTINUOUS_HYPER_MODE = "recursive-anchor"

	local FLAG_RECIPROCAL = 0x01
	local FLAG_APPROXIMATE = 0x02
	local VALID_FLAG_MASK = bit32.bor(FLAG_RECIPROCAL, FLAG_APPROXIMATE)


	-- Forward-declared display suffix lookup so the fast human parser can use it.
	local SUFFIX_TO_GROUP: {[string]: number} = {}

	local VALUE_TOKEN = tfreeze({})
	local VALUE_MT = table.freeze({__index=table.freeze({__ApexNum=true})})

	local NESTED_HYPER_TOKEN = tfreeze({})

	-- Coordinate arrays are immutable/copy-on-write. Values can share them safely,
	slot_CONTINUOUS_EPSILON = CONTINUOUS_EPSILON
	slot_EXP_LIMIT = EXP_LIMIT
	slot_FLAG_APPROXIMATE = FLAG_APPROXIMATE
	slot_FLAG_RECIPROCAL = FLAG_RECIPROCAL
	slot_FLOAT_EPSILON = FLOAT_EPSILON
	slot_INV_LN10 = INV_LN10
	slot_LN10 = LN10
	slot_LOG10_EXP_LIMIT = LOG10_EXP_LIMIT
	slot_MAX_NATIVE_EXP = MAX_NATIVE_EXP
	slot_MAX_PARSE_COORD_LIMBS = MAX_PARSE_COORD_LIMBS
	slot_MAX_SAFE_INTEGER = MAX_SAFE_INTEGER
	slot_MIN_NORMAL = MIN_NORMAL
	slot_NESTED_HYPER_TOKEN = NESTED_HYPER_TOKEN
	slot_VALID_FLAG_MASK = VALID_FLAG_MASK
	slot_VALUE_MT = VALUE_MT
	slot_VALUE_TOKEN = VALUE_TOKEN
	slot_k_ADDITION_CUTOFF = ADDITION_CUTOFF
	slot_k_DEFAULT_COORD_LIMB_LIMIT = DEFAULT_COORD_LIMB_LIMIT
	slot_k_LOG10_2 = LOG10_2
	slot_k_LOG10_MAX_SAFE_INTEGER = LOG10_MAX_SAFE_INTEGER
	slot_k_MAX_CONTINUOUS_EXPLICIT_STEPS = MAX_CONTINUOUS_EXPLICIT_STEPS
	slot_k_MAX_CONTINUOUS_RANK = MAX_CONTINUOUS_RANK
	slot_k_MAX_EXPLICIT_ITERATIONS = MAX_EXPLICIT_ITERATIONS
	slot_k_SUFFIX_TO_GROUP = SUFFIX_TO_GROUP
	slot_policy = policy
end

-- Coordinates
local slot_COORD_1: Coord
local slot_COORD_2: Coord
local slot_EMPTY_COORD: Coord
local slot_R: any
local slot_coordCmp: (Coord,Coord)->number
local slot_coordEqual: (Coord,Coord)->boolean
local slot_coordFromNumber: (number)->Coord
local slot_coordIsZero: (Coord)->boolean
local slot_coordToNumber: (Coord)->number?
local slot_isInf: (x: number) -> boolean
local slot_isNan: (number)->boolean
local slot_k_SMALL_COORDS: {Coord}
local slot_k_collapseCoordPair: (number,number)->number?
local slot_k_compressionApproxFlag: (number,number)->number
local slot_k_coordAddOne: (Coord)->(Coord,boolean)
local slot_k_coordAddSmall: (Coord,number)->(Coord,boolean)
local slot_k_coordCanonicalizeOwned: (Coord,number)->Coord
local slot_k_coordDirect: (number)->Coord
local slot_k_coordPrepend: (number,Coord)->Coord
local slot_k_coordSanitize: (Coord)->Coord
local slot_k_coordSubOne: (Coord)->(Coord,boolean)
local slot_k_coordSubSmall: (Coord,number)->(Coord,boolean)
local slot_k_coordToText: (Coord,number?)->string
local slot_k_dynamicCoords: {number}
local slot_k_expMinusOne: (number)->number
local slot_limbCache: any
local slot_log1pStable: (number)->number
local slot_sanitizeFormatBudget: (number?)->number
local slot_sanitizeIntegerOption: (number?,number,number,number)->number
local slot_sanitizePlaces: (number?,number)->number
local slot_trim: (string)->string
do
	local FLAG_APPROXIMATE = slot_FLAG_APPROXIMATE
	local FLOAT_EPSILON = slot_FLOAT_EPSILON
	local LN10 = slot_LN10
	local LOG10_EXP_LIMIT = slot_LOG10_EXP_LIMIT
	local MAX_NATIVE_EXP = slot_MAX_NATIVE_EXP
	local MAX_PARSE_COORD_LIMBS = slot_MAX_PARSE_COORD_LIMBS
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local __k_LOG10_MAX_SAFE_INTEGER = slot_k_LOG10_MAX_SAFE_INTEGER
	local policy = slot_policy
	local LOG10_MAX_SAFE_INTEGER = __k_LOG10_MAX_SAFE_INTEGER
	-- making clones and sign-only transforms O(1) in coordinate limb count.
	local EMPTY_COORD: Coord = tfreeze({}) :: any
	local dynamicCoords: {number} = {}
	local SMALL_COORDS: {Coord} = tcreate(256) :: {Coord}
	for i = 1, 256 do
		SMALL_COORDS[i] = tfreeze({i}) :: any
	end

	local COORD_1 = SMALL_COORDS[1]
	local COORD_2 = SMALL_COORDS[2]

	local function isNan(x: number): boolean
		return x ~= x
	end

	local isInf: (x: number) -> boolean
	isInf = function(x: number): boolean
		return x == HUGE or x == -HUGE
	end

	local function trim(s: string): string
		local first = 1
		local last = #s
		while first <= last do
			local b = sbyte(s, first)
			if b > 32 then break end
			first += 1
		end
		while last >= first do
			local b = sbyte(s, last)
			if b > 32 then break end
			last -= 1
		end
		if first == 1 and last == #s then return s end
		if first > last then return "" end
		return ssub(s, first, last)
	end

	local function log1pStable(x: number): number
		local u = 1 + x
		if u == 1 then return x end
		if abs(x) > 0.5 then return math.log(u) end
		return math.log(u) - ((u - 1) - x) / u
	end

	local function expMinusOne(x: number): number
		if abs(x) < 0.001 then
			return x * (1 + x * (0.5 + x * (1/6 + x * (1/24 + x * (1/120 + x/720)))))
		end
		local u = math.exp(x)
		if abs(x) > 0.5 then return u - 1 end
		return (u - 1) * (x / math.log(u))
	end

	local function snapSafeInteger(x: number): number
		if isNan(x) or isInf(x) or abs(x) > MAX_SAFE_INTEGER then return x end
		local nearest = math.round(x)
		local tolerance = max(1, abs(x)) * FLOAT_EPSILON * 4
		if abs(x - nearest) <= tolerance then return nearest end
		return x
	end

	local function compressionApproxFlag(original: number, logarithm: number): number
		local reconstructed = 10 ^ logarithm
		return if reconstructed == original then 0 else FLAG_APPROXIMATE
	end

	function ApexNum.setCoordLimbLimit(limit: number?): boolean
		if limit == nil then
			policy.limit = nil
			return true
		end
		if typeof_(limit) ~= "number" or isNan(limit) or isInf(limit) or limit < 1 or limit ~= floor(limit) then
			return false
		end
		policy.limit = limit
		return true
	end

	function ApexNum.getCoordLimbLimit(): number?
		return policy.limit
	end

	local function freezeOwnedCoord(c: Coord): Coord
		if #c == 0 then return EMPTY_COORD end
		return tfreeze(c) :: any
	end

	local function coordIsZero(c: Coord): boolean
		return #c == 0
	end

	local function coordDirect(n: number): Coord
		if n <= 0 or isNan(n) then return EMPTY_COORD end
		if n == HUGE then return tfreeze({MAX_NATIVE_EXP, 1}) :: any end
		n = abs(n)

		if n <= 4096 and n == floor(n) then
			local existing = SMALL_COORDS[n]
			if existing then return existing end
			local direct = tfreeze({n}) :: any
			SMALL_COORDS[n] = direct
			dynamicCoords[#dynamicCoords+1] = n
			return direct
		end

		if n > MAX_SAFE_INTEGER then
			return tfreeze({log10(n), 1}) :: any
		end
		return tfreeze({n}) :: any
	end

	local function collapseCoordPair(seed: number, depth: number): number?
		if depth ~= floor(depth) or depth < 0 or depth > 64 then return nil end
		local value = seed
		local remaining = depth
		while remaining > 0 do
			if value > LOG10_EXP_LIMIT then return nil end
			local raised = 10 ^ value
			if isInf(raised) or raised > MAX_SAFE_INTEGER then return nil end
			value = raised
			remaining -= 1
		end
		if value > MAX_SAFE_INTEGER then return nil end
		return snapSafeInteger(value)
	end

	-- Private weak keys authenticate immutable views, including against table.clone.
	local R: any = {data=setmetatable({}, {__mode="ks"}), cap=3000000000000000, maxRuns=65536}
	ApexNum.MAX_COMPRESSED_LIMBS = R.cap
	function R.push(t: Coord, v: number, n: number)
		if n <= 0 then return end
		local k = #t
		local last = t[k] or 0
		if k == 0 or t[k-1] ~= v then
			k += 2
			t[k-1] = v
		end
		t[k] = last+n
	end
	function R.index(c,i)
		local t = R.data[c]
		if not t or type(i) ~= "number" or i < 1 or i > t[#t] or i ~= floor(i) then return nil end
		local l,h = 1,#t/2
		while l < h do
			local mid = floor((l+h)/2)
			if i <= t[mid*2] then h = mid else l = mid+1 end
		end
		return t[l*2-1]
	end
	function R.next(c: Coord,i: number?): (number?,number?)
		local j = (i or 0)+1
		if j <= #c then return j,c[j] end
		return nil,nil
	end
	R.mt = table.freeze({
		__index=R.index,
		__len=function(c) local t = R.data[c]; return if t then t[#t] else 0 end,
		__iter=function(c) return R.next,c,0 end,
	})
	function R.view(t: Coord)
		local c: any = table.freeze(setmetatable({},R.mt))
		R.data[c] = table.freeze(t)
		return c
	end
	function R.finish(t: {number}): Coord?
		local k = #t
		if k > 0 and t[k-1] == 0 then t[k],t[k-1] = nil,nil; k -= 2 end
		if k == 0 then return EMPTY_COORD end
		local tail = t[k-1]
		if tail ~= floor(tail) then return nil end
		if t[k] == 1 then return coordDirect(tail) end
		if tail > MAX_SAFE_INTEGER then return nil end
		while k > 0 do
			t[k] -= 1
			if t[k] == (t[k-2] or 0) then t[k],t[k-1] = nil,nil; k -= 2 end
			if k == 0 then return coordDirect(tail) end
			local v = collapseCoordPair(t[k-1],tail)
			if v == nil then break end
			tail = v
		end
		R.push(t,tail,1)
		if t[#t] < 64 then
			local out = table.create(t[#t]) :: Coord
			for j=2,#t,2 do
				for i=(t[j-2] or 0)+1,t[j] do out[i] = t[j-1] end
			end
			return table.freeze(out)
		end
		return R.view(t)
	end
	function R.join(v,n,c,skip)
		local t = {}
		R.push(t,v,n)
		local src = R.data[c]
		if src then
			for j=2,#src,2 do R.push(t,src[j-1],src[j]-max(skip,src[j-2] or 0)) end
		else
			for j=skip+1,#c do R.push(t,c[j],1) end
		end
		return R.finish(t)
	end
	function R.compare(a,b)
		local i,j = #a,#b
		while i > 0 and j > 0 do
			if a[i-1] ~= b[j-1] then return if a[i-1] > b[j-1] then 1 else -1 end
			local x,y = a[i-2] or 0,b[j-2] or 0
			if x >= y then i -= 2 end
			if y >= x then j -= 2 end
		end
		return 0
	end
	function R.bytes(c: Coord)
		local t = R.data[c]
		return 8*(if t then #t else #c)
	end
	function ApexNum.repeatedCoord(limb: number, depth: number): Coord?
		if type(depth) ~= "number" or depth < 1 or depth > min(policy.limit or R.cap,R.cap) or depth ~= floor(depth) then return nil end
		if type(limb) ~= "number" or not (limb >= 0 and limb <= MAX_SAFE_INTEGER) or limb ~= floor(limb) then return nil end
		-- Reuse one frozen result after checking the live depth policy.
		if R.repeatLimb == limb and R.repeatDepth == depth then return R.repeatResult end
		local result = if depth>=64 and limb>LOG10_EXP_LIMIT then R.view({limb,depth}) else R.finish({limb,depth})
		R.repeatLimb,R.repeatDepth,R.repeatResult = limb,depth,result
		return result
	end
	function ApexNum.materializeCoord(c: Coord, first: number, count: number): Coord?
		if type(c) ~= "table" or type(first) ~= "number" or type(count) ~= "number" or first ~= floor(first) or count ~= floor(count) or count < 0 or count > MAX_PARSE_COORD_LIMBS or first < 1 or first > #c-count+1 then return nil end
		local out = table.create(count) :: Coord
		for i=1,count do out[i] = c[first+i-1] end
		return out
	end

	-- Canonicalize an already validated/owned coordinate in one backward pass.
	-- Only the deepest suffix can collapse into a direct safe integer; once one
	-- pair can no longer collapse, every earlier prefix remains recursive.
	local function coordCanonicalizeOwned(out: Coord, count: number): Coord
		if count <= 0 then return EMPTY_COORD end
		if count == 1 then return coordDirect(out[1]) end

		local tail = out[count]
		local collapseStart = count
		for i = count - 1, 1, -1 do
			local collapsed = collapseCoordPair(out[i], tail)
			if collapsed == nil then break end
			tail = collapsed
			collapseStart = i
		end

		if collapseStart == 1 then return coordDirect(tail) end
		if collapseStart < count then
			local compact: Coord = tcreate(collapseStart) :: Coord
			table.move(out, 1, collapseStart - 1, 1, compact)
			compact[collapseStart] = tail
			return freezeOwnedCoord(compact)
		end
		return if tisfrozen(out) then out else freezeOwnedCoord(out)
	end

	local function coordSanitize(c: Coord): Coord
		if tisfrozen(c) then return c end

		local count = #c
		if count <= 0 then return EMPTY_COORD end

		while count > 0 do
			local v = c[count]
			if typeof_(v) == "number" and not isNan(v) and abs(v) > 0 then break end
			count -= 1
		end
		if count == 0 then return EMPTY_COORD end

		if count == 1 then
			local v = c[1]
			if typeof_(v) ~= "number" or isNan(v) or v < 0 then return EMPTY_COORD end
			if v == HUGE then v = 1.7976931348623157e308 end
			return coordDirect(v)
		end

		local out: Coord = tcreate(count) :: Coord
		for i = 1, count do
			local v = c[i]
			if typeof_(v) ~= "number" or isNan(v) or v < 0 then
				return EMPTY_COORD
			end
			out[i] = if v == HUGE then 1.7976931348623157e308 else abs(v)
		end

		return coordCanonicalizeOwned(out, count)
	end

	-- Public recursive constructors use this path so validation + canonicalization
	-- happen in one traversal even for 100K+ limb stress values.
	local function coordSanitizeExternalChecked(c: any, trackFlags: boolean?): (Coord?, number?)
		if type(c) ~= "table" then return nil, nil end

		local count = #c
		if policy.limit ~= nil and count > policy.limit then return nil, nil end
		local packed = R.data[c]
		if packed then
			for i=1,#packed,2 do
				if packed[i] > MAX_SAFE_INTEGER or packed[i] ~= floor(packed[i]) then return c,FLAG_APPROXIMATE end
			end
			return c,0
		end
		if getmetatable(c :: any) == R.mt then return nil,nil end
		local plain = getmetatable(c :: any) == nil
		if plain and count >= 64 then
			local t = {}
			for i=1,count do
				local v = c[i]
				if type(v) ~= "number" or not (v >= 0 and v < HUGE) then return nil,nil end
				R.push(t,v,1)
				if #t > min(count/2,8192) then break end
			end
			if t[#t] == count and #t <= min(count/2,8192) then
				local seen = 0
				for _ in c do seen += 1 end
				if seen ~= count then return nil,nil end
				local result = R.finish(t)
				if result == nil then return nil,nil end
				return coordSanitizeExternalChecked(result,trackFlags)
			end
		end
		local original = count
		if count == 0 then
			if plain and next(c) ~= nil then return nil,nil end
			return EMPTY_COORD,0
		end
		while count > 0 do
			local v = c[count]
			if type(v) ~= "number" or isNan(v) or isInf(v) or v < 0 then return nil, nil end
			if v > 0 then break end
			count -= 1
		end
		-- Validate the entire key set, including keys beyond the array boundary.
		if count <= 1 or count ~= original then
			if plain then
				local seen = 0
				for k in c do
					seen += 1
					if seen > original or k ~= seen and (type(k) ~= "number" or k < 1 or k > original or k ~= math.floor(k)) then return nil,nil end
				end
				if seen ~= original then return nil,nil end
			end
			if count == 0 then return EMPTY_COORD,0 end
			if count == 1 then
				local v = c[1]
				if type(v) ~= "number" or not (v >= 0 and v < HUGE) or v ~= math.floor(v) then return nil,nil end
				local direct = coordDirect(v)
				if policy.limit and #direct > policy.limit then return nil,nil end
				return direct,nil
			end
		end
		local reuse = plain and count == original and tisfrozen(c)
		local out: Coord = if reuse then c else tcreate(count) :: Coord
		local firstApprox = count + 1
		if plain and count == original then
			local seen = 0
			for i,v in c do
				seen += 1
				if seen > count or i ~= seen and (type(i) ~= "number" or i < 1 or i > count or i ~= math.floor(i)) then return nil,nil end
				if type(v) ~= "number" or not (v >= 0 and v < HUGE) then return nil,nil end
				if trackFlags and i < firstApprox and (v > MAX_SAFE_INTEGER or v ~= math.floor(v)) then firstApprox = i end
				if not reuse then out[i] = v end
			end
			if seen ~= count then return nil,nil end
		else
			for i=1,count do
				local v = c[i]
				if type(v) ~= "number" or not (v >= 0 and v < HUGE) then return nil,nil end
				if trackFlags and (v > MAX_SAFE_INTEGER or v ~= math.floor(v)) then
					firstApprox,trackFlags = i,false
				end
				out[i] = v
			end
		end
		if out[count] ~= floor(out[count]) or out[count] > MAX_SAFE_INTEGER then return nil, nil end

		local canonical = coordCanonicalizeOwned(out, count)
		local canonicalLen = #canonical
		if canonicalLen > 0 and canonical[canonicalLen] ~= floor(canonical[canonicalLen]) then return nil, nil end
		if policy.limit ~= nil and canonicalLen > policy.limit then return nil, nil end
		-- A collapsed suffix ends in a checked safe integer.
		return canonical, if firstApprox < canonicalLen then FLAG_APPROXIMATE else 0
	end

	local function coordFromNumber(n: number): Coord
		if isNan(n) or n <= 0 then return EMPTY_COORD end
		return coordDirect(n)
	end

	local function coordToNumber(c: Coord): number?
		local len = #c
		if len == 0 then return 0 end
		if len == 1 then return c[1] end
		return nil
	end

	-- Slots hold weak references to coordinates. Each ring grows only as entries arrive.
	local limbCache = {
		epoch = 0, tailLimit = 128, tailSlot = 0,
		tails = setmetatable({}, {__mode="ks"}),
		tailKeys = (setmetatable({}, {__mode = "v"}) :: any) :: {[number]: Coord},
		pairLimit = 4096, textLimit = 2048, byteLimit = 2097152, inputLimit = 2048,
		partner = setmetatable({}, {__mode = "kv"}),
		order = setmetatable({}, {__mode="ks"}),
		left = setmetatable({}, {__mode = "v"}),
		right = setmetatable({}, {__mode = "v"}),
		pairSlot = 0,
		text = (setmetatable({}, {__mode="ks"}) :: any) :: {[Coord]: string},
		keys = (setmetatable({}, {__mode = "v"}) :: any) :: {[number]: Coord},
		sizes = {}, head = 1, strings = 0, bytes = 0,
		inputs = setmetatable({}, {__mode = "v"}),
		canonical = setmetatable({}, {__mode = "kv"}),
		flags = setmetatable({}, {__mode="ks"}),
		inputSlot = 0, positions = setmetatable({}, {__mode="ks"}),
	}

	function limbCache.compare(a: Coord, b: Coord, result: number)
		local cache = limbCache
		local slot = cache.pairSlot % cache.pairLimit + 1
		local x, y = cache.left[slot], cache.right[slot]
		if x and cache.partner[x] == y then cache.partner[x], cache.order[x] = nil, nil end
		if y and cache.partner[y] == x then cache.partner[y], cache.order[y] = nil, nil end
		cache.left[slot], cache.right[slot] = a, b
		cache.partner[a], cache.order[a] = b, result
		cache.partner[b], cache.order[b] = a, -result
		cache.pairSlot = slot
	end

	function limbCache.encode(c: Coord, encoded: string)
		local cache = limbCache
		local len = #encoded
		while cache.strings >= cache.textLimit or cache.bytes + len > cache.byteLimit do
			local head = cache.head
			local key = cache.keys[head]
			if key then cache.text[key] = nil end
			cache.keys[head] = nil
			cache.bytes -= cache.sizes[head]
			cache.strings -= 1
			cache.head = head % cache.textLimit + 1
		end
		local slot = (cache.head + cache.strings - 1) % cache.textLimit + 1
		cache.keys[slot], cache.sizes[slot] = c, len
		cache.text[c] = encoded
		cache.bytes += len
		cache.strings += 1
	end

	-- Only plain frozen arrays have stable reads. Cache a weak reference to the checked copy.
	function limbCache.read(c: any): (Coord?, number?)
		if typeof_(c) ~= "table" or not tisfrozen(c) or getmetatable(c :: any) ~= nil or #c < 16 or #c > 4096 then
			return coordSanitizeExternalChecked(c, true)
		end
		local limit = policy.limit
		if limit and #c > limit then return nil, nil end
		local cache = limbCache
		local found = cache.canonical[c]
		if found then
			if limit and #found > limit then return nil, nil end
			return found, cache.flags[c]
		end
		local out, flags = coordSanitizeExternalChecked(c, true)
		if out and not cache.positions[c] then
			local slot = cache.inputSlot % cache.inputLimit + 1
			local old = cache.inputs[slot]
			if old then cache.canonical[old], cache.flags[old], cache.positions[old] = nil, nil, nil end
			cache.inputs[slot], cache.inputSlot = c, slot
			cache.positions[c] = slot
		end
		if out then cache.canonical[c], cache.flags[c] = out, flags end
		return out, flags
	end

	function ApexNum.getLimbCacheLimits()
		return {SmallCoordinates = 4096, ComparisonPairs = limbCache.pairLimit, EncodedCoordinates = limbCache.textLimit, EncodedBytes = limbCache.byteLimit, FrozenInputs = limbCache.inputLimit, CoordinateTails = limbCache.tailLimit, TailMaxLimbs = 1024, AlphabeticSuffixes = 4096}
	end

	-- Only the suffix array is shared. The public result remains independently mutable.
	function limbCache.tail(c: Coord): Coord
		local n = #c
		if R.data[c] then return R.join(0,0,c,1) end
		if n == 2 then return coordDirect(c[2]) end
		local eligible = n >= 16 and n <= 1024 and table.isfrozen(c) and getmetatable(c :: any) == nil
		if eligible then
			local hit = limbCache.tails[c]
			if hit then return hit end
		end
		local out = table.create(n-1) :: Coord
		table.move(c,2,n,1,out)
		table.freeze(out)
		if eligible then
			local slot = limbCache.tailSlot % limbCache.tailLimit + 1
			local old = limbCache.tailKeys[slot]
			if old then limbCache.tails[old] = nil end
			limbCache.tailSlot,limbCache.tailKeys[slot],limbCache.tails[c] = slot,c,out
		end
		return out
	end

	local function coordCmp(a: Coord, b: Coord): number
		if a == b then return 0 end
		local al = #a
		local bl = #b
		if al ~= bl then
			return if al > bl then 1 else -1
		end
		if al >= 64 and R.data[a] and R.data[b] then return R.compare(R.data[a],R.data[b]) end
		if al >= 64 then
			if limbCache.partner[a] == b then return limbCache.order[a] end
			if limbCache.partner[b] == a then return -limbCache.order[b] end
		end
		for i = al, 1, -1 do
			local av, bv = a[i], b[i]
			if av ~= bv or i == 1 then
				local result = if av == bv then 0 elseif av > bv then 1 else -1
				if al <= 4096 and al - i >= 63 and tisfrozen(a) and tisfrozen(b) then
					limbCache.compare(a, b, result)
				end
				return result
			end
		end
		return 0
	end

	local function coordEqual(a: Coord, b: Coord): boolean
		if a == b then return true end
		local len = #a
		if len ~= #b then return false end
		if len >= 64 then return coordCmp(a, b) == 0 end
		for i = len, 1, -1 do
			if a[i] ~= b[i] then return false end
		end
		return true
	end

	local function coordAddOne(c: Coord): (Coord, boolean)
		local len = #c
		if len == 0 then return COORD_1, false end
		if len == 1 then
			local current = c[1]
			local nextValue = current + 1
			if nextValue <= MAX_SAFE_INTEGER then return coordDirect(nextValue), false end
			-- Crossing 2^53-1 must advance into the recursive coordinate domain
			-- instead of rounding back to the same direct f64 integer.
			local logSum = log10(current) + log1pStable(1 / current) / LN10
			return freezeOwnedCoord({logSum, 1}), true
		end
		if len == 2 and c[2] == 1 then
			-- C({m,1}) = 10^m. Adding one is log10(10^m + 1).
			local m = c[1]
			local correction = if m > 20 then 0 else log1pStable(10 ^ (-m)) / LN10
			if correction == 0 then return c, true end
			if m + correction == m then return c, true end
			return freezeOwnedCoord({m + correction, 1}), true
		end
		return c, true
	end

	local function coordSubOne(c: Coord): (Coord, boolean)
		local len = #c
		if len == 0 then return EMPTY_COORD, false end
		if len == 1 then
			local current = c[1]
			local n = current - 1
			if n <= 0 then return EMPTY_COORD, false end
			return coordDirect(n), false
		end
		if len == 2 and c[2] == 1 then
			-- C({m,1}) - 1, evaluated in log space. coordAddOne() uses this
			-- depth-1 representation when a direct coordinate crosses 2^53-1.
			-- At that exact bridge log10(MAX_SAFE_INTEGER + 1) rounds to the
			-- same f64 as log10(MAX_SAFE_INTEGER), so normal log-space subtraction
			-- cannot recover the predecessor. Recognize the bridge explicitly and
			-- return the exact largest safe direct coordinate.
			local m = c[1]
			local bridgeTolerance = max(1, abs(LOG10_MAX_SAFE_INTEGER)) * FLOAT_EPSILON * 4
			if abs(m - LOG10_MAX_SAFE_INTEGER) <= bridgeTolerance then
				return coordDirect(MAX_SAFE_INTEGER), true
			end
			if m > 20 then return c, true end
			local ratio = 10 ^ (-m)
			if ratio >= 1 then return EMPTY_COORD, true end
			local logDiff = m + log1pStable(-ratio) / LN10
			if logDiff <= 0 or isNan(logDiff) then return EMPTY_COORD, true end
			return coordCanonicalizeOwned({logDiff, 1}, 2), true
		end
		return c, true
	end

	local function coordAddSmall(c: Coord, amount: number): (Coord, boolean)
		if amount <= 0 then return c, false end
		local len = #c
		if len == 0 then
			return coordDirect(amount), amount > MAX_SAFE_INTEGER
		end
		if len == 1 then
			local sum = c[1] + amount
			if sum < HUGE then
				return coordDirect(sum), sum > MAX_SAFE_INTEGER
			end
		elseif len == 2 and c[2] == 1 then
			-- C({m,1}) = 10^m. Add a native amount in log space so layer shifts
			-- just above the exact-integer boundary keep progressing.
			local logAmount = log10(amount)
			local hi = max(c[1], logAmount)
			local lo = min(c[1], logAmount)
			local logSum = hi + log1pStable(10 ^ (lo - hi)) / LN10
			if logSum == c[1] then return c, true end
			return freezeOwnedCoord({logSum, 1}), true
		end
		-- A finite native amount is negligible compared with deeper recursive
		-- coordinates at the retained precision. Preserve order and mark the loss.
		return c, true
	end

	local function coordSubSmall(c: Coord, amount: number): (Coord, boolean)
		if amount <= 0 then return c, false end
		local len = #c
		if len == 0 then return EMPTY_COORD, false end
		if len == 1 then
			local n = c[1] - amount
			if n <= 0 then return EMPTY_COORD, false end
			return coordDirect(n), false
		elseif len == 2 and c[2] == 1 then
			local logAmount = log10(amount)
			if logAmount > c[1] then return EMPTY_COORD, true end
			local ratio = 10 ^ (logAmount - c[1])
			if ratio >= 1 then return EMPTY_COORD, true end
			if ratio == 0 then return c, true end
			local logDiff = c[1] + log1pStable(-ratio) / LN10
			if isNan(logDiff) or logDiff <= 0 then return EMPTY_COORD, true end
			return coordCanonicalizeOwned({logDiff, 1}, 2), true
		end
		return c, true
	end

	local function coordPrepend(magnitude: number, depthCoord: Coord): Coord
		local depthLen = #depthCoord
		if depthLen == 0 then return coordFromNumber(magnitude) end
		if depthLen == 1 then
			local collapsed = collapseCoordPair(abs(magnitude), depthCoord[1])
			if collapsed ~= nil then return coordDirect(collapsed) end
		end

		if R.data[depthCoord] then
			local full = depthLen >= min(policy.limit or R.cap,R.cap)
			if full and depthCoord[1] >= abs(magnitude) then return depthCoord end
			return R.join(abs(magnitude),1,depthCoord,if full then 1 else 0)
		end
		if depthLen >= (policy.limit or HUGE) then
			if depthCoord[1] >= abs(magnitude) then return depthCoord end
			local out: Coord = tcreate(depthLen) :: Coord
			table.move(depthCoord, 1, depthLen, 1, out)
			out[1] = max(out[1], abs(magnitude))
			return freezeOwnedCoord(out)
		end

		local out: Coord = tcreate(depthLen + 1) :: Coord
		out[1] = abs(magnitude)
		table.move(depthCoord, 1, depthLen, 2, out)
		return freezeOwnedCoord(out)
	end

	local function sanitizeIntegerOptionKernel(value: number?, fallback: number, low: number, high: number): number
		if value == nil or typeof_(value) ~= "number" or isNan(value) or isInf(value) then
			return fallback
		end
		return clamp(floor(value), low, high)
	end
	local sanitizeIntegerOption: typeof(sanitizeIntegerOptionKernel)
	sanitizeIntegerOption = sanitizeIntegerOptionKernel

	local function sanitizePlaces(value: number?, fallback: number): number
		return sanitizeIntegerOption(value, fallback, 1, 15)
	end

	local function sanitizeFormatBudget(value: number?): number
		return sanitizeIntegerOption(value, ApexNum.DEFAULT_MAX_FORMAT_CHARS, 4, 4096)
	end

	local function coordToText(c: Coord, places: number?): string
		local len = #c
		if len == 0 then return "0" end
		local p = sanitizePlaces(places, 6)
		local pattern = "%." .. tostring_(p) .. "g"

		if len == 1 then
			local n = c[1]
			if n == floor(n) and n <= MAX_SAFE_INTEGER then
				return sformat("%.0f", n)
			end
			local text = sformat(pattern, n)
			return (sgsub(text, "e%+", "e"))
		end

		if R.data[c] then return R.encode(c) end
		local parts = tcreate(len)
		for i = 1, len do
			local v = c[i]
			if v == floor(v) and v <= MAX_SAFE_INTEGER then
				parts[i] = sformat("%.0f", v)
			else
				parts[i] = sgsub(sformat(pattern, v), "e%+", "e")
			end
		end
		return "R[" .. tconcat(parts, ",") .. "]"
	end
	slot_COORD_1 = COORD_1
	slot_COORD_2 = COORD_2
	slot_EMPTY_COORD = EMPTY_COORD
	slot_R = R
	slot_coordCmp = coordCmp
	slot_coordEqual = coordEqual
	slot_coordFromNumber = coordFromNumber
	slot_coordIsZero = coordIsZero
	slot_coordToNumber = coordToNumber
	slot_isInf = isInf
	slot_isNan = isNan
	slot_k_SMALL_COORDS = SMALL_COORDS
	slot_k_collapseCoordPair = collapseCoordPair
	slot_k_compressionApproxFlag = compressionApproxFlag
	slot_k_coordAddOne = coordAddOne
	slot_k_coordAddSmall = coordAddSmall
	slot_k_coordCanonicalizeOwned = coordCanonicalizeOwned
	slot_k_coordDirect = coordDirect
	slot_k_coordPrepend = coordPrepend
	slot_k_coordSanitize = coordSanitize
	slot_k_coordSubOne = coordSubOne
	slot_k_coordSubSmall = coordSubSmall
	slot_k_coordToText = coordToText
	slot_k_dynamicCoords = dynamicCoords
	slot_k_expMinusOne = expMinusOne
	slot_limbCache = limbCache
	slot_log1pStable = log1pStable
	slot_sanitizeFormatBudget = sanitizeFormatBudget
	slot_sanitizeIntegerOption = sanitizeIntegerOption
	slot_sanitizePlaces = sanitizePlaces
	slot_trim = trim
end

-- Values
local slot_RANK2_VALUE: Value
local slot_RANK3_VALUE: Value
local slot_absTrusted: (Value)->Value
local slot_cloneValue: (x: Value) -> Value
local slot_fromNumber: (value: number) -> Value
local slot_hasHyperTrusted: (Value)->boolean
local slot_isApexValue: (any)->boolean
local slot_isApproximateTrusted: (Value)->boolean
local slot_isNestedHyperValue: (any)->boolean
local slot_isReciprocalTrusted: (Value)->boolean
local slot_k_RANK4_VALUE: Value
local slot_k_VALUE_HALF: Value
local slot_k_VALUE_INV_LN10: Value
local slot_k_VALUE_LN10: Value
local slot_k_VALUE_LOG10_2: Value
local slot_k_VALUE_LOG2_10: Value
local slot_k_VALUE_THIRD: Value
local slot_k_estimatedValueBytes: (Value)->number
local slot_k_fromScientific: (number,number)->Value
local slot_k_validOptionalSign: (number?)->boolean
local slot_k_withReciprocal: (Value,boolean)->Value
local slot_makeInfinity: (sign: number) -> Value
local slot_makeNaN: () -> Value
local slot_makeOne: () -> Value
local slot_makeRawTrusted: (number,number,number,Coord?,Coord?,Coord?,number?)->Value
local slot_makeZero: () -> Value
local slot_negTrusted: (Value)->Value
local slot_normalizeValue: (Value)->Value
local slot_withApprox: (x: Value) -> Value
local slot_withApproxFrom1: (Value,Value)->Value
local slot_withApproxFrom2: (Value,Value,Value)->Value
do
	local CONTINUOUS_EPSILON = slot_CONTINUOUS_EPSILON
	local COORD_1 = slot_COORD_1
	local EMPTY_COORD = slot_EMPTY_COORD
	local EXP_LIMIT = slot_EXP_LIMIT
	local FLAG_APPROXIMATE = slot_FLAG_APPROXIMATE
	local FLAG_RECIPROCAL = slot_FLAG_RECIPROCAL
	local INV_LN10 = slot_INV_LN10
	local LN10 = slot_LN10
	local LOG10_EXP_LIMIT = slot_LOG10_EXP_LIMIT
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local NESTED_HYPER_TOKEN = slot_NESTED_HYPER_TOKEN
	local R = slot_R
	local VALID_FLAG_MASK = slot_VALID_FLAG_MASK
	local VALUE_MT = slot_VALUE_MT
	local VALUE_TOKEN = slot_VALUE_TOKEN
	local coordFromNumber = slot_coordFromNumber
	local isInf = slot_isInf
	local isNan = slot_isNan
	local __k_LOG10_2 = slot_k_LOG10_2
	local __k_compressionApproxFlag = slot_k_compressionApproxFlag
	local __k_coordAddOne = slot_k_coordAddOne
	local __k_coordSanitize = slot_k_coordSanitize
	local LOG10_2 = __k_LOG10_2
	local bnot = bit32.bnot
	local compressionApproxFlag = __k_compressionApproxFlag
	local coordAddOne = __k_coordAddOne
	local coordSanitize = __k_coordSanitize
	local function makeRawTrusted(sign: number, flags: number, mag: number, layer: Coord?, rank: Coord?, count: Coord?, phase: number?): Value
		return (setmetatable({__ApexToken = VALUE_TOKEN,
			Sign = if sign < 0 then -1 elseif sign > 0 then 1 else 0,
			Mag = mag,
			Flags = flags,
			Layer = layer or EMPTY_COORD,
			Rank = rank or EMPTY_COORD,
			Count = count or EMPTY_COORD,
			Phase = phase or 0,
		},VALUE_MT) :: any) :: Value
	end

	local makeZero: () -> Value
	makeZero = function(): Value
		return makeRawTrusted(0, 0, 0, EMPTY_COORD, EMPTY_COORD, EMPTY_COORD)
	end

	local makeOne: () -> Value
	makeOne = function(): Value
		return makeRawTrusted(1, 0, 1, EMPTY_COORD, EMPTY_COORD, EMPTY_COORD)
	end

	local makeNaN: () -> Value
	makeNaN = function(): Value
		return makeRawTrusted(1, 0, 0 / 0, EMPTY_COORD, EMPTY_COORD, EMPTY_COORD)
	end

	local makeInfinity: (sign: number) -> Value
	makeInfinity = function(sign: number): Value
		return makeRawTrusted(if sign < 0 then -1 else 1, 0, HUGE, EMPTY_COORD, EMPTY_COORD, EMPTY_COORD)
	end

	local function isReciprocalTrusted(x: Value): boolean return band(x.Flags, FLAG_RECIPROCAL) ~= 0 end
	local function isApproximateTrusted(x: Value): boolean return band(x.Flags, FLAG_APPROXIMATE) ~= 0 end

	local function isApexValue(value: any): boolean
		-- The token marks the originating module. This makes
		-- the hot coerce/isApexNum path O(1) and prevents malformed look-alike tables
		-- from reaching trusted coordinate/math code. Deep shape checks remain in
		-- validate() for diagnostics.
		return typeof_(value) == "table"
			and (value :: any).__ApexToken == VALUE_TOKEN
	end

	local function isNestedHyperValue(value: any): boolean
		return typeof_(value) == "table"
			and (value :: any).__ApexNestedHyper == true
			and (value :: any).__ApexNestedToken == NESTED_HYPER_TOKEN
	end

	-- Coords are frozen, so an ApexNum clone only needs a new outer table.
	local cloneValue: (x: Value) -> Value
	cloneValue = function(x: Value): Value
		return (setmetatable({__ApexToken = VALUE_TOKEN, Sign = x.Sign, Mag = x.Mag, Flags = x.Flags, Layer = x.Layer, Rank = x.Rank, Count = x.Count, Phase = x.Phase},VALUE_MT) :: any) :: Value
	end

	local function hasHyperTrusted(x: Value): boolean
		return #x.Rank > 0 and (#x.Count > 0 or x.Phase > 0)
	end

	local function negTrusted(x: Value): Value
		if isNan(x.Mag) then return makeNaN() end
		local s = x.Sign
		return makeRawTrusted(if s == 0 then 0 else -s, x.Flags, x.Mag, x.Layer, x.Rank, x.Count, x.Phase)
	end

	local function absTrusted(x: Value): Value
		if isNan(x.Mag) then return makeNaN() end
		return makeRawTrusted(if x.Sign < 0 then 1 else x.Sign, x.Flags, x.Mag, x.Layer, x.Rank, x.Count, x.Phase)
	end

	local withApprox: (x: Value) -> Value
	withApprox = function(x: Value): Value
		-- Canonical specials never carry representation flags.
		if isNan(x.Mag) or x.Mag == HUGE or x.Sign == 0 then return x end
		local flags = bor(x.Flags, FLAG_APPROXIMATE)
		if flags == x.Flags then return x end
		return makeRawTrusted(x.Sign, flags, x.Mag, x.Layer, x.Rank, x.Count, x.Phase)
	end

	local function withApproxFrom1(out: Value, a: Value): Value
		return if band(a.Flags,FLAG_APPROXIMATE) ~= 0 then withApprox(out) else out
	end

	local function withApproxFrom2(out: Value, a: Value, b: Value): Value
		return if band(bor(a.Flags,b.Flags),FLAG_APPROXIMATE) ~= 0 then withApprox(out) else out
	end

	local function withReciprocal(x: Value, enabled: boolean): Value
		local flags = if enabled then bor(x.Flags, FLAG_RECIPROCAL) else band(x.Flags, bnot(FLAG_RECIPROCAL))
		if flags == x.Flags then return x end
		return makeRawTrusted(x.Sign, flags, x.Mag, x.Layer, x.Rank, x.Count, x.Phase)
	end

	local function estimatedValueBytes(x: Value): number
		return 48 + R.bytes(x.Layer) + R.bytes(x.Rank) + R.bytes(x.Count)
	end

	local function normalizeValue(x: Value): Value
		local mag = x.Mag
		if isNan(mag) then return makeNaN() end

		local sign = x.Sign
		if sign == 0 then return makeZero() end
		if mag < 0 then
			mag = -mag
			sign = -sign
		end
		sign = if sign < 0 then -1 else 1

		local flags = band(x.Flags, VALID_FLAG_MASK)
		local layer = coordSanitize(x.Layer)
		local rank = coordSanitize(x.Rank)
		local count = coordSanitize(x.Count)
		local phase = x.Phase
		if isNan(phase) or isInf(phase) or phase < 0 or phase >= 1 then return makeNaN() end
		if phase < CONTINUOUS_EPSILON then phase = 0 end
		if 1 - phase < CONTINUOUS_EPSILON then
			local nextCount, countApprox = coordAddOne(count)
			count = nextCount
			phase = 0
			if countApprox then flags = bor(flags, FLAG_APPROXIMATE) end
		end

		if mag == HUGE then
			if band(flags, FLAG_RECIPROCAL) ~= 0 then return makeZero() end
			return makeInfinity(sign)
		end

		local rankZero = #rank == 0
		if rankZero then
			if #count > 0 or phase ~= 0 then
				count = EMPTY_COORD
				phase = 0
				flags = bor(flags, FLAG_APPROXIMATE)
			end
		else
			-- Hyper height is encoded as 1 + Count + Phase. Height 1 is just the
			-- base itself and is therefore canonicalized out of hyper storage.
			if #count == 0 and phase == 0 then
				rank = EMPTY_COORD
			else
				-- The symbolic hyper compressor only represents positive bases > 1.
				-- Direct base 1 collapses to 1; direct bases below 1 must be evaluated
				-- explicitly because their reciprocal representation is different.
				if #layer == 0 and mag == 1 and band(flags, FLAG_RECIPROCAL) == 0 then return makeOne() end
				if #layer == 0 and mag < 1 and band(flags, FLAG_RECIPROCAL) == 0 then return makeNaN() end
				return makeRawTrusted(sign, flags, mag, layer, rank, count, phase)
			end
		end

		if #layer == 0 and mag == 0 then return makeZero() end

		local layerLen = #layer
		if layerLen <= 1 then
			local directLayer = if layerLen == 0 then 0 else layer[1]
			if directLayer == floor(directLayer) then
				local remaining = directLayer
				while remaining > 0 and mag <= LOG10_EXP_LIMIT do
					local n = 10 ^ mag
					if isInf(n) then break end
					mag = n
					remaining -= 1
				end
				if remaining ~= directLayer then
					layer = if remaining == 0 then EMPTY_COORD else coordFromNumber(remaining)
				end
			end
		end

		if #layer == 0 and mag == 0 then return makeZero() end

		if #layer == 0 and mag < 1 then
			local inv = 1 / mag
			flags = if band(flags, FLAG_RECIPROCAL) ~= 0
				then band(flags, bnot(FLAG_RECIPROCAL))
				else bor(flags, FLAG_RECIPROCAL)

			if inv < HUGE then
				mag = inv
			else
				mag = -log10(mag)
				flags = bor(flags, FLAG_APPROXIMATE)
				layer = COORD_1
			end
		end

		if #layer == 0 and mag >= EXP_LIMIT and mag < HUGE then
			if not (mag <= MAX_SAFE_INTEGER and mag == floor(mag)) then
				local original = mag
				mag = log10(mag)
				flags = bor(flags, compressionApproxFlag(original, mag))
				layer = COORD_1
			end
		end

		-- 1 / 1 is exactly 1. Keep reciprocal as a representation property only
		-- when it actually changes the numeric value.
		if #layer == 0 and mag == 1 and band(flags, FLAG_RECIPROCAL) ~= 0 then
			flags = band(flags, bnot(FLAG_RECIPROCAL))
		end

		return makeRawTrusted(sign, flags, mag, layer, EMPTY_COORD, EMPTY_COORD)
	end

	local function validOptionalSign(sign: number?): boolean
		return sign == nil or sign == -1 or sign == 1
	end

	local fromNumber: (value: number) -> Value
	fromNumber = function(value: number): Value
		local magnitude = abs(value)
		if magnitude >= 1 and magnitude < EXP_LIMIT then
			return (setmetatable({__ApexToken = VALUE_TOKEN, Sign = if value < 0 then -1 else 1, Mag = magnitude, Flags = 0, Layer = EMPTY_COORD, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0},VALUE_MT) :: any) :: Value
		end
		if isNan(value) then return makeNaN() end
		if value == 0 then return makeZero() end
		if value == HUGE then return makeInfinity(1) end
		if value == -HUGE then return makeInfinity(-1) end

		local sign = if value < 0 then -1 else 1
		local mag = magnitude

		if mag < 1 then
			local inv = 1 / mag
			if inv == HUGE then
				return makeRawTrusted(sign, bor(FLAG_RECIPROCAL, FLAG_APPROXIMATE), -log10(mag), COORD_1, EMPTY_COORD, EMPTY_COORD)
			end
			if inv >= EXP_LIMIT and not (inv <= MAX_SAFE_INTEGER and inv == floor(inv)) then
				local lm = log10(inv)
				local flags = bor(FLAG_RECIPROCAL, compressionApproxFlag(inv, lm))
				return makeRawTrusted(sign, flags, lm, COORD_1, EMPTY_COORD, EMPTY_COORD)
			end
			return makeRawTrusted(sign, if 1/inv == mag then FLAG_RECIPROCAL else bor(FLAG_RECIPROCAL,FLAG_APPROXIMATE), inv, EMPTY_COORD, EMPTY_COORD, EMPTY_COORD)
		end

		if mag >= EXP_LIMIT and not (mag <= MAX_SAFE_INTEGER and mag == floor(mag)) then
			local lm = log10(mag)
			return makeRawTrusted(sign, compressionApproxFlag(mag, lm), lm, COORD_1, EMPTY_COORD, EMPTY_COORD)
		end

		return makeRawTrusted(sign, 0, mag, EMPTY_COORD, EMPTY_COORD, EMPTY_COORD)
	end

	-- Cached tiny values used by trusted kernels. They are never exposed or mutated,
	-- so hot math avoids allocating a temporary ApexNum for the same constants.
	local VALUE_HALF = fromNumber(0.5)
	local VALUE_THIRD = fromNumber(1 / 3)
	local RANK2_VALUE = fromNumber(2)
	local RANK3_VALUE = fromNumber(3)
	local RANK4_VALUE = fromNumber(4)
	local VALUE_LN10 = fromNumber(LN10)
	local VALUE_INV_LN10 = fromNumber(INV_LN10)
	local VALUE_LOG10_2 = fromNumber(LOG10_2)
	local VALUE_LOG2_10 = fromNumber(1 / LOG10_2)

	local function fromScientific(mantissa: number, exponent: number): Value
		if isNan(mantissa) or isNan(exponent) then return makeNaN() end
		if mantissa == 0 then return makeZero() end
		if exponent == 0 then return fromNumber(mantissa) end
		if mantissa == HUGE or mantissa == -HUGE then return makeInfinity(if mantissa < 0 then -1 else 1) end
		if exponent == HUGE then return makeInfinity(if mantissa < 0 then -1 else 1) end
		if exponent == -HUGE then return makeZero() end

		-- Canonical scientific normalization happens before native multiplication.
		-- This guarantees new(1097,294), new(1.097,297), and "1097e294"
		-- converge through the same mantissa/exponent representation.
		local sign = if mantissa < 0 then -1 else 1
		local absMantissa = abs(mantissa)
		if absMantissa >= 1 and absMantissa < 10 and abs(exponent) > 308 then
			local lg = exponent + log10(absMantissa)
			local flags = if absMantissa == 1 and abs(exponent) <= MAX_SAFE_INTEGER then 0 else FLAG_APPROXIMATE
			if lg < 0 then flags = bor(flags,FLAG_RECIPROCAL) end
			return makeRawTrusted(sign,flags,abs(lg),COORD_1,EMPTY_COORD,EMPTY_COORD)
		end
		local mantissaLog = log10(absMantissa)
		local shift = floor(mantissaLog)
		local normalized: number

		if shift >= -308 and shift <= 308 then
			local scale = 10 ^ shift
			if scale > 0 and scale < HUGE then
				normalized = absMantissa / scale
			else
				normalized = 10 ^ (mantissaLog - shift)
			end
		else
			normalized = 10 ^ (mantissaLog - shift)
		end

		-- Protect the [1,10) invariant against the last ulp at a decade boundary.
		if normalized >= 10 then
			normalized /= 10
			shift += 1
		elseif normalized < 1 then
			normalized *= 10
			shift -= 1
		end

		exponent += shift
		-- Keep exact negative powers in the same representation as their reciprocals.
		if normalized == 1 and exponent >= -MAX_SAFE_INTEGER and exponent <= -16 and exponent == floor(exponent) then
			return makeRawTrusted(sign,FLAG_RECIPROCAL,-exponent,COORD_1)
		end

		if exponent >= -308 and exponent <= 308 then
			local n = normalized * (10 ^ exponent)
			if sign < 0 then n = -n end
			if n ~= 0 and not isInf(n) and not isNan(n) then
				-- Preserve legitimate fractional values instead of snapping near integers.
				return fromNumber(n)
			end
		end

		local logMag = exponent + log10(normalized)
		local approximation = if normalized == 1 and abs(exponent) <= MAX_SAFE_INTEGER then 0 else FLAG_APPROXIMATE
		if logMag >= 0 then
			return makeRawTrusted(sign, approximation, logMag, COORD_1, EMPTY_COORD, EMPTY_COORD)
		end
		return makeRawTrusted(sign, bor(FLAG_RECIPROCAL, approximation), -logMag, COORD_1, EMPTY_COORD, EMPTY_COORD)
	end
	slot_RANK2_VALUE = RANK2_VALUE
	slot_RANK3_VALUE = RANK3_VALUE
	slot_absTrusted = absTrusted
	slot_cloneValue = cloneValue
	slot_fromNumber = fromNumber
	slot_hasHyperTrusted = hasHyperTrusted
	slot_isApexValue = isApexValue
	slot_isApproximateTrusted = isApproximateTrusted
	slot_isNestedHyperValue = isNestedHyperValue
	slot_isReciprocalTrusted = isReciprocalTrusted
	slot_k_RANK4_VALUE = RANK4_VALUE
	slot_k_VALUE_HALF = VALUE_HALF
	slot_k_VALUE_INV_LN10 = VALUE_INV_LN10
	slot_k_VALUE_LN10 = VALUE_LN10
	slot_k_VALUE_LOG10_2 = VALUE_LOG10_2
	slot_k_VALUE_LOG2_10 = VALUE_LOG2_10
	slot_k_VALUE_THIRD = VALUE_THIRD
	slot_k_estimatedValueBytes = estimatedValueBytes
	slot_k_fromScientific = fromScientific
	slot_k_validOptionalSign = validOptionalSign
	slot_k_withReciprocal = withReciprocal
	slot_makeInfinity = makeInfinity
	slot_makeNaN = makeNaN
	slot_makeOne = makeOne
	slot_makeRawTrusted = makeRawTrusted
	slot_makeZero = makeZero
	slot_negTrusted = negTrusted
	slot_normalizeValue = normalizeValue
	slot_withApprox = withApprox
	slot_withApproxFrom1 = withApproxFrom1
	slot_withApproxFrom2 = withApproxFrom2
end

-- Parse
local slot_coerce: (Input)->Value
local slot_k_parseString: (string)->Value
local slot_textCache: any
do
	local COORD_1 = slot_COORD_1
	local COORD_2 = slot_COORD_2
	local EMPTY_COORD = slot_EMPTY_COORD
	local FLAG_APPROXIMATE = slot_FLAG_APPROXIMATE
	local FLAG_RECIPROCAL = slot_FLAG_RECIPROCAL
	local LOG10_EXP_LIMIT = slot_LOG10_EXP_LIMIT
	local MAX_PARSE_COORD_LIMBS = slot_MAX_PARSE_COORD_LIMBS
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local MIN_NORMAL = slot_MIN_NORMAL
	local R = slot_R
	local VALID_FLAG_MASK = slot_VALID_FLAG_MASK
	local VALUE_MT = slot_VALUE_MT
	local VALUE_TOKEN = slot_VALUE_TOKEN
	local cloneValue = slot_cloneValue
	local coordCmp = slot_coordCmp
	local coordFromNumber = slot_coordFromNumber
	local fromNumber = slot_fromNumber
	local isApexValue = slot_isApexValue
	local isInf = slot_isInf
	local isNan = slot_isNan
	local __k_SUFFIX_TO_GROUP = slot_k_SUFFIX_TO_GROUP
	local __k_coordCanonicalizeOwned = slot_k_coordCanonicalizeOwned
	local __k_coordDirect = slot_k_coordDirect
	local __k_fromScientific = slot_k_fromScientific
	local makeInfinity = slot_makeInfinity
	local makeNaN = slot_makeNaN
	local makeRawTrusted = slot_makeRawTrusted
	local makeZero = slot_makeZero
	local normalizeValue = slot_normalizeValue
	local policy = slot_policy
	local trim = slot_trim
	local SUFFIX_TO_GROUP = __k_SUFFIX_TO_GROUP
	local coordCanonicalizeOwned = __k_coordCanonicalizeOwned
	local coordDirect = __k_coordDirect
	local fromScientific = __k_fromScientific
	local function parseCoordExact(text: string, dense: boolean?): Coord?
		if text == "_" then return EMPTY_COORD end
		if #text == 0 or sbyte(text,#text) == 44 then return nil end
		if #text == 1 then
			local n = sbyte(text,1)-48
			if n >= 0 and n <= 9 then return coordDirect(n) end
			return nil
		end

		local configuredLimit = policy.limit
		local limit = if configuredLimit == nil then MAX_PARSE_COORD_LIMBS else min(configuredLimit, MAX_PARSE_COORD_LIMBS)
		local count = 0
		local pos = 1
		local length = #text
		local nextStar = sfind(text, "*", 1, true)
		if nextStar and not dense and length <= 48 and not sfind(text,",",1,true) then
			local v = tonumber_(ssub(text,1,nextStar-1))
			local digits = ssub(text,nextStar+1)
			local n = tonumber_(digits)
			if not v or not (v >= 0 and v < HUGE) or not n or #digits > 16 or n < 2 or n > min(configuredLimit or R.cap,R.cap) or tostring_(n) ~= digits or n ~= floor(n) then return nil end
			if n >= 64 and v > 64 and v <= MAX_SAFE_INTEGER and v == floor(v) then return R.view({v,n}) end
			return R.finish({v,n})
		end
		local out: Coord = {}
		local runs = if nextStar and not dense then {} else nil
		if runs then limit = min(configuredLimit or R.cap,R.cap) end

		while pos <= length do
			local comma = sfind(text, ",", pos, true)
			local stop = if comma ~= nil then comma - 1 else length
			if stop < pos then return nil end

			local star = if nextStar and nextStar <= stop then nextStar else nil
			if star then nextStar = sfind(text, "*", stop + 2, true) end

			local numberStop = if star ~= nil then star - 1 else stop
			local n = tonumber_(ssub(text, pos, numberStop))
			if n == nil or isNan(n) or isInf(n) or n < 0 then return nil end

			local repeatCount = 1
			if star ~= nil then
				local digits = ssub(text,star+1,stop)
				if #digits > 16 or not string.match(digits,"^[1-9]%d*$") then return nil end
				local r = tonumber_(digits)
				if r == nil or isNan(r) or isInf(r) or r < 2 or r ~= floor(r) then return nil end
				repeatCount = r
			end

			if count + repeatCount > limit then return nil end
			if runs then
				R.push(runs,n,repeatCount)
				if #runs > 2*R.maxRuns then return parseCoordExact(text,true) end
			elseif repeatCount >= 32 and comma == nil and count <= 32 then
				local filled = tcreate(count + repeatCount, n)
				table.move(out, 1, count, 1, filled)
				out = filled
			elseif repeatCount == 1 then
				out[count + 1] = n
			else
				for i = count + 1, count + repeatCount do out[i] = n end
			end
			count += repeatCount

			if comma == nil then break end
			pos = comma + 1
		end

		if runs then
			local result = R.finish(runs)
			if result and #result <= limit then return result end
			return nil
		end
		if count == 0 then return EMPTY_COORD end
		while count > 0 and out[count] == 0 do
			(out :: {number?})[count] = nil
			count -= 1
		end
		if count == 0 then return EMPTY_COORD end
		if count == 1 then
			if out[1] ~= floor(out[1]) then return nil end
			local direct = coordDirect(out[1])
			if policy.limit ~= nil and #direct > policy.limit then return nil end
			return direct
		end

		if out[count] > MAX_SAFE_INTEGER or out[count] ~= floor(out[count]) then return nil end
		local canonical = coordCanonicalizeOwned(out, count)
		local canonicalLen = #canonical
		if canonicalLen > 0 and canonical[canonicalLen] ~= floor(canonical[canonicalLen]) then return nil end
		if canonicalLen == 1 and canonical[1] ~= floor(canonical[1]) then return nil end
		if policy.limit ~= nil and canonicalLen > policy.limit then return nil end
		return canonical
	end

	local function parseStructuralString(s: string): Value?
		local tag = ssub(s,1,4)
		local v3 = tag == "AP3|"
		if not v3 and tag ~= "AP2|" then return nil end

		local p1 = sfind(s, "|", 5, true)
		if p1 == nil then return makeNaN() end
		local p2 = sfind(s, "|", p1 + 1, true)
		if p2 == nil then return makeNaN() end
		local p3 = sfind(s, "|", p2 + 1, true)
		if p3 == nil then return makeNaN() end
		local p4 = sfind(s, "|", p3 + 1, true)
		if p4 == nil then return makeNaN() end
		local p5 = sfind(s, "|", p4 + 1, true)
		if p5 == nil then return makeNaN() end
		local p6 = sfind(s, "|", p5 + 1, true)
		if p6 == nil then return makeNaN() end

		local sign = tonumber_(ssub(s, 5, p1 - 1))
		local flags = tonumber_(ssub(s, p1 + 1, p2 - 1))
		local mag = tonumber_(ssub(s, p2 + 1, p3 - 1))
		local phase = tonumber_(ssub(s, p3 + 1, p4 - 1))
		if sign == nil or flags == nil or mag == nil or phase == nil then return makeNaN() end
		if sign ~= -1 and sign ~= 0 and sign ~= 1 then return makeNaN() end
		if flags ~= floor(flags) or flags < 0 or flags > VALID_FLAG_MASK then return makeNaN() end
		if isNan(mag) or mag < 0 or isNan(phase) or isInf(phase) or phase < 0 or phase >= 1 then return makeNaN() end

		local layer = parseCoordExact(ssub(s, p4 + 1, p5 - 1))
		-- The compressed coordinate is already validated. Keep the canonical AP3
		-- round-trip check in parseString while avoiding three repeated sanitizations.
		if v3 and layer and R.data[layer] and phase == 0 and sign ~= 0 and mag < HUGE
			and p6 == p5+2 and #s == p6+1 and sbyte(s,p5+1)==61 and sbyte(s,p6+1)==61 then
			return makeRawTrusted(sign,flags,mag,layer,layer,layer,0)
		end
		local r = ssub(s,p5+1,p6-1)
		local h = ssub(s,p6+1)
		local rank = if v3 and r == "=" then layer else parseCoordExact(r)
		local count = if v3 and h == "=" then rank elseif v3 and h == "^" then layer else parseCoordExact(h)
		if layer == nil or rank == nil or count == nil then return makeNaN() end
		if #rank == 0 and (#count > 0 or phase ~= 0) then return makeNaN() end
		if #rank > 0 and (coordCmp(rank,COORD_2) < 0 or (#count == 0 and phase == 0)) then return makeNaN() end
		if #rank == 0 and #layer > 0 and mag > LOG10_EXP_LIMIT and mag < HUGE and sign ~= 0 then
			return makeRawTrusted(sign,flags,mag,layer)
		end

		local out = normalizeValue(makeRawTrusted(sign, flags, mag, layer, rank, count, phase))
		if out.Sign ~= sign or out.Flags ~= flags or out.Mag ~= mag or out.Phase ~= phase
			or out.Layer ~= layer or out.Rank ~= rank or out.Count ~= count then
			return makeNaN()
		end
		return out
	end

	-- Check each thousands group before removing separators. AP2 has its own grammar.
	local function ungroupDecimal(s: string, comma: number): string?
		local first = 1
		local point = false
		for i=1,#s do
			local c = sbyte(s,i)
			if c == 44 then
				if point or i == first or i-first > 3 or i+3 > #s then return nil end
				for j=i+1,i+3 do
					local d = sbyte(s,j)
					if d < 48 or d > 57 then return nil end
				end
				local after = sbyte(s,i+4)
				if after and after >= 48 and after <= 57 then return nil end
				first = i+1
			elseif c == 46 then
				point = true
			elseif c == 69 or c == 101 or c == 43 or c == 45 then
				point,first = false,i+1
			elseif c < 48 or c > 57 then
				if i < comma or sfind(s,",",i,true) then return nil end
				break
			end
		end
		return (sgsub(s,",",""))
	end

	-- Chained scientific notation is right-associated: 1e1e30 = 10^(10^30).
	local function chainedScientific(s: string): Value
		if #s > 4096 then return makeNaN() end
		local parts = string.split(slower(s), "e")
		local n = #parts
		if n > 65 then return makeNaN() end
		local tail = parts[n]
		local exponent = tonumber_(tail)
		if not exponent or abs(exponent) == HUGE or not string.match(tail,"^[+-]?%d+$") then return makeNaN() end
		local value = fromNumber(exponent)
		for i=n-1,1,-1 do
			local head = parts[i]
			local m = tonumber_(head)
			if not m or abs(m) == HUGE or sfind(head,"[^%d.+%-]") then return makeNaN() end
			local power = ApexNum.pow10(value)
			value = if m == 1 then power else ApexNum.mul(m,power)
			if isNan(value.Mag) or (policy.limit ~= nil and #value.Layer > (policy.limit :: number)) then return makeNaN() end
		end
		return value
	end

	local function parseString(text: string): Value
		if typeof_(text) ~= "string" or #text > 100663296 then return makeNaN() end
		local first = sbyte(text, 1)
		if not first then return makeNaN() end
		local s = text
		if first <= 32 or sbyte(s, #s) <= 32 then
			s = trim(s)
			first = sbyte(s, 1)
			if not first then return makeNaN() end
		end
		if first == 123 then return R.numericRow(s) end
		if first == 65 then
			local x = parseStructuralString(s)
			if not x then return makeNaN() end
			if sbyte(s,3) == 51 then
				if x.Sign == 0 or not (x.Mag < HUGE) or (x.Flags == 0 and #x.Layer == 0 and #x.Rank == 0) then return makeNaN() end
				if R.write(x) ~= s then return makeNaN() end
			end
			return x
		end
		local comma = sfind(s,",",1,true)
		if comma then
			local clean = ungroupDecimal(s,comma)
			if not clean then return makeNaN() end
			s = clean
		end
		local start = if first == 45 or first == 43 then 2 else 1
		local lead = if start == 1 then first else sbyte(s, 2)
		if not lead then return makeNaN() end
		if lead == 69 or lead == 101 then
			local pos = start + 1
			while pos <= #s do
				local c = sbyte(s, pos)
				if c ~= 69 and c ~= 101 then break end
				pos += 1
			end
			local tail = ssub(s, pos)
			local top = tonumber_(tail)
			if top == nil or not (abs(top) < HUGE) or sfind(tail,"%s") or sfind(tail,"^[+-]?0[xX]") then return makeNaN() end
			local sign = if first == 45 then -1 else 1
			if top < 0 then
				if pos ~= start + 1 then return makeNaN() end
				return fromScientific(sign, top)
			end
			return normalizeValue(makeRawTrusted(sign, 0, top, coordFromNumber(pos-start), EMPTY_COORD, EMPTY_COORD))
		end
		if lead == 73 or lead == 105 then
			local lower = slower(ssub(s,start))
			if lower == "inf" or lower == "infinity" then return makeInfinity(if first == 45 then -1 else 1) end
			return makeNaN()
		end
		if lead ~= 46 and (lead < 48 or lead > 57) then return makeNaN() end
		if sfind(s,"%s") or sfind(s,"^[+-]?0[xX]") then return makeNaN() end
		local last = sbyte(s,#s)
		if last >= 48 and last <= 57 then
			local direct = tonumber_(s)
			if direct and abs(direct) >= 1e-15 and abs(direct) <= MAX_SAFE_INTEGER then return fromNumber(direct) end
		end
		if last >= 65 and last <= 122 then
			local pos = #s
			while pos > start do
				local b = sbyte(s,pos-1)
				if b < 65 or b > 122 then break end
				pos -= 1
			end
			local suffix = ssub(s,pos)
			local group = SUFFIX_TO_GROUP[suffix] or (ApexNum :: any).suffixIndex(suffix)
			if group then
				local man = tonumber_(ssub(s,1,pos-1))
				if man then return fromScientific(man,group*3) end
			end
		end
		local e = sfind(s,"e",1,true) or sfind(s,"E",1,true)
		if e and e > start and e < #s then
			local head = ssub(s,1,e-1)
			local man = tonumber_(head)
			if man and not sfind(head,"E",1,true) then
				local exponent = ssub(s,e+1)
				local power = tonumber_(exponent)
				if power and abs(power) < HUGE and string.match(exponent,"^[+-]?%d+$") then
					if abs(man) < HUGE and (man ~= 0 or #s < 309) then return fromScientific(man,power) end
				end
			end
			if sfind(s,"[eE]",e+1) or sfind(head,"E",1,true) then return chainedScientific(s) end
		end
		local direct = tonumber_(s)
		if #s >= 309 and (direct == nil or abs(direct) < MIN_NORMAL or abs(direct) == HUGE) then
			-- Recover the significant digits before converting an oversized decimal to a double.
			local body,exp = s,0
			if e then
				local tail = ssub(s,e+1)
				local k = tonumber_(tail)
				if not k or not (abs(k) < HUGE) or not string.match(tail,"^[+-]?%d+$") then return makeNaN() end
				body,exp = ssub(s,1,e-1),k
			end
			local digits = ssub(body,start)
			if sfind(digits,"[^%d.]") or not sfind(digits,"%d") then return makeNaN() end
			local point = sfind(digits,".",1,true)
			local whole = if point then point-1 else #digits
			if point and sfind(digits,".",point+1,true) then return makeNaN() end
			if point then digits = ssub(digits,1,point-1)..ssub(digits,point+1) end
			local pos = sfind(digits,"[1-9]")
			if not pos then return makeZero() end
			local m = tonumber_(ssub(digits,pos,pos).."."..ssub(digits,pos+1,pos+18))
			if m then return fromScientific(if first == 45 then -m else m,exp+whole-pos) end
		end
		if direct and abs(direct) < HUGE then return fromNumber(direct) end
		return makeNaN()
	end

	local function coerce(value: Input): Value
		local kind = typeof_(value)
		if kind == "table" then
			local t = value :: any
			if t.__ApexToken == VALUE_TOKEN then return t :: Value end
			return makeNaN()
		end
		if kind == "number" then return fromNumber(value :: number) end
		if kind == "string" then return parseString(value :: string) end
		return makeNaN()
	end

	function ApexNum.new(value: Input?, exponent: number?): Value
		if value == nil then
			if exponent ~= nil then return makeNaN() end
			return makeZero()
		end

		local kind = typeof_(value)
		if exponent ~= nil then
			if kind ~= "number" or typeof_(exponent) ~= "number" then return makeNaN() end
			-- Scientific input is always normalized by fromScientific(). For example
			-- new(1097, 294) == new(1.097, 297), never a preserved "1097e294" form.
			return fromScientific(value :: number, exponent)
		end

		if kind == "number" then return fromNumber(value :: number) end
		if kind == "string" then return parseString(value :: string) end
		if kind == "table" and isApexValue(value) then return cloneValue(value :: Value) end
		return makeNaN()
	end

	ApexNum.fromNumber = fromNumber
	ApexNum.fromScientific = fromScientific
	-- Admit only consecutive repeats. Single-use strings never allocate a cache entry.
	local textCache = {last = "", value = nil :: Value?, decimal = "", number = 0, limit = nil :: number?}
	function textCache.read(text: string, borrow: boolean): Value
		if typeof_(text) ~= "string" or #text > 100663296 then return makeNaN() end
		if #text > 4096 or (#text > 96 and sbyte(text,1) ~= 65) then return parseString(text) end
		local repeated = textCache.last == text and textCache.limit == policy.limit
		if repeated then
			local found = textCache.value
			if found then return if borrow then found else cloneValue(found) end
		else
			textCache.last,textCache.limit = text,policy.limit
			textCache.value = nil
		end
		local x = parseString(text)
		if repeated and x.Mag == x.Mag and (#x.Layer+#x.Rank+#x.Count <= 4096 or #text <= 512) then
			textCache.value = x
			if not borrow then return cloneValue(x) end
		end
		return x
	end

	-- Split a large scientific exponent before native conversion can overflow or underflow.
	function textCache.scientific(value: string, e: number): Value?
		local power = ssub(value,e+1)
		local ex = tonumber_(power)
		if not ex or not (math.abs(ex) > 308 and math.abs(ex) < HUGE) or not string.match(power,"^[+-]?%d+$") then return nil end
		local head = ssub(value,1,e-1)
		local m = tonumber_(head)
		if not m or not (math.abs(m) < HUGE) or string.find(head,"[^%d.+%-]") then return nil end
		textCache.last,textCache.value,textCache.limit = value,nil,policy.limit
		if math.abs(m) >= 1 and math.abs(m) < 1e6 and math.abs(ex) > 330 then
			local sign = if m < 0 then -1 else 1
			m = math.abs(m)
			local shift = if m < 10 then 0 elseif m < 100 then 1 elseif m < 1000 then 2 elseif m < 10000 then 3 elseif m < 100000 then 4 else 5
			local normalized = m / (10 ^ shift)
			local lg = (ex+shift) + math.log10(normalized)
			local flags = if normalized == 1 and math.abs(lg) <= MAX_SAFE_INTEGER then 0 else FLAG_APPROXIMATE
			return (setmetatable({__ApexToken = VALUE_TOKEN, Sign = sign, Mag = math.abs(lg), Flags = if lg < 0 then flags+FLAG_RECIPROCAL else flags, Layer = COORD_1, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0},VALUE_MT) :: any) :: Value
		end
		return fromScientific(m,ex)
	end

	function ApexNum.fromString(value: string): Value | Row | NestedHyper | Expression | OperatorProgram
		if value == textCache.decimal and value ~= "" then return fromNumber(textCache.number) end
		if textCache.last == value and textCache.value and textCache.limit == policy.limit then return cloneValue(textCache.value) end
		if type(value) ~= "string" or #value > 100663296 then return makeNaN() end
		local first = string.byte(value,1)
		if first and first <= 32 then value = trim(value); first = sbyte(value,1) end
		if first == 79 and ssub(value,1,4) == "OP1:" then
			return ApexNum.Adaptive.Operators.decode(value) or makeNaN()
		end
		if first == 65 and (ssub(value,1,4) == "AX1;" or ssub(value,1,4) == "AX2;" or ssub(value,1,4) == "AX3;") then
			return (ApexNum :: any).Adaptive.decode(value) or makeNaN()
		end
		if first == 123 or first == 66 then return R.readExpression(trim(value)) end
		if first and first >= 43 and first <= 57 then
			if (first == 48 or first == 43 or first == 45) and string.find(value,"^[+-]?0[xX]") then return makeNaN() end
			local n = tonumber(value)
			if (not n or math.abs(n)>MAX_SAFE_INTEGER or math.abs(n)<1) and #value >= 5 and #value <= 96 and value ~= textCache.last then
				local e = string.find(value,"e",1,true)
				if e and #value-e >= 3 then
					local x = textCache.scientific(value,e)
					if x then return x end
				end
			end
			if n and math.abs(n) >= 1 and math.abs(n) <= MAX_SAFE_INTEGER then
				if #value <= 96 then textCache.decimal,textCache.number = value,n end
				return (setmetatable({__ApexToken = VALUE_TOKEN, Sign = if n < 0 then -1 else 1, Mag = math.abs(n), Flags = 0, Layer = EMPTY_COORD, Rank = EMPTY_COORD, Count = EMPTY_COORD, Phase = 0},VALUE_MT) :: any) :: Value
			end
			if n and #value <= 96 and math.abs(n) < HUGE and (math.abs(n) >= 1e-15 and math.abs(n) < 1 or not string.find(value,"e",1,true) and not string.find(value,"E",1,true)) then
				textCache.decimal,textCache.number = value,n
				return fromNumber(n)
			end
		end
		return textCache.read(value, false)
	end
	slot_coerce = coerce
	slot_k_parseString = parseString
	slot_textCache = textCache
end

-- Construct
local slot_k_scalarToCoord: (Value)->(Coord?,boolean)
do
	local COORD_2 = slot_COORD_2
	local EMPTY_COORD = slot_EMPTY_COORD
	local FLAG_APPROXIMATE = slot_FLAG_APPROXIMATE
	local LOG10_EXP_LIMIT = slot_LOG10_EXP_LIMIT
	local MAX_PARSE_COORD_LIMBS = slot_MAX_PARSE_COORD_LIMBS
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local R = slot_R
	local cloneValue = slot_cloneValue
	local coerce = slot_coerce
	local coordCmp = slot_coordCmp
	local coordFromNumber = slot_coordFromNumber
	local coordIsZero = slot_coordIsZero
	local fromNumber = slot_fromNumber
	local hasHyperTrusted = slot_hasHyperTrusted
	local isApproximateTrusted = slot_isApproximateTrusted
	local isInf = slot_isInf
	local isNan = slot_isNan
	local isReciprocalTrusted = slot_isReciprocalTrusted
	local __k_coordCanonicalizeOwned = slot_k_coordCanonicalizeOwned
	local __k_coordPrepend = slot_k_coordPrepend
	local __k_validOptionalSign = slot_k_validOptionalSign
	local limbCache = slot_limbCache
	local makeInfinity = slot_makeInfinity
	local makeNaN = slot_makeNaN
	local makeRawTrusted = slot_makeRawTrusted
	local normalizeValue = slot_normalizeValue
	local policy = slot_policy
	local coordCanonicalizeOwned = __k_coordCanonicalizeOwned
	local coordPrepend = __k_coordPrepend
	local validOptionalSign = __k_validOptionalSign
	function ApexNum.fromLayer(layer: number, magnitude: number, sign: number?): Value
		if not validOptionalSign(sign) or isNan(layer) or layer < 0 or layer ~= floor(layer) or isInf(layer)
			or isNan(magnitude) or magnitude < 0 then
			return makeNaN()
		end
		local coord = coordFromNumber(layer)
		if policy.limit ~= nil and #coord > policy.limit then return makeNaN() end
		local flags = if layer > MAX_SAFE_INTEGER then FLAG_APPROXIMATE else 0
		return normalizeValue(makeRawTrusted(sign or 1, flags, magnitude, coord, EMPTY_COORD, EMPTY_COORD))
	end

	function ApexNum.fromRecursiveLayer(limbs: Coord, magnitude: number?, sign: number?): Value
		if not validOptionalSign(sign) then return makeNaN() end
		local c, flags = limbCache.read(limbs)
		if c == nil then return makeNaN() end

		local m = magnitude or 10
		if isNan(m) or m < 0 then return makeNaN() end
		if flags == nil then
			flags = if #c == 2 and c[1] ~= floor(c[1]) then FLAG_APPROXIMATE else 0
		end
		if #c > 0 and m > LOG10_EXP_LIMIT and m < HUGE and sign ~= 0 then
			return makeRawTrusted(sign or 1,flags,m,c)
		end
		return normalizeValue(makeRawTrusted(sign or 1, flags, m, c, EMPTY_COORD, EMPTY_COORD))
	end

	-- Convert a positive non-hyper ApexNum scalar into a recursive coordinate.
	-- A value E(layerCoord)(mag) becomes coord {mag, ...layerCoordLimbs}.
	local function scalarToCoord(x: Value): (Coord?, boolean)
		if x.Sign <= 0 or isReciprocalTrusted(x) or hasHyperTrusted(x) then return nil, false end
		local mag = x.Mag
		if isNan(mag) or mag == HUGE then return nil, false end
		local layer = x.Layer
		if coordIsZero(layer) then
			if mag ~= floor(mag) then return nil, false end
			return coordFromNumber(mag), isApproximateTrusted(x) or mag > MAX_SAFE_INTEGER
		end
		if mag < 0 or mag ~= floor(mag) then return nil, false end
		return coordPrepend(mag, layer), true
	end

	function ApexNum.fromLayerValue(layerValue: Input, magnitude: number?, sign: number?): Value
		if not validOptionalSign(sign) then return makeNaN() end
		local layerScalar = coerce(layerValue)
		if layerScalar.Sign == 0 then
			local m = magnitude or 10
			if isNan(m) or m < 0 then return makeNaN() end
			return fromNumber((sign or 1) * m)
		end
		local c, approximate = scalarToCoord(layerScalar)
		if c == nil then return makeNaN() end
		if policy.limit ~= nil and #c > policy.limit then return makeNaN() end
		local m = magnitude or 10
		if isNan(m) or m < 0 then return makeNaN() end
		local flags = if approximate then FLAG_APPROXIMATE else 0
		return normalizeValue(makeRawTrusted(if (sign or 1) < 0 then -1 else 1, flags, m, c, EMPTY_COORD, EMPTY_COORD))
	end

	function ApexNum.promote(value: Input, magnitude: number?): Value
		return ApexNum.fromLayerValue(value, magnitude or 10, 1)
	end

	function ApexNum.promoteMany(value: Input, timesValue: number, magnitude: number?): Value
		if typeof_(timesValue) ~= "number" or isNan(timesValue) or isInf(timesValue)
			or timesValue < 0 or timesValue ~= floor(timesValue) then
			return makeNaN()
		end
		local times = timesValue
		if times == 0 then return cloneValue(coerce(value)) end

		local source = coerce(value)
		local baseCoord, approximate = scalarToCoord(source)
		if baseCoord == nil then return makeNaN() end

		local m = magnitude or 10
		if isNan(m) or m <= 0 then return makeNaN() end

		if times > R.cap+1 then return makeNaN() end
		local newLength = #baseCoord + (times - 1)
		if newLength > 63 and (#baseCoord <= 4096 or R.data[baseCoord]) then
			if m == HUGE or newLength > min(policy.limit or R.cap,R.cap) then return makeNaN() end
			local joined = R.join(m,times-1,baseCoord,0)
			if not joined then return makeNaN() end
			return normalizeValue(makeRawTrusted(1,if approximate or times > 1 then FLAG_APPROXIMATE else 0,m,joined,EMPTY_COORD,EMPTY_COORD))
		end
		if newLength > MAX_PARSE_COORD_LIMBS or (policy.limit ~= nil and newLength > policy.limit) then
			return makeNaN()
		end

		local coord: Coord = tcreate(newLength, m)
		table.move(baseCoord, 1, #baseCoord, times, coord)
		coord = coordCanonicalizeOwned(coord, newLength)

		local flags = if approximate or times > 1 then FLAG_APPROXIMATE else 0
		return normalizeValue(makeRawTrusted(1, flags, m, coord, EMPTY_COORD, EMPTY_COORD))
	end

	function ApexNum.fromRecursiveHierarchy(rankLimbs: Coord, countLimbs: Coord, layerLimbs: Coord?, magnitude: number?, sign: number?): Value
		if not validOptionalSign(sign) then return makeNaN() end
		if rawequal(rankLimbs,countLimbs) and rawequal(rankLimbs,layerLimbs) and R.data[rankLimbs] then
			local m = magnitude or 10
			if (policy.limit and #rankLimbs > policy.limit) or not (m > 0) then return makeNaN() end
			if m == HUGE then return makeInfinity(sign or 1) end
			return makeRawTrusted(sign or 1,FLAG_APPROXIMATE,m,rankLimbs,rankLimbs,rankLimbs)
		end
		local rank = limbCache.read(rankLimbs)
		local count = if rawequal(rankLimbs,countLimbs) then rank else limbCache.read(countLimbs)
		local layer = if not layerLimbs then EMPTY_COORD elseif rawequal(layerLimbs,rankLimbs) then rank elseif rawequal(layerLimbs,countLimbs) then count else limbCache.read(layerLimbs)
		if rank == nil or count == nil or layer == nil then return makeNaN() end
		if #rank == 0 or #count == 0 or coordCmp(rank, COORD_2) < 0 then return makeNaN() end

		local mag = magnitude or 10
		if isNan(mag) or mag <= 0 then return makeNaN() end
		return normalizeValue(makeRawTrusted(sign or 1, FLAG_APPROXIMATE, mag, layer, rank, count))
	end

	function ApexNum.fromContinuousHierarchy(rankLimbs: Coord, countLimbs: Coord, phase: number, layerLimbs: Coord?, magnitude: number?, sign: number?): Value
		if not validOptionalSign(sign) or typeof_(phase) ~= "number" or isNan(phase) or isInf(phase) or phase < 0 or phase >= 1 then
			return makeNaN()
		end
		local rank = limbCache.read(rankLimbs)
		local count = limbCache.read(countLimbs)
		local layer = limbCache.read(layerLimbs or EMPTY_COORD)
		if rank == nil or count == nil or layer == nil or #rank == 0 or coordCmp(rank, COORD_2) < 0 then return makeNaN() end
		if #count == 0 and phase == 0 then return makeNaN() end
		local mag = magnitude or 10
		if isNan(mag) or mag <= 0 then return makeNaN() end
		return normalizeValue(makeRawTrusted(sign or 1, FLAG_APPROXIMATE, mag, layer, rank, count, phase))
	end
	slot_k_scalarToCoord = scalarToCoord
end

-- Inspect
do
	local NESTED_HYPER_TOKEN = slot_NESTED_HYPER_TOKEN
	local R = slot_R
	local VALUE_MT = slot_VALUE_MT
	local VALUE_TOKEN = slot_VALUE_TOKEN
	local cloneValue = slot_cloneValue
	local coerce = slot_coerce
	local fromNumber = slot_fromNumber
	local hasHyperTrusted = slot_hasHyperTrusted
	local isApexValue = slot_isApexValue
	local isApproximateTrusted = slot_isApproximateTrusted
	local isInf = slot_isInf
	local isNan = slot_isNan
	local isNestedHyperValue = slot_isNestedHyperValue
	local isReciprocalTrusted = slot_isReciprocalTrusted
	local __k_estimatedValueBytes = slot_k_estimatedValueBytes
	local estimatedValueBytes = __k_estimatedValueBytes
	-- Predicates / table storage ----------------------------------------------------

	function ApexNum.isApexNum(value: any): boolean
		if typeof_(value) ~= "table" then return false end
		local t = value :: any
		return t.__ApexToken == VALUE_TOKEN and getmetatable(t) == VALUE_MT
	end

	function ApexNum.isNaN(value: any): boolean
		local kind = typeof_(value)
		if kind == "string" then
			if string.find(value,"^%s*{") then return ApexNum.BEAF.parse(value) == nil end
			return ApexNum.isNaN(ApexNum.fromString(value))
		end
		if kind == "number" then return isNan(value :: number) end
		if kind == "table" then
			local t = value :: any
			if t.__ApexToken == VALUE_TOKEN then return isNan(t.Mag) end
			if t.Length and R.isRow(t) then return false end
			local adaptive=(ApexNum :: any).Adaptive
			if adaptive and adaptive.Operators and adaptive.Operators.isProgram(t) then return false end
			if t.__ApexToken ~= VALUE_TOKEN and t.Op and (ApexNum :: any).Adaptive.isExpression(t) then return false end
			if t.__ApexNestedHyper == true and t.__ApexNestedToken == NESTED_HYPER_TOKEN then return false end
		end
		return isNan(coerce(value :: any).Mag)
	end

	function ApexNum.isFinite(value: any): boolean
		local kind = typeof_(value)
		if kind == "string" then
			if string.find(value,"^%s*{") then return ApexNum.BEAF.parse(value) ~= nil end
			return ApexNum.isFinite(ApexNum.fromString(value))
		end
		if kind == "number" then
			local n = value :: number
			return not isNan(n) and not isInf(n)
		end
		if kind == "table" then
			local t = value :: any
			if t.__ApexToken == VALUE_TOKEN then
				local m = t.Mag
				return not isNan(m) and m ~= HUGE
			end
			if t.Length and R.isRow(t) then return true end
			local adaptive=(ApexNum :: any).Adaptive
			if adaptive and adaptive.Operators and adaptive.Operators.isProgram(t) then return true end
			if t.__ApexToken ~= VALUE_TOKEN and t.Op and (ApexNum :: any).Adaptive.isExpression(t) then
				if t.Op == "calc" then return R.provenFinite(t) end
				return t.Op ~= "run" and t.Op ~= "join"
			end
			if t.__ApexNestedHyper == true and t.__ApexNestedToken == NESTED_HYPER_TOKEN then return true end
		end
		local m = coerce(value :: any).Mag
		return not isNan(m) and m ~= HUGE
	end

	function ApexNum.isZero(value: any): boolean
		if type(value) == "table" and value.Length and R.isRow(value) then return false end
		if type(value) == "string" and string.find(value,"^%s*{") then return false end
		if typeof_(value) == "number" then return (value :: number) == 0 end
		if isApexValue(value) then return (value :: Value).Sign == 0 end
		return coerce(value :: Input).Sign == 0
	end

	function ApexNum.isPositive(value: any): boolean
		if type(value) == "table" and value.Length and R.isRow(value) then return true end
		if type(value) == "string" and string.find(value,"^%s*{") then return ApexNum.BEAF.parse(value) ~= nil end
		if typeof_(value) == "number" then
			local n = value :: number
			return not isNan(n) and n > 0
		end
		local x = if isApexValue(value) then value :: Value else coerce(value :: Input)
		return not isNan(x.Mag) and x.Sign > 0
	end

	function ApexNum.isNegative(value: Input): boolean
		if typeof_(value) == "number" then
			local n = value :: number
			return not isNan(n) and n < 0
		end
		local x = if isApexValue(value) then value :: Value else coerce(value)
		return not isNan(x.Mag) and x.Sign < 0
	end

	function ApexNum.isInfinity(value: NestedInput): boolean
		if type(value) == "table" and (value :: any).__ApexToken ~= VALUE_TOKEN and (isNestedHyperValue(value) or R.isRow(value)) then return false end
		if typeof_(value) == "number" then return isInf(value :: number) end
		if isApexValue(value) then return (value :: Value).Mag == HUGE end
		return coerce(value :: Input).Mag == HUGE
	end

	function ApexNum.isApproximate(value: Input): boolean
		if typeof_(value) == "number" then return false end
		local x = if isApexValue(value) then value :: Value else coerce(value)
		return isApproximateTrusted(x)
	end

	function ApexNum.isReciprocal(value: Input): boolean
		if typeof_(value) == "number" then
			local n = abs(value :: number)
			return n > 0 and n < 1
		end
		local x = if isApexValue(value) then value :: Value else coerce(value)
		return isReciprocalTrusted(x)
	end

	function ApexNum.hasHyper(value: any): boolean
		if typeof_(value) == "table" then
			local t = value :: any
			if t.__ApexToken == VALUE_TOKEN then return hasHyperTrusted(t :: Value) end
			if t.__ApexNestedHyper == true and t.__ApexNestedToken == NESTED_HYPER_TOKEN then return true end
		end
		if typeof_(value) == "string" then return hasHyperTrusted(coerce(value :: any)) end
		return false
	end

	function ApexNum.clone(value: Input): Value
		if typeof_(value) == "number" then return fromNumber(value :: number) end
		if isApexValue(value) then return cloneValue(value :: Value) end
		return cloneValue(coerce(value))
	end

	function ApexNum.estimatedBytes(value: Input): number
		return estimatedValueBytes(coerce(value))
	end

	function ApexNum.coordinateLimbs(value: Input): (number, number, number)
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		return #x.Layer, #x.Rank, #x.Count
	end

	function ApexNum.totalCoordinateLimbs(value: Input): number
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		return #x.Layer + #x.Rank + #x.Count
	end

end

-- Compare
local slot_absCmp: (Value,Value)->number
local slot_cmpTrusted: (Value,Value)->number
local slot_k_coreCmp: (Value,Value)->number
local slot_sameAbsCore: (Value,Value)->boolean
local slot_sameCore: (Value,Value)->boolean
do
	local EMPTY_COORD = slot_EMPTY_COORD
	local EXP_LIMIT = slot_EXP_LIMIT
	local FLAG_RECIPROCAL = slot_FLAG_RECIPROCAL
	local MAX_NATIVE_EXP = slot_MAX_NATIVE_EXP
	local VALUE_TOKEN = slot_VALUE_TOKEN
	local absTrusted = slot_absTrusted
	local cloneValue = slot_cloneValue
	local coerce = slot_coerce
	local coordCmp = slot_coordCmp
	local fromNumber = slot_fromNumber
	local isApexValue = slot_isApexValue
	local isNan = slot_isNan
	local isReciprocalTrusted = slot_isReciprocalTrusted
	local makeNaN = slot_makeNaN
	local negTrusted = slot_negTrusted
	local function coreCmp(a: Value, b: Value): number
		-- Infinity is a numeric terminal value, not an ordinary direct-magnitude
		-- member of the hierarchy. It must dominate every finite absolute value.
		if a.Mag == HUGE then return if b.Mag == HUGE then 0 else 1 end
		if b.Mag == HUGE then return -1 end

		local c = coordCmp(a.Rank, b.Rank)
		if c ~= 0 then return c end
		c = coordCmp(a.Count, b.Count)
		if c ~= 0 then return c end
		if a.Phase ~= b.Phase then return if a.Phase > b.Phase then 1 else -1 end
		-- Adjacent exponential layers overlap near the ordinary compression
		-- cutoff, including layer zero's last exactly representable safe integers.
		if a.Layer ~= b.Layer and #a.Layer <= 1 and #b.Layer <= 1 then
			local al = if #a.Layer == 0 then 0 else a.Layer[1]
			local bl = if #b.Layer == 0 then 0 else b.Layer[1]
			local lower,higher,order = a,b,1
			if al > bl then lower,higher,order = b,a,-1 end
			if lower.Mag >= EXP_LIMIT and abs(al-bl) == 1 and higher.Mag <= MAX_NATIVE_EXP then
				local expanded = if higher.Mag == MAX_NATIVE_EXP then 1.7976931348623157e308 else 10^higher.Mag
				if lower.Mag == expanded then return 0 end
				return if lower.Mag > expanded then order else -order
			end
		end
		c = coordCmp(a.Layer, b.Layer)
		if c ~= 0 then return c end
		local am = a.Mag
		local bm = b.Mag
		if am == bm then return 0 end
		return if am > bm then 1 else -1
	end

	local function absCmp(a: Value, b: Value): number
		local ar = isReciprocalTrusted(a)
		local br = isReciprocalTrusted(b)
		if ar ~= br then return if ar then -1 else 1 end
		local c = coreCmp(a, b)
		return if ar then -c else c
	end

	local function cmpTrusted(a: Value, b: Value): number
		if isNan(a.Mag) or isNan(b.Mag) then return 0/0 end
		local as = a.Sign
		local bs = b.Sign
		if as ~= bs then return if as > bs then 1 else -1 end
		if as == 0 then return 0 end
		if a.Flags == 0 and b.Flags == 0 and #a.Layer == 0 and #b.Layer == 0 and #a.Rank == 0 and #b.Rank == 0 then
			return if a.Mag == b.Mag then 0 elseif a.Mag > b.Mag then as else -as
		end
		if a.Layer == b.Layer and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD then
			local ar,br = band(a.Flags,FLAG_RECIPROCAL),band(b.Flags,FLAG_RECIPROCAL)
			if ar ~= br then return if ar ~= 0 then -as else as end
			if a.Mag == b.Mag then return 0 end
			return if (a.Mag > b.Mag) == (ar == 0) then as else -as
		end
		local c = absCmp(a, b)
		return if as < 0 then -c else c
	end

	local function sameCore(a: Value, b: Value): boolean
		if a == b then return true end
		if a.Sign ~= b.Sign or isReciprocalTrusted(a) ~= isReciprocalTrusted(b) or a.Phase ~= b.Phase then return false end
		return coreCmp(a,b) == 0
	end

	local function sameAbsCore(a: Value, b: Value): boolean
		if isReciprocalTrusted(a) ~= isReciprocalTrusted(b) or a.Phase ~= b.Phase then return false end
		return coreCmp(a,b) == 0
	end

	-- Use structural ordering for boxed reciprocals. Inverting twice can erase one ULP.
	local function compareInputs(a: Input, b: Input): number
		if type(a) == "number" and type(b) == "number" then
			if a == b then return 0 end
			if a > b then return 1 end
			return if a < b then -1 else 0/0
		end
		local x = if type(a) == "table" and a.__ApexToken == VALUE_TOKEN then a else coerce(a)
		local y = if type(b) == "table" and b.__ApexToken == VALUE_TOKEN then b else coerce(b)
		if x == y then return if x.Mag == x.Mag then 0 else 0/0 end
		if x.Flags == 0 and y.Flags == 0 and x.Layer == EMPTY_COORD and y.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and y.Rank == EMPTY_COORD then
			local m,n = x.Sign*x.Mag,y.Sign*y.Mag
			if m == n then return 0 end
			if m > n then return 1 end
			return if m < n then -1 else 0/0
		end
		return cmpTrusted(x,y)
	end
	ApexNum.cmp = compareInputs
	function ApexNum.eq(a: Input,b: Input): boolean return compareInputs(a,b) == 0 end
	function ApexNum.neq(a: Input,b: Input): boolean return compareInputs(a,b) ~= 0 end
	function ApexNum.lt(a: Input,b: Input): boolean return compareInputs(a,b) < 0 end
	function ApexNum.lte(a: Input,b: Input): boolean return compareInputs(a,b) <= 0 end
	function ApexNum.gt(a: Input,b: Input): boolean return compareInputs(a,b) > 0 end
	function ApexNum.gte(a: Input,b: Input): boolean return compareInputs(a,b) >= 0 end

	function ApexNum.min(a: Input, b: Input): Value
		if a == b and isApexValue(a) then return cloneValue(a :: Value) end
		if type(a) == "number" and type(b) == "number" then
			local x = a :: number
			local y = b :: number
			if isNan(x) or isNan(y) then return makeNaN() end
			return fromNumber(if x <= y then x else y)
		end
		local x = if isApexValue(a) then a :: Value else coerce(a)
		local y = if isApexValue(b) then b :: Value else coerce(b)
		if isNan(x.Mag) or isNan(y.Mag) then return makeNaN() end
		return cloneValue(if cmpTrusted(x, y) <= 0 then x else y)
	end

	function ApexNum.max(a: Input, b: Input): Value
		if a == b and isApexValue(a) then return cloneValue(a :: Value) end
		if type(a) == "number" and type(b) == "number" then
			local x = a :: number
			local y = b :: number
			if isNan(x) or isNan(y) then return makeNaN() end
			return fromNumber(if x >= y then x else y)
		end
		local x = if isApexValue(a) then a :: Value else coerce(a)
		local y = if isApexValue(b) then b :: Value else coerce(b)
		if isNan(x.Mag) or isNan(y.Mag) then return makeNaN() end
		return cloneValue(if cmpTrusted(x, y) >= 0 then x else y)
	end

	function ApexNum.abs(value: Input): Value
		if typeof_(value) == "number" then return fromNumber(abs(value :: number)) end
		if isApexValue(value) then return absTrusted(value :: Value) end
		return absTrusted(coerce(value))
	end

	function ApexNum.neg(value: Input): Value
		if typeof_(value) == "number" then return fromNumber(-(value :: number)) end
		if isApexValue(value) then return negTrusted(value :: Value) end
		return negTrusted(coerce(value))
	end
	slot_absCmp = absCmp
	slot_cmpTrusted = cmpTrusted
	slot_k_coreCmp = coreCmp
	slot_sameAbsCore = sameAbsCore
	slot_sameCore = sameCore
end

-- Logarithms
local slot_k_nativeScientificParts: (number)->(number,number)
local slot_log10AbsTrusted: (Value)->Value
local slot_recipTrustedValue: (Value)->Value
local slot_toFiniteNumberOrNil: (Value)->number?
do
	local COORD_1 = slot_COORD_1
	local COORD_2 = slot_COORD_2
	local EMPTY_COORD = slot_EMPTY_COORD
	local EXP_LIMIT = slot_EXP_LIMIT
	local FLAG_APPROXIMATE = slot_FLAG_APPROXIMATE
	local FLAG_RECIPROCAL = slot_FLAG_RECIPROCAL
	local MAX_NATIVE_EXP = slot_MAX_NATIVE_EXP
	local MIN_NORMAL = slot_MIN_NORMAL
	local VALUE_TOKEN = slot_VALUE_TOKEN
	local coerce = slot_coerce
	local coordCmp = slot_coordCmp
	local coordIsZero = slot_coordIsZero
	local coordToNumber = slot_coordToNumber
	local fromNumber = slot_fromNumber
	local hasHyperTrusted = slot_hasHyperTrusted
	local isApexValue = slot_isApexValue
	local isApproximateTrusted = slot_isApproximateTrusted
	local isInf = slot_isInf
	local isNan = slot_isNan
	local isReciprocalTrusted = slot_isReciprocalTrusted
	local __k_coordSubOne = slot_k_coordSubOne
	local __k_withReciprocal = slot_k_withReciprocal
	local makeInfinity = slot_makeInfinity
	local makeNaN = slot_makeNaN
	local makeRawTrusted = slot_makeRawTrusted
	local makeZero = slot_makeZero
	local negTrusted = slot_negTrusted
	local normalizeValue = slot_normalizeValue
	local withApprox = slot_withApprox
	local coordSubOne = __k_coordSubOne
	local withReciprocal = __k_withReciprocal
	local function recipTrustedValue(x: Value): Value
		if isNan(x.Mag) then return makeNaN() end
		if x.Sign == 0 then return makeInfinity(1) end
		if x.Mag == HUGE then return makeZero() end
		if #x.Rank == 0 and (#x.Layer ~= 0 or x.Mag ~= 1) then
			return makeRawTrusted(x.Sign,bit32.bxor(x.Flags,FLAG_RECIPROCAL),x.Mag,x.Layer,x.Rank,x.Count,x.Phase)
		end
		return normalizeValue(withReciprocal(x, not isReciprocalTrusted(x)))
	end

	function ApexNum.recip(value: Input): Value
		if typeof_(value) == "number" then
			local n = value :: number
			if n == 0 then return makeInfinity(1) end
			local inverse = 1 / n
			if abs(inverse) == HUGE or (abs(inverse) < MIN_NORMAL and abs(n) < HUGE) then return recipTrustedValue(fromNumber(n)) end
			return fromNumber(inverse)
		end
		if isApexValue(value) then return recipTrustedValue(value :: Value) end
		return recipTrustedValue(coerce(value))
	end

	local function toFiniteNumberOrNil(x: Value): number?
		local mag = x.Mag
		if #x.Layer == 0 and #x.Rank == 0 and mag < HUGE then
			if x.Flags == 0 then return x.Sign * mag end
			return x.Sign * (if band(x.Flags,FLAG_RECIPROCAL) ~= 0 then 1 / mag else mag)
		end
		if isNan(mag) or mag == HUGE or hasHyperTrusted(x) then return nil end
		local layer = x.Layer
		local ln = coordToNumber(layer)
		if ln == nil or ln ~= floor(ln) or ln > 64 then return nil end

		local reciprocal = isReciprocalTrusted(x)
		local result: number

		if reciprocal then
			-- Do not construct an overflowing denominator and invert it afterward.
			-- One-layer reciprocals can directly evaluate 10^-mag, preserving native
			-- subnormals down to the f64 floor instead of spuriously returning zero.
			if ln == 0 then
				result = 1 / mag
			elseif ln == 1 then
				result = 10 ^ (-mag)
			else
				return nil
			end
			if result == 0 or isInf(result) or isNan(result) then return nil end
		else
			result = mag
			local remaining = ln
			while remaining > 0 do
				if result > MAX_NATIVE_EXP then return nil end
				result = if result == MAX_NATIVE_EXP then 1.7976931348623157e308 else 10 ^ result
				if isInf(result) then return nil end
				remaining -= 1
			end
		end

		if x.Sign < 0 then result = -result end
		if isInf(result) or isNan(result) then return nil end
		return result
	end

	local function nativeScientificParts(n: number): (number, number)
		local an = abs(n)
		local logValue = log10(an)
		local exponent = floor(logValue)
		local scale = 10 ^ exponent
		local mantissa: number
		if scale >= MIN_NORMAL and scale < HUGE then
			mantissa = an / scale
		else
			-- Needed for f64 subnormals where 10^-324 itself underflows to zero.
			mantissa = 10 ^ (logValue - exponent)
		end
		if mantissa >= 10 then
			mantissa /= 10
			exponent += 1
		elseif mantissa < 1 then
			mantissa *= 10
			exponent -= 1
		end
		return if n < 0 then -mantissa else mantissa, exponent
	end

	function ApexNum.scientificParts(value: Input): (number?, number?)
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if x.Sign == 0 then return 0, 0 end
		if isNan(x.Mag) or x.Mag == HUGE or hasHyperTrusted(x) then return nil, nil end

		local n = toFiniteNumberOrNil(x)
		if n ~= nil and abs(n) >= MIN_NORMAL then
			return nativeScientificParts(n)
		end

		local logValue: number?
		if #x.Layer == 1 and x.Layer[1] == 1 then
			logValue = if isReciprocalTrusted(x) then -x.Mag else x.Mag
		elseif #x.Layer == 0 and isReciprocalTrusted(x) then
			logValue = -log10(x.Mag)
		end

		if logValue ~= nil then
			local exponent = floor(logValue)
			local mantissa = 10 ^ (logValue - exponent)
			if x.Sign < 0 then mantissa = -mantissa end
			return mantissa, exponent
		end

		return nil, nil
	end

	function ApexNum.toNumber(value: Input): number
		if typeof_(value) == "number" then return value :: number end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		local m = x.Mag
		if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD then return x.Sign*m end
		if isNan(m) then return 0/0 end
		if x.Sign == 0 then return 0 end
		if m == HUGE then return if x.Sign<0 then -HUGE else HUGE end
		local n = toFiniteNumberOrNil(x)
		if n ~= nil then return n end
		if isReciprocalTrusted(x) then return if x.Sign<0 then -0.0 else 0.0 end
		return if x.Sign<0 then -HUGE else HUGE
	end

	local function log10AbsTrusted(x: Value): Value
		if x.Sign == 0 or isNan(x.Mag) then return makeNaN() end
		if x.Mag == HUGE then return makeInfinity(1) end
		if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag >= 1 and x.Mag < EXP_LIMIT then
			return makeRawTrusted(if band(x.Flags,FLAG_RECIPROCAL) == 0 then 1 else -1,band(x.Flags,FLAG_APPROXIMATE),x.Mag)
		end
		local reciprocal = isReciprocalTrusted(x)
		local out: Value

		if hasHyperTrusted(x) then
			local rank = x.Rank
			local count = x.Count
			if coordCmp(rank, COORD_2) == 0 and x.Mag == 10 and coordIsZero(x.Layer) then
				local phase = x.Phase
				if coordIsZero(count) then
					-- Height 1+phase -> one logarithm gives tetration at phase, and
					-- on our continuous anchor interval tet(10,phase)=10^phase.
					out = fromNumber(10 ^ phase)
					if isApproximateTrusted(x) then out = withApprox(out) end
				else
					local nc, approx = coordSubOne(count)
					out = makeRawTrusted(1, FLAG_APPROXIMATE, x.Mag, x.Layer, rank, nc, phase)
					if approx then out = withApprox(out) end
					out = normalizeValue(out)
				end
			else
				out = makeRawTrusted(1, bor(x.Flags, FLAG_APPROXIMATE), x.Mag, x.Layer, x.Rank, x.Count, x.Phase)
				out = withReciprocal(out, false)
			end
		else
			local layer = x.Layer
			if coordIsZero(layer) then
				out = fromNumber(log10(x.Mag))
			else
				local nl, approx = coordSubOne(layer)
				out = normalizeValue(makeRawTrusted(1, if approx then FLAG_APPROXIMATE else 0, x.Mag, nl, EMPTY_COORD, EMPTY_COORD))
			end
		end

		if isApproximateTrusted(x) then out = withApprox(out) end
		if reciprocal then return negTrusted(out) end
		return out
	end
	slot_k_nativeScientificParts = nativeScientificParts
	slot_log10AbsTrusted = log10AbsTrusted
	slot_recipTrustedValue = recipTrustedValue
	slot_toFiniteNumberOrNil = toFiniteNumberOrNil
end

-- Arithmetic
local slot_addTrusted: (Value,Value,boolean)->Value
local slot_boxResult: (number)->Value
local slot_k_applyResultSign: (Value,number)->Value
local slot_k_divTrusted: (Value,Value)->Value
local slot_k_exactProduct: (number,number)->boolean
local slot_k_oddSignificand: (number)->number
local slot_k_pow10NativeValue: (number)->Value
local slot_k_pow10TrustedValue: (Value)->Value
local slot_k_roundedBox: (number)->Value
local slot_mulTrusted: (Value,Value)->Value
do
	local COORD_1 = slot_COORD_1
	local COORD_2 = slot_COORD_2
	local EMPTY_COORD = slot_EMPTY_COORD
	local EXP_LIMIT = slot_EXP_LIMIT
	local FLAG_APPROXIMATE = slot_FLAG_APPROXIMATE
	local FLAG_RECIPROCAL = slot_FLAG_RECIPROCAL
	local LN10 = slot_LN10
	local MIN_NORMAL = slot_MIN_NORMAL
	local VALUE_MT = slot_VALUE_MT
	local VALUE_TOKEN = slot_VALUE_TOKEN
	local absCmp = slot_absCmp
	local cloneValue = slot_cloneValue
	local coerce = slot_coerce
	local coordCmp = slot_coordCmp
	local coordIsZero = slot_coordIsZero
	local fromNumber = slot_fromNumber
	local hasHyperTrusted = slot_hasHyperTrusted
	local isApexValue = slot_isApexValue
	local isApproximateTrusted = slot_isApproximateTrusted
	local isInf = slot_isInf
	local isNan = slot_isNan
	local isReciprocalTrusted = slot_isReciprocalTrusted
	local __k_ADDITION_CUTOFF = slot_k_ADDITION_CUTOFF
	local __k_VALUE_LN10 = slot_k_VALUE_LN10
	local __k_coordAddOne = slot_k_coordAddOne
	local __k_coreCmp = slot_k_coreCmp
	local __k_expMinusOne = slot_k_expMinusOne
	local __k_withReciprocal = slot_k_withReciprocal
	local log10AbsTrusted = slot_log10AbsTrusted
	local log1pStable = slot_log1pStable
	local makeInfinity = slot_makeInfinity
	local makeNaN = slot_makeNaN
	local makeOne = slot_makeOne
	local makeRawTrusted = slot_makeRawTrusted
	local makeZero = slot_makeZero
	local negTrusted = slot_negTrusted
	local normalizeValue = slot_normalizeValue
	local recipTrustedValue = slot_recipTrustedValue
	local sameAbsCore = slot_sameAbsCore
	local toFiniteNumberOrNil = slot_toFiniteNumberOrNil
	local withApprox = slot_withApprox
	local withApproxFrom1 = slot_withApproxFrom1
	local withApproxFrom2 = slot_withApproxFrom2
	local ADDITION_CUTOFF = __k_ADDITION_CUTOFF
	local VALUE_LN10 = __k_VALUE_LN10
	local coordAddOne = __k_coordAddOne
	local coreCmp = __k_coreCmp
	local expMinusOne = __k_expMinusOne
	local withReciprocal = __k_withReciprocal
	type mulTrustedFn = (Value, Value) -> Value
	local mulTrusted: mulTrustedFn
	type divTrustedFn = (Value, Value) -> Value
	local divTrusted: divTrustedFn

	function ApexNum.log10(value: Input): Value
		if typeof_(value) == "number" then
			local n = value :: number
			if n < 0 or isNan(n) then return makeNaN() end
			if n == 0 then return makeInfinity(-1) end
			local y = log10(n)
			local out = fromNumber(y)
			return if y == math.floor(y) and 10^y == n then out else withApprox(out)
		end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if x.Sign < 0 or isNan(x.Mag) then return makeNaN() end
		if x.Sign == 0 then return makeInfinity(-1) end
		local out = log10AbsTrusted(x)
		if x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and x.Mag < HUGE then
			local n = log10(x.Mag)
			if n ~= math.floor(n) or 10^n ~= x.Mag then return withApprox(out) end
		end
		return out
	end

	function ApexNum.ln(value: Input): Value
		if typeof_(value) == "number" then
			local n = value :: number
			if n < 0 or isNan(n) then return makeNaN() end
			if n == 0 then return makeInfinity(-1) end
			return withApprox(fromNumber(math.log(n)))
		end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if x.Sign < 0 or isNan(x.Mag) then return makeNaN() end
		if x.Sign == 0 then return makeInfinity(-1) end
		if #x.Layer == 0 and #x.Rank == 0 then
			local n = math.log(x.Mag)
			return withApprox(fromNumber(if isReciprocalTrusted(x) then -n else n))
		end
		return withApprox(mulTrusted(log10AbsTrusted(x), VALUE_LN10))
	end

	function ApexNum.log(value: Input, base: Input): Value
		if typeof_(base) == "number" then
			local b = base :: number
			if b == 10 then return ApexNum.log10(value) end
			if b == 2 then return ApexNum.log2(value) end
			if b == math.exp(1) then return ApexNum.ln(value) end
			if typeof_(value) == "number" then
				local n = value :: number
				if n < 0 or b <= 0 or b == 1 or isNan(n) or isNan(b) or isInf(b) then return makeNaN() end
				if n == 0 then return makeInfinity(if b < 1 then 1 else -1) end
				local v = math.log(n) / math.log(b)
				local out = fromNumber(v)
				return if v == math.floor(v) and b^v == n then out else withApprox(out)
			end
		end

		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		local b = coerce(base)
		local baseIsOne = b.Sign == 1
			and not isReciprocalTrusted(b)
			and #b.Layer == 0 and #b.Rank == 0 and #b.Count == 0
			and b.Mag == 1
		if isNan(x.Mag) or isNan(b.Mag) or x.Sign < 0 or b.Sign <= 0 or b.Mag == HUGE or baseIsOne then
			return makeNaN()
		end
		if x.Sign == 0 then return makeInfinity(if isReciprocalTrusted(b) then 1 else -1) end
		if #x.Layer == 0 and #x.Rank == 0 and #b.Layer == 0 and #b.Rank == 0 and x.Mag < HUGE and b.Mag < HUGE then
			local ratio = math.log(x.Mag) / math.log(b.Mag)
			if isReciprocalTrusted(x) ~= isReciprocalTrusted(b) then ratio = -ratio end
			local out = withApproxFrom2(fromNumber(ratio),x,b)
			return if ratio == math.floor(ratio) and (if isReciprocalTrusted(b) then 1/b.Mag else b.Mag)^ratio == (if isReciprocalTrusted(x) then 1/x.Mag else x.Mag) then out else withApprox(out)
		end
		return withApprox(divTrusted(log10AbsTrusted(x), log10AbsTrusted(b)))
	end

	local function pow10NativeValue(n: number): Value
		if isNan(n) then return makeNaN() end
		if n == HUGE then return makeInfinity(1) end
		if n == -HUGE then return makeZero() end
		if n >= -308 and n <= 308 then
			local native = 10 ^ n
			if native >= MIN_NORMAL and native < HUGE then return fromNumber(native) end
		end
		if n >= 0 then return makeRawTrusted(1, 0, n, COORD_1, EMPTY_COORD, EMPTY_COORD) end
		return makeRawTrusted(1, FLAG_RECIPROCAL, -n, COORD_1, EMPTY_COORD, EMPTY_COORD)
	end

	local function pow10TrustedValue(x: Value): Value
		if isNan(x.Mag) then return makeNaN() end
		if x.Sign == 0 then return makeOne() end
		if x.Mag == HUGE then return if x.Sign > 0 then makeInfinity(1) else makeZero() end

		local n = toFiniteNumberOrNil(x)
		if n ~= nil then
			local out: Value
			if n >= -308 and n <= 308 then
				local native = 10 ^ n
				if native >= MIN_NORMAL and native < HUGE then return withApproxFrom1(fromNumber(native), x) end
			end
			if n >= 0 then
				out = makeRawTrusted(1, 0, n, COORD_1, EMPTY_COORD, EMPTY_COORD)
			else
				out = makeRawTrusted(1, FLAG_RECIPROCAL, -n, COORD_1, EMPTY_COORD, EMPTY_COORD)
			end
			return withApproxFrom1(out, x)
		end

		local negative = x.Sign < 0
		local ax = if negative then makeRawTrusted(1, x.Flags, x.Mag, x.Layer, x.Rank, x.Count, x.Phase) else x
		if isReciprocalTrusted(ax) then return withApprox(makeOne()) end

		if hasHyperTrusted(ax) then
			if ax.Sign > 0 and ax.Mag == 10 and coordIsZero(ax.Layer) and coordCmp(ax.Rank, COORD_2) == 0 then
				local nextCount, countApprox = coordAddOne(ax.Count)
				local flags = ax.Flags
				if countApprox then flags = bor(flags, FLAG_APPROXIMATE) end
				local out = makeRawTrusted(1, flags, 10, EMPTY_COORD, ax.Rank, nextCount, ax.Phase)
				return if negative then recipTrustedValue(out) else out
			end
			local out = makeRawTrusted(1, bor(ax.Flags, FLAG_APPROXIMATE), ax.Mag, ax.Layer, ax.Rank, ax.Count, ax.Phase)
			out = withReciprocal(out, false)
			return if negative then recipTrustedValue(out) else out
		end

		local nl, approx = coordAddOne(ax.Layer)
		local flags = if approx or isApproximateTrusted(ax) then FLAG_APPROXIMATE else 0
		local out = normalizeValue(makeRawTrusted(1, flags, ax.Mag, nl, EMPTY_COORD, EMPTY_COORD))
		return if negative then recipTrustedValue(out) else out
	end

	function ApexNum.pow10(value: Input): Value
		if typeof_(value) == "number" then
			local n = value :: number
			local out = pow10NativeValue(n)
			return if n ~= math.floor(n) and out.Layer == EMPTY_COORD then withApprox(out) else out
		end
		local x = if isApexValue(value) then value :: Value else coerce(value)
		local out = pow10TrustedValue(x)
		if out.Layer == EMPTY_COORD then
			local n = toFiniteNumberOrNil(x)
			if n ~= nil and n ~= math.floor(n) then return withApprox(out) end
		end
		return out
	end

	local function dominantApprox(a: Value, b: Value, resultSign: number): Value
		local source = if absCmp(a, b) >= 0 then a else b
		return makeRawTrusted(if resultSign < 0 then -1 else 1, bor(source.Flags, FLAG_APPROXIMATE), source.Mag, source.Layer, source.Rank, source.Count, source.Phase)
	end

	local function applyResultSign(value: Value, sign: number): Value
		return if sign < 0 then negTrusted(value) else value
	end

	local function finiteLog10Abs(x: Value): number?
		if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag >= 1 and x.Mag < EXP_LIMIT then
			return if band(x.Flags,FLAG_RECIPROCAL) == 0 then x.Mag else -x.Mag
		end
		return toFiniteNumberOrNil(log10AbsTrusted(x))
	end

	local scaleLarge: (x: Value,n: number,divide: boolean,reverse: boolean) -> Value?
	scaleLarge = function(x: Value,n: number,divide: boolean,reverse: boolean): Value?
		local m = math.abs(n)
		if x.Rank ~= EMPTY_COORD or m < 1e-15 or not (m < EXP_LIMIT) then return nil end
		local delta = if m < 1 then -math.log10(1/m) else math.log10(m)
		if delta ~= 0 and math.abs(delta) < 1 then
			local inv = 1/delta
			if math.abs(inv) >= EXP_LIMIT then return nil end
			delta = 1/inv
		end
		local exponent = if band(x.Flags,FLAG_RECIPROCAL) == 0 then x.Mag else -x.Mag
		local a, b = exponent, delta
		if divide then
			if reverse then a, b = delta, -exponent else b = -delta end
		end
		local e = a + b
		if math.abs(e) <= 308 then return nil end
		local flags = band(x.Flags,FLAG_APPROXIMATE)
		local z = e - a
		if (a - (e - z)) + (b - z) ~= 0 then flags = bor(flags, FLAG_APPROXIMATE) end
		return makeRawTrusted(if n < 0 then -x.Sign else x.Sign,if e < 0 then bor(flags,FLAG_RECIPROCAL) else flags,math.abs(e),COORD_1)
	end

	local function layerProduct(x: Value,y: Value,divide: boolean): Value?
		if x.Rank ~= EMPTY_COORD or y.Rank ~= EMPTY_COORD then return nil end
		local a,b = x.Mag,y.Mag

		if x.Layer == EMPTY_COORD then
			if a < 1 then return nil end
			a = math.log10(a)
			if a > 0 and a < 1 then
				local inv = 1/a
				if inv >= EXP_LIMIT then return nil end
				a = 1/inv
			end
		elseif x.Layer == COORD_2 and a <= 308 then a = 10^a
		elseif x.Layer ~= COORD_1 then return nil end
		if y.Layer == EMPTY_COORD then
			if b < 1 then return nil end
			b = math.log10(b)
			if b > 0 and b < 1 then
				local inv = 1/b
				if inv >= EXP_LIMIT then return nil end
				b = 1/inv
			end
		elseif y.Layer == COORD_2 and b <= 308 then b = 10^b
		elseif y.Layer ~= COORD_1 then return nil end
		if band(x.Flags,FLAG_RECIPROCAL) ~= 0 then a = -a end
		if band(y.Flags,FLAG_RECIPROCAL) ~= 0 then b = -b end
		if divide then b = -b end
		local e = a + b
		if math.abs(e) >= HUGE then return nil end
		local z = e - a
		local rounded = (a - (e - z)) + (b - z) ~= 0
		-- Mirror the reciprocal encoding of a sub-unit exponent without boxing it.
		if e ~= 0 and math.abs(e) < 1 then
			local inv = 1/e
			if math.abs(inv) >= EXP_LIMIT then return nil end
			e = 1/inv
		end
		local flags = band(bor(x.Flags,y.Flags),FLAG_APPROXIMATE)
		if rounded then flags = bor(flags, FLAG_APPROXIMATE) end
		if math.abs(e) > 308 then
			return makeRawTrusted(x.Sign*y.Sign,if e < 0 then bor(flags,FLAG_RECIPROCAL) else flags,math.abs(e),COORD_1)
		end
		local out = withApproxFrom2(applyResultSign(pow10NativeValue(e),x.Sign*y.Sign),x,y)
		return if rounded then withApprox(out) else out
	end

	-- A dyadic product is exact iff its normalized odd significand fits 53 bits
	-- and its low bit survives subnormal rounding. Only used on normal outputs.
	local function oddSignificand(v: number): number
		local m = math.frexp(abs(v))*9007199254740992
		local lo = m%4294967296
		if lo == 0 then return bit32.rshift(m/4294967296,bit32.countrz(m/4294967296)) end
		return m / 2^bit32.countrz(lo)
	end
	local function exactProduct(a: number,b: number): boolean
		if a == 0 or b == 0 or abs(a) == 1 or abs(b) == 1 then return true end
		local x,y = abs(a),abs(b)
		if x*y <= 9007199254740991 and x == math.floor(x) and y == math.floor(y) then return true end
		return oddSignificand(x)*oddSignificand(y) < 9007199254740992
	end
	local function addTrusted(x: Value, y: Value, negateY: boolean): Value
		local xm = x.Mag
		local ym = y.Mag
		if isNan(xm) or isNan(ym) then return makeNaN() end

		local xs = x.Sign
		local ys = if negateY then -y.Sign else y.Sign

		if xm == HUGE or ym == HUGE then
			if xm == HUGE and ym == HUGE and xs ~= ys then return makeNaN() end
			if xm == HUGE then return cloneValue(x) end
			return if negateY then makeRawTrusted(ys, y.Flags, ym, y.Layer, y.Rank, y.Count, y.Phase) else cloneValue(y)
		end

		if xs == 0 then
			return if negateY then makeRawTrusted(ys, y.Flags, ym, y.Layer, y.Rank, y.Count, y.Phase) else cloneValue(y)
		end
		if ys == 0 then return cloneValue(x) end

		-- A layer beyond native range forces the logarithmic path.
		if x.Layer == COORD_1 and y.Layer == COORD_1 and x.Rank == EMPTY_COORD and y.Rank == EMPTY_COORD
			and (xm > 309 or ym > 309) then
			local hi = if band(x.Flags,FLAG_RECIPROCAL) == 0 then xm else -xm
			local lo = if band(y.Flags,FLAG_RECIPROCAL) == 0 then ym else -ym
			local sign,source = xs,x
			if hi < lo then hi,lo,sign,source = lo,hi,ys,y end
			local gap = hi-lo
			if gap > ADDITION_CUTOFF then
				return makeRawTrusted(sign,bor(source.Flags,FLAG_APPROXIMATE),source.Mag,COORD_1)
			end
			local correction: number
			if xs == ys then
				correction = log1pStable(10 ^ (-gap))/LN10
			else
				if gap == 0 then return makeZero() end
				local delta = -gap * LN10
				correction = (if delta > -0.5 then math.log(-expMinusOne(delta)) else log1pStable(-math.exp(delta))) / LN10
			end
			local previous = hi
			hi += correction
			if math.abs(hi) > 308 then
				local flags = band(bor(x.Flags,y.Flags),FLAG_APPROXIMATE)
				-- A single f64 logarithmic magnitude cannot always retain the
				-- correction. Report the loss rather than claiming exactness.
				if hi - previous ~= correction then flags = bor(flags, FLAG_APPROXIMATE) end
				return makeRawTrusted(sign,if hi < 0 then bor(flags,FLAG_RECIPROCAL) else flags,math.abs(hi),COORD_1)
			end
			return withApproxFrom2(applyResultSign(pow10NativeValue(hi),sign),x,y)
		end
		local xn = toFiniteNumberOrNil(x)
		local yn = toFiniteNumberOrNil(y)
		if xn ~= nil and yn ~= nil and abs(xn) >= MIN_NORMAL and abs(yn) >= MIN_NORMAL then
			if negateY then yn = -yn end
			local sum = xn + yn
			if not isInf(sum) and not isNan(sum) then
				local t = sum-xn
				if (xn-(sum-t))+(yn-t) ~= 0 then return withApprox(fromNumber(sum)) end
				return withApproxFrom2(fromNumber(sum), x, y)
			end
		end

		local c = absCmp(x, y)
		if xs ~= ys and c == 0 then return makeZero() end
		if x.Rank == EMPTY_COORD and y.Rank == EMPTY_COORD and (xm >= EXP_LIMIT or ym >= EXP_LIMIT)
			and #x.Layer > 0 and #y.Layer > 0 then
			return dominantApprox(x,y,if c >= 0 then xs else ys)
		end

		local lx = finiteLog10Abs(x)
		local ly = finiteLog10Abs(y)
		if lx ~= nil and ly ~= nil then
			if xs == ys then
				local hi, lo = max(lx, ly), min(lx, ly)
				if hi - lo > ADDITION_CUTOFF then return dominantApprox(x, y, xs) end
				local logSum = hi + log1pStable(10 ^ (lo - hi)) / LN10
				return withApproxFrom2(applyResultSign(pow10NativeValue(logSum), xs), x, y)
			end

			local largerIsX = c > 0
			local larger = if largerIsX then x else y
			local largerSign = if largerIsX then xs else ys
			local hi = if largerIsX then lx else ly
			local lo = if largerIsX then ly else lx

			if hi - lo > ADDITION_CUTOFF then
				return makeRawTrusted(largerSign, bor(larger.Flags, FLAG_APPROXIMATE), larger.Mag, larger.Layer, larger.Rank, larger.Count, larger.Phase)
			end

			local delta = (lo - hi) * LN10
			if delta >= 0 then return makeZero() end
			local logDiff = hi + (if delta > -0.5 then math.log(-expMinusOne(delta)) else log1pStable(-math.exp(delta))) / LN10
			return withApproxFrom2(applyResultSign(pow10NativeValue(logDiff), largerSign), x, y)
		end

		if xs == ys then return dominantApprox(x, y, xs) end
		local larger = if c > 0 then x else y
		local largerSign = if c > 0 then xs else ys
		return makeRawTrusted(largerSign, bor(larger.Flags, FLAG_APPROXIMATE), larger.Mag, larger.Layer, larger.Rank, larger.Count, larger.Phase)
	end

	mulTrusted = (function(x: Value, y: Value): Value
		if isNan(x.Mag) or isNan(y.Mag) then return makeNaN() end
		if x.Sign == 0 or y.Sign == 0 then
			if x.Mag == HUGE or y.Mag == HUGE then return makeNaN() end
			return makeZero()
		end

		local resultSign = x.Sign * y.Sign
		if x.Mag == HUGE or y.Mag == HUGE then return makeInfinity(resultSign) end
		-- A boxed unit is an exact identity, including recursive and hyper values.
		if x.Mag == 1 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD then
			return withApproxFrom1(if x.Sign < 0 then negTrusted(y) else cloneValue(y), x)
		end
		if y.Mag == 1 and y.Layer == EMPTY_COORD and y.Rank == EMPTY_COORD then
			return withApproxFrom1(if y.Sign < 0 then negTrusted(x) else cloneValue(x), y)
		end

		if (x.Layer == COORD_1 and x.Mag > 309) or (y.Layer == COORD_1 and y.Mag > 309) then
			local direct = layerProduct(x,y,false)
			if direct then return direct end
		end
		local xn = toFiniteNumberOrNil(x)
		local yn = toFiniteNumberOrNil(y)
		if xn ~= nil and yn ~= nil and abs(xn) >= MIN_NORMAL and abs(yn) >= MIN_NORMAL then
			local product = xn * yn
			if abs(product) >= MIN_NORMAL and abs(product) < HUGE then
				if not exactProduct(xn,yn) then return withApprox(fromNumber(product)) end
				return withApproxFrom2(fromNumber(product), x, y)
			end
		end

		if coreCmp(x, y) == 0 and isReciprocalTrusted(x) ~= isReciprocalTrusted(y) then
			return withApproxFrom2(fromNumber(resultSign), x, y)
		end

		local out = pow10TrustedValue(addTrusted(log10AbsTrusted(x), log10AbsTrusted(y), false))
		if isApproximateTrusted(x) or isApproximateTrusted(y) then out = withApprox(out) end
		return applyResultSign(out, resultSign)
	end) :: mulTrustedFn

	divTrusted = (function(x: Value, y: Value): Value
		if isNan(x.Mag) or isNan(y.Mag) then return makeNaN() end
		if y.Sign == 0 then
			if x.Sign == 0 then return makeNaN() end
			return makeInfinity(x.Sign)
		end
		if x.Sign == 0 then return makeZero() end
		if x.Mag == HUGE and y.Mag == HUGE then return makeNaN() end
		if x.Mag == HUGE then return makeInfinity(x.Sign * y.Sign) end
		if y.Mag == HUGE then return makeZero() end
		if y.Mag == 1 and y.Layer == EMPTY_COORD and y.Rank == EMPTY_COORD then
			return withApproxFrom1(if y.Sign < 0 then negTrusted(x) else cloneValue(x), y)
		end
		if x.Mag == 1 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and (#y.Layer>0 or #y.Rank>0) then
			local inverse = recipTrustedValue(y)
			return withApproxFrom1(if x.Sign < 0 then negTrusted(inverse) else inverse, x)
		end

		if (x.Layer == COORD_1 and x.Mag > 309) or (y.Layer == COORD_1 and y.Mag > 309) then
			local direct = layerProduct(x,y,true)
			if direct then return direct end
		end
		local xn = toFiniteNumberOrNil(x)
		local yn = toFiniteNumberOrNil(y)
		if xn ~= nil and yn ~= nil and abs(xn) >= MIN_NORMAL and abs(yn) >= MIN_NORMAL then
			local quotient = xn / yn
			if abs(quotient) >= MIN_NORMAL and abs(quotient) < HUGE then
				if quotient*yn~=xn or not exactProduct(quotient,yn) then return withApprox(fromNumber(quotient)) end
				return withApproxFrom2(fromNumber(quotient), x, y)
			end
		end

		if sameAbsCore(x, y) then return withApproxFrom2(fromNumber(x.Sign * y.Sign), x, y) end

		local out = pow10TrustedValue(addTrusted(log10AbsTrusted(x), log10AbsTrusted(y), true))
		if isApproximateTrusted(x) or isApproximateTrusted(y) then out = withApprox(out) end
		return applyResultSign(out, x.Sign * y.Sign)
	end) :: divTrustedFn

	-- Keep direct results in registers until the final table allocation.
	local function boxResult(n: number): Value
		local m = abs(n)
		if m >= 1 and m < EXP_LIMIT then
			return (setmetatable({__ApexToken=VALUE_TOKEN,Sign=if n<0 then -1 else 1,Mag=m,Flags=0,Layer=EMPTY_COORD,Rank=EMPTY_COORD,Count=EMPTY_COORD,Phase=0},VALUE_MT) :: any) :: Value
		end
		return fromNumber(n)
	end

	local roundedBox: (n: number) -> Value
	roundedBox = function(n: number): Value
		local out = boxResult(n)
		if out.Sign~=0 and out.Mag<HUGE then out.Flags=bor(out.Flags,FLAG_APPROXIMATE) end
		return out
	end
	local nativeBox: (v: Input) -> number?
	nativeBox = function(v: Input): number?
		if type(v)~="table" or v.__ApexToken~=VALUE_TOKEN or v.Layer~=EMPTY_COORD or v.Rank~=EMPTY_COORD then return nil end
		return if band(v.Flags,FLAG_RECIPROCAL)==0 then v.Sign*v.Mag else v.Sign/v.Mag
	end
	local function inherited(a: Input,b: Input): boolean
		return (type(a)=="table" and band(a.Flags,FLAG_APPROXIMATE)~=0) or (type(b)=="table" and band(b.Flags,FLAG_APPROXIMATE)~=0)
	end
	function ApexNum.add(a: Input,b: Input): Value
		if type(a)=="number" and type(b)=="number" and math.floor(a)==a and math.floor(b)==b then
			local z = a+b
			if abs(z)<EXP_LIMIT then return boxResult(z) end
		end
		local x = if type(a)=="number" then a else nativeBox(a)
		local y = if type(b)=="number" then b else nativeBox(b)
		if x and y then
			local z = x+y
			if abs(z) < HUGE or abs(x) == HUGE or abs(y) == HUGE then
				if inherited(a,b) then return roundedBox(z) end
				local t = z-x
				if (x-(z-t)) + (y-t) ~= 0 and abs(z) < HUGE then return roundedBox(z) end
				return boxResult(z)
			end
		end
		return addTrusted(coerce(a),coerce(b),false)
	end

	function ApexNum.sub(a: Input,b: Input): Value
		if type(a)=="number" and type(b)=="number" and math.floor(a)==a and math.floor(b)==b then
			local z = a-b
			if abs(z)<EXP_LIMIT then return boxResult(z) end
		end
		local x = if type(a)=="number" then a else nativeBox(a)
		local y = if type(b)=="number" then b else nativeBox(b)
		if x and y then
			local z = x-y
			if abs(z) < HUGE or abs(x) == HUGE or abs(y) == HUGE then
				if inherited(a,b) then return roundedBox(z) end
				local t = z-x
				if (x-(z-t)) + (-y-t) ~= 0 and abs(z) < HUGE then return roundedBox(z) end
				return boxResult(z)
			end
		end
		return addTrusted(coerce(a),coerce(b),true)
	end

	function ApexNum.mul(a: Input,b: Input): Value
		if type(a)=="number" and type(b)=="number" and math.floor(a)==a and math.floor(b)==b then
			local z = a*b
			if abs(z)<EXP_LIMIT then return boxResult(z) end
		end
		local x = if type(a)=="number" then a else nativeBox(a)
		local y = if type(b)=="number" then b else nativeBox(b)
		if x and y then
			local z = x*y
			if (abs(z) >= MIN_NORMAL and abs(z) < HUGE) or x == 0 or y == 0 then
				if inherited(a,b) then return roundedBox(z) end
				if abs(z)<=9007199254740991 and math.floor(x)==x and math.floor(y)==y then return boxResult(z) end
				return if exactProduct(x,y) then boxResult(z) else roundedBox(z)
			end
		end
		if y and (type(b)=="number" or (type(b)=="table" and b.Flags==0)) and type(a) == "table" and a.__ApexToken == VALUE_TOKEN and a.Layer == COORD_1 and a.Mag > 309 then
			local scaled = scaleLarge(a,y,false,false)
			if scaled then return scaled end
		end
		return mulTrusted(coerce(a),coerce(b))
	end

	function ApexNum.div(a: Input,b: Input): Value
		local x = if type(a)=="number" then a else nativeBox(a)
		local y = if type(b)=="number" then b else nativeBox(b)
		if x and y and y ~= 0 then
			local z = x/y
			if (abs(z) >= MIN_NORMAL and abs(z) < HUGE) or x == 0 then
				if inherited(a,b) then return roundedBox(z) end
				if x == 0 or abs(y)==1 or abs(y)==2 or (abs(x) >= MIN_NORMAL and z*y == x and exactProduct(z,y)) then return boxResult(z) end
				return roundedBox(z)
			end
		end
		if y and (type(b)=="number" or (type(b)=="table" and b.Flags==0)) and type(a) == "table" and a.__ApexToken == VALUE_TOKEN and a.Layer == COORD_1 and a.Mag > 309 then
			local scaled = scaleLarge(a,y,true,false)
			if scaled then return scaled end
		end
		return divTrusted(coerce(a),coerce(b))
	end
	slot_addTrusted = addTrusted
	slot_boxResult = boxResult
	slot_k_applyResultSign = applyResultSign
	slot_k_divTrusted = divTrusted
	slot_k_exactProduct = exactProduct
	slot_k_oddSignificand = oddSignificand
	slot_k_pow10NativeValue = pow10NativeValue
	slot_k_pow10TrustedValue = pow10TrustedValue
	slot_k_roundedBox = roundedBox
	slot_mulTrusted = mulTrusted
end

-- Integers
local slot_isIntegerTrusted: (Value)->boolean
local slot_k_parityTrusted: (Value)->number?
do
	local COORD_1 = slot_COORD_1
	local EMPTY_COORD = slot_EMPTY_COORD
	local FLAG_RECIPROCAL = slot_FLAG_RECIPROCAL
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local coerce = slot_coerce
	local hasHyperTrusted = slot_hasHyperTrusted
	local isApexValue = slot_isApexValue
	local isApproximateTrusted = slot_isApproximateTrusted
	local isInf = slot_isInf
	local isNan = slot_isNan
	local isReciprocalTrusted = slot_isReciprocalTrusted
	local toFiniteNumberOrNil = slot_toFiniteNumberOrNil
	local function isIntegerTrusted(x: Value): boolean
		if isApproximateTrusted(x) and #x.Rank == 0 then return false end
		if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD then return x.Mag < HUGE and x.Mag == math.floor(x.Mag) end
		if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag > 309 and x.Mag < HUGE then
			return band(x.Flags,FLAG_RECIPROCAL) == 0 and x.Mag == math.floor(x.Mag)
		end
		if isNan(x.Mag) or x.Mag == HUGE then return false end
		if x.Sign == 0 then return true end
		if isReciprocalTrusted(x) then return false end
		if #x.Layer == 0 and #x.Rank == 0 then return x.Flags == 0 and x.Mag == floor(x.Mag) end
		local n = toFiniteNumberOrNil(x)
		if n ~= nil and not isApproximateTrusted(x) then return n == floor(n) end
		if hasHyperTrusted(x) then
			if x.Phase ~= 0 then return false end
			return x.Mag > 0 and x.Mag == floor(x.Mag)
		end
		return #x.Layer > 0 and x.Mag >= 0 and x.Mag == floor(x.Mag)
	end

	function ApexNum.isInteger(value: any): boolean
		if type(value) == "table" and value.Length and ApexNum.BEAF.isRow(value) then return true end
		if type(value) == "string" and string.find(value,"^%s*{") then return ApexNum.BEAF.parse(value) ~= nil end
		if typeof_(value) == "number" then
			local n = value :: number
			return not isNan(n) and not isInf(n) and n == floor(n)
		end
		if isApexValue(value) then return isIntegerTrusted(value :: Value) end
		return isIntegerTrusted(coerce(value :: Input))
	end

	-- Returns 0 for even, 1 for odd, nil when parity cannot be proven from the
	-- retained symbolic representation.
	local function parityTrusted(x: Value): number?
		if isApproximateTrusted(x) and #x.Rank == 0 then return nil end
		if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD then
			local m = x.Mag
			if m <= MAX_SAFE_INTEGER and m == math.floor(m) then return m%2 end
			return nil
		end
		if isNan(x.Mag) or x.Mag == HUGE or isReciprocalTrusted(x) then return nil end
		if x.Sign == 0 then return 0 end
		if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Flags == 0 and x.Mag >= 1 and x.Mag <= MAX_SAFE_INTEGER and x.Mag == floor(x.Mag) then return 0 end
		local n = toFiniteNumberOrNil(x)
		if n ~= nil and not isApproximateTrusted(x) then
			if n ~= floor(n) or abs(n) > MAX_SAFE_INTEGER then return nil end
			return abs(n % 2)
		end
		if hasHyperTrusted(x) then
			if x.Phase ~= 0 then return nil end
			local base = x.Mag
			if base == floor(base) and base > 0 then
				if #x.Layer > 0 then return 0 end
				if base % 2 == 0 then return 0 end
				return 1
			end
			return nil
		end
		if #x.Layer > 0 and x.Mag == floor(x.Mag) and x.Mag >= 0 then return 0 end
		return nil
	end

	function ApexNum.parity(value: Input): number?
		if typeof_(value) == "number" then
			local n = value :: number
			if isNan(n) or isInf(n) or n ~= floor(n) or abs(n) > MAX_SAFE_INTEGER then return nil end
			return abs(n % 2)
		end
		if isApexValue(value) then return parityTrusted(value :: Value) end
		return parityTrusted(coerce(value))
	end

	function ApexNum.isEven(value: Input): boolean
		if typeof_(value) == "number" then
			local n = value :: number
			return not isNan(n) and not isInf(n) and n == floor(n) and abs(n) <= MAX_SAFE_INTEGER and n % 2 == 0
		end
		local x = if isApexValue(value) then value :: Value else coerce(value)
		return parityTrusted(x) == 0
	end

	function ApexNum.isOdd(value: Input): boolean
		if typeof_(value) == "number" then
			local n = value :: number
			return not isNan(n) and not isInf(n) and n == floor(n) and abs(n) <= MAX_SAFE_INTEGER and abs(n % 2) == 1
		end
		local x = if isApexValue(value) then value :: Value else coerce(value)
		return parityTrusted(x) == 1
	end
	slot_isIntegerTrusted = isIntegerTrusted
	slot_k_parityTrusted = parityTrusted
end

-- Powers
local slot_k_powTrusted: (Value,Value)->Value
local slot_powNativeExponentTrusted: (Value,number)->Value
do
	local COORD_1 = slot_COORD_1
	local EMPTY_COORD = slot_EMPTY_COORD
	local EXP_LIMIT = slot_EXP_LIMIT
	local FLAG_APPROXIMATE = slot_FLAG_APPROXIMATE
	local FLAG_RECIPROCAL = slot_FLAG_RECIPROCAL
	local FLOAT_EPSILON = slot_FLOAT_EPSILON
	local INV_LN10 = slot_INV_LN10
	local LN10 = slot_LN10
	local LOG10_EXP_LIMIT = slot_LOG10_EXP_LIMIT
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local MIN_NORMAL = slot_MIN_NORMAL
	local _RANK2_VALUE = slot_RANK2_VALUE
	local _RANK3_VALUE = slot_RANK3_VALUE
	local VALUE_TOKEN = slot_VALUE_TOKEN
	local absCmp = slot_absCmp
	local absTrusted = slot_absTrusted
	local addTrusted = slot_addTrusted
	local _boxResult = slot_boxResult
	local cloneValue = slot_cloneValue
	local cmpTrusted = slot_cmpTrusted
	local coerce = slot_coerce
	local fromNumber = slot_fromNumber
	local isApproximateTrusted = slot_isApproximateTrusted
	local isInf = slot_isInf
	local isIntegerTrusted = slot_isIntegerTrusted
	local isNan = slot_isNan
	local isReciprocalTrusted = slot_isReciprocalTrusted
	local __k_LOG10_2 = slot_k_LOG10_2
	local __k_VALUE_HALF = slot_k_VALUE_HALF
	local __k_VALUE_INV_LN10 = slot_k_VALUE_INV_LN10
	local __k_VALUE_LOG10_2 = slot_k_VALUE_LOG10_2
	local __k_VALUE_LOG2_10 = slot_k_VALUE_LOG2_10
	local __k_VALUE_THIRD = slot_k_VALUE_THIRD
	local __k_applyResultSign = slot_k_applyResultSign
	local __k_divTrusted = slot_k_divTrusted
	local __k_expMinusOne = slot_k_expMinusOne
	local __k_parityTrusted = slot_k_parityTrusted
	local __k_pow10NativeValue = slot_k_pow10NativeValue
	local __k_pow10TrustedValue = slot_k_pow10TrustedValue
	local log10AbsTrusted = slot_log10AbsTrusted
	local log1pStable = slot_log1pStable
	local makeInfinity = slot_makeInfinity
	local makeNaN = slot_makeNaN
	local makeOne = slot_makeOne
	local makeRawTrusted = slot_makeRawTrusted
	local makeZero = slot_makeZero
	local mulTrusted = slot_mulTrusted
	local negTrusted = slot_negTrusted
	local recipTrustedValue = slot_recipTrustedValue
	local sameAbsCore = slot_sameAbsCore
	local sameCore = slot_sameCore
	local toFiniteNumberOrNil = slot_toFiniteNumberOrNil
	local withApprox = slot_withApprox
	local withApproxFrom1 = slot_withApproxFrom1
	local withApproxFrom2 = slot_withApproxFrom2
	local LOG10_2 = __k_LOG10_2
	local VALUE_HALF = __k_VALUE_HALF
	local VALUE_INV_LN10 = __k_VALUE_INV_LN10
	local VALUE_LOG10_2 = __k_VALUE_LOG10_2
	local VALUE_LOG2_10 = __k_VALUE_LOG2_10
	local VALUE_THIRD = __k_VALUE_THIRD
	local applyResultSign = __k_applyResultSign
	local divTrusted = __k_divTrusted
	local expMinusOne = __k_expMinusOne
	local parityTrusted = __k_parityTrusted
	local pow10NativeValue = __k_pow10NativeValue
	local pow10TrustedValue = __k_pow10TrustedValue
	-- Keep a square or cube in registers only when the intermediate is exactly representable as a plain value.
	local function smallPower(a: Value, p: number): Value?
		if (p == 2 or p == 3) and a.Flags == 0 and a.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD then
			local mag = a.Mag
			if mag >= 1 and mag < EXP_LIMIT then
				local square = mag * mag
				if p == 2 then
					if mag == floor(mag) and square <= MAX_SAFE_INTEGER then return fromNumber(square) end
					return mulTrusted(a,a)
				end
				if square < EXP_LIMIT then
					local cube = square * (a.Sign * mag)
					if mag == floor(mag) and abs(cube) <= MAX_SAFE_INTEGER then return fromNumber(cube) end
					return mulTrusted(mulTrusted(a,a),a)
				end
			end
		end
		return nil
	end

	local function powTrusted(a: Value, p: Value): Value
		if (p.Mag == 2 or p.Mag == 3) and p.Sign == 1 and p.Flags == 0 and p.Layer == EMPTY_COORD and p.Rank == EMPTY_COORD then
			local out = smallPower(a,p.Mag)
			if out then return out end
		end
		-- x^0 and 1^x are canonical identities, including NaN in the unused side.
		if p.Sign == 0 and not isNan(p.Mag) then return makeOne() end
		if not isNan(a.Mag) and a.Sign > 0 and not isReciprocalTrusted(a)
			and #a.Layer == 0 and #a.Rank == 0 and a.Mag == 1 then
			return makeOne()
		end
		if isNan(a.Mag) or isNan(p.Mag) then return makeNaN() end

		if a.Sign == 0 then return if p.Sign < 0 then makeInfinity(1) else makeZero() end

		local pn = toFiniteNumberOrNil(p)
		if a.Mag == HUGE then
			if a.Sign > 0 then return if p.Sign < 0 then makeZero() else makeInfinity(1) end
			if not isIntegerTrusted(p) then return makeNaN() end
			local exponentParity = parityTrusted(p)
			if exponentParity == nil then return makeNaN() end
			if p.Sign < 0 then return makeZero() end
			return makeInfinity(if exponentParity == 1 then -1 else 1)
		end

		local negativeResult = false
		if a.Sign < 0 then
			if not isIntegerTrusted(p) then return makeNaN() end
			local exponentParity = parityTrusted(p)
			if exponentParity == nil then return makeNaN() end
			negativeResult = exponentParity == 1
		end

		if pn ~= nil then
			if pn == 1 then return cloneValue(a) end
			if pn == -1 then return recipTrustedValue(a) end
			if pn == 0.5 then return withApproxFrom1(ApexNum.sqrt(a),p) end
			if pn == 2 then
				local out = mulTrusted(a, a)
				return out
			end
			if pn == 3 then
				local squared = mulTrusted(a, a)
				return mulTrusted(squared, a)
			end
		end

		local an = toFiniteNumberOrNil(a)
		if an ~= nil and pn ~= nil and abs(an) >= MIN_NORMAL then
			local native = abs(an) ^ pn
			if abs(native) >= MIN_NORMAL and abs(native) < HUGE then
				local out = withApproxFrom2(fromNumber(native), a, p)
				return if negativeResult then negTrusted(out) else out
			end
		end

		local out = pow10TrustedValue(mulTrusted(log10AbsTrusted(a), p))
		if isApproximateTrusted(a) or isApproximateTrusted(p) then out = withApprox(out) end
		if negativeResult then out = negTrusted(out) end
		return out
	end

	local function powNativeExponentTrusted(a: Value, p: number): Value
		if p == 2 or p == 3 then
			local out = smallPower(a,p)
			if out then return out end
		end
		if p == 0 and not isNan(p) then return makeOne() end
		if not isNan(a.Mag) and a.Sign > 0 and not isReciprocalTrusted(a) and #a.Layer == 0 and #a.Rank == 0 and a.Mag == 1 then return makeOne() end
		if isNan(a.Mag) or isNan(p) then return makeNaN() end
		if a.Sign == 0 then return if p < 0 then makeInfinity(1) else makeZero() end
		if p == 1 then return cloneValue(a) end
		if p == -1 then return recipTrustedValue(a) end
		if p == 0.5 then return ApexNum.sqrt(a) end
		if p == 2 then return mulTrusted(a, a) end
		if p == 3 then return mulTrusted(mulTrusted(a, a), a) end
		local integerP = not isInf(p) and p == floor(p)
		local negativeResult = false
		if a.Mag == HUGE then
			if a.Sign > 0 then return if p < 0 then makeZero() else makeInfinity(1) end
			if not integerP then return makeNaN() end
			if p < 0 then return makeZero() end
			return makeInfinity(if p % 2 ~= 0 then -1 else 1)
		end
		if a.Sign < 0 then
			if not integerP then return makeNaN() end
			negativeResult = p % 2 ~= 0
		end
		if a.Layer == COORD_1 and a.Rank == EMPTY_COORD and a.Mag > 309 and math.abs(p) < EXP_LIMIT then
			local factor = p
			local e = a.Mag*factor
			if math.abs(e) > 308 and math.abs(e) < HUGE then
				local flags = if e < 0 then bit32.bxor(a.Flags,FLAG_RECIPROCAL) else a.Flags
				if p ~= floor(p) or (math.abs(e)>MAX_SAFE_INTEGER and math.abs(p) ~= 2) then flags = bor(flags,FLAG_APPROXIMATE) end
				return makeRawTrusted(if negativeResult then -1 else 1,flags,math.abs(e),COORD_1)
			end
		end
		local an = toFiniteNumberOrNil(a)
		if an ~= nil and abs(an) >= MIN_NORMAL then
			local native = abs(an) ^ p
			if abs(native) >= MIN_NORMAL and abs(native) < HUGE then
				local out = withApproxFrom1(fromNumber(native), a)
				return if negativeResult then negTrusted(out) else out
			end
		end
		local out = pow10TrustedValue(mulTrusted(log10AbsTrusted(a), fromNumber(p)))
		if isApproximateTrusted(a) then out = withApprox(out) end
		if negativeResult then out = negTrusted(out) end
		return out
	end

	function ApexNum.pow(base: Input, exponent: Input): Value
		local tb = typeof_(base)
		local te = typeof_(exponent)
		if te == "number" then
			local p = exponent :: number
			if p == 0 and not isNan(p) then return makeOne() end
			if tb == "table" and (base :: any).__ApexToken == VALUE_TOKEN then return powNativeExponentTrusted(base :: Value, p) end
		end
		if tb == "number" and te == "number" then
			local a = base :: number
			local p = exponent :: number
			if p == 0 then return makeOne() end
			if a == 1 then return makeOne() end
			if isNan(a) or isNan(p) then return makeNaN() end
			if a == 0 then return if p < 0 then makeInfinity(1) else makeZero() end
			if a < 0 and (isInf(p) or p ~= floor(p)) then return makeNaN() end
			if p == 0.5 then return ApexNum.sqrt(a) end
			if p == 2 then return ApexNum.square(a) end
			if p == 3 then return ApexNum.cube(a) end
			local native = a ^ p
			if isNan(native) or isInf(a) or isInf(p) or (abs(native) >= MIN_NORMAL and abs(native) < HUGE) then return fromNumber(native) end
			return powTrusted(fromNumber(a), fromNumber(p))
		end
		local a = if tb == "table" and (base :: any).__ApexToken == VALUE_TOKEN then base :: Value else coerce(base)
		local p = if te == "table" and (exponent :: any).__ApexToken == VALUE_TOKEN then exponent :: Value else coerce(exponent)
		if a.Layer == COORD_1 and a.Mag > 309 and p.Layer == EMPTY_COORD and p.Rank == EMPTY_COORD and p.Flags == 0 and p.Mag <= MAX_SAFE_INTEGER then
			return powNativeExponentTrusted(a,p.Mag*p.Sign)
		end
		return powTrusted(a, p)
	end

	local function nativeRootBox(n: number, root: number, degree: number): Value
		local out = fromNumber(root)
		if isNan(root) or isInf(root) or root == 0 then return out end
		-- Small exact integral powers need no intermediate allocation.
		if root == floor(root) and abs(n) <= MAX_SAFE_INTEGER and (if degree == 2 then root*root else root*root*root) == n then return out end
		local product = ApexNum.mul(root,root) :: Value
		if degree == 3 then product = ApexNum.mul(product,root) end
		if not isApproximateTrusted(product) and ApexNum.toNumber(product) == n then return out end
		return withApprox(out)
	end

	function ApexNum.sqrt(value: Input): Value
		if typeof_(value) == "number" then
			local n = value :: number
			if n < 0 then return makeNaN() end
			return nativeRootBox(n,math.sqrt(n),2)
		end

		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if x.Sign < 0 then return makeNaN() end
		if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and x.Mag < EXP_LIMIT and x.Sign > 0 then
			local n = x.Sign*x.Mag
			return nativeRootBox(n,math.sqrt(n),2)
		end
		if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag > 309 then
			local e = x.Mag * (0.5)
			if e > 308 and e < HUGE then return makeRawTrusted(1,x.Flags,e,COORD_1) end
		end
		local n = toFiniteNumberOrNil(x)
		if n ~= nil and (n == 0 or abs(n) >= MIN_NORMAL) then return withApproxFrom1(nativeRootBox(n,math.sqrt(n),2), x) end
		local out = pow10TrustedValue(mulTrusted(log10AbsTrusted(x), VALUE_HALF))
		return withApproxFrom1(out, x)
	end

	local function cubeRoot(n: number): number
		local x = abs(n)
		if x == 0 or x == HUGE then return n end
		local a = x ^ (1/3)
		a += (x / (a*a) - a) / 3
		return if n < 0 then -a else a
	end

	function ApexNum.cbrt(value: Input): Value
		if typeof_(value) == "number" then
			local n = value :: number
			return nativeRootBox(n,cubeRoot(n),3)
		end

		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and x.Mag < EXP_LIMIT then
			local n = x.Sign*x.Mag
			return nativeRootBox(n,cubeRoot(n),3)
		end
		if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag > 309 then
			local e = x.Mag / 3
			if e > 308 and e < HUGE then
				local flags = if x.Mag % 3 == 0 and x.Mag == floor(x.Mag) then x.Flags else bor(x.Flags,FLAG_APPROXIMATE)
				return makeRawTrusted(x.Sign,flags,e,COORD_1)
			end
		end
		local n = toFiniteNumberOrNil(x)
		if n ~= nil and (n == 0 or abs(n) >= MIN_NORMAL) then
			return withApproxFrom1(nativeRootBox(n,cubeRoot(n),3),x)
		end

		local out = pow10TrustedValue(mulTrusted(log10AbsTrusted(x), VALUE_THIRD))
		out = withApproxFrom1(out, x)
		return if x.Sign < 0 then negTrusted(out) else out
	end

	function ApexNum.square(value: Input): Value
		if typeof_(value) == "number" then
			local n = value :: number
			return ApexNum.mul(n,n)
		end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag > 309 then
			local e = x.Mag * 2
			if e > 308 and e < HUGE then return makeRawTrusted(1,x.Flags,e,COORD_1) end
		end
		local fast = smallPower(x,2)
		if fast ~= nil then return fast end
		return mulTrusted(x,x)
	end

	function ApexNum.cube(value: Input): Value
		if typeof_(value) == "number" then
			local n = value :: number
			local cubed = n*n*n
			if abs(cubed) <= MAX_SAFE_INTEGER and n == floor(n) then return fromNumber(cubed) end
			return ApexNum.mul(ApexNum.mul(n,n),n)
		end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag > 309 then
			local e = x.Mag * 3
			if e > 308 and e < HUGE then return makeRawTrusted(x.Sign,if e > MAX_SAFE_INTEGER then bor(x.Flags,FLAG_APPROXIMATE) else x.Flags,e,COORD_1) end
		end
		local fast = smallPower(x,3)
		if fast ~= nil then return fast end
		return mulTrusted(mulTrusted(x,x),x)
	end

	do
		-- Multiply residues without forming an inexact product above 2^53.
		local function mulMod(a: number,b: number,d: number): number
			if d <= 94906265 then return math.fmod(a*b,d) end
			local r = 0
			while b > 0 do
				if b % 2 == 1 then r = if r >= d-a then r-(d-a) else r+a end
				b = math.floor(b/2)
				if b > 0 then a = if a >= d-a then a-(d-a) else a+a end
			end
			return r
		end

		-- Subtract exact exponents before any conversion to a native float.
		local function powerExponent(x: Value): number?
			if x.Rank ~= EMPTY_COORD or x.Flags > FLAG_RECIPROCAL or x.Sign == 0 then return nil end
			local e = x.Mag
			if x.Layer == EMPTY_COORD then
				if e < 1 or e > 1e15 then return nil end
				local k = math.round(math.log10(e))
				if e ~= 10^k and (x.Flags ~= FLAG_RECIPROCAL or 1/e ~= 10^(-k)) then return nil end
				e = k
			elseif x.Layer ~= COORD_1 or e > MAX_SAFE_INTEGER or e ~= floor(e) then
				return nil
			end
			return if x.Flags == FLAG_RECIPROCAL then -e else e
		end

		local function powerDifference(x: Value,y: Value): number?
			local a = powerExponent(x)
			if a == nil then return nil end
			local b = powerExponent(y)
			if b == nil or a < b then return nil end
			return a-b
		end

		local function decimalResidue(x: Value,y: Value,truncating: boolean): number?
			if x.Layer ~= COORD_1 or x.Rank ~= EMPTY_COORD or x.Flags ~= 0 or x.Mag < 1 or x.Mag > MAX_SAFE_INTEGER or x.Mag ~= math.floor(x.Mag) then return nil end
			local d = y.Mag
			if y.Flags ~= 0 or y.Layer ~= EMPTY_COORD or y.Rank ~= EMPTY_COORD or d < 1 or d > MAX_SAFE_INTEGER or d ~= math.floor(d) then return nil end
			if d == 1 or d == 2 then return 0 end
			local n,base,r = x.Mag,10%d,1
			while n > 0 do
				if n%2 == 1 then r = mulMod(r,base,d) end
				n = math.floor(n/2)
				if n > 0 then base = mulMod(base,base,d) end
			end
			if r == 0 then return 0 end
			if truncating or x.Sign == y.Sign then return x.Sign*r end
			return y.Sign*(d-r)
		end

		-- A single-layer logarithmic pair can retain a useful fractional quotient even
		-- when neither operand fits in f64. Reject cancellation near integer boundaries.
		-- This is an approximate residual, never an exact integer remainder guarantee.
		local function approximateLogQuotient(x: Value, y: Value): (number?, number?)
			if x.Layer ~= COORD_1 or y.Layer ~= COORD_1 or x.Rank ~= EMPTY_COORD or y.Rank ~= EMPTY_COORD then return nil, nil end
			if x.Sign == 0 or y.Sign == 0 or isNan(x.Mag) or isNan(y.Mag) or x.Mag == HUGE or y.Mag == HUGE then return nil, nil end
			local lx = if isReciprocalTrusted(x) then -x.Mag else x.Mag
			local ly = if isReciprocalTrusted(y) then -y.Mag else y.Mag
			local delta = lx - ly
			if delta < 0 or delta > 6 then return nil, nil end
			local ratio = 10 ^ delta
			local q = floor(ratio)
			local f = ratio - q
			local errorBound = 8 * FLOAT_EPSILON * (1 + LN10 * (abs(lx) + abs(ly))) * ratio
			if f <= errorBound or 1 - f <= errorBound then return nil, nil end
			return q, f
		end

		local function approximateRemainder(x: Value, y: Value, fraction: number, truncating: boolean): Value
			if truncating then
				local result = mulTrusted(y, fromNumber(if x.Sign == y.Sign then fraction else -fraction))
				return withApprox(result)
			end
			local f = if x.Sign == y.Sign then fraction else 1 - fraction
			return withApprox(mulTrusted(y, fromNumber(f)))
		end

		-- Compute a safe quotient digit by digit, including when 10^n itself is inexact in f64.
		local function decimalQuotient(x: Value,y: Value,remainder: number): Value
			local d = y.Mag
			if d == 1 then return if y.Sign < 0 then negTrusted(x) else cloneValue(x) end
			if x.Mag <= 31 then
				local q,r = 0,1
				for _=1,x.Mag do
					local term,digit = r,0
					r = 0
					for _=1,10 do
						if r >= d-term then
							r -= d-term
							digit += 1
						else
							r += term
						end
					end
					q = q*10+digit
					if q > MAX_SAFE_INTEGER then break end
				end
				if x.Sign ~= y.Sign and remainder ~= 0 then q += 1 end
				if q <= MAX_SAFE_INTEGER then return fromNumber(x.Sign*y.Sign*q) end
			end
			local q = divTrusted(x,y)
			return if remainder == 0 then q else withApprox(q)
		end

	function ApexNum.mod(a: Input, b: Input): Value
		if typeof_(a) == "number" and typeof_(b) == "number" then
			local x = a :: number
			local y = b :: number
			if abs(x) < HUGE and abs(y) < HUGE and y ~= 0 then
				local r = math.fmod(x,y)
				if r ~= 0 and (r < 0) ~= (y < 0) then r += y end
				return fromNumber(r)
			end
			if isNan(x) or isNan(y) or y == 0 or isInf(x) then return makeNaN() end
			if isInf(y) then
				if x == 0 or (x > 0) == (y > 0) then return fromNumber(x) end
				return fromNumber(y)
			end
			return fromNumber(x % y)
		end

		if type(a) == "table" and type(b) == "table" and a.__ApexToken == VALUE_TOKEN and b.__ApexToken == VALUE_TOKEN
			and a.Flags == 0 and b.Flags == 0 and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD
			and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD and b.Sign ~= 0 and a.Mag < HUGE and b.Mag < HUGE then
			local x,y = a.Mag*a.Sign,b.Mag*b.Sign
			local r = math.fmod(x,y)
			if r ~= 0 and (r < 0) ~= (y < 0) then r += y end
			return fromNumber(r)
		end
		local ax = coerce(a)
		local bx = coerce(b)
		if isNan(ax.Mag) or isNan(bx.Mag) or bx.Sign == 0 then return makeNaN() end
		if ax.Mag == HUGE then return makeNaN() end
		if ax.Sign == 0 then return makeZero() end
		if bx.Mag == HUGE then return if ax.Sign == bx.Sign then cloneValue(ax) else cloneValue(bx) end

		if bx.Layer == COORD_1 or bx.Flags == FLAG_RECIPROCAL then
			local gap = powerDifference(ax,bx)
			if gap ~= nil then return makeZero() end
		end
		if ax.Layer == COORD_1 then
			local residue = decimalResidue(ax,bx,false)
			if residue ~= nil then return fromNumber(residue) end
		end
		if isReciprocalTrusted(ax) and absCmp(ax,bx) < 0 then
			if ax.Sign ~= bx.Sign then return withApproxFrom2(addTrusted(ax,bx,false),ax,bx) end
			return cloneValue(ax)
		end
		if isApproximateTrusted(ax) and ax.Layer == COORD_1 and not isReciprocalTrusted(ax)
			and ax.Mag >= LOG10_EXP_LIMIT and bx.Layer == EMPTY_COORD and bx.Rank == EMPTY_COORD and bx.Mag <= MAX_SAFE_INTEGER then
			return makeNaN()
		end
		local x = toFiniteNumberOrNil(ax)
		local y = toFiniteNumberOrNil(bx)
		if x ~= nil and y ~= nil and y ~= 0 then
			return withApproxFrom2(ApexNum.mod(x,y), ax, bx)
		end

		-- Exact symbolic integer remainders for the most common tiny divisors.
		-- These avoid returning NaN for values such as 10^1000 % 2.
		if y ~= nil and isIntegerTrusted(ax) then
			local ay = abs(y)
			if ay == 1 then return makeZero() end
			if ay == 2 then
				local parity = parityTrusted(ax)
				if parity ~= nil then
					if parity == 0 then return makeZero() end
					return fromNumber(if y < 0 then -1 else 1)
				end
			end
		end

		if sameAbsCore(ax, bx) then return makeZero() end
		if absCmp(ax, bx) < 0 then
			if ax.Sign == 0 or ax.Sign == bx.Sign then return cloneValue(ax) end
			return withApproxFrom2(addTrusted(ax, bx, false), ax, bx)
		end
		local _, fraction = approximateLogQuotient(ax, bx)
		if fraction ~= nil then return approximateRemainder(ax, bx, fraction, false) end
		return makeNaN()
	end

	-- Truncating remainder, distinct from mod(): rem(-5,3)=-2 while mod(-5,3)=1.
	function ApexNum.rem(a: Input, b: Input): Value
		if typeof_(a) == "number" and typeof_(b) == "number" then
			local x, y = a :: number, b :: number
			if abs(x) < HUGE and abs(y) < HUGE and y ~= 0 then return fromNumber(math.fmod(x,y)) end
		end
		if type(a) == "table" and type(b) == "table" and a.__ApexToken == VALUE_TOKEN and b.__ApexToken == VALUE_TOKEN
			and a.Flags == 0 and b.Flags == 0 and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD
			and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD and b.Sign ~= 0 and a.Mag < HUGE and b.Mag < HUGE then
			local x,y = a.Mag*a.Sign,b.Mag*b.Sign
			return fromNumber(math.fmod(x,y))
		end
		local ax = coerce(a)
		local bx = coerce(b)
		if isNan(ax.Mag) or isNan(bx.Mag) or bx.Sign == 0 then return makeNaN() end
		if ax.Mag == HUGE then return makeNaN() end
		if bx.Mag == HUGE then return cloneValue(ax) end
		if ax.Sign == 0 then return makeZero() end

		if bx.Layer == COORD_1 or bx.Flags == FLAG_RECIPROCAL then
			local gap = powerDifference(ax,bx)
			if gap ~= nil then return makeZero() end
		end
		if ax.Layer == COORD_1 then
			local residue = decimalResidue(ax,bx,true)
			if residue ~= nil then return fromNumber(residue) end
		end
		if isReciprocalTrusted(ax) and absCmp(ax,bx) < 0 then
			return cloneValue(ax)
		end
		if isApproximateTrusted(ax) and ax.Layer == COORD_1 and not isReciprocalTrusted(ax)
			and ax.Mag >= LOG10_EXP_LIMIT and bx.Layer == EMPTY_COORD and bx.Rank == EMPTY_COORD and bx.Mag <= MAX_SAFE_INTEGER then
			return makeNaN()
		end
		local x = toFiniteNumberOrNil(ax)
		local y = toFiniteNumberOrNil(bx)
		if x ~= nil and y ~= nil then
			return withApproxFrom2(fromNumber(math.fmod(x,y)), ax, bx)
		end

		if y ~= nil and isIntegerTrusted(ax) then
			local ay = abs(y)
			if ay == 1 then return makeZero() end
			if ay == 2 then
				local parity = parityTrusted(ax)
				if parity ~= nil then
					if parity == 0 then return makeZero() end
					return fromNumber(if ax.Sign < 0 then -1 else 1)
				end
			end
		end

		if sameAbsCore(ax, bx) then return makeZero() end
		if absCmp(ax, bx) < 0 then return cloneValue(ax) end
		local _, fraction = approximateLogQuotient(ax, bx)
		if fraction ~= nil then return approximateRemainder(ax, bx, fraction, true) end
		return makeNaN()
	end

	-- Floor quotient + modulo pair. The remainder always matches mod().
	function ApexNum.divmod(a: Input, b: Input): (Value, Value)
		if typeof_(a) == "number" and typeof_(b) == "number" then
			local x, y = a :: number, b :: number
			if abs(x) < HUGE and abs(y) < HUGE and y ~= 0 then
				local r = math.fmod(x,y)
				-- x-r can round away the remainder even for an exactly representable quotient.
				if math.abs(x) > MAX_SAFE_INTEGER and math.abs(y) >= 1 and math.abs(x/y) <= MAX_SAFE_INTEGER and r ~= 0 then
					local left,step,bit,q = math.abs(x),math.abs(y),1,0
					while step <= left*0.5 do
						step *= 2
						bit *= 2
					end
					while bit >= 1 do
						if left >= step then
							left -= step
							q += bit
						end
						step *= 0.5
						bit *= 0.5
					end
					if (x < 0) ~= (y < 0) then q,r = -q-1,r+y end
					return fromNumber(q),fromNumber(r)
				end
				local q = math.round((x-r)/y)
				if r ~= 0 and (r < 0) ~= (y < 0) then r, q = r+y, q-1 end
				if abs(q) == HUGE then return ApexNum.div(x,y), fromNumber(r) end
				return fromNumber(q), fromNumber(r)
			end
		end
		if type(a) == "table" and type(b) == "table" and a.__ApexToken == VALUE_TOKEN and b.__ApexToken == VALUE_TOKEN
			and a.Flags == 0 and b.Flags == 0 and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD
			and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD and b.Sign ~= 0 and a.Mag < HUGE and b.Mag < HUGE then
			local x,y = a.Mag*a.Sign,b.Mag*b.Sign
			return ApexNum.divmod(x,y)
		end
		local ax = coerce(a)
		local bx = coerce(b)
		if isNan(ax.Mag) or isNan(bx.Mag) or bx.Sign == 0 or ax.Mag == HUGE then
			local nan = makeNaN()
			return nan, cloneValue(nan)
		end
		if bx.Mag == HUGE then
			if ax.Sign == 0 or ax.Sign == bx.Sign then return makeZero(), cloneValue(ax) end
			return fromNumber(-1), cloneValue(bx)
		end

		if bx.Layer == COORD_1 or bx.Flags == FLAG_RECIPROCAL then
			local gap = powerDifference(ax,bx)
			if gap ~= nil then
				local q = pow10NativeValue(gap)
				if ax.Sign ~= bx.Sign then q = negTrusted(q) end
				if gap > MAX_SAFE_INTEGER then q = withApprox(q) end
				return q,makeZero()
			end
		end
		if ax.Layer == COORD_1 then
			local residue = decimalResidue(ax,bx,false)
			if residue ~= nil then return decimalQuotient(ax,bx,residue),fromNumber(residue) end
		end
		if ax.Sign == 0 then return makeZero(),makeZero() end
		if absCmp(ax,bx) < 0 then
			return fromNumber(if ax.Sign == bx.Sign then 0 else -1),ApexNum.mod(ax,bx)
		end
		if isApproximateTrusted(ax) and ax.Layer == COORD_1 and not isReciprocalTrusted(ax)
			and ax.Mag >= LOG10_EXP_LIMIT and bx.Layer == EMPTY_COORD and bx.Rank == EMPTY_COORD and bx.Mag <= MAX_SAFE_INTEGER then
			return makeNaN(),makeNaN()
		end
		local x = toFiniteNumberOrNil(ax)
		local y = toFiniteNumberOrNil(bx)
		if x ~= nil and y ~= nil then
			local q,r = ApexNum.divmod(x,y)
			return withApproxFrom2(q,ax,bx),withApproxFrom2(r,ax,bx)
		end

		if ax.Sign == 0 then return makeZero(), makeZero() end
		if y ~= nil and abs(y) == 1 and isIntegerTrusted(ax) then
			local quotient = if y < 0 then negTrusted(ax) else cloneValue(ax)
			return quotient, makeZero()
		end
		if sameAbsCore(ax, bx) then
			local q = ax.Sign * bx.Sign
			return fromNumber(q), makeZero()
		end
		local q, fraction = approximateLogQuotient(ax, bx)
		if q ~= nil and fraction ~= nil then
			local quotient = if ax.Sign == bx.Sign then q else -q - 1
			return withApprox(fromNumber(quotient)), approximateRemainder(ax, bx, fraction, false)
		end

		local nan = makeNaN()
		return nan, cloneValue(nan)
	end

	end

	do
		local function integerKernel(value: Input): number?
			local n: number?
			if type(value) == "number" then n = value
			elseif type(value) == "table" and value.__ApexToken == VALUE_TOKEN and value.Flags == 0 and value.Layer == EMPTY_COORD and value.Rank == EMPTY_COORD then
				local mag = value.Mag
				return if mag <= MAX_SAFE_INTEGER and mag == floor(mag) then mag else nil
			else
				local x = coerce(value)
				if isApproximateTrusted(x) then return nil end
				n = toFiniteNumberOrNil(x)
			end
			if not n or abs(n) > MAX_SAFE_INTEGER or n ~= floor(n) then return nil end
			return abs(n)
		end
		local integer: typeof(integerKernel)
		integer = integerKernel
		local function gcd(x: number,y: number): number
			while y ~= 0 do x,y = y,math.fmod(x,y) end
			return x
		end
		function ApexNum.gcd(a: Input, b: Input): Value
			local x,y = integer(a),integer(b)
			if not x or not y then return makeNaN() end
			return fromNumber(gcd(x,y))
		end
		function ApexNum.lcm(a: Input, b: Input): Value
			local x,y = integer(a),integer(b)
			if not x or not y then return makeNaN() end
			if x == 0 or y == 0 then return makeZero() end
			local n = (x/gcd(x,y))*y
			return if n <= MAX_SAFE_INTEGER then fromNumber(n) else withApprox(fromNumber(n))
		end
	end

	function ApexNum.exp(value: Input): Value
		if typeof_(value) == "number" then
			local n = value :: number
			if isNan(n) then return makeNaN() end
			if n == HUGE then return makeInfinity(1) end
			if n == -HUGE then return makeZero() end
			local native = math.exp(n)
			if native >= MIN_NORMAL and native < HUGE then return if n == 0 then makeOne() else withApprox(fromNumber(native)) end
			return withApprox(pow10NativeValue(n * INV_LN10))
		end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		local n = toFiniteNumberOrNil(x)
		if n ~= nil then return withApproxFrom1(ApexNum.exp(n),x) end
		return withApprox(pow10TrustedValue(mulTrusted(x, VALUE_INV_LN10)))
	end

	function ApexNum.exp2(value: Input): Value
		if typeof_(value) == "number" then
			local n = value :: number
			if isNan(n) then return makeNaN() end
			local native = 2 ^ n
			if native >= MIN_NORMAL and native < HUGE then return if n == floor(n) then fromNumber(native) else withApprox(fromNumber(native)) end
			return withApprox(pow10NativeValue(n * LOG10_2))
		end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		local n = toFiniteNumberOrNil(x)
		if n ~= nil then return withApproxFrom1(ApexNum.exp2(n),x) end
		return withApprox(pow10TrustedValue(mulTrusted(x, VALUE_LOG10_2)))
	end

	function ApexNum.log2(value: Input): Value
		if typeof_(value) == "number" then
			local n = value :: number
			if n < 0 or isNan(n) then return makeNaN() end
			if n == 0 then return makeInfinity(-1) end
			local m,e = math.frexp(n)
			if m == 0.5 then return fromNumber(e-1) end
			return withApprox(fromNumber(math.log(n,2)))
		end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if x.Sign < 0 or isNan(x.Mag) then return makeNaN() end
		if x.Sign == 0 then return makeInfinity(-1) end
		if #x.Layer == 0 and #x.Rank == 0 then
			local m,e = math.frexp(x.Mag)
			if m == 0.5 then return withApproxFrom1(fromNumber(if isReciprocalTrusted(x) then 1-e else e-1),x) end
			local n = math.log(x.Mag,2)
			return withApprox(fromNumber(if isReciprocalTrusted(x) then -n else n))
		end
		return withApprox(mulTrusted(log10AbsTrusted(x), VALUE_LOG2_10))
	end

	function ApexNum.log1p(value: Input): Value
		if typeof_(value) == "number" then
			local n = value :: number
			if isNan(n) or n < -1 then return makeNaN() end
			if n == -1 then return makeInfinity(-1) end
			if n == HUGE then return makeInfinity(1) end
			return withApprox(fromNumber(log1pStable(n)))
		end

		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if isNan(x.Mag) then return makeNaN() end
		if x.Sign < 0 and not isReciprocalTrusted(x) then
			if x.Mag == 1 and #x.Layer == 0 and #x.Rank == 0 then return makeInfinity(-1) end
			return makeNaN()
		end
		if x.Mag == HUGE then return if x.Sign > 0 then makeInfinity(1) else makeNaN() end

		if isReciprocalTrusted(x) and #x.Layer > 0 and (x.Layer ~= COORD_1 or x.Mag >= 308) then return withApprox(cloneValue(x)) end
		-- Near -1 use the retained reciprocal denominator directly instead of
		-- subtracting a rounded reciprocal from 1.
		if x.Sign < 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and isReciprocalTrusted(x) and x.Mag > 1 and x.Mag < 2 then
			return withApprox(fromNumber(math.log((x.Mag - 1) / x.Mag)))
		end
		local n = toFiniteNumberOrNil(x)
		if n ~= nil then return withApprox(fromNumber(log1pStable(n))) end

		-- For |x| << 1, log(1+x) = x + O(x^2). This avoids losing x when
		-- 1+x rounds structurally back to 1.
		if isReciprocalTrusted(x) then return withApprox(cloneValue(x)) end

		-- For enormous positive x, log(1+x) and log(x) are indistinguishable at
		-- ApexNum's retained precision.
		if x.Sign > 0 then return withApprox(ApexNum.ln(x)) end
		return ApexNum.ln(ApexNum.add(1, x))
	end

	function ApexNum.expm1(value: Input): Value
		if typeof_(value) == "number" then
			local n = value :: number
			if isNan(n) then return makeNaN() end
			if n == HUGE then return makeInfinity(1) end
			if n == -HUGE then return fromNumber(-1) end
			local native = expMinusOne(n)
			if not isInf(native) then return withApprox(fromNumber(native)) end
			return ApexNum.sub(ApexNum.exp(n), 1)
		end

		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if isNan(x.Mag) then return makeNaN() end
		if x.Mag == HUGE then return if x.Sign > 0 then makeInfinity(1) else fromNumber(-1) end
		if isReciprocalTrusted(x) and #x.Layer > 0 and (x.Layer ~= COORD_1 or x.Mag >= 308) then return withApprox(cloneValue(x)) end
		local n = toFiniteNumberOrNil(x)
		if n ~= nil then return withApproxFrom1(ApexNum.expm1(n), x) end
		if isReciprocalTrusted(x) then return withApprox(cloneValue(x)) end
		if x.Sign < 0 then return withApprox(fromNumber(-1)) end
		return withApprox(ApexNum.exp(x))
	end

	function ApexNum.root(value: Input, degree: Input): Value
		if degree == 2 then return ApexNum.sqrt(value) end
		if degree == 3 then return ApexNum.cbrt(value) end
		if type(value) == "number" and type(degree) == "number" and degree ~= 0 and abs(degree) < HUGE and abs(value) < HUGE then
			if value < 0 and (degree % 2 ~= 1 or abs(degree) > MAX_SAFE_INTEGER) then return makeNaN() end
			local r = abs(value) ^ (1 / degree)
			if r >= MIN_NORMAL and r < HUGE then
				local out=fromNumber(if value < 0 then -r else r)
				return if degree==1 or r==1 or (degree>0 and degree==floor(degree) and r==floor(r) and r^degree==abs(value) and abs(value)<=MAX_SAFE_INTEGER) then out else withApprox(out)
			end
		end
		if type(value) == "table" and type(degree) == "table" and value.__ApexToken == VALUE_TOKEN and degree.__ApexToken == VALUE_TOKEN
			and value.Flags == 0 and degree.Flags == 0 and value.Rank == EMPTY_COORD and degree.Rank == EMPTY_COORD
			and value.Layer == EMPTY_COORD and degree.Layer == EMPTY_COORD and degree.Mag < HUGE and value.Mag < HUGE then
			return ApexNum.root(value.Sign*value.Mag,degree.Sign*degree.Mag)
		end
		local d = coerce(degree)
		if #d.Layer == 0 and #d.Rank == 0 and d.Flags == 0 and d.Sign == 1 then
			if d.Mag == 2 then return ApexNum.sqrt(value) end
			if d.Mag == 3 then return ApexNum.cbrt(value) end
		end
		if isNan(d.Mag) or d.Sign == 0 or d.Mag == HUGE then return makeNaN() end

		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if isNan(x.Mag) then return makeNaN() end
		if x.Sign == 0 then
			return if d.Sign < 0 then makeInfinity(1) else makeZero()
		end

		-- Divide the stored exponent once. Multiplying by a rounded reciprocal can lose whole decades.
		if x.Layer == COORD_1 and x.Rank == EMPTY_COORD and x.Mag > 308 and d.Layer == EMPTY_COORD and d.Rank == EMPTY_COORD and d.Flags == 0 then
			if x.Sign < 0 and (d.Mag ~= floor(d.Mag) or d.Mag%2 ~= 1) then return makeNaN() end
			local e = x.Mag/d.Mag
			if e > 308 then
				local flags = if d.Sign < 0 then bit32.bxor(x.Flags,FLAG_RECIPROCAL) else x.Flags
				if math.fmod(x.Mag,d.Mag) ~= 0 then flags = bor(flags,FLAG_APPROXIMATE) end
				return makeRawTrusted(x.Sign,flags,e,COORD_1)
			end
			local signed = if isReciprocalTrusted(x) then -d.Sign*e else d.Sign*e
			local result = applyResultSign(pow10NativeValue(signed),x.Sign)
			return if math.fmod(x.Mag,d.Mag) ~= 0 then withApprox(result) else withApproxFrom1(result,x)
		end
		if x.Sign < 0 then
			if not isIntegerTrusted(d) or parityTrusted(d) ~= 1 then return makeNaN() end
			local out = powTrusted(absTrusted(x), recipTrustedValue(d))
			return negTrusted(out)
		end
		return powTrusted(x, recipTrustedValue(d))
	end

	ApexNum.nthRoot = ApexNum.root

	function ApexNum.clamp(value: Input, minimum: Input, maximum: Input): Value
		if type(value) == "number" and type(minimum) == "number" and type(maximum) == "number" then
			if not (minimum <= maximum) or value ~= value then return makeNaN() end
			return fromNumber(math.clamp(value,minimum,maximum))
		end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		local lo = coerce(minimum)
		local hi = coerce(maximum)
		if isNan(x.Mag) or isNan(lo.Mag) or isNan(hi.Mag) then return makeNaN() end
		if cmpTrusted(lo, hi) > 0 then return makeNaN() end
		if cmpTrusted(x, lo) < 0 then return cloneValue(lo) end
		if cmpTrusted(x, hi) > 0 then return cloneValue(hi) end
		return cloneValue(x)
	end

	function ApexNum.lerp(a: Input, b: Input, alpha: Input): Value
		if type(a) == "table" and type(b) == "table" and type(alpha) == "number" and a.__ApexToken == VALUE_TOKEN and b.__ApexToken == VALUE_TOKEN and a.Flags == 0 and b.Flags == 0 and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD then
			a,b = a.Sign*a.Mag,b.Sign*b.Mag
		end
		if type(a) == "number" and type(b) == "number" and type(alpha) == "number" and abs(a) < HUGE and abs(b) < HUGE and alpha >= 0 and alpha <= 1 then
			if a == b or alpha == 0 then return fromNumber(a) end
			if alpha == 1 then return fromNumber(b) end
			if (a < 0) ~= (b < 0) then return fromNumber((1-alpha)*a + alpha*b) end
			return fromNumber(if alpha <= 0.5 then a + alpha*(b-a) else b + (1-alpha)*(a-b))
		end
		local t = coerce(alpha)
		if isNan(t.Mag) then return makeNaN() end
		if t.Sign == 0 then return cloneValue(coerce(a)) end
		if t.Sign > 0 and not isReciprocalTrusted(t) and #t.Layer == 0 and #t.Rank == 0 and t.Mag == 1 then return cloneValue(coerce(b)) end

		local x = coerce(a)
		local y = coerce(b)
		if isNan(x.Mag) or isNan(y.Mag) then return makeNaN() end
		if sameCore(x, y) then return cloneValue(x) end
		-- Convex interpolation must not erase a small endpoint by subtracting
		-- nearly equal large values. Use weights for opposite signs and the
		-- nearer endpoint for same-sign inputs, including layered values.
		local tn = if type(alpha) == "number" then alpha else toFiniteNumberOrNil(t)
		if tn ~= nil and tn > 0 and tn < 1 and x.Mag < HUGE and y.Mag < HUGE then
			local complement = withApproxFrom1(fromNumber(1 - tn), t)
			if x.Sign ~= y.Sign then
				if tn == 0.5 and sameAbsCore(x, y) then return makeZero() end
				return addTrusted(mulTrusted(x, complement), mulTrusted(y, t), false)
			end
			if tn > 0.5 then
				return addTrusted(y, mulTrusted(addTrusted(x, y, true), complement), false)
			end
		end
		return addTrusted(x, mulTrusted(addTrusted(y, x, true), t), false)
	end

	function ApexNum.inverseLerp(a: Input, b: Input, value: Input): Value
		if type(a) == "table" and type(b) == "table" and type(value) == "number" and a.__ApexToken == VALUE_TOKEN and b.__ApexToken == VALUE_TOKEN and a.Flags == 0 and b.Flags == 0 and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD then
			a,b = a.Sign*a.Mag,b.Sign*b.Mag
		end
		if type(a) == "number" and type(b) == "number" and type(value) == "number" and abs(a) < HUGE and abs(b) < HUGE and abs(value) < HUGE then
			if a == b then return makeNaN() end
			local num, den = value - a, b - a
			if abs(num) == HUGE or abs(den) == HUGE then num, den = value*0.5 - a*0.5, b*0.5 - a*0.5 end
			local ratio = num / den
			if value == a or (abs(ratio) >= MIN_NORMAL and abs(ratio) < HUGE) then return fromNumber(ratio) end
		end
		local x = coerce(a)
		local y = coerce(b)
		local v = coerce(value)
		if isNan(x.Mag) or isNan(y.Mag) or isNan(v.Mag) then return makeNaN() end
		if sameCore(x, y) then return makeNaN() end
		if v.Sign == 0 and x.Sign ~= y.Sign and x.Mag < HUGE and sameAbsCore(x,y) then
			return withApproxFrom2(fromNumber(0.5),x,y)
		end
		local span = addTrusted(y, x, true)
		return divTrusted(addTrusted(v, x, true), span)
	end

	function ApexNum.hypot(a: Input, b: Input): Value
		if type(a) == "number" and type(b) == "number" and abs(a) < HUGE and abs(b) < HUGE then
			local hi, lo = max(abs(a),abs(b)), min(abs(a),abs(b))
			if lo == 0 then return fromNumber(hi) end
			local ratio = lo / hi
			local result = hi * math.sqrt(1 + ratio * ratio)
			if result < HUGE then return fromNumber(result) end
		end
		local x = coerce(a)
		local y = coerce(b)
		-- IEEE/libm hypot treats infinity as dominant even when the other input is NaN.
		if x.Mag == HUGE or y.Mag == HUGE then return makeInfinity(1) end
		if isNan(x.Mag) or isNan(y.Mag) then return makeNaN() end

		if x.Sign == 0 then return absTrusted(y) end
		if y.Sign == 0 then return absTrusted(x) end
		local xn = toFiniteNumberOrNil(x)
		local yn = toFiniteNumberOrNil(y)
		if xn ~= nil and yn ~= nil and math.max(abs(xn),abs(yn)) >= MIN_NORMAL then
			local ax = abs(xn)
			local ay = abs(yn)
			local hi = max(ax, ay)
			local lo = min(ax, ay)
			if hi == 0 then return makeZero() end
			local r = lo / hi
			local factor = math.sqrt(1 + r * r)
			local native = hi * factor
			if not isInf(native) then return withApproxFrom2(fromNumber(native), x, y) end
			return withApproxFrom2(ApexNum.mul(fromNumber(hi), factor), x, y)
		end

		return ApexNum.sqrt(ApexNum.add(ApexNum.square(x), ApexNum.square(y)))
	end
	slot_k_powTrusted = powTrusted
	slot_powNativeExponentTrusted = powNativeExponentTrusted
end

-- Special
do
	local COORD_2 = slot_COORD_2
	local EMPTY_COORD = slot_EMPTY_COORD
	local EXP_LIMIT = slot_EXP_LIMIT
	local FLAG_APPROXIMATE = slot_FLAG_APPROXIMATE
	local INV_LN10 = slot_INV_LN10
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local MIN_NORMAL = slot_MIN_NORMAL
	local VALUE_TOKEN = slot_VALUE_TOKEN
	local absTrusted = slot_absTrusted
	local boxResult = slot_boxResult
	local cloneValue = slot_cloneValue
	local coerce = slot_coerce
	local coordCmp = slot_coordCmp
	local coordIsZero = slot_coordIsZero
	local coordToNumber = slot_coordToNumber
	local fromNumber = slot_fromNumber
	local hasHyperTrusted = slot_hasHyperTrusted
	local isApexValue = slot_isApexValue
	local isApproximateTrusted = slot_isApproximateTrusted
	local isInf = slot_isInf
	local isIntegerTrusted = slot_isIntegerTrusted
	local isNan = slot_isNan
	local isReciprocalTrusted = slot_isReciprocalTrusted
	local __k_MAX_EXPLICIT_ITERATIONS = slot_k_MAX_EXPLICIT_ITERATIONS
	local __k_coordAddSmall = slot_k_coordAddSmall
	local __k_coordSubSmall = slot_k_coordSubSmall
	local __k_pow10NativeValue = slot_k_pow10NativeValue
	local log1pStable = slot_log1pStable
	local makeInfinity = slot_makeInfinity
	local makeNaN = slot_makeNaN
	local makeOne = slot_makeOne
	local makeRawTrusted = slot_makeRawTrusted
	local makeZero = slot_makeZero
	local negTrusted = slot_negTrusted
	local normalizeValue = slot_normalizeValue
	local toFiniteNumberOrNil = slot_toFiniteNumberOrNil
	local withApprox = slot_withApprox
	local withApproxFrom1 = slot_withApproxFrom1
	local MAX_EXPLICIT_ITERATIONS = __k_MAX_EXPLICIT_ITERATIONS
	local coordAddSmall = __k_coordAddSmall
	local coordSubSmall = __k_coordSubSmall
	local pow10NativeValue = __k_pow10NativeValue
	local LANCZOS_COEFFS = {
		0.99999999999980993,
		676.5203681218851,
		-1259.1392167224028,
		771.32342877765313,
		-176.61502916214059,
		12.507343278686905,
		-0.13857109526572012,
		9.9843695780195716e-6,
		1.5056327351493116e-7,
	}
	local HALF_LOG_TWO_PI = 0.9189385332046727

	local function sinPi(x: number): number
		local nearest = math.round(x)
		local sine = math.sin(math.pi * (x-nearest))
		return if nearest % 2 == 0 then sine else -sine
	end

	local function logGammaNative(z: number): number
		if z == 1 or z == 2 then return 0 end
		if isNan(z) then return 0 / 0 end
		if z == HUGE then return HUGE end
		if z == -HUGE then return 0 / 0 end
		if z <= 0 and z == floor(z) then return HUGE end
		if abs(z) < 1e-16 then return -math.log(abs(z)) end
		-- log Gamma(1+t) near either positive zero. Avoid cancelling Lanczos terms.
		local t0 = if z < 1.5 then z-1 else z-2
		if abs(t0) <= 0.01 then
			local poly = 0.125509669524743 - t0*0.11133426586956469
			poly = 0.1695571769974082 + t0*(-0.144049896768846 + t0*poly)
			poly = 0.270580808427785 + t0*(-0.207385551028674 + t0*poly)
			poly = 0.8224670334241132 + t0*(-0.4006856343865314 + t0*poly)
			local result = t0*(-0.5772156649015329 + t0*poly)
			return if z < 1.5 then result else result+log1pStable(t0)
		end
		if z < 0.5 then
			return math.log(math.pi) - math.log(abs(sinPi(z))) - logGammaNative(1 - z)
		end
		z -= 1
		local x = LANCZOS_COEFFS[1]
		for i = 2, #LANCZOS_COEFFS do
			x += LANCZOS_COEFFS[i] / (z + i - 1)
		end
		local t = z + 7.5
		return HALF_LOG_TWO_PI + (z + 0.5) * math.log(t) - t + math.log(x)
	end

	function ApexNum.logGamma(value: Input): Value
		if typeof_(value) == "number" then
			local n = value :: number
			if isNan(n) or n == -HUGE then return makeNaN() end
			if n == HUGE then return makeInfinity(1) end
			if n <= 0 and n == floor(n) then return makeInfinity(1) end
			if n >= 1e305 then return ApexNum.logGamma(fromNumber(n)) end
			local lg = logGammaNative(n)
			if isNan(lg) then return makeNaN() end
			return fromNumber(lg)
		end

		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if isNan(x.Mag) then return makeNaN() end
		if x.Mag == HUGE then return if x.Sign > 0 then makeInfinity(1) else makeNaN() end

		local n = toFiniteNumberOrNil(x)
		if n ~= nil and n < 1e305 and (n == 0 or abs(n) >= MIN_NORMAL) then
			if n <= 0 and n == floor(n) then
				if isApproximateTrusted(x) then return makeNaN() end
				return makeInfinity(1)
			end
			return withApproxFrom1(fromNumber(logGammaNative(n)), x)
		end

		-- logGamma is the real log of |Gamma(x)| for negative non-integers.
		-- For |x| -> 0, |Gamma(x)| ~ 1/|x|.
		if isReciprocalTrusted(x) then
			local ax = absTrusted(x)
			return withApprox(ApexNum.neg(ApexNum.ln(ax)))
		end
		if x.Sign <= 0 then return makeNaN() end

		-- Stirling with the first correction term:
		-- log Γ(x) ~= (x-1/2)ln x - x + 1/2 ln(2π) + 1/(12x)
		local term1 = ApexNum.mul(ApexNum.sub(x, 0.5), ApexNum.ln(x))
		local term2 = ApexNum.sub(term1, x)
		local correction = ApexNum.div(1, ApexNum.mul(12, x))
		return withApprox(ApexNum.add(ApexNum.add(term2, HALF_LOG_TWO_PI), correction))
	end

	function ApexNum.gammaSign(value: Input): number
		if type(value) == "number" then
			if value > 0 then return 1 end
			if value ~= value or value == floor(value) then return 0 end
			return if floor(value) % 2 == 0 then 1 else -1
		end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if isNan(x.Mag) or x.Mag == HUGE then
			return if x.Mag == HUGE and x.Sign > 0 then 1 else 0
		end
		local n = toFiniteNumberOrNil(x)
		if n ~= nil then
			if n <= 0 and n == floor(n) then return 0 end
			if n > 0 then return 1 end
			return if sinPi(n) < 0 then -1 else 1
		end
		if isReciprocalTrusted(x) then return x.Sign end
		return if x.Sign > 0 then 1 else 0
	end

	ApexNum.factorial = nil :: any -- forward declaration for gamma
	function ApexNum.gamma(value: Input): Value
		if typeof_(value) == "number" then
			local n = value :: number
			if n >= 1 and n <= 171 and n == floor(n) then return ApexNum.factorial(n-1) end
			if isNan(n) or n == -HUGE then return makeNaN() end
			if n == HUGE then return makeInfinity(1) end
			if n <= 0 and n == floor(n) then return makeNaN() end
			if n >= 1e305 then return ApexNum.exp(ApexNum.logGamma(n)) end
			if abs(n) < 1e-16 then return withApprox(ApexNum.recip(fromNumber(n))) end
			local lg = logGammaNative(n)
			if isNan(lg) then return makeNaN() end
			if lg < 709.782712893384 then
				local g = math.exp(lg)
				if g >= MIN_NORMAL then
					if n < 0 and sinPi(n) < 0 then g = -g end
					return fromNumber(g)
				end
			end
			local out = ApexNum.exp(lg)
			if n < 0 and sinPi(n) < 0 then out = negTrusted(out) end
			return out
		end

		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if isNan(x.Mag) then return makeNaN() end
		if x.Mag == HUGE then return if x.Sign > 0 then makeInfinity(1) else makeNaN() end

		local n = toFiniteNumberOrNil(x)
		if n ~= nil and n < 1e305 then
			if n <= 0 and n == floor(n) then return makeNaN() end
			if n >= 1 and n <= 171 and n == floor(n) then return withApproxFrom1(ApexNum.factorial(n-1),x) end
			if abs(n) < 1e-16 then return withApprox(ApexNum.recip(x)) end
			local lg = logGammaNative(n)
			local out = withApproxFrom1(ApexNum.exp(lg), x)
			if n < 0 and sinPi(n) < 0 then out = negTrusted(out) end
			return out
		end

		-- Gamma(x) ~ 1/x near zero, retaining the real sign on either side.
		if isReciprocalTrusted(x) then
			return withApprox(ApexNum.recip(x))
		end
		if x.Sign <= 0 then return makeNaN() end
		return ApexNum.exp(ApexNum.logGamma(x))
	end

	do
		local factorials = table.create(171,1)
		for i = 2,170 do factorials[i+1] = factorials[i]*i end
		function ApexNum.factorial(value: Input): Value
			local n = if type(value) == "number" then value elseif isApexValue(value) and not isApproximateTrusted(value :: Value) then toFiniteNumberOrNil(value :: Value) else nil
			if n and n >= 0 and n <= 170 and n == floor(n) then return fromNumber(factorials[n+1]) end
			return ApexNum.gamma(ApexNum.add(value,1))
		end
	end

	-- Factorial ratios use the same code for native and boxed integers.
	local stirlingTail: (number)->number
	stirlingTail = function(n: number): number
		local inv = 1/n
		local z = inv*inv
		return inv*(1/12+z*(-1/360+z*(1/1260+z*(-1/1680+z/1188))))
	end

	local logFactorial: (number)->number
	logFactorial = function(n: number): number
		if n < 16 then return logGammaNative(n+1) end
		return (n+0.5)*math.log(n)-n+HALF_LOG_TWO_PI+stirlingTail(n)
	end

	local function largeRatio(n: number,k: number,choose: boolean): Value
		local m = n-k
		local lg
		if m < 16 then
			lg = logFactorial(n)-logFactorial(m)
			if choose then lg -= logFactorial(k) end
		elseif choose and k >= 16 then
			-- Entropy form. Neither n! nor the difference of its two nearly equal logs is formed.
			lg = k*math.log(n/k)-m*log1pStable(-k/n)
			lg += 0.5*(math.log(n/m)-math.log(k))-HALF_LOG_TWO_PI
			lg += stirlingTail(n)-stirlingTail(k)-stirlingTail(m)
		else
			local ratio = if k <= m then log1pStable(-k/n) else math.log(m/n)
			lg = k*math.log(n)-(m+0.5)*ratio-k+stirlingTail(n)-stirlingTail(m)
			if choose then lg -= logFactorial(k) end
		end
		return withApprox(pow10NativeValue(lg*INV_LN10))
	end

	local function ratioInteger(v: Input): number?
		if type(v) == "number" then return v end
		local x = coerce(v)
		if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD then return x.Sign*x.Mag end
		return nil
	end

	local function factorialRatio(nValue: Input,kValue: Input,choose: boolean): Value
		local n,k = ratioInteger(nValue),ratioInteger(kValue)
		if not k or not (k >= 0 and k <= MAX_SAFE_INTEGER and k == floor(k)) then return makeNaN() end
		if n and n <= MAX_SAFE_INTEGER then
			if n < 0 or n ~= floor(n) then return makeNaN() end
			if k > n then return makeZero() end
			if choose then k = min(k,n-k) end
			if k == 0 then return makeOne() end
			if k == 1 then return fromNumber(n) end
			if k > 128 then return largeRatio(n,k,choose) end
			local result = 1
			for i=1,k do
				local factor = n-(i-1)
				if not choose then
					result *= factor
				elseif result <= MAX_SAFE_INTEGER and result > MAX_SAFE_INTEGER/factor then
					local a,b = factor,i
					while b > 0 do a,b = b,math.fmod(a,b) end
					result = (result/(i/a))*(factor/a)
				else
					result = result*factor/i
				end
				if result == HUGE then return largeRatio(n,k,choose) end
			end
			return fromNumber(result)
		end
		local x = coerce(nValue)
		if not (x.Sign > 0 and x.Mag < HUGE and isIntegerTrusted(x)) then return makeNaN() end
		if k == 0 then return makeOne() end
		if k == 1 then return cloneValue(x) end
		-- When n is layered and k approaches n, keep the native ratio where available.
		local nn = toFiniteNumberOrNil(x)
		if nn and nn >= MAX_SAFE_INTEGER and nn < 1e300 then
			if choose then k = min(k,nn-k) end
			if k == 0 then return makeOne() end
			return largeRatio(nn,k,choose)
		end
		local lg = ApexNum.mul(ApexNum.ln(x),k)
		if choose then lg = ApexNum.sub(lg,logFactorial(k)) end
		return withApprox(ApexNum.exp(lg))
	end

	function ApexNum.binomial(nValue: Input,kValue: Input): Value
		return factorialRatio(nValue,kValue,true)
	end

	function ApexNum.permutation(nValue: Input,kValue: Input): Value
		return factorialRatio(nValue,kValue,false)
	end

	function ApexNum.iteratedLog(value: Input, times: number, base: Input?): Value
		if typeof_(times) ~= "number" or isNan(times) or isInf(times) or times < 0 or times ~= floor(times) then return makeNaN() end
		if times == 0 then return cloneValue(coerce(value)) end
		local actualBase: Input = base or 10
		local out = coerce(value)
		if actualBase == 10 and out.Mag == HUGE and out.Sign > 0 then return cloneValue(out) end

		if typeof_(actualBase) == "number" and (actualBase :: number) == 10
			and out.Sign > 0 and not isReciprocalTrusted(out) and hasHyperTrusted(out)
			and out.Mag == 10 and coordIsZero(out.Layer) and coordCmp(out.Rank, COORD_2) == 0 then
			local countNumber = coordToNumber(out.Count)
			if countNumber == nil then
				local nextCount, approximate = coordSubSmall(out.Count, times)
				local flags = if approximate then bor(out.Flags, FLAG_APPROXIMATE) else out.Flags
				return normalizeValue(makeRawTrusted(1, flags, 10, EMPTY_COORD, out.Rank, nextCount, out.Phase))
			end
			if times <= countNumber then
				local nextCount, approximate = coordSubSmall(out.Count, times)
				local flags = if approximate then bor(out.Flags, FLAG_APPROXIMATE) else out.Flags
				return normalizeValue(makeRawTrusted(1, flags, 10, EMPTY_COORD, out.Rank, nextCount, out.Phase))
			end

			-- Count stores height-1. After removing Count logarithms we are at
			-- tetration height 1+Phase. Keep the phase and finish only the tiny
			-- remainder explicitly.
			times -= countNumber
			out = normalizeValue(makeRawTrusted(1, out.Flags, 10, EMPTY_COORD, out.Rank, EMPTY_COORD, out.Phase))
			for _ = 1, times do
				out = ApexNum.log10(out)
				if isNan(out.Mag) then break end
			end
			return out
		end

		if typeof_(actualBase) == "number" and (actualBase :: number) == 10
			and out.Sign > 0 and not isReciprocalTrusted(out) and not hasHyperTrusted(out) then
			-- Only positive non-reciprocal values can use layer removal as an exact
			-- base-10 logarithm shortcut. Reciprocals need a sign change:
			-- log10(1e-1000) = -1000, not 1/1000.
			local layerNumber = coordToNumber(out.Layer)
			if layerNumber ~= nil and layerNumber >= 1 then
				local drop = min(times, floor(layerNumber))
				out = ApexNum.layerDown(out, drop)
				times -= drop
			elseif #out.Layer >= 2 then
				return ApexNum.layerDown(out, times)
			end

			for _ = 1, times do
				out = ApexNum.log10(out)
				if isNan(out.Mag) then break end
			end
			return out
		end

		if times > MAX_EXPLICIT_ITERATIONS then return makeNaN() end
		for _ = 1, times do
			out = if typeof_(actualBase) == "number" and (actualBase :: number) == 10
				then ApexNum.log10(out)
				else ApexNum.log(out, actualBase)
			if isNan(out.Mag) then break end
		end
		return out
	end

	function ApexNum.iteratedExp(value: Input, times: number, base: Input?): Value
		if typeof_(times) ~= "number" or isNan(times) or isInf(times) or times < 0 or times ~= floor(times) then return makeNaN() end
		if times == 0 then return cloneValue(coerce(value)) end
		local actualBase: Input = base or 10
		local out = coerce(value)

		if typeof_(actualBase) == "number" and (actualBase :: number) == 10 then
			-- Layer addition is exactly repeated 10^x only after x is positive,
			-- non-reciprocal and non-hyper. Resolve zero/negative/tiny inputs with
			-- the real pow10 operation first, then take the O(1) fast path.
			while times > 0 and (out.Sign <= 0 or isReciprocalTrusted(out)) do
				out = ApexNum.pow10(out)
				times -= 1
				if isNan(out.Mag) then return out end
			end

			if times == 0 then return out end
			if hasHyperTrusted(out) then
				if out.Sign > 0 and not isReciprocalTrusted(out) and out.Mag == 10
					and coordIsZero(out.Layer) and coordCmp(out.Rank, COORD_2) == 0 then
					local nextCount, approximate = coordAddSmall(out.Count, times)
					local flags = if approximate then bor(out.Flags, FLAG_APPROXIMATE) else out.Flags
					return normalizeValue(makeRawTrusted(1, flags, 10, EMPTY_COORD, out.Rank, nextCount, out.Phase))
				end
				return withApprox(cloneValue(out))
			end
			return ApexNum.layerUp(out, times)
		end

		if times > MAX_EXPLICIT_ITERATIONS then return makeNaN() end
		for _ = 1, times do
			out = ApexNum.pow(actualBase, out)
			if isNan(out.Mag) then break end
		end
		return out
	end

	function ApexNum.layerShift(value: Input, amount: number): Value
		if typeof_(amount) ~= "number" or isNan(amount) or isInf(amount) or amount ~= floor(amount) then return makeNaN() end
		if amount >= 0 then return ApexNum.layerUp(value, amount) end
		return ApexNum.layerDown(value, -amount)
	end

	function ApexNum.layerAdd(value: Input, amount: number): Value
		return ApexNum.layerShift(value, amount)
	end

	function ApexNum.floor(value: Input): Value
		if type(value) == "number" then return fromNumber(floor(value :: number)) end
		local x = if type(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and x.Mag < EXP_LIMIT then
			local n = x.Sign*x.Mag
			return fromNumber(math.floor(n))
		end
		if isNan(x.Mag) or x.Mag == HUGE then return cloneValue(x) end
		if isIntegerTrusted(x) then return cloneValue(x) end
		local n = toFiniteNumberOrNil(x)
		if n ~= nil then return withApproxFrom1(fromNumber(floor(n)), x) end
		if isReciprocalTrusted(x) then return if x.Sign < 0 then fromNumber(-1) else makeZero() end
		return withApprox(cloneValue(x))
	end

	function ApexNum.ceil(value: Input): Value
		if type(value) == "number" then return fromNumber(ceil(value :: number)) end
		local x = if type(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and x.Mag < EXP_LIMIT then
			local n = x.Sign*x.Mag
			return boxResult(math.ceil(n))
		end
		if isNan(x.Mag) or x.Mag == HUGE then return cloneValue(x) end
		if isIntegerTrusted(x) then return cloneValue(x) end
		local n = toFiniteNumberOrNil(x)
		if n ~= nil then return withApproxFrom1(fromNumber(ceil(n)), x) end
		if isReciprocalTrusted(x) then return if x.Sign < 0 then makeZero() else makeOne() end
		return withApprox(cloneValue(x))
	end

	function ApexNum.trunc(value: Input): Value
		if type(value) == "number" then
			local n = value :: number
			return fromNumber(if n < 0 then ceil(n) else floor(n))
		end
		local x = if type(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and x.Mag < EXP_LIMIT then
			local n = x.Sign*x.Mag
			return fromNumber(if n < 0 then math.ceil(n) else math.floor(n))
		end
		if isNan(x.Mag) or x.Mag == HUGE then return cloneValue(x) end
		if isIntegerTrusted(x) then return cloneValue(x) end
		local n = toFiniteNumberOrNil(x)
		if n ~= nil then return withApproxFrom1(fromNumber(if n < 0 then ceil(n) else floor(n)), x) end
		if isReciprocalTrusted(x) then return makeZero() end
		return withApprox(cloneValue(x))
	end

	function ApexNum.round(value: Input): Value
		if type(value) == "number" then
			local n = value :: number
			return fromNumber(math.round(n))
		end
		local x = if type(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and x.Mag < EXP_LIMIT then
			local n = x.Sign*x.Mag
			return fromNumber(math.round(n))
		end
		if isNan(x.Mag) or x.Mag == HUGE then return cloneValue(x) end
		if isIntegerTrusted(x) then return cloneValue(x) end
		local n = toFiniteNumberOrNil(x)
		if n ~= nil then return withApproxFrom1(fromNumber(math.round(n)), x) end
		if isReciprocalTrusted(x) then return makeZero() end
		return withApprox(cloneValue(x))
	end

	function ApexNum.fract(value: Input): Value
		if type(value) == "number" then
			local n = value :: number
			local t = if n < 0 then ceil(n) else floor(n)
			return fromNumber(n - t)
		end
		local x = if type(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if x.Flags == 0 and x.Layer == EMPTY_COORD and x.Rank == EMPTY_COORD and x.Mag < EXP_LIMIT then
			local n = x.Sign*x.Mag
			return fromNumber(n - (if n < 0 then math.ceil(n) else math.floor(n)))
		end
		if isNan(x.Mag) or x.Mag == HUGE then return makeNaN() end
		if isIntegerTrusted(x) then return makeZero() end
		if isApproximateTrusted(x) and #x.Layer > 0 and not isReciprocalTrusted(x) then return makeNaN() end
		if isReciprocalTrusted(x) then return cloneValue(x) end
		local n = toFiniteNumberOrNil(x)
		-- An unrepresentable non-integral logarithmic value has no recoverable unit digits.
		if n == nil then return makeNaN() end
		local t = if n < 0 then ceil(n) else floor(n)
		return withApproxFrom1(fromNumber(n - t), x)
	end

	function ApexNum.signum(value: Input): number
		if typeof_(value) == "number" then
			local n = value :: number
			if isNan(n) then return 0 / 0 end
			if n == 0 then return 0 end
			return if n < 0 then -1 else 1
		end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if isNan(x.Mag) then return 0 / 0 end
		return x.Sign
	end

end

-- Hyper
local slot_k_continuousArrowTrusted: (Value,Value,Value,number)->Value
local slot_k_integerArrowTrusted: (Value,Value,Value)->Value
local slot_k_smallTower: (number,number)->number?
do
	local CONTINUOUS_EPSILON = slot_CONTINUOUS_EPSILON
	local COORD_2 = slot_COORD_2
	local EMPTY_COORD = slot_EMPTY_COORD
	local EXP_LIMIT = slot_EXP_LIMIT
	local FLAG_APPROXIMATE = slot_FLAG_APPROXIMATE
	local LOG10_EXP_LIMIT = slot_LOG10_EXP_LIMIT
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local NESTED_HYPER_TOKEN = slot_NESTED_HYPER_TOKEN
	local R = slot_R
	local RANK2_VALUE = slot_RANK2_VALUE
	local RANK3_VALUE = slot_RANK3_VALUE
	local VALUE_TOKEN = slot_VALUE_TOKEN
	local addTrusted = slot_addTrusted
	local cloneValue = slot_cloneValue
	local coerce = slot_coerce
	local coordCmp = slot_coordCmp
	local coordFromNumber = slot_coordFromNumber
	local coordIsZero = slot_coordIsZero
	local fromNumber = slot_fromNumber
	local hasHyperTrusted = slot_hasHyperTrusted
	local isApproximateTrusted = slot_isApproximateTrusted
	local isInf = slot_isInf
	local isIntegerTrusted = slot_isIntegerTrusted
	local isNan = slot_isNan
	local isNestedHyperValue = slot_isNestedHyperValue
	local isReciprocalTrusted = slot_isReciprocalTrusted
	local __k_MAX_CONTINUOUS_EXPLICIT_STEPS = slot_k_MAX_CONTINUOUS_EXPLICIT_STEPS
	local __k_MAX_CONTINUOUS_RANK = slot_k_MAX_CONTINUOUS_RANK
	local __k_MAX_EXPLICIT_ITERATIONS = slot_k_MAX_EXPLICIT_ITERATIONS
	local __k_RANK4_VALUE = slot_k_RANK4_VALUE
	local __k_SMALL_COORDS = slot_k_SMALL_COORDS
	local __k_coordAddSmall = slot_k_coordAddSmall
	local __k_coordPrepend = slot_k_coordPrepend
	local __k_coordSubOne = slot_k_coordSubOne
	local __k_coordSubSmall = slot_k_coordSubSmall
	local __k_powTrusted = slot_k_powTrusted
	local __k_scalarToCoord = slot_k_scalarToCoord
	local limbCache = slot_limbCache
	local makeInfinity = slot_makeInfinity
	local makeNaN = slot_makeNaN
	local makeOne = slot_makeOne
	local makeRawTrusted = slot_makeRawTrusted
	local makeZero = slot_makeZero
	local mulTrusted = slot_mulTrusted
	local normalizeValue = slot_normalizeValue
	local policy = slot_policy
	local powNativeExponentTrusted = slot_powNativeExponentTrusted
	local sameCore = slot_sameCore
	local toFiniteNumberOrNil = slot_toFiniteNumberOrNil
	local withApprox = slot_withApprox
	local withApproxFrom1 = slot_withApproxFrom1
	local withApproxFrom2 = slot_withApproxFrom2
	local MAX_CONTINUOUS_EXPLICIT_STEPS = __k_MAX_CONTINUOUS_EXPLICIT_STEPS
	local MAX_CONTINUOUS_RANK = __k_MAX_CONTINUOUS_RANK
	local MAX_EXPLICIT_ITERATIONS = __k_MAX_EXPLICIT_ITERATIONS
	local RANK4_VALUE = __k_RANK4_VALUE
	local SMALL_COORDS = __k_SMALL_COORDS
	local coordAddSmall = __k_coordAddSmall
	local coordPrepend = __k_coordPrepend
	local coordSubOne = __k_coordSubOne
	local coordSubSmall = __k_coordSubSmall
	local powTrusted = __k_powTrusted
	local scalarToCoord = __k_scalarToCoord
	local function splitNativeHeight(h: Value): (number?, number?, number?)
		if isNan(h.Mag) or h.Mag == HUGE or h.Sign < 0 then return nil, nil, nil end
		if h.Sign == 0 then return 0, 0, 0 end
		local n = toFiniteNumberOrNil(h)
		if n == nil or n < 0 or isInf(n) or isNan(n) then return nil, nil, nil end
		local whole = floor(n)
		local frac = n - whole
		if frac < CONTINUOUS_EPSILON then frac = 0 end
		if 1 - frac < CONTINUOUS_EPSILON then
			whole += 1
			frac = 0
		end
		return n, whole, frac
	end

	local function coordFromHeightWhole(whole: number): (Coord?, boolean)
		if whole < 1 or whole ~= floor(whole) then return nil, false end
		local countValue = whole - 1
		if countValue <= MAX_SAFE_INTEGER then return coordFromNumber(countValue), false end
		local c = coordFromNumber(countValue)
		return c, true
	end

	local function compressArrowContinuous(base: Value, rankValue: Value, heightValue: Value, phaseOverride: number?): Value
		local rank, rankApprox = scalarToCoord(rankValue)
		if rank == nil or coordCmp(rank, COORD_2) < 0 then return makeNaN() end
		if base.Sign <= 0 or isReciprocalTrusted(base) or hasHyperTrusted(base) or base.Mag == HUGE then return makeNaN() end
		local baseNative = toFiniteNumberOrNil(base)
		if baseNative ~= nil and baseNative <= 1 then return makeNaN() end

		local _, whole, frac = splitNativeHeight(heightValue)
		local count: Coord?
		local heightApprox = false
		local phase = phaseOverride
		if whole ~= nil then
			if whole < 1 then return powTrusted(base, fromNumber(frac or 0)) end
			count, heightApprox = coordFromHeightWhole(whole)
			phase = phase or frac or 0
		else
			-- Symbolic huge heights cannot retain a meaningful f64 fractional part.
			-- Preserve their integer-scale hierarchy and mark the result approximate.
			local heightCoord, approx = scalarToCoord(heightValue)
			if heightCoord == nil then
				-- A positive layered non-integer still has an astronomically large
				-- floor. Its logarithmic hierarchy is a valid approximate count.
				if heightValue.Sign <= 0 or isReciprocalTrusted(heightValue) or hasHyperTrusted(heightValue) then return makeNaN() end
				heightCoord = coordPrepend(heightValue.Mag, heightValue.Layer)
				approx = true
			end
			if heightCoord == nil then return makeNaN() end
			count, heightApprox = coordSubOne(heightCoord)
			heightApprox = heightApprox or approx
			phase = phase or 0
		end
		if count == nil then return makeNaN() end

		local flags = FLAG_APPROXIMATE
		if isApproximateTrusted(base) or rankApprox or heightApprox then flags = bor(flags, FLAG_APPROXIMATE) end
		return normalizeValue(makeRawTrusted(1, flags, base.Mag, base.Layer, rank, count, phase or 0))
	end

	local function iteratePowerTowerTrusted(base: Value, seed: Value, steps: number): Value
		local out = seed
		for _ = 1, steps do
			local nextValue = powTrusted(base, out)
			if isNan(nextValue.Mag) then return nextValue end
			if sameCore(nextValue, out) then return nextValue end
			out = nextValue
		end
		return out
	end

	-- Small towers whose exact integer result fits binary64.
	local function smallTowerKernel(base: number, height: number): number?
		if base < 2 or base > 13 or base ~= floor(base) then return nil end
		if height == 2 then return base^base end
		if height == 3 then
			if base == 2 then return 16 end
			if base == 3 then return 7625597484987 end
		end
		if height == 4 and base == 2 then return 65536 end
		return nil
	end
	local smallTower: typeof(smallTowerKernel)
	smallTower = smallTowerKernel

	local function integerArrowTrusted(base: Value, rankValue: Value, heightValue: Value): Value
		local rn = toFiniteNumberOrNil(rankValue)
		local hn = toFiniteNumberOrNil(heightValue)

		if rn == 0 then return mulTrusted(base, heightValue) end
		if rn == 1 then return powTrusted(base, heightValue) end
		if heightValue.Sign == 0 then return makeOne() end
		if hn == 1 then return cloneValue(base) end

		local bn = toFiniteNumberOrNil(base)
		if bn == 1 then return makeOne() end
		if base.Mag == HUGE then return if base.Sign > 0 then makeInfinity(1) else makeNaN() end

		if hn ~= nil and bn == 0 and (rn == nil or rn >= 2) then
			return if hn % 2 == 0 then makeOne() else makeZero()
		end

		-- Reduce higher-rank integer cases whose exact results fit in a native
		-- safe integer before the symbolic compressor. H_r(2,2)=4 for r>=2;
		-- H_3(2,3)=H_2(2,4); H_3(3,2)=H_2(3,3).
		if rn == nil or rn >= 3 then
			local exact: number? = nil
			if bn == 2 and hn == 2 then exact = 4
			elseif rn == 3 and bn == 2 and hn == 3 then exact = 65536
			elseif rn == 3 and bn == 3 and hn == 2 then exact = 7625597484987 end
			if exact ~= nil then
				return withApproxFrom1(withApproxFrom2(fromNumber(exact), base, heightValue), rankValue)
			end
		end

		if rn ~= nil and hn ~= nil and rn >= 2 and hn >= 0 then
			if rn == 2 and bn and base.Flags == 0 and heightValue.Flags == 0 and rankValue.Flags == 0 then
				local small = smallTower(bn,hn)
				if small then return fromNumber(small) end
				if bn ~= 10 and bn >= 2 and bn <= 13 and bn == floor(bn) and hn >= 3 and hn <= MAX_CONTINUOUS_EXPLICIT_STEPS then
					return iteratePowerTowerTrusted(base,fromNumber(bn^bn),hn-2)
				end
			end
			if rn == 2 and bn == 10 and hn <= MAX_SAFE_INTEGER then
				-- A logarithmically compressed height near the safe boundary may
				-- reconstruct below its original integer. Use the boundary anchor
				-- as an approximation, not an exact smaller tower.
				if isApproximateTrusted(heightValue) and #heightValue.Layer == 1 and heightValue.Layer[1] == 1 and heightValue.Mag == math.log10(MAX_SAFE_INTEGER + 1) then
					return makeRawTrusted(1,FLAG_APPROXIMATE,1e10,coordFromNumber(MAX_SAFE_INTEGER-1))
				end
				return withApproxFrom1(ApexNum.fromLayer(hn - 1, 10, 1),heightValue)
			end
			if rn == 2 and bn ~= nil and (hn <= MAX_CONTINUOUS_EXPLICIT_STEPS or (bn > 0 and bn < 1 and hn <= MAX_EXPLICIT_ITERATIONS)) then
				return iteratePowerTowerTrusted(base, makeOne(), hn)
			end
		end

		if base.Sign <= 0 or isReciprocalTrusted(base) then return makeNaN() end
		return compressArrowContinuous(base, rankValue, heightValue, 0)
	end

	type continuousArrowTrustedFn = (Value, Value, Value, number) -> Value
	local continuousArrowTrusted: continuousArrowTrustedFn

	-- In the real convergent interval, ordinary recurrence stays bounded.
	-- Never promote it into an unrelated enormous hierarchy after 64 steps.
	-- Above the explicit budget use the bounded iterate as an approximation,
	-- not an asserted exact fixed point; critical endpoints converge slowly.
	local CONVERGENT_MIN = math.exp(-math.exp(1))
	local CONVERGENT_MAX = math.exp(1/math.exp(1))
	local function boundedTetrNative(base: number, whole: number?, frac: number?): Value?
		if base < CONVERGENT_MIN or base > CONVERGENT_MAX or base == 1 or (whole ~= nil and whole < 2) then return nil end
		local steps = if whole ~= nil then math.min(whole,MAX_EXPLICIT_ITERATIONS) else MAX_EXPLICIT_ITERATIONS
		local out = base^(frac or 0)
		for _ = 1, steps do
			local nextValue = base^out
			if nextValue == out then break end
			out = nextValue
		end
		return withApprox(fromNumber(out))
	end

	local function continuousTetrTrusted(base: Value, heightValue: Value, depth: number): Value
		local _, whole, frac = splitNativeHeight(heightValue)
		local bn = toFiniteNumberOrNil(base)
		if bn ~= nil then
			local bounded = boundedTetrNative(bn,whole,frac)
			if bounded ~= nil then return bounded end
		end
		if whole == nil or frac == nil then
			if isIntegerTrusted(heightValue) then return integerArrowTrusted(base, RANK2_VALUE, heightValue) end
			return compressArrowContinuous(base, RANK2_VALUE, heightValue, 0)
		end
		if frac == 0 then return integerArrowTrusted(base, RANK2_VALUE, heightValue) end
		if base.Sign < 0 then return makeNaN() end

		-- F(f)=a^f on [0,1], then repeatedly apply x -> a^x. This satisfies
		-- F(h+1)=a^F(h) and matches every ordinary integer tetration height.
		local seed = powNativeExponentTrusted(base, frac)
		if isNan(seed.Mag) then return seed end
		if whole == 0 then return seed end

		if bn == 1 then return makeOne() end
		if bn == 10 then
			-- iteratedExp has an O(1)/coordinate fast path for base 10.
			return ApexNum.iteratedExp(seed, whole, 10)
		end

		if whole <= MAX_CONTINUOUS_EXPLICIT_STEPS or (bn ~= nil and bn > 0 and bn < 1 and whole <= MAX_EXPLICIT_ITERATIONS) then
			return iteratePowerTowerTrusted(base, seed, whole)
		end

		-- Keep the decimal phase symbolically instead of throwing it away.
		return compressArrowContinuous(base, RANK2_VALUE, heightValue, frac)
	end

	continuousArrowTrusted = (function(base: Value, rankValue: Value, heightValue: Value, depth: number): Value
		if depth > MAX_CONTINUOUS_RANK then return makeNaN() end
		local rn = toFiniteNumberOrNil(rankValue)
		if rn == nil or rn ~= floor(rn) or rn < 0 then return makeNaN() end
		if rn == 0 then return mulTrusted(base, heightValue) end
		if rn == 1 then return powTrusted(base, heightValue) end
		if rn == 2 then return continuousTetrTrusted(base, heightValue, depth + 1) end

		local _, whole, frac = splitNativeHeight(heightValue)
		if whole == nil or frac == nil then
			if isIntegerTrusted(heightValue) then return integerArrowTrusted(base, rankValue, heightValue) end
			return compressArrowContinuous(base, rankValue, heightValue, 0)
		end
		if frac == 0 then return integerArrowTrusted(base, rankValue, heightValue) end
		if base.Sign < 0 then return makeNaN() end

		-- Anchor interval for every higher rank is the same a^f. For one integer
		-- step, recurse through the lower hyperoperation. Beyond that, the lower
		-- operator's height very quickly leaves native precision, so v1.3 stores the
		-- original decimal height symbolically instead of iterating a lossy value.
		if whole == 0 then return powNativeExponentTrusted(base, frac) end
		if whole == 1 and rn <= MAX_CONTINUOUS_RANK then
			local seed = powNativeExponentTrusted(base, frac)
			return continuousArrowTrusted(base, fromNumber(rn - 1), seed, depth + 1)
		end
		return compressArrowContinuous(base, rankValue, heightValue, frac)
	end) :: continuousArrowTrustedFn

	local function fixedArrow(base: Input, height: Input, rankValue: Value, rankCoord: Coord, rankNative: number): Value
		-- Native/native is overwhelmingly common in game code. Handle identities and
		-- directly-compress fixed ranks before allocating/coercing temporary Values.
		if typeof_(base) == "number" and typeof_(height) == "number" then
			local bn = base :: number
			local hn = height :: number
			if isNan(bn) or isNan(hn) then return makeNaN() end
			if bn == 1 then return makeOne() end
			if hn == HUGE or hn < 0 then return makeNaN() end
			if hn == 0 then return makeOne() end
			if hn == 1 then return fromNumber(bn) end

			if rankNative == 2 and hn <= 4 then
				local small = smallTower(bn,hn)
				if small then return fromNumber(small) end
			end
			if rankNative == 2 and bn == 10 and hn == floor(hn) and hn <= MAX_SAFE_INTEGER + 1 then
				return makeRawTrusted(1, 0, 1e10, coordFromNumber(hn - 2))
			end

			-- Route exact small integer results through the shared evaluator before
			-- the native symbolic shortcut. Keep large and fractional nodes compact.
			if rankNative >= 3 and ((bn == 2 and hn == 2) or (rankNative == 3 and ((bn == 2 and hn == 3) or (bn == 3 and hn == 2)))) then
				return integerArrowTrusted(fromNumber(bn), rankValue, fromNumber(hn))
			end
			if rankNative >= 3 and bn > 1 and bn < HUGE and hn < HUGE then
				local whole = floor(hn)
				local frac = hn - whole
				if frac < CONTINUOUS_EPSILON then frac = 0 end
				if 1 - frac < CONTINUOUS_EPSILON then
					whole += 1
					frac = 0
				end
				if whole >= 2 and whole - 1 <= MAX_SAFE_INTEGER then
					if bn >= 1 and bn < EXP_LIMIT then
						return makeRawTrusted(1, FLAG_APPROXIMATE, bn, EMPTY_COORD, rankCoord, coordFromNumber(whole - 1), frac)
					end
					local b = fromNumber(bn)
					if b.Sign > 0 and not isReciprocalTrusted(b) and not hasHyperTrusted(b) and b.Mag ~= HUGE then
						return normalizeValue(makeRawTrusted(1, FLAG_APPROXIMATE, b.Mag, b.Layer, rankCoord, coordFromNumber(whole - 1), frac))
					end
				end
			end
		end

		local b = if typeof_(base) == "table" and (base :: any).__ApexToken == VALUE_TOKEN then base :: Value else coerce(base)
		if isNestedHyperValue(height) or (type(height) == "table" and (height :: any).Length and R.isRow(height)) then return R.nested(b,rankValue,height) end
		local h = if typeof_(height) == "table" and (height :: any).__ApexToken == VALUE_TOKEN then height :: Value else coerce(height)
		if isNan(b.Mag) or isNan(h.Mag) then return makeNaN() end
		local bn = toFiniteNumberOrNil(b)
		if bn == 1 then return makeOne() end
		if h.Mag == HUGE or h.Sign < 0 then return makeNaN() end
		if hasHyperTrusted(h) then return R.nested(b,rankValue,h) end
		return continuousArrowTrusted(b, rankValue, h, 0)
	end

	function ApexNum.arrow(base: Input, rank: Input, right: Input): Value
		if base == 10 and rank == 2 and type(right) == "number" and right == MAX_SAFE_INTEGER + 1 then
			return fixedArrow(base,right,RANK2_VALUE,COORD_2,2)
		end
		if type(base) == "number" and type(right) == "number" and base > 1 and base < EXP_LIMIT and right >= 2 and right < EXP_LIMIT and right == math.floor(right) then
			if rank == 3 or rank == 4 then
				if (base == 2 and right == 2) or (rank == 3 and ((base == 2 and right == 3) or (base == 3 and right == 2))) then
					return integerArrowTrusted(fromNumber(base), fromNumber(rank :: number), fromNumber(right))
				end
				return makeRawTrusted(1,FLAG_APPROXIMATE,base,EMPTY_COORD,SMALL_COORDS[rank :: number],coordFromNumber(right-1))
			elseif rank == 2 then
				if base == 10 then return makeRawTrusted(1,0,1e10,coordFromNumber(right-2)) end
				if right <= 4 then
					local small = smallTower(base,right)
					if small then return fromNumber(small) end
				end
			end
		end
		local b = coerce(base)
		local r = coerce(rank)
		if isNestedHyperValue(right) or (type(right) == "table" and (right :: any).Length and R.isRow(right)) then return R.nested(b,r,right) end
		local h = coerce(right)
		if isNan(b.Mag) or isNan(r.Mag) or isNan(h.Mag) then return makeNaN() end
		if r.Mag == HUGE or r.Sign < 0 then return makeNaN() end

		local rn = toFiniteNumberOrNil(r)
		if rn ~= nil and (isApproximateTrusted(r) or rn ~= floor(rn)) then return makeNaN() end
		if rn == nil and (hasHyperTrusted(r) or not isIntegerTrusted(r)) then return makeNaN() end

		if rn == 0 then return mulTrusted(b, h) end
		if rn == 1 then return powTrusted(b, h) end
		if hasHyperTrusted(h) and toFiniteNumberOrNil(b) ~= 1 then return R.nested(b,r,h) end
		local bn = toFiniteNumberOrNil(b)
		if bn == 1 then return makeOne() end

		if h.Mag == HUGE or h.Sign < 0 then return makeNaN() end
		if rn ~= nil then
			return continuousArrowTrusted(b, r, h, 0)
		end

		-- Recursive ranks are finite integers but cannot be iterated continuously in
		-- native rank space. Integer heights retain the full recursive compressor;
		-- decimal native heights are stored with an exact f64 phase.
		local _, whole, frac = splitNativeHeight(h)
		if whole ~= nil and frac ~= nil and frac ~= 0 then
			if whole == 0 then return powTrusted(b, fromNumber(frac)) end
			return compressArrowContinuous(b, r, h, frac)
		end
		if not isIntegerTrusted(h) then return makeNaN() end
		return integerArrowTrusted(b, r, h)
	end

	function ApexNum.isNestedHyper(value: any): boolean
		return isNestedHyperValue(value)
	end

	function ApexNum.nestedDepth(value: any): number
		return if isNestedHyperValue(value) then (value :: NestedHyper).Depth else 0
	end

	-- Symbolic recursive-height hyperoperation. Ordinary heights stay on arrow()'s
	-- fast numeric/compressed path. Hyperstructured heights are retained as an
	-- expression node so pent(x, pent(a,b)) can be represented without NaN.
	function ApexNum.hyperNested(base: Input, rank: Input, height: NestedInput): any
		if type(base) == "number" and type(rank) == "number" and type(height) == "number" and rank >= 2 and rank <= 4 and base > 1 and base < EXP_LIMIT and height >= 2 and height < EXP_LIMIT and height == floor(height) then
			return ApexNum.arrow(base,rank,height)
		end
		local b = coerce(base)
		local r = coerce(rank)
		if isNan(b.Mag) or isNan(r.Mag) or r.Sign < 0 or not isIntegerTrusted(r) then return makeNaN() end
		local rn = toFiniteNumberOrNil(r)
		if rn ~= nil and rn < 2 then
			if isNestedHyperValue(height) or R.isRow(height) then return makeNaN() end
			return ApexNum.arrow(b, r, height :: Input)
		end
		if b.Sign <= 0 or isReciprocalTrusted(b) or b.Mag == HUGE then return makeNaN() end
		if toFiniteNumberOrNil(b) == 1 then return makeOne() end
		if R.isRow(height) then
			return {__ApexNestedHyper=true,__ApexNestedToken=NESTED_HYPER_TOKEN,Base=if type(base)=="table" then cloneValue(b) else b,Rank=if type(rank)=="table" then cloneValue(r) else r,Height=height,Depth=1}
		end
		if isNestedHyperValue(height) then
			if (height :: NestedHyper).Depth >= MAX_SAFE_INTEGER then error("BN1 depth exhausted",2) end
			return {
				__ApexNestedHyper = true,
				__ApexNestedToken = NESTED_HYPER_TOKEN,
				Base = if type(base)=="table" then cloneValue(b) else b,
				Rank = if type(rank)=="table" then cloneValue(r) else r,
				Height = height,
				Depth = (height :: NestedHyper).Depth + 1,
			}
		end
		local h = coerce(height :: Input)
		if isNan(h.Mag) or h.Sign < 0 then return makeNaN() end
		if hasHyperTrusted(h) then
			return {
				__ApexNestedHyper = true,
				__ApexNestedToken = NESTED_HYPER_TOKEN,
				Base = if type(base)=="table" then cloneValue(b) else b,
				Rank = if type(rank)=="table" then cloneValue(r) else r,
				Height = h,
				Depth = 1,
			}
		end
		if rn ~= nil then return continuousArrowTrusted(b, r, h, 0) end
		local _, whole, frac = splitNativeHeight(h)
		if whole ~= nil and frac ~= nil and frac ~= 0 then
			if whole == 0 then return powTrusted(b, fromNumber(frac)) end
			return compressArrowContinuous(b, r, h, frac)
		end
		if not isIntegerTrusted(h) then return makeNaN() end
		return integerArrowTrusted(b, r, h)
	end

	R.nested = ApexNum.hyperNested
	function ApexNum.pentNested(base: Input, height: NestedInput): any
		return ApexNum.hyperNested(base, 3, height)
	end

	function ApexNum.tetr(base: Input, height: Input): Value return fixedArrow(base, height, RANK2_VALUE, COORD_2, 2) end
	function ApexNum.pent(base: Input, height: Input): Value return fixedArrow(base, height, RANK3_VALUE, SMALL_COORDS[3], 3) end
	function ApexNum.hex(base: Input, height: Input): Value return fixedArrow(base, height, RANK4_VALUE, SMALL_COORDS[4], 4) end

	ApexNum.hyper = ApexNum.arrow

	function ApexNum.hyperPhase(value: Input): number
		if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then return (value :: Value).Phase end
		return coerce(value).Phase
	end

	function ApexNum.hyperHeight(value: Input): Value
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if not hasHyperTrusted(x) then return makeNaN() end
		local count = x.Count
		local whole: Value
		if #count == 0 then
			whole = makeOne()
		elseif #count == 1 and count[1] <= MAX_SAFE_INTEGER then
			whole = fromNumber(count[1] + 1)
		else
			-- Count stores height-1. Rebuild an Apex scalar and add one symbolically.
			local tail = limbCache.tail(count)
			whole = normalizeValue(makeRawTrusted(1, FLAG_APPROXIMATE, count[1], tail, EMPTY_COORD, EMPTY_COORD))
			whole = addTrusted(whole, fromNumber(1), false)
		end
		if x.Phase == 0 then return whole end
		return addTrusted(whole, fromNumber(x.Phase), false)
	end

	function ApexNum.continuousInfo(): {[string]: any}
		return {
			Mode = ApexNum.CONTINUOUS_HYPER_MODE,
			DecimalHeight = true,
			DecimalRank = false,
			MinimumHeight = 0,
			Anchor = "H_r(a,h)=a^h for 0<=h<=1",
			Recurrence = "H_r(a,h+1)=H_(r-1)(a,H_r(a,h))",
			AnalyticKneser = false,
			ExplicitStepLimit = MAX_CONTINUOUS_EXPLICIT_STEPS,
			MaxNativeContinuousRank = MAX_CONTINUOUS_RANK,
			SymbolicFractionPhase = true,
		}
	end

	function ApexNum.rank(value: Input): Value
		local x=coerce(value); local r=x.Rank
		if coordIsZero(r) then return fromNumber(0) end
		if #r==1 then return fromNumber(r[1]) end
		local tail = limbCache.tail(r)
		return normalizeValue(makeRawTrusted(1, FLAG_APPROXIMATE, r[1], tail, EMPTY_COORD, EMPTY_COORD))
	end

	function ApexNum.count(value: Input): Value
		local x=coerce(value); local c=x.Count
		if coordIsZero(c) then return fromNumber(0) end
		if #c==1 then return fromNumber(c[1]) end
		local tail = limbCache.tail(c)
		return normalizeValue(makeRawTrusted(1, FLAG_APPROXIMATE, c[1], tail, EMPTY_COORD, EMPTY_COORD))
	end

	function ApexNum.layer(value: Input): Value
		local x=coerce(value); local l=x.Layer
		if coordIsZero(l) then return fromNumber(0) end
		if #l==1 then return fromNumber(l[1]) end
		local tail = limbCache.tail(l)
		return normalizeValue(makeRawTrusted(1, FLAG_APPROXIMATE, l[1], tail, EMPTY_COORD, EMPTY_COORD))
	end

	function ApexNum.layerUp(value: Input, amount: number?): Value
		local raw = amount or 1
		if typeof_(raw) ~= "number" or isNan(raw) or isInf(raw) or raw < 0 or raw ~= floor(raw) then
			return makeNaN()
		end

		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if isNan(x.Mag) then return makeNaN() end
		if hasHyperTrusted(x) then return withApprox(cloneValue(x)) end

		local n = raw
		if n == 0 then return cloneValue(x) end

		local layer, approximate = coordAddSmall(x.Layer, n)
		if policy.limit ~= nil and #layer > policy.limit then return makeNaN() end
		if #layer > 0 and x.Mag > LOG10_EXP_LIMIT and x.Mag < HUGE then
			return makeRawTrusted(x.Sign, if approximate then bor(x.Flags,FLAG_APPROXIMATE) else x.Flags, x.Mag, layer)
		end
		local out = normalizeValue(makeRawTrusted(x.Sign, x.Flags, x.Mag, layer, EMPTY_COORD, EMPTY_COORD))
		return if approximate then withApprox(out) else out
	end

	function ApexNum.layerDown(value: Input, amount: number?): Value
		local raw = amount or 1
		if typeof_(raw) ~= "number" or isNan(raw) or isInf(raw) or raw < 0 or raw ~= floor(raw) then
			return makeNaN()
		end

		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if isNan(x.Mag) then return makeNaN() end
		if hasHyperTrusted(x) then return withApprox(cloneValue(x)) end

		local n = raw
		if n == 0 or #x.Layer == 0 then return cloneValue(x) end

		local layer, approximate = coordSubSmall(x.Layer, n)
		if #layer > 0 and x.Mag > LOG10_EXP_LIMIT and x.Mag < HUGE then
			return makeRawTrusted(x.Sign, if approximate then bor(x.Flags,FLAG_APPROXIMATE) else x.Flags, x.Mag, layer)
		end
		local out = normalizeValue(makeRawTrusted(x.Sign, x.Flags, x.Mag, layer, EMPTY_COORD, EMPTY_COORD))
		return if approximate then withApprox(out) else out
	end
	slot_k_continuousArrowTrusted = continuousArrowTrusted
	slot_k_integerArrowTrusted = integerArrowTrusted
	slot_k_smallTower = smallTower
end

-- Strings
local slot_k_FIRST_SUFFIXES: {string}
local slot_k_G_FORMATS: {string}
local slot_k_SUFFIX_CACHE: {[number]: string}
local slot_k_formatNestedExpression: (NestedHyper,number)->string
local slot_k_generatedSuffix: (number)->string?
do
	local EMPTY_COORD = slot_EMPTY_COORD
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local R = slot_R
	local VALUE_TOKEN = slot_VALUE_TOKEN
	local coerce = slot_coerce
	local coordEqual = slot_coordEqual
	local fromNumber = slot_fromNumber
	local isInf = slot_isInf
	local isNan = slot_isNan
	local isNestedHyperValue = slot_isNestedHyperValue
	local __k_SUFFIX_TO_GROUP = slot_k_SUFFIX_TO_GROUP
	local __k_parseString = slot_k_parseString
	local limbCache = slot_limbCache
	local sameCore = slot_sameCore
	local sanitizeFormatBudget = slot_sanitizeFormatBudget
	local sanitizeIntegerOption = slot_sanitizeIntegerOption
	local sanitizePlaces = slot_sanitizePlaces
	local toFiniteNumberOrNil = slot_toFiniteNumberOrNil
	local trim = slot_trim
	local SUFFIX_TO_GROUP = __k_SUFFIX_TO_GROUP
	local parseString = __k_parseString
	-- Formatting / exact string round-trip ------------------------------------------
	--
	-- There are two intentionally separate string surfaces:
	--   * toString()/fromString() = exact, fast, round-trippable AP3 storage text.
	--   * format()                = compact display text, lossy when hierarchy is huge.
	--
	-- Default display policy:
	--   < 1,000,000              ordinary/comma notation
	--   1e6 .. group 100         short suffix notation
	--   exponent >= 303          scientific in standard mode
	--   shallow direct layers    EE..., EEE... while <= maxChars
	--   recursive coordinates    compact L#/HR#/HC# limb summaries
	--
	-- This avoids exposing recursive internals such as C(...)^... in UI text.

	ApexNum.DEFAULT_FORMAT = "standard"
	ApexNum.SUFFIX_MAX_GROUP = 999
	ApexNum.LIMB_DISPLAY_START = 2
	ApexNum.MAX_REPEATED_E_DISPLAY = 8
	ApexNum.EXTENDED_MAX_GROUP = 999999

	local FIRST_SUFFIXES = {
		"K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No",
		"Dc", "Ud", "Dd", "Td", "Qad", "Qid", "Sxd", "Spd", "Ocd", "Nod",
		"Vg", "Uvg", "Dvg", "Tvg", "Qavg", "Qivg", "Sxvg", "Spvg", "Ovg", "Nvg",
		"Tg", "Utg", "Dtg", "Ttg", "Qatg", "Qitg", "Sxtg", "Sptg", "Octg", "Notg",
		"Qag", "Uqag", "Dqag", "Tqag", "Qaqag", "Qiqag", "Sxqag", "Spqag", "Ocqag", "Noqag",
		"Qig", "Uqig", "Dqig", "Tqig", "Qaqig", "Qiqig", "Sxqig", "Spqig", "Ocqig", "Noqig",
		"Sxg", "Usxg", "Dsxg", "Tsxg", "Qasxg", "Qisxg", "Sxsxg", "Spsxg", "Ocsxg", "Nosxg",
		"Spg", "Uspg", "Dspg", "Tspg", "Qaspg", "Qispg", "Sxspg", "Spspg", "Ocspg", "Nospg",
		"Og", "Uog", "Dog", "Tog", "Qaog", "Qiog", "Sxog", "Spog", "Ocog", "Noog",
		"Ng", "Ung", "Dng", "Tng", "Qang", "Qing", "Sxng", "Spng", "Ocng", "Nong",
		"Ce",
	}

	-- Groups 101..999 use an Apex compact triad. Every component is <= 2 chars so
	-- a three-digit mantissa + suffix stays within the requested 9-character target.
	-- The terminal group is deliberately "NoNiNg": group 999 -> 999NoNiNg.
	local SUFFIX_ONES = {"", "U", "D", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No"}
	local SUFFIX_HUNDREDS = {"", "Ce", "Du", "Tr", "Qr", "Qn", "Se", "St", "Ot", "Ni"}
	local SUFFIX_TENS = {"", "Dc", "Vg", "Tg", "Qg", "Qx", "Sg", "Pg", "Og", "Ng"}
	local SUFFIX_CACHE: {[number]: string} = tcreate(100) :: {[number]: string}
	R.suffixSlots = table.create(64)
	local function generatedSuffix(group: number): string?
		if typeof_(group) ~= "number" or isNan(group) or isInf(group)
			or group < 1 or group > ApexNum.SUFFIX_MAX_GROUP or group ~= floor(group) then
			return nil
		end
		local cached = SUFFIX_CACHE[group]
		if cached ~= nil then return cached end

		local suffix: string
		if group <= #FIRST_SUFFIXES then
			suffix = FIRST_SUFFIXES[group]
		else
			local slot = group%64+1
			local prior = R.suffixSlots[slot]
			if prior and prior[1] == group then return prior[2] end
			local ones = group % 10
			local tens = floor(group / 10) % 10
			local hundreds = floor(group / 100) % 10
			suffix = SUFFIX_ONES[ones + 1] .. SUFFIX_HUNDREDS[hundreds + 1] .. SUFFIX_TENS[tens + 1]
			if prior then
				prior[1],prior[2],prior[3] = group,suffix,slower(suffix)
			else
				R.suffixSlots[slot] = {group,suffix,slower(suffix)} :: {number|string}
			end
			return suffix
		end

		SUFFIX_CACHE[group] = suffix
		SUFFIX_TO_GROUP[suffix] = group
		SUFFIX_TO_GROUP[slower(suffix)] = group
		return suffix
	end

	-- Populate only common suffixes. Decode the other triads on demand.
	for suffixGroup = 1,#FIRST_SUFFIXES do generatedSuffix(suffixGroup) end

	function ApexNum.getSuffix(group: number): string?
		return generatedSuffix(group)
	end

	function ApexNum.suffixIndex(suffix: string): number?
		if typeof_(suffix) ~= "string" then return nil end
		if #suffix > 6 then return nil end
		local lower = slower(suffix)
		local found = SUFFIX_TO_GROUP[lower]
		if found then return found end
		for i,unit in SUFFIX_ONES do
			local pos = #unit+1
			if ssub(lower,1,pos-1) ~= slower(unit) then continue end
			local mid,tail = ssub(lower,pos,pos+1),ssub(lower,pos+2)
			for h=2,10 do
				if mid ~= slower(SUFFIX_HUNDREDS[h]) then continue end
				for j=1,10 do
					if tail == slower(SUFFIX_TENS[j]) then
						local group = (h-1)*100+(j-1)*10+i-1
						local slot = R.suffixSlots[group%64+1]
						if slot and slot[1] == group and slot[3] == lower then return group end
						local canonical = generatedSuffix(group)
						if canonical and slower(canonical) == lower then return group end
					end
				end
			end
		end
		return nil
	end

	local G_FORMATS: {string} = tcreate(17) :: {string}
	for i = 1, 17 do
		G_FORMATS[i] = "%." .. tostring_(i) .. "g"
	end

	local function f64Text(x: number): string
		if isNan(x) then return "NaN" end
		if x == HUGE then return "Infinity" end
		if x == -HUGE then return "-Infinity" end
		if abs(x) < 1e16 and x == floor(x) then return if x == 0 then "0" else tostring_(x) end
		local text = sformat("%.17g", x)
		local p = sfind(text, "e+", 1, true)
		if p ~= nil then
			return ssub(text, 1, p) .. ssub(text, p + 2)
		end
		return text
	end

	function R.encode(c)
		local t = R.data[c]
		if #t == 2 then return f64Text(t[1]).."*"..tostring_(t[2]) end
		local out = table.create(#t/2)
		for j=2,#t,2 do
			local n = t[j]-(t[j-2] or 0)
			local v = f64Text(t[j-1])
			out[j/2] = if n >= 3 then v.."*"..tostring_(n) elseif n == 2 then v..","..v else v
		end
		return tconcat(out,",")
	end
	local function coordExactText(c: Coord): string
		if R.data[c] then return R.encode(c) end
		local len = #c
		if len == 0 then return "_" end
		if len == 1 then return f64Text(c[1]) end
		if len >= 64 then
			local cached = limbCache.text[c]
			if cached then return cached end
		end

		-- RLE is deliberately only emitted for runs >=3. Two copies are shorter as
		-- "x,x" for most values and avoid parser overhead on common tiny coords.
		local chunks = if len > 4096 then {} else nil
		local parts = tcreate(min(len, 64))
		local outCount = 0
		local i = 1
		while i <= len do
			local value = c[i]
			local j = i + 1
			while j <= len and c[j] == value do
				j += 1
			end
			local run = j - i
			outCount += 1
			local text = if value > 0 and value < 1e12 and value == floor(value) then tostring_(value) else f64Text(value)
			parts[outCount] = if run >= 3 then text .. "*" .. tostring_(run) else text
			if run == 2 then
				outCount += 1
				parts[outCount] = text
			end
			if chunks and outCount >= 4096 then
				chunks[#chunks+1] = tconcat(parts,",",1,outCount)
				table.clear(parts)
				outCount = 0
			end
			i = j
		end
		local encoded = tconcat(parts, ",", 1, outCount)
		if chunks then
			if outCount > 0 then chunks[#chunks+1] = encoded end
			encoded = tconcat(chunks,",")
		end
		if len >= 64 and #encoded <= 262144 and tisfrozen(c) then
			limbCache.encode(c, encoded)
		end
		return encoded
	end

	local function nestedRankMarker(rank: Value, places: number, budget: number): string
		local rn = toFiniteNumberOrNil(rank)
		if rn == 2 then return "T" end
		if rn == 3 then return "P" end
		if rn == 4 then return "H4:" end
		local rankBudget = max(1, budget - 2)
		local rankText = ApexNum.format(rank, places, "standard", rankBudget)
		return "H" .. rankText .. ":"
	end

	local function formatNestedCompact(value: NestedHyper, places: number, budget: number, depth: number): string
		if depth > 64 then return "NH..." end
		local marker = nestedRankMarker(value.Rank, places, budget)
		local heightBudget = max(1, budget - #marker)
		local heightText: string
		if isNestedHyperValue(value.Height) then
			heightText = formatNestedCompact(value.Height :: NestedHyper, places, heightBudget, depth + 1)
		else
			heightText = if R.isRow(value.Height) then R.rowFormat(value.Height,heightBudget) else R.innerLabel(value.Height,places,heightBudget)
		end
		local out = marker .. heightText
		if #out <= budget then return out end

		-- A deep symbolic nest should stay compact just like v1.3's HR/HC/L summaries.
		-- Preserve the outer operation and depth instead of emitting a long expression.
		local depthText = tostring_(value.Depth)
		local summary = marker .. "N" .. depthText
		if #summary <= budget then return summary end
		if #marker <= budget then return marker end
		return ssub(marker, 1, budget)
	end

	local function formatNestedExpression(value: NestedHyper, depth: number): string
		if depth > 64 then return "NestedHyper<depth-limit>" end
		local rankText = ApexNum.formatStandard(value.Rank, 4, 12)
		local baseText = ApexNum.formatStandard(value.Base, 4, 18)
		local heightText: string
		if isNestedHyperValue(value.Height) then
			heightText = formatNestedExpression(value.Height :: NestedHyper, depth + 1)
		else
			heightText = ApexNum.formatStandard(value.Height :: Input, 4, 18)
		end
		local name = if rankText == "2" then "tetr" elseif rankText == "3" then "pent" elseif rankText == "4" then "hex" else "H" .. rankText
		return name .. "(" .. baseText .. "," .. heightText .. ")"
	end

	function ApexNum.formatNested(value: NestedInput, depth: number?, places: number?, maxChars: number?): string
		local digits = sanitizePlaces(places, 4)
		local budget = sanitizeFormatBudget(maxChars)
		-- hyperNested/pentNested can return an ordinary Value, not only a node.
		if not isNestedHyperValue(value) then return ApexNum.formatStandard(value, digits, budget) end
		return formatNestedCompact(value :: NestedHyper, digits, budget, sanitizeIntegerOption(depth, 0, 0, 65))
	end

	-- Only the single most recent short, immutable text is retained for each run view.
	R.encoded = setmetatable({}, {__mode="k"})
	function R.field(c)
		local t = R.data[c]
		if not t then return coordExactText(c) end
		local hit = R.encoded[c]
		if hit then return hit end
		local str = R.encode(c)
		if #str <= 256 then R.encoded[c] = str end
		return str
	end
	function R.write(x: Value): string
		local l,r,h = x.Layer,x.Rank,x.Count
		if l == r and r == h and l ~= EMPTY_COORD and R.data[l] then
			local hit = R.sharedText
			if hit and hit.coord == l and hit.sign == x.Sign and hit.flags == x.Flags and hit.mag == x.Mag and hit.phase == x.Phase then return hit.text end
			local text = (if x.Sign < 0 then "AP3|-1|" else "AP3|1|")..tostring_(x.Flags).."|"..f64Text(x.Mag).."|"..f64Text(x.Phase).."|"..R.field(l).."|=|="
			if #text <= 256 and #R.data[l] <= 32 then
				local slot = hit or {}
				slot.coord,slot.sign,slot.flags,slot.mag,slot.phase,slot.text = l,x.Sign,x.Flags,x.Mag,x.Phase,text
				R.sharedText = slot
			end
			return text
		end
		local layer = R.field(l)
		local rank = if #r > 0 and (r == l or (#r >= 64 and R.data[r] and R.data[l] and coordEqual(r,l))) then "=" else R.field(r)
		local count = if #h > 0 and (h == r or (#h >= 64 and R.data[h] and R.data[r] and coordEqual(h,r))) then "=" elseif #h > 0 and (h == l or (#h >= 64 and R.data[h] and R.data[l] and coordEqual(h,l))) then "^" else R.field(h)
		if #r > 0 and layer == rank then rank = "=" end
		if #h > 0 and (count == rank or rank == "=" and count == layer) then count = "="
		elseif #h > 0 and count == layer then count = "^" end
		return (if x.Sign < 0 then "AP3|-1|" elseif x.Sign == 0 then "AP3|0|" else "AP3|1|")..tostring_(x.Flags).."|"..f64Text(x.Mag).."|"..f64Text(x.Phase).."|"..layer.."|"..rank.."|"..count
	end
	function R.storage(value: any): string
		if isNestedHyperValue(value) then return formatNestedExpression(value :: NestedHyper, 0) end
		if typeof_(value) == "number" then
			local n = value :: number
			if n == 0 then return "0" end
			if abs(n) < HUGE then
				local short = tostring_(n)
				if abs(n) >= 1e-15 and abs(n) <= MAX_SAFE_INTEGER then return short end
				local x = fromNumber(n)
				local parsed = parseString(short)
				if x.Flags == parsed.Flags and sameCore(x,parsed) then return short end
				return R.storage(x)
			end
			return f64Text(n)
		end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		local mag = x.Mag
		if isNan(mag) then return "NaN" end
		if x.Sign == 0 then return "0" end
		if mag == HUGE then return if x.Sign < 0 then "-Infinity" else "Infinity" end

		if x.Flags == 0 and #x.Layer == 0 and #x.Rank == 0 and x.Phase == 0 then
			return tostring_(x.Sign * mag)
		end

		return R.write(x)
	end

	-- For numeric saves that must remain readable by pre-4.5 builds.
	function ApexNum.toLegacyString(value: Input): string
		return R.storage(value)
	end
	function ApexNum.toString(value: any): string
		if type(value) == "string" and (sbyte(value,1) or 33) <= 32 then value = trim(value) end
		if type(value) == "string" and ssub(value,1,4) == "OP1:" then value = ApexNum.fromString(value) end
		if type(value) == "table" and value.Terms and ApexNum.Adaptive.Operators.isProgram(value) then return assert(ApexNum.Adaptive.Operators.encode(value),"Operator serialization budget") end
		if type(value) == "string" and sbyte(value,1) == 65 and (ssub(value,1,4) == "AX1;" or ssub(value,1,4) == "AX2;" or ssub(value,1,4) == "AX3;") then value = ApexNum.fromString(value) end
		if type(value) == "string" and (sbyte(value,1) == 123 or sbyte(value,1) == 66) then value = R.readExpression(trim(value)) end
		if type(value) == "table" then
			if value.__ApexToken == VALUE_TOKEN then
				local l,r = #value.Layer,#value.Rank
				if l == 0 and r == 0 and value.Flags == 0 and value.Phase == 0 and value.Mag < HUGE then
					return if value.Sign == 0 then "0" else tostring_(value.Sign*value.Mag)
				end
				if l+r > 0 and value.Mag < HUGE and value.Sign ~= 0 then
					if (l == 1 and r == 0 and value.Mag == 1e10) or (l == 0 and r == 1) then
						local text = R.rowLabel(value)
						if text then return text end
					end
					return R.write(value)
				end
			elseif value.Op and (ApexNum :: any).Adaptive.isExpression(value) then return (assert(((ApexNum :: any).Adaptive.encode(value)),"Graph serialization budget"))
			elseif value.Length and R.isRow(value) then return R.rowText(value)
			elseif isNestedHyperValue(value) then return R.expression(value) end
		end
		return R.storage(value)
	end
	slot_k_FIRST_SUFFIXES = FIRST_SUFFIXES
	slot_k_G_FORMATS = G_FORMATS
	slot_k_SUFFIX_CACHE = SUFFIX_CACHE
	slot_k_formatNestedExpression = formatNestedExpression
	slot_k_generatedSuffix = generatedSuffix
end

-- Display
local slot_k_commaInteger: (number)->string
local slot_k_compactIntegerForMeta: (number,number)->string
local slot_k_formatHyperCompactTrusted: (Value,number,number)->string
local slot_k_limbSummary: (string,Coord,number)->string
local slot_k_minimumMantissaChars: (number)->number
do
	local EMPTY_COORD = slot_EMPTY_COORD
	local FLOAT_EPSILON = slot_FLOAT_EPSILON
	local LN10 = slot_LN10
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local R = slot_R
	local VALUE_TOKEN = slot_VALUE_TOKEN
	local coerce = slot_coerce
	local hasHyperTrusted = slot_hasHyperTrusted
	local isInf = slot_isInf
	local isNan = slot_isNan
	local isNestedHyperValue = slot_isNestedHyperValue
	local isReciprocalTrusted = slot_isReciprocalTrusted
	local __k_G_FORMATS = slot_k_G_FORMATS
	local __k_generatedSuffix = slot_k_generatedSuffix
	local __k_nativeScientificParts = slot_k_nativeScientificParts
	local sanitizeFormatBudget = slot_sanitizeFormatBudget
	local sanitizeIntegerOption = slot_sanitizeIntegerOption
	local sanitizePlaces = slot_sanitizePlaces
	local toFiniteNumberOrNil = slot_toFiniteNumberOrNil
	local G_FORMATS = __k_G_FORMATS
	local generatedSuffix = __k_generatedSuffix
	local nativeScientificParts = __k_nativeScientificParts
	local function commaInteger(n: number): string
		local negative = n < 0
		local an = abs(n)
		if an >= 1000 and an < 1000000 and an == floor(an) then
			local digits = tostring_(an)
			return (if negative then "-" else "") .. ssub(digits,1,#digits-3) .. "," .. ssub(digits,-3)
		end
		local digits = sformat("%.0f", an)
		local length = #digits
		if length <= 3 then return (negative and "-" or "") .. digits end
		local first = length % 3
		if first == 0 then first = 3 end
		local out = tcreate(floor((length - 1) / 3) + 1)
		local count = 1
		out[count] = ssub(digits, 1, first)
		local pos = first + 1
		while pos <= length do
			count += 1
			out[count] = ssub(digits, pos, pos + 2)
			pos += 3
		end
		return (negative and "-" or "") .. tconcat(out, ",")
	end

	local function normalizeDisplayFloatText(text: string): string
		local p = sfind(text, "e+", 1, true)
		if p ~= nil then
			text = ssub(text, 1, p) .. ssub(text, p + 2)
		end

		if sfind(text, ".", 1, true) ~= nil
			and sfind(text, "e", 1, true) == nil
			and sfind(text, "E", 1, true) == nil
		then
			local last = #text
			while last > 0 and sbyte(text, last) == 48 do last -= 1 end
			if last > 0 and sbyte(text, last) == 46 then last -= 1 end
			if last ~= #text then text = ssub(text, 1, last) end
		end

		if text == "-0" then return "0" end
		return text
	end

	-- Round once. Allow at most one millionth of a display unit for log
	-- reconstruction error near a midpoint. The stored magnitude never changes.
	function R.coefficient(m: number, p: number, lg: number?, source: number?, offset: number?): string
		if m == 0 then return "0" end
		if m < 1 and p <= 12 then
			local e = floor(log10(m))
			if e >= -4 then
				local scale = 10^(p-1-e)
				local z = m*scale
				if abs(z-floor(z)-0.5) <= z*FLOAT_EPSILON*2 then
					return tostring_(tonumber_(R.nativeLabel(m,p,false)))
				end
				return tostring_(floor(z+0.5)/scale)
			end
		end
		if p > 12 or m < 1 or m >= 1000 then return sformat(G_FORMATS[p],m) end
		local whole = if m < 10 then 1 elseif m < 100 then 2 else 3
		local scale = 10^abs(p-whole)
		local z = if p >= whole then m*scale else m/scale
		local integer = floor(z)
		local tolerance = if lg then min(1e-6,z*FLOAT_EPSILON*(2+abs(lg)*LN10)) else z*FLOAT_EPSILON*2
		-- Re-read the original decimal around native ties. Neighbouring doubles
		-- may have landed on the same scaled coefficient after division.
		if source and abs(z-integer-0.5) <= tolerance then
			local label = R.nativeLabel(source,p,false)
			local pos = sfind(label,"e",1,true) :: number
			local shift = (tonumber_(ssub(label,pos+1)) :: number)-(offset or 0)
			return tostring_(tonumber_(ssub(label,1,pos)..tostring_(shift)))
		end
		if z-integer >= 0.5-tolerance then integer += 1 end
		return tostring_(if p >= whole then integer/scale else integer*scale)
	end

	-- Take the shortest native decimal apart without recomputing its logarithm.
	-- A discarded digit of five carries away from zero on either sign.
	function R.nativeLabel(n: number, places: number?, engineering: boolean): string
		local s = tostring_(abs(n))
		local mark = sfind(s,"e",1,true)
		local e = 0
		if mark then
			e = tonumber_(ssub(s,mark+1)) :: number
			s = ssub(s,1,mark-1)
		end
		local dot = sfind(s,".",1,true)
		e += (dot or (#s+1))-2
		if dot then s = ssub(s,1,dot-1)..ssub(s,dot+1) end
		local first = sfind(s,"[1-9]") :: number
		if first > 1 then s = ssub(s,first); e -= first-1 end
		if places ~= nil then
			local p = sanitizePlaces(places,4)
			if #s > p then
				if sbyte(s,p+1) >= 53 then
					s = tostring_((tonumber_(ssub(s,1,p)) :: number)+1)
					if #s > p then e += 1; s = "1" end
				else s = ssub(s,1,p) end
			end
		end
		local last = #s
		while last > 1 and sbyte(s,last) == 48 do last -= 1 end
		if last < #s then s = ssub(s,1,last) end
		local shift = if engineering then e%3 else 0
		local whole = 1+shift
		if #s < whole then s ..= string.rep("0",whole-#s)
		elseif #s > whole then s = ssub(s,1,whole).."."..ssub(s,whole+1) end
		return (if n < 0 then "-" else "")..s.."e"..tostring_(e-shift)
	end

	local function engineeringMantissaText(mantissa: number, exponent: number, sig: number): (string, number)
		local text = normalizeDisplayFloatText(sformat(G_FORMATS[sig], mantissa))
		local rounded = tonumber_(text)
		if rounded ~= nil and abs(rounded) >= 1000 then
			rounded /= 1000
			exponent += 3
			text = normalizeDisplayFloatText(sformat(G_FORMATS[sig], rounded))
		end
		return text, exponent
	end

	local function sigBudget(n: number, budget: number, preferredSig: number?): string
		if isNan(n) then return "NaN" end
		if n == HUGE then return "Infinity" end
		if n == -HUGE then return "-Infinity" end
		budget = sanitizeIntegerOption(budget, ApexNum.DEFAULT_MAX_FORMAT_CHARS, 1, 4096)
		local preferred = sanitizePlaces(preferredSig, 6)
		local maxSig = min(15, preferred, budget + 2)

		-- Most values fit on the first or second try; skip unnecessary precision passes.
		local sig = maxSig
		local best = ""
		while sig >= 1 do
			local text = normalizeDisplayFloatText(sformat(G_FORMATS[sig], n))
			if #text <= budget then return text end
			best = text
			local over = #text - budget
			sig -= max(1, over)
		end

		if #best <= budget then return best end
		if n == 0 then return "0" end

		local e = floor(log10(abs(n)))
		local prefix = if n < 0 then "-" else ""
		local short = prefix .. "E" .. tostring_(e)
		if #short <= budget then return short end
		return ssub(short, 1, budget)
	end

	local function minimumMantissaChars(mantissa: number): number
		if mantissa >= 100 then return 3 end
		if mantissa >= 10 then return 2 end
		return 1
	end

	local function compactPositiveScalar(n: number, budget: number, allowComma: boolean): string
		if n < 1000 then return sigBudget(n, budget, min(6, budget)) end
		if allowComma and n < 1000000 and n == floor(n) then
			local comma = commaInteger(n)
			if #comma <= budget then return comma end
		end

		local group = floor(log10(n) / 3)
		if group >= 1 and group <= ApexNum.SUFFIX_MAX_GROUP then
			local suffix = generatedSuffix(group) :: string
			local mantissa = n / (10 ^ (group * 3))
			local available = budget - #suffix
			if available >= minimumMantissaChars(mantissa) then return sigBudget(mantissa, available, available) .. suffix end
		end

		local e = floor(log10(n))
		return "E" .. compactPositiveScalar(e, max(1, budget - 1), true)
	end

	local compactIntegerForMeta: (n: number, budget: number) -> string
	compactIntegerForMeta = function(n: number, budget: number): string
		n = max(0, floor(n))
		if n < 1000 then return tostring_(n) end
		if n < 1000000 then
			local c = commaInteger(n)
			if #c <= budget then return c end
		end
		return compactPositiveScalar(n, budget, false)
	end

	local coordDominantText: (c: Coord, budget: number) -> string
	coordDominantText = function(c: Coord, budget: number): string
		if #c == 0 then return "0" end
		local dominant = c[#c]
		if dominant == floor(dominant) and dominant <= MAX_SAFE_INTEGER then
			return compactIntegerForMeta(dominant, budget)
		end
		return compactPositiveScalar(dominant, budget, false)
	end

	local function limbSummary(marker: string, c: Coord, budget: number): string
		if #c == 0 then return marker .. "0" end
		local limbCountText = compactIntegerForMeta(#c, max(1, budget - #marker))
		if #c == 1 then
			local directBudget = max(1, budget - #marker)
			return marker .. compactIntegerForMeta(c[1], directBudget)
		end
		local head = marker .. limbCountText .. ":"
		local tailBudget = max(1, budget - #head)
		local tail = coordDominantText(c, tailBudget)
		local candidate = head .. tail
		if #candidate <= budget then return candidate end
		return marker .. limbCountText
	end

	local function recursiveLabel(marker: string, c: Coord, budget: number): string?
		if #c ~= 2 or c[2] < 1 or c[2] > 3 or c[2] ~= floor(c[2]) then return nil end
		local head = marker .. string.rep("E",c[2])
		if #head >= budget then return nil end
		local seed = tostring_(c[1])
		if #head + #seed <= budget then return head .. seed end
		return nil
	end

	local function formatHyperCompactTrusted(x: Value, places: number, budget: number): string
		local prefix = if x.Sign < 0 then "-" else ""
		local innerBudget = max(1, budget - #prefix)
		local rank = x.Rank
		local count = x.Count
		local phase = x.Phase

		local body: string
		if #rank == 1 then
			local r = rank[1]
			local marker = if r == 2 then "T" elseif r == 3 then "P" elseif r == 4 then "H4:" else "H" .. compactIntegerForMeta(r, 3) .. ":"
			if #count <= 1 then
				local whole = if #count == 0 then 1 else count[1] + 1
				local heightText: string
				if phase == 0 then
					heightText = compactIntegerForMeta(whole, max(1, innerBudget - #marker))
				else
					heightText = sigBudget(whole + phase, max(1, innerBudget - #marker), min(places, 6))
				end
				body = marker .. heightText
			else
				local detail = recursiveLabel(marker,count,innerBudget)
				if detail and phase == 0 then return prefix .. detail end
				local head = marker .. "C"
				body = head .. compactIntegerForMeta(#count, max(1, innerBudget - #head))
				if phase ~= 0 and #body + 1 <= innerBudget then body ..= "+" end
			end
		else
			local detail = recursiveLabel("HR",rank,innerBudget)
			if detail then return prefix .. detail end
			local head = "HR" .. compactIntegerForMeta(#rank, max(1, innerBudget - 3)) .. ":"
			body = head .. coordDominantText(rank, max(1, innerBudget - #head))
		end

		if #body > innerBudget then
			body = if #rank > 1 then "HR" .. compactIntegerForMeta(#rank, max(1, innerBudget - 2)) else "H" .. compactIntegerForMeta(rank[1], max(1, innerBudget - 1))
		end
		return prefix .. body
	end

	function ApexNum.toScientific(value: Input, places: number?): string

		if typeof_(value) == "number" then
			local n = value :: number
			if isNan(n) then return "NaN" end
			if n == 0 then return "0" end
			if isInf(n) then return if n < 0 then "-Infinity" else "Infinity" end
			return R.nativeLabel(n,places,false)
		end

		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		local mag = x.Mag
		if isNan(mag) then return "NaN" end
		if x.Sign == 0 then return "0" end
		if mag == HUGE then return if x.Sign < 0 then "-Infinity" else "Infinity" end

		local n = toFiniteNumberOrNil(x)
		if n ~= nil and n ~= 0 and x.Layer == EMPTY_COORD then
			return R.nativeLabel(n,places,false)
		end

		local layer = x.Layer
		if not hasHyperTrusted(x) then
			local logValue: number? = nil
			if #layer == 1 and layer[1] == 1 then
				logValue = if isReciprocalTrusted(x) then -mag else mag
			elseif #layer == 0 and isReciprocalTrusted(x) then
				logValue = -log10(mag)
			end

			if logValue ~= nil then
				local e = floor(logValue)
				local m = 10 ^ (logValue - e)
				local prefix = if x.Sign < 0 then "-" else ""
				local text: string
				text = R.coefficient(m,sanitizePlaces(places,12),logValue)
				if (tonumber_(text) or 0) >= 10 then text,e = "1",e+1 end
				return prefix .. text .. "e" .. (if abs(e)>MAX_SAFE_INTEGER then "("..tostring_(e)..")" else tostring_(e))
			end
		end

		return ApexNum.formatStandard(x,sanitizePlaces(places,4),ApexNum.DEFAULT_MAX_FORMAT_CHARS)
	end

	function ApexNum.formatScientific(value: NestedInput, places: number?): string
		if isNestedHyperValue(value) then return ApexNum.formatNested(value :: NestedHyper, 0, places) end
		return ApexNum.toScientific(value :: Input, places)
	end

	function ApexNum.formatEngineering(value: NestedInput, places: number?): string
		if isNestedHyperValue(value) then return ApexNum.formatNested(value :: NestedHyper, 0, places) end
		local p = sanitizePlaces(places,4)
		local m,e
		if type(value) == "number" and value ~= 0 and abs(value) < HUGE then
			m,e = nativeScientificParts(value)
		else
			m,e = ApexNum.scientificParts(value :: Input)
		end
		if not m or not e or m == 0 or abs(e) > MAX_SAFE_INTEGER then return ApexNum.toScientific(value :: Input,p) end
		local shift = e % 3
		local exp = e - shift
		local mantissa = m * (if shift == 2 then 100 elseif shift == 1 then 10 else 1)
		local text, adjusted = engineeringMantissaText(mantissa,exp,p)
		local rounded = tonumber_(text)
		if rounded and abs(rounded) >= 1 and rounded == floor(rounded) then text = tostring_(rounded) end
		return text .. "e" .. tostring_(adjusted)
	end

	function ApexNum.formatComma(value: NestedInput, places: number?): string
		if isNestedHyperValue(value) then return ApexNum.formatNested(value :: NestedHyper, 0, places) end
		local p = sanitizePlaces(places, 6)
		if typeof_(value) == "number" then
			local n = value :: number
			if not isNan(n) and not isInf(n) and n == floor(n) and abs(n) <= MAX_SAFE_INTEGER then
				return commaInteger(n)
			end
			return sigBudget(n, 24, p)
		end

		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value :: Input)
		local n = toFiniteNumberOrNil(x)
		if n == nil then return ApexNum.formatStandard(x, sanitizePlaces(places, 4), ApexNum.DEFAULT_MAX_FORMAT_CHARS) end
		if n == floor(n) and abs(n) <= MAX_SAFE_INTEGER then return commaInteger(n) end
		return sigBudget(n, 24, p)
	end

	function ApexNum.formatLimb(value: NestedInput, maxChars: number?): string
		if isNestedHyperValue(value) then return ApexNum.formatNested(value :: NestedHyper, 0, 4, maxChars) end
		local budget = sanitizeFormatBudget(maxChars)
		if typeof_(value) == "number" then return ApexNum.formatStandard(value,4,budget) end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value :: Input)
		local prefix = if x.Sign < 0 then "-" else ""
		local inner = max(1, budget - #prefix)
		if hasHyperTrusted(x) then
			local rank = x.Rank
			if #rank >= 2 then return prefix .. limbSummary("HR", rank, inner) end
			local count = x.Count
			if #count >= 2 then return prefix .. limbSummary("HC", count, inner) end
			return prefix .. limbSummary("H", rank, inner)
		end
		return prefix .. limbSummary("L", x.Layer, inner)
	end

	-- Display suffixes never enter the parser's reverse lookup.
	slot_k_commaInteger = commaInteger
	slot_k_compactIntegerForMeta = compactIntegerForMeta
	slot_k_formatHyperCompactTrusted = formatHyperCompactTrusted
	slot_k_limbSummary = limbSummary
	slot_k_minimumMantissaChars = minimumMantissaChars
end

-- Format
do
	local COORD_1 = slot_COORD_1
	local EMPTY_COORD = slot_EMPTY_COORD
	local EXP_LIMIT = slot_EXP_LIMIT
	local FLOAT_EPSILON = slot_FLOAT_EPSILON
	local LN10 = slot_LN10
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local R = slot_R
	local VALUE_TOKEN = slot_VALUE_TOKEN
	local coerce = slot_coerce
	local fromNumber = slot_fromNumber
	local isApexValue = slot_isApexValue
	local isNestedHyperValue = slot_isNestedHyperValue
	local isReciprocalTrusted = slot_isReciprocalTrusted
	local __k_FIRST_SUFFIXES = slot_k_FIRST_SUFFIXES
	local __k_G_FORMATS = slot_k_G_FORMATS
	local __k_SMALL_COORDS = slot_k_SMALL_COORDS
	local __k_SUFFIX_CACHE = slot_k_SUFFIX_CACHE
	local __k_commaInteger = slot_k_commaInteger
	local __k_compactIntegerForMeta = slot_k_compactIntegerForMeta
	local __k_dynamicCoords = slot_k_dynamicCoords
	local __k_formatHyperCompactTrusted = slot_k_formatHyperCompactTrusted
	local __k_generatedSuffix = slot_k_generatedSuffix
	local __k_limbSummary = slot_k_limbSummary
	local __k_minimumMantissaChars = slot_k_minimumMantissaChars
	local limbCache = slot_limbCache
	local makeNaN = slot_makeNaN
	local policy = slot_policy
	local sanitizeFormatBudget = slot_sanitizeFormatBudget
	local sanitizePlaces = slot_sanitizePlaces
	local textCache = slot_textCache
	local toFiniteNumberOrNil = slot_toFiniteNumberOrNil
	local trim = slot_trim
	local FIRST_SUFFIXES = __k_FIRST_SUFFIXES
	local G_FORMATS = __k_G_FORMATS
	local SMALL_COORDS = __k_SMALL_COORDS
	local SUFFIX_CACHE = __k_SUFFIX_CACHE
	local commaInteger = __k_commaInteger
	local compactIntegerForMeta = __k_compactIntegerForMeta
	local dynamicCoords = __k_dynamicCoords
	local formatHyperCompactTrusted = __k_formatHyperCompactTrusted
	local generatedSuffix = __k_generatedSuffix
	local limbSummary = __k_limbSummary
	local minimumMantissaChars = __k_minimumMantissaChars
	do
		local metric = {[-10]="q",[-9]="r",[-8]="y",[-7]="z",[-6]="a",[-5]="f",[-4]="p",[-3]="n",[-2]="u",[-1]="m",[0]="","k","M","G","T","P","E","Z","Y","R","Q"}
		local names = {" thousand"," million"," billion"," trillion"," quadrillion"," quintillion"," sextillion"," septillion"," octillion"," nonillion"," decillion"}
		local letters = {}
		-- Diagnostic scans run only on request, outside arithmetic and display paths.
		function ApexNum.getCacheStats()
			local c = limbCache
			local texts,bytes,inputs,pairs,tails,small,alphaCount = 0,0,0,0,0,0,0
			for _,v in c.text do texts += 1; bytes += #v end
			for _ in c.canonical do inputs += 1 end
			for i,a in c.left do
				local b = c.right[i]
				if b and (c.partner[a] == b or c.partner[b] == a) then pairs += 1 end
			end
			for _ in c.tails do tails += 1 end
			small = 256+#dynamicCoords
			for _ in letters do alphaCount += 1 end
			return {EncodedCoordinates=texts,EncodedBytes=bytes,ReservedBytes=c.bytes,ReservedSlots=c.strings,FrozenInputs=inputs,ComparisonPairs=pairs,CoordinateTails=tails,SmallCoordinates=small,AlphabeticSuffixes=alphaCount,ParsedValue=textCache.value~=nil,Decimal=textCache.decimal~="",Generation=c.epoch}
		end

		-- Preserve the FIFO order of still-live strings while removing holes left by GC.
		function ApexNum.pruneCaches(): number
			local c = limbCache
			local keys,sizes,head,count = c.keys,c.sizes,c.head,c.strings
			c.keys,c.sizes,c.head,c.strings,c.bytes = setmetatable({}, {__mode="v"}),{},1,0,0
			for i=0,count-1 do
				local slot = (head+i-1)%c.textLimit+1
				local key = keys[slot]
				if key and c.text[key] then
					local n = c.strings+1
					c.keys[n],c.sizes[n],c.strings,c.bytes = key,sizes[slot],n,c.bytes+sizes[slot]
				end
			end
			return count-c.strings
		end

		function ApexNum.clearCaches()
			if ApexNum.Cache then ApexNum.Cache.clear() end
			R.clearRows()
			table.clear(R.suffixSlots)
			R.encoded = setmetatable({}, {__mode="k"})
			R.sharedText,R.depthText = nil,nil
			R.repeatLimb,R.repeatDepth,R.repeatResult = nil,nil,nil
			R.lastPayload,R.lastDecoded,R.lastExact,R.lastBuilt = nil,nil,nil,nil
			R.lbText,R.lbBinary,R.lbReads = nil,nil,nil
			R.compactInt,R.compactKey,R.compactWire = nil,nil,nil
			local c = limbCache
			-- Replace the weak indexes so their allocated capacity can be collected too.
			for _,key in {"partner","canonical"} do c[key] = setmetatable({}, {__mode="kv"}) end
			for _,key in {"order","text","flags","positions","tails"} do c[key] = setmetatable({}, {__mode="k"}) end
			for _,key in {"keys","inputs","left","right","tailKeys"} do c[key] = setmetatable({}, {__mode="v"}) end
			c.sizes,c.strings,c.bytes,c.head = {},0,0,1
			c.pairSlot,c.inputSlot,c.tailSlot = 0,0,0
			textCache.last,textCache.value,textCache.decimal,textCache.number = "",nil,"",0
			letters = {}
			for _,i in dynamicCoords do SMALL_COORDS[i] = nil end
			table.clear(dynamicCoords)

			c.epoch += 1
		end

		local scales = { [0]=1,10,100,1000,10000,100000,1000000 }
		local powers = {[0]=1}
		for i = -10,102 do powers[i] = 10 ^ (3*i) end

		local function alpha(index: number): string
			local existing = letters[index]
			if existing then return existing end
			local n, text = index, ""
			while n > 0 do
				n -= 1
				text = string.char(97 + n % 26) .. text
				n = floor(n/26)
			end
			if index <= 4096 then letters[index] = text end
			return text
		end

		local function suffix(style: string, group: number): string?
			if group == 0 then return "" end
			if style == "hud" then return if group > 0 and group <= 10 then FIRST_SUFFIXES[group] else nil end
			if style == "metric" then return metric[group] end
			if group < 1 then return nil end
			if style == "alphabetic" then return alpha(group) end
			if style == "hybrid" then return if group <= 4 then FIRST_SUFFIXES[group] else alpha(group + 22) end
			if style == "extended" then
				if group <= 999 then return SUFFIX_CACHE[group] or generatedSuffix(group) end
				if group <= ApexNum.EXTENDED_MAX_GROUP then return "~" .. alpha(group-999) end
				return nil
			end
			if style == "words" then return names[group] end
			return nil
		end

		-- Exact nested strings keep the v2.2 renderer independent of display settings.
		local legacyLimb = ApexNum.formatLimb
		local legacyComma = ApexNum.formatComma
		local legacyScientific = ApexNum.formatScientific
		local legacyEngineering = ApexNum.formatEngineering
		local repeats = {"E","EE","EEE","EEEE","EEEEE","EEEEEE","EEEEEEE","EEEEEEEE"}
		local function narrow(prefix: string, exponent: number, budget: number): string
			local e = if abs(exponent) <= MAX_SAFE_INTEGER then tostring_(abs(exponent)) else sformat("%.0f",abs(exponent))
			local head = prefix .. (if exponent < 0 then "E-" else "E")
			if #head + #e <= budget then return head .. e end
			local room = budget - #head
			if room >= 2 then
				local group = floor(log10(abs(exponent))/3)
				local label = FIRST_SUFFIXES[group]
				if label then
					local t = tostring_(math.round(abs(exponent)/powers[group])) .. label
					if #t <= room then return head .. t end
				end
			end
			return prefix .. (if exponent < 0 then "min" else "max")
		end

		local function exponentText(lg: number, prefix: string, p: number, budget: number, source: number?): string
			local exponent = floor(lg)
			local m = 10 ^ (lg-exponent)
			for pass = 1,2 do
				local head = if exponent < 0 then "E-" else "E"
				local e = abs(exponent)
				local tail = if e >= 1000 and e < 1000000 then commaInteger(e) else tostring_(e)
				local space = budget - #prefix - #head
				if #tail > space or (m ~= 1 and #tail == space) then tail = tostring_(e) end
				if #tail > space then return narrow(prefix,exponent,budget) end
				if m == 1 then return prefix .. head .. tail end
				local room = space - #tail
				local sig = min(p,max(1,room-1))
				local text = R.coefficient(m,sig,lg,source,exponent)
				if (tonumber_(text) or 0) >= 10 then
					exponent += 1
					m = 1
				elseif #text <= room then
					return prefix .. text .. head .. tail
				else
					return prefix .. head .. tail
				end
			end
			return narrow(prefix,exponent,budget)
		end

		local function depthLabel(x: Value,budget: number): string
			local l,r,h = #x.Layer,#x.Rank,#x.Count
			local simple = r == h and h == l and r >= 64 and x.Sign == 1 and not isReciprocalTrusted(x)
			if simple and R.depthWidth == budget and R.depthCount == r and R.depthText then return R.depthText end
			local prefix = if x.Sign < 0 then "-" else ""
			if isReciprocalTrusted(x) then prefix ..= "1/" end
			local room = budget-#prefix
			local n = if r > 1 then r elseif h > 1 then h else l
			local marker = if r > 1 then "R" elseif h > 1 then "C" else "L"
			if n == 0 and room < 2 then return prefix..marker end
			if r == h and h == l and r >= 64 and room >= 6 then
				local text = "RCL"..compactIntegerForMeta(n,room-3)
				if simple and #text <= room then R.depthWidth,R.depthCount,R.depthText = budget,r,text end
				if #text <= room then return prefix..text end
			end
			if room >= 8 then
				local text = "R"..tostring_(r).." C"..tostring_(h).." L"..tostring_(l)
				if #text <= room then return prefix..text end
			end
			local text = marker..compactIntegerForMeta(n,max(1,room-1))
			if #text <= room then return prefix..text end
			local power = marker.."e"..tostring_(floor(log10(max(1,n))))
			return prefix..(if #power <= room then power else marker)
		end
		function ApexNum.formatDepth(value: NestedInput, width: number?): string
			if isNestedHyperValue(value) then return ApexNum.formatNested(value,0,4,width) end
			if type(value) == "table" and (value :: any).Length and R.isRow(value) then return R.rowFormat(value,width) end
			return depthLabel(coerce(value :: Input),sanitizeFormatBudget(width))
		end
		local function innerLabel(x: Value, p: number, budget: number): string
			if #x.Rank >= 64 or #x.Count >= 64 or #x.Layer >= 64 then return depthLabel(x,budget) end
			local prefix = if x.Sign < 0 then "-" else ""
			if isReciprocalTrusted(x) then prefix ..= "1/" end
			local room = budget - #prefix
			local layer = x.Layer
			if #layer == 1 and #x.Rank == 0 and layer[1] >= 2 and layer[1] == floor(layer[1]) then
				local depth = layer[1]
				local marker = if depth <= ApexNum.MAX_REPEATED_E_DISPLAY then repeats[depth] else nil
				local top = x.Mag
				local text = if top == floor(top) and top < 1000000 then commaInteger(top) else sformat(G_FORMATS[min(p,6)],top)
				if marker and #marker+#text <= room and not sfind(text,"e",1,true) then return prefix .. marker .. text end
				if top >= 1000 and top < 1e15 then
					local g = floor(log10(top)/3)
					local digits = sformat(G_FORMATS[min(4,p)],top / powers[g])
					local rounded = tonumber_(digits)
					if rounded and rounded >= 1000 then
						text = "1" .. FIRST_SUFFIXES[g+1]
					elseif rounded then
						text = (if sfind(digits,"e",1,true) then tostring_(rounded) else digits) .. FIRST_SUFFIXES[g]
					end
				end
				if marker and #marker+#text <= room then return prefix .. marker .. text end
				local head = if marker then "E^"..tostring_(depth) else "L"..compactIntegerForMeta(depth,max(1,room-1))
				if #head+1+#text <= room then return prefix .. head .. ":" .. text end
				if #head <= room then return prefix .. head end
			else
				local body = if #x.Rank > 0 then formatHyperCompactTrusted(x,p,budget) else limbSummary("L",layer,max(1,room))
				if #x.Rank > 0 and x.Sign < 0 then body = ssub(body,2) end
				if #body <= room then return prefix .. body end
			end
			return (if x.Sign < 0 then "-" else "") .. (if isReciprocalTrusted(x) then "min" else "max")
		end

		R.innerLabel = innerLabel
		local function deep(x: Value, p: number, budget: number): string
			local label = R.rowLabel(x)
			if label then
				if #label <= budget then return label end
				if R.shortSource == label and R.shortWidth == budget and R.shortPlaces == p and R.shortEpoch == limbCache.epoch then return R.shortLabel end
				R.shortSource,R.shortWidth,R.shortPlaces,R.shortEpoch = label,budget,p,limbCache.epoch
				R.shortLabel = innerLabel(x,p,budget)
				return R.shortLabel
			end
			return innerLabel(x,p,budget)
		end
		-- Round the normalized coefficient before appending the exponent.
		local function scientificLabel(lg: number, prefix: string, p: number, budget: number): string
			local e = floor(lg)
			local m = 10^(lg-e)
			local tail = "e"..(if abs(e)>MAX_SAFE_INTEGER then "("..tostring_(e)..")" else tostring_(e))
			local room = budget-#prefix-#tail
			if room < 1 then return narrow(prefix,e,budget) end
			local digits = min(p,max(1,room-1))
			local body = if m == 1 then "1" else R.coefficient(m,digits,lg)
			if m >= 9.5 and (tonumber_(body) or 0) >= 10 then
				e += 1
				body,tail = "1","e"..(if abs(e)>MAX_SAFE_INTEGER then "("..tostring_(e)..")" else tostring_(e))
			end
			if #body+#tail+#prefix <= budget then return prefix..body..tail end
			return narrow(prefix,e,budget)
		end

		local function classic(value: any, places: number?, maxChars: number?, style: string): string
			local budget = if maxChars == nil then ApexNum.DEFAULT_MAX_FORMAT_CHARS else sanitizeFormatBudget(maxChars)
			local p = if places == nil then min(12,budget) else sanitizePlaces(places,4)
			local n: number
			local lg: number? = nil
			local prefix = ""
			if type(value) == "number" then
				n = value
			elseif type(value) == "table" and value.Length and R.isRow(value) then return R.rowFormat(value,budget)
			elseif isNestedHyperValue(value) then
				return ApexNum.formatNested(value,0,p,budget)
			else
				local x = if type(value) == "table" and value.__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
				if (x.Mag == 1e10 and R.threshold == 3 and #x.Layer == 1) or #x.Rank > 0 or #x.Layer > 1 or (#x.Layer == 1 and x.Layer[1] ~= 1) then return deep(x,p,budget) end
				if #x.Layer == 1 then
					lg = if isReciprocalTrusted(x) then -x.Mag else x.Mag
					n = x.Sign
				else
					n = x.Sign * (if isReciprocalTrusted(x) then 1/x.Mag else x.Mag)
				end
			end
			if n ~= n then return "NaN" end
			if n == 0 then return "0" end
			if n < 0 then prefix = "-" end
			local a = abs(n)
			if a == HUGE then return prefix .. (if budget >= #prefix + 8 then "Infinity" else "Inf") end
			if (lg and abs(lg) >= 1e12) or style == "exponent" then
				return exponentText(lg or log10(a),prefix,p,budget,if lg then nil else a)
			end
			if style == "standard" then
				if lg and (lg >= 303 or lg < -302) then return scientificLabel(lg,prefix,p,budget) end
				if not lg and (a >= 1e303 or a < 1e-302) then return scientificLabel(log10(a),prefix,p,budget) end
			end
			if lg and (lg < 0 or lg >= 3000) then return exponentText(lg,prefix,p,budget) end
			if not lg and a < 1000000 and style ~= "suffix" and a >= 1000 and a == floor(a) and (places == nil or p >= 6) then
				local text = commaInteger(n)
				if #text <= budget then return text end
			end
			if not lg and a < 1000 then
				if a == floor(a) and (places == nil or p >= 3) then return tostring_(n) end
				local text = R.coefficient(a,p,nil,a,0)
				if tonumber_(text) == 1000 then return if places == nil and style ~= "suffix" and budget >= #prefix+5 then prefix.."1,000" else prefix.."1K" end
				if #text+#prefix <= budget and not sfind(text,"e",1,true) then return prefix..text end
				return exponentText(log10(a),prefix,p,budget,a)
			end
			local logValue = lg or log10(a)
			if logValue >= 3000 then return exponentText(logValue,prefix,p,budget) end
			local group = floor(logValue/3)
			local unit = SUFFIX_CACHE[group] or generatedSuffix(group)
			if unit then
				local room = budget-#prefix-#unit
				local m = if lg then 10 ^ (lg-group*3) else a/powers[group]
				if room >= minimumMantissaChars(m) then
					local digits = R.coefficient(m,min(p,room),lg,if lg then nil else a,group*3)
					local number = tonumber_(digits) or m
					if number >= 1000 then
						if style == "standard" and group >= 100 then return scientificLabel((group+1)*3,prefix,p,budget) end
						local nextUnit = SUFFIX_CACHE[group+1] or generatedSuffix(group+1)
						if nextUnit and #prefix+1+#nextUnit <= budget then return prefix.."1"..nextUnit end
						return exponentText((group+1)*3,prefix,p,budget)
					end
					if number == floor(number) then digits = tostring_(number) end
					if #digits > room then
						digits = R.coefficient(m,max(1,room-1),lg,if lg then nil else a,group*3)
						if tonumber_(digits) == 1000 then return exponentText((group+1)*3,prefix,p,budget) end
					end
					if #digits <= room then return prefix .. digits .. unit end
				end
			end
			return exponentText(logValue,prefix,p,budget)
		end

		-- One scalar snapshot per formatter. Mutable Value objects are never retained.
		local function cachedLayer(draw: any, mode: string)
			local mag,sign,flags,phase,epoch = -1,0,0,0,-1
			local prevN,prevP,prevB,prevWidth,prevEpoch,prevLabel = nil,nil,nil,0,-1,""
			local places,width,limit,defaultWidth,label = nil,nil,0,0,""
			local rowLimit = policy.limit
			return function(v: any,p: number?,b: number?): string
				if type(v) == "string" and (mode == "scientific" or mode == "engineering") then v = ApexNum.fromString(v) end
				local n: number? = nil
				if type(v) == "table" and v.__ApexToken == VALUE_TOKEN then
					if v.Layer == COORD_1 and v.Rank == EMPTY_COORD then
						if v.Mag == mag and v.Sign == sign and v.Flags == flags and v.Phase == phase and p == places and b == width and limit == ApexNum.EXTENDED_MAX_GROUP and defaultWidth == ApexNum.DEFAULT_MAX_FORMAT_CHARS and epoch == limbCache.epoch and rowLimit == policy.limit then return label end
						if ((mode == "standard" and v.Mag > 309) or mode == "scientific" or mode == "engineering") and v.Mag < 1e12 and (v.Mag ~= 1e10 or R.threshold ~= 3) and v.Sign ~= 0 then
							local lg = if isReciprocalTrusted(v) then -v.Mag else v.Mag
							local digits = if p == nil then 12 else sanitizePlaces(p,4)
							local prefix = if v.Sign < 0 then "-" else ""
							if mode == "standard" then
								label = scientificLabel(lg,prefix,digits,if b then sanitizeFormatBudget(b) else ApexNum.DEFAULT_MAX_FORMAT_CHARS)
							else
								local e = floor(lg)
								local m = 10^(lg-e)
								local body: string
								if mode == "scientific" then
									body = R.coefficient(m,digits,lg)
									if (tonumber_(body) or 0) >= 10 then body,e = "1",e+1 end
								else
									local shift = e%3
									body = R.coefficient(m*(if shift == 2 then 100 elseif shift == 1 then 10 else 1),digits,lg)
									e -= shift
									if (tonumber_(body) or 0) >= 1000 then body,e = "1",e+3 end
									local rounded = tonumber_(body)
									if rounded and rounded >= 1 and rounded == floor(rounded) then body = tostring_(rounded) end
								end
								label = prefix..body.."e"..(if abs(e)>MAX_SAFE_INTEGER then "("..tostring_(e)..")" else tostring_(e))
								if b and #label > sanitizeFormatBudget(b) then label = classic(v,p,b,"exponent") end
							end
						else label = draw(v,p,b) end
						rowLimit = policy.limit
						mag,sign,flags,phase,epoch = v.Mag,v.Sign,v.Flags,v.Phase,limbCache.epoch
						places,width,limit,defaultWidth = p,b,ApexNum.EXTENDED_MAX_GROUP,ApexNum.DEFAULT_MAX_FORMAT_CHARS
						return label
					elseif v.Layer == EMPTY_COORD and v.Rank == EMPTY_COORD then
						if v.Flags == 0 then n = v.Sign*v.Mag end
					elseif mode == "standard" or mode == "suffix" or mode == "exponent" then
						local budget = if b == nil then ApexNum.DEFAULT_MAX_FORMAT_CHARS else sanitizeFormatBudget(b)
						return deep(v,if p == nil then min(12,budget) else sanitizePlaces(p,4),budget)
					end
				elseif type(v) == "number" then n = v end
				if n and abs(n) < EXP_LIMIT then
					if n == prevN and p == prevP and b == prevB and prevWidth == ApexNum.DEFAULT_MAX_FORMAT_CHARS and prevEpoch == limbCache.epoch then return prevLabel end
					prevLabel = draw(n,p,b)
					prevN,prevP,prevB,prevWidth,prevEpoch = n,p,b,ApexNum.DEFAULT_MAX_FORMAT_CHARS,limbCache.epoch
					return prevLabel
				end
				return draw(v,p,b)
			end
		end
		function R.decimalLabel(v: any,opt: FormatOptions): string?
			local style = opt.Style or opt.Notation
			if style and style~="standard" and style~="scientific" then return nil end
			local s: string
			if type(v)=="string" then s=v
			elseif type(v)=="number" then s=tostring(v)
			elseif type(v)=="table" and v.__ApexToken==VALUE_TOKEN and v.Rank==EMPTY_COORD then
				if v.Layer==EMPTY_COORD then s=tostring(ApexNum.toNumber(v))
				elseif v.Layer==COORD_1 and v.Mag<1e15 then
					local lg = if isReciprocalTrusted(v) then -v.Mag else v.Mag
					s=(if v.Sign<0 then "-" else "")..tostring(10^(lg-floor(lg))).."e"..tostring(floor(lg))
				else return nil end
			else return nil end
			local ok,text = pcall(ApexNum.Scientific.format,s,opt)
			return if ok then text else nil
		end
		local originalStandard = cachedLayer(function(v: any,p: number?,b: number?): string return classic(v,p,b,"standard") end,"standard")
		function ApexNum.formatStandard(v: any,p: number?,b: number?): string
			if (type(v)=="table" and v.Layer==COORD_1 and v.Mag>=1e6 and v.Mag<1e12) or (type(v)=="string" and #v>=9 and sfind(v,"[eE][+-]?%d%d%d%d%d%d%d")) then
				local text = R.decimalLabel(v,{SignificantDigits=p or 3,MaxChars=b})
				if text then return text end
			end
			return originalStandard(v,p,b)
		end
		function ApexNum.formatSuffix(v: any,p: number?,b: number?): string return classic(v,p,b,"suffix") end
		ApexNum.formatSuffix = cachedLayer(ApexNum.formatSuffix,"suffix")
		function ApexNum.formatExponent(v: any,p: number?,b: number?): string return classic(v,p,b,"exponent") end
		ApexNum.formatExponent = cachedLayer(ApexNum.formatExponent,"exponent")
		ApexNum.toScientific = cachedLayer(ApexNum.toScientific,"toScientific")
		ApexNum.formatLayer = ApexNum.formatStandard
		ApexNum.formatHyper = ApexNum.formatStandard

		local function bounded(f: any, v: any, p: number?, b: number?): string
			if type(v) == "string" then v = ApexNum.fromString(v) end
			local n = if type(v) == "number" then v else nil
			if type(v) == "table" and v.__ApexToken == VALUE_TOKEN and v.Layer == EMPTY_COORD and v.Rank == EMPTY_COORD then
				n = v.Sign*(if isReciprocalTrusted(v) then 1/v.Mag else v.Mag)
			end
			if n and n ~= 0 and abs(n) < HUGE and f ~= legacyComma then
				local label = R.nativeLabel(n,p,f == legacyEngineering)
				if b == nil or #label <= sanitizeFormatBudget(b) then return label end
				return classic(v,p,b,"exponent")
			end
			if type(v) == "table" and v.Length and R.isRow(v) then return R.rowFormat(v,b) end
			if type(v) ~= "number" and not isNestedHyperValue(v) then
				local x = coerce(v :: Input)
				if (x.Mag == 1e10 and R.threshold == 3 and #x.Layer == 1) or #x.Rank > 0 or #x.Layer > 1 or (#x.Layer == 1 and x.Layer[1] ~= 1) then
					return deep(x,sanitizePlaces(p,4),sanitizeFormatBudget(b))
				end
			end
			local text = f(v,p)
			if not b then return text end
			local width = sanitizeFormatBudget(b)
			if #text <= width then return text end
			return classic(v,p,width,"exponent")
		end
		function ApexNum.formatScientific(v: any,p: number?,b: number?): string return bounded(legacyScientific,v,p,b) end
		ApexNum.formatScientific = cachedLayer(ApexNum.formatScientific,"scientific")
		function ApexNum.formatEngineering(v: any,p: number?,b: number?): string return bounded(legacyEngineering,v,p,b) end
		ApexNum.formatEngineering = cachedLayer(ApexNum.formatEngineering,"engineering")
		function ApexNum.formatComma(v: any,p: number?,b: number?): string
			if type(v) == "table" and v.__ApexToken == VALUE_TOKEN and (#v.Rank >= 64 or #v.Layer >= 64 or #v.Count >= 64) then return depthLabel(v,sanitizeFormatBudget(b)) end
			if type(v) == "table" and v.Length and R.isRow(v) then return R.rowFormat(v,b) end
			if type(v) == "string" then v = ApexNum.fromString(v) end
			if R.isRow(v) then return R.rowFormat(v,b) end
			if type(v)=="table" and v.__ApexToken==VALUE_TOKEN then
				if #v.Rank>0 or #v.Layer>1 or (#v.Layer==1 and v.Layer[1]~=1) then return ApexNum.formatStandard(v,p,b) end
				if #v.Layer==0 then v = toFiniteNumberOrNil(v) or v end
			end
			if (type(v)=="table" and v.__ApexToken==VALUE_TOKEN and #v.Layer==1) or (type(v)=="number" and abs(v)>=EXP_LIMIT and abs(v)<HUGE) then
				local text = ApexNum.formatScientific(v,p,b)
				local mantissa,exponent = string.match(text,"^(.-e)(%-?%d+)$")
				if mantissa and exponent and #exponent<=17 then
					local grouped = mantissa..commaInteger(tonumber_(exponent) :: number)
					if #grouped<=sanitizeFormatBudget(b) then return grouped end
				end
				return text
			end
			if type(v) == "number" and p ~= nil and v ~= 0 and abs(v) < EXP_LIMIT then
				local body = R.nativeLabel(v,p,false)
				local rounded = tonumber_(body)
				if rounded and rounded ~= 0 and abs(rounded) <= MAX_SAFE_INTEGER then
					local text = if abs(rounded) < 1e-6 then body elseif rounded == floor(rounded) then commaInteger(rounded) else tostring_(rounded)
					local dot = sfind(text,".",1,true)
					if dot and abs(rounded) >= 1000 then text = commaInteger(tonumber_(ssub(text,1,dot-1)) :: number)..ssub(text,dot) end
					if not b or #text <= sanitizeFormatBudget(b) then return text end
					return classic(v,p,b,"exponent")
				end
			end
			local text = legacyComma(v,p)
			local rounded = if #text >= 4 then tonumber_(text) else nil
			if rounded and abs(rounded) >= 1000 and abs(rounded) <= MAX_SAFE_INTEGER and rounded == floor(rounded) then
				text = commaInteger(rounded)
			end
			local dot = sfind(text,".",1,true)
			if dot and dot >= 5 and not sfind(text,"e",1,true) then
				local integer = tonumber_(ssub(text,1,dot-1))
				if integer and abs(integer) >= 1000 and abs(integer) <= MAX_SAFE_INTEGER then text = commaInteger(integer)..ssub(text,dot) end
			end
			if b and #text > sanitizeFormatBudget(b) then return classic(v,p,b,"exponent") end
			return text
		end
		ApexNum.formatComma = cachedLayer(ApexNum.formatComma,"comma")
		function ApexNum.formatLimb(v: any,b: number?): string
			local width = sanitizeFormatBudget(b)
			if type(v) == "number" then v = fromNumber(v) end
			if type(v) == "table" and v.__ApexToken == VALUE_TOKEN and (#v.Rank >= 64 or #v.Layer >= 64 or #v.Count >= 64) then return depthLabel(v,width) end
			if type(v) == "table" and v.Length and R.isRow(v) then return R.rowFormat(v,width) end
			local text = legacyLimb(v,width)
			if #text <= width then return text end
			return classic(v,4,width,"standard")
		end

		local function fit(m: number, digits: number, room: number, limit: number, logSize: number?): (string?, boolean)
			if room < 1 then return nil,false end
			local whole = if m < 10 then 1 elseif m < 100 then 2 else 3
			if digits>0 then
				for sig=digits,1,-1 do
					local text = R.coefficient(m,sig,logSize)
					local n = tonumber_(text) :: number
					if n>=limit then return "1",true end
					if n>0 and #text<=room then return text,false end
				end
				return nil,false
			end
			for i = min(-digits,max(0,room-whole-1)),0,-1 do
				local scale = scales[i]
				local scaled = m*scale
				-- Converting stored log10 magnitudes back to decimal can shift a halfway value by a few ulps.
				local tolerance = scaled*FLOAT_EPSILON*2
				if logSize then tolerance += math.min(0.0001,math.abs(logSize)*scaled*FLOAT_EPSILON*LN10) end
				local rounded = floor(scaled + 0.5 + tolerance) / scale
				if rounded >= limit then return "1",true end
				if rounded == 0 then return nil,false end
				local text = tostring_(rounded)
				if #text <= room then return text,false end
			end
			return nil,false
		end

		local function precision(p: number?): number
			return if p==nil then -2 elseif p==0 then 0 else sanitizePlaces(p,3)
		end
		local function render(value: NestedInput | Expression | OperatorProgram, style: string, digits: number, budget: number): string
			local n, lg, negative = 0,0,false
			if type(value) == "number" then
				n = abs(value)
				negative = value < 0
			elseif type(value) == "table" and (value :: any).Length and R.isRow(value) then return R.rowFormat(value,budget)
			elseif isNestedHyperValue(value) then
				local nested = ApexNum.formatNested(value :: NestedHyper,0,if digits>0 then digits else 1-digits,budget)
				return if #nested <= budget then nested else "H..."
			else
				local x = coerce((value :: any) :: Input)
				negative = x.Sign < 0
				if (x.Mag == 1e10 and R.threshold == 3 and #x.Layer == 1) or #x.Rank > 0 or #x.Layer > 1 or (#x.Layer == 1 and (x.Layer[1] ~= 1 or x.Mag >= 1e12)) then
					local text = classic(x,if digits>0 then digits else 1-digits,budget,"standard")
					if #text <= budget then return text end
					return if negative then "-..." else "..."
				elseif #x.Layer == 1 then
					lg = if isReciprocalTrusted(x) then -x.Mag else x.Mag
				else
					n = if isReciprocalTrusted(x) then 1/x.Mag else x.Mag
				end
			end
			local prefix = if negative then "-" else ""
			local room = budget - #prefix
			if n ~= n then return "NaN" end
			if n == HUGE then return prefix .. "Inf" end
			if n > 0 then
				if n < 1000 and (style ~= "metric" or n >= 1) then
					local text, carry = fit(n,digits,room,1000)
					if text and not carry then return prefix .. text end
					if carry then n = 1000 end
				end
				lg = log10(n)
			elseif lg == 0 then return "0" end
			local group = floor(lg/3)
			if group ~= 0 then
				local unit = if style == "hud" then (if group >= 1 and group <= 10 then FIRST_SUFFIXES[group] else nil) else suffix(style,group)
				if unit then
					local scale = powers[group]
					local m = if n > 0 and scale then n/scale else 10 ^ (lg-3*group)
					local text, carry = fit(m,digits,room-#unit,1000,if n == 0 then lg else nil)
					if carry then
						group += 1
						lg = group*3
						unit = suffix(style,group)
					end
					if text and unit and #text + #unit <= room then return prefix .. text .. unit end
				end
			end
			local exponent = floor(lg)
			local ending = "e" .. tostring_(exponent)
			local text, carry = fit(10 ^ (lg-exponent),digits,room-#ending,10,lg)
			if carry then ending = "e" .. tostring_(exponent+1) end
			if text and #text+#ending <= room then return prefix .. text .. ending end
			if #ending <= room then return prefix .. "E" .. ssub(ending,2) end
			return narrow(prefix,exponent,budget)
		end

		local superscript={[0]="⁰","¹","²","³","⁴","⁵","⁶","⁷","⁸","⁹"}
		local function scientificParts(value: any,p: number?,budget: number): (string?,string?,string)
			local text=ApexNum.formatScientific(value,p,max(32,budget))
			local coefficient,exponent=string.match(text,"^([%-]?[%d%.]+)[eE]([%+%-]?%d+)$")
			return coefficient,exponent,text
		end
		local function unicodeFormat(value: any,p: number?,width: number?): string
			local budget=sanitizeFormatBudget(width or 32)
			local coefficient,exponent,text=scientificParts(value,p,budget)
			if coefficient and exponent then
				local out=table.create(#exponent)
				for i=1,#exponent do
					local digit=sbyte(exponent,i)
					out[i]=if digit==45 then "⁻" elseif digit==43 then "⁺" else superscript[digit-48]
				end
				local result=coefficient.." × 10"..table.concat(out)
				if #result<=budget then return result end
			end
			return if #text<=budget then text else ApexNum.formatScientific(value,p,budget)
		end
		local function compactExponentFormat(value: any,p: number?,width: number?): string
			local budget=sanitizeFormatBudget(width or 16)
			local coefficient,exponent,text=scientificParts(value,p,budget)
			local e=if exponent then tonumber_(exponent) else nil
			if coefficient and e and abs(e)>=1000 and abs(e)<=MAX_SAFE_INTEGER then
				local group=floor(log10(abs(e))/3)
				local unit=FIRST_SUFFIXES[group]
				if unit then
					local mantissa=abs(e)/10^(3*group)
					local digits=sanitizePlaces(p,4)
					local term=R.coefficient(mantissa,digits)
					if (tonumber_(term) or 0)>=1000 then group+=1;unit=FIRST_SUFFIXES[group];term="1" end
					if unit then
						local result=coefficient.."e"..(if e<0 then "-" else "")..term..unit
						if #result<=budget then return result end
					end
				end
			end
			return if #text<=budget then text else ApexNum.formatScientific(value,p,budget)
		end
		local styles = {"beaf","depth","standard","compact","suffix","scientific","engineering","exponent","comma","layer","hyper","limb","raw","exact","hud","extended","hybrid","alphabetic","metric","words","unicode","compactExponent"}
		local modern = {hud=true,extended=true,hybrid=true,alphabetic=true,metric=true,words=true}
		local renderers = {
			standard=ApexNum.formatStandard, compact=ApexNum.formatStandard, suffix=ApexNum.formatSuffix,
			scientific=ApexNum.formatScientific, engineering=ApexNum.formatEngineering, exponent=ApexNum.formatExponent,
			comma=ApexNum.formatComma, layer=ApexNum.formatLayer, hyper=ApexNum.formatHyper, unicode=unicodeFormat, compactExponent=compactExponentFormat,
			beaf=function(v,p,b) return R.beafFormat(v,b,p) end, raw=ApexNum.toString, exact=ApexNum.toString,
			depth=function(v,p,b) return ApexNum.formatDepth(v,b) end,
			limb=function(v,p,b) return ApexNum.formatLimb(v,b) end,
		}
		local function resolve(style: any): string
			if type(style) ~= "string" then return ApexNum.DEFAULT_FORMAT end
			if renderers[style] or modern[style] then return style end
			local lower=slower(style)
			return if lower=="compactexponent" then "compactExponent" else lower
		end
		local function budgetFor(style: string, maxChars: number?): number
			if style == "words" and maxChars == nil then return 24 end
			return sanitizeFormatBudget(maxChars)
		end
		function ApexNum.formatHUD(value: NestedInput, places: number?, maxChars: number?): string
			if type(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then
				local x = value :: Value
				if #x.Rank >= 64 or #x.Layer >= 64 or #x.Count >= 64 then return depthLabel(x,sanitizeFormatBudget(maxChars)) end
			end
			return render(value,"hud",precision(places),sanitizeFormatBudget(maxChars))
		end
		function ApexNum.format(value: any, places: number?, style: FormatStyle?, maxChars: number?): string
			local effective=if style==nil then ApexNum.DEFAULT_FORMAT elseif style=="standard" then "standard" else resolve(style)
			if type(value)=="table" and value.Terms and not value.__ApexToken then
				local adaptive=(ApexNum :: any).Adaptive
				if adaptive and adaptive.Operators and adaptive.Operators.isProgram(value) then
					if effective=="raw" or effective=="exact" then return adaptive.Operators.encode(value) or "invalid" end
					return adaptive.Operators.format(value,maxChars)
				end
			end
			if type(value) == "string" and sbyte(value,1) == 65 and (ssub(value,1,4) == "AX1;" or ssub(value,1,4) == "AX2;" or ssub(value,1,4) == "AX3;") then value = ApexNum.fromString(value) end
			if type(value) == "table" and not value.__ApexToken and value.Op and (ApexNum :: any).Adaptive.isExpression(value) then return if effective == "raw" or effective == "exact" then ApexNum.toString(value) else (ApexNum :: any).Adaptive.format(value,maxChars) end
			if type(value)=="string" and (sbyte(value,1)==123 or sbyte(value,1)==66 or (sbyte(value,1) or 99)<=32) then
				local input = trim(value)
				if sbyte(input,1)==123 and (effective=="beaf" or effective=="raw" or effective=="exact") then
					value = ApexNum.BEAF.parse(input) or makeNaN()
				elseif sbyte(input,1)==123 or sbyte(input,1)==66 then value = R.readExpression(input) end
			end
			if effective == "standard" then
				if style == nil and type(value) == "string" and (sfind(value,"e",1,true) or sfind(value,"E",1,true)) then
					local n = tonumber_(value)
					if n and abs(n) >= 1e-15 and abs(n) < EXP_LIMIT then return ApexNum.formatScientific(n,places,maxChars) end
				end
				return ApexNum.formatStandard(value,places,maxChars)
			end
			if type(value) == "table" and value.Length and R.isRow(value) and effective ~= "raw" and effective ~= "exact" then return R.rowFormat(value,maxChars) end
			local key = effective
			if modern[key] then return render(value,key,precision(places),budgetFor(key,maxChars)) end
			local f = renderers[key] or ApexNum.formatStandard
			return f(value,places,maxChars)
		end
		local function decorate(text: string,options: FormatOptions,style: string): string
			if style=="raw" or style=="exact" or style=="beaf" or style=="depth" or style=="limb" then return text end
			if not string.match(text,"^[%+%-]?%d") then return text end
			local budget=budgetFor(style,options.MaxChars)
			local result=text
			if options.Locale=="de-DE" then
				result=string.gsub(result,"[.,]",function(c) return if c=="." then "," else "." end)
			elseif options.Locale=="fr-FR" then
				result=string.gsub(result,"[.,]",function(c) return if c=="." then "," else " " end)
			end
			if #result>budget then result=text end
			if options.ShowPlus and string.match(result,"^%d") and tonumber_(result)~=0 and #result<budget then result="+"..result end
			return result
		end
		function ApexNum.formatWith(value: NestedInput | Expression | OperatorProgram, options: FormatOptions?): string
			if type(options) ~= "table" then return ApexNum.format(value) end
			local style=resolve(options.Style or options.Notation)
			local opt=options
			if options.Style and options.Style~=style then opt=table.clone(options);opt.Style=style
			elseif not options.Style and options.Notation and options.Notation~=style then opt=table.clone(options);opt.Notation=style
			elseif not options.Style and not options.Notation and style~="standard" then opt=table.clone(options);opt.Style=style end
			local text: string?=nil
			if opt.SignificantDigits or opt.Rounding or opt.TrailingZeros or opt.Lowercase then text=R.decimalLabel(value,opt) end
			local result=text or ApexNum.format(value,opt.SignificantDigits or opt.Places or opt.Precision,(opt.Style or opt.Notation) :: any,opt.MaxChars)
			if opt.Locale or opt.ShowPlus then return decorate(result,opt,style) end
			return result
		end
		function ApexNum.compileFormatter(options: FormatOptions?): (NestedInput | Expression | OperatorProgram) -> string
			local opt: any = if type(options) == "table" then options else {}
			if opt.SignificantDigits or opt.Rounding or opt.TrailingZeros or opt.Lowercase or opt.Locale or opt.ShowPlus then
				local settings = table.clone(opt)
				return function(v: NestedInput | Expression | OperatorProgram): string return ApexNum.formatWith(v,settings) end
			end
			local style = resolve(opt.Style or opt.Notation)
			local automatic = style == "standard" and opt.Style == nil and opt.Notation == nil
			local places, width = opt.Places or opt.Precision,opt.MaxChars
			local f = renderers[style] or ApexNum.formatStandard
			local digits = precision(places)
			local budget = budgetFor(style,width)
			local custom = modern[style]
			if style=="raw" or style=="exact" then return function(v: NestedInput | Expression | OperatorProgram): string return ApexNum.format(v,places,style :: any,width) end end
			local lastNumber, lastText = nil :: number?, ""
			local lastKind = ""
			local layerRowLimit = policy.limit
			local layerMag,layerFlags,layerSign,layerText,layerLimit = -1,0,0,"",0
			local step = scales[-digits]
			local lastRounded,lastGroup = -1,-1
			local cachedUnit = ""
			local lastBudget, epoch = ApexNum.DEFAULT_MAX_FORMAT_CHARS, limbCache.epoch
			return function(value: NestedInput | Expression | OperatorProgram): string
				-- Store only an immutable number and the final label. Never retain a player's table.
				if epoch ~= limbCache.epoch or lastBudget ~= ApexNum.DEFAULT_MAX_FORMAT_CHARS then
					lastBudget,epoch = ApexNum.DEFAULT_MAX_FORMAT_CHARS,limbCache.epoch
					budget = budgetFor(style,width)
					lastNumber,lastGroup,lastRounded,lastText,cachedUnit = nil,-1,-1,"",""
					layerMag = -1
				end
				if type(value)=="table" and (((value :: any).Op and (ApexNum :: any).Adaptive.isExpression(value)) or ((value :: any).Terms and (ApexNum :: any).Adaptive.Operators.isProgram(value))) then
					return ApexNum.format(value,places,style :: any,width)
				end
				if type(value)=="string" and (automatic or sbyte(value,1)==123 or (sbyte(value,1) or 99)<=32 or ssub(value,1,4)=="AX1;" or ssub(value,1,4)=="AX2;" or ssub(value,1,4)=="AX3;") then
					return ApexNum.format(value,places,if automatic then nil else style :: any,width)
				end
				local key = nil
				if type(value) == "number" then key = value
				elseif type(value) == "table" and (value :: any).Length and R.isRow(value) then return R.rowFormat(value,budget)
				elseif isApexValue(value) then
					local x = value :: Value
					if x.Layer == COORD_1 and x.Rank == EMPTY_COORD then
						if layerMag == x.Mag and layerFlags == x.Flags and layerSign == x.Sign and layerLimit == ApexNum.EXTENDED_MAX_GROUP and layerRowLimit == policy.limit then return layerText end
						layerRowLimit = policy.limit
						layerText = if custom then render(x,style,digits,budget) else f(x,places,width)
						layerMag,layerFlags,layerSign,layerLimit = x.Mag,x.Flags,x.Sign,ApexNum.EXTENDED_MAX_GROUP
						return layerText
					end
					if x.Flags == 0 and #x.Layer == 0 and #x.Rank == 0 and x.Mag < EXP_LIMIT then key = x.Mag*x.Sign end
				end
				if key ~= nil and key == lastNumber and lastKind == type(value) then return lastText end
				if custom and digits<=0 and key and key >= 1000 and key < 1e15 then
					local group = if key < 1e6 then 1 elseif key < 1e9 then 2 elseif key < 1e12 then 3 else 4
					local unit = if group == lastGroup then cachedUnit else suffix(style,group)
					if unit then
						local m = key / powers[group]
						local room = budget - #unit
						local whole = if m < 10 then 1 elseif m < 100 then 2 else 3
						local scale = if room >= whole-digits+1 then step else scales[max(0,room-whole-1)]
						local scaled = m*scale
						local rounded = floor(scaled+0.5+scaled*FLOAT_EPSILON*2)/scale
						if rounded < 1000 and room >= (if rounded < 10 then 1 elseif rounded < 100 then 2 else 3) then
							if group ~= lastGroup or rounded ~= lastRounded then
								lastText = tostring_(rounded) .. unit
								lastRounded,lastGroup,cachedUnit = rounded,group,unit
							end
							lastNumber,lastKind = key,type(value)
							return lastText
						end
					end
				end
				local text = if custom then render(value,style,digits,budget) else f(value,places,width)
				if key ~= nil then
					lastNumber,lastText,lastKind = key,text,type(value)
					lastGroup,lastRounded = -1,-1
					lastBudget = ApexNum.DEFAULT_MAX_FORMAT_CHARS
				end
				return text
			end
		end
		function ApexNum.setDefaultFormat(style: FormatStyle): boolean
			if type(style) ~= "string" then return false end
			local key = resolve(style)
			if not modern[key] and not renderers[key] then return false end
			ApexNum.DEFAULT_FORMAT = key
			return true
		end
		function ApexNum.listFormats(): {string} return table.clone(styles) end
	end

end

-- Fast
do
	local EMPTY_COORD = slot_EMPTY_COORD
	local EXP_LIMIT = slot_EXP_LIMIT
	local MIN_NORMAL = slot_MIN_NORMAL
	local RANK2_VALUE = slot_RANK2_VALUE
	local RANK3_VALUE = slot_RANK3_VALUE
	local addTrusted = slot_addTrusted
	local boxResult = slot_boxResult
	local cmpTrusted = slot_cmpTrusted
	local coordFromNumber = slot_coordFromNumber
	local _fromNumber = slot_fromNumber
	local _isNan = slot_isNan
	local _isReciprocalTrusted = slot_isReciprocalTrusted
	local __k_RANK4_VALUE = slot_k_RANK4_VALUE
	local __k_VALUE_LN10 = slot_k_VALUE_LN10
	local __k_continuousArrowTrusted = slot_k_continuousArrowTrusted
	local __k_divTrusted = slot_k_divTrusted
	local __k_exactProduct = slot_k_exactProduct
	local __k_integerArrowTrusted = slot_k_integerArrowTrusted
	local __k_pow10TrustedValue = slot_k_pow10TrustedValue
	local __k_powTrusted = slot_k_powTrusted
	local __k_roundedBox = slot_k_roundedBox
	local _log10AbsTrusted = slot_log10AbsTrusted
	local _makeInfinity = slot_makeInfinity
	local _makeNaN = slot_makeNaN
	local makeRawTrusted = slot_makeRawTrusted
	local mulTrusted = slot_mulTrusted
	local powNativeExponentTrusted = slot_powNativeExponentTrusted
	local _withApproxFrom1 = slot_withApproxFrom1
	local RANK4_VALUE = __k_RANK4_VALUE
	local _VALUE_LN10 = __k_VALUE_LN10
	local continuousArrowTrusted = __k_continuousArrowTrusted
	local divTrusted = __k_divTrusted
	local integerArrowTrusted = __k_integerArrowTrusted
	local pow10TrustedValue = __k_pow10TrustedValue
	local powTrusted = __k_powTrusted
	local roundedBox = __k_roundedBox
	local exactProduct = __k_exactProduct
	-- Trusted zero-dispatch surface for hot loops. These functions intentionally do
	-- not coerce or validate Value operands. Use the normal API at trust boundaries.
	ApexNum.Fast = {
		TRUSTED_VALUES_ONLY = true,
		add = function(a: Value,b: Value): Value
			if a.Flags == 0 and b.Flags == 0 and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD then
				local z = (a.Mag*a.Sign)+(b.Mag*b.Sign)
				if abs(z) < HUGE then
					local x,y = a.Mag*a.Sign,b.Mag*b.Sign
					local t = z-x
					if (x-(z-t))+(y-t) ~= 0 then return roundedBox(z) end
					return boxResult(z)
				end
			end
			return addTrusted(a,b,false)
		end,
		sub = function(a: Value,b: Value): Value
			if a.Flags == 0 and b.Flags == 0 and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD then
				local z = (a.Mag*a.Sign)-(b.Mag*b.Sign)
				if abs(z) < HUGE then
					local x,y = a.Mag*a.Sign,-b.Mag*b.Sign
					local t = z-x
					if (x-(z-t))+(y-t) ~= 0 then return roundedBox(z) end
					return boxResult(z)
				end
			end
			return addTrusted(a,b,true)
		end,
		mul = function(a: Value,b: Value): Value
			if a.Flags == 0 and b.Flags == 0 and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD then
				local z = (a.Mag*a.Sign)*(b.Mag*b.Sign)
				if abs(z) < HUGE and abs(z) >= MIN_NORMAL then return if exactProduct(a.Mag,b.Mag) then boxResult(z) else roundedBox(z) end
			end
			return mulTrusted(a,b)
		end,
		div = function(a: Value,b: Value): Value
			if a.Flags == 0 and b.Flags == 0 and a.Layer == EMPTY_COORD and b.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD and b.Rank == EMPTY_COORD and b.Sign ~= 0 then
				local z = (a.Mag*a.Sign)/(b.Mag*b.Sign)
				if abs(z) < HUGE and abs(z) >= MIN_NORMAL then return if abs(z)*b.Mag==a.Mag and exactProduct(z,b.Mag) then boxResult(z) else roundedBox(z) end
			end
			return divTrusted(a,b)
		end,
		addNumber = ApexNum.add, subNumber = ApexNum.sub, mulNumber = function(a: Value,n: number): Value
			if a.Flags == 0 and a.Layer == EMPTY_COORD and a.Rank == EMPTY_COORD then
				local z = a.Sign*a.Mag*n
				if abs(z) >= MIN_NORMAL and abs(z) < HUGE then return if exactProduct(a.Mag,n) then boxResult(z) else roundedBox(z) end
			end
			return ApexNum.mul(a,n)
		end, divNumber = ApexNum.div,

		pow = function(a: Value, b: Value): Value return powTrusted(a, b) end,
		powNumber = function(a: Value, exponent: number): Value return powNativeExponentTrusted(a, exponent) end,
		pow10 = function(a: Value): Value return pow10TrustedValue(a) end,
		log10 = function(a: Value): Value return ApexNum.log10(a) end,
		ln = function(a: Value): Value return ApexNum.ln(a) end,

		cmp = cmpTrusted,
		eq = function(x: Value,y: Value): boolean return cmpTrusted(x,y) == 0 end,
		lt = function(x: Value,y: Value): boolean return cmpTrusted(x,y) < 0 end,
		gt = function(x: Value,y: Value): boolean return cmpTrusted(x,y) > 0 end,

		format = function(a: Value, places: number?, maxChars: number?): string return ApexNum.formatStandard(a,places,maxChars) end,
		formatDefault = function(a: Value): string return ApexNum.formatStandard(a) end,
		tetr = function(base: Value, height: Value): Value
			if base.Flags == 0 and height.Flags == 0 and base.Layer == EMPTY_COORD and height.Layer == EMPTY_COORD and base.Rank == EMPTY_COORD and height.Rank == EMPTY_COORD and base.Sign > 0 and height.Sign > 0 and base.Mag > 1 and base.Mag < EXP_LIMIT and height.Mag >= 2 and height.Mag < EXP_LIMIT and height.Mag == floor(height.Mag) then
				if base.Mag == 10 then return makeRawTrusted(1,0,1e10,coordFromNumber(height.Mag-2)) end
				if base.Mag <= 1.4446678610097661 then return ApexNum.tetr(base.Mag,height.Mag) end
				return integerArrowTrusted(base,RANK2_VALUE,height)
			end
			return continuousArrowTrusted(base, RANK2_VALUE, height, 0)
		end,
		pent = function(base: Value, height: Value): Value
			if base.Flags == 0 and height.Flags == 0 and base.Layer == EMPTY_COORD and height.Layer == EMPTY_COORD and base.Rank == EMPTY_COORD and height.Rank == EMPTY_COORD and base.Sign > 0 and height.Sign > 0 and base.Mag > 1 and base.Mag < EXP_LIMIT and height.Mag >= 2 and height.Mag < EXP_LIMIT and height.Mag == floor(height.Mag) then
				return ApexNum.pent(base.Mag,height.Mag)
			end
			return continuousArrowTrusted(base, RANK3_VALUE, height, 0)
		end,
		hex = function(base: Value, height: Value): Value
			if base.Flags == 0 and height.Flags == 0 and base.Layer == EMPTY_COORD and height.Layer == EMPTY_COORD and base.Rank == EMPTY_COORD and height.Rank == EMPTY_COORD and base.Sign > 0 and height.Sign > 0 and base.Mag > 1 and base.Mag < EXP_LIMIT and height.Mag >= 2 and height.Mag < EXP_LIMIT and height.Mag == floor(height.Mag) then
				return ApexNum.hex(base.Mag,height.Mag)
			end
			return continuousArrowTrusted(base, RANK4_VALUE, height, 0)
		end,
	}

end

-- Diagnostics
do
	local R = slot_R
	local VALUE_TOKEN = slot_VALUE_TOKEN
	local coerce = slot_coerce
	local hasHyperTrusted = slot_hasHyperTrusted
	local isApproximateTrusted = slot_isApproximateTrusted
	local isNestedHyperValue = slot_isNestedHyperValue
	local isReciprocalTrusted = slot_isReciprocalTrusted
	local __k_coordToText = slot_k_coordToText
	local __k_estimatedValueBytes = slot_k_estimatedValueBytes
	local __k_formatNestedExpression = slot_k_formatNestedExpression
	local coordToText = __k_coordToText
	local estimatedValueBytes = __k_estimatedValueBytes
	local formatNestedExpression = __k_formatNestedExpression
	function ApexNum.inspect(value: any): {[string]: any}
		if type(value) == "table" and value.Terms and ApexNum.Adaptive.Operators.isProgram(value) then
			local O = ApexNum.Adaptive.Operators
			local stats = O.stats(value)
			local wire,reason = O.encode(value)
			return {Version=ApexNum.VERSION,Kind="operators",Symbolic=true,PhysicalTerms=stats.PhysicalTerms,Depth=stats.MaxExpressionDepth,Bytes=if wire then #wire else nil,Reason=reason,Text=O.format(value,80)}
		end
		if type(value) == "table" and not (value :: any).__ApexToken and (value :: any).Op and (ApexNum :: any).Adaptive.isExpression(value) then
			local wire,reason = (ApexNum :: any).Adaptive.encode(value)
			return {Version=ApexNum.VERSION,Kind=(value :: any).Op,Depth=(value :: any).Depth,Symbolic=(value :: any).Op ~= "int",Bytes=if wire then #wire else nil,Reason=reason,Text=(ApexNum :: any).Adaptive.format(value)}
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

end

-- Leaderboard
do
	local COORD_1 = slot_COORD_1
	local EMPTY_COORD = slot_EMPTY_COORD
	local EXP_LIMIT = slot_EXP_LIMIT
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local R = slot_R
	local VALUE_TOKEN = slot_VALUE_TOKEN
	local cloneValue = slot_cloneValue
	local cmpTrusted = slot_cmpTrusted
	local coerce = slot_coerce
	local fromNumber = slot_fromNumber
	local isApexValue = slot_isApexValue
	local isInf = slot_isInf
	local isNan = slot_isNan
	local isReciprocalTrusted = slot_isReciprocalTrusted
	local __k_coordDirect = slot_k_coordDirect
	local makeNaN = slot_makeNaN
	local makeRawTrusted = slot_makeRawTrusted
	local policy = slot_policy
	local textCache = slot_textCache
	local trim = slot_trim
	-- OrderedDataStore leaderboard ---------------------------------------------------
	--
	-- v3 uses ONLY Luau-safe integers. This deliberately gives up the cosmetic
	-- desire to approach int64 max and removes the old 1024-quantum system.
	-- Every score is exactly representable by an IEEE-754 double.
	--
	-- The score is monotonic/non-inverting, but many-to-one at enormous scales.
	-- Exact recovery comes from the bound payload.

	ApexNum.LB_SCORE_LIMIT = MAX_SAFE_INTEGER
	ApexNum.LB_DATASTORE_VALUE_LIMIT = 4194304
	ApexNum.LB_DEFAULT_CHUNK_BYTES = 4000000
	ApexNum.LB_PAYLOAD_PREFIX = "AL3|"
	ApexNum.LB_PAYLOAD_EXACT = true
	ApexNum.LB_SCORE_LOSSY = true

	local LB_SCORE_LIMIT = MAX_SAFE_INTEGER
	local LB_HALF = floor(LB_SCORE_LIMIT / 2)

	local unitClamp: (x: number) -> number

	unitClamp = function(x: number): number
		if isNan(x) or x <= 0 then return 0 end
		if x >= 1 then return 1 end
		return x
	end

	-- Monotonic scalar squash. It intentionally saturates/collides instead of ever
	-- wrapping. This function only receives non-negative hierarchy scalars.
	local function scalarOrderUnit(x: number,legacy: boolean?): number
		if isNan(x) or x <= 0 then return 0 end
		if x == HUGE then return 1 end
		if x <= 1 then return x * 0.000001 end
		local lx = log10(x)
		return if legacy then unitClamp(lx/(1+lx)) else max(0.000001,unitClamp(lx/(1+lx)))
	end

	-- Monotonic recursive-coordinate projection. Length dominates all shorter
	-- coordinates; the highest recursive limb breaks ties. Lower limbs deliberately
	-- collide. Ignoring them is what guarantees a coarse score can never invert two
	-- coordinates merely because a higher-order component quantized to the same bin.
	local function coordOrderUnit(c: Coord, legacy: boolean?): number
		local len = #c
		if len == 0 then return 0 end
		if not legacy and len >= 2 then
			-- Separate 2..1,000,001 by depth and dominant limb. Logarithmic bands above.
			if len <= 1000001 then
				local top = c[len]
				return 0.75 + (len-2 + top/(1+top))*0.000000125
			end
			return min(0.999999999999,0.875 + 0.124999999999 * log10(len/1000001)/log10(R.cap/1000001))
		end
		if len >= 53 then return 1 end -- f64 cannot meaningfully separate 2^-53 bands
		local start = 1 - 2 ^ (-len)
		local width = 2 ^ (-(len + 1))
		return unitClamp(start + width * scalarOrderUnit(c[len],legacy))
	end

	-- Height projection preserves direct Count+Phase ordering exactly within a
	-- dedicated band. Recursive counts intentionally ignore Phase once resolution
	-- is exhausted; collision is safe, inversion is not.
	local function hyperHeightOrderUnit(count: Coord, phase: number, legacy: boolean?): number
		local len = #count
		if len == 0 then
			return unitClamp(phase * 0.00001)
		end
		if len == 1 and count[1] <= 65536 then
			return unitClamp(0.00001 + 0.89999 * ((count[1] + phase) / 65537))
		end
		return unitClamp(0.90 + 0.10 * coordOrderUnit(count,legacy))
	end

	-- Positive non-reciprocal core ordering. Segments exactly follow coreCmp():
	-- direct < layered < hyper. Within a segment, only lower-order data is used when
	-- the higher-order discriminator is represented in a disjoint exact slot.
	local function coreOrderUnit(x: Value, legacy: boolean?, oldScale: boolean?): number
		local rank = x.Rank
		local layer = x.Layer

		if #rank > 0 then
			-- Hyper: 0.72 .. 1.00
			if #rank == 1 then
				local r = rank[1]
				if r == floor(r) and r >= 1 and r <= 1024 then
					local slotWidth = 0.20 / 1024
					local slot = (r - 1) * slotWidth
					return unitClamp(0.72 + slot + slotWidth * hyperHeightOrderUnit(x.Count, x.Phase,legacy))
				end
				return unitClamp(0.92 + 0.04 * scalarOrderUnit(r,legacy))
			end
			return unitClamp(0.96 + 0.04 * coordOrderUnit(rank,legacy))
		end

		if #layer > 0 then
			-- Layered: 0.24 .. 0.72
			if #layer == 1 then
				local l,mag = layer[1],x.Mag
				-- Use the same score band for equivalent adjacent powers.
				if not legacy and not oldScale and mag >= EXP_LIMIT and l < MAX_SAFE_INTEGER then
					l,mag = l+1,log10(mag)
				end
				if l == floor(l) and l >= 1 and l <= 65536 then
					local slotWidth = 0.40 / 65536
					local slot = (l - 1) * slotWidth
					return unitClamp(0.24 + slot + slotWidth * scalarOrderUnit(mag,legacy))
				end
				return unitClamp(0.64 + 0.04 * scalarOrderUnit(l,legacy))
			end
			return unitClamp(0.68 + 0.04 * coordOrderUnit(layer,legacy))
		end

		-- Direct: 0 .. 0.24. Mag is canonical >=1 for non-reciprocal values.
		return unitClamp(0.24 * scalarOrderUnit(x.Mag,legacy))
	end

	local function leaderboardScoreTrusted(x: Value, legacy: boolean?, oldScale: boolean?): number
		if isNan(x.Mag) or x.Sign == 0 then return 0 end

		-- Keep infinities at the terminal safe-integer buckets regardless of the
		-- ordinary direct/layer/hyper band layout.
		if x.Mag == HUGE then
			return if x.Sign < 0 then -LB_SCORE_LIMIT else LB_SCORE_LIMIT
		end

		local core = coreOrderUnit(x,legacy,oldScale)
		local bucket: number

		if isReciprocalTrusted(x) then
			-- Reciprocal order reverses the underlying core: a bigger denominator is
			-- a smaller positive value. All reciprocals remain below every >=1 value.
			bucket = 1 + floor((1 - core) * max(0, LB_HALF - 2))
			bucket = clamp(bucket, 1, LB_HALF - 1)
		else
			bucket = LB_HALF + 1 + floor(core * max(0, LB_SCORE_LIMIT - LB_HALF - 1))
			bucket = clamp(bucket, LB_HALF + 1, if legacy then LB_SCORE_LIMIT else LB_SCORE_LIMIT-1)
		end

		return if x.Sign < 0 then -bucket else bucket
	end

	-- Earlier AL3 and AL4 packets retain the original checksum and score.
	local function scoreMatches(x: Value,score: number,legacy: boolean?): boolean
		if leaderboardScoreTrusted(x,legacy) == score then return true end
		return not legacy and x.Mag >= EXP_LIMIT and #x.Layer == 1 and #x.Rank == 0
			and leaderboardScoreTrusted(x,false,true) == score
	end

	-- Two exact 32-bit rolling hashes. Multipliers stay below the f64 safe-integer
	-- ceiling after each 32-bit reduction, so bit32 truncation is deterministic.
	local function hashWords(score: string, exact: string, legacy: boolean?): (number,number)
		local a: number = if legacy then 5381 else 177624
		local b: number = if legacy then 0 else 51
		for i=1,#score do
			local v = sbyte(score,i)
			a = band(a*33+v,0xffffffff)
			b = band(b*65599+v,0xffffffff)
		end
		a = band(a*33+124,0xffffffff)
			b = band(b*65599+124,0xffffffff)
		for i=1,#exact do
			local v = sbyte(exact,i)
			a = band(a*33+v,0xffffffff)
			b = band(b*65599+v,0xffffffff)
		end
		return a,b
	end
	local function hashPair(score: string, exact: string, legacy: boolean?): string
		local a,b = hashWords(score,exact,legacy)
		return sformat("%08x%08x",a,b)
	end
	R.recordHash = hashPair

	local function scoreText(score: number): string
		return if score == 0 then "0" else tostring(score)
	end

	-- AL4 stores a Binary v2 record as little-endian six-bit groups. All characters are JSON safe.
	local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
	local lbReverse = table.create(256,-1)
	for i=1,64 do lbReverse[sbyte(alphabet,i)+1] = i-1 end
	local function printable(b: buffer): string
		local bits = buffer.len(b)*8
		local out = buffer.create(ceil(bits/6))
		local j = 0
		for i=0,bits-6,6 do
			buffer.writeu8(out,j,(sbyte(alphabet,1+buffer.readbits(b,i,6))))
			j += 1
		end
		if bits%6 ~= 0 then buffer.writeu8(out,j,(sbyte(alphabet,1+buffer.readbits(b,j*6,bits%6)))) end
		return buffer.tostring(out)
	end

	local function unprint(payload: string): buffer?
		local n = #payload-14
		if n < 2 or n%4 == 1 then return nil end
		local b = buffer.create(floor(n*6/8))
		local remaining = buffer.len(b)*8
		for i=15,#payload do
			local v = lbReverse[sbyte(payload,i)+1]
			local bits = min(6,remaining)
			if v < 0 or (bits < 6 and v >= 2^bits) then return nil end
			buffer.writebits(b,6*(i-15),bits,v)
			remaining -= bits
		end
		return b
	end

	local function compactHash(score: number, body: string): string
		local a,b = hashWords(scoreText(score),body,false)
		local digit: (v: number) -> number
		digit = function(v: number): number
			return (sbyte(alphabet,1+band(v,63)))
		end
		local shift = bit32.rshift
		return string.char(digit(a),digit(shift(a,6)),digit(shift(a,12)),digit(shift(a,18)),digit(shift(a,24)),
			digit(shift(a,30)+band(b,15)*4),digit(shift(b,4)),digit(shift(b,10)),digit(shift(b,16)),digit(shift(b,22)),digit(shift(b,28)))

	end

	-- Limit admission during streams of unique records. Bulk reset avoids rehashing on every eviction.
	local function remember(index: any, key: any, x: Value, score: number, payload: string): any
		if index and index.pause > 0 then
			index.pause -= 1
			return index
		end
		if #payload > 256 then return index end
		if (#x.Layer > 128 and not R.data[x.Layer]) or (#x.Rank > 128 and not R.data[x.Rank]) or (#x.Count > 128 and not R.data[x.Count]) then return index end
		if not index then index = {map=setmetatable({}, {__mode="k"}),count=0,pause=0} end
		if index.count >= 128 then
			table.clear(index.map)
			index.count = 0
			index.pause = 1023
			return index
		end
		index.count += 1
		index.map[key] = {x=cloneValue(x),score=score,payload=payload,limit=policy.limit}
		return index
	end

	local function matches(item: any,x: Value): boolean
		local y = item.x
		return item.limit == policy.limit and y.Sign == x.Sign and y.Mag == x.Mag and y.Flags == x.Flags and y.Phase == x.Phase
			and y.Layer == x.Layer and y.Rank == x.Rank and y.Count == x.Count
	end

	-- AL5 reconstructs rows through the parser. The wire checksum
	-- detects accidental damage. It is not an authorization mechanism.
	local function rowInput(value: any): boolean
		return if type(value)=="string" then sbyte(value,1)==123 or string.find(value,"^%s+{")~=nil else type(value)=="table" and rawget(value,"Length")~=nil and R.isRow(value)
	end
	-- Direct integers use exactly the same band and checksum as boxed
	-- values. The bounded range has canonical decimal spelling.
	local function integerScore(n: number): number
		if n==0 then return 0 end
		local core = 0.24*scalarOrderUnit(abs(n),false)
		local key = LB_HALF+1+floor(core*(LB_SCORE_LIMIT-LB_HALF-1))
		return if n<0 then -key else key
	end
	local function rowScore(row: Row): number?
		local digits = ApexNum.BEAF.evaluateExact(row)
		if not digits then
			local rank,height = R.towerKey(row)
			if rank=="upper" then return LB_SCORE_LIMIT-1 end
			if not rank or not height then return nil end
			local r = if #rank>16 then MAX_SAFE_INTEGER else min(MAX_SAFE_INTEGER,tonumber(rank) :: number)
			local h = if sbyte(height,1)==126 or #height>16 then MAX_SAFE_INTEGER else min(MAX_SAFE_INTEGER,tonumber(height) :: number)
			-- The full coordinates remain in the payload for tie comparisons.
			local direct = __k_coordDirect
			if r==1 then return leaderboardScoreTrusted(makeRawTrusted(1,0,h,COORD_1)) end
			if r==2 then return leaderboardScoreTrusted(makeRawTrusted(1,0,1e10,direct(h-2))) end
			return leaderboardScoreTrusted(makeRawTrusted(1,0,10,EMPTY_COORD,direct(r),direct(h-1)))
		end
		if #digits<=15 then return integerScore(tonumber(digits) :: number) end
		local x = ApexNum.fromString(digits)
		if not ApexNum.isFinite(x) or x.Sign ~= 1 then return nil end
		return leaderboardScoreTrusted(x)
	end
	function ApexNum.lbencodeRow(value: any,revision: number?): (number?,string,string?)
		local rev = if revision==nil then 1 else revision
		assert(ApexNum.lbvalidateScore(rev) and rev>=1,"invalid revision")
		local row = if type(value)=="string" then ApexNum.BEAF.parse(trim(value)) else value
		assert(R.isRow(row),"invalid BEAF row")
		if R.wireRow==row and R.wireRevision==rev then
			return R.wireKey,R.wirePayload,if R.wireKey then nil else "unranked"
		end
		local body = R.rowText(row)
		local score = rowScore(row)
		local header = tostring(rev).."|"..(if score then scoreText(score) else "U")
		assert(#body+#header+22<=1048576,"AL5 byte budget")
		local payload = "AL5|"..header.."|"..hashPair(header,body).."|"..body
		if #payload<=512 then R.wireRow,R.wirePayload,R.wireKey,R.wireRevision = row,payload,score,rev end
		return score,payload,if score then nil else "unranked"
	end
	function ApexNum.lbdecodeRow(score: number?,payload: string,expected: number?): (Row?,string?,number?)
		if score~=nil and not ApexNum.lbvalidateScore(score) then return nil,"invalid-score",nil end
		if type(payload)~="string" or #payload>1048576 then return nil,"invalid-size",nil end
		local rev,key,check,pos = string.match(ssub(payload,1,60),"^AL5|([1-9]%d*)|([%dU]+)|(%x+)|()")
		local n = tonumber(rev)
		if not n or not key or not check or not pos or #check~=16 or not ApexNum.lbvalidateScore(n) or tostring(n)~=rev then return nil,"invalid-header",nil end
		if expected~=nil and expected~=n then return nil,"revision-mismatch",nil end
		if key~=(if score then scoreText(score) else "U") then return nil,"score-payload-mismatch",nil end
		local text = ssub(payload,pos)
		if hashPair(tostring(n).."|"..key,text)~=check then return nil,"checksum-mismatch",nil end
		local row = R.graphRow(text)
		if not row or R.rowText(row)~=text then return nil,"invalid-row",nil end
		-- A legacy U record is a valid unranked snapshot even when rc.2 can rank it.
		-- A numeric claim always requires independent reprojection.
		if score~=nil and rowScore(row)~=score then return nil,"projection-mismatch",nil end
		return row,nil,n
	end
	local isAL5: (payload: any) -> boolean
	isAL5 = function(payload: any): boolean
		return type(payload)=="string" and sbyte(payload,3)==53 and ssub(payload,1,4)=="AL5|"
	end
	function ApexNum.lbencodeCompact(value: any): (number?,string,...string?)
		local inputKind=typeof_(value)
		if inputKind~="number" and inputKind~="string" and inputKind~="table" then error("unsupported leaderboard value",2) end
		if type(value)~="number" and rowInput(value) then return ApexNum.lbencodeRow(value) end
		if type(value) == "table" and not ApexNum.validate(value,true) then error("unsupported leaderboard value",2) end
		if type(value)=="number" and abs(value)<1e12 and value==floor(value) then
			if R.compactInt==value then return R.compactKey,R.compactWire end
			local key = integerScore(value)
			local body = printable((ApexNum :: any).toBuffer(value))
			local wire = "AL4"..compactHash(key,body)..body
			R.compactInt,R.compactKey,R.compactWire = value,key,wire
			return key,wire
		end
		local cache = R.lbBinary
		local item = cache and cache.pause == 0 and cache.map[value]
		if item and type(value) == "number" and item.limit == policy.limit then return item.score,item.payload end
		local x = if type(value) == "table" and value.__ApexToken == VALUE_TOKEN then value :: Value else coerce(value :: Input)
		if type(value) == "string" and x.Mag ~= x.Mag and value ~= "NaN" then error("invalid numeric leaderboard text",2) end
		if item and matches(item,x) then return item.score,item.payload end
		local cacheable = type(value) ~= "string" and x.Mag == x.Mag and (type(value) == "number" or isApexValue(value))
		local score = leaderboardScoreTrusted(x)
		local raw = assert((ApexNum :: any).toBuffer(if type(value) == "number" then value else x))
		local body = printable(raw)
		local payload = "AL4"..compactHash(score,body)..body
		if cacheable then R.lbBinary = remember(R.lbBinary,value,x,score,payload) end
		return score,payload
	end

	local function buildPayload(score: number, x: Value): string
		local exact = R.storage(x)
		if R.lastExact == exact and R.lastScore == score then return R.lastBuilt end
		local payload = "AL3|"..hashPair(scoreText(score),exact).."|"..exact
		if #exact <= 512 then R.lastExact,R.lastScore,R.lastBuilt = exact,score,payload end
		return payload
	end

	function ApexNum.lbscore(value: any): number?
		if type(value) == "table" and not value.__ApexToken then
			local G = ApexNum.Adaptive
			if G.isExpression(value) or G.Operators.isProgram(value) or ApexNum.isSymbolic(value) and not R.isRow(value) then return nil end
		elseif type(value) == "string" then
			local pre = string.sub(value,1,4)
			if pre == "OP1:" or pre == "AX1;" or pre == "AX2;" or pre == "AX3;" or string.sub(value,1,3) == "BN1" then return nil end
		end
		if rowInput(value) then return rowScore(if type(value)=="string" then assert(ApexNum.BEAF.parse(trim(value))) else value) end
		return leaderboardScoreTrusted(coerce(value :: Input))
	end

	function ApexNum.lbvalidateScore(score: number): boolean
		if typeof_(score) ~= "number" or isNan(score) or isInf(score) then return false end
		if score ~= floor(score) then return false end
		return abs(score) <= LB_SCORE_LIMIT
	end

	function ApexNum.lbencode(value: any,kind: string?): (number?,string,...string?)
		if type(value)~="number" and not kind and rowInput(value) then return ApexNum.lbencodeRow(value) end
		-- Explicit unranked mode. Never guess the numeric ordering of a graph.
		if kind then return 0,(assert(ApexNum.Save.pack(kind,value,1))) end
		local inputKind=typeof_(value)
		if inputKind~="number" and inputKind~="string" and inputKind~="table" then error("unsupported leaderboard value",2) end
		if type(value) == "table" and not ApexNum.validate(value,true) then error("unsupported leaderboard value",2) end
		if type(value)=="number" and abs(value)<1e12 and value==floor(value) then
			local digits = scoreText(value)
			if R.lastExact==digits then return R.lastScore,R.lastBuilt end
			local key = integerScore(value)
			local wire = "AL3|"..hashPair(scoreText(key),digits).."|"..digits
			R.lastExact,R.lastScore,R.lastBuilt = digits,key,wire
			return key,wire
		end
		local cache = R.lbText
		local item = cache and cache.pause == 0 and cache.map[value]
		if item and type(value) == "number" and item.limit == policy.limit then return item.score,item.payload end
		local x = if type(value) == "table" and value.__ApexToken == VALUE_TOKEN then value else coerce(value)
		if type(value) == "string" and x.Mag ~= x.Mag and value ~= "NaN" then error("invalid numeric leaderboard text",2) end
		if item and matches(item,x) then return item.score,item.payload end
		local cacheable = type(value) ~= "string" and x.Mag == x.Mag and (type(value) == "number" or isApexValue(value))
		local score = leaderboardScoreTrusted(x)
		local payload = buildPayload(score, x)
		if cacheable then R.lbText = remember(R.lbText,value,x,score,payload) end
		return score,payload
	end

	function ApexNum.lbpayload(value: Input, score: number?): string
		local inputKind=typeof_(value)
		if inputKind~="number" and inputKind~="string" and inputKind~="table" then error("unsupported leaderboard value",2) end
		if rowInput(value) then local key,wire = ApexNum.lbencodeRow(value); return if score==nil or key==score then wire else "" end
		if type(value) == "table" and not ApexNum.validate(value,true) then error("unsupported leaderboard value",2) end
		local x = if typeof_(value) == "table" and (value :: any).__ApexToken == VALUE_TOKEN then value :: Value else coerce(value)
		if type(value) == "string" and x.Mag ~= x.Mag and value ~= "NaN" then error("invalid numeric leaderboard text",2) end
		local expected = leaderboardScoreTrusted(x)
		local actual = if score == nil then expected else score
		if not ApexNum.lbvalidateScore(actual :: number) or actual ~= expected then return "" end
		return buildPayload(actual :: number, x)
	end

	local function validateAndDecode(score: number, payload: string): (boolean, string?, Value?)
		if not ApexNum.lbvalidateScore(score) then return false, "invalid-score", nil end

		if type(payload) ~= "string" or #payload < 16 or #payload > 100663318 then return false,"invalid-payload",nil end
		if R.lastPayload == payload and R.decodedScore == score and R.decodedLimit == policy.limit then
			return true,nil,cloneValue(R.lastDecoded)
		end
		local item = R.lbReads and R.lbReads.pause == 0 and R.lbReads.map[payload]
		if item and item.score == score and item.limit == policy.limit then return true,nil,cloneValue(item.x) end
		if sbyte(payload,3) == 52 and ssub(payload,1,3) == "AL4" then
			if compactHash(score,ssub(payload,15)) ~= ssub(payload,4,14) then return false,"checksum-mismatch",nil end
			local raw = unprint(payload)
			if not raw then return false,"invalid-payload",nil end
			local v = (ApexNum :: any).fromBuffer(raw)
			if not v or not scoreMatches(v,score,false) then return false,"score-payload-mismatch",nil end
			if #payload <= 533 then
				R.lastPayload,R.decodedScore,R.decodedLimit,R.lastDecoded = payload,score,policy.limit,cloneValue(v)
				R.lbReads = remember(R.lbReads,payload,v,score,payload)
			end
			return true,nil,v
		end
		if #payload < 22 or sbyte(payload,21) ~= 124 then return false,"invalid-payload",nil end
		local tag = ssub(payload,1,4)
		local legacy = tag == "AL2|"
		if not legacy and tag ~= "AL3|" then return false,"invalid-payload",nil end
		local exact = ssub(payload,22)
		if hashPair(scoreText(score),exact,legacy) ~= ssub(payload,5,20) then return false,"checksum-mismatch",nil end
		if not legacy and #exact<=13 then
			local n = tonumber(exact)
			if n and abs(n)<1e12 and n==floor(n) and scoreText(n)==exact then
				if integerScore(n)~=score then return false,"score-payload-mismatch",nil end
				return true,nil,fromNumber(n)
			end
		end
		local value = textCache.read(exact,false)
		if isNan(value.Mag) and exact ~= "NaN" then return false,"decode-failed",nil end
		if not scoreMatches(value,score,legacy) then return false,"score-payload-mismatch",nil end
		if not legacy and ssub(exact,1,4) ~= "AP3|" and R.storage(value) ~= exact then return false,"noncanonical",nil end
		if #payload <= 533 then
			R.lastPayload,R.decodedScore,R.decodedLimit,R.lastDecoded = payload,score,policy.limit,cloneValue(value)
			R.lbReads = remember(R.lbReads,payload,value,score,payload)
		end
		return true, nil, value
	end

	function ApexNum.lbvalidate(score: number, payload: string): (boolean, string?)
		if isAL5(payload) then local row,reason = ApexNum.lbdecodeRow(score,payload); return row~=nil,reason end
		-- Validation alone never needs an editable copy of an already checked value.
		if type(payload) == "string" and payload == R.lastPayload and score == R.decodedScore and policy.limit == R.decodedLimit then return true,nil end
		local ok, reason = validateAndDecode(score, payload)
		return ok, reason
	end

	function ApexNum.lbdecode(score: number, payload: string,kind: string?): any
		if not kind and isAL5(payload) then return ApexNum.lbdecodeRow(score,payload) or makeNaN() end
		if kind then
			if score~=0 then return nil,"unranked-score" end
			local rec,why = ApexNum.Save.unpack(payload)
			if not rec then return nil,why end
			if rec.Kind~=kind or rec.Revision~=1 then return nil,"kind-or-version" end
			return ApexNum.Save.restore(rec)
		end
		local ok, _, value = validateAndDecode(score, payload)
		if not ok or value == nil then return makeNaN() end
		return value
	end

	-- A packet is stored as one value. A score by itself cannot break a collision.
	function ApexNum.lbtrydecode(score: number, payload: string): (any,string?)
		if isAL5(payload) then local row,reason = ApexNum.lbdecodeRow(score,payload); return row,reason end
		local _,reason,x = validateAndDecode(score,payload)
		return x,reason
	end

	local function checkedCandidate(value: Input): (Value?,string?)
		if rowInput(value) then return nil,"use-row-comparison" end
		local x = coerce(value)
		if not (ApexNum :: any).validate(x,true) or isNan(x.Mag) then return nil,"invalid-candidate" end
		local limit = policy.limit or R.cap
		if #x.Layer > limit or #x.Rank > limit or #x.Count > limit then return nil,"depth-limit" end
		return x,nil
	end

	local function chooseMax(old: LBPacket?, x: Value, compact: boolean?): (LBPacket?,boolean,string?)
		if old ~= nil then
			if type(old) ~= "table" or getmetatable(old :: any) ~= nil then return nil,false,"invalid-record" end
			local p = old.Payload
			local v = old.Version
			if type(p) ~= "string" or not ((v == 4 and ssub(p,1,3) == "AL4") or (v == 3 and ssub(p,1,4) == "AL3|") or (v == 2 and ssub(p,1,4) == "AL2|")) then
				return nil,false,"invalid-version"
			end
			local ok,why,prior = validateAndDecode(old.Score,p)
			if not ok or prior == nil or isNan(prior.Mag) then return nil,false,why or "invalid-previous" end
			if cmpTrusted(x,prior) <= 0 then return old,false,nil end
		end
		local use4 = if compact == nil then old ~= nil and old.Version == 4 else compact
		local writer = if use4 then ApexNum.lbencodeCompact else ApexNum.lbencode
		local ok,score,payload = pcall(writer,x)
		if not ok then return nil,false,"encode-failed" end
		local valid,reason,decoded = validateAndDecode(score,payload)
		if not valid or decoded == nil or not (ApexNum :: any).structuralEq(x,decoded) then return nil,false,reason or "lossy-encoding" end
		local result = if old then table.clone(old) else {} :: any
		result.Version,result.Score,result.Payload = if use4 then 4 else 3,score,payload
		return result,true,nil
	end

	function ApexNum.encodeMax(old: LBPacket?, candidate: Input, compact: boolean?): (LBPacket?,boolean,string?)
		local x,reason = checkedCandidate(candidate)
		if x == nil then return nil,false,reason end
		return chooseMax(old,x,compact)
	end

	-- A score collision must not discard an exact improvement. Numeric
	-- packets and AL5 rows use separate maximum-update domains.
	local function rowMax(oldScore: number?,oldPayload: string?,candidate: any): (number?,string?,boolean,string?)
		local row = if type(candidate)=="string" then ApexNum.BEAF.parse(trim(candidate)) else candidate
		if not R.isRow(row) then return nil,nil,false,"invalid-row" end
		local revision = 1
		if oldPayload~=nil or oldScore~=nil then
			if not oldPayload or not oldScore or not isAL5(oldPayload) then return nil,nil,false,"expected-ranked-AL5" end
			local prior,why,rev = ApexNum.lbdecodeRow(oldScore,oldPayload)
			if not prior or not rev then return nil,nil,false,why end
			local cmp,reason = ApexNum.BEAF.compare(row,prior)
			if not cmp then return nil,nil,false,reason end
			if cmp<=0 then return oldScore,oldPayload,false,nil end
			if rev>=MAX_SAFE_INTEGER then return nil,nil,false,"revision-limit" end
			revision = rev+1
		end
		local ok,key,wire,status = pcall(ApexNum.lbencodeRow,row,revision)
		if not ok then return nil,nil,false,"encode-failed" end
		if not key then return nil,nil,false,status end
		if oldScore and key<oldScore then return nil,nil,false,"order-conflict" end
		return key,wire,true,nil
	end
	function ApexNum.lbencodeMax(oldScore: number?, oldPayload: string?, candidate: Input|Row, compact: boolean?): (number?,string?,boolean,string?)
		if rowInput(candidate) then return rowMax(oldScore,oldPayload,candidate) end
		local old: LBPacket? = nil
		if oldScore ~= nil or oldPayload ~= nil then
			if oldScore == nil or type(oldPayload) ~= "string" then return nil,nil,false,"incomplete-record" end
			old = {Version=if sbyte(oldPayload,3)==52 then 4 elseif sbyte(oldPayload,3)==50 then 2 else 3,Score=oldScore,Payload=oldPayload}
		end
		local packet,changed,reason = ApexNum.encodeMax(old,candidate :: Input,compact)
		if packet == nil then return nil,nil,false,reason end
		return packet.Score,packet.Payload,changed,nil
	end

	-- Server only. Snapshot the candidate before yielding and reconsider the latest record on every retry.
	function ApexNum.updateMax(store: any, key: string, candidate: Input, compact: boolean?): (LBPacket?,boolean,string?)
		local x,reason = checkedCandidate(candidate)
		if x == nil then return nil,false,reason end
		local snapshot = cloneValue(x)
		local winner: LBPacket? = nil
		local changed = false
		local ok,err = pcall(function()
			return store:UpdateAsync(key,function(previous: any, info: any): (LBPacket?,any?,any?)
				winner,changed,reason = chooseMax(previous,snapshot,compact)
				if not changed or not winner then return nil,nil,nil end
				if info then return winner,info:GetUserIds(),info:GetMetadata() end
				return winner,nil,nil
			end)
		end)
		if not ok then return nil,false,"store-error: "..tostring(err) end
		if winner == nil then return nil,false,reason or "no-result" end
		if changed and (type(err) ~= "table" or err.Version ~= winner.Version or err.Score ~= winner.Score or err.Payload ~= winner.Payload) then return nil,false,"unconfirmed-write" end
		return winner,changed,nil
	end

	function ApexNum.lbpack(value: Input, compact: boolean?): LBPacket
		if rowInput(value) then local score,payload = ApexNum.lbencodeRow(value); return {Version=5,Score=score,Payload=payload} end
		if compact then
			local score,payload = ApexNum.lbencodeCompact(value)
			return {Version=4,Score=score,Payload=payload}
		end
		local score, payload = ApexNum.lbencode(value)
		return {Version = 3, Score = score, Payload = payload}
	end

	function ApexNum.lbunpack(packet: LBPacket): Value
		if type(packet)=="table" and packet.Version==5 and isAL5(packet.Payload) then return ApexNum.lbdecode(packet.Score,packet.Payload) end
		if typeof_(packet) ~= "table" or (packet.Version ~= 2 and packet.Version ~= 3 and packet.Version ~= 4 and packet.Version ~= 5) then return makeNaN() end
		if packet.Version == 5 then return makeNaN() end
		if packet.Version == 4 then
			if type(packet.Payload) ~= "string" or ssub(packet.Payload,1,3) ~= "AL4" then return makeNaN() end
			return ApexNum.lbdecode(packet.Score,packet.Payload)
		end
		if type(packet.Payload) ~= "string" or ssub(packet.Payload,1,4) ~= (if packet.Version == 2 then "AL2|" else "AL3|") then return makeNaN() end
		return ApexNum.lbdecode(packet.Score, packet.Payload)
	end

	function ApexNum.lbchunk(payload: string, chunkBytes: number?): {string}
		if typeof_(payload) ~= "string" then return {} end
		local requested = chunkBytes or ApexNum.LB_DEFAULT_CHUNK_BYTES
		if typeof_(requested) ~= "number" or isNan(requested) or isInf(requested) then
			requested = ApexNum.LB_DEFAULT_CHUNK_BYTES
		end
		local size = clamp(floor(requested), 1024, ApexNum.LB_DEFAULT_CHUNK_BYTES)
		local length = #payload
		if length == 0 then return {""} end

		local count = ceil(length / size)
		local chunks = tcreate(count) :: {string}
		local offset = 1
		for i = 1, count do
			local finish = min(length, offset + size - 1)
			chunks[i] = ssub(payload, offset, finish)
			offset = finish + 1
		end
		return chunks
	end

	function ApexNum.lbjoin(chunks: {string}): string?
		if type(chunks) ~= "table" or getmetatable(chunks :: any) ~= nil then return nil end
		local n = #chunks
		if n == 0 then return nil end
		local seen = 0
		for k,v in chunks do
			if type(k) ~= "number" or k < 1 or k > n or k ~= floor(k) or type(v) ~= "string" then return nil end
			seen += 1
		end
		if seen ~= n then return nil end
		return tconcat(chunks,"",1,n)
	end

	function ApexNum.lbencodeChunks(value: Input, chunkBytes: number?, compact: boolean?): (number, {string})
		local packet = ApexNum.lbpack(value,compact)
		local score,payload = packet.Score,packet.Payload
		return score, ApexNum.lbchunk(payload, chunkBytes)
	end

	function ApexNum.lbdecodeChunks(score: number, chunks: {string}): Value
		local payload = ApexNum.lbjoin(chunks)
		if payload == nil then return makeNaN() end
		return ApexNum.lbdecode(score, payload)
	end

	function ApexNum.lbpackChunks(value: Input, chunkBytes: number?, compact: boolean?): LBChunkPacket
		local score, chunks = ApexNum.lbencodeChunks(value, chunkBytes, compact)
		return {Version = if rowInput(value) then 5 elseif compact then 4 else 3, Score = score, Chunks = chunks}
	end

	function ApexNum.lbunpackChunks(packet: LBChunkPacket): Value
		if typeof_(packet) ~= "table" or (packet.Version ~= 2 and packet.Version ~= 3 and packet.Version ~= 4 and packet.Version ~= 5) then return makeNaN() end
		local payload = ApexNum.lbjoin(packet.Chunks)
		if not payload then return makeNaN() end
		return ApexNum.lbunpack({Version=packet.Version,Score=packet.Score,Payload=payload})
	end

	function ApexNum.lbinfo(value: Input): {[string]: any}
		local score, payload = ApexNum.lbencode(value)
		local valid, reason = ApexNum.lbvalidate(score, payload)
		return {
			Version = if isAL5(payload) then 5 else ApexNum.LB_VERSION,
			Ranked = score~=nil,
			Saturated = isAL5(payload) and score==LB_SCORE_LIMIT-1,
			Score = score,
			ScoreLimit = LB_SCORE_LIMIT,
			SafeInteger = score~=nil and score == floor(score) and abs(score) <= MAX_SAFE_INTEGER,
			PayloadBytes = #payload,
			FitsSingleDataStoreValue = #payload <= ApexNum.LB_DATASTORE_VALUE_LIMIT,
			RecommendedChunks = max(1, ceil(#payload / ApexNum.LB_DEFAULT_CHUNK_BYTES)),
			Valid = valid,
			ValidationError = reason,
			OrderedScoreLossy = true,
			PayloadLossless = true,
			MonotonicNonInverting = score~=nil,
		}
	end

end

-- Batch
do
	local EMPTY_COORD = slot_EMPTY_COORD
	local EXP_LIMIT = slot_EXP_LIMIT
	local FLAG_APPROXIMATE = slot_FLAG_APPROXIMATE
	local FLAG_RECIPROCAL = slot_FLAG_RECIPROCAL
	local MIN_NORMAL = slot_MIN_NORMAL
	local R = slot_R
	local VALUE_MT = slot_VALUE_MT
	local VALUE_TOKEN = slot_VALUE_TOKEN
	local absCmp = slot_absCmp
	local addTrusted = slot_addTrusted
	local cloneValue = slot_cloneValue
	local coerce = slot_coerce
	local fromNumber = slot_fromNumber
	local hasHyperTrusted = slot_hasHyperTrusted
	local isApexValue = slot_isApexValue
	local isApproximateTrusted = slot_isApproximateTrusted
	local isNan = slot_isNan
	local isReciprocalTrusted = slot_isReciprocalTrusted
	local __k_exactProduct = slot_k_exactProduct
	local oddSignificand = slot_k_oddSignificand
	local makeInfinity = slot_makeInfinity
	local makeNaN = slot_makeNaN
	local makeOne = slot_makeOne
	local makeRawTrusted = slot_makeRawTrusted
	local makeZero = slot_makeZero
	local mulTrusted = slot_mulTrusted
	local negTrusted = slot_negTrusted
	local recipTrustedValue = slot_recipTrustedValue
	local sameAbsCore = slot_sameAbsCore
	local withApprox = slot_withApprox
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
		local G=ApexNum.Adaptive
		if G.Operators.isProgram(x) then return G.Operators.compare(x,y) end
		if G.Operators.isProgram(y) then return nil,"mixed-domains" end
		if G.isExpression(x) then return G.compare(x,y) end
		if G.isExpression(y) then return nil,"mixed-domains" end
		if R.isRow(x) or R.isRow(y) then
			if not R.isRow(x) or not R.isRow(y) then return nil,"mixed-domains" end
			return ApexNum.BEAF.compare(x,y)
		end
		return ApexNum.cmp(a,b)
	end

end

-- Validate
do
	local COORD_2 = slot_COORD_2
	local FLAG_RECIPROCAL = slot_FLAG_RECIPROCAL
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local R = slot_R
	local VALID_FLAG_MASK = slot_VALID_FLAG_MASK
	local VALUE_MT = slot_VALUE_MT
	local VALUE_TOKEN = slot_VALUE_TOKEN
	local coerce = slot_coerce
	local coordCmp = slot_coordCmp
	local coordEqual = slot_coordEqual
	local isInf = slot_isInf
	local isNan = slot_isNan
	local isNestedHyperValue = slot_isNestedHyperValue
	local __k_collapseCoordPair = slot_k_collapseCoordPair
	local collapseCoordPair = __k_collapseCoordPair
	-- Validation / diagnostics ------------------------------------------------------

	local function coordInvariant(c: any, name: string, deep: boolean): (boolean, string?)
		if typeof_(c) ~= "table" then return false, name .. "-not-table" end
		if not tisfrozen(c) then return false, name .. "-not-frozen" end

		if R.data[c] then return true,nil end
		if getmetatable(c :: any) ~= nil then return false,name.."-metatable" end
		local len = #c
		if deep then
			local seen = 0
			for k in c do
				if type(k) ~= "number" or k < 1 or k > len or k ~= floor(k) then return false,name.."-invalid-key" end
				seen += 1
			end
			if seen ~= len then return false,name.."-sparse" end
		end
		if len > 0 and c[len] == 0 then return false, name .. "-trailing-zero" end

		for i = 1, len do
			local limb = c[i]
			if typeof_(limb) ~= "number" then return false, name .. "-non-number-limb" end
			if isNan(limb) or isInf(limb) or limb < 0 then return false, name .. "-invalid-limb" end
		end

		if len == 1 then
			if c[1] > MAX_SAFE_INTEGER then return false, name .. "-uncanonical-direct" end
			if c[1] ~= floor(c[1]) then return false, name .. "-fractional-direct-coordinate" end
		end

		if len > 1 and (c[len] > MAX_SAFE_INTEGER or c[len] ~= floor(c[len])) then return false,name.."-invalid-depth" end
		-- Canonicalization starts at the tail. If this pair cannot collapse, no prefix changes.
		if deep and len > 1 and collapseCoordPair(c[len-1],c[len]) ~= nil then return false,name.."-noncanonical" end
		return true, nil
	end

	function ApexNum.validate(value: any, deep: boolean?): (boolean, string?)
		if typeof_(value) ~= "table" then return false, "not-table" end
		if getmetatable(value) ~= VALUE_MT then return false,"foreign-metatable" end
		local x = value :: any
		if x.__ApexNum ~= true then return false, "missing-tag" end
		if x.__ApexToken ~= VALUE_TOKEN then return false, "foreign-or-forged-value" end
		if typeof_(x.Sign) ~= "number" then return false, "invalid-sign-type" end
		if x.Sign ~= -1 and x.Sign ~= 0 and x.Sign ~= 1 then return false, "invalid-sign" end
		if typeof_(x.Mag) ~= "number" then return false, "invalid-mag-type" end
		if typeof_(x.Flags) ~= "number" or x.Flags ~= floor(x.Flags) or x.Flags < 0 then
			return false, "invalid-flags"
		end
		if x.Flags > VALID_FLAG_MASK then return false, "unknown-flags" end
		if typeof_(x.Phase) ~= "number" or isNan(x.Phase) or isInf(x.Phase) or x.Phase < 0 or x.Phase >= 1 then
			return false, "invalid-hyper-phase"
		end

		local doDeep = deep == true
		local ok, reason = coordInvariant(x.Layer, "layer", doDeep)
		if not ok then return false, reason end
		ok, reason = coordInvariant(x.Rank, "rank", doDeep)
		if not ok then return false, reason end
		ok, reason = coordInvariant(x.Count, "count", doDeep)
		if not ok then return false, reason end

		local mag = x.Mag
		if isNan(mag) then
			if x.Sign ~= 1 or x.Flags ~= 0 or x.Phase ~= 0 or #x.Layer ~= 0 or #x.Rank ~= 0 or #x.Count ~= 0 then
				return false, "noncanonical-nan"
			end
			return true, nil
		end

		if mag < 0 then return false, "negative-mag" end

		if x.Sign == 0 then
			if mag ~= 0 or x.Flags ~= 0 or x.Phase ~= 0 or #x.Layer ~= 0 or #x.Rank ~= 0 or #x.Count ~= 0 then
				return false, "noncanonical-zero"
			end
			return true, nil
		end

		if mag == 0 and #x.Layer == 0 and #x.Rank == 0 and #x.Count == 0 then
			return false, "zero-mag-with-sign"
		end

		if mag == HUGE then
			if x.Flags ~= 0 or x.Phase ~= 0 or #x.Layer ~= 0 or #x.Rank ~= 0 or #x.Count ~= 0 then
				return false, "noncanonical-infinity"
			end
			return true, nil
		end

		local rankEmpty = #x.Rank == 0
		if rankEmpty and #x.Layer == 0 then
			if mag < 1 or mag > MAX_SAFE_INTEGER then return false,"noncanonical-magnitude" end
			if mag == 1 and band(x.Flags,FLAG_RECIPROCAL) ~= 0 then return false,"reciprocal-unit" end
		end
		if rankEmpty then
			if #x.Count > 0 or x.Phase ~= 0 then return false, "rank-count-phase-mismatch" end
		else
			if coordCmp(x.Rank,COORD_2) < 0 then return false,"invalid-hyper-rank" end
			if #x.Count == 0 and x.Phase == 0 then return false, "noncanonical-hyper-height-one" end
		end

		return true, nil
	end

	-- Representation validity is separate from numerical finiteness: canonical
	-- IEEE NaN/infinity boxes validate, while malformed strings do not.
	local function validInput(value: any, deep: boolean?): boolean
		if type(value) == "number" then return true end
		if type(value) == "string" then
			if string.match(value :: string,"^%s*[Nn][Aa][Nn]%s*$") ~= nil then return true end
			local ok, parsed = pcall(ApexNum.fromString,value)
			if not ok or ApexNum.isNaN(parsed) then return false end
			value = parsed
		end
		if type(value) ~= "table" then return false end
		if value.__ApexToken == VALUE_TOKEN then return ApexNum.validate(value,deep == true) == true end
		local row = R.isRow :: (any)->boolean
		if row(value) then return true end
		local adaptive = ApexNum.Adaptive
		if adaptive and (adaptive.isExpression(value) or (adaptive.Operators and adaptive.Operators.isProgram(value))) then return true end
		if isNestedHyperValue(value) then
			local depth = value.Depth
			if type(depth) ~= "number" or depth < 1 or depth > 1048576 or depth ~= floor(depth) then return false end
			while isNestedHyperValue(value) do
				if value.Depth ~= depth or not ApexNum.validate(value.Base,deep == true) or not ApexNum.validate(value.Rank,deep == true) then return false end
				if not ApexNum.isFinite(value.Base) or not ApexNum.gt(value.Base,1) or not ApexNum.isInteger(value.Rank) or not ApexNum.gte(value.Rank,2) then return false end
				value = value.Height
				depth -= 1
				if depth < 0 then return false end
			end
			return depth == 0 and (row(value) or (ApexNum.validate(value,deep == true) and ApexNum.hasHyper(value) and ApexNum.isFinite(value)))
		end
		return false
	end
	function ApexNum.isValid(value: any, deep: boolean?): boolean
		return validInput(value,deep)
	end
	function ApexNum.isInfinite(value: any): boolean
		return ApexNum.isInfinity(value)
	end
	-- Exactness is the retained representation's precision status. Symbolic
	-- descriptors with no established numeric evaluation are not exact scalars.
	function ApexNum.isExact(value: any): boolean
		if type(value) == "string" then
			local ok, parsed = pcall(ApexNum.fromString,value)
			if not ok then return false end
			value = parsed
		end
		return validInput(value,true) and ApexNum.isFinite(value) == true and not ApexNum.isSymbolic(value) and not ApexNum.isApproximate(value)
	end

	function ApexNum.fromTable(value: any): (Value?,string?)
		local ok,why = ApexNum.validate(value,true)
		if not ok then return nil,why end
		return ApexNum.clone(value),nil
	end
	function ApexNum.assertValid(value: any, deep: boolean?): Value
		local ok, reason = ApexNum.validate(value, deep)
		if not ok then error("Invalid ApexNum: " .. tostring_(reason), 2) end
		return value :: Value
	end

	function ApexNum.structuralEq(a: NestedInput | Expression | OperatorProgram, b: NestedInput | Expression | OperatorProgram): boolean
		if type(a) == "string" or type(b) == "string" then
			local ra = type(a) == "string" and string.find(a,"^%s*{") ~= nil
			local rb = type(b) == "string" and string.find(b,"^%s*{") ~= nil
			if type(a) == "string" then
				local x = ApexNum.tryParse(a,100663296,rb or R.isRow(b))
				if not x then return false end
				a = x
			end
			if type(b) == "string" then
				local y = ApexNum.tryParse(b,100663296,ra or R.isRow(a))
				if not y then return false end
				b = y
			end
		end
		if type(a) == "table" and (a :: any).__ApexToken ~= VALUE_TOKEN or type(b) == "table" and (b :: any).__ApexToken ~= VALUE_TOKEN then
			local G = (ApexNum :: any).Adaptive
			local O = G.Operators
			if O.isProgram(a) or O.isProgram(b) then
				if not O.isProgram(a) or not O.isProgram(b) then return false end
				if a == b then return true end
				local aw,bw = O.encode(a),O.encode(b)
				if not aw or not bw then error("Operator comparison work budget exceeded",2) end
				return aw == bw
			end
			if G.isExpression(a) or G.isExpression(b) then
				if not G.isExpression(a) or not G.isExpression(b) then return false end
				local equal = R.graphEqual(a,b)
				if equal == nil then error("Graph comparison work budget exceeded",2) end
				return equal
			end
			if R.isRow(a) or R.isRow(b) then return R.isRow(a) and R.isRow(b) and R.sameRow(a,b) end
			if isNestedHyperValue(a) or isNestedHyperValue(b) then return isNestedHyperValue(a) and isNestedHyperValue(b) and R.expression(a) == R.expression(b) end
		end
		local x = coerce(a :: Input)
		local y = coerce(b :: Input)
		if x == y then return true end
		if x.Sign ~= y.Sign or x.Flags ~= y.Flags or x.Phase ~= y.Phase then return false end
		if x.Mag ~= y.Mag then
			if not (isNan(x.Mag) and isNan(y.Mag)) then return false end
		end
		return coordEqual(x.Layer, y.Layer)
			and coordEqual(x.Rank, y.Rank)
			and coordEqual(x.Count, y.Count)
	end

end

-- SelfCheck
do
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local fromNumber = slot_fromNumber
	local hasHyperTrusted = slot_hasHyperTrusted
	local function call(name: string, ...: any): ...any
		return ApexNum[name](...)
	end
	local function fastCall(name: string, ...: any): ...any
		return ApexNum.Fast[name](...)
	end
	function ApexNum.selfCheck(): (boolean, string?)
		local recursiveRank = call("fromRecursiveLayer",{10, 1000, 2}, 10)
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
			if not call("eq",got,case[2]) then return false,case[3] end
		end
		-- Small higher-rank values must never be compressed into a non-native node.
		if not (call("toNumber",call("hex",call("new",2), call("new",2))) == 4) then return false, "hex-small-value" end
		if not (call("toNumber",fastCall("pent",call("new",2), call("new",3))) == 65536) then return false, "fast-pent-small" end
		if not (call("toNumber",fastCall("hex",call("new",2), call("new",2))) == 4) then return false, "fast-hex-small" end
		if not (call("isApproximate",call("add","1e1000000", "1e1000000"))) then return false, "layered-add-rounding-flag" end
		local fractional = call("new",1.0000000000000002, 1)
		if not (call("toNumber",fractional) > 10) then return false, "scientific-no-integer-snapping" end
		local t05 = call("tetr",10, 0.5)
		if not (abs(call("toNumber",t05) - math.sqrt(10)) < 1e-12) then return false, "decimal-tetr-half" end
		local t15 = call("tetr",2, 1.5)
		local expectedT15 = 2 ^ math.sqrt(2)
		if not (abs(call("toNumber",t15) - expectedT15) < 1e-10) then return false, "decimal-tetr-recurrence" end
		local p15 = call("pent",2, 1.5)
		if not (not call("isNaN",p15)) then return false, "decimal-pentation" end
		local normalizedCtor = call("new",1097, 294)
		if not (call("eq",normalizedCtor, call("new",1.097, 297))) then return false, "new-scientific-normalization" end
		if not (call("toScientific",normalizedCtor, 4) == "1.097e297") then return false, "new-scientific-output" end

		-- Math4 regression checks.
		if not (call("isNaN",call("ln",-2))) then return false, "ln-negative-domain" end
		if not (call("isNaN",call("log2",-2))) then return false, "log2-negative-domain" end
		if not (not call("isPositive",ApexNum.NaN)) then return false, "nan-not-positive" end
		if not (call("signum",ApexNum.NaN) ~= call("signum",ApexNum.NaN)) then return false, "nan-signum" end
		if not (call("validate",call("neg",ApexNum.NaN), true)) then return false, "neg-nan-canonical" end

		local roundedInf = call("round",ApexNum.POSITIVE_INFINITY)
		if not (call("isInfinity",roundedInf) and not call("isApproximate",roundedInf)) then return false, "round-infinity" end

		if not (call("eq",call("iteratedLog",call("fromScientific",1, -1000), 1, 10), -1000)) then return false, "iterated-log-reciprocal" end

		if not (call("parity",42) == 0 and call("parity",43) == 1) then return false, "parity" end

		if not (abs(call("toNumber",call("log1p",1e-8)) - math.log(1 + 1e-8)) < 1e-12) then return false, "log1p" end
		if not (abs(call("toNumber",call("expm1",1e-8)) - (math.exp(1e-8) - 1)) < 1e-12) then return false, "expm1" end
		if not (call("isInfinity",call("harmonicMean",{ApexNum.POSITIVE_INFINITY, ApexNum.POSITIVE_INFINITY}))) then return false, "harmonic-infinity" end

		if not (call("isInfinity",call("gamma",ApexNum.POSITIVE_INFINITY))) then return false, "gamma-positive-infinity" end
		if not (call("isInfinity",call("logGamma",ApexNum.POSITIVE_INFINITY))) then return false, "loggamma-positive-infinity" end

		local tiny = 5e-324
		if tiny > 0 then
			if not (call("toNumber",call("fromNumber",tiny)) > 0) then return false, "subnormal-roundtrip" end
		end
		if not (call("isNaN",call("root",16, HUGE))) then return false, "root-infinite-degree" end
		if not (call("eq",call("mod",call("fromScientific",1, 1000), 2), 0)) then return false, "symbolic-mod-two" end

		local hugeBase = call("fromScientific",1, 3000)
		local hugeBaseHyper = call("arrow",hugeBase, 2, 100)
		if not (hasHyperTrusted(hugeBaseHyper) and #hugeBaseHyper.Layer > 0) then return false, "hyper-base-layer-preserved" end
		if not (call("parity",hugeBaseHyper) == 0) then return false, "layered-hyper-base-parity" end

		if not (call("isInfinity",call("arrow",ApexNum.POSITIVE_INFINITY, 2, 2))) then return false, "hyper-infinite-base" end
		local nonIntegerRank = call("fromRecursiveLayer",{10, 1000, 2}, 1.5)
		if not (call("isNaN",call("arrow",10, nonIntegerRank, 2))) then return false, "symbolic-rank-integer-domain" end

		local recursive = call("fromRecursiveLayer",{10, MAX_SAFE_INTEGER, 1}, 10)
		local valid, validationReason = call("validate",recursive, true)
		if not valid then return false, "recursive-" .. tostring_(validationReason) end

		local text = call("toString",recursive)
		local parsed = call("fromString",text)
		if not (call("structuralEq",recursive, parsed :: Value)) then return false, "string-roundtrip" end

		local score, payload = call("lbencode",recursive)
		if not (call("lbvalidateScore",score)) then return false, "lb-score" end
		local decoded = call("lbdecode",score, payload)
		if not (call("structuralEq",recursive, decoded)) then return false, "lb-roundtrip" end

		-- SpeedCore2 regression checks: optimized wrappers must remain structurally
		-- equivalent to the generic hierarchy path.
		if not (call("structuralEq",call("tetr",10, 10), call("arrow",10, 2, 10))) then return false, "speedcore2-tetr-wrapper" end
		if not (call("structuralEq",call("pent",10, 2.5), call("arrow",10, 3, 2.5))) then return false, "speedcore2-pent-wrapper" end
		if not (call("structuralEq",call("hex",10, 2.5), call("arrow",10, 4, 2.5))) then return false, "speedcore2-hex-wrapper" end
		if not (call("structuralEq",call("pow10",1000), call("pow10",fromNumber(1000)))) then return false, "speedcore2-pow10-kernel" end
		local nested = call("pentNested",10, call("pentNested",10, 3))
		if not (call("format",nested) == "PP3") then return false, "speedcore2-nested-format" end

		local ha, hb = call("fromScientific",2.345, 1000), call("fromScientific",7.89, 999)
		local aa = {ha, call("neg",ha)}
		local bb = {hb, call("neg",hb)}
		for i = 1, 2 do
			for j = 1, 2 do
				local x, y = aa[i], bb[j]
				local quotient, remainder = call("divmod",x, y)
				local want = if i == j then 2 else -3
				local ratio = call("toNumber",call("div",remainder, y))
				local expected = if i == j then 23.45 / 7.89 - 2 else 3 - 23.45 / 7.89
				if not (call("toNumber",quotient) == want and call("isApproximate",remainder) and abs(ratio - expected) < 1e-9) then return false, "log-divmod-sign" end
				if not (call("structuralEq",remainder, call("mod",x, y))) then return false, "log-mod-consistency" end
				local truncRem = call("rem",x, y)
				if not (call("isApproximate",truncRem) == true and truncRem.Sign == x.Sign and abs(call("toNumber",call("div",call("abs",truncRem), hb)) - (23.45 / 7.89 - 2)) < 1e-9) then return false, "log-rem-sign" end
			end
		end
		if not (call("isNaN",call("fract",ha)) and call("isZero",call("fract",call("fromScientific",1, 1000)))) then return false, "fract-retained-precision" end
		if not (call("formatNested",ha, 0, 4, 32) == call("formatStandard",ha, 4, 32)) then return false, "nested-ordinary-fallback" end
		if not (call("formatNested",call("pentNested",10, call("pent",10, 3)), 0, 4, 32) ~= "NaN") then return false, "nested-node-format" end
		local near = call("fromScientific",2, 1000)
		local divisor = call("fromScientific",1, 1000)
		if not (call("isNaN",call("mod",near, divisor))) then return false, "log-mod-ambiguous-boundary" end
		return true, nil
	end

end

-- Benchmarks
local slot_k_assignInto: (Value,Value)->Value
do
	local MAX_PARSE_COORD_LIMBS = slot_MAX_PARSE_COORD_LIMBS
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local R = slot_R
	local cloneValue = slot_cloneValue
	local fromNumber = slot_fromNumber
	local isApexValue = slot_isApexValue
	local __k_DEFAULT_COORD_LIMB_LIMIT = slot_k_DEFAULT_COORD_LIMB_LIMIT
	local policy = slot_policy
	local sanitizeIntegerOption = slot_sanitizeIntegerOption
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

	local function runBenchmarks(iterations: number, sampleCount: number): any
		local detailed = sampleCount > 0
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

			if not detailed then
				local t = os.clock()
				for _ = 1, count do sink = fn() end
				results[name] = os.clock() - t
				return
			end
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
		measure(if detailed then "CloneRecursive" else "Clone", iterations, function() return cloneValue(huge) end)
		local function comparisons()
			measure(if detailed then "CmpNative" else "CompareNative", iterations, function() return ApexNum.cmp(a,b) end)
			measure(if detailed then "CmpRecursiveSelf" else "CompareRecursive", iterations, function() return ApexNum.cmp(huge,huge) end)
		end
		if detailed then comparisons() end
		measure("AddNative", iterations, function() return ApexNum.add(a,b) end)
		measure("SubNative", iterations, function() return ApexNum.sub(a,b) end)
		measure("MulNative", iterations, function() return ApexNum.mul(a,b) end)
		measure("DivNative", iterations, function() return ApexNum.div(a,b) end)
		if detailed then measure("PowNative", iterations, function() return ApexNum.pow(2,20) end) else comparisons() end
		measure("FormatNative", iterations, function() return ApexNum.format(a) end)
		local count = min(iterations,100000)
		local function parse() return ApexNum.fromString(structural) end
		local function write() return ApexNum.toString(huge) end
		if detailed then
			measure("ToStringRecursive",count,write)
			measure("ParseRecursive",count,parse)
		else
			measure("ParseStructural",count,parse)
			measure("ToStringStructural",count,write)
		end
		measure("LBScore",count,function() return ApexNum.lbscore(huge) end)
		if detailed then measure("LBEncode",min(count,25000),function() return ApexNum.lbencode(huge) end) end
		measure("LBDecode",min(count,10000),function() return ApexNum.lbdecode(score,payload) end)
		if not detailed then
			results.Iterations = iterations
			if sink == nil then results.Sink = 0 end
			return results
		end
		return {Version=ApexNum.VERSION,Iterations=iterations,Samples=sampleCount,Results=results,SinkUsed=sink~=nil}
	end
	function ApexNum.benchmark(iterationsValue: number?): {[string]: number}
		return runBenchmarks(sanitizeIntegerOption(iterationsValue,100000,1,1000000),0)
	end
	function ApexNum.benchmarkDetailed(iterationsValue: number?, samplesValue: number?): {[string]: any}
		local samples = sanitizeIntegerOption(samplesValue,5,3,9)
		return runBenchmarks(sanitizeIntegerOption(iterationsValue,100000,100,1000000),samples + 1 - samples%2)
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
	slot_k_assignInto = assignInto
end

-- Mutable
do
	local COORD_1 = slot_COORD_1
	local EMPTY_COORD = slot_EMPTY_COORD
	local EXP_LIMIT = slot_EXP_LIMIT
	local FLAG_APPROXIMATE = slot_FLAG_APPROXIMATE
	local FLAG_RECIPROCAL = slot_FLAG_RECIPROCAL
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local MIN_NORMAL = slot_MIN_NORMAL
	local VALUE_MT = slot_VALUE_MT
	local VALUE_TOKEN = slot_VALUE_TOKEN
	local addTrusted = slot_addTrusted
	local coerce = slot_coerce
	local fromNumber = slot_fromNumber
	local isApproximateTrusted = slot_isApproximateTrusted
	local isInf = slot_isInf
	local isNan = slot_isNan
	local __k_assignInto = slot_k_assignInto
	local __k_compressionApproxFlag = slot_k_compressionApproxFlag
	local __k_exactProduct = slot_k_exactProduct
	local makeNaN = slot_makeNaN
	local makeOne = slot_makeOne
	local mulTrusted = slot_mulTrusted
	local policy = slot_policy
	local powNativeExponentTrusted = slot_powNativeExponentTrusted
	local textCache = slot_textCache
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

end

-- Release
do
	local fromNumber = slot_fromNumber
	local __k_DEFAULT_COORD_LIMB_LIMIT = slot_k_DEFAULT_COORD_LIMB_LIMIT
	local makeInfinity = slot_makeInfinity
	local makeNaN = slot_makeNaN
	local makeZero = slot_makeZero
	local policy = slot_policy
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
			MathCorrectness = false, AdaptiveVersion = 4, OperatorWire = "OP1", ExtendedGraphWire = "AX3", GraphWire = "AX1",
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
			.." LB5 GroupedBEAFPowers BoundedTowerRanking SparseOperatorPrograms RepeatedCaretBEAF ProvenCrossLayerOrdering BoundedConvergentTetration"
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

end

-- Exact
do
	-- Exact finite decimals, isolated from the existing layered AP3 representation.
	do
		local function productCache()
			type Entry = {key:string,value:string,size:number}
			local index: {[string]:string} = {}
			local queue: {[number]:Entry} = {}
			local head,count,bytes = 1,0,0
			local slots,limit,on,stats = 64,131072,false,false
			local hits,misses,evicted,rejected,elapsed = 0,0,0,0,0
			local C = {}
			local function pop()
				local entry = queue[head]
				index[entry.key],queue[head] = nil,nil
				head = head%slots+1
				count -= 1
				bytes -= entry.size
				if stats then evicted += 1 end
			end
			function C.trim(target: number?)
				local n = target or 0
				assert(n>=0 and n<=4096 and n%1==0,"invalid entry target")
				local start = if stats then os.clock() else 0
				while count>n do pop() end
				if stats then elapsed += os.clock()-start end
			end
			function C.clear()
				C.trim(0)
				index,queue,head = {},{},1
			end
			C.invalidate = C.clear
			function C.disable() on = false; C.clear() end
			function C.enable() on = true end
			function C.resetStats() hits,misses,evicted,rejected,elapsed = 0,0,0,0,0 end
			function C.configure(n:number,b:number,track:boolean?)
				assert(n>=1 and n<=4096 and n%1==0 and b>=256 and b<=8388608 and b%1==0,"invalid cache budget")
				C.clear()
				slots,limit,stats = n,b,track==true
				C.resetStats()
			end
			function C.getStats()
				return {Enabled=on,Tracking=stats,MaxEntries=slots,MaxBytes=limit,Entries=count,EstimatedBytes=bytes,Hits=hits,Misses=misses,
					HitRate=hits/math.max(1,hits+misses),Evictions=evicted,Rejected=rejected,MaintenanceSeconds=elapsed}
			end
			local function lookup(a:string,b:string): (string?,string?)
				if not on or #a+#b<96 then return nil,nil end
				if #a+#b>8192 or #a+#b+160>limit then
					if stats then rejected += 1 end
					return nil,nil
				end
				local key = tostring(#a)..":"..a..b
				local result = index[key]
				if stats then if result then hits += 1 else misses += 1 end end
				return result,key
			end
			local function admit(key:string,v:string)
				local size = #key+#v+160
				if size>limit then if stats then rejected += 1 end; return end
				local start = if stats then os.clock() else 0
				while count>=slots or bytes+size>limit do pop() end
				queue[(head+count-1)%slots+1] = {key=key,value=v,size=size}
				index[key] = v
				count += 1
				bytes += size
				if stats then elapsed += os.clock()-start end
			end
			return table.freeze(C),lookup,admit
		end

		local function installExact(LIMIT:number,work:number?)
			local WORK = work or 2000000
			assert(LIMIT>=10000 and LIMIT<=100000 and LIMIT%1==0 and WORK>=1 and WORK<=16000000 and WORK%1==0,"invalid precision budget")
			local cache,lookup,admit = productCache()
			local Exact = {}
			type DecimalInput = string | number
			type Digits = {number}
			local BASE, WIDTH = 10000000, 7
			Exact.VERSION = 3
			Exact.KARATSUBA_THRESHOLD = 48
			Exact.MAX_DIGITS = LIMIT
			Exact.MAX_LIMB_PRODUCTS = WORK
			local strip: (s: string) -> string
			strip = function(s: string): string
				if #s > 0 and string.byte(s,1) ~= 48 then return s end
				local i = string.find(s, "[1-9]")
				return if i then string.sub(s, i) else "0"
			end
			local function guard(n: number)
				assert(n <= LIMIT, "Exact digit limit exceeded")
			end
			-- A single byte scan avoids the quadratic suffix-pattern search on long
			-- zero runs. Canonicalization only examines trailing zeros for decimals.
			local function trimScale(digits: string, scale: number): (string, number)
				if scale <= 0 then return digits, scale end
				local last = #digits
				local stop = math.max(0, last - scale)
				while last > stop and string.byte(digits, last) == 48 do last -= 1 end
				if last == #digits then return digits, scale end
				return string.sub(digits, 1, last), scale - (#digits - last)
			end
			local function parse(value: DecimalInput): (number, string, number)
				if type(value) == "number" then
					assert(value == value and math.abs(value) <= 9007199254740991 and value == math.floor(value), "Exact numbers must be safe integers; use decimal strings")
					if value == 0 then return 0, "0", 0 end
					return if value < 0 then -1 else 1, tostring(math.abs(value)), 0
				end
				assert(type(value) == "string", "Expected decimal string or safe integer")
				local text = value
				local n = #text
				assert(n > 0 and n <= LIMIT + 32, "Invalid exact input length")
				local sign, first = 1, 1
				local lead = string.byte(text, 1)
				if lead == 45 then sign, first = -1, 2 elseif lead == 43 then first = 2 end
				-- Integer-only input can be validated by a linear native pattern scan.
				-- No tonumber conversion of the complete coefficient.
				if first <= n and not string.find(text, "[^0-9]", first) then
					guard(n - first + 1)
					if lead >= 49 and lead <= 57 then return 1,text,0 end
					local nonzero = string.find(text, "[1-9]", first)
					if not nonzero then return 0, "0", 0 end
					return sign, if nonzero == 1 then text else string.sub(text, nonzero), 0
				end
				local point, expPos, digitCount, firstNonzero = 0, n + 1, 0, 0
				for i = first, n do
					local c = string.byte(text, i)
					if c >= 48 and c <= 57 then
						digitCount += 1
						if c ~= 48 and firstNonzero == 0 then firstNonzero = i end
					elseif c == 46 and point == 0 then point = i
					elseif c == 69 or c == 101 then expPos = i; break
					else error("Invalid exact decimal", 2) end
				end
				assert(digitCount > 0, "Invalid exact decimal")
				guard(digitCount)
				local exponent = 0
				if expPos <= n then
					local pos, polarity = expPos + 1, 1
					local c = string.byte(text, pos)
					if c == 45 then polarity, pos = -1, pos + 1 elseif c == 43 then pos += 1 end
					assert(pos <= n, "Invalid exact exponent")
					for i = pos, n do
						local b = string.byte(text, i)
						assert(b >= 48 and b <= 57, "Invalid exact exponent")
						exponent = exponent * 10 + b - 48
						assert(exponent <= LIMIT, "Exact exponent limit exceeded")
					end
					exponent *= polarity
				end
				if firstNonzero == 0 then return 0, "0", 0 end
				local scale = (if point > 0 then expPos - point - 1 else 0) - exponent
				local digits
				if point > firstNonzero then
					digits = string.sub(text, firstNonzero, point - 1) .. string.sub(text, point + 1, expPos - 1)
				else
					digits = string.sub(text, firstNonzero, expPos - 1)
				end
				if scale < 0 then
					guard(#digits - scale)
					digits ..= string.rep("0", -scale)
					scale = 0
				end
				digits, scale = trimScale(digits, scale)
				guard(math.max(#digits, scale + 1))
				return sign, digits, scale
			end
			local function render(sign: number, digits: string, scale: number): string
				digits = strip(digits)
				if digits == "0" then return "0" end
				digits, scale = trimScale(digits, scale)
				guard(math.max(#digits, scale + 1))
				if scale > 0 then
					local point = #digits - scale
					if point <= 0 then digits = "0." .. string.rep("0", -point) .. digits
					else digits = string.sub(digits, 1, point) .. "." .. string.sub(digits, point + 1) end
				end
				return if sign < 0 then "-" .. digits else digits
			end
			local function limbs(digits: string): Digits
				local out = table.create(math.ceil(#digits / WIDTH)) :: Digits
				local i = #digits
				while i >= 7 do
					local a,b,c,d,e,f,g = string.byte(digits,i-6,i)
					out[#out+1] = a*1000000+b*100000+c*10000+d*1000+e*100+f*10+g-53333328
					i -= 7
				end
				if i > 0 then out[#out+1] = tonumber(string.sub(digits,1,i)) :: number end
				return out
			end
			local function encode(a: Digits): string
				local n = #a
				while n > 1 and a[n] == 0 do n -= 1 end
				if n <= 1 then return tostring(a[1] or 0) end
				local out = table.create(1+math.ceil((n-1)/4))
				out[1] = tostring(a[n])
				local i = n-1
				while i >= 4 do
					out[#out+1] = string.format("%07d%07d%07d%07d",a[i],a[i-1],a[i-2],a[i-3])
					i -= 4
				end
				for j=i,1,-1 do out[#out+1] = string.format("%07d",a[j]) end
				return table.concat(out)
			end
			local function compare(a: string, b: string): number
				if #a ~= #b then return if #a < #b then -1 else 1 end
				return if a == b then 0 elseif a < b then -1 else 1
			end
			-- Carry/borrow over a single 7-digit limb. Most increments preserve the
			-- untouched prefix as a string, avoiding full limb decode/encode.
			local function offsetSmall(a: string, delta: number): string
				local stop = #a
				local parts = {}
				while stop > 0 and delta ~= 0 do
					local first = math.max(1, stop - WIDTH + 1)
					local v = (tonumber(string.sub(a, first, stop)) :: number) + delta
					if first == 1 then
						assert(v >= 0, "Exact internal offset underflow")
						parts[#parts+1] = string.format("%.0f", v)
						stop, delta = 0, 0
					else
						delta = if v >= BASE then 1 elseif v < 0 then -1 else 0
						parts[#parts+1] = string.format("%07d", v - delta * BASE)
						stop = first - 1
					end
				end
				local out = table.create(#parts + 1)
				out[1] = string.sub(a, 1, stop)
				for i = #parts, 1, -1 do out[#out+1] = parts[i] end
				return strip(table.concat(out))
			end
			local function add(a: string, b: string): string
				if #a < #b then a,b=b,a end
				if #a <= 14 then return string.format("%.0f", (tonumber(a) :: number) + (tonumber(b) :: number)) end
				if #b <= WIDTH then return offsetSmall(a, tonumber(b) :: number) end
				local x, y = limbs(a), limbs(b)
				local size = math.max(#x, #y)
				local result = table.create(size + 1) :: Digits
				local carry = 0
				for i = 1, size do
					local n = (x[i] or 0) + (y[i] or 0) + carry
					carry = if n >= BASE then 1 else 0
					result[i] = n - carry * BASE
				end
				if carry ~= 0 then result[size + 1] = carry end
				return encode(result)
			end
			local function sub(a: string, b: string): string
				if a == b then return "0" end
				if #a <= 14 then return string.format("%.0f", (tonumber(a) :: number) - (tonumber(b) :: number)) end
				if #b <= WIDTH then return offsetSmall(a, -(tonumber(b) :: number)) end
				local x, y = limbs(a), limbs(b)
				local borrow = 0
				for i = 1, #x do
					local n = x[i] - (y[i] or 0) - borrow
					borrow = if n < 0 then 1 else 0
					x[i] = n + borrow * BASE
				end
				return encode(x)
			end
			local trimLimbs: (a: Digits) -> Digits
			trimLimbs = function(a: Digits): Digits
				while #a > 0 and a[#a] == 0 do a[#a] = nil :: any end
				return a
			end
			local function addLimbs(a: Digits, b: Digits): Digits
				local n = math.max(#a, #b)
				local out = table.create(n + 1) :: Digits
				local carry = 0
				for i = 1, n do
					local t = (a[i] or 0) + (b[i] or 0) + carry
					carry = if t >= BASE then 1 else 0
					out[i] = t - carry * BASE
				end
				if carry > 0 then out[n + 1] = carry end
				return trimLimbs(out)
			end
			local function subLimbs(a: Digits, b: Digits): Digits
				local borrow = 0
				for i = 1, #a do
					local t = a[i] - (b[i] or 0) - borrow
					borrow = if t < 0 then 1 else 0
					a[i] = t + borrow * BASE
				end
				assert(borrow == 0, "Exact internal limb underflow")
				return trimLimbs(a)
			end
			local function school(a: Digits, b: Digits): Digits
				if #a == 0 or #b == 0 then return {} end
				if #a > #b then a, b = b, a end
				local out = table.create(#a + #b, 0)
				-- Up to 64 products per column plus carry stay below 2^53.
				if #a <= 64 then
					if a == b then
						-- The off-diagonal terms occur twice in a square.
						for i=1,#a do
							local ai = a[i]
							out[i+i-1] += ai*ai
							local twice = ai+ai
							for j=i+1,#a do out[i+j-1] += twice*a[j] end
						end
					else
						for i=1,#a do
							local ai = a[i]
							for j=1,#b do
								local k = i+j-1
								out[k] += ai*b[j]
							end
						end
					end
					local carry = 0
					for k=1,#out do
						local total = out[k]+carry
						carry = math.floor(total/BASE)
						out[k] = total-carry*BASE
					end
					return trimLimbs(out)
				end
				for i = 1, #a do
					local ai, carry = a[i], 0
					for j = 1, #b do
						local k = i + j - 1
						local t = ai * b[j] + out[k] + carry
						carry = math.floor(t / BASE)
						out[k] = t - carry * BASE
					end
					out[i + #b] = carry
				end
				return trimLimbs(out)
			end
			local function sliceLimbs(a: Digits, first: number, last: number): Digits
				last = math.min(last, #a)
				if first > last then return {} end
				return trimLimbs(table.move(a, first, last, 1, table.create(last - first + 1) :: Digits))
			end
			local function addShift(out: Digits, a: Digits, shift: number)
				local carry = 0
				for i = 1, #a do
					local k = i + shift
					local t = out[k] + a[i] + carry
					carry = if t >= BASE then 1 else 0
					out[k] = t - carry * BASE
				end
				local k = #a + shift + 1
				while carry > 0 do
					local t = (out[k] or 0) + carry
					carry = if t >= BASE then 1 else 0
					out[k] = t - carry * BASE
					k += 1
				end
			end
			-- Balanced Karatsuba; schoolbook remains the low-overhead base case.
			local function karatsuba(a: Digits, b: Digits): Digits
				local lo, hi = math.min(#a, #b), math.max(#a, #b)
				if lo < 48 or hi > lo * 2 then return school(a, b) end
				local half = math.floor(hi / 2)
				local al, ah = sliceLimbs(a, 1, half), sliceLimbs(a, half + 1, #a)
				local bl, bh = sliceLimbs(b, 1, half), sliceLimbs(b, half + 1, #b)
				local z0, z2 = karatsuba(al, bl), karatsuba(ah, bh)
				local z1 = subLimbs(subLimbs(karatsuba(addLimbs(al, ah), addLimbs(bl, bh)), z0), z2)
				local out = table.create(#a + #b, 0)
				addShift(out, z0, 0)
				addShift(out, z1, half)
				addShift(out, z2, 2 * half)
				return trimLimbs(out)
			end
			local function mul(a: string, b: string): string
				if a == "0" or b == "0" then return "0" end
				if a == "1" then return b end
				if b == "1" then return a end
				guard(#a + #b - 1)
				-- At most 15 decimal product digits: all integer results are below 2^53.
				if #a + #b <= 15 then return tostring( (tonumber(a) :: number) * (tonumber(b) :: number)) end
				local x = limbs(a)
				local y = if a == b then x else limbs(b)
				assert(#x * #y <= WORK, "Exact multiplication work limit exceeded")
				return encode(karatsuba(x, y))
			end
			local function align(a: string, x: number, b: string, y: number): (string, string, number)
				local scale = math.max(x, y)
				guard(math.max(#a + scale - x, #b + scale - y))
				if x < scale then a ..= string.rep("0", scale - x) end
				if y < scale then b ..= string.rep("0", scale - y) end
				return a, b, scale
			end
			local function signedAdd(a: DecimalInput, b: DecimalInput, negate: boolean): string
				if type(a)=="number" and type(b)=="number" and math.abs(a)<=9007199254740991 and math.abs(b)<=9007199254740991 and a==math.floor(a) and b==math.floor(b) then
					local n = if negate then a-b else a+b
					if math.abs(n)<=9007199254740991 then return if n==0 then "0" else tostring(n) end
				end
				local sa, x, xs = parse(a)
				local sb, y, ys = parse(b)
				if negate then sb = -sb end
				if sa == 0 then return render(sb, y, ys) end
				if sb == 0 then return render(sa, x, xs) end
				local scale
				x, y, scale = align(x, xs, y, ys)
				if sa == sb then return render(sa, add(x, y), scale) end
				local c = compare(x, y)
				if c == 0 then return "0" end
				return if c > 0 then render(sa, sub(x, y), scale) else render(sb, sub(y, x), scale)
			end
			-- Normalized multi-limb long division (Knuth Algorithm D). All products
			-- are bounded by BASE^2, below the exact integer limit of binary64.
			local function mulSmall(a: Digits, d: number): Digits
				local out = table.create(#a + 1) :: Digits
				local carry = 0
				for i = 1, #a do
					local t = a[i] * d + carry
					carry = math.floor(t / BASE)
					out[i] = t - carry * BASE
				end
				if carry > 0 then out[#a + 1] = carry end
				return out
			end
			local function divSmall(a: Digits, d: number): (Digits, number)
				local r = 0
				for i = #a, 1, -1 do
					local t = r * BASE + a[i]
					local q = math.floor(t / d)
					a[i], r = q, t - q * d
				end
				return trimLimbs(a), r
			end
			local function divideLimbs(x: Digits,y: Digits,quotientOnly: boolean): (Digits,Digits)
				local n, m = #y, #x - #y
				assert((m + 1) * n <= WORK, "Exact division work limit exceeded")
				local d = math.floor(BASE / (y[n] + 1))
				local u, v = mulSmall(x, d), mulSmall(y, d)
				u[m + n + 1] = u[m + n + 1] or 0
				local q = table.create(m + 1, 0)
				local vn, vn1 = v[n], v[n - 1]
				for j = m, 0, -1 do
					local top = u[j + n + 1] * BASE + u[j + n]
					local digit = math.min(BASE - 1, math.floor(top / vn))
					local rhat = top - digit * vn
					while rhat < BASE and digit * vn1 > rhat * BASE + u[j + n - 1] do
						digit -= 1
						rhat += vn
					end
					local borrow = 0
					for i = 1, n do
						local p = digit * v[i] + borrow
						borrow = math.floor(p / BASE)
						local t = u[j + i] - (p - borrow * BASE)
						if t < 0 then t += BASE; borrow += 1 end
						u[j + i] = t
					end
					local topAfter = u[j + n + 1] - borrow
					if topAfter < 0 then
						digit -= 1
						local carry = 0
						for i = 1, n do
							local t = u[j + i] + v[i] + carry
							carry = if t >= BASE then 1 else 0
							u[j + i] = t - carry * BASE
						end
						topAfter += carry
					end
					u[j + n + 1] = topAfter
					q[j + 1] = digit
				end
				if quotientOnly then return trimLimbs(q),u end
				-- Reuse normalized dividend storage for the remainder.
				for i=#u,n+1,-1 do u[i] = nil :: any end
				local remainder,residue = divSmall(u,d)
				assert(residue == 0, "Exact internal division normalization")
				return trimLimbs(q),remainder
			end
			local function divide(a: string, b: string, zeroOnly: boolean?): (string, string)
				assert(b ~= "0", "Exact division by zero")
				if b == "1" then return a, "0" end
				if compare(a, b) < 0 then return "0", a end
				if #a <= 14 then
					local x,y = tonumber(a) :: number,tonumber(b) :: number
					local rem = math.fmod(x,y)
					local q = math.floor((x-rem)/y + 0.5)
					return tostring(q),tostring(rem)
				end
				local x, y = limbs(a), limbs(b)
				if #y == 1 then
					local q, r = divSmall(x, y[1])
					return encode(q), tostring(r)
				end
				if zeroOnly then
					-- The normalized remainder vanishes iff the true remainder vanishes.
					local q,r = divideLimbs(x,y,true)
					for i=1,#y do
						if r[i] ~= 0 then return encode(q),"1" end
					end
					return encode(q),"0"
				end
				local q,r = divideLimbs(x,y,false)
				return encode(q),encode(r)
			end
			-- Integer Newton iteration on a decimal-scaled radicand. Truncation of
			-- digits beyond the requested scale cannot alter the floor square root.
			function Exact.sqrt(a: DecimalInput, places: number?): (string, boolean)
				local sign, x, scale = parse(a)
				assert(sign >= 0, "Exact square root of negative value")
				local p = if places == nil then 34 else places
				assert(type(p) == "number" and p >= 0 and p < LIMIT and p == math.floor(p), "Invalid exact root precision")
				if sign == 0 then return "0", true end
				local shift = 2 * p - scale
				local lost = false
				if shift >= 0 then
					guard(#x + shift)
					x ..= string.rep("0", shift)
				else
					local keep = #x + shift
					if keep <= 0 then return "0", false end
					lost = string.find(x, "[1-9]", keep + 1) ~= nil
					x = string.sub(x, 1, keep)
				end
				if #x <= 14 then
					local n = tonumber(x) :: number
					local q = math.floor(math.sqrt(n))
					while (q + 1) * (q + 1) <= n do q += 1 end
					while q * q > n do q -= 1 end
					return render(1,tostring(q),p), not lost and q*q == n
				else
					-- Bound the omitted decimal tail by one unit of the prefix.
					local head = 14-#x%2
					local prefix = tonumber(string.sub(x,1,head)) :: number
					local zeros = (#x-head)/2
					local extra = math.min(7,zeros)
					local upper = math.floor(math.sqrt(prefix+1)*10^extra)+1
					local g = limbs(tostring(upper)..string.rep("0",zeros-extra))
					local dividend = limbs(x)
					local steps = 0
					while true do
						steps += 1
						assert(steps <= 64, "Exact square root work limit exceeded")
						local quotient,remainder = divideLimbs(dividend,g,true)
						local smaller = #quotient < #g
						if #quotient == #g then
							for i=#g,1,-1 do
								if quotient[i] ~= g[i] then
									smaller = quotient[i] < g[i]
									break
								end
							end
						end
						if not smaller then
							-- At convergence x is a perfect square iff x/g == g with zero remainder.
							local exact = not lost and #quotient == #g
							if exact then
								for i=1,#g do
									if quotient[i] ~= g[i] or remainder[i] ~= 0 then exact = false; break end
								end
							end
							return render(1,encode(g),p),exact
						end
						-- The quotient is disposable. Reuse its storage for the Newton mean.
						local carry = 0
						for i=1,#g do
							local total = (quotient[i] or 0)+g[i]+carry
							carry = if total >= BASE then 1 else 0
							quotient[i] = total-carry*BASE
						end
						if carry > 0 then quotient[#g+1] = carry end
						g = divSmall(quotient,2)
					end
				end
			end
			function Exact.new(value: DecimalInput): string return render(parse(value)) end
			function Exact.add(a: DecimalInput, b: DecimalInput): string return signedAdd(a, b, false) end
			function Exact.sub(a: DecimalInput, b: DecimalInput): string return signedAdd(a, b, true) end
			function Exact.neg(a: DecimalInput): string
				local sign, digits, scale = parse(a)
				return render(-sign, digits, scale)
			end
			function Exact.abs(a: DecimalInput): string
				local _, digits, scale = parse(a)
				return render(1, digits, scale)
			end
			function Exact.cmp(a: DecimalInput, b: DecimalInput): number
				if type(a)=="number" and type(b)=="number" and math.abs(a)<=9007199254740991 and math.abs(b)<=9007199254740991 and a==math.floor(a) and b==math.floor(b) then return math.sign(a-b) end
				local sa, x, xs = parse(a)
				local sb, y, ys = parse(b)
				if sa ~= sb then return if sa < sb then -1 else 1 end
				if sa == 0 then return 0 end
				local dx, dy = #x - xs, #y - ys
				if dx ~= dy then return if dx < dy then -sa else sa end
				x, y = align(x, xs, y, ys)
				return sa * compare(x, y)
			end
			function Exact.eq(a: DecimalInput, b: DecimalInput): boolean return Exact.cmp(a, b) == 0 end
			function Exact.mul(a: DecimalInput, b: DecimalInput): string
				if type(a)=="number" and type(b)=="number" and math.abs(a)<=9007199254740991 and math.abs(b)<=9007199254740991 and a==math.floor(a) and b==math.floor(b) then
					local n = a*b
					if math.abs(n)<=9007199254740991 then return if n==0 then "0" else tostring(n) end
				end
				if type(a) == "string" and type(b) == "string" and #a+#b <= 15 and string.match(a,"^[1-9]%d*$") and string.match(b,"^[1-9]%d*$") then return tostring((tonumber(a) :: number)*(tonumber(b) :: number)) end
				local key: string? = nil
				if type(a)=="string" and type(b)=="string" and #a+#b>=96 then
					local result,k = lookup(a,b)
					if result then return result end
					key = k
				end
				local sa, x, xs = parse(a)
				local sb, y, ys = parse(b)
				if sa == 0 or sb == 0 then return "0" end
				local out = render(sa * sb, mul(x, y), xs + ys)
				if key then admit(key,out) end
				return out
			end
			-- Truncation toward zero, with an explicit exactness result.
			local function decimalDivide(a: DecimalInput, b: DecimalInput, places: number?, mode: string): (string, boolean)
				local sa, x, xs = parse(a)
				local sb, y, ys = parse(b)
				assert(sb ~= 0, "Exact division by zero")
				local p = if places == nil then 34 else places
				assert(type(p) == "number" and p >= 0 and p < LIMIT and p == math.floor(p), "Invalid exact division precision")
				if sa == 0 then return "0", true end
				-- No need to append requested precision zeros to an already terminating
				-- quotient by a power of ten. This also avoids a false resource rejection.
				if y == "1" and xs - ys <= p then
					local scale = xs - ys
					if scale < 0 then guard(#x - scale); x ..= string.rep("0", -scale); scale = 0 end
					return render(sa * sb, x, scale), true
				end
				local shift = p + ys - xs
				if shift >= 0 then guard(#x + shift); x ..= string.rep("0", shift)
				else guard(#y - shift); y ..= string.rep("0", -shift) end
				local q, r = divide(x, y, mode=="towardZero")
				if r ~= "0" then
					local sign = sa * sb
					local up = mode == "floor" and sign < 0 or mode == "ceil" and sign > 0
					if mode == "halfEven" or mode == "halfUp" then
						local c = compare(add(r, r), y)
						up = c > 0 or (c == 0 and (mode == "halfUp" or (string.byte(q, #q) - 48) % 2 == 1))
					end
					if up then q = add(q, "1") end
				end
				return render(sa * sb, q, p), r == "0"
			end
			function Exact.div(a: DecimalInput, b: DecimalInput, places: number?): (string, boolean)
				return decimalDivide(a, b, places, "towardZero")
			end
			function Exact.divRounded(a: DecimalInput, b: DecimalInput, places: number?, mode: string?): (string, boolean)
				local rounding = mode or "halfEven"
				assert(rounding == "towardZero" or rounding == "floor" or rounding == "ceil" or rounding == "halfEven" or rounding == "halfUp", "Invalid rounding mode")
				return decimalDivide(a, b, places, rounding)
			end
			function Exact.divmod(a: DecimalInput, b: DecimalInput): (string, string)
				local sa, x, xs = parse(a)
				local sb, y, ys = parse(b)
				assert(sb ~= 0, "Exact division by zero")
				if sa == 0 then return "0", "0" end
				local scale
				x, y, scale = align(x, xs, y, ys)
				local q: string, r: string = divide(x, y)
				if sa ~= sb and r ~= "0" then q, r = add(q, "1"), (sub(y, r)) end
				return render(sa * sb, q, 0), render(sb, r, scale)
			end
			function Exact.mod(a: DecimalInput, b: DecimalInput): string
				local _, r = Exact.divmod(a, b)
				return r
			end
			function Exact.rem(a: DecimalInput, b: DecimalInput): string
				local sa, x, xs = parse(a)
				local sb, y, ys = parse(b)
				assert(sb ~= 0, "Exact division by zero")
				if sa == 0 then return "0" end
				local scale
				x, y, scale = align(x, xs, y, ys)
				local _, r = divide(x, y)
				return render(sa, r, scale)
			end
			function Exact.pow(a: DecimalInput, exponent: number): string
				assert(type(exponent) == "number" and exponent >= 0 and exponent <= 1000000 and exponent == math.floor(exponent), "Expected bounded nonnegative integer exponent")
				local result, factor = "1", Exact.new(a)
				if exponent == 0 then return result end
				if exponent == 1 then return factor end
				if exponent == 2 then return Exact.mul(factor,factor) end
				while exponent > 0 do
					if exponent % 2 == 1 then result = Exact.mul(result, factor) end
					exponent = math.floor(exponent / 2)
					if exponent > 0 then factor = Exact.mul(factor, factor) end
				end
				return result
			end
			-- Convert the actual IEEE-754 binary64 value, not its shortest display
			-- decimal. frexp extracts the exact 53-bit significand.
			function Exact.fromBinary64(value: number): string
				assert(type(value) == "number" and value == value and math.abs(value) < math.huge, "Expected finite binary64 number")
				if value == 0 then return "0" end
				local m,e = math.frexp(math.abs(value))
				local coefficient = m * 9007199254740992
				e -= 53
				while coefficient % 2 == 0 and e < 0 do
					coefficient *= 0.5
					e += 1
				end
				local digits = string.format("%.0f",coefficient)
				if e >= 0 then return render(if value < 0 then -1 else 1,mul(digits,Exact.pow(2,e)),0) end
				return render(if value < 0 then -1 else 1,mul(digits,Exact.pow(5,-e)),-e)
			end
			function Exact.quantize(value: DecimalInput, places: number, mode: string?): (string, boolean)
				return Exact.divRounded(value,1,places,mode)
			end
			function Exact.fma(a: DecimalInput,b: DecimalInput,c: DecimalInput): string
				return Exact.add(Exact.mul(a,b),c)
			end
			function Exact.factorial(n: number): string
				assert(type(n) == "number" and n >= 0 and n <= 10000 and n == math.floor(n),"Expected bounded nonnegative integer")
				local value: Digits = {1}
				for i=2,n do
					local carry = 0
					for j=1,#value do
						local t = value[j]*i+carry
						carry = math.floor(t/BASE)
						value[j] = t-carry*BASE
					end
					if carry > 0 then value[#value+1] = carry end
					guard((#value-1)*WIDTH+1)
				end
				local result = encode(value)
				guard(#result)
				return result
			end
			function Exact.sum(values: {DecimalInput}): string
				if #values == 0 then return "0" end
				if #values == 1 then return Exact.new(values[1]) end
				local result = Exact.add(values[1],values[2])
				for i = 3, #values do result = Exact.add(result, values[i]) end
				return result
			end
			function Exact.product(values: {DecimalInput}): string
				if #values == 0 then return "1" end
				if #values == 1 then return Exact.new(values[1]) end
				local result = Exact.mul(values[1],values[2])
				for i = 3, #values do result = Exact.mul(result, values[i]) end
				return result
			end

			-- Canonical immutable rationals. Numerator/denominator are signed integer
			-- strings, denominator strictly positive. Cross-cancellation limits growth.
			local Rational = {}
			local issued = setmetatable({} :: {[any]: boolean}, {__mode="ks"})
			type Fraction = {Numerator: string, Denominator: string}
			type RationalInput = DecimalInput | Fraction
			Rational.VERSION = 1
			local function gcd(a: string, b: string): string
				if #a <= 15 and #b <= 15 then
					local x,y = tonumber(a) :: number,tonumber(b) :: number
					while y ~= 0 do x,y = y,math.fmod(x,y) end
					return tostring(x)
				end
				local steps = 0
				while b ~= "0" do
					steps += 1
					assert(steps <= 20000, "Rational GCD work limit exceeded")
					local _, r = divide(a, b)
					a, b = b, r
				end
				return a
			end
			local intQuotient: (a: string, b: string) -> string
			intQuotient = function(a: string, b: string): string
				if b == "1" then return a end
				if a == b and a ~= "0" then return "1" end
				local q, r = divide(a, b)
				assert(r == "0", "Internal nonintegral quotient")
				return q
			end
			function Exact.gcd(a: DecimalInput, b: DecimalInput): string
				if type(a) == "string" and type(b) == "string" and #a <= 15 and #b <= 15 and string.match(a,"^%d+$") and string.match(b,"^%d+$") then return gcd(a,b) end
				local _, x, xs = parse(a)
				local _, y, ys = parse(b)
				assert(xs == 0 and ys == 0, "Exact GCD requires integers")
				return gcd(x, y)
			end
			function Exact.lcm(a: DecimalInput, b: DecimalInput): string
				local _, x, xs = parse(a)
				local _, y, ys = parse(b)
				assert(xs == 0 and ys == 0, "Exact LCM requires integers")
				if x == "0" or y == "0" then return "0" end
				local result = mul(intQuotient(x, gcd(x, y)), y)
				guard(#result)
				return result
			end
			local function fraction(n: string, d: string, sign: number, reduced: boolean?): Fraction
				assert(d ~= "0", "Rational division by zero")
				if n == "0" then d = "1" elseif not reduced and d ~= "1" then
					local g = gcd(n, d)
					if g ~= "1" then n, d = intQuotient(n, g), (intQuotient(d, g)) end
				end
				guard(math.max(#n, #d))
				local out = table.freeze({Numerator = if sign < 0 and n ~= "0" then "-" .. n else n, Denominator = d})
				issued[out] = true
				return out :: Fraction
			end
			local read: (v: RationalInput) -> Fraction
			read = function(v: RationalInput): Fraction
				if type(v) == "table" then
					assert(issued[v] == true, "Expected ApexNum rational")
					return v
				end
				return Rational.new(v)
			end
			function Rational.new(n: DecimalInput, d: DecimalInput?): Fraction
				if type(n) == "string" then assert(#n <= 2*LIMIT+65,"Invalid rational input length") end
				if type(n) == "string" and d == nil then
					local slash = string.find(n, "/", 1, true)
					if slash then n, d = string.sub(n, 1, slash - 1), string.sub(n, slash + 1) end
				end
				local sn, x, xs = parse(n)
				local sd, y, ys = parse(if d == nil then 1 else d)
				assert(sd ~= 0, "Rational division by zero")
				if sn == 0 then return fraction("0", "1", 0) end
				x, y = align(x, xs, y, ys)
				return fraction(x, y, sn * sd)
			end
			local function addRatio(a: RationalInput, b: RationalInput, negate: boolean): Fraction
				local x, y = read(a), read(b)
				local g = gcd(x.Denominator, y.Denominator)
				local dx, dy = intQuotient(x.Denominator, g), intQuotient(y.Denominator, g)
				-- Products of two seven-digit integers and their sum fit exactly in f64.
				if #x.Numerator <= 7 and #y.Numerator <= 7 and #x.Denominator <= 7 and #y.Denominator <= 7 then
					local left = (tonumber(x.Numerator) :: number)*(tonumber(dy) :: number)
					local right = (tonumber(y.Numerator) :: number)*(tonumber(dx) :: number)
					local n = if negate then left-right else left+right
					return fraction(tostring(math.abs(n)),mul(dx,y.Denominator),if n < 0 then -1 else 1)
				end
				local left, right = Exact.mul(x.Numerator, dy), Exact.mul(y.Numerator, dx)
				local sum = if negate then Exact.sub(left, right) else Exact.add(left, right)
				return Rational.new(sum, Exact.mul(dx, y.Denominator))
			end
			function Rational.add(a: RationalInput, b: RationalInput): Fraction return addRatio(a, b, false) end
			function Rational.sub(a: RationalInput, b: RationalInput): Fraction return addRatio(a, b, true) end
			local function productRatio(a: RationalInput, b: RationalInput, inverse: boolean): Fraction
				local x, y = read(a), read(b)
				local sn, xn = parse(x.Numerator)
				local sy, yn = parse(y.Numerator)
				local xd: string, yd: string = x.Denominator, y.Denominator
				if inverse then
					assert(sy ~= 0, "Rational division by zero")
					yn, yd = yd, yn
				end
				if sn == 0 or sy == 0 then return fraction("0", "1", 0) end
				local g1, g2 = gcd(xn, yd), gcd(yn, xd)
				xn, yd = intQuotient(xn, g1), (intQuotient(yd, g1))
				yn, xd = intQuotient(yn, g2), (intQuotient(xd, g2))
				return fraction(mul(xn, yn), mul(xd, yd), sn * sy,true)
			end
			function Rational.mul(a: RationalInput, b: RationalInput): Fraction return productRatio(a, b, false) end
			function Rational.div(a: RationalInput, b: RationalInput): Fraction return productRatio(a, b, true) end
			function Rational.cmp(a: RationalInput, b: RationalInput): number
				local x, y = read(a), read(b)
				if #x.Numerator <= 7 and #y.Numerator <= 7 and #x.Denominator <= 7 and #y.Denominator <= 7 then
					local lhs = (tonumber(x.Numerator) :: number)*(tonumber(y.Denominator) :: number)
					local rhs = (tonumber(y.Numerator) :: number)*(tonumber(x.Denominator) :: number)
					return if lhs < rhs then -1 elseif lhs > rhs then 1 else 0
				end
				if x.Denominator == y.Denominator then return Exact.cmp(x.Numerator, y.Numerator) end
				local g = gcd(x.Denominator, y.Denominator)
				return Exact.cmp(Exact.mul(x.Numerator, intQuotient(y.Denominator, g)), Exact.mul(y.Numerator, intQuotient(x.Denominator, g)))
			end
			function Rational.eq(a: RationalInput, b: RationalInput): boolean
				local x, y = read(a), read(b)
				return x.Numerator == y.Numerator and x.Denominator == y.Denominator
			end
			function Rational.toString(a: RationalInput): string
				local x = read(a)
				return x.Numerator .. "/" .. x.Denominator
			end
			function Rational.toDecimal(a: RationalInput, places: number?, mode: string?): (string, boolean)
				local x = read(a)
				return Exact.divRounded(x.Numerator, x.Denominator, places, mode)
			end
			return table.freeze({Exact=table.freeze(Exact),Rational=table.freeze(Rational),Cache=cache})
		end
		local default = installExact(10000)
		ApexNum.precision = installExact
		ApexNum.Exact,ApexNum.Rational,ApexNum.Cache = default.Exact,default.Rational,default.Cache
	end

end

-- Compact
do
	local COORD_1 = slot_COORD_1
	local EMPTY_COORD = slot_EMPTY_COORD
	local EXP_LIMIT = slot_EXP_LIMIT
	local FLAG_APPROXIMATE = slot_FLAG_APPROXIMATE
	local LOG10_EXP_LIMIT = slot_LOG10_EXP_LIMIT
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local VALID_FLAG_MASK = slot_VALID_FLAG_MASK
	local VALUE_MT = slot_VALUE_MT
	local coerce = slot_coerce
	local isApexValue = slot_isApexValue
	local __k_exactProduct = slot_k_exactProduct
	local makeRawTrusted = slot_makeRawTrusted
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

end

-- Bowers
do
	local EXP_LIMIT = slot_EXP_LIMIT
	local FLAG_APPROXIMATE = slot_FLAG_APPROXIMATE
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local R = slot_R
	local VALUE_TOKEN = slot_VALUE_TOKEN
	local coerce = slot_coerce
	local fromNumber = slot_fromNumber
	local hasHyperTrusted = slot_hasHyperTrusted
	local isNan = slot_isNan
	local isApexValue = slot_isApexValue
	local isNestedHyperValue = slot_isNestedHyperValue
	local __k_compactIntegerForMeta = slot_k_compactIntegerForMeta
	local __k_parseString = slot_k_parseString
	local __k_smallTower = slot_k_smallTower
	local limbCache = slot_limbCache
	local makeNaN = slot_makeNaN
	local policy = slot_policy
	local sanitizeFormatBudget = slot_sanitizeFormatBudget
	local trim = slot_trim
	local withApprox = slot_withApprox
	local compactIntegerForMeta = __k_compactIntegerForMeta
	local parseString = __k_parseString
	local smallTower = __k_smallTower
	-- Linear Bowers rows have independent symbolic storage. A row is never a numeric score.
	do
		local B: any = {}
		local exactRow,exactText,exactReason = nil :: Row?,nil :: string?,nil :: string?
		local priorExactRow,priorExactText,priorExactReason = nil :: Row?,nil :: string?,nil :: string?
		local towerRow,towerRank,towerHeight = nil :: Row?,nil :: string?,nil :: string?
		local priorTowerRow,priorTowerRank,priorTowerHeight = nil :: Row?,nil :: string?,nil :: string?
		local lastLabel,lastRow = "",nil :: any
		type Certified = {Base:string,Height:string,Rank:string}
		local certifiedRow,priorCertifiedRow=nil :: Row?,nil :: Row?
		local certifiedTuple,priorCertifiedTuple=nil :: Certified?,nil :: Certified?
		local termRow,termIndex,termDigits,termExponent,termReason=nil :: Row?,0,nil :: string?,nil :: number?,nil :: string?
		local priorTermRow,priorTermIndex,priorTermDigits,priorTermExponent,priorTermReason=nil :: Row?,0,nil :: string?,nil :: number?,nil :: string?
		local rows: any = setmetatable({}, {__mode="ks"})
		-- Two compact immutable rows suffice for alternating parser/comparison calls.
		local priorText,priorRow,priorLimit = "",nil :: any,nil :: number?
		local memoText: {string} = table.create(16) :: {string}
		local memoRows: {[string]: Row} = {}
		local memoSlot = 0
		local memoEnabled = false
		local memoLimit: number? = nil
		local memoEpoch = -1
		local parsedText,parsedRow,parsedLimit,parsedEpoch = "",nil :: any,nil :: number?,-1
		function R.clearRows()
			R.unresolved,R.unresolvedLimit = nil,nil
			exactRow,exactText,exactReason = nil,nil,nil
			priorExactRow,priorExactText,priorExactReason = nil,nil,nil
			towerRow,towerRank,towerHeight = nil,nil,nil
			priorTowerRow,priorTowerRank,priorTowerHeight = nil,nil,nil
			termRow,termIndex,termDigits,termExponent,termReason=nil,0,nil,nil,nil
			priorTermRow,priorTermIndex,priorTermDigits,priorTermExponent,priorTermReason=nil,0,nil,nil,nil
			lastRow,lastLabel = nil,""
			certifiedRow,priorCertifiedRow,certifiedTuple,priorCertifiedTuple=nil,nil,nil,nil
			parsedText,parsedRow,parsedLimit,parsedEpoch = "",nil,nil,-1
			priorText,priorRow,priorLimit = "",nil,nil
			table.clear(memoText);table.clear(memoRows);memoSlot=0;memoEpoch=-1
			R.textRow,R.rowString,R.wireRow,R.wirePayload,R.wireKey,R.wireRevision = nil,nil,nil,nil,nil,nil
			R.clearEvaluation()
		end
		-- Only extended rows need a parallel spelling map. Zero privately marks
		-- a positive coordinate outside the safe integer range.
		local powers: any = setmetatable({}, {__mode="ks"})
		-- 0 is private and means that safe-integer reduction was inconclusive.
		local function safePower(base: number,e: number): number
			if base == 1 then return 1 end
			if base == 0 or e == 0 or e > 52 then return 0 end
			local product = 1
			while e > 0 do
				if e%2 == 1 then product *= base end
				if product > MAX_SAFE_INTEGER then return 0 end
				e = floor(e/2)
				if e > 0 then base *= base end
			end
			return product
		end
		-- Exact reduction is opt-in. Small operands stay native. Large results use
		-- decimal strings and a shared work allowance per expression.
		local function certifiedPower(b: any,h: any,ctx: any): any
			if b==1 or h==1 then return b end
			if b==0 or h==0 or type(h)~="number" or h>33219 then return 0 end
			if type(b)=="number" then
				local n = safePower(b,h)
				if n~=0 then return n end
			end
			local digits = tostring_(b)
			if (#digits-1)*h>=10000 then return 0 end
			ctx.left -= min(10000,#digits*h)
			if ctx.left<0 then return 0 end
			if b==10 and h<10000 then return "1"..string.rep("0",h) end
			local ok,v = pcall(ApexNum.Exact.pow,digits,h)
			return if ok and #v<=10000 then v else 0
		end
		local function certifiedArrow(b: any,h: any,r: any,ctx: any): any
			if b==1 or h==1 then return b end
			if b==2 and h==2 then return 4 end
			if b==0 or h==0 or r==0 then return 0 end
			if r==1 then return certifiedPower(b,h,ctx) end
			if r==3 and b==2 and h==3 then return 65536 end
			if r==3 and h==2 then r,h = 2,b end
			if r~=2 or type(h)~="number" or h>5 then return 0 end
			local value = b
			for _=2,h do
				value = certifiedPower(b,value,ctx)
				if value==0 then break end
			end
			return value
		end
		-- Safe integer reduction for a contiguous run of carets (Knuth arrows).
		-- Zero is unresolved, never a represented numerical coordinate.
		local function safeArrow(b: number,h: number,r: number): number
			if b==1 or h==1 then return b end
			if b==2 and h==2 then return 4 end
			if b==0 or h==0 or r==0 then return 0 end
			if r==1 then return safePower(b,h) end
			if r==2 then return smallTower(b,h) or 0 end
			if r==3 and b==2 and h==3 then return 65536 end
			if r==3 and b==3 and h==2 then return 7625597484987 end
			return 0
		end
		local function nestedValue(f: any,ctx: any): any
			local b,h,r = f[1],f[2],f[3]
			if b == 1 or not h or h == 1 then return b end
			if b == 2 and (h == 2 or f.active > 3) then return 4 end
			if f.active > 3 or b == 0 or h == 0 then return 0 end
			if ctx then return certifiedArrow(b,h,r or 1,ctx) end
			return safeArrow(b,h,r or 1)
		end
		-- Only the outer row stores spelling. Inner frames keep the first three
		-- coordinates and last active index without copying nested substrings.
		local restoreFrame: (any,any)->any
		restoreFrame = function(f: any, saved: any): any
			if type(saved) == "table" then return saved end
			f[1],f[2],f[3] = saved or nil,nil,nil
			f.n = if saved == false then 0 else 1
			f.active = if saved == 1 then 0 else f.n
			f.group = false
			return f
		end
		local function nestedRow(text: string,limit: number,ctx: any?): (Row?,string?)
			local runs: {number} = {}
			local labels: any = {}
			local stack: any = {}
			local f: any = {start=2,n=0,active=0}
			local pos,depth,work,k = 2,1,0,0
			local atom: any = nil
			while pos <= #text do
				local c = sbyte(text,pos)
				if atom == nil then
					work += 1
					if work > 262144 then return nil,"resource-limit" end
					if c == 123 or c == 40 then
						if depth >= 65536 then return nil,"resource-limit" end
						-- A simple inner prefix needs one stack slot. Reuse its frame for the child.
						if depth > 1 and not f.chain and not f.group and f.n <= 1 then
							stack[depth] = if f.n == 0 then false else f[1]
							f[1],f.n,f.active,f.group = nil,0,0,c==40
						else
							stack[depth] = f
							f = {n=0,active=0,group=c==40}
						end
						depth += 1
						pos += 1
					elseif c >= 49 and c <= 57 then
						local first = pos
						repeat pos += 1 until pos > #text or sbyte(text,pos)<48 or sbyte(text,pos)>57
						if pos-first > 10000 then return nil,"resource-limit" end
						local n = if pos-first > 16 then 0 else assert(tonumber_(ssub(text,first,pos-1)))
						atom = if n>0 and n<=MAX_SAFE_INTEGER then n elseif ctx then ssub(text,first,pos-1) else 0
					else return nil,nil end
				elseif c == 94 then
					if not f.chain then f.chain = {} end
					local first = pos
					repeat pos += 1 until pos > #text or sbyte(text,pos)~=94
					-- The contiguous token's rank is its length. Store the rank
					-- once rather than allocating a coordinate per caret.
					table.insert(f.chain,atom)
					table.insert(f.chain,pos-first)
					atom = nil
				else
					local v: any = atom
					if f.chain then
						for i=#f.chain-1,1,-2 do
							local rank=f.chain[i+1]
							-- An exponent certificate is valid only for one caret,
							-- not for a higher hyperoperation.
							if ctx and depth==1 and i==1 and rank==1 and f.chain[i]==10 and type(v)=="number" and v>=10000 and v<=1e10 then ctx.exponent = v end
							v = if ctx then certifiedArrow(f.chain[i],v,rank,ctx) else safeArrow(f.chain[i],v,rank)
						end
						f.chain = nil
					end
					if f.group then
						if c~=41 then return nil,nil end
						atom = v
						depth -= 1
						f = restoreFrame(f,stack[depth])
						pos += 1
						continue
					end
					local last,count = pos-1,1
					if c == 42 then
						if depth==1 then f.hasRuns = true end
						pos += 1
						local first = pos
						while pos <= #text and sbyte(text,pos)>=48 and sbyte(text,pos)<=57 do pos += 1 end
						if pos==first or sbyte(text,first)==48 or pos>#text then return nil,nil end
						if pos-first>16 then return nil,"resource-limit" end
						count = assert(tonumber_(ssub(text,first,pos-1)))
						c = sbyte(text,pos)
					end
					if c~=44 and c~=125 then return nil,nil end
					if count > limit-f.n then return nil,"resource-limit" end
					for i=f.n+1,min(3,f.n+count) do f[i] = v end
					f.n += count
					if v ~= 1 then f.active = f.n end
					if depth == 1 and ctx then
						ctx.value = v
						return nil,nil
					end
					if depth == 1 then
						local field = ssub(text,f.start,last)
						local label = if sfind(field,"^",1,true) or sbyte(field,1)==123 or sbyte(field,1)==40 or v==0 then field else nil
						if k==0 or runs[k-1]~=v or labels[k-1]~=label then
							k += 2
							if k > 2*R.maxRuns then return nil,"resource-limit" end
							runs[k-1],labels[k-1] = v,label
						end
						runs[k] = f.n
					end
					pos += 1
					if c == 44 then
						if depth == 1 then f.start = pos end
						atom = nil
					elseif depth == 1 then
						if pos ~= #text+1 then return nil,nil end
						local row = table.freeze({Length=f.n :: number,Runs=k/2})
						-- With no outer counts or merged fields, this is already canonical.
						if #text<=128 and not f.hasRuns and f.n==k/2 then labels.text = text end
						rows[row],powers[row] = table.freeze(runs),table.freeze(labels)
						return row :: Row,nil
					else
						atom = nestedValue(f,ctx)
						depth -= 1
						f = restoreFrame(f,stack[depth])
					end
				end
			end
			return nil,nil
		end
		function R.sameRow(a: Row,b: Row): boolean
			if a == b then return true end
			if a.Length ~= b.Length or a.Runs ~= b.Runs then return false end
			local x,y = rows[a],rows[b]
			local p,q = powers[a],powers[b]
			if (p==nil) ~= (q==nil) then return false end
			for j=1,#x,2 do
				if x[j] ~= y[j] or x[j+1] ~= y[j+1] or (p and p[j]~=q[j]) then return false end
			end
			return true
		end
		local function parseRow(text: string, budget: number?): (Row?,string?)
			if type(text)~="string" then return nil,nil end
			if #text>1048576 then return nil,"resource-limit" end
			if sfind(text,"%s") then
				if sfind(text,"%d%s+%d") or sfind(text,"%^%s+%^") then return nil,nil end
				text = string.gsub(text,"%s+","")
			end
			if sbyte(text,1)~=123 or sbyte(text,-1)~=125 then return nil,nil end
			-- Bowers two-dimensional special case {a,b [2] 2} reduces to b copies of a.
			if #text<=96 and string.find(text,"[",1,true) then
				local a,b = string.match(text,"^{%s*([1-9]%d*)%s*,%s*([1-9]%d*)%s*%[2%]%s*2%s*}$")
				if not a or not b or #a>16 or #b>16 or assert(tonumber(b))<3 then return nil,nil end
				text = "{"..a.."*"..b.."}"
			end
			local pos,k,total = 2,0,0
			local limit = min(budget or R.cap,R.cap)
			local size=#text
			-- The common flat grammar uses one numeric scan; only the extended
			-- grammar needs stack frames, labels, substrings and patterns.
			if sfind(text,"[{^(]",2) then
				local row,reason = nestedRow(text,limit)
				if row and size<=128 then parsedText,parsedRow,parsedLimit,parsedEpoch = text,row,budget,limbCache.epoch end
				return row,reason
			end
			local runs: {number} = {}
			while pos < size do
				local c=sbyte(text,pos)
				if c<49 or c>57 then return nil,nil end
				local v=c-48
				local first=pos
				pos+=1
				c=sbyte(text,pos)
				while c>=48 and c<=57 do
					if pos-first>=16 then return nestedRow(text,limit) end
					v=v*10+(c-48)
					pos+=1
					c=sbyte(text,pos)
				end
				if v>MAX_SAFE_INTEGER then return nestedRow(text,limit) end
				local n=1
				if c==42 then
					pos+=1
					c=sbyte(text,pos)
					if c<49 or c>57 then return nil,nil end
					n=c-48
					first=pos
					pos+=1
					c=sbyte(text,pos)
					while c>=48 and c<=57 do
						if pos-first>=16 then return nil,"resource-limit" end
						n=n*10+(c-48)
						pos+=1
						c=sbyte(text,pos)
					end
				end
				if c~=44 and (c~=125 or pos~=size) then return nil,nil end
				if n>limit-total then return nil,"resource-limit" end
				if k==0 or runs[k-1]~=v then
					k+=2
					if k>2*R.maxRuns then return nil,"resource-limit" end
					runs[k-1]=v
				end
				total+=n
				runs[k]=total
				if c==125 then break end
				pos+=1
				if pos==size then return nil,nil end
			end
			if #runs == 0 then return nil,nil end
			local row = table.freeze({Length=runs[#runs],Runs=#runs/2})
			rows[row] = table.freeze(runs)
			if #text <= 128 then
				parsedText,parsedRow,parsedLimit,parsedEpoch = text,row,budget,limbCache.epoch
			end
			return row :: Row,nil
		end
		function B.setParseMemoEnabled(enabled: boolean): boolean
			assert(type(enabled) == "boolean","boolean required")
			local previous = memoEnabled
			if previous ~= enabled then
				memoEnabled = enabled
				table.clear(memoText);table.clear(memoRows);memoSlot=0;memoEpoch=-1
			end
			return previous
		end
		function B.parse(text: string)
			if parsedRow and text==parsedText and parsedLimit==policy.limit and parsedEpoch==limbCache.epoch then return parsedRow end
			if priorRow and text==priorText and priorLimit==policy.limit then return priorRow end
			local cacheable = memoEnabled and type(text) == "string" and #text <= 128
			if cacheable then
				if memoLimit ~= policy.limit or memoEpoch ~= limbCache.epoch then
					table.clear(memoText);table.clear(memoRows);memoSlot=0
					memoLimit,memoEpoch=policy.limit,limbCache.epoch
				end
				local found = memoRows[text]
				if found then return found end
			end
			local key,previous,limit = parsedText,parsedRow,parsedLimit
			local row,reason = parseRow(text,policy.limit)
			if row and parsedRow==row then priorText,priorRow,priorLimit = key,previous,limit end
			if row then
				if cacheable then
					memoSlot=memoSlot%16+1
					local evict=memoText[memoSlot]
					if evict then memoRows[evict]=nil end
					memoText[memoSlot]=text;memoRows[text]=row
				end
				return row
			end
			return nil,reason or "invalid-syntax"
		end
		-- AX1 never expands the logical row. Its physical and wire budgets still apply.
		function R.graphRow(text: string)
			if parsedRow and text == parsedText and parsedEpoch == limbCache.epoch then return parsedRow end
			local row = parseRow(text,R.cap)
			return row
		end
		local function runIndex(row,i): number?
			local t = rows[row]
			if not t or type(i) ~= "number" or i < 1 or i > t[#t] or i ~= floor(i) then return nil end
			local l,h = 1,#t/2
			while l < h do
				local m = floor((l+h)/2)
				if t[m*2] < i then l = m+1 else h = m end
			end
			return l*2-1
		end
		function B.at(row,i)
			local j = runIndex(row,i)
			if not j then return nil end
			local v = rows[row][j]
			return if v == 0 then nil else v
		end
		function B.term(row,i): string?
			local j = runIndex(row,i)
			if not j then return nil end
			local labels = powers[row]
			return (labels and labels[j]) or tostring_(rows[row][j])
		end
		local function runCountText(v: string,n: number,label: boolean,compact: boolean): string?
			if n>=4 or (label and n>1 and #v>2) then return tostring_(n) end
			if compact and n>1 then
				local count=tostring_(n)
				if #v+1+#count < (#v+1)*n-1 then return count end
			end
			return nil
		end
		local function rowTextLength(t: {number},labels: any,compact: boolean,limit: number): number
			local size=1
			for j=2,#t,2 do
				local n=t[j]-(t[j-2] or 0)
				local label=labels and labels[j-1]
				local v=label or tostring_(t[j-1])
				local count=runCountText(v,n,label~=nil,compact)
				size+=if count then #v+2+#count else (#v+1)*n
				if size>limit then return size end
			end
			return size
		end
		function B.toString(row: Row): string?
			if R.textRow and row==R.textRow then return R.rowString end
			local t = rows[row]
			if not t then return nil end
			local labels = powers[row]
			if labels and labels.text then return labels.text end
			-- Keep existing canonical bytes when they fit. Compact short runs only
			-- when the old spelling would exceed the parser's hard byte budget.
			local compact=(#t>2048 or labels~=nil) and rowTextLength(t,labels,false,1048576)>1048576
			local out = table.create(#t/2)
			for j=2,#t,2 do
				local n = t[j]-(t[j-2] or 0)
				local label=labels and labels[j-1]
				local v = label or tostring_(t[j-1])
				local count=runCountText(v,n,label~=nil,compact)
				out[j/2] = if count then v.."*"..count else v..string.rep(","..v,n-1)
			end
			local body = "{"..table.concat(out,",").."}"
			if #body<=512 then R.textRow,R.rowString = row,body end
			return body
		end
		function B.format(row: Row,width: number?): string?
			local t=rows[row]
			if not t then return nil end
			local w = sanitizeFormatBudget(width)
			if row.Runs <= w and rowTextLength(t,powers[row],false,w)<=w then
				return B.toString(row)
			end
			local label = "B"..compactIntegerForMeta(row.Length,w-1)
			return if #label <= w then label else "B..."
		end
		-- ApexNum linear convention: {a,b}=a^b and {a,b,r}=a up-arrow^r b.
		-- Strip a whole terminal run of ones without materializing it.
		local function parameters(t: {number}): (number,number,number,number)
			local n = t[#t]
			local tail = #t-1
			while n > 2 and t[tail] == 1 do
				n = max(2,t[tail-1] or 0)
				tail -= 2
			end
			local base = t[1]
			local height = if n == 1 then 1 elseif t[2] >= 2 then base else t[3]
			local rank = if n < 3 then 1 else t[tail]
			return base,height,rank,n
		end
		local function arrowValue(base: number,rank: number,height: number): (Value?,string?)
			local x = ApexNum.arrow(base,rank,height)
			if isNan(x.Mag) or x.Mag == HUGE then return nil,"unsupported-arrow" end
			return x,nil
		end
		function B.evaluate(row: Row): (Value?,string?)
			local t = rows[row]
			if not t then return nil,"invalid-row" end
			local base,height,rank,len = parameters(t)
			if base == 1 then return fromNumber(1),nil end
			if base == 0 then return nil,"symbolic-power" end
			if height == 1 then return fromNumber(base),nil end
			-- With a higher entry active, reducing entry 3 to one resets height to
			-- the base. For base two every remaining height-two reduction gives 4.
			if base == 2 and (height == 2 or len >= 4) then return fromNumber(4),nil end
			if powers[row] and table.find(t,0) then return nil,"symbolic-power" end
			if rank == 2 and len == 3 then
				local small = smallTower(base,height)
				if small then return fromNumber(small),nil end
			end
			if len <= 3 then return arrowValue(base,rank,height) end
			if len > 64 then return nil,"symbolic-length" end
			if height > 65 or rank > 65 then return nil,"step-budget" end
			local a = table.create(len) :: {number}
			local first = 1
			for j=2,#t,2 do
				local last = min(len,t[j])
				for i=first,last do a[i] = t[j-1] end
				if last == len then break end
				first = last+1
			end
			local steps = 64
			local function solve(v: {number}): (Value?,string?)
				local n = #v
				while true do
					while n > 2 and v[n] == 1 do (v :: {number?})[n] = nil; n -= 1 end
					local p = v[2]
					if p == 1 then return fromNumber(base),nil end
					if n <= 3 then return arrowValue(base,v[3] or 1,p) end
					if steps == 0 then return nil,"step-budget" end
					steps -= 1
					local k = 3
					while v[k] == 1 do k += 1 end
					local copilot = base
					if p > 2 then
						local sub = table.clone(v)
						sub[2] -= 1
						local x,reason = solve(sub)
						if not x then return nil,reason end
						if x.Flags ~= 0 or #x.Layer > 0 or #x.Rank > 0 or x.Mag > MAX_SAFE_INTEGER or x.Mag ~= floor(x.Mag) then return nil,"symbolic-copilot" end
						copilot = x.Mag
					end
					for i=2,k-2 do v[i] = base end
					v[k-1],v[k] = copilot,v[k]-1
				end
			end
			return solve(a)
		end

		-- A coordinate and the value of a whole row are different queries.
		local function certifiedTerm(row: Row,index: number): (string?,number?,string?)
			local j=runIndex(row,index)
			if not j then return nil,nil,"invalid-index" end
			local n=rows[row][j]
			if n~=0 then return tostring_(n),nil,nil end
			if row==termRow and j==termIndex then return termDigits,termExponent,termReason end
			if row==priorTermRow and j==priorTermIndex then return priorTermDigits,priorTermExponent,priorTermReason end
			local term: string=powers[row][j]
			local digits,exponent,reason=nil :: string?,nil :: number?,nil :: string?
			if string.match(term,"^%d+$") then digits=term
			else
				local ctx: any={left=40000,value=0}
				nestedRow("{"..term.."}",R.cap,ctx)
				if ctx.value~=0 then digits=tostring_(ctx.value)
				else exponent=ctx.exponent; reason=if ctx.left<0 then "work-budget" else "symbolic-term" end
			end
			if #term<=128 and (not digits or #digits<=4096) and (row==parsedRow or row==priorRow or row==R.textRow or powers[row].text~=nil) then
				priorTermRow,priorTermIndex,priorTermDigits,priorTermExponent,priorTermReason=termRow,termIndex,termDigits,termExponent,termReason
				termRow,termIndex,termDigits,termExponent,termReason=row,j,digits,exponent,reason
			end
			return digits,exponent,reason
		end
		function B.exactTerm(row: Row,index: number): (string?,string?)
			local digits,_,reason=certifiedTerm(row,index)
			return digits,reason
		end
		local function evaluateExactRow(row: Row): (string?,string?)
			local t = rows[row]
			if not t then return nil,"invalid-row" end
			local b,h,r,len = parameters(t)
			if b==1 then return "1",nil end
			if h==1 then return B.exactTerm(row,1) end
			if b==2 and (h==2 or len>3) then return "4",nil end
			if len>3 then return nil,"symbolic-row" end
			if h==0 or r==0 then return nil,"symbolic-power" end
			local base: any = b
			if b==0 then
				base = B.exactTerm(row,1)
				if not base then return nil,"symbolic-power" end
			end
			local v: any = if b>0 and r==1 then safePower(b,h) elseif r==2 then smallTower(b,h) or 0 else 0
			if v==0 then v = certifiedArrow(base,h,r,{left=40000}) end
			if v==0 then return nil,"exact-limit" end
			local text = tostring_(v)
			return text,nil
		end
		local smallMemoRow: (Row)->boolean
		smallMemoRow = function(row: Row): boolean
			return row==parsedRow or row==priorRow or row==R.textRow or (row.Runs<=32 and (not powers[row] or powers[row].text~=nil))
		end
		function B.evaluateExact(row: Row): (string?,string?)
			if exactRow and row==exactRow then return exactText,exactReason end
			if priorExactRow and row==priorExactRow then return priorExactText,priorExactReason end
			local text,reason=evaluateExactRow(row)
			if rows[row] and (not text or #text<=4096) and smallMemoRow(row) then
				priorExactRow,priorExactText,priorExactReason=exactRow,exactText,exactReason
				exactRow,exactText,exactReason=row,text,reason
			end
			return text,reason
		end
		-- Normalize H_r(10,2) to H_(r-1)(10,10). Heights are bounded by
		-- 10^^3, strictly below H_r(10,10), so consecutive rank bands cannot overlap.
		local parameterText: (Row,number,number,boolean?)->string?
		parameterText = function(row: Row,n: number,i: number,allowExponent: boolean?): string?
			if n~=0 then return tostring_(n) end
			local digits,exponent=certifiedTerm(row,i)
			if digits then return digits end
			if exponent and (i<=2 or allowExponent) then return "~"..tostring_(exponent) end
			return nil
		end
		local function towerKey(row: Row): (string?,string?)
			local b,h,r,n = parameters(rows[row])
			if b==0 and h==1 then
				local t = parameterText(row,0,1)
				if t and sbyte(t,1)==126 then b,h,n = 10,tonumber_(ssub(t,2)) :: number,2 end
			end
			if b~=10 or h==1 then return nil,nil end
			if n==2 and h>=10000 and h<=1e10 then
				if h==1e10 then return "2","3" end
				return "1",tostring_(h)
			end
			if n<3 then return nil,nil end
			if n>3 then
				if n==4 and h==2 and B.at(row,3)==1 and B.at(row,4)==2 then return "10","10" end
				-- When the last higher pilot disappears, rank is at least H_10(10).
				-- Require certified, positive coordinates throughout this upper interval.
				if h>=3 and not table.find(rows[row],0) then return "upper",nil end
				return nil,nil
			end
			local rank = parameterText(row,r,3)
			local height = parameterText(row,h,2)
			if not rank or not height then return nil,nil end
			if h==2 then
				if r==2 then return nil,nil end
				return ApexNum.Exact.sub(rank,1),"10"
			end
			return rank,height
		end
		function R.towerKey(row: Row): (string?,string?)
			if towerRow and row==towerRow then return towerRank,towerHeight end
			if priorTowerRow and row==priorTowerRow then return priorTowerRank,priorTowerHeight end
			local rank,height=towerKey(row)
			if smallMemoRow(row) and (not rank or #rank<=4096) and (not height or #height<=4096) then
				priorTowerRow,priorTowerRank,priorTowerHeight=towerRow,towerRank,towerHeight
				towerRow,towerRank,towerHeight=row,rank,height
			end
			return rank,height
		end
		local function digitOrder(x: string,y: string): number
			if x==y then return 0 end
			local a,b = sbyte(x,1)==126,sbyte(y,1)==126
			if a~=b then return if a then 1 else -1 end
			if #x>#y or (#x==#y and x>y) then return 1 end
			return -1
		end
		local numericCoordinate: (string)->Input
		numericCoordinate = function(text: string): Input
			if sbyte(text,1)==126 then return "1e"..ssub(text,2) end
			local n=tonumber_(text)
			return if n and n<=MAX_SAFE_INTEGER then n else text
		end
		function B.evaluateApprox(row: Row): (Value?,string?)
			local value,reason=B.evaluate(row)
			if value then return value,reason end
			local t=rows[row]
			if not t then return nil,"invalid-row" end
			local b,h,r,len=parameters(t)
			if len>3 then return nil,reason end
			local bs=parameterText(row,b,1,true)
			local hs=if len==1 then "1" else parameterText(row,h,2,true)
			local rs=if len<3 then "1" else parameterText(row,r,3,true)
			if not bs or not hs or not rs then return nil,"symbolic-coordinate" end
			local x: any
			if hs=="1" then x=coerce(numericCoordinate(bs))
			else x=ApexNum.arrow(numericCoordinate(bs),numericCoordinate(rs),numericCoordinate(hs)) end
			if not isApexValue(x) or isNan(x.Mag) or x.Mag==HUGE then return nil,"unsupported-approximation" end
			return withApprox(x),nil
		end
		local function sameCoordinates(a: Row,b: Row): boolean
			local x,y = rows[a],rows[b]
			local i,j = 1,1
			while i<=#x and j<=#y do
				if x[i]~=y[j] or x[i]==0 then return false end
				local u,v = x[i+1],y[j+1]
				if u<=v then i+=2 end
				if v<=u then j+=2 end
			end
			while i<=#x and x[i]==1 do i+=2 end
			while j<=#y and y[j]==1 do j+=2 end
			return i>#x and j>#y
		end
		local function simpleParameters(row: Row): (number,number,number,boolean)
			local b,h,r,n=parameters(rows[row])
			if n==4 and h==2 and B.at(row,3)==1 and B.at(row,4)==2 then
				return b,b,b,b>=2
			end
			return b,h,r,n<=3 and b>=2 and h>=2 and r>=1
		end
		local function monotoneCompare(a: Row,b: Row): number?
			local ab,ah,ar,ac=simpleParameters(a)
			local bb,bh,br,bc=simpleParameters(b)
			if not ac or not bc then return nil end
			if ab==bb and ah==bh and (ar==br or (ab==2 and ah==2)) then return 0 end
			-- For positive integer base >=2 and height >=2, Knuth arrows
			-- are componentwise increasing, with the sole rank plateau (2,2).
			if ab<=bb and ah<=bh and ar<=br then return -1 end
			if ab>=bb and ah>=bh and ar>=br then return 1 end
			return nil
		end
		local function certifiedParametersCore(row: Row): (string?,string?,string?)
			local b,h,r,n=parameters(rows[row])
			local bs=parameterText(row,b,1,true)
			if not bs or bs=="1" then return nil,nil,nil end
			if n==4 and h==2 and B.at(row,3)==1 and B.at(row,4)==2 then return bs,bs,bs end
			if n<2 or n>3 then return nil,nil,nil end
			local hs=parameterText(row,h,2,true)
			local rs=if n==2 then "1" else parameterText(row,r,3,true)
			if not hs or hs=="1" or not rs then return nil,nil,nil end
			return bs,hs,rs
		end
		local function certifiedParameters(row: Row): (string?,string?,string?)
			local hit=if row==certifiedRow then certifiedTuple elseif row==priorCertifiedRow then priorCertifiedTuple else nil
			if hit then return hit.Base,hit.Height,hit.Rank end
			local b,h,r=certifiedParametersCore(row)
			if b and h and r and smallMemoRow(row) and #b+#h+#r<=4096 then
				priorCertifiedRow,priorCertifiedTuple=certifiedRow,certifiedTuple
				certifiedRow,certifiedTuple=row,{Base=b,Height=h,Rank=r}
			end
			return b,h,r
		end
		local function certifiedMonotone(a: Row,b: Row): number?
			local ab,ah,ar=certifiedParameters(a)
			local bb,bh,br=certifiedParameters(b)
			if not ab or not ah or not ar or not bb or not bh or not br then return nil end
			local cb,ch,cr=digitOrder(ab,bb),digitOrder(ah,bh),digitOrder(ar,br)
			if cb==0 and ch==0 and (cr==0 or (ab=="2" and ah=="2")) then return 0 end
			if cb<=0 and ch<=0 and cr<=0 then return -1 end
			if cb>=0 and ch>=0 and cr>=0 then return 1 end
			return nil
		end
		-- A restricted recursive certificate: an unresolved term consisting of
		-- a single literal Knuth operation, or its two/three-field row form.
		-- This is a proof, not a projection through rounded binary64.
		local function literalHyper(term: string?): (string?,string?,string?)
			if not term then return nil,nil,nil end
			local b,carets,h = string.match(term,"^([1-9]%d*)(%^+)([1-9]%d*)$")
			if b and carets and h and b~="1" and h~="1" then return b,h,tostring_(#carets) end
			local x,y,r = string.match(term,"^{([1-9]%d*),([1-9]%d*),([1-9]%d*)}$")
			if not x then
				x,y = string.match(term,"^{([1-9]%d*),([1-9]%d*)}$")
				r = "1"
			end
			if x and y and r and x~="1" and y~="1" then return x,y,r end
			return nil,nil,nil
		end
		local function coordinateClass(digits: string?): number
			if not digits then return 0 end
			if digits=="1" then return 1 end
			if digits=="2" then return 2 end
			return 3
		end
		local function recursiveCoordinate(a: Row,b: Row,an: number,bn: number,i: number): (number?,number,number)
			local x,y = parameterText(a,an,i,true),parameterText(b,bn,i,true)
			local ac,bc = coordinateClass(x),coordinateClass(y)
			if x and y then return digitOrder(x,y),ac,bc end
			local at,bt = if not x then B.term(a,i) else nil,if not y then B.term(b,i) else nil
			local ab,ah,ar = literalHyper(at)
			local bb,bh,br = literalHyper(bt)
			if ab then ac=3 end
			if bb then bc=3 end
			-- Every positive-integer arrow with base and height >=2 is >=4.
			if ac>0 and bc>0 and ac~=bc and min(ac,bc)<=2 then return if ac<bc then -1 else 1,ac,bc end
			-- Identical grammar is the same coordinate even without reduction.
			if at and bt and at==bt then return 0,ac,bc end
			if not ab or not ah or not ar or not bb or not bh or not br then return nil,ac,bc end
			local cb,ch,cr = digitOrder(ab,bb),digitOrder(ah,bh),digitOrder(ar,br)
			if cb==0 and ch==0 and (cr==0 or (ab=="2" and ah=="2")) then return 0,ac,bc end
			if cb<=0 and ch<=0 and cr<=0 then return -1,ac,bc end
			if cb>=0 and ch>=0 and cr>=0 then return 1,ac,bc end
			return nil,ac,bc
		end
		local function recursiveMonotone(a: Row,b: Row): number?
			local ab,ah,ar,an=parameters(rows[a])
			local bb,bh,br,bn=parameters(rows[b])
			if an<2 or an>3 or bn<2 or bn>3 then return nil end
			local cb,abClass,bbClass=recursiveCoordinate(a,b,ab,bb,1)
			local ch,ahClass,bhClass=recursiveCoordinate(a,b,ah,bh,2)
			local cr=recursiveCoordinate(a,b,ar,br,3)
			if cb==nil or ch==nil or cr==nil or min(abClass,bbClass,ahClass,bhClass)<2 then return nil end
			if cb==0 and ch==0 and (cr==0 or (abClass==2 and ahClass==2)) then return 0 end
			if cb<=0 and ch<=0 and cr<=0 then return -1 end
			if cb>=0 and ch>=0 and cr>=0 then return 1 end
			return nil
		end
		function B.compare(a: Row,b: Row): (number?,string?)
			if not rows[a] or not rows[b] then return nil,"invalid-row" end
			if R.sameRow(a,b) then return 0,nil end
			local proven=monotoneCompare(a,b)
			if proven~=nil then return proven,nil end
			local x,y = B.evaluateExact(a),B.evaluateExact(b)
			if x and y then return digitOrder(x,y),nil end
			if sameCoordinates(a,b) then return 0,nil end
			local ar,ah = R.towerKey(a)
			local br,bh = R.towerKey(b)
			if ar=="upper" and br=="upper" then return nil,"indeterminate" end
			if ar=="upper" and br then return 1,nil end
			if br=="upper" and ar then return -1,nil end
			if ar and ah and br and bh then return if ar==br then digitOrder(ah,bh) else digitOrder(ar,br),nil end
			if x and br then return -1,nil end
			if y and ar then return 1,nil end
			local extended=certifiedMonotone(a,b)
			if extended~=nil then return extended,nil end
			local recursive=recursiveMonotone(a,b)
			if recursive~=nil then return recursive,nil end
			return nil,"indeterminate"
		end
		-- Promotion changes notation only. The arithmetic representation stays intact.
		local threshold = 4
		R.threshold = threshold
		local lastBase,lastHeight,lastRank,lastFlags,lastText = 0,0,0,0,""
		function ApexNum.setBEAFThreshold(height: number): boolean
			if type(height) ~= "number" or height < 3 or height > MAX_SAFE_INTEGER or height ~= floor(height) then return false end
			threshold,R.threshold = height,height
			limbCache.epoch += 1
			return true
		end
		function ApexNum.getBEAFThreshold(): number return threshold end
		function R.rowLabel(x: Value, force: boolean?): string?
			if x.Sign ~= 1 or x.Phase ~= 0 or (policy.limit and policy.limit < 3) then return nil end
			local b,h,r = x.Mag,0,0
			if x.Flags == 0 and b == 1e10 and #x.Layer == 1 and #x.Rank == 0 and #x.Count == 0 then
				b,h,r = 10,x.Layer[1]+2,2
			elseif x.Flags == FLAG_APPROXIMATE and #x.Layer == 0 and #x.Rank == 1 and #x.Count == 1 then
				h,r = x.Count[1]+1,x.Rank[1]
				if b < 2 or b > MAX_SAFE_INTEGER or b ~= floor(b) or r < 2 or r > MAX_SAFE_INTEGER or r ~= floor(r) then return nil end
			else return nil end
			if h < 2 or h > MAX_SAFE_INTEGER or h ~= floor(h) or (r == 2 and h < threshold and not force) then return nil end
			if b == lastBase and h == lastHeight and r == lastRank and x.Flags == lastFlags then return lastText end
			-- A canonical base-ten tower is exactly the inverse of arrow's fast path.
			-- Check other shapes against the actual kernel, including its small exceptions.
			if (r ~= 2 or b ~= 10 or x.Flags ~= 0 or h >= EXP_LIMIT) and not ApexNum.structuralEq(x,ApexNum.arrow(b,r,h)) then return nil end
			lastText = "{"..tostring_(b)..","..tostring_(h)..","..tostring_(r).."}"
			lastBase,lastHeight,lastRank,lastFlags = b,h,r,x.Flags
			return lastText
		end
		function B.isRow(value) return rows[value] ~= nil end
		function B.fromValue(value)
			local text = R.rowLabel(coerce(value),true)
			if not text then return nil end
			if lastLabel ~= text or not lastRow then lastLabel,lastRow = text,B.parse(text) end
			return lastRow
		end
		function B.resolve(row: Row): Value | Row
			if not rows[row] then return makeNaN() end
			if R.unresolved == row and R.unresolvedLimit == policy.limit then return row end
			local value,reason = B.evaluate(row)
			if value then return value end
			if reason == "step-budget" and (row == parsedRow or row == priorRow) then
				R.unresolved,R.unresolvedLimit = row,policy.limit
			end
			return row
		end
		function ApexNum.isSymbolic(value: any): boolean
			if type(value) == "string" then value = ApexNum.fromString(value) end
			local adaptive=(ApexNum :: any).Adaptive
			if adaptive and adaptive.Operators and adaptive.Operators.isProgram(value) then return true end
			if type(value) == "table" and value.__ApexToken == VALUE_TOKEN then return false end
			return isNestedHyperValue(value) or rows[value] ~= nil or (type(value) == "table" and value.Op ~= nil and value.Op ~= "int" and (ApexNum :: any).Adaptive.isExpression(value))
		end
		R.isRow,R.rowText,R.rowFormat = B.isRow,B.toString,B.format
		function R.numericRow(text)
			local row = B.parse(text)
			if row then
				local v = B.resolve(row)
				if isApexValue(v) then return v :: Value end
			end
			return makeNaN()
		end
		-- Nested heights are expressions, not flat Bowers rows. Store each component
		-- using its numeric representation so threshold changes never affect BN1.
		function R.expression(node: any,checkpoint:(()->())?): string
			local out = {"BN1"}
			local size,anchor,window,span = 3,node,1,0
			local i = 1
			while true do
				if checkpoint and i%512==0 then checkpoint() end
				out[2*i] = R.storage(node.Base)
				out[2*i+1] = R.storage(node.Rank)
				size += #out[2*i]+#out[2*i+1]+2
				if size > 1048576 then error("BN1 byte budget exceeded",2) end
				node = node.Height
				if not isNestedHyperValue(node) then
					out[2*i+2] = if rows[node] then B.toString(node) else R.storage(node)
					if size+1+#out[2*i+2] > 1048576 then error("BN1 byte budget exceeded",2) end
					return table.concat(out,";")
				end
				-- Brent cycle detection keeps auxiliary state constant.
				if node == anchor then error("cyclic BN1 expression",2) end
				span += 1
				if span == window then anchor,window,span = node,window*2,0 end
				i += 1
			end
		end
		function R.readExpression(text,checkpoint:(()->())?)
			if #text > 1048576 then return makeNaN() end
			if sbyte(text,1) == 123 then
				local row = B.parse(text)
				return if row then B.resolve(row) else makeNaN()
			end
			if ssub(text,1,4) ~= "BN1;" then return makeNaN() end
			local pos,n = 1,0
			while true do
				local sep = sfind(text,";",pos,true)
				if not sep then break end
				n += 1
				if n > 524287 or sep == pos then return makeNaN() end
				if checkpoint and n%2048==0 then checkpoint() end
				pos = sep+1
			end
			if n < 3 or n%2 == 0 then return makeNaN() end
			local fields = string.split(text,";")
			local tail = fields[#fields]
			local h: any = if sbyte(tail,1) == 123 then B.parse(tail) else parseString(tail)
			if not h or (not rows[h] and not hasHyperTrusted(h)) then return makeNaN() end
			for i=#fields-2,2,-2 do
				if checkpoint and (#fields-i)%1024==0 then checkpoint() end
				h = ApexNum.hyperNested(parseString(fields[i]),parseString(fields[i+1]),h)
				if not isNestedHyperValue(h) then return makeNaN() end
			end
			return if R.expression(h,checkpoint) == text then h else makeNaN()
		end
		-- Cooperative codecs are opt-in. Keep the chain and numeric policy stable during callbacks.
		function ApexNum.encodeNested(x: NestedHyper,checkpoint:()->()): string
			assert(isNestedHyperValue(x) and type(checkpoint)=="function","expected nested value and callback")
			return R.expression(x,checkpoint)
		end
		function ApexNum.decodeNested(s:string,checkpoint:()->()): NestedHyper?
			if type(s)~="string" or ssub(s,1,4)~="BN1;" or type(checkpoint)~="function" then return nil end
			local ok,v = pcall(R.readExpression,s,checkpoint)
			return if ok and isNestedHyperValue(v) then v else nil
		end
		function ApexNum.formatBEAF(value: any, width: number?, places: number?): string
			if type(value) == "string" then value = B.parse(trim(value)) or ApexNum.fromString(value) end
			if rows[value] then return if width then B.format(value,width) else B.toString(value) end
			if isNestedHyperValue(value) then return ApexNum.formatNested(value,0,4,width) end
			local x = coerce(value)
			local text = R.rowLabel(x,true)
			if text and (not width or #text <= sanitizeFormatBudget(width)) then return text end
			return ApexNum.formatStandard(x,places,width)
		end
		R.beafFormat = ApexNum.formatBEAF
		ApexNum.BEAF = table.freeze(B)
	end

end

-- Binary
do
	local CONTINUOUS_EPSILON = slot_CONTINUOUS_EPSILON
	local COORD_1 = slot_COORD_1
	local EMPTY_COORD = slot_EMPTY_COORD
	local EXP_LIMIT = slot_EXP_LIMIT
	local MAX_PARSE_COORD_LIMBS = slot_MAX_PARSE_COORD_LIMBS
	local MAX_SAFE_INTEGER = slot_MAX_SAFE_INTEGER
	local R = slot_R
	local VALUE_MT = slot_VALUE_MT
	local coerce = slot_coerce
	local coordEqual = slot_coordEqual
	local fromNumber = slot_fromNumber
	local isApexValue = slot_isApexValue
	local isNan = slot_isNan
	local __k_collapseCoordPair = slot_k_collapseCoordPair
	local __k_coordDirect = slot_k_coordDirect
	local makeInfinity = slot_makeInfinity
	local makeNaN = slot_makeNaN
	local makeRawTrusted = slot_makeRawTrusted
	local policy = slot_policy
	local collapseCoordPair = __k_collapseCoordPair
	local coordDirect = __k_coordDirect
	-- Binary v2. The leading byte selects a complete layout, never a Lua table dump.
	do
		local Binary = {VERSION=2}
		local create,read,write = buffer.create,buffer.readu8,buffer.writeu8
		local function widthKernel(n: number): number
			if n < 128 then return 1 end
			if n < 16384 then return 2 end
			if n < 2097152 then return 3 end
			if n < 268435456 then return 4 end
			if n < 34359738368 then return 5 end
			if n < 4398046511104 then return 6 end
			if n < 562949953421312 then return 7 end
			return 8
		end
		local width: typeof(widthKernel)
		width = widthKernel
		local function uintKernel(b: buffer,i: number,n: number): number
			while n >= 128 do
				write(b,i,128+n%128)
				n = floor(n/128)
				i += 1
			end
			write(b,i,n)
			return i+1
		end
		local uint: typeof(uintKernel)
		uint = uintKernel
		local function getUint(b: buffer,i: number): (number,number)
			local n,scale = 0,1
			for k=1,8 do
				local v = read(b,i)
				i += 1
				if k == 8 and v > 15 then error("integer overflow") end
				n += (v%128)*scale
				if v < 128 then
					if k > 1 and v == 0 then error("overlong integer") end
					return n,i
				end
				scale *= 128
			end
			error("invalid integer")
		end
		local function sizeKernel(n: number): number
			if n == MAX_SAFE_INTEGER or (n < 253 and n == floor(n)) then return 1 end
			return if n <= MAX_SAFE_INTEGER and n == floor(n) then 1+width(n) else 9
		end
		local size: typeof(sizeKernel)
		size = sizeKernel
		local put: (b: buffer,i: number,n: number) -> number
		put = function(b: buffer,i: number,n: number): number
			if n == MAX_SAFE_INTEGER then write(b,i,253); return i+1 end
			if n == floor(n) and n <= MAX_SAFE_INTEGER then
				if n < 253 then write(b,i,n); return i+1 end
				write(b,i,254)
				return uint(b,i+1,n)
			end
			write(b,i,255)
			buffer.writef64(b,i+1,n)
			return i+9
		end
		local function get(b: buffer,i: number): (number,number)
			local tag = read(b,i)
			if tag < 253 then return tag,i+1 end
			if tag == 253 then return MAX_SAFE_INTEGER,i+1 end
			if tag == 254 then
				local n,j = getUint(b,i+1)
				if n < 253 or n == MAX_SAFE_INTEGER then error("noncanonical integer") end
				return n,j
			end
			local n = buffer.readf64(b,i+1)
			if not (n >= 0 and n < HUGE) or (n <= MAX_SAFE_INTEGER and n == floor(n)) then error("invalid float") end
			return n,i+9
		end

		-- Dense records carry individual numbers. Runs carry lengths, never expanded indices.
		local function coordSize(c: Coord,legacy: boolean?): (number,number)
			local t = R.data[c]
			local bytes = 0
			if t then
				if #t/2 > R.maxRuns then error("too many runs") end
				bytes = width(#t+1)
				for j=2,#t,2 do bytes += size(t[j-1])+width(t[j]-(t[j-2] or 0)) end
			else
				if #c > MAX_PARSE_COORD_LIMBS then error("dense limit") end
				bytes = width(#c*2)
				local peak,previous,step = 0,0,0
				local runBytes,nruns,start = 0,0,1
				local adaptive = not legacy and #c>=3 and #c<=65536
				for j=1,#c do
					local v = c[j]
					if step < HUGE then
						local diff = v-previous
						if diff < 0 then step = HUGE elseif diff > step then step = diff end
						previous = v
					end
					local cost = size(v)
					bytes += cost
					if adaptive and (j==#c or c[j+1]~=v) then
						runBytes += cost+width(j-start+1)
						start,nruns = j+1,nruns+1
					end
					if v ~= floor(v) or v > 4294967295 then peak = HUGE elseif v > peak then peak = v end
				end
				local mode = 0
				if adaptive and nruns>0 then
					runBytes += width(2*nruns+1)
					if runBytes<bytes then bytes,mode = runBytes,-nruns end
				end
				if peak > 0 and peak < HUGE and #c >= 32 then
					local bits = 32-bit32.countlz(peak)
					local packed = 2+width(#c)+ceil(bits*#c/8)
					-- Widths 33..64 store unsigned successive differences starting at zero.
					if not legacy and step < peak then
						local delta = 32-bit32.countlz(step)
						local small = 2+width(#c)+ceil(delta*#c/8)
						if small < packed and small < bytes then return small,32+delta end
					end
					if packed < bytes then return packed,bits end
				end
				return bytes,mode
			end
			return bytes,0
		end
		local function writeCoord(b: buffer,i: number,c: Coord,bits: number): number
			if bits<0 then
				i = uint(b,i,1-2*bits)
				local start = 1
				for j=1,#c do
					if j==#c or c[j+1]~=c[j] then
						i = uint(b,put(b,i,c[j]),j-start+1)
						start = j+1
					end
				end
				return i
			end
			if bits > 0 then
				write(b,i,1)
				write(b,i+1,bits)
				i = uint(b,i+2,#c)
				local offset = i*8
				if bits > 32 then
					bits -= 32
					local previous = 0
					for j=1,#c do
						local v = c[j]
						buffer.writebits(b,offset,bits,v-previous)
						previous = v
						offset += bits
					end
					return ceil(offset/8)
				end
				for j=1,#c do
					buffer.writebits(b,offset,bits,c[j])
					offset += bits
				end
				return ceil(offset/8)
			end
			local t = R.data[c]
			if t then
				i = uint(b,i,#t+1)
				for j=2,#t,2 do
					i = put(b,i,t[j-1])
					i = uint(b,i,t[j]-(t[j-2] or 0))
				end
			else
				i = uint(b,i,#c*2)
				for j=1,#c do i = put(b,i,c[j]) end
			end
			return i
		end
		local function readCoord(b: buffer,i: number): (Coord,number)
			local code,j = getUint(b,i)
			local n = floor(code/2)
			local limit = min(policy.limit or R.cap,R.cap)
			if code == 1 then
				local bits = read(b,j)
				local delta = bits > 32
				if delta then bits -= 32 end
				n,j = getUint(b,j+1)
				if bits < 1 or bits > 32 or n < 32 or n > min(limit,MAX_PARSE_COORD_LIMBS) then error("invalid bit width or length") end
				local finish = j+ceil(n*bits/8)
				if finish > buffer.len(b) then error("truncated packed coordinate") end
				local offset = j*8
				local t = table.create(n) :: Coord
				local peak = 0
				for k=1,n do
					local v = buffer.readbits(b,offset,bits)
					if v > peak then peak = v end
					if delta and k > 1 then
						v += t[k-1]
						if v > 4294967295 then error("delta overflow") end
					end
					t[k] = v
					offset += bits
				end
				if delta and ceil(n*(32-bit32.countlz(t[n]))/8) <= ceil(n*bits/8) then error("redundant deltas") end
				local pad = finish*8-offset
				if pad > 0 and buffer.readbits(b,offset,pad) ~= 0 then error("padding") end
				if 32-bit32.countlz(peak) ~= bits or t[n] == 0 or collapseCoordPair(t[n-1],t[n]) ~= nil then error("invalid packed coordinate") end
				return table.freeze(t),finish
			end
			if n > limit or n > buffer.len(b)-j then error("coordinate size") end
			local v: number
			if code%2 == 0 then
				if n == 0 then return EMPTY_COORD,j end
				if n > MAX_PARSE_COORD_LIMBS then error("dense limit") end
				local t = table.create(n) :: Coord
				for k=1,n do v,j = get(b,j); t[k] = v end
				if v == 0 or v > MAX_SAFE_INTEGER or v ~= floor(v) then error("bad tail") end
				if n == 1 then return coordDirect(v),j end
				if collapseCoordPair(t[n-1],v) ~= nil then error("reducible tail") end
				return table.freeze(t),j
			end
			if n == 0 or n > R.maxRuns or n*2 > buffer.len(b)-j then error("run count") end
			local t: {number} = table.create(n*2,0)
			local total,k = 0,0
			for r=1,n do
				v,j = get(b,j)
				k,j = getUint(b,j)
				if v == t[2*r-3] or k == 0 or k > limit-total then error("bad run") end
				total += k
				t[r*2-1],t[r*2] = v,total
			end
			if total < 3 or v == 0 or v > MAX_SAFE_INTEGER or v ~= floor(v) then error("bad run tail") end
			local seed = if k > 1 then v else t[2*n-3]
			if collapseCoordPair(seed,v) ~= nil then error("reducible run") end
			if total<64 then return assert(R.finish(t)),j end
			return R.view(t),j
		end

		local function one(n: number): buffer
			local b = create(1)
			write(b,0,n)
			return b
		end
		-- Fixed-width integers use a length-specific tag so a truncated packet cannot change its value.
		local function octets(n: number): number
			if n < 256 then return 1 end
			if n < 65536 then return 2 end
			if n < 16777216 then return 3 end
			if n < 4294967296 then return 4 end
			if n < 1099511627776 then return 5 end
			if n < 281474976710656 then return 6 end
			return 7
		end
		local function fixed(n: number): buffer
			local v = abs(n)
			local k = octets(v)
			local b = create(k+1)
			write(b,0,(if n < 0 then 246 else 239)+k)
			if k <= 4 then
				buffer.writebits(b,8,8*k,v)
			else
				buffer.writeu32(b,1,v%4294967296)
				buffer.writebits(b,40,8*k-32,floor(v/4294967296))
			end
			return b
		end
		local function shortFloat(n: number): buffer?
			local f,e = math.frexp(n)
			if f*16777216 ~= floor(f*16777216) or e > 128 then return nil end
			local b = create(5)
			write(b,0,if n < 0 then 198 else 197)
			buffer.writef32(b,1,n)
			if buffer.readf32(b,1) == n then return b end
			return nil
		end
		local function integerKernel(n: number,legacy: boolean?): buffer
			if n >= 0 and n <= 127 then return one(n) end
			if n < 0 and n >= -64 then return one(127-n) end
			if not legacy then return fixed(n) end
			local b = create(1+width(abs(n)))
			write(b,0,if n < 0 then 193 else 192)
			uint(b,1,abs(n))
			return b
		end
		local integer: typeof(integerKernel)
		integer = integerKernel
		local function encode(x: Value,legacy: boolean?): buffer
			local m = x.Mag
			if m ~= m then return one(196) end
			if m == HUGE then return one(if x.Sign < 0 then 195 else 194) end
			local l,r,h = x.Layer,x.Rank,x.Count
			local flags = x.Flags+(if x.Sign < 0 then 4 else 0)
			if #r == 0 and #l == 0 then
				if x.Flags == 0 and m == floor(m) then return integer(m*x.Sign,legacy) end
				if not legacy and x.Flags == 0 then
					local small = shortFloat(m*x.Sign)
					if small then return small end
				end
				local b = create(1+size(m))
				write(b,0,200+flags)
				put(b,1,m)
				return b
			end
			if not legacy and #r == 0 then
				if l == COORD_1 or (#l == 1 and l[1] == 1) then
					local b = create(1+size(m))
					write(b,0,216+flags)
					put(b,1,m)
					return b
				end
				local bytes,bits = coordSize(l,legacy)
				local b = create(1+size(m)+bytes)
				write(b,0,224+flags)
				writeCoord(b,put(b,1,m),l,bits)
				return b
			end
			local sameRank = #r > 0 and coordEqual(r,l)
			local sameCount = #h > 0 and coordEqual(h,r)
			local sameLayer = not sameCount and #h > 0 and coordEqual(h,l)
			local shape = (if sameRank then 1 else 0)+(if sameCount then 2 elseif sameLayer then 4 else 0)+(if x.Phase ~= 0 then 8 else 0)
			local ls,lb = coordSize(l,legacy)
			if not legacy and shape == 3 then
				local b = create(1+size(m)+ls)
				write(b,0,232+flags)
				writeCoord(b,put(b,1,m),l,lb)
				return b
			end
			local rs,rb,hs,hb = 0,0,0,0
			if not sameRank then rs,rb = coordSize(r,legacy) end
			if not sameCount and not sameLayer then hs,hb = coordSize(h,legacy) end
			local bytes = 2+size(m)+ls+rs+hs
			if x.Phase ~= 0 then bytes += 8 end
			local b = create(bytes)
			write(b,0,208+flags)
			write(b,1,shape)
			local i = put(b,2,m)
			if x.Phase ~= 0 then buffer.writef64(b,i,x.Phase); i += 8 end
			i = writeCoord(b,i,l,lb)
			if not sameRank then i = writeCoord(b,i,r,rb) end
			if not sameCount and not sameLayer then i = writeCoord(b,i,h,hb) end
			assert(i==bytes)
			return b
		end
		local function pack(value: Input,legacy: boolean?): (buffer?,string?)
			local kind=typeof_(value)
			if kind~="number" and kind~="string" and kind~="table" then return nil,"invalid-value" end
			if type(value) == "number" and abs(value) <= MAX_SAFE_INTEGER and value == floor(value) then return integer(value,legacy),nil end
			if kind=="table" and (getmetatable(value :: any)~=VALUE_MT or not isApexValue(value)) then return nil,"invalid-value" end
			local x = coerce(value)
			if type(value) == "string" and isNan(x.Mag) and value ~= "NaN" then return nil,"invalid-text" end
			local valid,reason = ApexNum.validate(x,true)
			if not valid then return nil,reason end
			local ok,b = pcall(encode,x,legacy)
			if not ok then return nil,"unsupported-value" end
			return b,nil
		end
		function Binary.pack(value: Input): (buffer?,string?)
			-- Numeric inputs already carry their own type. Avoid an intermediate Value.
			if type(value) == "number" then
				local v = abs(value)
				if v <= MAX_SAFE_INTEGER and value == floor(value) then
					if value >= -64 and value <= 127 then
						local b = create(1)
						write(b,0,if value < 0 then 127-value else value)
						return b,nil
					end
					if v < 256 then
						local b = create(2)
						write(b,0,if value < 0 then 247 else 240)
						write(b,1,v)
						return b,nil
					end
					return fixed(value),nil
				end
				if v >= 1 and v < EXP_LIMIT then
					local small = shortFloat(value)
					if small then return small,nil end
					local b = create(10)
					write(b,0,if value < 0 then 204 else 200)
					write(b,1,255)
					buffer.writef64(b,2,v)
					return b,nil
				end
			end
			return pack(value,false)
		end
		function Binary.packV1(value: Input): (buffer?,string?)
			return pack(value,true)
		end
		local function decode(b: buffer): Value
			local tag = read(b,0)
			local length = buffer.len(b)
			if tag < 192 or tag >= 194 and tag <= 196 then
				if length ~= 1 then error("trailing bytes") end
				if tag < 128 then return fromNumber(tag) end
				if tag < 192 then return fromNumber(127-tag) end
				if tag == 196 then return makeNaN() end
				return makeInfinity(if tag == 194 then 1 else -1)
			end
			if tag <= 193 then
				local n,i = getUint(b,1)
				if i ~= length or n <= (if tag == 192 then 127 else 64) then error("invalid integer") end
				return fromNumber(if tag == 192 then n else -n)
			end
			if tag == 197 or tag == 198 then
				if length ~= 5 then error("float length") end
				local v = buffer.readf32(b,1)
				if not ((if tag == 197 then v else -v) >= 1) or v == floor(v) then error("float value") end
				return fromNumber(v)
			end
			if tag >= 240 and tag <= 253 then
				local k = tag-(if tag < 247 then 239 else 246)
				if length ~= k+1 then error("integer length") end
				local v = if k <= 4 then buffer.readbits(b,8,k*8) else buffer.readu32(b,1)+buffer.readbits(b,40,k*8-32)*4294967296
				if v > MAX_SAFE_INTEGER or v <= (if tag < 247 then 127 else 64) or octets(v) ~= k then error("integer range") end
				return fromNumber(if tag < 247 then v else -v)
			end
			if tag >= 216 and tag <= 239 then
				local m,i = get(b,1)
				local c = COORD_1
				if tag >= 224 then
					c,i = readCoord(b,i)
					if #c == 0 or (tag < 232 and #c == 1 and c[1] == 1) then error("coordinate") end
				elseif (policy.limit or R.cap) < 1 then error("depth") end
				if i ~= length then error("trailing bytes") end
				if tag < 232 then
					return makeRawTrusted(if tag%8 >= 4 then -1 else 1,tag%4,m,c,EMPTY_COORD,EMPTY_COORD,0)
				end
				local other = if tag >= 232 then c else EMPTY_COORD
				local x = makeRawTrusted(if tag%8 >= 4 then -1 else 1,tag%4,m,c,other,other,0)
				if not ApexNum.validate(x,false) then error("invalid value") end
				return x
			end
			if tag < 200 or tag >= 216 then error("unknown tag") end
			local deep = tag >= 208
			local shape = if deep then read(b,1) else 0
			if shape >= 16 or band(shape,6) == 6 then error("invalid layout") end
			local m,i = get(b,if deep then 2 else 1)
			local phase = 0
			if shape >= 8 then
				phase = buffer.readf64(b,i)
				if not (phase >= CONTINUOUS_EPSILON and 1-phase >= CONTINUOUS_EPSILON) then error("invalid phase") end
				i += 8
			end
			local l,r,h = EMPTY_COORD,EMPTY_COORD,EMPTY_COORD
			if deep then
				l,i = readCoord(b,i)
				if band(shape,1) ~= 0 then r = l else r,i = readCoord(b,i) end
				if band(shape,2) ~= 0 then h = r elseif band(shape,4) ~= 0 then h = l else h,i = readCoord(b,i) end
				if #r == 0 and #l == 0 then error("missing coordinates") end
				if (#r > 0 and coordEqual(r,l)) ~= (band(shape,1) ~= 0) then error("rank alias") end
				local expected = if #h == 0 then 0 elseif coordEqual(h,r) then 2 elseif coordEqual(h,l) then 4 else 0
				if band(shape,6) ~= expected then error("count alias") end
			elseif tag%4 == 0 and m == floor(m) then error("wrong integer tag") end
			if i ~= length then error("trailing bytes") end
			local x = makeRawTrusted(if tag%8 >= 4 then -1 else 1,tag%4,m,l,r,h,phase)
			if not ApexNum.validate(x,false) then error("invalid value") end
			return x
		end
		function Binary.unpack(b: buffer): (Value?,string?)
			if typeof_(b) ~= "buffer" or buffer.len(b) == 0 then return nil,"invalid-buffer" end
			local ok,x = pcall(decode,b)
			if not ok then return nil,"invalid-record" end
			return x,nil
		end
		ApexNum.Binary = table.freeze(Binary)
		ApexNum.toBuffer = Binary.pack
		ApexNum.fromBuffer = Binary.unpack
	end

end

-- Scientific decimals and ordinals
do
	local function scientific(E: any)
	-- Decimal invariant: sign, nonzero coefficient without trailing zeroes,
	-- signed exponent of the leading digit. Exponents never pass through binary64.
	local function split(s: string): (number,string,string)
		assert(type(s) == "string" and #s <= 2*E.MAX_DIGITS+4,"decimal byte limit")
		local i = string.find(s,"[Ee]")
		local body = if i then string.sub(s,1,i-1) else s
		local exp = if i then string.sub(s,i+1) else "0"
		assert(string.match(exp,"^[+-]?%d+$"),"invalid exponent")
		exp = E.new(exp)
		local sign = if string.sub(body,1,1) == "-" then -1 else 1
		local start = if string.find(body,"^[+-]") then 2 else 1
		local dot = string.find(body,".",start,true)
		local digits = if dot then string.sub(body,start,dot-1)..string.sub(body,dot+1) else string.sub(body,start)
		assert(#digits <= E.MAX_DIGITS,"coefficient digit limit")
		assert(#digits > 0 and not string.find(digits,"%D"),"invalid decimal")
		local first = string.find(digits,"[1-9]")
		if not first then return 0,"0","0" end
		local last = #digits
		while string.byte(digits,last) == 48 do last -= 1 end
		local whole = if dot then dot-start else #digits
		return sign,string.sub(digits,first,last),E.add(exp,whole-first)
	end
	local point: (d: string,k: number) -> string
	point = function(d: string,k: number): string
		if k >= #d then return d..string.rep("0",k-#d) end
		return string.sub(d,1,k).."."..string.sub(d,k+1)
	end
	local function normalized(sign: number,d: string,e: string): string
		if sign == 0 then return "0" end
		return (if sign < 0 then "-" else "")..point(d,1).."e"..e
	end
	local D = {}
	function D.new(s: string): string return normalized(split(s)) end
	function D.cmp(a: string,b: string): number
		local x,p,e = split(a)
		local y,q,f = split(b)
		if x ~= y then return math.sign(x-y) end
		local c = E.cmp(e,f)
		if c ~= 0 then return x*c end
		return if p == q then 0 elseif p < q then -x else x
	end
	function D.mul(a: string,b: string): string
		local x,p,e = split(a)
		local y,q,f = split(b)
		if x*y == 0 then return "0" end
		local d = E.mul(p,q)
		local exp = E.add(E.add(e,f),#d-#p-#q+1)
		return D.new(normalized(x*y,d,exp))
	end
	function D.add(a: string,b: string): string
		local x,p,e = split(a)
		local y,q,f = split(b)
		if x == 0 then return normalized(y,q,f) end
		if y == 0 then return normalized(x,p,e) end
		local u,v = E.sub(e,#p-1),E.sub(f,#q-1)
		local low = if E.cmp(u,v)<0 then u else v
		local dx,dy = E.sub(u,low),E.sub(v,low)
		assert(#dx <= 6 and #dy <= 6 and assert(tonumber(dx))<=E.MAX_DIGITS and assert(tonumber(dy))<=E.MAX_DIGITS,"alignment limit")
		local t = E.add((if x<0 then "-" else "")..p.."e"..dx,(if y<0 then "-" else "")..q.."e"..dy)
		if t == "0" then return "0" end
		return D.new(t.."e"..low)
	end
	function D.sub(a: string,b: string): string
		local y,q,f = split(b)
		return D.add(a,normalized(-y,q,f))
	end
	local units = {"","K","M","B","T","Qa","Qi","Sx","Sp","Oc","No","Dc"}
	local function roundDigits(d: string,n: number,mode: string,sign: number): (string,number)
		assert(mode == "towardZero" or mode == "halfEven" or mode == "halfUp" or mode == "ceil" or mode == "floor","invalid rounding")
		if #d <= n then return d,0 end
		local part = string.sub(d,1,n)
		local nextDigit = string.byte(d,n+1)-48
		local up = (mode == "ceil" and sign>0) or (mode == "floor" and sign<0)
		if mode == "halfEven" or mode == "halfUp" then
			up = nextDigit>5 or (nextDigit==5 and (mode=="halfUp" or #d>n+1 or string.byte(d,n)%2==1))
		end
		if up then part = E.add(part,1) end
		if #part > n then return "1",1 end
		return part,0
	end
	local label: (d: string,k: number,n: number,pad: boolean) -> string
	label = function(d: string,k: number,n: number,pad: boolean): string
		if pad then d ..= string.rep("0",n-#d) end
		local s = point(d,k)
		if not pad and #d>k then s = string.gsub(string.gsub(s,"0+$",""),"%.$","") end
		return s
	end
	function D.format(s: string,options: FormatOptions?): string
		local opt: FormatOptions = options or {}
		local n = opt.SignificantDigits or opt.Precision or opt.Places or 3
		assert(n>=1 and n<=256 and n==math.floor(n),"invalid significant digits")
		local mode = opt.Rounding or "towardZero"
		local sign,d,e = split(s)
		local prefix = if sign<0 then "-" else ""
		local coeff,carry = roundDigits(d,n,mode,sign)
		if carry>0 then e=E.add(e,1) end
		local pad = opt.TrailingZeros == true
		local body: string
		if #e<=2 and E.cmp(e,0)>=0 and E.cmp(e,35)<=0 and (opt.Style or opt.Notation)~="scientific" then
			local p = assert(tonumber(e))
			body = label(coeff,p%3+1,n,pad)..units[math.floor(p/3)+1]
		else
			local exponent = e
			local m = if string.sub(e,1,1)=="-" then string.sub(e,2) else e
			if #m>=7 and #m<=36 and (opt.Style or opt.Notation)~="scientific" then
				local z = string.gsub(m,"0+$","")
				local places = n+(#m-1)%3
				local h,c = roundDigits(z,places,mode,if m==e then 1 else -1)
				local p = #m-1+c
				if p<36 then exponent = (if m==e then "" else "-")..label(h,p%3+1,n+p%3,pad)..units[math.floor(p/3)+1] end
			end
			body = label(coeff,1,n,pad).."E"..exponent
		end
		local result = prefix..body
		if opt.Lowercase then result = string.lower(result) end
		if opt.MaxChars and #result>opt.MaxChars then return string.sub("...",1,math.max(0,opt.MaxChars)) end
		return result
	end
	return table.freeze(D)
	end
	local E = ApexNum.Exact
	ApexNum.Scientific = scientific(E)
	local factory = ApexNum.precision
	function ApexNum.precision(digits:number,work:number?): Precision
		local p = factory(digits,work)
		return table.freeze({Exact=p.Exact,Rational=p.Rational,Cache=p.Cache,Scientific=scientific(p.Exact)}) :: any
	end
	-- Descending Cantor normal forms. Private terms prevent forged or mutated indices.
	type Term = {e:Ordinal,c:string}
	type Meta = {terms:{Term},wire:string,depth:number}
	local issued: {[Ordinal]:Meta} = setmetatable({}, {__mode="ks"}) :: any
	local O = {}
	local info: (x:Ordinal) -> Meta
	info = function(x:Ordinal): Meta return assert(issued[x],"expected ordinal") end
	local natural: (x:DecimalInput) -> string
	natural = function(x:DecimalInput): string
		local n = E.new(x)
		assert(string.match(n,"^%d+$"),"natural coefficient required")
		return n
	end
	local function make(t:{Term}): Ordinal
		assert(#t<=512,"ordinal term budget")
		local w,n,d,size,high = "0","0",0,2,false
		for _,v in t do
			local child = info(v.e)
			d = math.max(d,child.depth+1)
			size += #child.wire+#v.c+2
			if child.wire=="w0+0" then n=v.c elseif child.wire=="w0+1" then w=v.c else high=true end
		end
		assert(d<=64 and size<=65536,"ordinal budget")
		local wire = "w"..w.."+"..n
		if high then
			local parts: {string} = {}
			for i,v in t do parts[i]=v.c.."("..info(v.e).wire..")" end
			wire = "["..table.concat(parts).."]"
		end
		local x: Ordinal = {Omega=w,Finite=n}
		issued[x] = {terms=t,depth=d,wire=wire}
		return table.freeze(x) :: Ordinal
	end
	local zero = make({})
	local one = make({{e=zero,c="1"}})
	function O.new(w:DecimalInput,n:DecimalInput): Ordinal
		local a,b = natural(w),natural(n)
		local t: {Term} = {}
		if a~="0" then table.insert(t,{e=one,c=a}) end
		if b~="0" then table.insert(t,{e=zero,c=b}) end
		return make(t)
	end
	function O.cmp(x:Ordinal,y:Ordinal): number
		local a,b = info(x),info(y)
		if a.wire==b.wire then return 0 end
		for i=1,math.min(#a.terms,#b.terms) do
			local u,v = a.terms[i],b.terms[i]
			local k = O.cmp(u.e,v.e)
			if k~=0 then return k end
			if u.c~=v.c then return E.cmp(u.c,v.c) end
		end
		return math.sign(#a.terms-#b.terms)
	end
	function O.add(x:Ordinal,y:Ordinal): Ordinal
		local a,b = info(x).terms,info(y).terms
		if #b==0 then return x end
		local t: {Term} = {}
		for _,v in a do
			local k = O.cmp(v.e,b[1].e)
			if k<0 then break end
			if k==0 then
				table.insert(t,{e=v.e,c=E.add(v.c,b[1].c)})
				for i=2,#b do table.insert(t,b[i]) end
				return make(t)
			end
			table.insert(t,v)
		end
		for _,v in b do table.insert(t,v) end
		return make(t)
	end
	function O.omegaPow(x:Ordinal): Ordinal return make({{e=x,c="1"}}) end
	function O.mul(x:Ordinal,y:Ordinal): Ordinal
		local a,b = info(x).terms,info(y).terms
		if #a==0 then return zero end
		local t: {Term} = {}
		for _,v in b do
			if #info(v.e).terms==0 then
				table.insert(t,{e=a[1].e,c=E.mul(a[1].c,v.c)})
				for i=2,#a do table.insert(t,a[i]) end
			else
				table.insert(t,{e=O.add(a[1].e,v.e),c=v.c})
			end
		end
		return make(t)
	end
	function O.pow(x:Ordinal,k:number): Ordinal
		info(x)
		assert(k>=0 and k<=9007199254740991 and k%1==0,"finite natural power required")
		local r = one
		while k>0 do
			if k%2==1 then r=O.mul(r,x) end
			k=math.floor(k/2)
			if k>0 then x=O.mul(x,x) end
		end
		return r
	end
	function O.isSuccessor(x:Ordinal): boolean return info(x)~=nil and x.Finite~="0" end
	function O.isLimit(x:Ordinal): boolean return #info(x).terms>0 and x.Finite=="0" end
	local function drop(x:Ordinal): Ordinal
		local t = table.clone(info(x).terms)
		local last = t[#t]
		if last.c=="1" then table.remove(t) else t[#t]={e=last.e,c=E.sub(last.c,1)} end
		return make(t)
	end
	function O.fundamental(x:Ordinal,n:DecimalInput): Ordinal
		assert(O.isLimit(x),"nonzero limit required")
		local t = info(x).terms
		local e,k = t[#t].e,natural(n)
		if O.isSuccessor(e) then
			if k=="0" then return drop(x) end
			return O.add(drop(x),make({{e=drop(e),c=k}}))
		end
		return O.add(drop(x),O.omegaPow(O.fundamental(e,k)))
	end
	function O.encode(x:Ordinal): string return info(x).wire end
	function O.decode(s:string): Ordinal
		assert(type(s)=="string" and #s<=65536,"ordinal byte limit")
		local p = 1
		local digits: () -> string
	digits = function(): string
			local i,j = string.find(s,"%d+",p)
			assert(i==p and j,"expected digits")
			local start = p
			p = (j :: number)+1
			return string.sub(s,start,p-1)
		end
		local function take(c:string)
			assert(string.sub(s,p,p)==c,"invalid ordinal delimiter")
			p += 1
		end
		local read: (depth:number) -> Ordinal
		read = function(depth:number): Ordinal
			assert(depth<=64,"ordinal depth budget")
			if string.byte(s,p)==119 then
				p += 1
				local w = digits()
				take("+")
				return O.new(w,digits())
			end
			take("[")
			local t: {Term} = {}
			while string.byte(s,p)~=93 do
				assert(#t<512,"ordinal term budget")
				local c = natural(digits())
				assert(c~="0","zero coefficient")
				take("(")
				local e = read(depth+1)
				take(")")
				assert(#t==0 or O.cmp(t[#t].e,e)>0,"unordered ordinal")
				table.insert(t,{e=e,c=c})
			end
			p += 1
			return make(t)
		end
		local x = read(0)
		assert(info(x).wire==s,"noncanonical ordinal")
		return x
	end
	ApexNum.Ordinal = table.freeze(O)

end

-- Adaptive
do
	local R = slot_R
	local __k_smallTower = slot_k_smallTower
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
				local w = if type(width)=="number" and width==width then math.clamp(math.floor(width),4,4096) else 40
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
			-- Sparse ordered program: starting at Seed, apply Base up(Rank) x,
			-- Count times, in strictly proven increasing rank order.
			local O = {}
			local programs: {[OperatorProgram]: boolean} = setmetatable({}, {__mode="ks"}) :: any
			local positiveProof: {[Expression]: boolean} = setmetatable({}, {__mode="ks"}) :: any
			local function positiveInteger(root: Expression): boolean
				if not valid(root) then return false end
				if root.Op=="int" or positiveProof[root] then return true end
				local seen: {[Expression]: boolean} = {}
				local pending: {Expression} = {root}
				local work = 0
				while #pending > 0 do
					local x = table.remove(pending) :: Expression
					if not seen[x] and not positiveProof[x] then
						seen[x] = true
						work += 1
						if work > 16384 or not valid(x) then return false end
						if x.Op == "int" then
							if not string.match(x.Text,"^[1-9]%d*$") then return false end
						elseif x.Op == "arrow" or x.Op == "sum" then
							if not x.Left or not x.Right or (x.Op=="arrow" and not x.Third) then return false end
							table.insert(pending,x.Left);table.insert(pending,x.Right)
							if x.Op=="arrow" then table.insert(pending,x.Third :: Expression) end
						else
							local digits = G.evaluate(x,1024)
							if not digits or not string.match(digits,"^[1-9]%d*$") then return false end
						end
					end
				end
				positiveProof[root]=true
				return true
			end
			local function operatorCoordinate(x: Expression): Expression?
				if not positiveInteger(x) then return nil end
				if scalar(x) then return x end
				local digits=G.evaluate(x,1024)
				if not digits or #digits>10000 or not string.match(digits,"^[1-9]%d*$") then return nil end
				return integer(digits)
			end
			function O.isProgram(x: any): boolean return programs[x] == true end
			function O.create(base: Expression,seed: Expression,terms: {OperatorTerm},maxTerms: number?): (OperatorProgram?,string?)
				local limit = maxTerms or 4096
				if type(limit)~="number" or not (limit>=1 and limit<=4096 and limit==math.floor(limit)) then return nil,"invalid-term-budget" end
				if type(terms)~="table" or #terms>limit then return nil,"invalid-program" end
				local baseCoordinate,seedCoordinate=operatorCoordinate(base),operatorCoordinate(seed)
				if not baseCoordinate or not seedCoordinate then return nil,"invalid-program" end
				local count=0
				for k in pairs(terms) do
					if type(k)~="number" or k<1 or k>#terms or k~=math.floor(k) then return nil,"invalid-terms" end
					count+=1
				end
				if count~=#terms then return nil,"invalid-terms" end
				local copy: {OperatorTerm} = {}
				local previous: Expression? = nil
				for i,term in ipairs(terms) do
					if type(term)~="table" then return nil,"invalid-coordinate" end
					local rank,reps=operatorCoordinate(term.Rank),operatorCoordinate(term.Count)
					if not rank or not reps then return nil,"invalid-coordinate" end
					if previous then
						local order = G.compare(previous,rank)
						if order==nil then return nil,"indeterminate-rank-order" end
						if order>=0 then return nil,"non-increasing-rank" end
					end
					copy[i]=table.freeze({Rank=rank,Count=reps}) :: OperatorTerm
					previous=rank
				end
				local p: OperatorProgram=table.freeze({Base=baseCoordinate,Seed=seedCoordinate,Terms=table.freeze(copy)}) :: OperatorProgram
				programs[p]=true
				return p,nil
			end
			function O.stats(p: OperatorProgram): OperatorStats
				assert(O.isProgram(p),"invalid-program")
				local depth=math.max(p.Base.Depth,p.Seed.Depth)
				for _,term in ipairs(p.Terms) do depth=math.max(depth,term.Rank.Depth,term.Count.Depth) end
				return {PhysicalTerms=#p.Terms,MaxExpressionDepth=depth}
			end
			function O.evaluate(p: OperatorProgram,work: number?): (string?,string?)
				if not O.isProgram(p) then return nil,"invalid-program" end
				local budget=work or 64
				if type(budget)~="number" or not (budget>=1 and budget<=1024 and budget==math.floor(budget)) then return nil,"invalid-budget" end
				local value,reason=G.evaluate(p.Seed,4096)
				if not value or not string.match(value,"^[1-9]%d*$") then return nil,reason or "symbolic" end
				for _,term in ipairs(p.Terms) do
					local count,why=G.evaluate(term.Count,4096)
					if not count or not string.match(count,"^[1-9]%d*$") then return nil,why or "symbolic" end
					if #count>4 or (tonumber(count) :: number)>budget then return nil,"work-budget" end
					local n=tonumber(count) :: number
					budget-=n
					for _=1,n do
						if #value>10000 then return nil,"exact-limit" end
						local x = G.arrow(p.Base,term.Rank,integer(value))
						value,why=G.evaluate(x,4096)
						if not value or not string.match(value,"^[1-9]%d*$") then return nil,why or "symbolic" end
					end
				end
				return value,nil
			end
			function O.encode(p: OperatorProgram): (string?,string?)
				if not O.isProgram(p) then return nil,"invalid-program" end
				local head="OP1:"..tostring(#p.Terms)..":"
				local chunks={head}
				local bytes=#head
				local function frame(e: Expression): boolean
					local wire=G.encode(e)
					if not wire then return false end
					local prefix=tostring(#wire)..":"
					bytes+=#prefix+#wire
					if bytes>1048576 then return false end
					table.insert(chunks,prefix);table.insert(chunks,wire)
					return true
				end
				if not frame(p.Base) or not frame(p.Seed) then return nil,"byte-or-work-budget" end
				for _,term in ipairs(p.Terms) do
					if not frame(term.Rank) or not frame(term.Count) then return nil,"byte-or-work-budget" end
				end
				return table.concat(chunks),nil
			end
			function O.decode(text: string): (OperatorProgram?,string?)
				if type(text)~="string" or #text>1048576 or string.sub(text,1,4)~="OP1:" then return nil,"invalid-wire" end
				local pos=5
				local function numberFrame(limit: number): number?
					local stop=string.find(text,":",pos,true)
					if not stop or stop-pos>7 then return nil end
					local token=string.sub(text,pos,stop-1)
					if token~="0" and not string.match(token,"^[1-9]%d*$") then return nil end
					local n=tonumber(token)
					if not n or n>limit then return nil end
					pos=stop+1
					return n
				end
				local count=numberFrame(4096)
				if count==nil then return nil,"invalid-wire" end
				local function readExpression(): Expression?
					local n=numberFrame(1048576)
					if not n or n<1 or pos+n-1>#text then return nil end
					local frame=string.sub(text,pos,pos+n-1)
					pos+=n
					local decoded=G.decode(frame,16384,16384)
					return decoded
				end
				local base,seed=readExpression(),readExpression()
				if not base or not seed then return nil,"invalid-wire" end
				local terms: {OperatorTerm}={}
				for i=1,count do
					local rank,reps=readExpression(),readExpression()
					if not rank or not reps then return nil,"invalid-wire" end
					terms[i]={Rank=rank,Count=reps}
				end
				if pos~=#text+1 then return nil,"invalid-wire" end
				local p,why=O.create(base,seed,terms)
				if not p then return nil,why end
				if O.encode(p)~=text then return nil,"noncanonical-wire" end
				return p,nil
			end
			function O.compare(a: OperatorProgram,b: OperatorProgram): (number?,string?)
				if not O.isProgram(a) or not O.isProgram(b) then return nil,"invalid-program" end
				if a==b then return 0,nil end
				local aw,bw=O.encode(a),O.encode(b)
				if aw and bw and aw==bw then return 0,nil end
				local x=O.evaluate(a)
				local y=O.evaluate(b)
				if x and y then return E.cmp(x,y),nil end
				return nil,"indeterminate"
			end
			function O.format(p: OperatorProgram,width: number?): string
				if not O.isProgram(p) then return "invalid" end
				local w=width or 80
				if type(w)~="number" or not (w>=1 and w<=4096 and w==math.floor(w)) then return "" end
				local out=G.format(p.Base,w).." | "..G.format(p.Seed,w)
				for _,term in ipairs(p.Terms) do
					if #out>=w then break end
					out..=" | up("..G.format(term.Rank,w)..") x "..G.format(term.Count,w)
				end
				if #out<=w then return out end
				if w<4 then return string.sub(out,1,w) end
				return string.sub(out,1,w-3).."..."
			end
			G.Operators = O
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

end

-- Save
do
	local R = slot_R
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
			if kind == "operators" then
				local x = if reading then assert(ApexNum.Adaptive.Operators.decode(value)) else value
				return assert(ApexNum.Adaptive.Operators.encode(x))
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
			if kind=="operators" then return ApexNum.Adaptive.Operators.decode(text) end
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

end

-- Precision contexts
do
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
	-- Bounded entry points for user-controlled strings and leaderboard records.
	local function validByteBudget(maxBytes: number?): number?
		local n = maxBytes or 1048576
		return if type(n) == "number" and n >= 1 and n <= 100663296 and n == math.floor(n) then n else nil
	end
	function ApexNum.tryParse(text: any,maxBytes: number?,preserveRow: boolean?): (any,string?)
		local limit = validByteBudget(maxBytes)
		if not limit then return nil,"invalid-byte-budget" end
		if type(text) ~= "string" then return nil,"invalid-input" end
		if #text > limit then return nil,"byte-budget" end
		if string.find(text,"^%s*{") then
			local parsed,row,why = pcall(ApexNum.BEAF.parse,text)
			if not parsed then return nil,"parse-failed" end
			if not row then return nil,why end
			if preserveRow then return row,nil end
			local resolved,v = pcall(ApexNum.BEAF.resolve,row)
			if not resolved then return nil,"parse-failed" end
			if not ApexNum.isValid(v,true) or ApexNum.isNaN(v) then return nil,"invalid-value" end
			return v,nil
		end
		local ok,value = pcall(ApexNum.fromString,text)
		if not ok then return nil,"parse-failed" end
		if ApexNum.isNaN(value) and not string.match(text,"^%s*[Nn][Aa][Nn]%s*$") then return nil,"invalid-syntax-or-resource-limit" end
		if not ApexNum.isValid(value,true) then return nil,"invalid-value" end
		return value,nil
	end
	function ApexNum.lbtrydecodeBounded(score: number?,payload: string,maxBytes: number?,kind: string?): (any,string?)
		local limit = validByteBudget(maxBytes)
		if not limit then return nil,"invalid-byte-budget" end
		if type(payload) ~= "string" then return nil,"invalid-payload" end
		if #payload > limit then return nil,"byte-budget" end
		local ok,value,reason
		if kind then ok,value,reason = pcall(ApexNum.lbdecode,score,payload,kind)
		else ok,value,reason = pcall(ApexNum.lbtrydecode,score,payload) end
		if not ok then return nil,"decode-failed" end
		return value,reason
	end
	function ApexNum.getSerializedSize(value: any,wire: string?): (number?,string?)
		if not ApexNum.isValid(value,true) then return nil,"invalid-value" end
		if type(value) == "string" then local x,reason=ApexNum.tryParse(value); if not x then return nil,reason end; value=x end
		if wire == "binary" then
			if ApexNum.isSymbolic(value) or ApexNum.Adaptive.isExpression(value) then return nil,"unsupported-binary-domain" end
			local ok,data,reason=pcall(ApexNum.toBuffer,value)
			if not ok or not data then return nil,reason or "encode-failed" end
			return buffer.len(data),nil
		end
		if wire ~= nil and wire ~= "text" then return nil,"unsupported-wire" end
		local ok,text=pcall(ApexNum.toString,value)
		if not ok then return nil,"encode-failed" end
		return #text,nil
	end


end

return (ApexNum :: any) :: API
