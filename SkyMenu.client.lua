--!nonstrict
-- SkyMenu | LocalScript -> StarterPlayer > StarterPlayerScripts
-- Открыть/скрыть: RightShift, Insert или круглая кнопка слева.

---------------------------------------------------------------- 1. СЕРВИСЫ
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local ContentProvider = game:GetService("ContentProvider")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local connections = {}
local alive = true
local function connect(signal, fn)
	local c = signal:Connect(fn)
	table.insert(connections, c)
	return c
end

---------------------------------------------------------------- 2. СОСТОЯНИЕ
local DEFAULTS = {
	-- ui
	corner = 18, windowAlpha = 0, panelAlpha = 35, bgAlpha = 10,
	theme = "Небо", bgImage = "", photo = "",
	-- preview esp
	box = true, skeleton = true, hp = true, name = true,
	espColor = "Белый", previewHp = 75, previewSpin = true, previewAction = "Стоять",
	-- crosshair
	cross = false, crossSize = 9, crossGap = 5, crossThick = 2,
	crossDot = true, crossColor = "Белый",
	-- visuals
	sky = "Как в игре", customTime = false, clock = 14,
	aura = "Нет", auraSpeed = 2, auraRadius = 3,
	moveAnim = "Как в игре", jumpAnim = "Как в игре",
	blur = 0, motionBlur = false, texture = "Как в игре", potato = false,
	saturation = 0, contrast = 0, bloom = 0, fullbright = false,
	fovOn = false, fov = 70,
}
local S = table.clone(DEFAULTS)
local refreshers = {}
local hooks = {}
local function set(key, value)
	S[key] = value
	if refreshers[key] then
		for _, f in refreshers[key] do f(value) end
	end
	if hooks[key] then hooks[key](value) end
end
local function watch(key, f)
	refreshers[key] = refreshers[key] or {}
	table.insert(refreshers[key], f)
	f(S[key])
end

local COLORS = {
	["Белый"] = Color3.fromRGB(255, 255, 255),
	["Голубой"] = Color3.fromRGB(110, 190, 255),
	["Розовый"] = Color3.fromRGB(255, 130, 190),
	["Фиолетовый"] = Color3.fromRGB(175, 130, 255),
	["Мятный"] = Color3.fromRGB(110, 240, 190),
	["Жёлтый"] = Color3.fromRGB(255, 220, 100),
}
local COLOR_NAMES = { "Белый", "Голубой", "Розовый", "Фиолетовый", "Мятный", "Жёлтый" }
local THEMES = {
	["Небо"] = { Color3.fromRGB(12, 48, 170), Color3.fromRGB(140, 195, 235) },
	["Ночь"] = { Color3.fromRGB(10, 10, 26), Color3.fromRGB(60, 50, 120) },
	["Сакура"] = { Color3.fromRGB(150, 70, 130), Color3.fromRGB(245, 180, 210) },
	["Графит"] = { Color3.fromRGB(25, 27, 32), Color3.fromRGB(75, 80, 90) },
}

local function assetUrl(text)
	local id = tostring(text):match("(%d+)")
	if not id then return "" end
	return ("rbxthumb://type=Asset&id=%s&w=420&h=420"):format(id)
end

---------------------------------------------------------------- 3. UI-ХЕЛПЕРЫ
local function new(class, props, children)
	local o = Instance.new(class)
	local parent = nil
	for k, v in props or {} do
		if k == "Parent" then parent = v else (o :: any)[k] = v end
	end
	for _, child in children or {} do child.Parent = o end
	o.Parent = parent
	return o
end
local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function stroke(t) return new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = t, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end
local function tween(o, t, props)
	local tw = TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function isPress(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end

local gui = new("ScreenGui", { Name = "SkyMenu", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 50 })
local old = playerGui:FindFirstChild("SkyMenu")
if old then old:Destroy() end
gui.Parent = playerGui

---------------------------------------------------------------- 4. ОКНО
local W, H = 770, 434
local win = new("CanvasGroup", {
	Parent = gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(W, H), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
	Active = true,
})
local winCorner = corner(18); winCorner.Parent = win
local scale = new("UIScale", { Parent = win })
local winGrad = new("UIGradient", { Parent = win, Rotation = 90 })
local bgImage = new("ImageLabel", {
	Parent = win, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
	ScaleType = Enum.ScaleType.Crop, ZIndex = 0,
})

local header = new("Frame", { Parent = win, Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1, Active = true })
local tabBar = new("Frame", { Parent = header, Position = UDim2.fromOffset(12, 7), Size = UDim2.new(1, -76, 0, 34), BackgroundTransparency = 1 }, {
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 16), SortOrder = Enum.SortOrder.LayoutOrder }),
})
local gear = new("TextButton", {
	Parent = header, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6),
	Size = UDim2.fromOffset(44, 44), Text = "⚙", TextSize = 25, Font = Enum.Font.GothamMedium,
	TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = Color3.fromRGB(50, 70, 95),
	BackgroundTransparency = 0.3, AutoButtonColor = false,
}, { corner(22), stroke(0.7) })

local panels = {}
local function glass(o)
	o.BackgroundColor3 = Color3.fromRGB(20, 25, 36)
	o.BorderSizePixel = 0
	table.insert(panels, o)
	corner(16).Parent = o
	stroke(0.85).Parent = o
	return o
