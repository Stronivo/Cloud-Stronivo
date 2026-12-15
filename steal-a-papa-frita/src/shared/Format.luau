--!strict
-- Number formatting: 1.2K / 3.4M / 5.6B / 7.8T, times as m:ss.

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

local Format = {}

function Format.short(value: number): string
	if value ~= value then
		return "0"
	end
	local negative = value < 0
	local n = math.abs(value)
	local index = 1
	while n >= 1000 and index < #SUFFIXES do
		n /= 1000
		index += 1
	end
	local text
	if index == 1 then
		text = tostring(math.floor(n))
	elseif n >= 100 then
		text = string.format("%d%s", math.floor(n), SUFFIXES[index])
	else
		-- one decimal, trimmed: 1.0K -> 1K
		text = string.format("%.1f", math.floor(n * 10) / 10):gsub("%.0$", "") .. SUFFIXES[index]
	end
	return if negative then "-" .. text else text
end

function Format.coins(value: number): string
	return "$" .. Format.short(value)
end

function Format.time(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local h = s // 3600
	local m = (s % 3600) // 60
	local r = s % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, r)
	end
	return string.format("%d:%02d", m, r)
end

-- string.upper only handles ASCII; this also uppercases Spanish accented letters.
local ACCENTS: { [string]: string } = {
	["á"] = "Á",
	["é"] = "É",
	["í"] = "Í",
	["ó"] = "Ó",
	["ú"] = "Ú",
	["ñ"] = "Ñ",
	["ü"] = "Ü",
}

function Format.upper(text: string): string
	local result = string.upper(text)
	for lower, upper in ACCENTS do
		result = string.gsub(result, lower, upper)
	end
	return result
end

return table.freeze(Format)
