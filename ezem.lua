--[[
	ezem  -  Luau UI library (desktop + mobile)
	based on EtherUI, rebuilt with live themes, settings, configs and more elements

	local UI  = loadstring(game:HttpGet("<raw url to ezem.lua>"))()
	local Win = UI:CreateWindow({ Title = "ezem", User = "name", Uid = 1, ToggleKey = Enum.KeyCode.RightShift })
	local Tab = Win:Tab("combat")
	local Sub = Tab:SubTab("aim")
	local S   = Sub:Section("aimbot", "Left")

	S:Toggle({ Text, Default, Flag, Callback, Tooltip }) -> :Set(v) :AddColor({...}) :AddKeybind({...})
	S:Slider({ Text, Min, Max, Default, Decimals, Suffix, Flag, Callback })
	S:Dropdown({ Text, Options, Default, Multi, Flag, Callback }) -> :Set(v) :SetOptions(t)
	S:Button({ Text, Callback, Confirm })        -- Confirm = true asks to click twice
	S:Textbox({ Text, Placeholder, Default, Numeric, Flag, Callback })
	S:Keybind({ Text, Default, Mode = "Toggle"|"Hold"|"Always", Flag, Callback, Changed })
	S:ColorPicker({ Text, Default, Transparency, Flag, Callback })
	S:Progress({ Text, Max, Default, Suffix })    -> :Set(v)
	S:Paragraph({ Title, Content })              -> :Set(title, content)
	S:Label(text) -> :Set(t) :AddColor({...})
	S:Divider(text?)
	S:ESPPreview({ ESP = esp, Name, Height })      -- live preview box of the esp

	local esp = UI:CreateESP({ Color1, Color2, Color3, Spin, Pulse, Glow, Outline, Font, ... })
	local ch = UI:CreateCrosshair({ Enabled = true, Size, Gap, Thickness, Spin, Glow, ... })
	S:ESPPreview({ ESP = esp, Crosshair = ch })   -- 3d viewportframe preview, drag to rotate
	UI:LoadFont(name, ttfUrl)                    -- add your own pixel font for name esp

	UI:Notify({ Title, Content, Duration, Type = "info"|"success"|"warning"|"error" })
	UI:SetTheme("ezem" | "midnight" | "ocean" | "forest" | "sakura" | "mono" | "ember" | table)
	UI:SetAccent(Color3)
	UI:SaveConfig(name) / UI:LoadConfig(name) / UI:ListConfigs()
	Win:Watermark(true/false)  Win:Toggle()  Win:Destroy()

	Settings + Theme tabs are added automatically (cfg.AutoSettings = false to disable).
]]

local Players = game:GetService("Players")local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")
local Stats = game:GetService("Stats")
local UIS = game:GetService("UserInputService")
local Library = { Flags = {}, Elements = {}, Version = "2.0.0", Folder = "ezem", Windows = {} }
Library.__index = Library

------------------------------------------------------------------------
-- Themes
------------------------------------------------------------------------
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
Library.Themes = {
	ezem     = { Accent = rgb(214, 44, 66), Outer = rgb(10, 10, 12), Border = rgb(38, 38, 43), Bg = rgb(21, 21, 24), Panel = rgb(16, 16, 18), Element = rgb(28, 28, 32), ElementBorder = rgb(44, 44, 50), Text = rgb(222, 222, 226), Dim = rgb(108, 108, 116), Off = rgb(33, 33, 37) },
	midnight = { Accent = rgb(196, 38, 56),  Outer = rgb(10, 10, 12), Border = rgb(40, 40, 46), Bg = rgb(22, 22, 25), Panel = rgb(17, 17, 19), Element = rgb(30, 30, 34), ElementBorder = rgb(46, 46, 52), Text = rgb(225, 225, 225), Dim = rgb(110, 110, 115), Off = rgb(34, 34, 38) },
	ocean    = { Accent = rgb(56, 170, 255), Outer = rgb(6, 10, 16),  Border = rgb(30, 42, 58), Bg = rgb(14, 20, 30), Panel = rgb(10, 15, 23), Element = rgb(20, 28, 41), ElementBorder = rgb(36, 50, 68), Text = rgb(220, 232, 245), Dim = rgb(100, 120, 145), Off = rgb(24, 33, 47) },
	forest   = { Accent = rgb(92, 200, 120), Outer = rgb(7, 11, 8),   Border = rgb(32, 46, 36), Bg = rgb(15, 22, 17), Panel = rgb(11, 17, 13), Element = rgb(22, 31, 25), ElementBorder = rgb(38, 54, 42), Text = rgb(222, 236, 226), Dim = rgb(105, 128, 110), Off = rgb(26, 36, 29) },
	sakura   = { Accent = rgb(255, 120, 170), Outer = rgb(14, 9, 12), Border = rgb(52, 36, 46), Bg = rgb(26, 18, 23), Panel = rgb(20, 14, 18), Element = rgb(34, 24, 30), ElementBorder = rgb(58, 40, 52), Text = rgb(244, 228, 236), Dim = rgb(140, 110, 125), Off = rgb(40, 28, 35) },
	ember    = { Accent = rgb(255, 140, 40), Outer = rgb(12, 9, 6),   Border = rgb(48, 38, 30), Bg = rgb(24, 19, 15), Panel = rgb(18, 14, 11), Element = rgb(32, 26, 20), ElementBorder = rgb(54, 44, 34), Text = rgb(240, 230, 220), Dim = rgb(135, 118, 100), Off = rgb(38, 31, 24) },
	mono     = { Accent = rgb(235, 235, 235), Outer = rgb(6, 6, 6),   Border = rgb(36, 36, 36), Bg = rgb(16, 16, 16), Panel = rgb(12, 12, 12), Element = rgb(24, 24, 24), ElementBorder = rgb(44, 44, 44), Text = rgb(230, 230, 230), Dim = rgb(110, 110, 110), Off = rgb(30, 30, 30) },
}
Library.ThemeOrder = { "ezem", "midnight", "ocean", "forest", "sakura", "ember", "mono" }
Library.ThemeKeys = { "Accent", "Outer", "Border", "Bg", "Panel", "Element", "ElementBorder", "Text", "Dim", "Off" }

local T = {}
for k, v in pairs(Library.Themes.ezem) do T[k] = v end
Library.Theme = T
Library.ThemeName = "ezem"

-- theme bindings: every themed property is registered so themes apply live
local Bound = {}       -- { inst, prop, key }
local Refreshers = {}  -- functions re-run on theme change
local function bind(inst, prop, key)
	inst[prop] = T[key]
	table.insert(Bound, { inst, prop, key })
	return inst
end
local function onTheme(fn) table.insert(Refreshers, fn) fn() return fn end

local function applyTheme()
	for i = #Bound, 1, -1 do
		local b = Bound[i]
		if b[1].Parent == nil and not b[1]:IsDescendantOf(game) and b[1]:GetAttribute("ezKeep") == nil then
			-- keep: instances may be temporarily unparented; only skip, never error
		end
		pcall(function() b[1][b[2]] = T[b[3]] end)
	end
	for _, fn in ipairs(Refreshers) do pcall(fn) end
end

function Library:SetTheme(theme)
	local src = type(theme) == "table" and theme or self.Themes[theme]
	if not src then return end
	for _, k in ipairs(self.ThemeKeys) do if src[k] then T[k] = src[k] end end
	self.ThemeName = type(theme) == "string" and theme or "custom"
	applyTheme()
end
function Library:SetAccent(c) T.Accent = c applyTheme() end
function Library:SetThemeColor(key, c) T[key] = c applyTheme() end

------------------------------------------------------------------------
-- Font
------------------------------------------------------------------------
local FONT = Font.fromEnum(Enum.Font.Arial)
local FONT_BOLD = Font.fromEnum(Enum.Font.ArialBold)
pcall(function()
	if writefile and getcustomasset and request then
		local ttf = "ezem_Tahoma.ttf"
		if not isfile(ttf) then
			local r = request({ Url = "https://github.com/f1nalfl4sh/fonts/raw/main/tahoma.ttf", Method = "GET" })
			if r and r.Body and #r.Body > 1000 then writefile(ttf, r.Body) end
		end
		if isfile(ttf) then
			writefile("ezem_Tahoma.json", HttpService:JSONEncode({
				name = "Tahoma", faces = { { name = "Regular", weight = 400, style = "normal", assetId = getcustomasset(ttf) } },
			}))
			FONT = Font.new(getcustomasset("ezem_Tahoma.json"))
		end
	end
end)
local TEXT_SIZE = 13
local IsMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
local CHECKER = "rbxassetid://3887014957"
local BLACK = Color3.new(0, 0, 0)

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------
local function new(class, props, children)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do if k ~= "Parent" then o[k] = v end end
	for _, c in ipairs(children or {}) do c.Parent = o end
	if props and props.Parent then o.Parent = props.Parent end
	return o
end
local function stroke(parent, key, thick)
	local s = new("UIStroke", { Thickness = thick or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = parent })
	if typeof(key) == "Color3" then s.Color = key else bind(s, "Color", key or "Border") end
	return s
end
local function corner(parent, r) return new("UICorner", { CornerRadius = UDim.new(0, r or 2), Parent = parent }) end
local function label(props, colorKey)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.FontFace = props.FontFace or FONT
	props.TextSize = props.TextSize or TEXT_SIZE
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	local l = new("TextLabel", props)
	if not props.TextColor3 then bind(l, "TextColor3", colorKey or "Text") end
	return l
end
local function shine(parent, low)
	return new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(low or 175, low or 175, low or 175)), Parent = parent })
end
local function tween(o, t, p) TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad), p):Play() end
local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
local function isMove(i) return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch end

local function getParent()
	local ok, h = pcall(function() return gethui and gethui() end)
	if ok and h then return h end
	local ok2 = pcall(function() local _ = CoreGui.Name end)
	if ok2 and RunService:IsStudio() == false then return CoreGui end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function makeDraggable(handle, target)
	local dragging, startPos, startInput
	handle.InputBegan:Connect(function(i)
		if isPress(i) then
			dragging, startInput, startPos = true, i.Position, target.Position
			i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then dragging = false end end)
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if dragging and isMove(i) then
			local d = i.Position - startInput
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

local function scaleOf(inst)
	local f = inst
	while f and f.Parent do
		local s = f:FindFirstChildOfClass("UIScale")
		if s then return s.Scale end
		f = f.Parent
	end
	return 1
end

