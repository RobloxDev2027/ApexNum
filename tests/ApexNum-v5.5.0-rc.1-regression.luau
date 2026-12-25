--!native
--!optimize 2
local A=require("../ApexNum")
local B=A.BEAF
local n,failed=0,0
local function check(v,why)
 n+=1
 if not v then failed+=1; print("FAIL",why) end
end
for _,pair in {{{1.1,2.3},true},{{10,1.1},true},{{2,3,4},false},{{0.1,0.2},true},{{1.1,0},false}} do
 check(A.isApproximate(A.product(pair[1]))==pair[2],"product precision "..tostring(pair[1][1]))
end
check(A.isApproximate(A.mean({1,1,2})),"mean 4/3")
check(not A.isApproximate(A.mean({2,4})),"mean 3 exact")
check(A.isApproximate(A.geometricMean({2,3})),"non-square geometric mean")
check(A.toNumber(A.geometricMean({2,8}))==4 and not A.isApproximate(A.geometricMean({2,8})),"exact geometric square")
check(A.isApproximate(A.harmonicMean({2,3})),"harmonic rounding")
check(A.toNumber(A.harmonicMean({3,3}))==3 and not A.isApproximate(A.harmonicMean({3,3})),"identical harmonic exact")
for _,style in {"BEAF","RAW","EXACT"} do check(A.format("{3,{2,3}}",3,style,80)=="{3,{2,3}}","case "..style) end
local old=A.DEFAULT_FORMAT
A.setDefaultFormat("beaf")
check(A.format("{3,{2,3}}",3,nil,80)=="{3,{2,3}}","default BEAF preserves row")
A.setDefaultFormat(old)
for _,pair in {{"{3,9007199254740992,2}","{3,9007199254740993,2}"},{"{9007199254740992,3,2}","{9007199254740993,3,2}"},{"{3,10^10000,2}","{3,10^10001,2}"},{"{3,3,9007199254740992}","{3,3,9007199254740993}"}} do
 local a,b=assert(B.parse(pair[1])),assert(B.parse(pair[2]))
 check(B.compare(a,b)==-1,"large coordinate "..pair[1])
 check(B.compare(b,a)==1,"reverse "..pair[2])
end
local complex=assert(B.parse("{10^10000}"))
local v=if B.evaluateApprox then B.evaluateApprox(complex) else nil
check(v~=nil and A.isFinite(v) and A.isApproximate(v),"explicit approximate evaluation")
check(B.evaluate(complex)==nil,"ordinary BEAF evaluation remains symbolic")
check(A.format("1.234e12345",4,"unicode",80)=="1.234 × 10¹²³⁴⁵","Unicode exponent")
check(A.format("1.234e-12345",4,"unicode",80)=="1.234 × 10⁻¹²³⁴⁵","Unicode negative exponent")
check(A.format("1.234e12345",4,"compactExponent",80)=="1.234e12.35K","compact exponent")
check(A.formatWith("1.234e12345",{Style="scientific",SignificantDigits=4,Locale="de-DE",ShowPlus=true,Lowercase=true,MaxChars=80})=="+1,234e12345","localization")
check(A.formatWith("{3,{2,3}}",{Style="raw",Locale="de-DE",ShowPlus=true,MaxChars=80})=="{3,{2,3}}","raw localization untouched")
print("checks",n,"failures",failed)
assert(failed==0)
