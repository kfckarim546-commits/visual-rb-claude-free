--!nonstrict
-- SkyMenu 2 (Upgraded) | LocalScript -> StarterPlayer > StarterPlayerScripts
-- Открыть/скрыть: RightShift, Insert или кнопка слева.

local Players = game:GetService("Players")
local TS = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Http = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
for _, g in pg:GetChildren() do
	if g.Name:match("^SkyMenu") then g:Destroy() end
end

local alive = true
local conns, trash = {}, {}
local function connect(sig, fn)
	local c = sig:Connect(fn)
	table.insert(conns, c)
	return c
end
local function new(class, props, kids)
	local o = Instance.new(class)
	local parent
	for k, v in props or {} do
		if k == "Parent" then parent = v else (o :: any)[k] = v end
	end
	for _, c in kids or {} do c.Parent = o end
	o.Parent = parent
	return o
end
local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function stroke(t, w, col)
	return new("UIStroke", {
		Color = col or Color3.new(1, 1, 1),
		Transparency = t,
		Thickness = w or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end
local function tw(o, t, props, style)
	local x = TS:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
	x:Play()
	return x
end
local function press(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end

------------------------------------------------ СОСТОЯНИЕ
local DEFAULTS, S, hooks, watchers, rules = {}, {}, {}, {}, {}
local function def(key, value) DEFAULTS[key] = value; S[key] = value end
local function set(key, v)
	S[key] = v
	for _, f in watchers[key] or {} do f(v) end
	if hooks[key] then hooks[key](v) end
end
local function watch(key, f)
	watchers[key] = watchers[key] or {}
	table.insert(watchers[key], f)
	f(S[key])
end

local COLORS = {
	["Белый"] = Color3.fromRGB(245, 248, 255),
	["Голубой"] = Color3.fromRGB(90, 175, 255),
	["Розовый"] = Color3.fromRGB(255, 110, 185),
	["Фиолетовый"] = Color3.fromRGB(160, 110, 255),
	["Мятный"] = Color3.fromRGB(70, 225, 175),
	["Золотой"] = Color3.fromRGB(255, 195, 70),
	["Красный"] = Color3.fromRGB(255, 80, 95),
	["Изумруд"] = Color3.fromRGB(65, 220, 130),
}
local COLOR_NAMES = { "Белый", "Голубой", "Розовый", "Фиолетовый", "Мятный", "Золотой", "Красный", "Изумруд" }
local THEMES = {
	["Небо"] = { Color3.fromRGB(10, 40, 165), Color3.fromRGB(135, 195, 240) },
	["Ночь"] = { Color3.fromRGB(7, 7, 22), Color3.fromRGB(65, 45, 135) },
	["Сакура"] = { Color3.fromRGB(130, 50, 120), Color3.fromRGB(250, 175, 210) },
	["Океан"] = { Color3.fromRGB(0, 45, 80), Color3.fromRGB(45, 185, 190) },
	["Закат"] = { Color3.fromRGB(70, 25, 100), Color3.fromRGB(250, 135, 95) },
	["Графит"] = { Color3.fromRGB(18, 20, 25), Color3.fromRGB(70, 76, 88) },
	["Аврора"] = { Color3.fromRGB(12, 55, 65), Color3.fromRGB(120, 255, 195) },
}
local function assetUrl(text)
	local id = tostring(text):match("(%d+)")
	return id and ("rbxthumb://type=Asset&id=%s&w=420&h=420"):format(id) or ""
end
local function getChar()
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if h and r and h.Health > 0 then return c, h, r end
	return nil, nil, nil
end
local function tint(name, t, offset)
	if S.rainbow then return Color3.fromHSV(((t or os.clock()) * 0.14 + (offset or 0)) % 1, 0.7, 1) end
	return COLORS[name] or COLORS["Белый"]
end

for k, v in {
	-- UI
	accent = "Голубой", theme = "Небо", corner = 24, windowAlpha = 4, panelAlpha = 38,
	bgAlpha = 8, bgImage = "", photo = "", particles = true, glow = true, uiScale = 100,
	-- ESP (реальный + превью)
	espEnabled = true, espHighlight = true, espBox = true, espBoxStyle = "Углы",
	espSkeleton = false, espTracers = false, espHp = true, espName = true, espDist = true,
	espTeamCheck = false, espMaxDist = 600,
	skeleton = true, hp = true, name = true, rainbow = false,
	espColor = "Белый", previewHp = 75, spin = true, action = "Стоять",
	selfGlow = false, selfColor = "Розовый", selfFill = 70, selfPulse = true,
	-- AIM + Прицел + Камера
	aimEnabled = false, aimSmooth = 18, aimFov = 140, aimShowFov = true,
	aimPart = "Голова", aimTeamCheck = true, aimWallCheck = true, aimHoldRmb = false,
	cross = false, crossStyle = "Крест", crossColor = "Мятный", crossSize = 11, crossGap = 6,
	crossThick = 2, crossSpin = 0, crossPulse = false, fovOn = false, fov = 70, fps = false,
	-- Визуалы / Мир / Аура
	sky = "Как в игре", customTime = false, clock = 14, timeFlow = 0, fullbright = false,
	filter = "Нет", blur = 0, motionBlur = false, bloom = 0, rays = 0, bars = false,
	aura = "Нет", auraSpeed = 2, auraRadius = 3, auraRealistic = true,
	trail = false, trailColor = "Фиолетовый", jumpRing = false,
	weather = "Нет", weatherRate = 120,
	moveAnim = "Как в игре", jumpAnim = "Как в игре", texture = "Как в игре", potato = false,
} do def(k, v) end

------------------------------------------------ КАРКАС ОКНА
local gui = new("ScreenGui", { Name = "SkyMenu2", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 50, Parent = pg })
local UI = {}
local W, H = 840, 485
UI.win = new("Frame", {
	Parent = gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(W, H), BackgroundColor3 = Color3.new(1, 1, 1), Active = true,
})
UI.corner = corner(24); UI.corner.Parent = UI.win
UI.scale = new("UIScale", { Parent = UI.win })
UI.grad = new("UIGradient", { Parent = UI.win, Rotation = 90 })
UI.border = stroke(0.15, 1.8); UI.border.Parent = UI.win
UI.borderGrad = new("UIGradient", { Parent = UI.border })
UI.bg = new("ImageLabel", { Parent = UI.win, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop }, { corner(24) })
UI.stars = new("Frame", { Parent = UI.win, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2 })
local stars = {}
for i = 1, 32 do
	local s = math.random(3, 7)
	stars[i] = {
		o = new("Frame", { Parent = UI.stars, Size = UDim2.fromOffset(s, s), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, { corner(8) }),
		x = math.random(), y = math.random(), v = 0.015 + math.random() * 0.04, p = math.random() * 6,
	}
end

UI.header = new("Frame", { Parent = UI.win, Size = UDim2.new(1, 0, 0, 58), BackgroundTransparency = 1, Active = true, ZIndex = 3 })
UI.tabs = new("Frame", { Parent = UI.header, Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(500, 40), BackgroundColor3 = Color3.fromRGB(10, 15, 30), BackgroundTransparency = 0.45 }, { corner(20), stroke(0.82) })
UI.pill = new("Frame", { Parent = UI.tabs, Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(120, 32), BackgroundTransparency = 0.15 }, { corner(16), stroke(0.55) })
UI.gear = new("TextButton", {
	Parent = UI.header, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 7),
	Size = UDim2.fromOffset(46, 46), Text = "⚙️", TextSize = 22, Font = Enum.Font.GothamMedium,
	TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = Color3.fromRGB(15, 22, 42),
	BackgroundTransparency = 0.3, AutoButtonColor = false,
}, { corner(23), stroke(0.55, 1.3) })

local panels = {}
local function glass(pos, size)
	local f = new("Frame", { Parent = UI.win, Position = pos, Size = size, BackgroundColor3 = Color3.fromRGB(10, 14, 28), ZIndex = 3 }, { corner(20), stroke(0.82) })
	table.insert(panels, f)
	return f
end
UI.content = glass(UDim2.fromOffset(14, 68), UDim2.fromOffset(516, H - 82))
UI.preview = glass(UDim2.fromOffset(542, 68), UDim2.fromOffset(W - 556, H - 82))
UI.toast = new("TextLabel", {
	Parent = UI.win, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 14),
	Size = UDim2.fromOffset(410, 38), BackgroundColor3 = Color3.fromRGB(10, 14, 28), Visible = false,
	TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamMedium, TextSize = 13, ZIndex = 20,
}, { corner(19), stroke(0.6) })
local toastId = 0
local function notify(text)
	toastId += 1
	local id = toastId
	UI.toast.Text = "✨ " .. text
	UI.toast.Visible = true
	UI.toast.Position = UDim2.new(0.5, 0, 1, 34)
	tw(UI.toast, 0.5, { Position = UDim2.new(0.5, 0, 1, 12) }, Enum.EasingStyle.Back)
	task.delay(2.5, function() if id == toastId then UI.toast.Visible = false end end)
end

------------------------------------------------ КОМПОНЕНТЫ
local pages, page, order = {}, nil, 0
local function makePage(name)
	page = new("ScrollingFrame", {
		Parent = UI.content, Size = UDim2.new(1, -12, 1, -20), Position = UDim2.fromOffset(6, 10),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, Visible = false,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, {
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 11), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8) }),
	})
	pages[name] = page