------------------------------------------------------------------------
-- Logo  (pure instances: a tilted diamond with a cut "e" inside)
------------------------------------------------------------------------
function Library:Logo(parent, size)
	size = size or 18
	local root = new("Frame", { Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Parent = parent })
	-- outer diamond
	local d = new("Frame", { AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.fromScale(.72, .72),
		Rotation = 45, BorderSizePixel = 0, Parent = root })
	bind(d, "BackgroundColor3", "Accent")
	corner(d, math.max(2, size // 8))
	new("UIGradient", { Rotation = 135, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(140, 140, 140)), Parent = d })
	-- inner hollow
	local h = new("Frame", { AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.fromScale(.52, .52),
		Rotation = 45, BorderSizePixel = 0, Parent = root })
	bind(h, "BackgroundColor3", "Bg")
	corner(h, math.max(1, size // 12))
	-- "e" bar + gap  (the cut that makes it read as an e)
	local bar = new("Frame", { AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.new(.42, 0, 0, math.max(2, size // 9)),
		BorderSizePixel = 0, Parent = root })
	bind(bar, "BackgroundColor3", "Accent")
	local gap = new("Frame", { AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(.62, 0, .56, 0), Size = UDim2.new(.3, 0, .16, 0),
		BorderSizePixel = 0, Parent = root })
	bind(gap, "BackgroundColor3", "Bg")
	return root
end

------------------------------------------------------------------------
-- Notifications
------------------------------------------------------------------------
local NotifyHolder
local NOTIFY_COLORS = { success = rgb(90, 200, 120), warning = rgb(240, 180, 60), error = rgb(230, 70, 80) }
function Library:Notify(o)
	if type(o) == "string" then o = { Content = o } end
	o = o or {}
	if not NotifyHolder then
		local g = new("ScreenGui", { Name = "ezem_notify", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1000, ZIndexBehavior = Enum.ZIndexBehavior.Global })
		pcall(function() if syn and syn.protect_gui then syn.protect_gui(g) end end)
		g.Parent = getParent()
		NotifyHolder = new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12), Size = UDim2.fromOffset(250, 400), BackgroundTransparency = 1, Parent = g },
			{ new("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
	end
	local dur = o.Duration or 4
	local wrap = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ClipsDescendants = false, Parent = NotifyHolder })
	local card = new("Frame", { Position = UDim2.fromOffset(270, 0), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, Parent = wrap })
	bind(card, "BackgroundColor3", "Bg")
	stroke(card, "Border")
	local strip = new("Frame", { Size = UDim2.new(0, 2, 1, 0), BorderSizePixel = 0, Parent = card })
	if NOTIFY_COLORS[o.Type] then strip.BackgroundColor3 = NOTIFY_COLORS[o.Type] else bind(strip, "BackgroundColor3", "Accent") end
	local inner = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = card }, {
		new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 9) }),
	})
	local head = new("Frame", { Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, LayoutOrder = 1, Parent = inner })
	local lg = Library:Logo(head, 14)
	local t = label({ Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -20, 1, 0), Text = o.Title or "ezem", FontFace = FONT_BOLD, Parent = head }, "Accent")
	if NOTIFY_COLORS[o.Type] then t.TextColor3 = NOTIFY_COLORS[o.Type] end
	_ = lg
	label({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, Text = o.Content or "", LayoutOrder = 2, Parent = inner }, "Text")
	local timer = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, Parent = card })
	bind(timer, "BackgroundColor3", "Accent")
	tween(card, 0.25, { Position = UDim2.fromOffset(0, 0) })
	TweenService:Create(timer, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 1) }):Play()
	task.delay(dur, function()
		tween(card, 0.25, { Position = UDim2.fromOffset(270, 0) })
		task.wait(0.27)
		wrap:Destroy()
	end)
end

------------------------------------------------------------------------
-- Color picker popup (shared)
------------------------------------------------------------------------
local function HSVPicker(gui, default, defaultAlpha, callback)
	local h, s, v = default:ToHSV()
	local a = defaultAlpha or 0
	local frame = new("Frame", { Size = UDim2.fromOffset(190, 192), Visible = false, ZIndex = 50, Parent = gui })
	bind(frame, "BackgroundColor3", "Bg")
	stroke(frame, "ElementBorder")
	local sv = new("ImageButton", { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(150, 135), AutoButtonColor = false,
		Image = "rbxassetid://4155801252", BackgroundColor3 = Color3.fromHSV(h, 1, 1), ZIndex = 51, Parent = frame })
	stroke(sv, "ElementBorder")
	local svCursor = new("Frame", { Size = UDim2.fromOffset(4, 4), AnchorPoint = Vector2.new(.5, .5), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 52, Parent = sv })
	stroke(svCursor, BLACK)
	local hue = new("ImageButton", { Position = UDim2.fromOffset(162, 6), Size = UDim2.fromOffset(20, 135), AutoButtonColor = false,
		BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 51, Parent = frame }, {
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHSV(1, 1, 1)), ColorSequenceKeypoint.new(.17, Color3.fromHSV(.83, 1, 1)),
			ColorSequenceKeypoint.new(.33, Color3.fromHSV(.67, 1, 1)), ColorSequenceKeypoint.new(.5, Color3.fromHSV(.5, 1, 1)),
			ColorSequenceKeypoint.new(.67, Color3.fromHSV(.33, 1, 1)), ColorSequenceKeypoint.new(.83, Color3.fromHSV(.17, 1, 1)),
			ColorSequenceKeypoint.new(1, Color3.fromHSV(0, 1, 1)) }) }),
	})
	stroke(hue, "ElementBorder")
	local hueCursor = new("Frame", { Size = UDim2.new(1, 2, 0, 2), Position = UDim2.fromOffset(-1, 0), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 52, Parent = hue })
	local alpha = new("ImageButton", { Position = UDim2.fromOffset(6, 148), Size = UDim2.fromOffset(176, 14), AutoButtonColor = false,
		Image = CHECKER, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(8, 8), ZIndex = 51, Parent = frame })
	stroke(alpha, "ElementBorder")
	local alphaFill = new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 51, Parent = alpha },
		{ new("UIGradient", { Transparency = NumberSequence.new(1, 0) }) })
	local alphaCursor = new("Frame", { Size = UDim2.new(0, 2, 1, 2), Position = UDim2.fromOffset(0, -1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 53, Parent = alpha })
	-- hex input + rainbow toggle
	local hex = new("TextBox", { Position = UDim2.fromOffset(6, 168), Size = UDim2.fromOffset(120, 18), Text = "", FontFace = FONT, TextSize = 12,
		ClearTextOnFocus = false, BorderSizePixel = 0, ZIndex = 51, Parent = frame }, { new("UIPadding", { PaddingLeft = UDim.new(0, 5) }) })
	hex.TextXAlignment = Enum.TextXAlignment.Left
	bind(hex, "BackgroundColor3", "Element") bind(hex, "TextColor3", "Text") stroke(hex, "ElementBorder")
	local rainbowBtn = new("TextButton", { Position = UDim2.fromOffset(132, 168), Size = UDim2.fromOffset(50, 18), Text = "rgb", FontFace = FONT, TextSize = 12,
		AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 51, Parent = frame })
	bind(rainbowBtn, "BackgroundColor3", "Element") stroke(rainbowBtn, "ElementBorder")
	local rainbow = false
	local function rbColor() rainbowBtn.TextColor3 = rainbow and T.Accent or T.Dim end
	onTheme(rbColor)

	local function update()
		local c = Color3.fromHSV(h, s, v)
		sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		svCursor.Position = UDim2.fromScale(s, 1 - v)
		hueCursor.Position = UDim2.new(0, -1, 1 - h, -1)
		alphaFill.BackgroundColor3 = c
		alphaCursor.Position = UDim2.new(1 - a, -1, 0, -1)
		if not hex:IsFocused() then hex.Text = "#" .. c:ToHex():upper() end
		callback(c, a)
	end
	hex.FocusLost:Connect(function()
		local ok, c = pcall(Color3.fromHex, (hex.Text:gsub("#", "")))
		if ok and c then h, s, v = c:ToHSV() end
		update()
	end)
	rainbowBtn.MouseButton1Click:Connect(function() rainbow = not rainbow rbColor() end)
	RunService.Heartbeat:Connect(function()
		if rainbow then h = (tick() * 0.15) % 1 s = math.max(s, 0.6) v = math.max(v, 0.8) update() end
	end)

	local active
	local function handle(i)
		if active == sv then
			s = math.clamp((i.Position.X - sv.AbsolutePosition.X) / sv.AbsoluteSize.X, 0, 1)
			v = 1 - math.clamp((i.Position.Y - sv.AbsolutePosition.Y) / sv.AbsoluteSize.Y, 0, 1)
		elseif active == hue then
			h = 1 - math.clamp((i.Position.Y - hue.AbsolutePosition.Y) / hue.AbsoluteSize.Y, 0, 1)
		elseif active == alpha then
			a = 1 - math.clamp((i.Position.X - alpha.AbsolutePosition.X) / alpha.AbsoluteSize.X, 0, 1)
		end
		update()
	end
	for _, b in ipairs({ sv, hue, alpha }) do
		b.InputBegan:Connect(function(i) if isPress(i) then active = b handle(i) end end)
	end
	UIS.InputChanged:Connect(function(i) if active and isMove(i) then handle(i) end end)
	UIS.InputEnded:Connect(function(i) if isPress(i) then active = nil end end)
	update()
	return { Frame = frame, Set = function(_, c, al) h, s, v = c:ToHSV() a = al or a update() end }
end

------------------------------------------------------------------------
-- Configs
------------------------------------------------------------------------
local function encodeValue(v)
	local t = typeof(v)
	if t == "Color3" then return { __t = "c3", v:ToHex() } end
	if t == "EnumItem" then return { __t = "key", v.Name } end
	if t == "table" and v.Color then return { __t = "col", v.Color:ToHex(), v.Transparency } end
	return v
end
local function decodeValue(v)
	if type(v) == "table" and v.__t then
		if v.__t == "c3" then return Color3.fromHex(v[1]) end
		if v.__t == "key" then return Enum.KeyCode[v[1]] end
		if v.__t == "col" then return { Color = Color3.fromHex(v[1]), Transparency = v[2] } end
	end
	return v
end
local function hasFS() return writefile and readfile and isfile and makefolder and isfolder end
function Library:SaveConfig(name)
	if not hasFS() then return false, "no filesystem" end
	if not isfolder(self.Folder) then makefolder(self.Folder) end
	local data = { __theme = self.ThemeName, __colors = {} }
	for _, k in ipairs(self.ThemeKeys) do data.__colors[k] = T[k]:ToHex() end
	for flag, v in pairs(self.Flags) do data[flag] = encodeValue(v) end
	writefile(self.Folder .. "/" .. name .. ".json", HttpService:JSONEncode(data))
	return true
end
function Library:LoadConfig(name)
	if not hasFS() then return false, "no filesystem" end
	local p = self.Folder .. "/" .. name .. ".json"
	if not isfile(p) then return false, "not found" end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, readfile(p))
	if not ok then return false, "bad file" end
	if data.__colors then
		local th = {}
		for k, hx in pairs(data.__colors) do th[k] = Color3.fromHex(hx) end
		self:SetTheme(th)
		self.ThemeName = data.__theme or "custom"
	end
	for flag, v in pairs(data) do
		if flag:sub(1, 2) ~= "__" and self.Elements[flag] then
			pcall(function() self.Elements[flag]:Set(decodeValue(v)) end)
		end
	end
	return true
end
function Library:ListConfigs()
	local out = {}
	if not hasFS() or not isfolder(self.Folder) then return out end
	for _, f in ipairs(listfiles(self.Folder)) do
		local n = f:match("([^/\\]+)%.json$")
		if n then table.insert(out, n) end
	end
	return out
end
function Library:DeleteConfig(name)
	if hasFS() and delfile and isfile(self.Folder .. "/" .. name .. ".json") then delfile(self.Folder .. "/" .. name .. ".json") return true end
	return false
end

