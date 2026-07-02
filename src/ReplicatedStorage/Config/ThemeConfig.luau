local ThemeConfig = {}

-- Visual Identity & Art Direction: Biopunk Ranch

ThemeConfig.Colors = {
	-- Core Palette
	RanchSoil = Color3.fromHex("#1A1209"),
	MutantGlow = Color3.fromHex("#39FF14"),
	VoidPurple = Color3.fromHex("#6B21A8"),
	ToxicAmber = Color3.fromHex("#F59E0B"),
	FleshPink = Color3.fromHex("#FF6B9D"),
	CrystalBlue = Color3.fromHex("#22D3EE"),
	ShinyWhite = Color3.fromHex("#F0FFF4"),
	CorruptionRed = Color3.fromHex("#DC2626"),
	
	-- UI Elements
	UISurface = Color3.fromHex("#1E1B14"),
	UIBorder = Color3.fromHex("#3D3520"),
	UISurfaceGradientBottom = Color3.fromHex("#12100B"),
	
	-- Notification Borders
	SuccessBorder = Color3.fromHex("#4ADE80"),
	WarningBorder = Color3.fromHex("#F59E0B"),
	ErrorBorder = Color3.fromHex("#DC2626"),
	EventBorder = Color3.fromHex("#A855F7"),
	RareDropBorder = Color3.fromHex("#FBBF24"),
}

-- Typography
ThemeConfig.Fonts = {
	Display = Font.fromName("FredokaOne", Enum.FontWeight.Bold), -- Fallback to GothamRounded Bold if Fredoka fails
	Body = Font.fromName("Nunito", Enum.FontWeight.SemiBold),
	Data = Font.fromName("SpaceGrotesk", Enum.FontWeight.Medium),
}

-- UI Global Rules
ThemeConfig.UIRules = {
	PanelCornerRadius = UDim.new(0, 16),
	ButtonCornerRadius = UDim.new(0, 12),
	StrokeThickness = 1.5,
	
	-- Animation
	SlideEasingStyle = Enum.EasingStyle.Back,
	SlideEasingDirection = Enum.EasingDirection.Out,
	SlideDuration = 0.4,
	HoverDarkenPercent = 0.15,
	
	-- Signature Pulse
	PulseDuration = 2.5,
}

-- Rarity Tiers config mapping directly to colors
ThemeConfig.Rarities = {
	Common = { glowColor = Color3.fromHex("#FFFFFF"), displayName = "COMMON" },
	Uncommon = { glowColor = Color3.fromHex("#4ADE80"), displayName = "UNCOMMON" },
	Rare = { glowColor = Color3.fromHex("#22D3EE"), displayName = "RARE" },
	Epic = { glowColor = Color3.fromHex("#A855F7"), displayName = "EPIC" },
	Legendary = { glowColor = Color3.fromHex("#F59E0B"), displayName = "LEGENDARY" },
	Mythic = { glowColor = Color3.fromHex("#FF6B9D"), displayName = "MYTHIC" },
	Void = { glowColor = Color3.fromHex("#6B21A8"), displayName = "VOID" },
}

return ThemeConfig