end
local function row(h)
	order += 1
	local r = new("Frame", {
		Parent = page, LayoutOrder = order, Size = UDim2.new(1, 0, 0, h),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.94, BorderSizePixel = 0,
	}, { corner(13), stroke(0.91) })
	r.MouseEnter:Connect(function() tw(r, 0.25, { BackgroundTransparency = 0.87 }) end)
	r.MouseLeave:Connect(function() tw(r, 0.35, { BackgroundTransparency = 0.94 }) end)
	return r
end
local function label(parent, text, size, pos)
	return new("TextLabel", {
		Parent = parent, Text = text, Size = size, Position = pos or UDim2.fromOffset(14, 0),
		BackgroundTransparency = 1, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamMedium,
		TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	})
end
local function section(text)
	order += 1
	new("TextLabel", {
		Parent = page, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1,
		Text = "  ✦  " .. text, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 0.22,
		Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
	})
end
local function toggle(text, key)
	local r = row(42)
	label(r, text, UDim2.new(1, -76, 1, 0))
	local b = new("TextButton", { Parent = r, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(48, 26) }, { corner(13), stroke(0.7) })
	local k = new("Frame", { Parent = b, AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = Color3.new(1, 1, 1) }, { corner(10) })
	local function paint()
		local v = S[key]
		tw(b, 0.3, { BackgroundColor3 = v and COLORS[S.accent] or Color3.fromRGB(70, 78, 98), BackgroundTransparency = v and 0.05 or 0.45 })
		tw(k, 0.4, { Position = UDim2.new(0, v and 25 or 3, 0.5, 0) }, Enum.EasingStyle.Back)
	end
	watch(key, paint)
	watch("accent", paint)
	b.Activated:Connect(function() set(key, not S[key]) end)
end
local dragSlider
local function slider(text, key, min, max)
	rules[key] = { min = min, max = max }
	local r = row(56)
	label(r, text, UDim2.new(1, -80, 0, 30))
	local val = label(r, "", UDim2.fromOffset(56, 30), UDim2.new(1, -70, 0, 0))
	val.TextXAlignment = Enum.TextXAlignment.Right
	local hit = new("TextButton", { Parent = r, Text = "", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 27), Size = UDim2.new(1, -32, 0, 26) })
	local track = new("Frame", { Parent = hit, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.84 }, { corner(3) })
	local fill = new("Frame", { Parent = track, BorderSizePixel = 0 }, { corner(3) })
	local knob = new("Frame", { Parent = track, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(17, 17), BackgroundColor3 = Color3.new(1, 1, 1) }, { corner(9) })
	local ring = stroke(0.35, 3); ring.Parent = knob
	watch(key, function(v)
		local a = math.clamp((v - min) / (max - min), 0, 1)
		tw(fill, 0.15, { Size = UDim2.fromScale(a, 1) })
		tw(knob, 0.15, { Position = UDim2.fromScale(a, 0.5) })
		val.Text = tostring(v)
	end)
	watch("accent", function(v) fill.BackgroundColor3 = COLORS[v]; ring.Color = COLORS[v] end)
	local function update(x)
		local a = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		set(key, math.round(min + a * (max - min)))
	end
	local owner = page
	hit.InputBegan:Connect(function(i)
		if press(i) then
			dragSlider = update
			owner.ScrollingEnabled = false
			update(i.Position.X)
		end
	end)