------------------------------------------------------------------------
-- Window
------------------------------------------------------------------------
function Library:CreateWindow(cfg)
	cfg = cfg or {}
	if cfg.Theme then Library:SetTheme(cfg.Theme) end
	if cfg.Folder then Library.Folder = cfg.Folder end
	local Window = { Tabs = {}, Connections = {} }
	table.insert(Library.Windows, Window)

	local gui = new("ScreenGui", { Name = "ezem", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Global, DisplayOrder = 999 })
	pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
	gui.Parent = getParent()
	Window.Gui = gui

	local W, H = cfg.Width or 640, cfg.Height or 460
	local main = new("Frame", { Size = UDim2.fromOffset(W, H), Position = UDim2.fromScale(.5, .5), AnchorPoint = Vector2.new(.5, .5), BorderSizePixel = 0, Parent = gui })
	bind(main, "BackgroundColor3", "Outer")
	stroke(main, BLACK)
	local scale = new("UIScale", { Parent = main })
	Window.Main = main
	local userScale = 1
	local function rescale()
		local vp = workspace.CurrentCamera.ViewportSize
		local s = math.min((vp.X - 20) / W, (vp.Y - 60) / H, 1)
		scale.Scale = math.max(s, 0.45) * userScale
	end
	rescale()
	table.insert(Window.Connections, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale))
	function Window:SetScale(s) userScale = s rescale() end

	-- accent line on top
	local topLine = new("Frame", { Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0, ZIndex = 2, Parent = main })
	bind(topLine, "BackgroundColor3", "Accent")
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0.6) }), Parent = topLine })

	local inner = new("Frame", { Position = UDim2.fromOffset(4, 5), Size = UDim2.new(1, -8, 1, -9), BorderSizePixel = 0, Parent = main })
	bind(inner, "BackgroundColor3", "Bg")
	stroke(inner, "Border")

	-- title bar: logo + "ez" + accent "em" + right info
	local titleBar = new("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Parent = inner })
	local logo = Library:Logo(titleBar, 18)
	logo.Position = UDim2.fromOffset(7, 4)
	local title = cfg.Title or "ezem"
	local titleLbl = new("TextLabel", { Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, RichText = true,
		FontFace = FONT_BOLD, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Center, Parent = titleBar })
	local function renderTitle()
		local a = "#" .. T.Accent:ToHex()
		local base, rest = title:sub(1, 2), title:sub(3)
		titleLbl.TextColor3 = T.Text
		titleLbl.Text = base .. '<font color="' .. a .. '">' .. rest .. "</font>"
	end
	onTheme(renderTitle)
	local infoLbl = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.new(0, 260, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Right, Text = cfg.Subtitle or ("v" .. Library.Version), Parent = titleBar }, "Dim")
	local tl = new("Frame", { Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, Parent = titleBar })
	bind(tl, "BackgroundColor3", "Border")
	makeDraggable(titleBar, main)
	_ = infoLbl

	-- body
	local body = new("Frame", { Position = UDim2.fromOffset(6, 32), Size = UDim2.new(1, -12, 1, -38), BackgroundTransparency = 1, Parent = inner })

	-- sidebar
	local side = new("Frame", { Size = UDim2.new(0, 140, 1, 0), BorderSizePixel = 0, Parent = body })
	bind(side, "BackgroundColor3", "Panel") stroke(side, "Border")
	local userBox = new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, Parent = side })
	local avatar = new("ImageLabel", { Position = UDim2.fromOffset(7, 7), Size = UDim2.fromOffset(30, 30), BorderSizePixel = 0, Parent = userBox })
	bind(avatar, "BackgroundColor3", "Element") stroke(avatar, "ElementBorder") corner(avatar, 15)
	task.spawn(function()
		pcall(function()
			avatar.Image = Players:GetUserThumbnailAsync(Players.LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
		end)
	end)
	label({ Position = UDim2.fromOffset(44, 7), Size = UDim2.new(1, -50, 0, 14), Text = cfg.User or Players.LocalPlayer.Name, TextTruncate = Enum.TextTruncate.AtEnd, Parent = userBox })
	label({ Position = UDim2.fromOffset(44, 23), Size = UDim2.new(1, -50, 0, 14), Text = "uid - " .. tostring(cfg.Uid or 1), Parent = userBox }, "Dim")
	local ub = new("Frame", { Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, Parent = userBox })
	bind(ub, "BackgroundColor3", "Border")

	-- tab search
	local search = new("TextBox", { Position = UDim2.fromOffset(6, 50), Size = UDim2.new(1, -12, 0, 18), Text = "", PlaceholderText = "search...",
		FontFace = FONT, TextSize = 12, ClearTextOnFocus = false, BorderSizePixel = 0, TextXAlignment = Enum.TextXAlignment.Left, Parent = side },
		{ new("UIPadding", { PaddingLeft = UDim.new(0, 5) }) })
	bind(search, "BackgroundColor3", "Element") bind(search, "TextColor3", "Text") bind(search, "PlaceholderColor3", "Dim")
	local searchStroke = stroke(search, "ElementBorder")
	search.Focused:Connect(function() searchStroke.Color = T.Accent end)
	search.FocusLost:Connect(function() searchStroke.Color = T.ElementBorder end)

	local tabList = new("ScrollingFrame", { Position = UDim2.fromOffset(0, 74), Size = UDim2.new(1, 0, 1, -74), BackgroundTransparency = 1,
		ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, Parent = side },
		{ new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }) })

	local content = new("Frame", { Position = UDim2.fromOffset(146, 0), Size = UDim2.new(1, -146, 1, 0), BackgroundTransparency = 1, ClipsDescendants = true, Parent = body })

	-- mobile / floating toggle button with the logo
	local toggleBtn = new("TextButton", { Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 12, 0.5, -23), Text = "", AutoButtonColor = false,
		Visible = UIS.TouchEnabled or cfg.ShowToggleButton == true, Parent = gui })
	bind(toggleBtn, "BackgroundColor3", "Bg") stroke(toggleBtn, "Accent") corner(toggleBtn, 8)
	local tlogo = Library:Logo(toggleBtn, 28)
	tlogo.AnchorPoint = Vector2.new(.5, .5) tlogo.Position = UDim2.fromScale(.5, .5)
	makeDraggable(toggleBtn, toggleBtn)
	local moved = false
	toggleBtn.MouseButton1Down:Connect(function() moved = false end)
	toggleBtn:GetPropertyChangedSignal("Position"):Connect(function() moved = true end)

	local function setVisible(v)
		main.Visible = v
	end
	toggleBtn.MouseButton1Up:Connect(function() if not moved then setVisible(not main.Visible) end end)
	Window.ToggleKey = cfg.ToggleKey or Enum.KeyCode.RightShift
	table.insert(Window.Connections, UIS.InputBegan:Connect(function(i, gp)
		if not gp and i.KeyCode == Window.ToggleKey then setVisible(not main.Visible) end
	end))

	-- watermark
	local wm = new("Frame", { Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, Visible = false, BorderSizePixel = 0, Parent = gui },
		{ new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 8) }) })
	bind(wm, "BackgroundColor3", "Bg") stroke(wm, "Border")
	local wmLine = new("Frame", { Size = UDim2.new(1, 14, 0, 1), Position = UDim2.fromOffset(-6, 0), BorderSizePixel = 0, Parent = wm })
	bind(wmLine, "BackgroundColor3", "Accent")
	local wl = Library:Logo(wm, 14) wl.Position = UDim2.fromOffset(0, 4)
	local wmText = label({ Position = UDim2.fromOffset(20, 0), Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, Text = "ezem", Parent = wm })
	makeDraggable(wm, wm)
	local frames, last = 0, tick()
	table.insert(Window.Connections, RunService.RenderStepped:Connect(function()
		frames += 1
		if tick() - last >= 1 and wm.Visible then
			local ping = 0
			pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
			wmText.Text = string.format("%s  |  %s  |  %d fps  |  %d ms  |  %s", title, cfg.User or Players.LocalPlayer.Name, frames, ping, os.date("%H:%M:%S"))
			frames, last = 0, tick()
		elseif tick() - last >= 1 then frames, last = 0, tick() end
	end))
	function Window:Watermark(v) wm.Visible = v end
	if cfg.Watermark then wm.Visible = true end

	-- tooltip
	local tip = label({ Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0, Visible = false, ZIndex = 80, Text = "", Parent = gui })
	bind(tip, "BackgroundColor3", "Bg") stroke(tip, "Accent")
	new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), Parent = tip })
	local function attachTip(inst, text)
		if not text then return end
		inst.MouseEnter:Connect(function() tip.Text = text tip.Visible = true end)
		inst.MouseLeave:Connect(function() tip.Visible = false end)
		inst.MouseMoved:Connect(function(x, y) tip.Position = UDim2.fromOffset(x + 14, y + 10) end)
	end

	-- popups (dropdowns/colors) overlay layer
	local overlay = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 40, Parent = main })
	Window.Overlay = overlay
	local openPopup
	local function closePopup() if openPopup then openPopup.Visible = false openPopup = nil end end
	local function showPopup(frame, anchor, yOff)
		if openPopup == frame then closePopup() return end
		closePopup()
		local rel = anchor.AbsolutePosition - main.AbsolutePosition
		frame.Position = UDim2.fromOffset(rel.X / scale.Scale, (rel.Y + anchor.AbsoluteSize.Y) / scale.Scale + (yOff or 2))
		frame.Visible = true
		openPopup = frame
	end
	table.insert(Window.Connections, UIS.InputBegan:Connect(function(i)
		if openPopup and isPress(i) then
			local p, a, s = i.Position, openPopup.AbsolutePosition, openPopup.AbsoluteSize
			if p.X < a.X or p.X > a.X + s.X or p.Y < a.Y or p.Y > a.Y + s.Y then
				task.defer(function() if openPopup and not openPopup:GetAttribute("JustOpened") then closePopup() end end)
			end
		end
	end))
	local function markOpened(f)
		f:SetAttribute("JustOpened", true)
		task.delay(0.05, function() f:SetAttribute("JustOpened", nil) end)
	end
	local ctx = { Window = Window, showPopup = showPopup, closePopup = closePopup, markOpened = markOpened, overlay = overlay, attachTip = attachTip }

	local selectedTab
	local order = 0
	local allTabs = {}

	search:GetPropertyChangedSignal("Text"):Connect(function()
		local q = search.Text:lower()
		for _, t in ipairs(allTabs) do t.Holder.Visible = q == "" or t.Name:lower():find(q, 1, true) ~= nil end
	end)

	function Window:Tab(name, opts)
		opts = opts or {}
		order += 1
		local Tab = { SubTabs = {}, Name = name }
		local holder = new("Frame", { Size = UDim2.new(1, 0, 0, 24), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = opts.Order or order, Parent = tabList },
			{ new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })
		Tab.Holder = holder
		local btn = new("TextButton", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, LayoutOrder = 0, Parent = holder })
		bind(btn, "BackgroundColor3", "Element")
		local bar = new("Frame", { Size = UDim2.new(0, 2, 1, 0), BorderSizePixel = 0, Visible = false, Parent = btn })
		bind(bar, "BackgroundColor3", "Accent")
		local txt = label({ Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -10, 1, 0), Text = name, TextColor3 = T.Dim, Parent = btn })
		new("UIGradient", { Transparency = NumberSequence.new(0.2, 1), Parent = btn })
		local subHolder = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, LayoutOrder = 1, Parent = holder }, {
			new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
			new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingBottom = UDim.new(0, 4) }),
		})
		local page = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = content })
		Tab.Page = page
		local selected = false
		onTheme(function() txt.TextColor3 = selected and T.Accent or T.Dim end)

		btn.MouseEnter:Connect(function() if not selected then tween(txt, 0.1, { TextColor3 = T.Text }) end end)
		btn.MouseLeave:Connect(function() if not selected then tween(txt, 0.1, { TextColor3 = T.Dim }) end end)

		function Tab:Select()
			if selectedTab and selectedTab ~= Tab then selectedTab:Deselect() end
			selectedTab = Tab selected = true
			bar.Visible = true
			btn.BackgroundTransparency = 0
			txt.TextColor3 = T.Accent
			subHolder.Visible = #Tab.SubTabs > 0
			page.Visible = true
			page.Position = UDim2.fromOffset(0, 8)
			tween(page, 0.15, { Position = UDim2.fromOffset(0, 0) })
			if Tab.SubTabs[1] and not Tab.Current then Tab.SubTabs[1]:Select() elseif Tab.Current then Tab.Current:Select() end
		end
		function Tab:Deselect()
			selected = false
			bar.Visible = false
			btn.BackgroundTransparency = 1
			txt.TextColor3 = T.Dim
			subHolder.Visible = false
			page.Visible = false
		end
		btn.MouseButton1Click:Connect(function() Tab:Select() end)

		local function buildSectionsArea(parentPage)
			local scroll = new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
				ScrollBarThickness = IsMobile and 0 or 2, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = parentPage },
				{ new("UIPadding", { PaddingBottom = UDim.new(0, 6) }) })
			bind(scroll, "ScrollBarImageColor3", "Accent")
			local function col(x)
				return new("Frame", { Position = x, Size = UDim2.new(0.5, -3, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = scroll },
					{ new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }), new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingRight = UDim.new(0, 2) }) })
			end
			return { Left = col(UDim2.new()), Right = col(UDim2.new(0.5, 3, 0, 0)) }
		end

		local defaultArea
		local function makeSectionFn(owner, getArea)
			function owner:Section(stitle, sideName)
				local area = getArea()
				return Library._Section(ctx, area[(sideName == "Right") and "Right" or "Left"], stitle)
			end
		end
		makeSectionFn(Tab, function() defaultArea = defaultArea or buildSectionsArea(page) return defaultArea end)

		local subOrder = 0
		function Tab:SubTab(sname)
			subOrder += 1
			local Sub = {}
			local sbtn = new("TextButton", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, LayoutOrder = subOrder, Parent = subHolder })
			local dash = new("Frame", { Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(8, 1), BorderSizePixel = 0, Parent = sbtn })
			bind(dash, "BackgroundColor3", "Border")
			local stxt = label({ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -12, 1, 0), Text = sname, TextColor3 = T.Dim, Parent = sbtn })
			local spage = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = page })
			local sarea
			local on = false
			onTheme(function() stxt.TextColor3 = on and T.Accent or T.Dim end)
			makeSectionFn(Sub, function() sarea = sarea or buildSectionsArea(spage) return sarea end)
			function Sub:Select()
				if Tab.Current and Tab.Current ~= Sub then Tab.Current:Deselect() end
				Tab.Current = Sub on = true
				stxt.TextColor3 = T.Accent
				spage.Visible = true
			end
			function Sub:Deselect() on = false stxt.TextColor3 = T.Dim spage.Visible = false end
			sbtn.MouseButton1Click:Connect(function() Sub:Select() end)
			table.insert(Tab.SubTabs, Sub)
			if selectedTab == Tab then subHolder.Visible = true if not Tab.Current then Sub:Select() end end
			return Sub
		end

		table.insert(Window.Tabs, Tab)
		table.insert(allTabs, Tab)
		if not selectedTab then task.defer(function() if not selectedTab then Tab:Select() end end) end
		return Tab
	end

	function Window:Toggle(state)
		if state == nil then state = not main.Visible end
		setVisible(state)
	end
	function Window:Destroy()
		for _, c in ipairs(Window.Connections) do c:Disconnect() end
		gui:Destroy()
	end

	-- auto Settings + Theme tabs (added after user tabs)
	if cfg.AutoSettings ~= false then
		task.defer(function() Library._BuildSettings(Window, cfg) end)
	end

	if cfg.Notify ~= false then
		task.delay(0.3, function() Library:Notify({ Title = title, Content = "loaded. press " .. Window.ToggleKey.Name .. " to toggle.", Type = "success", Duration = 4 }) end)
	end
	return Window
