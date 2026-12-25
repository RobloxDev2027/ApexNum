--!strict
--!optimize 2
--!native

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
return {ApexNum = ApexNum, tfreeze = tfreeze, HUGE = HUGE, abs = abs, clamp = clamp, floor = floor, log10 = log10, max = max, min = min, sbyte = sbyte, sformat = sformat, sgsub = sgsub, ssub = ssub, tconcat = tconcat, tcreate = tcreate, tisfrozen = tisfrozen, tostring_ = tostring_, typeof_ = typeof_, band = band, bor = bor, sfind = sfind, slower = slower, tonumber_ = tonumber_, ceil = ceil}
