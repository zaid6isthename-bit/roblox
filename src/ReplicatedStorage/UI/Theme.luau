local Theme = {}

Theme.Colors = {
	Background = Color3.fromRGB(13, 13, 22),
	Surface = Color3.fromRGB(22, 22, 36),
	SurfaceLight = Color3.fromRGB(32, 32, 48),
	SurfaceDark = Color3.fromRGB(17, 17, 28),
	Card = Color3.fromRGB(27, 27, 42),
	CardHover = Color3.fromRGB(35, 35, 52),
	Primary = Color3.fromRGB(255, 200, 50),
	PrimaryDim = Color3.fromRGB(200, 160, 40),
	Secondary = Color3.fromRGB(60, 160, 255),
	Success = Color3.fromRGB(60, 210, 80),
	Danger = Color3.fromRGB(220, 60, 60),
	Warning = Color3.fromRGB(255, 180, 40),
	Text = Color3.fromRGB(235, 235, 240),
	TextDim = Color3.fromRGB(145, 145, 155),
	TextMuted = Color3.fromRGB(85, 85, 95),
	TabActive = Color3.fromRGB(48, 48, 65),
	TabInactive = Color3.fromRGB(23, 23, 36),
	NavInactive = Color3.fromRGB(120, 120, 130),
	NavActive = Color3.fromRGB(255, 200, 50),
	Overlay = Color3.fromRGB(0, 0, 0),
	Scrollbar = Color3.fromRGB(55, 55, 68),
	PlotDefault = Color3.fromRGB(40, 50, 35),
	PlotOwned = Color3.fromRGB(50, 70, 45),
	PlotClaiming = Color3.fromRGB(60, 100, 50),
}

Theme.Font = {
	Bold = Enum.Font.SourceSansBold,
	Semibold = Enum.Font.SourceSansSemibold,
	Regular = Enum.Font.SourceSans,
	Light = Enum.Font.SourceSansLight,
}

Theme.Size = {
	TopBar = 56,
	BottomNav = 72,
	Corner = 8,
	SmallCorner = 4,
	Scrollbar = 4,
	PopupZ = 200,
	NavIconSize = 22,
	CardGap = 8,
}

Theme.Format = {
	Coin = "🪙",
	Income = "💠",
	Rebirth = "♻",
	Weather = "🌤",
	Event = "🎉",
	Lock = "🔒",
	Check = "✓",
	Star = "★",
	Lightning = "⚡",
	Fire = "🔥",
	Snow = "❄",
	Skull = "💀",
	Crown = "👑",
	Egg = "🥚",
	Hatch = "🐣",
	Trophy = "🏆",
}

function Theme.FormatNumber(n)
	if n >= 1e15 then
		return string.format("%.2fQ", n / 1e15)
	elseif n >= 1e12 then
		return string.format("%.2fT", n / 1e12)
	elseif n >= 1e9 then
		return string.format("%.2fB", n / 1e9)
	elseif n >= 1e6 then
		return string.format("%.2fM", n / 1e6)
	elseif n >= 1e3 then
		return string.format("%.1fK", n / 1e3)
	end
	return tostring(math.floor(n))
end

function Theme.TimeString(seconds)
	local s = math.floor(seconds)
	if s <= 0 then return "Ready!" end
	local m = math.floor(s / 60)
	s = s % 60
	if m >= 60 then
		local h = math.floor(m / 60)
		m = m % 60
		return string.format("%d:%02d:%02d", h, m, s)
	end
	return string.format("%d:%02d", m, s)
end

function Theme.GetRarityColor(rarity)
	local map = {
		Common = Color3.fromRGB(180, 180, 190),
		Uncommon = Color3.fromRGB(60, 200, 80),
		Rare = Color3.fromRGB(60, 130, 255),
		Epic = Color3.fromRGB(180, 60, 255),
		Legendary = Color3.fromRGB(255, 180, 30),
	}
	return map[rarity] or Color3.fromRGB(180, 180, 190)
end

function Theme.GetRarityGradient(rarity)
	local map = {
		Common = { Color3.fromRGB(180, 180, 190), Color3.fromRGB(150, 150, 160) },
		Uncommon = { Color3.fromRGB(60, 200, 80), Color3.fromRGB(40, 160, 60) },
		Rare = { Color3.fromRGB(60, 130, 255), Color3.fromRGB(40, 90, 200) },
		Epic = { Color3.fromRGB(180, 60, 255), Color3.fromRGB(130, 30, 200) },
		Legendary = { Color3.fromRGB(255, 180, 30), Color3.fromRGB(220, 140, 10) },
	}
	return map[rarity]
end

return Theme