end

------------------------------------------------------------------------
-- ESP + crosshair visuals (shared by the real ESP and the in-menu preview)
------------------------------------------------------------------------
Library.FontList = { "tahoma", "pixel", "code", "gotham", "roboto", "ubuntu" }
local FontFaces = {
	pixel = Font.fromEnum(Enum.Font.Arcade),
	code = Font.fromEnum(Enum.Font.Code),
	gotham = Font.fromEnum(Enum.Font.GothamBold),
	roboto = Font.fromEnum(Enum.Font.RobotoMono),
	ubuntu = Font.fromEnum(Enum.Font.Ubuntu),
}
-- load any ttf as an esp font: Library:LoadFont("smallest", "https://.../font.ttf")
function Library:LoadFont(name, url)
	local ok = pcall(function()
		local ttf = "ezem_font_" .. name .. ".ttf"
		if not isfile(ttf) then writefile(ttf, game:HttpGet(url)) end
		writefile("ezem_font_" .. name .. ".json", HttpService:JSONEncode({
			name = name, faces = { { name = "Regular", weight = 400, style = "normal", assetId = getcustomasset(ttf) } } }))
		FontFaces[name] = Font.new(getcustomasset("ezem_font_" .. name .. ".json"))
	end)
	if ok and not table.find(self.FontList, name) then table.insert(self.FontList, name) end
	return ok
end
local function espFont(name) return FontFaces[name] or (name == "tahoma" and FONT) or FONT end

Library.ESPDefaults = {
	Enabled = true, Box = true, BoxStyle = "full", Fill = true, FillOpacity = 12,
	Name = true, Health = true, HealthText = true, Distance = true, Tool = true, Tracer = false,
	TeamCheck = false, MaxDistance = 2000,
	Color1 = rgb(255, 60, 90), Color2 = rgb(140, 70, 255), Color3 = rgb(60, 200, 255),
	Gradient = true, Spin = true, SpinSpeed = 120, Pulse = true, PulseSpeed = 2, SizeAnim = false, SizeAmount = 6,
	Outline = true, Glow = true, GlowSize = 8, GlowStrength = 75, GlowBright = 35,
	Font = "tahoma", TextSize = 13, NameColor = rgb(255, 255, 255), NameGradient = false,
}
Library.CrosshairDefaults = {
	Enabled = false, FollowMouse = false, Size = 10, Gap = 5, Thickness = 2,
	Color1 = rgb(255, 60, 90), Color2 = rgb(140, 70, 255), Color3 = rgb(60, 200, 255),
	Gradient = true, Spin = true, SpinSpeed = 180, Pulse = true, PulseSpeed = 2, SizeAnim = true, SizeAmount = 3,
	Outline = true, Glow = true, GlowSize = 6, GlowStrength = 70, Dot = true, Arms = 4,
}

local WHITE = rgb(255, 255, 255)
local function seq(s, bright)
	local b = bright or 0
	local function c(x) return x:Lerp(WHITE, b) end
	return ColorSequence.new({ ColorSequenceKeypoint.new(0, c(s.Color1)), ColorSequenceKeypoint.new(0.5, c(s.Color2)), ColorSequenceKeypoint.new(1, c(s.Color3)) })