end
local function dropdown(text, key, options)
	rules[key] = { options = options }
	local r = row(42)
	r.ClipsDescendants = true
	label(r, text, UDim2.new(0.45, -14, 0, 42))
	local b = new("TextButton", {
		Parent = r, Position = UDim2.new(0.45, 0, 0, 6), Size = UDim2.new(0.55, -8, 0, 30),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.87, AutoButtonColor = false,
		TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Gotham, TextSize = 13,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, { corner(10) })
	local open = false
	local function setOpen(v)
		open = v
		tw(r, 0.4, { Size = UDim2.new(1, 0, 0, v and 48 + #options * 32 or 42) })
		b.Text = S[key] .. (v and "  ▴" or "  ▾")
	end
	for i, opt in options do
		local o = new("TextButton", {
			Parent = r, Position = UDim2.fromOffset(8, 12 + i * 32), Size = UDim2.new(1, -16, 0, 29),
			Text = opt, Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = Color3.new(1, 1, 1),
			AutoButtonColor = false,
		}, { corner(9) })
		local function paint()
			local on = S[key] == opt
			tw(o, 0.25, { BackgroundColor3 = on and COLORS[S.accent] or Color3.new(1, 1, 1), BackgroundTransparency = on and 0.35 or 0.93 })
		end
		watch(key, paint)
		watch("accent", paint)
		o.Activated:Connect(function() set(key, opt); setOpen(false) end)
	end
	watch(key, function() b.Text = S[key] .. (open and "  ▴" or "  ▾") end)
	b.Activated:Connect(function() setOpen(not open) end)
end
local function button(text, fn)
	local r = row(39)
	local b = new("TextButton", {
		Parent = r, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = text,
		TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamMedium, TextSize = 14,
	})
	b.Activated:Connect(function()
		r.BackgroundColor3 = COLORS[S.accent]
		r.BackgroundTransparency = 0.3
		tw(r, 0.6, { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.94 })
		fn()
	end)
end
local function input(placeholder)
	local r = row(40)
	return new("TextBox", {
		Parent = r, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -28, 1, 0),
		BackgroundTransparency = 1, Text = "", PlaceholderText = placeholder,
		PlaceholderColor3 = Color3.fromRGB(165, 178, 200), TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.Gotham, TextSize = 13, ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true,
	})
end
local function imageSetting(title, key)
	section(title)
	local box = input("Asset ID или rbxassetid://...")
	button("✅ Применить", function()
		local id = box.Text:match("(%d+)")
		if id then set(key, id); notify("Применено. Проверь ID и модерацию") else notify("Введи числовой Asset ID") end
	end)
	button("🗑️ Убрать", function() set(key, ""); box.Text = "" end)
end

------------------------------------------------ СВЕТ, НЕБО, ФИЛЬТРЫ
local keys = { "ClockTime", "Brightness", "Ambient", "OutdoorAmbient", "GlobalShadows", "FogEnd" }
local base = {}
for _, k in keys do base[k] = (Lighting :: any)[k] end
local fx = {
	blur = new("BlurEffect", { Size = 0, Parent = Lighting }),
	cc = new("ColorCorrectionEffect", { Parent = Lighting }),
	bloom = new("BloomEffect", { Intensity = 0, Size = 28, Threshold = 1, Parent = Lighting }),
	rays = new("SunRaysEffect", { Intensity = 0, Parent = Lighting }),
}
for _, e in fx do table.insert(trash, e) end
local SKIES = {
	["Рассвет"] = { 6.4, Color3.fromRGB(255, 185, 160), 0.32 },
	["Ясный день"] = { 13, Color3.fromRGB(175, 215, 255), 0.22 },
	["Золотой час"] = { 16.8, Color3.fromRGB(255, 195, 120), 0.33 },
	["Закат"] = { 17.7, Color3.fromRGB(255, 130, 105), 0.38 },
	["Ночь"] = { 0, Color3.fromRGB(55, 60, 120), 0.35 },
	["Аниме"] = { 10.5, Color3.fromRGB(105, 165, 255), 0.28 },
	["Конфетное"] = { 15, Color3.fromRGB(255, 160, 225), 0.36 },
	["Туман"] = { 9, Color3.fromRGB(200, 205, 215), 0.55 },
	["Токсичное"] = { 14, Color3.fromRGB(160, 240, 120), 0.42 },
	["Аврора"] = { 21.5, Color3.fromRGB(95, 235, 195), 0.34 },
}
local FILTERS = {
	["Кино"] = { Color3.fromRGB(255, 238, 215), -0.1, 0.22 },
	["Ретро"] = { Color3.fromRGB(255, 218, 175), -0.35, 0.1 },
	["Ч/Б"] = { Color3.new(1, 1, 1), -1, 0.2 },
	["Тёплый"] = { Color3.fromRGB(255, 225, 195), 0.15, 0.08 },
	["Холодный"] = { Color3.fromRGB(200, 225, 255), 0.05, 0.1 },
	["Киберпанк"] = { Color3.fromRGB(240, 195, 255), 0.5, 0.3 },
	["Сочный"] = { Color3.new(1, 1, 1), 0.55, 0.15 },
}
local myAtmo, hidden = new("Atmosphere", {}), {}
table.insert(trash, myAtmo)
local function applyLighting()
	for _, k in keys do (Lighting :: any)[k] = base[k] end
	local p = SKIES[S.sky]
	if p then
		for _, o in Lighting:GetChildren() do
			if o:IsA("Atmosphere") and o ~= myAtmo then hidden[o] = true; o.Parent = nil end
		end
		myAtmo.Color, myAtmo.Decay, myAtmo.Density, myAtmo.Haze = p[2], p[2], p[3], 1.5
		myAtmo.Parent = Lighting
		Lighting.ClockTime = p[1]
	else
		myAtmo.Parent = nil
		for o in hidden do o.Parent = Lighting end
		table.clear(hidden)
	end
	if S.customTime then Lighting.ClockTime = S.clock end
	if S.fullbright then
		Lighting.Brightness = 2.5
		Lighting.Ambient = Color3.fromRGB(185, 185, 185)
		Lighting.OutdoorAmbient = Color3.fromRGB(185, 185, 185)
		Lighting.FogEnd = 100000
	end
	if S.fullbright or S.potato then Lighting.GlobalShadows = false end
	local f = FILTERS[S.filter]
	fx.cc.TintColor = f and f[1] or Color3.new(1, 1, 1)
	fx.cc.Saturation = f and f[2] or 0
	fx.cc.Contrast = f and f[3] or 0
	fx.bloom.Intensity = S.bloom / 100
	fx.bloom.Enabled = S.bloom > 0 and not S.potato
	fx.rays.Intensity = S.rays / 100
	fx.rays.Enabled = S.rays > 0 and not S.potato
end
for _, k in { "sky", "customTime", "clock", "fullbright", "filter", "bloom", "rays" } do hooks[k] = applyLighting end

------------------------------------------------ ТЕКСТУРЫ И POTATO
local MATERIALS = {
	["Гладкий пластик"] = Enum.Material.SmoothPlastic, ["Неон"] = Enum.Material.Neon,
	["Лёд"] = Enum.Material.Ice, ["Дерево"] = Enum.Material.WoodPlanks,
	["Металл"] = Enum.Material.Metal, ["Стекло"] = Enum.Material.Glass, ["Силовое поле"] = Enum.Material.ForceField,
}
local originals = {}
local function inCharacter(o)
	local m = o:FindFirstAncestorWhichIsA("Model")
	while m do
		if m:FindFirstChildOfClass("Humanoid") then return true end
		m = m:FindFirstAncestorWhichIsA("Model")
	end
	return false
end
local function remember(o, props)
	if not originals[o] then
		local t = {}
		for _, p in props do t[p] = (o :: any)[p] end
		originals[o] = t
	end
	return originals[o]
end
local function styleObject(o)
	if o.Name:match("^SkyMenu") or o:IsDescendantOf(workspace.CurrentCamera) then return end
	if o:IsA("BasePart") and not o:IsA("Terrain") then
		if inCharacter(o) then return end
		local t = remember(o, { "Material", "Reflectance", "CastShadow" })
		o.Material = MATERIALS[S.texture] or (S.potato and Enum.Material.SmoothPlastic) or t.Material
		o.Reflectance = S.potato and 0 or t.Reflectance
		o.CastShadow = not S.potato and t.CastShadow
	elseif o:IsA("Decal") then
		if inCharacter(o) then return end
		local t = remember(o, { "Transparency" })
		o.Transparency = S.potato and 1 or t.Transparency
	elseif o:IsA("ParticleEmitter") or o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles") then
		if inCharacter(o) then return end
		local t = remember(o, { "Enabled" })
		o.Enabled = not S.potato and t.Enabled
	end
end
local styleRun = 0
local function applyWorldStyle()
	styleRun += 1
	local run = styleRun
	applyLighting()
	task.spawn(function()
		if S.texture == "Как в игре" and not S.potato then
			for o, props in originals do
				for p, v in props do (o :: any)[p] = v end
			end
			table.clear(originals)
			return
		end
		for i, o in workspace:GetDescendants() do
			if run ~= styleRun or not alive then return end
			styleObject(o)
			if i % 1500 == 0 then task.wait() end
		end
	end)
end
hooks.texture, hooks.potato = applyWorldStyle, applyWorldStyle
connect(workspace.DescendantAdded, function(o)
	if S.texture ~= "Как в игре" or S.potato then task.defer(styleObject, o) end
end)

------------------------------------------------ АУРЫ (ВКЛЮЧАЯ РЕАЛИСТИЧНУЮ)
local AURA_NAMES = {
	"Нет", "Реалистичная", "Орбита", "Сакура", "Огонь", "Нимб",
	"Спираль", "ДНК", "Галактика", "Крылья", "Щит", "Радуга",
}
local AURAS = {
	["Реалистичная"] = { 32, Color3.fromRGB(220, 240, 255) },
	["Орбита"] = { 12, Color3.fromRGB(100, 185, 255) },
	["Сакура"] = { 20, Color3.fromRGB(255, 150, 200) },
	["Огонь"] = { 24, Color3.fromRGB(255, 125, 35) },
	["Нимб"] = { 22, Color3.fromRGB(255, 225, 110) },
	["Спираль"] = { 26, Color3.fromRGB(80, 240, 190) },
	["ДНК"] = { 28, Color3.fromRGB(190, 120, 255) },
	["Галактика"] = { 36, Color3.fromRGB(150, 140, 255) },
	["Крылья"] = { 28, Color3.fromRGB(230, 245, 255) },
	["Щит"] = { 40, Color3.fromRGB(90, 230, 255) },
	["Радуга"] = { 26, Color3.new(1, 1, 1) },
}
local function auraOffset(kind, i, n, t)
	local u, r = i / n, S.auraRadius
	local a = u * math.pi * 2 + t
	local c, s = math.cos, math.sin
	if kind == "Реалистичная" then
		-- Органичный дрейф: мягкие вихри, восходящий поток и естественное колебание
		local seed = i * 1.731
		local driftR = r * (0.45 + 0.55 * ((math.sin(t * 0.9 + seed) + 1) * 0.5))
		local ang = seed + t * (0.45 + (i % 5) * 0.08) + math.sin(t * 1.4 + seed) * 0.35
		local yCycle = (t * 0.28 + u * 1.3) % 1
		local y = -2.4 + yCycle * 5.8 + math.cos(t * 1.7 + seed) * 0.22
		return Vector3.new(c(ang) * driftR, y, s(ang) * driftR)
	elseif kind == "Нимб" then
		return Vector3.new(c(a) * 1.3, 3.2 + s(t * 2) * 0.15, s(a) * 1.3)
	elseif kind == "Огонь" then
		local y = (t * 0.6 + u) % 1
		return Vector3.new(c(i * 2.4) * r * (1 - y) * 0.7, -2.7 + y * 6, s(i * 2.4) * r * (1 - y) * 0.7)
	elseif kind == "Сакура" then
		local y = 1 - (t * 0.18 + u) % 1
		return Vector3.new(c(a) * r, -2.7 + y * 6.5, s(a) * r)
	elseif kind == "Спираль" then
		local b = u * math.pi * 6 + t
		return Vector3.new(c(b) * r, -2.7 + u * 6.2, s(b) * r)
	elseif kind == "ДНК" then
		local b = u * math.pi * 4 + t + (i % 2) * math.pi
		return Vector3.new(c(b) * r * 0.75, -2.7 + u * 6.2, s(b) * r * 0.75)
	elseif kind == "Галактика" then
		local d = 1 + (i % 6) / 5 * r
		local b = u * math.pi * 2 + t * 2.5 / d
		return Vector3.new(c(b) * d, -1.8 + s(b + i) * 0.3, s(b) * d)
	elseif kind == "Крылья" then
		local side = i % 2 == 0 and 1 or -1
		local flap = s(t * 2) * 0.35
		local x = 0.6 + u * r
		return Vector3.new(side * x * c(flap), 0.6 + s(u * math.pi) * 1.8 + x * s(flap) - (i % 3) * 0.45, 0.9)
	elseif kind == "Щит" then
		local y = 1 - 2 * (i - 0.5) / n
		local q = math.sqrt(1 - y * y)
		local b = i * 2.39996 + t
		return Vector3.new(c(b) * q, y, s(b) * q) * (r + 1)
	end
	return Vector3.new(c(a) * r, s(a * 2) * 1.2, s(a) * r)
end
local function newAura(parent) return { parent = parent, kind = nil, parts = {} } end
local function stepAura(au, root, t)
	local d = AURAS[S.aura]
	local kind = (d and root) and S.aura or nil
	if au.kind ~= kind then
		for _, p in au.parts do p:Destroy() end
		table.clear(au.parts)
		au.kind = kind
		if kind then
			local realistic = (kind == "Реалистичная") and S.auraRealistic
			for i = 1, d[1] do
				local sz = realistic and (0.12 + (i % 4) * 0.055) or 0.26
				table.insert(au.parts, new("Part", {
					Name = "SkyMenuAura",
					Shape = Enum.PartType.Ball,
					Size = Vector3.one * sz,
					Material = realistic and Enum.Material.SmoothPlastic or Enum.Material.Neon,
					Color = realistic and COLORS[S.accent] or d[2],
					Transparency = realistic and 0.35 or 0,
					Anchored = true,
					CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
					Parent = au.parent,
				}))
			end
		end
	end
	if not kind or not root then return end
	local frame = CFrame.new(root.Position)
	if kind == "Крылья" then
		local _, yaw = root.CFrame:ToOrientation()
		frame *= CFrame.Angles(0, yaw, 0)
	end
	local realistic = (kind == "Реалистичная") and S.auraRealistic
	for i, p in au.parts do
		local off = auraOffset(kind, i, #au.parts, t * S.auraSpeed * (realistic and 0.4 or 0.6))
		p.CFrame = frame * CFrame.new(off)
		if realistic then
			p.Color = COLORS[S.accent] or d[2]
			p.Transparency = math.clamp(0.25 + (math.sin(t * 2.2 + i) + 1) * 0.3, 0.15, 0.85)
		elseif kind == "Радуга" then
			p.Color = Color3.fromHSV((i / #au.parts + t * 0.15) % 1, 0.75, 1)
		end
	end
end
local worldAura = newAura(workspace.CurrentCamera)

------------------------------------------------ СВОЯ ПОДСВЕТКА, ШЛЕЙФ, ПРЫЖОК, ПОГОДА
local glowFx = new("Highlight", { Name = "SkyMenuGlow", Enabled = false, DepthMode = Enum.HighlightDepthMode.Occluded, Parent = gui })
local trailFx
local function buildTrail()
	if trailFx then
		for _, o in trailFx do o:Destroy() end
		trailFx = nil
	end
	local _, _, root = getChar()
	if not S.trail or not root then return end
	local a0 = new("Attachment", { Position = Vector3.new(0, 1, 0), Parent = root })
	local a1 = new("Attachment", { Position = Vector3.new(0, -1.5, 0), Parent = root })
	local tr = new("Trail", {
		Attachment0 = a0, Attachment1 = a1, Lifetime = 0.7, LightEmission = 1, FaceCamera = true,
		Color = ColorSequence.new(COLORS[S.trailColor], Color3.new(1, 1, 1)),
		Transparency = NumberSequence.new(0.15, 1), Parent = root,
	})
	trailFx = { tr, a0, a1 }
end
hooks.trail, hooks.trailColor = buildTrail, buildTrail
local function jumpRing(root)
	local ring = new("Part", {
		Name = "SkyMenuRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 2, 2),
		CFrame = CFrame.new(root.Position - Vector3.yAxis * 2.8) * CFrame.Angles(0, 0, math.pi / 2),
		Material = Enum.Material.Neon, Color = COLORS[S.accent], Transparency = 0.25,
		Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Parent = workspace.CurrentCamera,
	})
	tw(ring, 0.7, { Size = Vector3.new(0.05, 16, 16), Transparency = 1 })
	task.delay(0.75, function() ring:Destroy() end)
end
local WEATHER = {
	["Снег"] = { Color3.new(1, 1, 1), 9, 0.25, 0.4 },
	["Дождь"] = { Color3.fromRGB(160, 200, 255), 55, 0.16, 0.2 },
	["Лепестки"] = { Color3.fromRGB(255, 160, 205), 7, 0.35, 0.8 },
	["Светлячки"] = { Color3.fromRGB(230, 255, 110), 2, 0.22, 1 },
}
local sky = new("Part", { Name = "SkyMenuWeather", Size = Vector3.new(90, 1, 90), Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false })
local emitter = new("ParticleEmitter", { Parent = sky, Enabled = false, EmissionDirection = Enum.NormalId.Bottom, LightEmission = 0.8 })
table.insert(trash, sky)
local function applyWeather()
	local w = WEATHER[S.weather]
	emitter.Enabled = w ~= nil
	emitter:Clear()
	if not w then sky.Parent = nil; return end
	emitter.Color = ColorSequence.new(w[1])
	emitter.Speed = NumberRange.new(w[2] * 0.8, w[2] * 1.2)
	emitter.Size = NumberSequence.new(w[3])
	emitter.SpreadAngle = Vector2.new(25, 25) * w[4]
	emitter.Lifetime = NumberRange.new(math.clamp(40 / w[2], 0.8, 9))
	emitter.Rate = S.weatherRate
	sky.Parent = workspace.CurrentCamera
end
hooks.weather, hooks.weatherRate = applyWeather, applyWeather

------------------------------------------------ АНИМАЦИИ
local ANIMS = { "Как в игре", "Ниндзя", "Зомби", "Робот" }
local MOVES = {
	["Ниндзя"] = { walk = 656121766, run = 656118852 },
	["Зомби"] = { walk = 616168032, run = 616163682 },
	["Робот"] = { walk = 616095330, run = 616091570 },
}
local JUMPS = { ["Ниндзя"] = 656117878, ["Зомби"] = 616161997, ["Робот"] = 616090535 }
local animBase = {}
local function applyAnims()
	local char, hum = getChar()
	if not char then return end
	if hum.RigType ~= Enum.HumanoidRigType.R15 then
		if S.moveAnim ~= "Как в игре" or S.jumpAnim ~= "Как в игре" then notify("Эти анимации работают только на R15") end
		return
	end
	local animate = char:FindFirstChild("Animate")
	if not animate then notify("В персонаже нет скрипта Animate"); return end
	local m = MOVES[S.moveAnim]
	local want = { walk = m and m.walk, run = m and m.run, jump = JUMPS[S.jumpAnim] }
	for _, slot in { "walk", "run", "jump" } do
		local folder = animate:FindFirstChild(slot)
		local a = folder and folder:FindFirstChildWhichIsA("Animation")
		if a then
			animBase[a] = animBase[a] or a.AnimationId
			a.AnimationId = want[slot] and ("rbxassetid://" .. want[slot]) or animBase[a]
		end
	end
	if animate:IsA("LocalScript") then
		animate.Enabled = false
		local animator = hum:FindFirstChildOfClass("Animator")
		if animator then
			for _, tr in animator:GetPlayingAnimationTracks() do tr:Stop(0.1) end
		end
		task.defer(function() if animate.Parent then animate.Enabled = true end end)
	end
end
hooks.moveAnim, hooks.jumpAnim = applyAnims, applyAnims

------------------------------------------------ ЭКРАН: ПРИЦЕЛ, FOV, FPS, КИНОПОЛОСЫ, ESP
local hud = new("ScreenGui", { Name = "SkyMenuHud", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 40, Parent = pg })
table.insert(trash, hud)
local espLayer = new("Frame", { Parent = hud, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })

local C = { arms = {} }
C.root = new("Frame", { Parent = hud, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1 })
for i = 1, 4 do C.arms[i] = new("Frame", { Parent = C.root, AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0 }, { corner(3) }) end
C.dot = new("Frame", { Parent = C.root, AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0 }, { corner(8) })
C.ring = new("Frame", { Parent = C.root, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1 }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(0, 2) })

-- Круг FOV для Aim
C.fovCircle = new("Frame", {
	Parent = hud, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 1, Visible = false,
}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(0.25, 1.5) })

C.fps = new("TextLabel", { Parent = hud, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 64), Size = UDim2.fromOffset(102, 32), BackgroundColor3 = Color3.fromRGB(10, 14, 28), BackgroundTransparency = 0.25, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 14 }, { corner(16), stroke(0.7) })
C.top = new("Frame", { Parent = hud, Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(), BorderSizePixel = 0 })
C.bottom = new("Frame", { Parent = hud, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(), BorderSizePixel = 0 })
watch("bars", function(v)
	local size = UDim2.fromScale(1, v and 0.1 or 0)
	tw(C.top, 0.7, { Size = size })
	tw(C.bottom, 0.7, { Size = size })
end)

local function stepCross(t)
	C.root.Visible = S.cross
	if S.cross then
		local pulse = S.crossPulse and (math.sin(t * 4) + 1) * 2 or 0
		local s, g, th = S.crossSize, S.crossGap + pulse, S.crossThick
		local style = S.crossStyle
		local color = tint(S.crossColor, t)
		local lines = style == "Крест" or style == "Крест + круг" or style == "Т"
		local dirs = { Vector2.new(1, 0), Vector2.new(-1, 0), Vector2.new(0, 1), Vector2.new(0, -1) }
		for i, d in dirs do
			local a = C.arms[i]
			a.Visible = lines and not (style == "Т" and i == 4)
			a.Position = UDim2.fromOffset(d.X * (g + s / 2), d.Y * (g + s / 2))
			a.Size = d.X ~= 0 and UDim2.fromOffset(s, th) or UDim2.fromOffset(th, s)
			a.BackgroundColor3 = color
		end
		C.dot.Visible = style ~= "Круг"
		local ds = style == "Точка" and th * 3 + pulse or th + 1
		C.dot.Size = UDim2.fromOffset(ds, ds)
		C.dot.BackgroundColor3 = color
		C.ring.Visible = style == "Круг" or style == "Крест + круг"
		C.ring.Size = UDim2.fromOffset((g + s) * 2, (g + s) * 2)
		local rs = C.ring:FindFirstChildOfClass("UIStroke")
		rs.Color, rs.Thickness = color, th
		C.root.Rotation = (t * S.crossSpin * 30) % 360
	end

	C.fovCircle.Visible = S.aimEnabled and S.aimShowFov
	if C.fovCircle.Visible then
		local d = S.aimFov * 2
		C.fovCircle.Size = UDim2.fromOffset(d, d)
		local fs = C.fovCircle:FindFirstChildOfClass("UIStroke")
		if fs then fs.Color = COLORS[S.accent] or Color3.new(1, 1, 1) end
	end
end

------------------------------------------------ РАБОЧИЙ ESP ПО ИГРОКАМ
local espObjects = {}
local function clearPlayerEsp(plr)
	local e = espObjects[plr]
	if not e then return end
	if e.hl then e.hl:Destroy() end
	if e.box then e.box:Destroy() end
	if e.hpBg then e.hpBg:Destroy() end
	if e.tag then e.tag:Destroy() end
	if e.tracer then e.tracer:Destroy() end
	for _, ln in e.lines or {} do ln:Destroy() end
	espObjects[plr] = nil
end
local function ensurePlayerEsp(plr)
	if espObjects[plr] then return espObjects[plr] end
	local hl = new("Highlight", {
		Name = "SkyMenuEspHl", DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
		FillTransparency = 0.72, OutlineTransparency = 0, Parent = gui,
	})
	local box = new("Frame", {
		Parent = espLayer, BackgroundTransparency = 1, Visible = false,
	}, { stroke(0, 1.4) })
	local corners = {}
	for i, c in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
		local at = Vector2.new(c[1], c[2])
		corners[i * 2 - 1] = new("Frame", { Parent = box, AnchorPoint = at, Position = UDim2.fromScale(c[1], c[2]), Size = UDim2.new(0.28, 0, 0, 2), BorderSizePixel = 0 })
		corners[i * 2] = new("Frame", { Parent = box, AnchorPoint = at, Position = UDim2.fromScale(c[1], c[2]), Size = UDim2.new(0, 2, 0.17, 0), BorderSizePixel = 0 })
	end
	local hpBg = new("Frame", {
		Parent = espLayer, BackgroundColor3 = Color3.fromRGB(25, 28, 38), BackgroundTransparency = 0.25,
		BorderSizePixel = 0, Visible = false,
	}, { corner(2) })
	local hpFill = new("Frame", {
		Parent = hpBg, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 1), BorderSizePixel = 0,
	}, { corner(2) })
	local tag = new("TextLabel", {
		Parent = espLayer, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(240, 18),
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 12,
		TextStrokeTransparency = 0.25, Visible = false,
	})
	local tracer = new("Frame", {
		Parent = espLayer, AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, Visible = false,
	})
	local lines = {}
	for i = 1, 14 do
		lines[i] = new("Frame", { Parent = espLayer, AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, Visible = false })
	end
	local rec = { hl = hl, box = box, corners = corners, hpBg = hpBg, hpFill = hpFill, tag = tag, tracer = tracer, lines = lines }
	espObjects[plr] = rec
	return rec
end

local BONES15 = {
	{ "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
	{ "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
local BONES6 = { { "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" }, { "Torso", "Left Leg" }, { "Torso", "Right Leg" } }

local function stepEsp(camera, t)
	local _, _, myRoot = getChar()
	local screenSize = hud.AbsoluteSize
	local bottomCenter = Vector2.new(screenSize.X * 0.5, screenSize.Y)

	for plr, rec in espObjects do
		if plr.Parent ~= Players then
			clearPlayerEsp(plr)
		end
	end

	for _, plr in Players:GetPlayers() do
		if plr == player then continue end
		local rec = ensurePlayerEsp(plr)
		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local sameTeam = S.espTeamCheck and player.Team ~= nil and plr.Team == player.Team
		local dist = (myRoot and hrp) and (hrp.Position - myRoot.Position).Magnitude or 0
		local valid = S.espEnabled and char and hum and hrp and hum.Health > 0 and not sameTeam and dist <= S.espMaxDist and camera ~= nil

		rec.hl.Enabled = valid and S.espHighlight
		if rec.hl.Enabled then
			rec.hl.Adornee = char
		end

		if not valid then
			rec.box.Visible = false
			rec.hpBg.Visible = false
			rec.tag.Visible = false
			rec.tracer.Visible = false
			for _, ln in rec.lines do ln.Visible = false end
			continue
		end

		local col = tint(S.espColor, t, plr.UserId % 10 * 0.1)
		rec.hl.FillColor = col
		rec.hl.OutlineColor = col

		local topWorld = hrp.Position + Vector3.new(0, 2.7, 0)
		local botWorld = hrp.Position - Vector3.new(0, 3.2, 0)
		local topScr, topOn = camera:WorldToViewportPoint(topWorld)
		local botScr, botOn = camera:WorldToViewportPoint(botWorld)
		local onScreen = (topScr.Z > 0 or botScr.Z > 0) and (topOn or botOn)

		if not onScreen then
			rec.box.Visible = false
			rec.hpBg.Visible = false
			rec.tag.Visible = false
			rec.tracer.Visible = false
			for _, ln in rec.lines do ln.Visible = false end
			continue
		end

		local h = math.clamp(math.abs(botScr.Y - topScr.Y), 14, 900)
		local w = h * 0.56
		local cx = (topScr.X + botScr.X) * 0.5
		local ty = math.min(topScr.Y, botScr.Y)

		rec.box.Visible = S.espBox
		if S.espBox then
			local full = S.espBoxStyle == "Полный"
			rec.box.Position = UDim2.fromOffset(cx - w * 0.5, ty)
			rec.box.Size = UDim2.fromOffset(w, h)
			local st = rec.box:FindFirstChildOfClass("UIStroke")
			if st then st.Enabled = full; st.Color = col end
			for _, c in rec.corners do
				c.Visible = not full
				c.BackgroundColor3 = col
			end
		end

		local hpRatio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		rec.hpBg.Visible = S.espHp
		if S.espHp then
			rec.hpBg.Position = UDim2.fromOffset(cx - w * 0.5 - 8, ty)
			rec.hpBg.Size = UDim2.fromOffset(4, h)
			rec.hpFill.Size = UDim2.fromScale(1, hpRatio)
			rec.hpFill.BackgroundColor3 = Color3.fromHSV(hpRatio * 0.33, 0.8, 0.95)
		end

		rec.tag.Visible = S.espName or S.espDist
		if rec.tag.Visible then
			local parts = {}
			if S.espName then table.insert(parts, plr.DisplayName) end
			if S.espDist then table.insert(parts, ("%dm"):format(math.round(dist))) end
			rec.tag.Text = table.concat(parts, " • ")
			rec.tag.Position = UDim2.fromOffset(cx, ty - 3)
			rec.tag.TextColor3 = col
		end

		rec.tracer.Visible = S.espTracers
		if S.espTracers then
			local targetPt = Vector2.new(cx, ty + h)
			local delta = targetPt - bottomCenter
			rec.tracer.Position = UDim2.fromOffset((bottomCenter.X + targetPt.X) * 0.5, (bottomCenter.Y + targetPt.Y) * 0.5)
			rec.tracer.Size = UDim2.fromOffset(delta.Magnitude, 1.5)
			rec.tracer.Rotation = math.deg(math.atan2(delta.Y, delta.X))
			rec.tracer.BackgroundColor3 = col
		end

		local bones = hum.RigType == Enum.HumanoidRigType.R15 and BONES15 or BONES6
		for i, ln in rec.lines do
			local b = bones[i]
			local p1 = b and char:FindFirstChild(b[1])
			local p2 = b and char:FindFirstChild(b[2])
			if S.espSkeleton and p1 and p2 and p1:IsA("BasePart") and p2:IsA("BasePart") then
				local s1, v1 = camera:WorldToViewportPoint(p1.Position)
				local s2, v2 = camera:WorldToViewportPoint(p2.Position)
				if v1 and v2 and s1.Z > 0 and s2.Z > 0 then
					local a = Vector2.new(s1.X, s1.Y)
					local z = Vector2.new(s2.X, s2.Y)
					local d = z - a
					ln.Visible = true
					ln.Position = UDim2.fromOffset((a.X + z.X) * 0.5, (a.Y + z.Y) * 0.5)
					ln.Size = UDim2.fromOffset(d.Magnitude, 1.5)
					ln.Rotation = math.deg(math.atan2(d.Y, d.X))
					ln.BackgroundColor3 = col
				else
					ln.Visible = false
				end
			else
				ln.Visible = false
			end
		end
	end
end

connect(Players.PlayerRemoving, clearPlayerEsp)

------------------------------------------------ РАБОЧИЙ AIM (SMOOTH AIMBOT)
local function isVisible(camera, char, targetPos)
	if not S.aimWallCheck then return true end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {}
	if player.Character then table.insert(ignore, player.Character) end
	params.FilterDescendantsInstances = ignore
	local origin = camera.CFrame.Position
	local dir = targetPos - origin
	local res = Workspace:Raycast(origin, dir, params)
	if not res then return true end
	return res.Instance:IsDescendantOf(char)
end

local function stepAim(camera, dt)
	if not S.aimEnabled or not camera then return end
	if S.aimHoldRmb and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return end
	local screenSize = hud.AbsoluteSize
	local center = Vector2.new(screenSize.X * 0.5, screenSize.Y * 0.5)
	local bestPart, bestDist = nil, S.aimFov

	for _, plr in Players:GetPlayers() do
		if plr == player then continue end
		if S.aimTeamCheck and player.Team ~= nil and plr.Team == player.Team then continue end
		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum or hum.Health <= 0 then continue end
		local part = (S.aimPart == "Голова" and char:FindFirstChild("Head"))
			or char:FindFirstChild("HumanoidRootPart")
			or char:FindFirstChild("UpperTorso")
			or char:FindFirstChild("Torso")
		if not part or not part:IsA("BasePart") then continue end
		local scr, onScreen = camera:WorldToViewportPoint(part.Position)
		if not onScreen or scr.Z <= 0 then continue end
		local d = (Vector2.new(scr.X, scr.Y) - center).Magnitude
		if d <= bestDist and isVisible(camera, char, part.Position) then
			bestDist = d
			bestPart = part
		end
	end

	if bestPart then
		local desired = CFrame.lookAt(camera.CFrame.Position, bestPart.Position)
		local alpha = math.clamp(dt * math.max(S.aimSmooth, 1) * 0.85, 0.02, 1)
		camera.CFrame = camera.CFrame:Lerp(desired, alpha)
	end
end

------------------------------------------------ ПРЕВЬЮ
local P = {}
P.photo = new("ImageLabel", { Parent = UI.preview, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, ImageTransparency = 0.5 }, { corner(20) })
P.vp = new("ViewportFrame", { Parent = UI.preview, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -48), BackgroundTransparency = 1, Ambient = Color3.fromRGB(210, 210, 220) })
P.world = new("WorldModel", { Parent = P.vp })
P.cam = new("Camera", { Parent = P.vp, FieldOfView = 45 })
P.vp.CurrentCamera = P.cam
P.over = new("Frame", { Parent = UI.preview, Position = P.vp.Position, Size = P.vp.Size, BackgroundTransparency = 1, ClipsDescendants = true })
P.box = new("Frame", { Parent = P.over, BackgroundTransparency = 1 }, { stroke(0, 1.4) })
P.corners = {}
for i, c in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
	local at = Vector2.new(c[1], c[2])
	P.corners[i * 2 - 1] = new("Frame", { Parent = P.box, AnchorPoint = at, Position = UDim2.fromScale(c[1], c[2]), Size = UDim2.new(0.28, 0, 0, 2), BorderSizePixel = 0 })
	P.corners[i * 2] = new("Frame", { Parent = P.box, AnchorPoint = at, Position = UDim2.fromScale(c[1], c[2]), Size = UDim2.new(0, 2, 0.17, 0), BorderSizePixel = 0 })
end
P.hp = new("Frame", { Parent = P.over, BackgroundColor3 = Color3.fromRGB(45, 45, 55), BorderSizePixel = 0 }, { corner(3) })
P.hpFill = new("Frame", { Parent = P.hp, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, { corner(3) })
P.name = new("TextLabel", { Parent = P.over, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(220, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 12, TextStrokeTransparency = 0.35 })
P.status = label(UI.preview, "", UDim2.new(1, -28, 0, 28), UDim2.new(0, 14, 1, -36))
P.status.TextSize = 12
P.status.TextXAlignment = Enum.TextXAlignment.Center
P.lines = {}
for i = 1, #BONES15 do
	P.lines[i] = new("Frame", { Parent = P.over, AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, Visible = false })
end
local aura2 = newAura(P.world)
local function buildClone()
	if P.clone then P.clone:Destroy() end
	if P.track then P.track:Stop(0) end
	P.clone, P.hum, P.root, P.track, P.key = nil, nil, nil, nil, nil
	local char = getChar()
	if not char then return end
	local was = char.Archivable
	char.Archivable = true
	local c = char:Clone()
	char.Archivable = was
	if not c then return end
	for _, d in c:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ForceField") or d:IsA("Trail") then d:Destroy() end
	end
	local hum, root = c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
	if not hum or not root then c:Destroy(); return end
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	root.Anchored = true
	c:PivotTo(CFrame.new())
	c.Parent = P.world
	P.clone, P.hum, P.root = c, hum, root
end
local function updateTrack()
	if not P.hum or P.hum.RigType ~= Enum.HumanoidRigType.R15 then return end
	local key = S.action .. S.moveAnim .. S.jumpAnim
	if key == P.key then
		if P.track and not P.track.IsPlaying then P.track:Play() end
		return
	end
	P.key = key
	if P.track then P.track:Stop(0); P.track = nil end
	local slot = ({ ["Стоять"] = "idle", ["Бег"] = "run", ["Прыжок"] = "jump" })[S.action]
	local id
	if slot == "run" and MOVES[S.moveAnim] then
		id = "rbxassetid://" .. MOVES[S.moveAnim].run
	elseif slot == "jump" and JUMPS[S.jumpAnim] then
		id = "rbxassetid://" .. JUMPS[S.jumpAnim]
	else
		local animate = player.Character and player.Character:FindFirstChild("Animate")
		local folder = animate and animate:FindFirstChild(slot)
		local a = folder and folder:FindFirstChildWhichIsA("Animation")
		if a then id = animBase[a] or a.AnimationId end
	end
	if not id then return end
	local animator = P.hum:FindFirstChildOfClass("Animator") or new("Animator", { Parent = P.hum })
	local ok, track = pcall(function() return animator:LoadAnimation(new("Animation", { AnimationId = id })) end)
	if ok and track then
		track.Looped = true
		track:Play()
		P.track = track
	end
end
local angle = 0
local function project(p, size)
	local rel = P.cam.CFrame:PointToObjectSpace(p)
	local k = (size.Y / 2) / math.tan(math.rad(P.cam.FieldOfView) / 2)
	local z = math.max(-rel.Z, 0.01)
	return Vector2.new(size.X / 2 + rel.X / z * k, size.Y / 2 - rel.Y / z * k)
end
local function stepPreview(dt, t)
	local ok = P.clone ~= nil
	P.over.Visible = ok
	P.status.Text = ok and (S.aura ~= "Нет" and ("✦ " .. S.aura .. " ✦") or "✨ Предпросмотр") or "⏳ Жду персонажа..."
	stepAura(aura2, ok and P.root or nil, t)
	if not ok then return end
	if S.spin then angle += dt * 0.6 end
	local center = P.root.Position
	P.cam.CFrame = CFrame.lookAt(center + Vector3.new(math.sin(angle) * 15, 1.5, -math.cos(angle) * 15), center)
	updateTrack()
	local size = P.over.AbsoluteSize / math.max(UI.scale.Scale, 0.01)
	local top = project(center + Vector3.yAxis * 2.6, size)
	local h = project(center - Vector3.yAxis * 3.2, size).Y - top.Y
	local w = h * 0.58
	local color = tint(S.espColor, t)
	local full = S.boxStyle == "Полный"
	P.box.Visible = S.box
	P.box.Position = UDim2.fromOffset(top.X - w / 2, top.Y)
	P.box.Size = UDim2.fromOffset(w, h)
	local st = P.box:FindFirstChildOfClass("UIStroke")
	st.Enabled, st.Color = full, color
	for _, c in P.corners do c.Visible = not full; c.BackgroundColor3 = color end
	P.hp.Visible = S.hp
	P.hp.Position = UDim2.fromOffset(top.X - w / 2 - 10, top.Y)
	P.hp.Size = UDim2.fromOffset(5, h)
	P.hpFill.Size = UDim2.fromScale(1, S.previewHp / 100)
	P.hpFill.BackgroundColor3 = Color3.fromHSV(S.previewHp / 300, 0.75, 0.95)
	P.name.Visible = S.name
	P.name.Position = UDim2.fromOffset(top.X, top.Y - 4)
	P.name.Text = ("%s  •  %d HP"):format(player.DisplayName, S.previewHp)
	P.name.TextColor3 = color
	local bones = P.hum.RigType == Enum.HumanoidRigType.R15 and BONES15 or BONES6
	for i, line in P.lines do
		local b = bones[i]
		local p1, p2 = b and P.clone:FindFirstChild(b[1]), b and P.clone:FindFirstChild(b[2])
		line.Visible = S.skeleton and p1 ~= nil and p2 ~= nil
		if line.Visible then
			local a, z = project(p1.Position, size), project(p2.Position, size)
			local d = z - a
			line.Position = UDim2.fromOffset((a.X + z.X) / 2, (a.Y + z.Y) / 2)
			line.Size = UDim2.fromOffset(d.Magnitude, 1.6)
			line.Rotation = math.deg(math.atan2(d.Y, d.X))
			line.BackgroundColor3 = color
		end
	end
end

------------------------------------------------ СТРАНИЦЫ
makePage("esp")
section("👁️ РЕАЛЬНЫЙ ESP ПО ИГРОКАМ")
toggle("Включить ESP", "espEnabled")
toggle("Подсветка моделей (Highlight)", "espHighlight")
toggle("Бокс вокруг игрока", "espBox")
dropdown("Стиль бокса", "espBoxStyle", { "Углы", "Полный" })
toggle("Скелет игроков", "espSkeleton")
toggle("Линии до игроков (Tracers)", "espTracers")
toggle("Полоска HP", "espHp")
toggle("Ник игрока", "espName")
toggle("Дистанция (м)", "espDist")
toggle("Игнорировать своих (Team Check)", "espTeamCheck")
slider("Макс. дистанция ESP", "espMaxDist", 50, 2000)
section("🎨 ОВЕРЛЕЙ НА ПРЕВЬЮ")
toggle("Бокс на превью", "box")
dropdown("Стиль бокса превью", "boxStyle", { "Углы", "Полный" })
toggle("Скелет на превью", "skeleton")
toggle("Полоска HP на превью", "hp")
toggle("Ник и HP на превью", "name")
toggle("🌈 Радужные цвета", "rainbow")
dropdown("Цвет ESP", "espColor", COLOR_NAMES)
slider("HP на превью", "previewHp", 0, 100)
section("✨ ПОДСВЕТКА СВОЕГО ПЕРСОНАЖА")
toggle("Подсветка себя", "selfGlow")
dropdown("Цвет подсветки", "selfColor", COLOR_NAMES)
slider("Прозрачность заливки", "selfFill", 0, 100)
toggle("💓 Пульсация", "selfPulse")
section("🧍 ПРЕВЬЮ")
dropdown("Действие", "action", { "Стоять", "Бег", "Прыжок" })
toggle("🔄 Вращение", "spin")
button("🔁 Обновить модель", buildClone)

makePage("aim")
section("🎯 AIM ASSIST / AIMBOT")
toggle("Включить Aim", "aimEnabled")
toggle("Показать круг FOV", "aimShowFov")
slider("Радиус FOV (px)", "aimFov", 30, 420)
slider("Плавность наводки", "aimSmooth", 1, 50)
dropdown("Часть тела", "aimPart", { "Голова", "Корпус" })
toggle("Игнорировать команду", "aimTeamCheck")
toggle("Проверка видимости (стены)", "aimWallCheck")
toggle("Наводить только при зажатой ПКМ", "aimHoldRmb")
section(" crosshair · ПРИЦЕЛ")
toggle("Включить прицел", "cross")
dropdown("Форма", "crossStyle", { "Крест", "Точка", "Круг", "Крест + круг", "Т" })
dropdown("Цвет", "crossColor", COLOR_NAMES)
slider("Размер", "crossSize", 3, 40)
slider("Отступ от центра", "crossGap", 0, 30)
slider("Толщина", "crossThick", 1, 6)
slider("🌀 Вращение", "crossSpin", 0, 10)
toggle("💓 Пульсация", "crossPulse")
section("📷 КАМЕРА И HUD")
toggle("Свой FOV камеры", "fovOn")
slider("FOV камеры", "fov", 40, 120)
toggle("📊 Счётчик FPS", "fps")

makePage("visual")
section("🌤️ НЕБО И СВЕТ")
dropdown("Небо", "sky", { "Как в игре", "Рассвет", "Ясный день", "Золотой час", "Закат", "Ночь", "Аниме", "Конфетное", "Туман", "Токсичное", "Аврора" })
toggle("🕒 Своё время суток", "customTime")
slider("Час", "clock", 0, 23)
slider("⏩ Бег времени", "timeFlow", 0, 10)
toggle("💡 Fullbright", "fullbright")
section("🌀 АУРА")
dropdown("Аура", "aura", AURA_NAMES)
toggle("🌿 Реалистичная физика ауры", "auraRealistic")
slider("⚡ Скорость", "auraSpeed", 0, 8)
slider("📏 Радиус", "auraRadius", 2, 7)
section("🏃 ДВИЖЕНИЕ")
toggle("☄️ Шлейф за персонажем", "trail")
dropdown("Цвет шлейфа", "trailColor", COLOR_NAMES)
toggle("💫 Волна при прыжке", "jumpRing")
dropdown("Анимация бега", "moveAnim", ANIMS)
dropdown("Анимация прыжка", "jumpAnim", ANIMS)
section("🌧️ ПОГОДА")
dropdown("Погода", "weather", { "Нет", "Снег", "Дождь", "Лепестки", "Светлячки" })
slider("Количество частиц", "weatherRate", 10, 400)
section("🖥️ ЭКРАН")
dropdown("Фильтр", "filter", { "Нет", "Кино", "Ретро", "Ч/Б", "Тёплый", "Холодный", "Киберпанк", "Сочный" })
slider("Блюр", "blur", 0, 40)
toggle("Motion blur", "motionBlur")
slider("✨ Свечение", "bloom", 0, 150)
slider("☀️ Лучи солнца", "rays", 0, 60)
toggle("🎬 Кинополосы", "bars")
section("🧱 ГРАФИКА")
dropdown("Текстуры", "texture", { "Как в игре", "Гладкий пластик", "Неон", "Лёд", "Дерево", "Металл", "Стекло", "Силовое поле" })
toggle("🥔 Картофельная графика", "potato")

local function load(data)
	for k, d in DEFAULTS do
		local v = data[k]
		local rule = rules[k]
		if type(v) ~= type(d) or (type(v) == "number" and v ~= v) then
			v = d
		elseif rule and rule.min then
			v = math.clamp(v, rule.min, rule.max)
		elseif rule and not table.find(rule.options, v) then
			v = d
		end
		if S[k] ~= v then set(k, v) end
	end
end

makePage("Conf")
section("💾 СЛОТЫ (до выхода из игры)")
local slots = {}
for i = 1, 3 do
	button("💾  Сохранить в слот " .. i, function() slots[i] = table.clone(S); notify("Сохранено в слот " .. i) end)
	button("📂  Загрузить слот " .. i, function()
		if slots[i] then load(slots[i]); notify("Слот " .. i .. " загружен") else notify("Слот пустой") end
	end)
end
section("🎭 ПРЕСЕТЫ")
local function preset(title, changes)
	button(title, function()
		local d = table.clone(DEFAULTS)
		for k, v in changes do d[k] = v end
		load(d)
		notify(title .. ": готово")
	end)
end
preset("🌿  Реалистичный стиль", { sky = "Аврора", aura = "Реалистичная", auraRealistic = true, bloom = 25, filter = "Кино", theme = "Аврора", accent = "Изумруд" })
preset("🌸  Аниме", { sky = "Аниме", aura = "Сакура", weather = "Лепестки", bloom = 45, filter = "Сочный", theme = "Сакура", accent = "Розовый" })
preset("🌃  Киберпанк", { sky = "Ночь", aura = "ДНК", trail = true, bloom = 90, filter = "Киберпанк", theme = "Ночь", accent = "Фиолетовый" })
preset("❄️  Зима", { sky = "Туман", aura = "Щит", weather = "Снег", filter = "Холодный", theme = "Океан" })
preset("🎬  Кино", { sky = "Золотой час", filter = "Кино", bars = true, rays = 25, bloom = 35, theme = "Закат", accent = "Золотой" })
preset("🥔  Максимум FPS", { potato = true, fps = true, particles = false, espSkeleton = false, espTracers = false, theme = "Графит" })
preset("↺  Сбросить всё", {})
section("📋 КОД КОНФИГА")
local codeBox = input("Здесь появится код / вставь свой")
button("📤 Экспорт (потом Ctrl+C)", function()
	codeBox.Text = Http:JSONEncode(S)
	codeBox:CaptureFocus()
	codeBox.SelectionStart = 1
	codeBox.CursorPosition = #codeBox.Text + 1
end)
button("📥 Импорт", function()
	local ok, data = pcall(function() return Http:JSONDecode(codeBox.Text) end)
	if ok and type(data) == "table" then load(data); notify("Конфиг импортирован") else notify("Код повреждён") end
end)

makePage("ui")
section("🪟 ОКНО")
dropdown("Акцентный цвет", "accent", COLOR_NAMES)
slider("Размер меню %", "uiScale", 60, 120)
slider("Скругление углов", "corner", 0, 44)
slider("Прозрачность окна", "windowAlpha", 0, 85)
slider("Прозрачность панелей", "panelAlpha", 0, 100)
toggle("✨ Светящаяся рамка", "glow")
toggle("✨ Частицы в окне", "particles")
section("🖼️ ФОН")
dropdown("Тема", "theme", { "Небо", "Ночь", "Сакура", "Океан", "Закат", "Графит", "Аврора" })
slider("Прозрачность картинки", "bgAlpha", 0, 100)
imageSetting("🖼️ КАРТИНКА ФОНА", "bgImage")
imageSetting("📸 ФОТО В ПРЕВЬЮ", "photo")
section("🛑 СИСТЕМА")
local unload
button("🚪 Выгрузить меню и вернуть всё как было", function() unload() end)

------------------------------------------------ ВКЛАДКИ
local TABS = {
	{ id = "esp", label = "👁️ ESP" },
	{ id = "aim", label = "🎯 Aim" },
	{ id = "visual", label = "✨ Visual" },
	{ id = "Conf", label = "💾 Conf" },
}
local current, lastTab = "esp", "esp"
local function show(name)
	current = name
	for k, p in pages do p.Visible = k == name end
	local p = pages[name]
	p.Position = UDim2.fromOffset(6, 34)
	tw(p, 0.5, { Position = UDim2.fromOffset(6, 10) })
	local idx
	for i, t in TABS do
		if t.id == name then idx = i; break end
	end
	UI.pill.Visible = idx ~= nil
	if idx then
		lastTab = name
		tw(UI.pill, 0.5, { Position = UDim2.fromOffset(4 + (idx - 1) * 124, 4) }, Enum.EasingStyle.Back)
	end
	tw(UI.gear, 0.6, { Rotation = name == "ui" and 180 or 0 }, Enum.EasingStyle.Back)
end
for i, tab in TABS do
	local b = new("TextButton", {
		Parent = UI.tabs, Position = UDim2.fromOffset(4 + (i - 1) * 124, 4), Size = UDim2.fromOffset(120, 32),
		BackgroundTransparency = 1, Text = tab.label, Font = Enum.Font.GothamBold, TextSize = 15,
		TextColor3 = Color3.new(1, 1, 1), ZIndex = 2,
	})
	b.Activated:Connect(function() show(tab.id) end)
end
UI.gear.Activated:Connect(function() show(current == "ui" and lastTab or "ui") end)

------------------------------------------------ НАСТРОЙКИ ОКНА
hooks.corner = function(v)
	UI.corner.CornerRadius = UDim.new(0, v)
	UI.bg:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, v)
end
watch("windowAlpha", function(v) UI.win.BackgroundTransparency = v / 100 end)
local function paintBg()
	UI.bg.ImageTransparency = math.max(S.bgAlpha, S.windowAlpha) / 100
end
watch("bgAlpha", paintBg)
watch("windowAlpha", paintBg)
watch("panelAlpha", function(v)
	for _, f in panels do f.BackgroundTransparency = v / 100 end
end)
watch("theme", function(v)
	local t = THEMES[v] or THEMES["Небо"]
	UI.grad.Color = ColorSequence.new(t[1], t[2])
end)
watch("accent", function(v)
	UI.pill.BackgroundColor3 = COLORS[v]
	UI.borderGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, COLORS[v]),
		ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(1, COLORS[v]),
	})
end)
watch("glow", function(v) UI.border.Enabled = v end)
watch("particles", function(v) UI.stars.Visible = v end)
watch("bgImage", function(v) UI.bg.Image = assetUrl(v) end)
watch("photo", function(v) P.photo.Image = assetUrl(v) end)

------------------------------------------------ ОТКРЫТИЕ, DRAG
local shown, fit, animId = true, 1, 0
local modal = new("TextButton", { Parent = gui, Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Text = "", Modal = true })
local function targetScale() return fit * S.uiScale / 100 end
local function setShown(v)
	shown = v
	modal.Visible = v
	animId += 1
	local id = animId
	if v then
		UI.win.Visible = true
		UI.scale.Scale = targetScale() * 0.6
		UI.win.Rotation = -4
		tw(UI.scale, 0.6, { Scale = targetScale() }, Enum.EasingStyle.Back)
		tw(UI.win, 0.6, { Rotation = 0 }, Enum.EasingStyle.Back)
	else
		local x = tw(UI.scale, 0.28, { Scale = 0.01 })
		x.Completed:Connect(function()
			if id == animId then UI.win.Visible = false end
		end)
	end
end
local opener = new("TextButton", {
	Parent = gui, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0),
	Size = UDim2.fromOffset(46, 46), Text = "✦", TextSize = 25, Font = Enum.Font.GothamBold,
	TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = Color3.fromRGB(15, 22, 42),
	BackgroundTransparency = 0.15, AutoButtonColor = false,
}, { corner(23), stroke(0.45, 1.5) })
opener.Activated:Connect(function() setShown(not shown) end)
connect(UIS.InputBegan, function(i)
	if UIS:GetFocusedTextBox() then return end
	if i.KeyCode == Enum.KeyCode.RightShift or i.KeyCode == Enum.KeyCode.Insert then setShown(not shown) end
end)
local drag
UI.header.InputBegan:Connect(function(i)
	if press(i) then drag = { from = i.Position, start = UI.win.Position } end
end)
connect(UIS.InputChanged, function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
	if dragSlider then
		dragSlider(i.Position.X)
	elseif drag then
		local d, screen = i.Position - drag.from, gui.AbsoluteSize
		UI.win.Position = UDim2.fromOffset(
			math.clamp(drag.start.X.Scale * screen.X + drag.start.X.Offset + d.X, 60, math.max(61, screen.X - 60)),
			math.clamp(drag.start.Y.Scale * screen.Y + drag.start.Y.Offset + d.Y, H * targetScale() / 2, screen.Y + H * targetScale() / 2 - 45))
	end
end)
connect(UIS.InputEnded, function(i)
	if press(i) then
		drag, dragSlider = nil, nil
		for _, p in pages do p.ScrollingEnabled = true end
	end
end)
local function refit()
	local size = gui.AbsoluteSize
	if size.X < 1 then return end
	fit = math.min(1, (size.X - 16) / W, (size.Y - 16) / H)
	if shown then UI.scale.Scale = targetScale() end
end
hooks.uiScale = refit
connect(gui:GetPropertyChangedSignal("AbsoluteSize"), refit)

------------------------------------------------ ЦИКЛ
local motion, lastLook, fovBase, frames, fpsAt = 0, nil, nil, 0, os.clock()
RS:BindToRenderStep("SkyMenu2", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local t = os.clock()
	local char, _, root = getChar()
	local camera = workspace.CurrentCamera
	stepAura(worldAura, root, t)
	stepCross(t)
	stepEsp(camera, t)
	stepAim(camera, dt)
	if shown then
		stepPreview(dt, t)
		UI.borderGrad.Rotation = (t * 70) % 360
		if S.particles then
			for _, s in stars do
				s.y = (s.y - s.v * dt) % 1
				s.o.Position = UDim2.fromScale(s.x + math.sin(t + s.p) * 0.015, s.y)
				s.o.BackgroundTransparency = 0.55 + math.sin(t * 2 + s.p) * 0.3
			end
		end
	end
	glowFx.Enabled = S.selfGlow and char ~= nil
	glowFx.Adornee = char
	if glowFx.Enabled then
		local c = tint(S.selfColor, t)
		glowFx.FillColor, glowFx.OutlineColor = c, c
		local add = S.selfPulse and math.sin(t * 3) * 0.15 or 0
		glowFx.FillTransparency = math.clamp(S.selfFill / 100 + add, 0, 1)
	end
	if S.timeFlow > 0 then Lighting.ClockTime = (Lighting.ClockTime + dt * S.timeFlow * 0.15) % 24 end
	C.fps.Visible = S.fps
	frames += 1
	if t - fpsAt >= 0.5 then
		C.fps.Text = math.round(frames / (t - fpsAt)) .. " FPS"
		frames, fpsAt = 0, t
	end
	if camera then
		if sky.Parent then
			if sky.Parent ~= camera then sky.Parent = camera end
			sky.CFrame = CFrame.new(camera.CFrame.Position + Vector3.yAxis * 30)
		end
		local look = camera.CFrame.LookVector
		local speed = lastLook and math.acos(math.clamp(look:Dot(lastLook), -1, 1)) / math.max(dt, 0.001) or 0
		lastLook = look
		local goal = S.motionBlur and math.clamp(speed * 3, 0, 18) or 0
		motion += (goal - motion) * (1 - math.exp(-12 * dt))
		fx.blur.Size = S.blur + motion
		fx.blur.Enabled = fx.blur.Size > 0.2
		if S.fovOn then
			fovBase = fovBase or camera.FieldOfView
			camera.FieldOfView = S.fov
		elseif fovBase then
			camera.FieldOfView = fovBase
			fovBase = nil
		end
	end
end)

local function onCharacter(char)
	table.clear(animBase)
	local hum = char:WaitForChild("Humanoid", 10)
	char:WaitForChild("HumanoidRootPart", 10)
	char:WaitForChild("Animate", 5)
	if not alive or player.Character ~= char or not hum then return end
	connect(hum.StateChanged, function(_, state)
		if state == Enum.HumanoidStateType.Jumping and S.jumpRing then
			local _, _, root = getChar()
			if root then jumpRing(root) end
		end
	end)
	applyAnims()
	buildTrail()
	task.wait(1)
	if alive and player.Character == char then buildClone() end
end
connect(player.CharacterAdded, onCharacter)
if player.Character then task.spawn(onCharacter, player.Character) end

unload = function()
	load(DEFAULTS)
	task.wait(0.4)
	alive = false
	RS:UnbindFromRenderStep("SkyMenu2")
	for plr in espObjects do clearPlayerEsp(plr) end
	for _, c in conns do c:Disconnect() end
	for _, o in trash do o:Destroy() end
	for _, part in worldAura.parts do part:Destroy() end
	if fovBase and workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = fovBase end
	gui:Destroy()
end

applyLighting()
refit()
show("esp")
setShown(true)