end

local content = glass(new("Frame", { Parent = win, Position = UDim2.fromOffset(12, 58), Size = UDim2.new(0, 450, 1, -70) }))
local preview = glass(new("Frame", { Parent = win, Position = UDim2.fromOffset(474, 58), Size = UDim2.new(1, -486, 1, -70) }))

local function makePage()
	return new("ScrollingFrame", {
		Parent = content, Size = UDim2.new(1, -12, 1, -16), Position = UDim2.fromOffset(6, 8),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, Visible = false,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, {
		new("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 6) }),
	})
end

---------------------------------------------------------------- 5. КОМПОНЕНТЫ
local order = 0
local function row(page, h)
	order += 1
	return new("Frame", {
		Parent = page, LayoutOrder = order, Size = UDim2.new(1, 0, 0, h),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.93, BorderSizePixel = 0,
	}, { corner(10) })
end
local function label(parent, text, size, pos)
	return new("TextLabel", {
		Parent = parent, Text = text, Size = size, Position = pos or UDim2.fromOffset(12, 0),
		BackgroundTransparency = 1, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamMedium,
		TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	})
end
local function section(page, text)
	local r = row(page, 26)
	r.BackgroundTransparency = 1
	local l = label(r, text:upper(), UDim2.new(1, -12, 1, 0), UDim2.fromOffset(6, 0))
	l.TextSize = 11
	l.TextTransparency = 0.35
end

local function toggle(page, text, key)
	local r = row(page, 38)
	label(r, text, UDim2.new(1, -60, 1, 0))
	local b = new("TextButton", {
		Parent = r, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -7, 0.5, 0),
		Size = UDim2.fromOffset(30, 30), AutoButtonColor = false, TextSize = 17,
		Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1),
	}, { corner(8), stroke(0.65) })
	watch(key, function(v)
		b.Text = v and "✓" or ""
		tween(b, 0.2, { BackgroundColor3 = v and Color3.fromRGB(85, 145, 235) or Color3.new(1, 1, 1), BackgroundTransparency = v and 0.1 or 0.82 })
	end)
	b.Activated:Connect(function() set(key, not S[key]) end)
end

local activeSlider = nil
local function slider(page, text, key, min, max)
	local r = row(page, 52)
	label(r, text, UDim2.new(1, -70, 0, 28))
	local val = label(r, "", UDim2.fromOffset(48, 28), UDim2.new(1, -60, 0, 0))
	val.TextXAlignment = Enum.TextXAlignment.Right
	local hit = new("TextButton", { Parent = r, Text = "", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 25), Size = UDim2.new(1, -24, 0, 24) })
	local track = new("Frame", { Parent = hit, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8 }, { corner(3) })
	local fill = new("Frame", { Parent = track, BackgroundColor3 = Color3.fromRGB(105, 165, 245), BorderSizePixel = 0 }, { corner(3) })
	local knob = new("Frame", { Parent = track, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(15, 15), BackgroundColor3 = Color3.new(1, 1, 1) }, { corner(8) })
	watch(key, function(v)
		local a = math.clamp((v - min) / (max - min), 0, 1)
		fill.Size = UDim2.fromScale(a, 1)
		knob.Position = UDim2.fromScale(a, 0.5)
		val.Text = tostring(v)
	end)
	local function update(x)
		local a = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		set(key, math.round(min + a * (max - min)))
	end
	hit.InputBegan:Connect(function(i)
		if isPress(i) then
			activeSlider = update
			page.ScrollingEnabled = false
			update(i.Position.X)
		end
	end)
end