end
-- sample the 3-colour loop at 0..1 (used for pieces that can't hold a UIGradient nicely)
local function sample(s, a)
	a = a % 1
	if not s.Gradient then return s.Color1 end
	if a < 1 / 3 then return s.Color1:Lerp(s.Color2, a * 3)
	elseif a < 2 / 3 then return s.Color2:Lerp(s.Color3, (a - 1 / 3) * 3)
	else return s.Color3:Lerp(s.Color1, (a - 2 / 3) * 3) end
end
local function ring(parent, inset, thick, z)
	local f = new("Frame", { Position = UDim2.fromOffset(inset, inset), Size = UDim2.new(1, -inset * 2, 1, -inset * 2), BackgroundTransparency = 1, ZIndex = z, Parent = parent })
	local s = new("UIStroke", { Thickness = thick, LineJoinMode = Enum.LineJoinMode.Miter, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = f })
	return f, s
end
-- bloom falloff: layer 1 is the brightest, every next frame is further out and more transparent
local function bloomAlpha(i, n, strength, pulse)
	local k = 1 - (i - 1) / n
	local a = (strength / 100) * (k ^ 2.2) * (0.55 + 0.45 * pulse)
	return math.clamp(1 - a, 0, 1)
end

local MAXGLOW = 14
-- builds one esp visual inside `parent`
local function buildESP(parent, z)
	z = z or 5
	local root = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), Parent = parent })
	-- bloom: up to 14 stacked 1px rings, each further out with lower opacity
	local glows = {}
	for i = 1, MAXGLOW do
		local f, s = ring(root, -1 - i, 1, z)
		glows[i] = { f = f, s = s, g = new("UIGradient", { Parent = s }) }
	end
	local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = WHITE, ZIndex = z, Parent = root })
	local fillG = new("UIGradient", { Parent = fill })
	-- black / colour / black : pixel-perfect 1px rings
	local _, outerS = ring(root, -1, 1, z + 1) outerS.Color = BLACK
	local _, mainS = ring(root, 0, 1, z + 2)
	local mainG = new("UIGradient", { Parent = mainS })
	local _, innerS = ring(root, 1, 1, z + 1) innerS.Color = BLACK

	-- corner box: 8 coloured lines + 8 black backings
	local corners = {}
	for i = 1, 8 do
		local back = new("Frame", { BorderSizePixel = 0, BackgroundColor3 = BLACK, ZIndex = z + 1, Parent = root })
		local line = new("Frame", { BorderSizePixel = 0, ZIndex = z + 2, Parent = root })
		corners[i] = { b = back, l = line }
	end

	local hpBack = new("Frame", { BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = z + 1, Parent = root })
	local hpFill = new("Frame", { AnchorPoint = Vector2.new(0, 1), BorderSizePixel = 0, BackgroundColor3 = WHITE, ZIndex = z + 2, Parent = hpBack })
	local hpG = new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(120, 255, 120), rgb(255, 70, 70)), Parent = hpFill })
	_ = hpG
	local function text(anchor, size)
		return new("TextLabel", { AnchorPoint = anchor, BackgroundTransparency = 1, TextStrokeTransparency = 0, TextStrokeColor3 = BLACK,
			Size = UDim2.fromOffset(size or 200, 14), ZIndex = z + 3, Parent = root })
	end
	local nameL = text(Vector2.new(0.5, 1)) local nameG = new("UIGradient", { Parent = nameL })
	local distL = text(Vector2.new(0.5, 0))
	local toolL = text(Vector2.new(0.5, 0))
	local hpL = text(Vector2.new(1, 0.5), 30) hpL.TextXAlignment = Enum.TextXAlignment.Right

	local tracer = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, ZIndex = z, Parent = parent })
	local tracerS = new("UIStroke", { Color = BLACK, Thickness = 1, Parent = tracer })
	_ = tracerS

	local obj = { Root = root }
	function obj:Hide() root.Visible = false tracer.Visible = false end
	-- extra = { Tool = "knife", From = Vector2 (tracer start) }
	function obj:Render(s, x, y, w, h, name, dist, hp, t, extra)
		extra = extra or {}
		root.Visible = s.Enabled
		if not s.Enabled then tracer.Visible = false return end
		local pulse = s.Pulse and (math.sin(t * s.PulseSpeed * math.pi) * 0.5 + 0.5) or 1
		if s.SizeAnim then
			local d = math.floor(pulse * s.SizeAmount + 0.5)
			x, y, w, h = x - d, y - d, w + d * 2, h + d * 2
		end
		x, y, w, h = math.floor(x + 0.5), math.floor(y + 0.5), math.floor(w + 0.5), math.floor(h + 0.5)
		root.Position = UDim2.fromOffset(x, y)
		root.Size = UDim2.fromOffset(w, h)

		local cs = s.Gradient and seq(s) or ColorSequence.new(s.Color1)
		local csBright = s.Gradient and seq(s, (s.GlowBright or 0) / 100) or ColorSequence.new(s.Color1:Lerp(WHITE, (s.GlowBright or 0) / 100))
		local rot = s.Spin and (t * s.SpinSpeed) % 360 or 45
		local full = s.Box and s.BoxStyle ~= "corner"
		local cornerOn = s.Box and s.BoxStyle == "corner"

		mainS.Enabled = full mainG.Color = cs mainG.Rotation = rot
		outerS.Enabled = full and s.Outline innerS.Enabled = full and s.Outline

		fill.Visible = s.Box and s.Fill
		if fill.Visible then
			fillG.Color = cs fillG.Rotation = rot
			fill.BackgroundTransparency = 1 - (s.FillOpacity / 100) * (0.6 + 0.4 * pulse)
		end

		local n = math.clamp(math.floor(s.GlowSize), 1, MAXGLOW)
		for i, gl in ipairs(glows) do
			local on = s.Box and s.Glow and i <= n
			gl.s.Enabled = on
			if on then
				gl.s.Transparency = bloomAlpha(i, n, s.GlowStrength, pulse)
				gl.g.Color = i <= 2 and csBright or cs
				gl.g.Rotation = rot
			end
		end

		-- corner box
		local cl = math.max(math.floor(math.min(w, h) * 0.25), 3)
		local spec = {
			{ 0, 0, cl, 1 }, { 0, 0, 1, cl },
			{ w - cl, 0, cl, 1 }, { w - 1, 0, 1, cl },
			{ 0, h - 1, cl, 1 }, { 0, h - cl, 1, cl },
			{ w - cl, h - 1, cl, 1 }, { w - 1, h - cl, 1, cl },
		}
		for i, c in ipairs(corners) do
			c.l.Visible = cornerOn c.b.Visible = cornerOn and s.Outline
			if cornerOn then
				local p = spec[i]
				c.l.Position = UDim2.fromOffset(p[1], p[2]) c.l.Size = UDim2.fromOffset(p[3], p[4])
				c.b.Position = UDim2.fromOffset(p[1] - 1, p[2] - 1) c.b.Size = UDim2.fromOffset(p[3] + 2, p[4] + 2)
				c.l.BackgroundColor3 = sample(s, (i / 8) + (s.Spin and t * s.SpinSpeed / 360 or 0))
			end
		end

		local hpOn = s.Health
		hpBack.Visible = hpOn
		if hpOn then
			hpBack.Position = UDim2.fromOffset(-5, -1)
			hpBack.Size = UDim2.fromOffset(3, h + 2)
			hpFill.Position = UDim2.new(0, 1, 1, -1)
			hpFill.Size = UDim2.new(0, 1, 0, math.floor(h * math.clamp(hp, 0, 1) + 0.5))
		end
		hpL.Visible = hpOn and s.HealthText and hp < 0.99
		if hpL.Visible then
			hpL.FontFace = espFont(s.Font) hpL.TextSize = math.max(s.TextSize - 2, 8)
			hpL.Text = tostring(math.floor(hp * 100 + 0.5))
			hpL.TextColor3 = rgb(255, 70, 70):Lerp(rgb(120, 255, 120), hp)
			hpL.Position = UDim2.new(0, -7, 0, math.floor(h * (1 - hp)))
		end

		local font = espFont(s.Font)
		nameL.Visible = s.Name
		if s.Name then
			nameL.FontFace = font nameL.TextSize = s.TextSize
			nameL.Text = name nameL.TextColor3 = s.NameColor
			nameL.Position = UDim2.new(0, math.floor(w / 2), 0, -3)
			nameG.Enabled = s.NameGradient nameG.Color = cs nameG.Rotation = rot
		end
		local below = 3
		distL.Visible = s.Distance
		if s.Distance then
			distL.FontFace = font distL.TextSize = s.TextSize - 1
			distL.TextColor3 = s.NameColor
			distL.Text = math.floor(dist) .. "m"
			distL.Position = UDim2.new(0, math.floor(w / 2), 1, below)
			below = below + s.TextSize
		end
		toolL.Visible = s.Tool and extra.Tool ~= nil
		if toolL.Visible then
			toolL.FontFace = font toolL.TextSize = s.TextSize - 1
			toolL.TextColor3 = s.NameColor:Lerp(rgb(150, 150, 150), 0.4)
			toolL.Text = extra.Tool
			toolL.Position = UDim2.new(0, math.floor(w / 2), 1, below)
		end

		tracer.Visible = s.Tracer and extra.From ~= nil
		if tracer.Visible then
			local a, b = extra.From, Vector2.new(x + w / 2, y + h)
			local d = b - a
			tracer.Position = UDim2.fromOffset(math.floor((a.X + b.X) / 2), math.floor((a.Y + b.Y) / 2))
			tracer.Size = UDim2.fromOffset(math.floor(d.Magnitude), 1)
			tracer.Rotation = math.deg(math.atan2(d.Y, d.X))
			tracer.BackgroundColor3 = sample(s, s.Spin and t * s.SpinSpeed / 360 or 0)
		end
	end
	function obj:Destroy() root:Destroy() tracer:Destroy() end
	return obj
end
Library._buildESP = buildESP

-- the real esp: local ESP = UI:CreateESP({ ...overrides }) ; ESP.Settings.Box = false ; ESP:Destroy()
function Library:CreateESP(opts)
	local ESP = { Settings = {}, Objects = {} }
	for k, v in pairs(Library.ESPDefaults) do ESP.Settings[k] = v end
	for k, v in pairs(opts or {}) do ESP.Settings[k] = v end
	local gui = new("ScreenGui", { Name = "ezem_esp", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5 })
	gui.Parent = getParent()
	ESP.Gui = gui
	local lp = Players.LocalPlayer
	local conn = RunService.RenderStepped:Connect(function()
		local s, cam, t = ESP.Settings, workspace.CurrentCamera, os.clock()
		local vp = cam.ViewportSize
		local from = Vector2.new(vp.X / 2, vp.Y)
		local seen = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp then
				local char = p.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local o = ESP.Objects[p]
				if not o then o = buildESP(gui, 5) ESP.Objects[p] = o end
				seen[p] = true
				local show = hrp and hum and hum.Health > 0 and s.Enabled and not (s.TeamCheck and p.Team == lp.Team)
				if show then
					local dist = (cam.CFrame.Position - hrp.Position).Magnitude
					local top, on1 = cam:WorldToViewportPoint(hrp.Position + Vector3.new(0, 3, 0))
					local bot, on2 = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.5, 0))
					if dist <= s.MaxDistance and (on1 or on2) and top.Z > 0 then
						local h = math.max(bot.Y - top.Y, 6)
						local w = h * 0.55
						local tool = char:FindFirstChildOfClass("Tool")
						o:Render(s, top.X - w / 2, top.Y, w, h, p.DisplayName, dist, hum.Health / hum.MaxHealth, t,
							{ Tool = tool and tool.Name, From = from })
					else o:Hide() end
				else o:Hide() end
			end
		end
		for p, o in pairs(ESP.Objects) do if not seen[p] then o:Destroy() ESP.Objects[p] = nil end end
	end)
	function ESP:Destroy() conn:Disconnect() gui:Destroy() end
	return ESP
end

------------------------------------------------------------------------
-- Crosshair: spinning gradient, pulse, size animation, black outline, bloom
------------------------------------------------------------------------
local function buildCrosshair(parent, z)
	z = z or 50
	local root = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 1), ZIndex = z, Parent = parent })
	local arms = {}
	for i = 1, 4 do
		local holder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 1), Rotation = (i - 1) * 90, ZIndex = z, Parent = root })
		local glows = {}
		for g = 1, MAXGLOW do
			local f = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), BorderSizePixel = 0, BackgroundColor3 = WHITE, ZIndex = z, Parent = holder })
			glows[g] = { f = f, g = new("UIGradient", { Parent = f }) }
		end
		local back = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), BorderSizePixel = 0, BackgroundColor3 = BLACK, ZIndex = z + 1, Parent = holder })
		local line = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), BorderSizePixel = 0, BackgroundColor3 = WHITE, ZIndex = z + 2, Parent = holder })
		arms[i] = { h = holder, glows = glows, back = back, line = line, g = new("UIGradient", { Parent = line }) }
	end
	local dotBack = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = BLACK, ZIndex = z + 1, Parent = root })
	local dot = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = WHITE, ZIndex = z + 2, Parent = root })
	local dotG = new("UIGradient", { Parent = dot })

	local obj = { Root = root }
	function obj:Render(s, cx, cy, t)
		root.Visible = s.Enabled
		if not s.Enabled then return end
		root.Position = UDim2.fromOffset(math.floor(cx + 0.5), math.floor(cy + 0.5))
		local pulse = s.Pulse and (math.sin(t * s.PulseSpeed * math.pi) * 0.5 + 0.5) or 1
		local extra = s.SizeAnim and math.floor(pulse * s.SizeAmount + 0.5) or 0
		local len, gap, th = math.floor(s.Size + extra), math.floor(s.Gap + extra * 0.5), math.max(math.floor(s.Thickness), 1)
		root.Rotation = s.Spin and (t * s.SpinSpeed) % 360 or 0
		local n = math.clamp(math.floor(s.GlowSize), 1, MAXGLOW)
		for i, a in ipairs(arms) do
			local on = i <= (s.Arms or 4)
			a.h.Visible = on
			if on then
				-- colour shifts along each arm so the whole crosshair reads as one rotating gradient
				local c1, c2 = sample(s, (i - 1) / 4 + t * 0.15), sample(s, i / 4 + t * 0.15)
				local cseq = ColorSequence.new(c1, c2)
				a.line.Position = UDim2.fromOffset(gap, 0) a.line.Size = UDim2.fromOffset(len, th)
				a.g.Color = cseq
				a.back.Visible = s.Outline
				a.back.Position = UDim2.fromOffset(gap - 1, 0) a.back.Size = UDim2.fromOffset(len + 2, th + 2)
				for g, gl in ipairs(a.glows) do
					local gon = s.Glow and g <= n
					gl.f.Visible = gon
					if gon then
						gl.f.Position = UDim2.fromOffset(gap - 1 - g, 0)
						gl.f.Size = UDim2.fromOffset(len + 2 + g * 2, th + 2 + g * 2)
						gl.f.BackgroundTransparency = bloomAlpha(g, n, s.GlowStrength, pulse)
						gl.g.Color = g <= 2 and ColorSequence.new(c1:Lerp(WHITE, 0.35), c2:Lerp(WHITE, 0.35)) or cseq
					end
				end
			end
		end
		dot.Visible = s.Dot dotBack.Visible = s.Dot and s.Outline
		dot.Size = UDim2.fromOffset(th, th) dotBack.Size = UDim2.fromOffset(th + 2, th + 2)
		dotG.Color = seq(s) dotG.Rotation = (t * 200) % 360
	end
	function obj:Destroy() root:Destroy() end
	return obj
end
Library._buildCrosshair = buildCrosshair

-- local CH = UI:CreateCrosshair({ Enabled = true }) ; CH.Settings.Size = 14 ; CH:Destroy()
function Library:CreateCrosshair(opts)
	local CH = { Settings = {} }
	for k, v in pairs(Library.CrosshairDefaults) do CH.Settings[k] = v end
	for k, v in pairs(opts or {}) do CH.Settings[k] = v end
	local gui = new("ScreenGui", { Name = "ezem_crosshair", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6 })
	gui.Parent = getParent()
	local vis = buildCrosshair(gui, 50)
	local conn = RunService.RenderStepped:Connect(function()
		local s = CH.Settings
		local pos
		if s.FollowMouse then
			local m = UIS:GetMouseLocation()
			pos = m
		else
			local vp = workspace.CurrentCamera.ViewportSize
			pos = Vector2.new(vp.X / 2, vp.Y / 2)
		end
		vis:Render(s, pos.X, pos.Y, os.clock())
	end)
	function CH:Destroy() conn:Disconnect() gui:Destroy() end
	return CH
end

------------------------------------------------------------------------
-- Section + elements
------------------------------------------------------------------------
function Library._Section(ctx, column, title)
	local showPopup, closePopup, markOpened, overlay, attachTip = ctx.showPopup, ctx.closePopup, ctx.markOpened, ctx.overlay, ctx.attachTip
	local Section = {}
	local frame = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, Parent = column })
	bind(frame, "BackgroundColor3", "Panel") stroke(frame, "Border")
	local titleLbl = label({ Position = UDim2.fromOffset(8, -7), Size = UDim2.fromOffset(0, 14), AutomaticSize = Enum.AutomaticSize.X,
		Text = " " .. title .. " ", BackgroundTransparency = 0, ZIndex = 3, Parent = frame })
	bind(titleLbl, "BackgroundColor3", "Bg")
	titleLbl.BorderSizePixel = 0
	-- small accent tick before title
	local tick_ = new("Frame", { Position = UDim2.fromOffset(4, -1), Size = UDim2.fromOffset(2, 2), BorderSizePixel = 0, ZIndex = 4, Parent = frame })
	bind(tick_, "BackgroundColor3", "Accent")
	local list = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = frame }, {
		new("UIListLayout", { Padding = UDim.new(0, IsMobile and 6 or 3), SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }),
	})
	local n = 0
	local function row(h)
		n += 1
		return new("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, LayoutOrder = n, Parent = list })
	end
	local ROW = IsMobile and 26 or 21
	local function register(o, obj) if o.Flag then Library.Elements[o.Flag] = obj end end

	local function addColorTo(holder, opts)
		opts = opts or {}
		local color = opts.Default or Color3.fromRGB(230, 230, 230)
		local alpha = opts.Transparency or 0
		local sw = new("ImageButton", { Size = UDim2.fromOffset(IsMobile and 26 or 20, 11), BackgroundColor3 = color, Image = "", AutoButtonColor = false,
			LayoutOrder = -#holder:GetChildren(), Parent = holder })
		stroke(sw, BLACK)
		local checker = new("ImageLabel", { Size = UDim2.fromScale(1, 1), Image = CHECKER, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(6, 6), BackgroundTransparency = 1, ZIndex = 0, Parent = sw })
		new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = sw }, { shine(nil, 150) })
		local obj = { Value = color, Transparency = alpha }
		local function apply(c, a)
			obj.Value, obj.Transparency = c, a
			sw.BackgroundColor3 = c sw.BackgroundTransparency = a
			checker.Visible = a > 0
			if opts.Flag then Library.Flags[opts.Flag] = { Color = c, Transparency = a } end
			if opts.Callback then task.spawn(opts.Callback, c, a) end
		end
		local picker = HSVPicker(overlay, color, alpha, apply)
		sw.MouseButton1Click:Connect(function() markOpened(picker.Frame) showPopup(picker.Frame, sw, 4) end)
		function obj:Set(c, a)
			if type(c) == "table" then c, a = c.Color, c.Transparency end
			picker:Set(c, a)
		end
		register(opts, obj)
		return obj
	end
	local function swatchHolder(parent)
		return new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(0, 12), AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1, Parent = parent }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
				VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
	end

	-- keybind widget (shared by Keybind and Toggle:AddKeybind)
	local function keyWidget(parent, o, onPress)
		local key = o.Default
		local mode = o.Mode or "Toggle"
		local b = new("TextButton", { Size = UDim2.fromOffset(0, IsMobile and 20 or 15), AutomaticSize = Enum.AutomaticSize.X, Text = "", FontFace = FONT,
			TextSize = TEXT_SIZE - 1, AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = 100, Parent = parent },
			{ new("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }) })
		bind(b, "BackgroundColor3", "Element") bind(b, "TextColor3", "Dim") stroke(b, "ElementBorder")
		local obj = { Value = key, Mode = mode }
		local listening = false
		local function show() b.Text = listening and "..." or ("[" .. (key and key.Name:lower() or "none") .. "]") end
		b.MouseButton1Click:Connect(function() listening = true show() end)
		b.MouseButton2Click:Connect(function()
			local modes = { "Toggle", "Hold", "Always" }
			local idx = table.find(modes, mode) or 1
			mode = modes[idx % 3 + 1] obj.Mode = mode
			Library:Notify({ Title = "keybind", Content = (o.Text or "key") .. " mode: " .. mode:lower(), Duration = 2 })
			if mode == "Always" and onPress then onPress("always") end
		end)
		UIS.InputBegan:Connect(function(i, gp)
			if listening and (i.UserInputType == Enum.UserInputType.Keyboard) then
				key = (i.KeyCode ~= Enum.KeyCode.Escape and i.KeyCode ~= Enum.KeyCode.Backspace) and i.KeyCode or nil
				listening = false obj.Value = key show()
				if o.Flag then Library.Flags[o.Flag] = key end
				if o.Changed then task.spawn(o.Changed, key) end
			elseif not gp and key and i.KeyCode == key and onPress then
				onPress(mode == "Hold" and "down" or "press")
			end
		end)
		UIS.InputEnded:Connect(function(i, gp)
			if not gp and key and i.KeyCode == key and mode == "Hold" and onPress then onPress("up") end
		end)
		show()
		function obj:Set(k) key = k obj.Value = k show() if o.Flag then Library.Flags[o.Flag] = k end end
		register(o, obj)
		return obj
	end

	--------------------------------------------------------------- Toggle
	function Section:Toggle(o)
		o = o or {}
		local r = row(ROW)
		local state = o.Default or false
		local btn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = r })
		local sz = IsMobile and 14 or 11
		local box = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(sz, sz), BorderSizePixel = 0, Parent = r })
		local boxStroke = stroke(box, BLACK)
		shine(box)
		local txt = label({ Position = UDim2.fromOffset(sz + 8, 0), Size = UDim2.new(1, -90, 1, 0), Text = o.Text or "toggle", TextColor3 = T.Dim, Parent = r })
		local holder = swatchHolder(r)
		local obj = { Value = state }
		local function paint()
			box.BackgroundColor3 = state and T.Accent or T.Off
			txt.TextColor3 = state and T.Text or T.Dim
		end
		onTheme(paint)
		local function set(v, silent)
			state = v obj.Value = v
			tween(box, 0.12, { BackgroundColor3 = v and T.Accent or T.Off })
			txt.TextColor3 = v and T.Text or T.Dim
			if o.Flag then Library.Flags[o.Flag] = v end
			if not silent and o.Callback then task.spawn(o.Callback, v) end
		end
		btn.MouseButton1Click:Connect(function() set(not state) end)
		btn.MouseEnter:Connect(function() boxStroke.Color = T.Accent end)
		btn.MouseLeave:Connect(function() boxStroke.Color = BLACK end)
		attachTip(btn, o.Tooltip)
		set(state, true)
		function obj:Set(v) set(v) end
		function obj:AddColor(opts) return addColorTo(holder, opts) end
		function obj:AddKeybind(opts)
			opts = opts or {}
			return keyWidget(holder, opts, function(kind)
				if kind == "press" then set(not state)
				elseif kind == "down" or kind == "always" then set(true)
				elseif kind == "up" then set(false) end
			end)
		end
		register(o, obj)
		return obj
	end

	--------------------------------------------------------------- Slider
	function Section:Slider(o)
		o = o or {}
		local min, max, dec = o.Min or 0, o.Max or 100, o.Decimals or 0
		local val = math.clamp(o.Default or min, min, max)
		local r = row(IsMobile and 34 or 28)
		label({ Size = UDim2.new(1, -50, 0, 14), Text = o.Text or "slider", Parent = r }, "Dim")
		local valBox = new("TextBox", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 60, 0, 14), BackgroundTransparency = 1,
			FontFace = FONT, TextSize = TEXT_SIZE, TextXAlignment = Enum.TextXAlignment.Right, ClearTextOnFocus = true, Text = "", Parent = r })
		bind(valBox, "TextColor3", "Text")
		local track = new("TextButton", { Position = UDim2.fromOffset(0, 17), Size = UDim2.new(1, 0, 0, IsMobile and 10 or 6), Text = "", AutoButtonColor = false, BorderSizePixel = 0, Parent = r })
		bind(track, "BackgroundColor3", "Off")
		local trackStroke = stroke(track, BLACK)
		local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, Parent = track })
		bind(fill, "BackgroundColor3", "Accent") shine(fill, 170)
		local obj = { Value = val }
		local function set(v, silent)
			local m = 10 ^ dec
			v = math.clamp(math.floor(v * m + 0.5) / m, min, max)
			val = v obj.Value = v
			tween(fill, 0.06, { Size = UDim2.fromScale((v - min) / (max - min), 1) })
			valBox.Text = tostring(v) .. (o.Suffix or "")
			if o.Flag then Library.Flags[o.Flag] = v end
			if not silent and o.Callback then task.spawn(o.Callback, v) end
		end
		valBox.FocusLost:Connect(function()
			local num = tonumber((valBox.Text:gsub("[^%d%.%-]", "")))
			set(num or val)
		end)
		local dragging = false
		local function fromInput(i)
			local p = math.clamp((i.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
			set(min + (max - min) * p)
		end
		track.InputBegan:Connect(function(i) if isPress(i) then dragging = true fromInput(i) end end)
		track.MouseEnter:Connect(function() trackStroke.Color = T.Accent end)
		track.MouseLeave:Connect(function() trackStroke.Color = BLACK end)
		UIS.InputChanged:Connect(function(i) if dragging and isMove(i) then fromInput(i) end end)
		UIS.InputEnded:Connect(function(i) if isPress(i) then dragging = false end end)
		attachTip(track, o.Tooltip)
		set(val, true)
		function obj:Set(v) set(v) end
		register(o, obj)
		return obj
	end

	--------------------------------------------------------------- Dropdown
	function Section:Dropdown(o)
		o = o or {}
		local options = o.Options or {}
		local multi = o.Multi
		local selected = multi and {} or o.Default
		if multi and type(o.Default) == "table" then for _, v in ipairs(o.Default) do selected[v] = true end end
		local r = row(IsMobile and 44 or 38)
		label({ Size = UDim2.new(1, 0, 0, 14), Text = o.Text or "dropdown", Parent = r }, "Dim")
		local box = new("TextButton", { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, IsMobile and 24 or 18), Text = "", AutoButtonColor = false, BorderSizePixel = 0, Parent = r })
		bind(box, "BackgroundColor3", "Element")
		local boxStroke = stroke(box, "ElementBorder")
		local valLbl = label({ Position = UDim2.fromOffset(5, 0), Size = UDim2.new(1, -24, 1, 0), Text = "", TextTruncate = Enum.TextTruncate.AtEnd, Parent = box })
		local plus = label({ Size = UDim2.new(1, -6, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, Text = "+", Parent = box }, "Dim")

		local pop = new("Frame", { Size = UDim2.fromOffset(100, 0), BorderSizePixel = 0, Visible = false, ZIndex = 45, Parent = overlay })
		bind(pop, "BackgroundColor3", "Element") stroke(pop, "ElementBorder")
		local ih = IsMobile and 24 or 18
		local filter = new("TextBox", { Size = UDim2.new(1, 0, 0, ih), BackgroundTransparency = 1, Text = "", PlaceholderText = "  search...", FontFace = FONT,
			TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ZIndex = 46, Parent = pop })
		bind(filter, "TextColor3", "Text") bind(filter, "PlaceholderColor3", "Dim")
		local fl = new("Frame", { Position = UDim2.new(0, 0, 0, ih), Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, ZIndex = 46, Parent = pop })
		bind(fl, "BackgroundColor3", "ElementBorder")
		local listF = new("ScrollingFrame", { Position = UDim2.fromOffset(0, ih + 1), Size = UDim2.new(1, 0, 1, -(ih + 1)), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 2, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 46, Parent = pop },
			{ new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })
		bind(listF, "ScrollBarImageColor3", "Accent")
		local showFilter = #options > 6
		filter.Visible = showFilter fl.Visible = showFilter
		if not showFilter then listF.Position = UDim2.new() listF.Size = UDim2.fromScale(1, 1) end

		local obj = {}
		local buttons = {}
		local function refresh()
			if multi then
				local t = {}
				for _, v in ipairs(options) do if selected[v] then table.insert(t, v) end end
				valLbl.Text = #t > 0 and table.concat(t, ", ") or "none"
				obj.Value = t
			else
				valLbl.Text = selected and tostring(selected) or "none"
				obj.Value = selected
			end
			for v, b in pairs(buttons) do
				local on = (multi and selected[v]) or (not multi and selected == v)
				b.TextColor3 = on and T.Accent or T.Text
			end
			if o.Flag then Library.Flags[o.Flag] = obj.Value end
		end
		onTheme(refresh)
		local function build()
			for _, b in pairs(buttons) do b:Destroy() end
			buttons = {}
			for i, v in ipairs(options) do
				local b = new("TextButton", { Size = UDim2.new(1, 0, 0, ih), BackgroundTransparency = 1, Text = "  " .. tostring(v), FontFace = FONT, TextSize = TEXT_SIZE,
					TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = i, ZIndex = 47, Parent = listF })
				b.MouseButton1Click:Connect(function()
					if multi then selected[v] = not selected[v] else selected = v closePopup() plus.Text = "+" end
					refresh()
					if o.Callback then task.spawn(o.Callback, obj.Value) end
				end)
				buttons[v] = b
			end
			pop.Size = UDim2.new(0, 0, 0, math.min(#options, 6) * ih + (showFilter and ih + 1 or 0))
		end
		filter:GetPropertyChangedSignal("Text"):Connect(function()
			local q = filter.Text:lower()
			for v, b in pairs(buttons) do b.Visible = q == "" or tostring(v):lower():find(q, 1, true) ~= nil end
		end)
		box.MouseButton1Click:Connect(function()
			pop.Size = UDim2.fromOffset(box.AbsoluteSize.X / scaleOf(box), pop.Size.Y.Offset)
			markOpened(pop)
			showPopup(pop, box, 1)
			plus.Text = pop.Visible and "-" or "+"
		end)
		box.MouseEnter:Connect(function() boxStroke.Color = T.Accent end)
		box.MouseLeave:Connect(function() boxStroke.Color = T.ElementBorder end)
		attachTip(box, o.Tooltip)
		build() refresh()
		function obj:Set(v)
			if multi then selected = {} for _, x in ipairs(v) do selected[x] = true end else selected = v end
			refresh()
			if o.Callback then task.spawn(o.Callback, obj.Value) end
		end
		function obj:SetOptions(lst) options = lst build() refresh() end
		register(o, obj)
		return obj
	end

	--------------------------------------------------------------- Button
	function Section:Button(o)
		o = o or {}
		local r = row(IsMobile and 26 or 20)
		local b = new("TextButton", { Size = UDim2.fromScale(1, 1), Text = o.Text or "button", FontFace = FONT, TextSize = TEXT_SIZE, AutoButtonColor = false, BorderSizePixel = 0, Parent = r })
		bind(b, "BackgroundColor3", "Element") bind(b, "TextColor3", "Text")
		shine(b, 200)
		local st = stroke(b, "ElementBorder")
		local armed = false
		b.MouseEnter:Connect(function() st.Color = T.Accent end)
		b.MouseLeave:Connect(function() st.Color = T.ElementBorder end)
		b.MouseButton1Click:Connect(function()
			if o.Confirm and not armed then
				armed = true b.Text = "are you sure?" b.TextColor3 = T.Accent
				task.delay(2, function() if armed then armed = false b.Text = o.Text or "button" b.TextColor3 = T.Text end end)
				return
			end
			armed = false b.Text = o.Text or "button" b.TextColor3 = T.Text
			tween(b, 0.05, { BackgroundColor3 = T.Accent })
			task.delay(0.08, function() tween(b, 0.2, { BackgroundColor3 = T.Element }) end)
			if o.Callback then task.spawn(o.Callback) end
		end)
		attachTip(b, o.Tooltip)
		return { Instance = b, SetText = function(_, t) o.Text = t b.Text = t end }
	end

	--------------------------------------------------------------- Textbox
	function Section:Textbox(o)
		o = o or {}
		local r = row(IsMobile and 44 or 38)
		label({ Size = UDim2.new(1, 0, 0, 14), Text = o.Text or "textbox", Parent = r }, "Dim")
		local tb = new("TextBox", { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, IsMobile and 24 or 18), Text = o.Default or "",
			PlaceholderText = o.Placeholder or "", FontFace = FONT, TextSize = TEXT_SIZE, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
			BorderSizePixel = 0, Parent = r }, { new("UIPadding", { PaddingLeft = UDim.new(0, 5) }) })
		bind(tb, "BackgroundColor3", "Element") bind(tb, "TextColor3", "Text") bind(tb, "PlaceholderColor3", "Dim")
		local st = stroke(tb, "ElementBorder")
		tb.Focused:Connect(function() st.Color = T.Accent end)
		local obj = { Value = tb.Text }
		if o.Numeric then
			tb:GetPropertyChangedSignal("Text"):Connect(function() local c = tb.Text:gsub("[^%d%.%-]", "") if c ~= tb.Text then tb.Text = c end end)
		end
		tb.FocusLost:Connect(function(enter)
			st.Color = T.ElementBorder
			obj.Value = tb.Text
			if o.Flag then Library.Flags[o.Flag] = tb.Text end
			if o.Callback then task.spawn(o.Callback, tb.Text, enter) end
		end)
		function obj:Set(v) tb.Text = v obj.Value = v if o.Flag then Library.Flags[o.Flag] = v end end
		register(o, obj)
		if o.Flag then Library.Flags[o.Flag] = tb.Text end
		return obj
	end

	--------------------------------------------------------------- Keybind
	function Section:Keybind(o)
		o = o or {}
		local r = row(ROW)
		label({ Size = UDim2.new(1, -60, 1, 0), Text = o.Text or "keybind", Parent = r }, "Dim")
		local holder = swatchHolder(r)
		return keyWidget(holder, o, function(kind) if o.Callback and kind ~= "up" then task.spawn(o.Callback, o.Default) end end)
	end

	--------------------------------------------------------------- ColorPicker
	function Section:ColorPicker(o)
		o = o or {}
		local r = row(ROW)
		label({ Size = UDim2.new(1, -40, 1, 0), Text = o.Text or "color", Parent = r }, "Dim")
		return addColorTo(swatchHolder(r), o)
	end

	--------------------------------------------------------------- Progress
	function Section:Progress(o)
		o = o or {}
		local max = o.Max or 100
		local r = row(IsMobile and 32 or 26)
		label({ Size = UDim2.new(1, -50, 0, 14), Text = o.Text or "progress", Parent = r }, "Dim")
		local pct = label({ Size = UDim2.new(1, 0, 0, 14), TextXAlignment = Enum.TextXAlignment.Right, Text = "", Parent = r })
		local track = new("Frame", { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 4), BorderSizePixel = 0, Parent = r })
		bind(track, "BackgroundColor3", "Off") stroke(track, BLACK)
		local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, Parent = track })
		bind(fill, "BackgroundColor3", "Accent")
		new("UIGradient", { Transparency = NumberSequence.new(0.4, 0), Parent = fill })
		local obj = {}
		function obj:Set(v)
			v = math.clamp(v, 0, max) obj.Value = v
			tween(fill, 0.25, { Size = UDim2.fromScale(v / max, 1) })
			pct.Text = o.Suffix and (tostring(v) .. o.Suffix) or (math.floor(v / max * 100 + 0.5) .. "%")
		end
		obj:Set(o.Default or 0)
		return obj
	end

	--------------------------------------------------------------- Paragraph
	function Section:Paragraph(o)
		o = o or {}
		n += 1
		local box = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, LayoutOrder = n, Parent = list }, {
			new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
			new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 6) }),
		})
		bind(box, "BackgroundColor3", "Element") stroke(box, "ElementBorder")
		local bar = new("Frame", { Position = UDim2.fromOffset(-8, -5), Size = UDim2.new(0, 2, 1, 11), BorderSizePixel = 0, Parent = box })
		bind(bar, "BackgroundColor3", "Accent")
		local t = label({ Size = UDim2.new(1, 0, 0, 14), Text = o.Title or "", FontFace = FONT_BOLD, LayoutOrder = 1, Parent = box }, "Text")
		local c = label({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, Text = o.Content or "", TextSize = 12, LayoutOrder = 2, Parent = box }, "Dim")
		return { Set = function(_, tt, cc) if tt then t.Text = tt end if cc then c.Text = cc end end }
	end

	--------------------------------------------------------------- Label
	function Section:Label(text)
		local r = row(ROW)
		local l = label({ Size = UDim2.new(1, 0, 1, 0), Text = text, TextWrapped = true, Parent = r }, "Dim")
		local holder = swatchHolder(r)
		local obj = {}
		function obj:Set(t) l.Text = t end
		function obj:AddColor(o) return addColorTo(holder, o) end
		return obj
	end

	--------------------------------------------------------------- Divider
	function Section:Divider(text)
		local r = row(text and 14 or 7)
		local line = new("Frame", { Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, Parent = r })
		bind(line, "BackgroundColor3", "Border")
		if text then
			local l = label({ AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(0, 14), AutomaticSize = Enum.AutomaticSize.X,
				Text = " " .. text .. " ", TextSize = 11, BackgroundTransparency = 0, TextXAlignment = Enum.TextXAlignment.Center, Parent = r }, "Dim")
			bind(l, "BackgroundColor3", "Panel")
		end
	end

	--------------------------------------------------------------- ESPPreview
	-- S:ESPPreview({ ESP = espObject or Settings = table, Name = "player", Height = 240, Crosshair = chObject })
	-- 3D preview: your own avatar (or a block dummy) spinning inside a ViewportFrame, with the live esp drawn on top
	function Section:ESPPreview(o)
		o = o or {}
		local H = o.Height or 240
		local r = row(H)
		local box = new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ClipsDescendants = true, Parent = r })
		bind(box, "BackgroundColor3", "Outer") stroke(box, "ElementBorder")
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(150, 150, 150)), Parent = box })
		local grid = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = CHECKER, ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(16, 16), ImageTransparency = 0.96, Parent = box })
		_ = grid

		local vpf = new("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = rgb(170, 170, 180),
			LightColor = rgb(255, 255, 255), LightDirection = Vector3.new(-1, -1, -1), ZIndex = 2, Parent = box })
		local world = Instance.new("WorldModel") world.Parent = vpf
		local cam = Instance.new("Camera") cam.FieldOfView = 40 cam.Parent = vpf
		vpf.CurrentCamera = cam

		-- model: clone of local character, otherwise a block dummy
		local model
		pcall(function()
			local c = Players.LocalPlayer.Character
			if c then
				local old = c.Archivable c.Archivable = true
				model = c:Clone() c.Archivable = old
				for _, d in ipairs(model:GetDescendants()) do
					if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Sound") or d:IsA("ForceField") then d:Destroy()
					elseif d:IsA("BasePart") then d.Anchored = true d.CanCollide = false end
				end
			end
		end)
		if not model then
			model = Instance.new("Model")
			local function p(name, size, pos, col)
				local b = Instance.new("Part") b.Name = name b.Size = size b.Anchored = true b.Color = col or rgb(200, 200, 205)
				b.CFrame = CFrame.new(pos) b.Material = Enum.Material.SmoothPlastic b.Parent = model return b
			end
			p("Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 4.6, 0))
			local root = p("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), rgb(60, 60, 70)) model.PrimaryPart = root
			p("Left Arm", Vector3.new(1, 2, 1), Vector3.new(-1.5, 3, 0)) p("Right Arm", Vector3.new(1, 2, 1), Vector3.new(1.5, 3, 0))
			p("Left Leg", Vector3.new(1, 2, 1), Vector3.new(-0.5, 1, 0), rgb(70, 70, 80)) p("Right Leg", Vector3.new(1, 2, 1), Vector3.new(0.5, 1, 0), rgb(70, 70, 80))
		end
		model.Parent = world
		local cf, size = model:GetBoundingBox()
		local base = CFrame.new(cf.Position)
		local pivot0 = model:GetPivot()
		local offset = base:ToObjectSpace(pivot0)
		local half = size / 2
		local dist = (math.max(size.Y, size.X) / 2) / math.tan(math.rad(cam.FieldOfView / 2)) * 1.55
		cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0, 0.4, dist), cf.Position)

		label({ Position = UDim2.fromOffset(6, 3), Size = UDim2.new(1, -12, 0, 14), Text = "preview", TextSize = 11, ZIndex = 20, Parent = box }, "Dim")
		local hint = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 3), Size = UDim2.fromOffset(120, 14), Text = "drag to rotate",
			TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 20, Parent = box }, "Dim")
		_ = hint

		local overlay2 = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5, Parent = box })
		local vis = buildESP(overlay2, 8)
		local chVis = o.Crosshair and buildCrosshair(overlay2, 30)

		-- drag to rotate
		local yaw, dragging, lastX, autoSpin = 0, false, 0, true
		box.InputBegan:Connect(function(i) if isPress(i) then dragging = true autoSpin = false lastX = i.Position.X end end)
		UIS.InputChanged:Connect(function(i)
			if dragging and isMove(i) then yaw = yaw + (i.Position.X - lastX) * 0.6 lastX = i.Position.X end
		end)
		UIS.InputEnded:Connect(function(i) if isPress(i) and dragging then dragging = false task.delay(2, function() if not dragging then autoSpin = true end end) end end)

		-- project a world point into the viewport frame (ViewportFrame cameras ignore screen size)
		local function project(p, w, h)
			local lp = cam.CFrame:PointToObjectSpace(p)
			if lp.Z >= 0 then return nil end
			local ty = math.tan(math.rad(cam.FieldOfView / 2))
			local nx = (lp.X / -lp.Z) / (ty * (w / h))
			local ny = (lp.Y / -lp.Z) / ty
			return (nx + 1) / 2 * w, (1 - ny) / 2 * h
		end

		local alive = true
		local last = os.clock()
		local conn = RunService.RenderStepped:Connect(function()
			if not box.Parent or not box.Visible then return end
			local now = os.clock()
			local dt = now - last last = now
			if autoSpin then yaw = yaw + dt * 35 end
			model:PivotTo(base * CFrame.Angles(0, math.rad(yaw), 0) * offset)

			local s = (o.ESP and o.ESP.Settings) or o.Settings or Library.ESPDefaults
			local hp = 0.55 + math.sin(now * 0.7) * 0.4
			local bw, bh = box.AbsoluteSize.X, box.AbsoluteSize.Y
			if bw < 2 or bh < 2 then return end
			-- 2d bounds from the 8 corners of the rotated bounding box
			local ccf = model:GetBoundingBox()
			local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
			for _, sx in ipairs({ -1, 1 }) do for _, sy in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
				local x, y = project(ccf * Vector3.new(half.X * sx, half.Y * sy, half.Z * sz), bw, bh)
				if x then minX, maxX, minY, maxY = math.min(minX, x), math.max(maxX, x), math.min(minY, y), math.max(maxY, y) end
			end end end
			if minX < math.huge then
				vis:Render(s, minX, minY, maxX - minX, maxY - minY, o.Name or Players.LocalPlayer.DisplayName, 42, hp, now,
					{ Tool = "knife", From = Vector2.new(bw / 2, bh) })
			end
			if chVis then
				local cs = {} for k, v in pairs(o.Crosshair.Settings) do cs[k] = v end
				cs.Enabled = o.Crosshair.Settings.Enabled
				chVis:Render(cs, bw - 26, bh - 26, now)
			end
		end)
		box.Destroying:Connect(function() if alive then alive = false conn:Disconnect() end end)
		return vis
	end

	return Section