local function dropdown(page, text, key, options)
	local r = row(page, 38)
	r.ClipsDescendants = true
	label(r, text, UDim2.new(0.48, -12, 0, 38))
	local b = new("TextButton", {
		Parent = r, Position = UDim2.new(0.48, 0, 0, 5), Size = UDim2.new(0.52, -7, 0, 28),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.85, AutoButtonColor = false,
		TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Gotham, TextSize = 13,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, { corner(8) })
	local open = false
	local function setOpen(v)
		open = v
		tween(r, 0.25, { Size = UDim2.new(1, 0, 0, v and 43 + #options * 30 or 38) })
		b.Text = S[key] .. (v and "  ▴" or "  ▾")
	end
	for i, opt in options do
		local o = new("TextButton", {
			Parent = r, Position = UDim2.fromOffset(7, 10 + i * 30), Size = UDim2.new(1, -14, 0, 27),
			Text = opt, Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = Color3.new(1, 1, 1),
			BackgroundColor3 = Color3.new(1, 1, 1), AutoButtonColor = false,
		}, { corner(7) })
		watch(key, function(v) o.BackgroundTransparency = v == opt and 0.72 or 0.92 end)
		o.Activated:Connect(function() set(key, opt); setOpen(false) end)
	end
	watch(key, function() b.Text = S[key] .. (open and "  ▴" or "  ▾") end)
	b.Activated:Connect(function() setOpen(not open) end)
end

local function button(page, text, fn)
	local r = row(page, 36)
	local b = new("TextButton", {
		Parent = r, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = text,
		TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamMedium, TextSize = 14,
	})
	b.MouseEnter:Connect(function() tween(r, 0.15, { BackgroundTransparency = 0.84 }) end)
	b.MouseLeave:Connect(function() tween(r, 0.15, { BackgroundTransparency = 0.93 }) end)
	b.Activated:Connect(fn)
	return b
end

local function input(page, placeholder)
	local r = row(page, 38)
	return new("TextBox", {
		Parent = r, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0),
		BackgroundTransparency = 1, Text = "", PlaceholderText = placeholder,
		PlaceholderColor3 = Color3.fromRGB(175, 185, 200), TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.Gotham, TextSize = 13, ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true,
	})
end

local toast = new("TextLabel", {
	Parent = win, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16),
	Size = UDim2.fromOffset(370, 34), BackgroundColor3 = Color3.fromRGB(15, 18, 28), Visible = false,
	TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamMedium, TextSize = 13, ZIndex = 20,
}, { corner(10), stroke(0.75) })
local toastId = 0
local function notify(text)
	toastId += 1
	local id = toastId
	toast.Text = text
	toast.Visible = true
	task.delay(2.4, function() if id == toastId then toast.Visible = false end end)
end

local function imageSetting(page, title, key)
	section(page, title)
	local box = input(page, "Asset ID или rbxassetid://...")
	button(page, "Проверить и применить", function()
		local url = assetUrl(box.Text)
		if url == "" then notify("Введи числовой Asset ID"); return end
		notify("Проверяю...")
		task.spawn(function()
			local ok = false
			pcall(function()
				ContentProvider:PreloadAsync({ url }, function(_, status)
					ok = status == Enum.AssetFetchStatus.Success
				end)
			end)
			if not alive then return end
			if ok then set(key, box.Text:match("(%d+)")); notify("Картинка применена")
			else notify("Не загрузилось: проверь ID и модерацию") end
		end)
	end)
	button(page, "Убрать", function() set(key, ""); box.Text = "" end)
end

---------------------------------------------------------------- 6. СВЕТ И НЕБО
local lightKeys = { "ClockTime", "Brightness", "Ambient", "OutdoorAmbient", "GlobalShadows", "FogEnd" }
local lightBase = {}
for _, k in lightKeys do lightBase[k] = (Lighting :: any)[k] end

local fx = {
	blur = new("BlurEffect", { Name = "SkyMenu_Blur", Size = 0, Parent = Lighting }),
	cc = new("ColorCorrectionEffect", { Name = "SkyMenu_Color", Parent = Lighting }),
	bloom = new("BloomEffect", { Name = "SkyMenu_Bloom", Intensity = 0, Size = 28, Threshold = 1, Parent = Lighting }),
}
local SKIES = {
	["Рассвет"] = { 6.4, Color3.fromRGB(255, 185, 160), 0.32 },
	["Ясный день"] = { 13, Color3.fromRGB(175, 215, 255), 0.22 },
	["Закат"] = { 17.7, Color3.fromRGB(255, 140, 110), 0.38 },
	["Ночь"] = { 0, Color3.fromRGB(55, 60, 120), 0.35 },
	["Аниме"] = { 10.5, Color3.fromRGB(110, 170, 255), 0.28 },
}
local hidden = {}
local myAtmo = nil
local function applyLighting()
	for _, k in lightKeys do (Lighting :: any)[k] = lightBase[k] end
	local preset = SKIES[S.sky]
	if preset then
		for _, o in Lighting:GetChildren() do
			if o:IsA("Atmosphere") and o ~= myAtmo then
				hidden[o] = true
				o.Parent = nil
			end
		end
		myAtmo = myAtmo or Instance.new("Atmosphere")
		myAtmo.Color = preset[2]
		myAtmo.Decay = preset[2]
		myAtmo.Density = preset[3]
		myAtmo.Haze = 1.5
		myAtmo.Parent = Lighting
		Lighting.ClockTime = preset[1]
	else
		if myAtmo then myAtmo.Parent = nil end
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
	fx.cc.Saturation = S.saturation / 100
	fx.cc.Contrast = S.contrast / 100
	fx.bloom.Intensity = S.bloom / 100
	fx.bloom.Enabled = S.bloom > 0 and not S.potato
end
for _, k in { "sky", "customTime", "clock", "fullbright", "saturation", "contrast", "bloom" } do
	hooks[k] = applyLighting
end

---------------------------------------------------------------- 7. ТЕКСТУРЫ И POTATO
local MATERIALS = {
	["Гладкий пластик"] = Enum.Material.SmoothPlastic, ["Неон"] = Enum.Material.Neon,
	["Лёд"] = Enum.Material.Ice, ["Дерево"] = Enum.Material.WoodPlanks, ["Металл"] = Enum.Material.Metal,
}
local originals = {}
local function isCharacterPart(o)
	local m = o:FindFirstAncestorWhichIsA("Model")
	while m do
		if m:FindFirstChildOfClass("Humanoid") then return true end
		m = m:FindFirstAncestorWhichIsA("Model")
	end
	return false
end
local function remember(o, props)
	if originals[o] then return end
	local t = {}
	for _, p in props do t[p] = (o :: any)[p] end
	originals[o] = t
end
local function styleObject(o)
	local t = originals[o]
	if o:IsA("BasePart") and not o:IsA("Terrain") then
		if not t and (isCharacterPart(o) or o:IsDescendantOf(workspace.CurrentCamera)) then return end
		remember(o, { "Material", "Reflectance", "CastShadow" })
		t = originals[o]
		o.Material = MATERIALS[S.texture] or (S.potato and Enum.Material.SmoothPlastic) or t.Material
		o.Reflectance = S.potato and 0 or t.Reflectance
		o.CastShadow = not S.potato and t.CastShadow
	elseif o:IsA("Decal") then
		if not t and isCharacterPart(o) then return end
		remember(o, { "Transparency" })
		o.Transparency = S.potato and 1 or originals[o].Transparency
	elseif o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles") then
		remember(o, { "Enabled" })
		o.Enabled = not S.potato and originals[o].Enabled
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
				if run ~= styleRun then return end
				for p, v in props do (o :: any)[p] = v end
				originals[o] = nil
			end
			return
		end
		for i, o in workspace:GetDescendants() do
			if run ~= styleRun or not alive then return end
			styleObject(o)
			if i % 1500 == 0 then task.wait() end
		end
	end)
end
hooks.texture = applyWorldStyle
hooks.potato = applyWorldStyle
connect(workspace.DescendantAdded, function(o)
	if S.texture ~= "Как в игре" or S.potato then task.defer(styleObject, o) end
end)
connect(workspace.DescendantRemoving, function(o)
	task.defer(function()
		if not o:IsDescendantOf(game) then originals[o] = nil end
	end)
end)

---------------------------------------------------------------- 8. АУРЫ
local AURAS = {
	["Орбита"] = { n = 8, color = Color3.fromRGB(110, 190, 255) },
	["Сакура"] = { n = 14, color = Color3.fromRGB(255, 150, 200) },
	["Огонь"] = { n = 16, color = Color3.fromRGB(255, 130, 40) },
	["Нимб"] = { n = 18, color = Color3.fromRGB(255, 225, 110) },
}
local function auraOffset(kind, i, n, t)
	local a = i / n * math.pi * 2 + t
	local r = S.auraRadius
	if kind == "Нимб" then
		return Vector3.new(math.cos(a) * 1.2, 3.2, math.sin(a) * 1.2)
	elseif kind == "Огонь" then
		local y = (t * 0.6 + i / n) % 1
		return Vector3.new(math.cos(i * 2.4) * r * (1 - y) * 0.7, -2.7 + y * 6, math.sin(i * 2.4) * r * (1 - y) * 0.7)
	elseif kind == "Сакура" then
		local y = 1 - (t * 0.18 + i / n) % 1
		return Vector3.new(math.cos(a) * r, -2.7 + y * 6.5, math.sin(a) * r)
	end
	return Vector3.new(math.cos(a) * r, math.sin(a * 2) * 1.2, math.sin(a) * r)
end
local function newAura(parent)
	return { parent = parent, kind = nil, parts = {} }
end
local function stepAura(aura, root, t)
	local def = AURAS[S.aura]
	local kind = (def and root) and S.aura or nil
	if aura.kind ~= kind then
		for _, p in aura.parts do p:Destroy() end
		table.clear(aura.parts)
		aura.kind = kind
		if kind then
			for _ = 1, def.n do
				table.insert(aura.parts, new("Part", {
					Name = "SkyMenu_Aura", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.28,
					Material = Enum.Material.Neon, Color = def.color, Anchored = true,
					CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
					Parent = aura.parent,
				}))
			end
		end
	end
	if not kind or not root then return end
	for i, p in aura.parts do
		p.CFrame = CFrame.new(root.Position + auraOffset(kind, i, #aura.parts, t * S.auraSpeed * 0.6))
	end
end
local worldAura = newAura(workspace.CurrentCamera)

---------------------------------------------------------------- 9. АНИМАЦИИ
local ANIM_NAMES = { "Как в игре", "Ниндзя", "Зомби", "Робот" }
local MOVES = {
	["Ниндзя"] = { walk = 656121766, run = 656118852 },
	["Зомби"] = { walk = 616168032, run = 616163682 },
	["Робот"] = { walk = 616095330, run = 616091570 },
}
local JUMPS = { ["Ниндзя"] = 656117878, ["Зомби"] = 616161997, ["Робот"] = 616090535 }
local animBase = {}
local function getChar()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if char and hum and root and hum.Health > 0 then return char, hum, root end
	return nil, nil, nil
end
local function applyAnims()
	local char, hum = getChar()
	if not char or hum.RigType ~= Enum.HumanoidRigType.R15 then return end
	local animate = char:FindFirstChild("Animate")
	if not animate then return end
	local wanted = {
		walk = MOVES[S.moveAnim] and MOVES[S.moveAnim].walk,
		run = MOVES[S.moveAnim] and MOVES[S.moveAnim].run,
		jump = JUMPS[S.jumpAnim],
	}
	for _, slot in { "walk", "run", "jump" } do
		local folder = animate:FindFirstChild(slot)
		local anim = folder and folder:FindFirstChildWhichIsA("Animation")
		if anim then
			animBase[anim] = animBase[anim] or anim.AnimationId
			anim.AnimationId = wanted[slot] and ("rbxassetid://" .. wanted[slot]) or animBase[anim]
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
hooks.moveAnim = applyAnims
hooks.jumpAnim = applyAnims

---------------------------------------------------------------- 10. ПРЕВЬЮ
local photo = new("ImageLabel", {
	Parent = preview, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
	ScaleType = Enum.ScaleType.Crop, ImageTransparency = 0.55,
}, { corner(16) })
local vp = new("ViewportFrame", {
	Parent = preview, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -50),
	BackgroundTransparency = 1, Ambient = Color3.fromRGB(200, 200, 200), ClipsDescendants = true,
})
local world = new("WorldModel", { Parent = vp })
local cam = new("Camera", { Parent = vp, FieldOfView = 45 })
vp.CurrentCamera = cam
local overlay = new("Frame", { Parent = preview, Position = vp.Position, Size = vp.Size, BackgroundTransparency = 1, ClipsDescendants = true })
local boxF = new("Frame", { Parent = overlay, BackgroundTransparency = 1 }, { stroke(0) })
local hpBack = new("Frame", { Parent = overlay, BackgroundColor3 = Color3.fromRGB(190, 50, 50), BorderSizePixel = 0 })
local hpFill = new("Frame", { Parent = hpBack, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(70, 225, 100), BorderSizePixel = 0 })
local nameL = new("TextLabel", { Parent = overlay, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(200, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 12, TextStrokeTransparency = 0.4 })
local status = new("TextLabel", {
	Parent = preview, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -10),
	Size = UDim2.new(1, -20, 0, 26), BackgroundTransparency = 1, TextColor3 = Color3.new(1, 1, 1),
	TextTransparency = 0.25, Font = Enum.Font.Gotham, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd,
})

local BONES_R15 = {
	{ "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
	{ "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
local BONES_R6 = {
	{ "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" },
	{ "Torso", "Left Leg" }, { "Torso", "Right Leg" },
}
local boneLines = {}
for i = 1, #BONES_R15 do
	boneLines[i] = new("Frame", { Parent = overlay, AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, Visible = false })
end

local clone, cloneHum, cloneRoot, cloneTrack, trackKey = nil, nil, nil, nil, nil
local previewAura = newAura(world)
local function buildClone()
	if clone then clone:Destroy() end
	clone, cloneHum, cloneRoot, cloneTrack, trackKey = nil, nil, nil, nil, nil
	local char = getChar()
	if not char then return end
	local was = char.Archivable
	char.Archivable = true
	local c = char:Clone()
	char.Archivable = was
	if not c then return end
	for _, d in c:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ForceField") then d:Destroy() end
	end
	local hum = c:FindFirstChildOfClass("Humanoid")
	local root = c:FindFirstChild("HumanoidRootPart")
	if not hum or not root then c:Destroy(); return end
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	root.Anchored = true
	c:PivotTo(CFrame.new())
	c.Parent = world
	clone, cloneHum, cloneRoot = c, hum, root
end
local function updateTrack()
	if not cloneHum or cloneHum.RigType ~= Enum.HumanoidRigType.R15 then return end
	local key = S.previewAction .. S.moveAnim .. S.jumpAnim
	if key == trackKey then
		if cloneTrack and not cloneTrack.IsPlaying then cloneTrack:Play() end
		return
	end
	trackKey = key
	if cloneTrack then cloneTrack:Stop(0); cloneTrack = nil end
	local slot = ({ ["Стоять"] = "idle", ["Бег"] = "run", ["Прыжок"] = "jump" })[S.previewAction]
	local id = nil
	if slot == "run" and MOVES[S.moveAnim] then id = "rbxassetid://" .. MOVES[S.moveAnim].run
	elseif slot == "jump" and JUMPS[S.jumpAnim] then id = "rbxassetid://" .. JUMPS[S.jumpAnim]
	else
		local char = player.Character
		local animate = char and char:FindFirstChild("Animate")
		local folder = animate and animate:FindFirstChild(slot)
		local anim = folder and folder:FindFirstChildWhichIsA("Animation")
		if anim then id = animBase[anim] or anim.AnimationId end
	end
	if not id then return end
	local animator = cloneHum:FindFirstChildOfClass("Animator") or new("Animator", { Parent = cloneHum })
	local a = new("Animation", { AnimationId = id })
	local ok, track = pcall(function() return animator:LoadAnimation(a) end)
	if ok and track then
		track.Looped = true
		track:Play()
		cloneTrack = track
	end
end

local angle = 0
local function project(p, size)
	local rel = cam.CFrame:PointToObjectSpace(p)
	local k = (size.Y / 2) / math.tan(math.rad(cam.FieldOfView) / 2)
	local z = math.max(-rel.Z, 0.01)
	return Vector2.new(size.X / 2 + rel.X / z * k, size.Y / 2 - rel.Y / z * k)
end
local function stepPreview(dt, t)
	local ok = clone ~= nil and cloneRoot ~= nil
	overlay.Visible = ok
	status.Text = ok and (S.aura ~= "Нет" and ("Аура: " .. S.aura) or "Предпросмотр") or "Жду персонажа..."
	stepAura(previewAura, cloneRoot, t)
	if not ok then return end
	if S.previewSpin then angle += dt * 0.6 end
	local center = cloneRoot.Position
	cam.CFrame = CFrame.lookAt(center + Vector3.new(math.sin(angle) * 14, 1.5, -math.cos(angle) * 14), center)
	updateTrack()
	local size = overlay.AbsoluteSize / math.max(scale.Scale, 0.01)
	local top = project(center + Vector3.yAxis * 2.6, size)
	local bottom = project(center - Vector3.yAxis * 3.2, size)
	local h = bottom.Y - top.Y
	local w = h * 0.58
	local color = COLORS[S.espColor] or COLORS["Белый"]
	boxF.Visible = S.box
	boxF.Position = UDim2.fromOffset(top.X - w / 2, top.Y)
	boxF.Size = UDim2.fromOffset(w, h)
	boxF:FindFirstChildOfClass("UIStroke").Color = color
	hpBack.Visible = S.hp
	hpBack.Position = UDim2.fromOffset(top.X - w / 2 - 8, top.Y)
	hpBack.Size = UDim2.fromOffset(3, h)
	hpFill.Size = UDim2.fromScale(1, S.previewHp / 100)
	nameL.Visible = S.name
	nameL.Position = UDim2.fromOffset(top.X, top.Y - 3)
	nameL.Text = ("%s  [%d HP]"):format(player.DisplayName, S.previewHp)
	nameL.TextColor3 = color
	local bones = cloneHum.RigType == Enum.HumanoidRigType.R15 and BONES_R15 or BONES_R6
	for i, line in boneLines do
		local b = bones[i]
		local p1 = b and clone:FindFirstChild(b[1])
		local p2 = b and clone:FindFirstChild(b[2])
		line.Visible = S.skeleton and p1 ~= nil and p2 ~= nil
		if line.Visible then
			local a, z = project(p1.Position, size), project(p2.Position, size)
			local d = z - a
			line.Position = UDim2.fromOffset((a.X + z.X) / 2, (a.Y + z.Y) / 2)
			line.Size = UDim2.fromOffset(d.Magnitude, 1.5)
			line.Rotation = math.deg(math.atan2(d.Y, d.X))
			line.BackgroundColor3 = color
		end
	end
end

---------------------------------------------------------------- 11. ПРИЦЕЛ
local crossGui = new("ScreenGui", { Name = "SkyMenu_Cross", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 40, Parent = playerGui })
local oldCross = {}
for _, g in playerGui:GetChildren() do
	if g.Name == "SkyMenu_Cross" and g ~= crossGui then table.insert(oldCross, g) end
end
for _, g in oldCross do g:Destroy() end
local arms = {}
for i = 1, 5 do
	arms[i] = new("Frame", { Parent = crossGui, AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0 })
end
local function applyCross()
	crossGui.Enabled = S.cross
	local s, g, th = S.crossSize, S.crossGap, S.crossThick
	local dirs = { Vector2.new(1, 0), Vector2.new(-1, 0), Vector2.new(0, 1), Vector2.new(0, -1) }
	for i, d in dirs do
		local off = d * (g + s / 2)
		arms[i].Position = UDim2.new(0.5, off.X, 0.5, off.Y)
		arms[i].Size = d.X ~= 0 and UDim2.fromOffset(s, th) or UDim2.fromOffset(th, s)
	end
	arms[5].Position = UDim2.fromScale(0.5, 0.5)
	arms[5].Size = UDim2.fromOffset(th + 1, th + 1)
	arms[5].Visible = S.crossDot
	for _, a in arms do a.BackgroundColor3 = COLORS[S.crossColor] or COLORS["Белый"] end
end
for _, k in { "cross", "crossSize", "crossGap", "crossThick", "crossDot", "crossColor" } do hooks[k] = applyCross end

---------------------------------------------------------------- 12. СТРАНИЦЫ
local pages = { esp = makePage(), aim = makePage(), visual = makePage(), Conf = makePage(), ui = makePage() }
local tabButtons = {}
local current = "esp"
local function show(name)
	current = name
	for k, p in pages do p.Visible = k == name end
	for k, b in tabButtons do
		tween(b, 0.2, { BackgroundTransparency = k == name and 0.15 or 0.5 })
	end
	tween(gear, 0.35, { Rotation = name == "ui" and 90 or 0 })
end
for i, name in { "esp", "aim", "visual", "Conf" } do
	local b = new("TextButton", {
		Parent = tabBar, LayoutOrder = i, Size = UDim2.fromOffset(98, 34), Text = name,
		Font = Enum.Font.GothamMedium, TextSize = 19, TextColor3 = Color3.new(1, 1, 1),
		BackgroundColor3 = Color3.fromRGB(35, 50, 75), AutoButtonColor = false,
	}, { corner(17), stroke(0.82) })
	tabButtons[name] = b
	b.Activated:Connect(function() show(name) end)
end
local lastTab = "esp"
gear.Activated:Connect(function()
	if current == "ui" then show(lastTab) else lastTab = current; show("ui") end
end)

local p = pages.esp
section(p, "Оверлей на превью")
toggle(p, "Бокс", "box")
toggle(p, "Скелет", "skeleton")
toggle(p, "Полоска HP", "hp")
toggle(p, "Ник и HP", "name")
dropdown(p, "Цвет", "espColor", COLOR_NAMES)
slider(p, "HP на превью", "previewHp", 0, 100)
section(p, "Персонаж")
dropdown(p, "Действие", "previewAction", { "Стоять", "Бег", "Прыжок" })
toggle(p, "Вращение", "previewSpin")
button(p, "Обновить модель", buildClone)

p = pages.aim
section(p, "Прицел на экране")
toggle(p, "Включить прицел", "cross")
toggle(p, "Точка в центре", "crossDot")
slider(p, "Длина линий", "crossSize", 2, 30)
slider(p, "Отступ от центра", "crossGap", 0, 25)
slider(p, "Толщина", "crossThick", 1, 6)
dropdown(p, "Цвет", "crossColor", COLOR_NAMES)
section(p, "Камера")
toggle(p, "Свой FOV", "fovOn")
slider(p, "FOV", "fov", 40, 120)

p = pages.visual
section(p, "Небо и свет")
dropdown(p, "Небо", "sky", { "Как в игре", "Рассвет", "Ясный день", "Закат", "Ночь", "Аниме" })
toggle(p, "Своё время суток", "customTime")
slider(p, "Час", "clock", 0, 23)
toggle(p, "Fullbright", "fullbright")
section(p, "Аура")
dropdown(p, "Аура", "aura", { "Нет", "Орбита", "Сакура", "Огонь", "Нимб" })
slider(p, "Скорость", "auraSpeed", 0, 8)
slider(p, "Радиус", "auraRadius", 2, 7)
section(p, "Анимации (R15)")
dropdown(p, "Движение", "moveAnim", ANIM_NAMES)
dropdown(p, "Прыжок", "jumpAnim", ANIM_NAMES)
section(p, "Экран")
slider(p, "Блюр", "blur", 0, 40)
toggle(p, "Motion blur", "motionBlur")
slider(p, "Насыщенность", "saturation", -100, 100)
slider(p, "Контраст", "contrast", -50, 100)
slider(p, "Свечение (bloom)", "bloom", 0, 150)
section(p, "Графика")
dropdown(p, "Текстуры", "texture", { "Как в игре", "Гладкий пластик", "Неон", "Лёд", "Дерево", "Металл" })
toggle(p, "Картофельная графика", "potato")

---------------------------------------------------------------- 13. КОНФИГИ
local function snapshot() return table.clone(S) end
local function load(data)
	for k, def in DEFAULTS do
		local v = data[k]
		if type(v) ~= type(def) or (type(v) == "number" and v ~= v) then v = def end
		if S[k] ~= v then set(k, v) end
	end
end
local RANGES = { corner = { 0, 40 }, windowAlpha = { 0, 80 }, panelAlpha = { 0, 100 }, bgAlpha = { 0, 100 },
	previewHp = { 0, 100 }, crossSize = { 2, 30 }, crossGap = { 0, 25 }, crossThick = { 1, 6 },
	clock = { 0, 23 }, auraSpeed = { 0, 8 }, auraRadius = { 2, 7 }, blur = { 0, 40 },
	saturation = { -100, 100 }, contrast = { -50, 100 }, bloom = { 0, 150 }, fov = { 40, 120 } }
local slots = {}
p = pages.Conf
section(p, "Слоты (живут до выхода из игры)")
for i = 1, 3 do
	button(p, "Сохранить в слот " .. i, function() slots[i] = snapshot(); notify("Сохранено в слот " .. i) end)
	button(p, "Загрузить слот " .. i, function()
		if slots[i] then load(slots[i]); notify("Слот " .. i .. " загружен") else notify("Слот пустой") end
	end)
end
section(p, "Пресеты")
local function preset(title, changes)
	button(p, title, function()
		local d = table.clone(DEFAULTS)
		for k, v in changes do d[k] = v end
		load(d)
		notify(title .. ": применено")
	end)
end
preset("Аниме", { sky = "Аниме", aura = "Сакура", saturation = 25, bloom = 45, theme = "Сакура" })
preset("Ночной неон", { sky = "Ночь", aura = "Орбита", bloom = 90, contrast = 20, theme = "Ночь" })
preset("Максимум FPS", { potato = true, theme = "Графит" })
preset("Сбросить всё", {})
section(p, "Код конфига (чтобы сохранить навсегда)")
local codeBox = input(p, "Здесь появится код / вставь свой")
codeBox.TextEditable = true
button(p, "Экспорт (потом Ctrl+C)", function()
	codeBox.Text = HttpService:JSONEncode(S)
	codeBox:CaptureFocus()
	codeBox.SelectionStart = 1
	codeBox.CursorPosition = #codeBox.Text + 1
end)
button(p, "Импорт", function()
	local ok, data = pcall(function() return HttpService:JSONDecode(codeBox.Text) end)
	if not ok or type(data) ~= "table" then notify("Код повреждён"); return end
	local clean = table.clone(DEFAULTS)
	local enums = { theme = THEMES, espColor = COLORS, crossColor = COLORS }
	for k, def in DEFAULTS do
		local v = data[k]
		if type(v) == type(def) and (not enums[k] or enums[k][v]) then
			local r = RANGES[k]
			clean[k] = r and math.clamp(v, r[1], r[2]) or v
		end
	end
	load(clean)
	notify("Конфиг импортирован")
end)

p = pages.ui
section(p, "Окно")
slider(p, "Скругление углов", "corner", 0, 40)
slider(p, "Прозрачность окна", "windowAlpha", 0, 80)
slider(p, "Прозрачность панелей", "panelAlpha", 0, 100)
section(p, "Фон")
dropdown(p, "Тема / цвет", "theme", { "Небо", "Ночь", "Сакура", "Графит" })
slider(p, "Прозрачность картинки", "bgAlpha", 0, 100)
imageSetting(p, "Картинка фона", "bgImage")
imageSetting(p, "Фото в окне превью", "photo")
section(p, "Система")
button(p, "Выгрузить меню и вернуть всё как было", function()
	load(DEFAULTS)
	task.wait(0.3)
	alive = false
	RunService:UnbindFromRenderStep("SkyMenu")
	for _, c in connections do c:Disconnect() end
	for _, e in fx do e:Destroy() end
	if myAtmo then myAtmo:Destroy() end
	for _, part in worldAura.parts do part:Destroy() end
	crossGui:Destroy()
	gui:Destroy()
end)

---------------------------------------------------------------- 14. НАСТРОЙКИ ОКНА
local shown = true
hooks.corner = function(v) winCorner.CornerRadius = UDim.new(0, v) end
watch("windowAlpha", function(v) if shown then win.GroupTransparency = v / 100 end end)
watch("panelAlpha", function(v)
	for _, f in panels do f.BackgroundTransparency = v / 100 end
end)
watch("theme", function(v)
	local t = THEMES[v] or THEMES["Небо"]
	winGrad.Color = ColorSequence.new(t[1], t[2])
end)
watch("bgImage", function(v) bgImage.Image = assetUrl(v) end)
watch("bgAlpha", function(v) bgImage.ImageTransparency = v / 100 end)
watch("photo", function(v) photo.Image = assetUrl(v) end)

---------------------------------------------------------------- 15. ОТКРЫТИЕ, DRAG
local fit = 1
local animId = 0
local function setShown(v)
	shown = v
	animId += 1
	local id = animId
	if v then win.Visible = true end
	tween(scale, 0.35, { Scale = v and fit or fit * 0.92 })
	local tw = tween(win, 0.3, { GroupTransparency = v and S.windowAlpha / 100 or 1 })
	tw.Completed:Connect(function()
		if id == animId and not shown then win.Visible = false end
	end)
end

local opener = new("TextButton", {
	Parent = gui, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0),
	Size = UDim2.fromOffset(42, 42), Text = "☰", TextSize = 21, Font = Enum.Font.GothamMedium,
	TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = Color3.fromRGB(30, 42, 68),
	BackgroundTransparency = 0.2,
}, { corner(21), stroke(0.7) })
opener.Activated:Connect(function() setShown(not shown) end)
connect(UIS.InputBegan, function(i)
	if UIS:GetFocusedTextBox() then return end
	if i.KeyCode == Enum.KeyCode.RightShift or i.KeyCode == Enum.KeyCode.Insert then setShown(not shown) end
end)

local drag = nil
header.InputBegan:Connect(function(i)
	if isPress(i) then drag = { from = i.Position, start = win.Position } end
end)
connect(UIS.InputChanged, function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
	if activeSlider then activeSlider(i.Position.X)
	elseif drag then
		local d = i.Position - drag.from
		local screen = gui.AbsoluteSize
		local x = math.clamp(drag.start.X.Scale * screen.X + drag.start.X.Offset + d.X, 60, screen.X - 60)
		local y = math.clamp(drag.start.Y.Scale * screen.Y + drag.start.Y.Offset + d.Y, H * fit / 2, screen.Y + H * fit / 2 - 45)
		win.Position = UDim2.fromOffset(x, y)
	end
end)
connect(UIS.InputEnded, function(i)
	if isPress(i) then
		drag, activeSlider = nil, nil
		for _, page in pages do page.ScrollingEnabled = true end
	end
end)

local function refit()
	local size = gui.AbsoluteSize
	if size.X < 1 then return end
	fit = math.min(1, (size.X - 16) / W, (size.Y - 16) / H)
	if shown then scale.Scale = fit end
end
connect(gui:GetPropertyChangedSignal("AbsoluteSize"), refit)
refit()

---------------------------------------------------------------- 16. ЦИКЛ
local lastLook = nil
local motion = 0
local fovBase = nil
RunService:BindToRenderStep("SkyMenu", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local t = os.clock()
	local _, _, root = getChar()
	local camera = workspace.CurrentCamera
	if camera and worldAura.parent ~= camera then
		worldAura.parent = camera
		worldAura.kind = false
	end
	stepAura(worldAura, root, t)
	if shown then stepPreview(dt, t) end
	if camera then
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

connect(player.CharacterAdded, function(char)
	table.clear(animBase)
	char:WaitForChild("Humanoid", 10)
	char:WaitForChild("HumanoidRootPart", 10)
	char:WaitForChild("Animate", 5)
	if not player:HasAppearanceLoaded() then player.CharacterAppearanceLoaded:Wait() end
	if not alive or player.Character ~= char then return end
	applyAnims()
	buildClone()
end)
task.spawn(function()
	if not player.Character then player.CharacterAdded:Wait() end
	task.wait(1)
	if alive and not clone then buildClone() end
end)

applyLighting()
applyCross()
show("esp")