end

------------------------------------------------------------------------
-- Built-in Settings + Theme tabs
------------------------------------------------------------------------
function Library._BuildSettings(Window, cfg)
	-- THEME
	local Theme = Window:Tab("theme", { Order = 900 })
	local P = Theme:Section("presets", "Left")
	local themeDrop = P:Dropdown({ Text = "theme", Options = Library.ThemeOrder, Default = Library.ThemeName, Callback = function(v)
		Library:SetTheme(v)
		Library:Notify({ Title = "theme", Content = "switched to " .. v, Duration = 2 })
	end })
	P:Divider("quick")
	for _, name in ipairs({ "ezem", "midnight", "ocean", "sakura" }) do
		P:Button({ Text = name, Callback = function() Library:SetTheme(name) themeDrop:Set(name) end })
	end
	P:Paragraph({ Title = "tip", Content = "every color in the theme is live. tweak them on the right, then save a config to keep it." })

	local C = Theme:Section("colors", "Right")
	local pickers = {}
	local labels = { Accent = "accent", Outer = "outline", Border = "border", Bg = "background", Panel = "panel", Element = "element", ElementBorder = "element border", Text = "text", Dim = "dim text", Off = "off state" }
	for _, k in ipairs(Library.ThemeKeys) do
		pickers[k] = C:ColorPicker({ Text = labels[k], Default = T[k], Callback = function(c)
			if T[k] ~= c then T[k] = c applyTheme() end
		end })
	end
	onTheme(function() for k, p in pairs(pickers) do if p.Value ~= T[k] then p:Set(T[k], 0) end end end)

	local F = Theme:Section("interface", "Left")
	F:Slider({ Text = "ui scale", Min = 60, Max = 140, Default = 100, Suffix = "%", Callback = function(v) Window:SetScale(v / 100) end })
	F:Toggle({ Text = "watermark", Default = cfg.Watermark == true, Callback = function(v) Window:Watermark(v) end })

	-- SETTINGS
	local Settings = Window:Tab("settings", { Order = 901 })
	local M = Settings:Section("menu", "Left")
	M:Keybind({ Text = "menu key", Default = Window.ToggleKey, Changed = function(k) if k then Window.ToggleKey = k end end })
	M:Toggle({ Text = "notifications", Default = true, Callback = function(v) Library.NotifyMuted = not v end })
	M:Button({ Text = "test notification", Callback = function()
		Library:Notify({ Title = "ezem", Content = "this is what a notification looks like.", Type = "info" })
	end })
	M:Divider()
	M:Button({ Text = "unload", Confirm = true, Callback = function() Window:Destroy() end })

	local Cf = Settings:Section("configs", "Right")
	local cname = Cf:Textbox({ Text = "config name", Placeholder = "default" })
	local list = Cf:Dropdown({ Text = "configs", Options = Library:ListConfigs() })
	local function nm() return (cname.Value ~= "" and cname.Value) or list.Value or "default" end
	Cf:Button({ Text = "save", Callback = function()
		local ok, err = Library:SaveConfig(nm())
		Library:Notify({ Title = "config", Content = ok and ("saved " .. nm()) or ("save failed: " .. tostring(err)), Type = ok and "success" or "error" })
		list:SetOptions(Library:ListConfigs())
	end })
	Cf:Button({ Text = "load", Callback = function()
		local ok, err = Library:LoadConfig(nm())
		Library:Notify({ Title = "config", Content = ok and ("loaded " .. nm()) or ("load failed: " .. tostring(err)), Type = ok and "success" or "error" })
	end })
	Cf:Button({ Text = "delete", Confirm = true, Callback = function()
		Library:DeleteConfig(nm()) list:SetOptions(Library:ListConfigs())
	end })
	Cf:Button({ Text = "refresh list", Callback = function() list:SetOptions(Library:ListConfigs()) end })

	local I = Settings:Section("info", "Left")
	I:Paragraph({ Title = "ezem v" .. Library.Version, Content = "right-click any keybind to switch between toggle / hold / always." })
	local fps = I:Label("fps: -")
	local ping = I:Label("ping: -")
	task.spawn(function()
		while Window.Gui.Parent do
			local f = math.floor(1 / RunService.RenderStepped:Wait())
			fps:Set("fps: " .. f)
			pcall(function() ping:Set("ping: " .. math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) .. " ms") end)
			task.wait(1)
		end
	end)
end

-- mute support
local rawNotify = Library.Notify
function Library:Notify(o) if self.NotifyMuted then return end return rawNotify(self, o) end

return Library
