--[[ Tesseract UI library | Roblox | target: Potassium
     local Lib = loadstring(game:HttpGet("<raw url>"))()
     local Win = Lib:CreateWindow({Name = "Tesseract", Sub = "hub"})
     Win:AddCategory("main"); local tab = Win:AddTab("main", "combat")
     local sec = tab:AddSection("general", "left"); sec:Toggle("enabled", {Callback = print})
     Read values from Lib.Flags or use Callback = function(value) end on any element. ]]
local cloneref = cloneref or function(x) return x end
local function svc(n) return cloneref(game:GetService(n)) end
local UIS, RunService, TweenService, HttpService, CoreGui =
	svc("UserInputService"), svc("RunService"), svc("TweenService"), svc("HttpService"), svc("CoreGui")
local genv = (getgenv and getgenv()) or _G
if genv.TesseractLib and genv.TesseractLib.Unload then pcall(genv.TesseractLib.Unload) end

local Lib = {Flags = {}, Setters = {}, NoSave = {}, Registry = {}, Tabs = {}, Conns = {}, Gears = {}, Headers = {}, Used = {},
	Scale = 1, MenuKey = Enum.KeyCode.RightShift, OpenPopup = false, Drag = false, Listening = false, Icons = {}, Current = false,
	Gui = false, Unload = false, Version = "1.0.0"}
genv.TesseractLib = Lib

---------------------------------------------------------------- theme
local Theme = {
	Accent = Color3.fromRGB(108, 170, 186), Background = Color3.fromRGB(12, 12, 14), Panel = Color3.fromRGB(17, 17, 19),
	Border = Color3.fromRGB(38, 42, 46), Text = Color3.fromRGB(222, 222, 222), Dim = Color3.fromRGB(110, 114, 120),
	Cube = Color3.fromRGB(108, 170, 186), CubeFollow = true, CubeOn = true, CubeSpeed = 1, CubeSize = 9, CubeThick = 1.5,
	Font = Enum.Font.Gotham, TextSize = 12, Spacing = 6, Radius = 4, Tween = 0.12, Rainbow = false, RainbowSpeed = 1,
	Watermark = true, WMFps = true,
}
Lib.Theme = Theme
local themed, texts, corners, lists, scales = {}, {}, {}, {}, {}

local function bind(inst, prop, key)
	local e = {inst, prop, key}
	themed[#themed + 1] = e
	inst[prop] = Theme[key]
	return inst, e
end
local function applyTheme()
	if Theme.CubeFollow then Theme.Cube = Theme.Accent end
	for i = #themed, 1, -1 do
		local t = themed[i]
		if t[1].Parent then t[1][t[2]] = Theme[t[3]] else table.remove(themed, i) end
	end
end
local function applyLayout()
	for _, c in ipairs(corners) do c[1].CornerRadius = UDim.new(0, math.max(0, Theme.Radius + c[2])) end
	for _, l in ipairs(lists) do l.Padding = UDim.new(0, Theme.Spacing) end
end
local function applyFont()
	for _, t in ipairs(texts) do t.Font = Theme.Font; t.TextSize = t:GetAttribute("b") + Theme.TextSize - 12 end
end

---------------------------------------------------------------- helpers
local V2 = Vector2.new
local function new(c, p, par)
	local o = Instance.new(c)
	for k, v in pairs(p or {}) do o[k] = v end
	if par then o.Parent = par end
	return o
end
local function frame(par, p)
	p = p or {}
	if p.BorderSizePixel == nil then p.BorderSizePixel = 0 end
	return new("Frame", p, par)
end
local function bframe(par, key, p)
	local f = frame(par, p)
	bind(f, "BackgroundColor3", key)
	return f
end
local function corner(inst, delta)
	local uc = new("UICorner", {CornerRadius = UDim.new(0, math.max(0, Theme.Radius + (delta or 0)))}, inst)
	corners[#corners + 1] = {uc, delta or 0}
	return uc
end
local function stroke(inst, key, th)
	local s = new("UIStroke", {Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, inst)
	bind(s, "Color", key)
	return s
end
local function regText(inst)
	inst:SetAttribute("b", inst.TextSize)
	texts[#texts + 1] = inst
end
local function text(par, str, key, p)
	local l = new("TextLabel", {BackgroundTransparency = 1, Text = str, TextSize = 12, Font = Theme.Font,
		TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0})
	for k, v in pairs(p or {}) do l[k] = v end
	l.Parent = par
	local _, e = bind(l, "TextColor3", key or "Text")
	regText(l)
	return l, e
end
local function listLayout(par)
	local l = new("UIListLayout", {Padding = UDim.new(0, Theme.Spacing), SortOrder = Enum.SortOrder.LayoutOrder}, par)
	lists[#lists + 1] = l
	return l
end
local function inside(gui, m)
	local p, s = gui.AbsolutePosition, gui.AbsoluteSize
	return m.X >= p.X and m.X <= p.X + s.X and m.Y >= p.Y and m.Y <= p.Y + s.Y
end
local function conn(c) Lib.Conns[#Lib.Conns + 1] = c end
local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
local function tween(o, props, t) TweenService:Create(o, TweenInfo.new(t or Theme.Tween, Enum.EasingStyle.Quad), props):Play() end

---------------------------------------------------------------- popups (gear menus, dropdown lists, color pickers)
function Lib:_Popup(fixed)
	local f = new("Frame", {Visible = false, ZIndex = 60, AnchorPoint = V2(1, 0), BorderSizePixel = 0,
		Size = fixed or UDim2.fromOffset(150, 0), AutomaticSize = fixed and Enum.AutomaticSize.None or Enum.AutomaticSize.Y}, Lib.Gui)
	bind(f, "BackgroundColor3", "Panel"); corner(f, 0); stroke(f, "Border")
	scales[#scales + 1] = new("UIScale", {Scale = Lib.Scale}, f)
	if not fixed then
		listLayout(f)
		new("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, f)
	end
	local p = {Frame = f, Body = f, Anchor = false, OnOpen = false}
	function p:Open(anchor, align)
		if Lib.OpenPopup and Lib.OpenPopup ~= p then Lib.OpenPopup:Close() end
		local ap, as = anchor.AbsolutePosition, anchor.AbsoluteSize
		f.AnchorPoint = align == "left" and V2(0, 0) or V2(1, 0)
		f.Position = UDim2.fromOffset(align == "left" and ap.X or ap.X + as.X, ap.Y + as.Y + 2)
		p.Anchor = anchor; f.Visible = true; Lib.OpenPopup = p
		if p.OnOpen then p.OnOpen() end
	end
	function p:Close() f.Visible = false; if Lib.OpenPopup == p then Lib.OpenPopup = false end end
	function p:Toggle(anchor, align) if f.Visible then p:Close() else p:Open(anchor, align) end end
	return p
end

---------------------------------------------------------------- icons (all drawn from frames; tune the numbers here)
local function wireIcon(btn, pieces)
	local es = {}
	for _, p in ipairs(pieces) do local _, e = bind(p[1], p[2], "Dim"); es[#es + 1] = e end
	local active = false
	local function paint(k) for _, e in ipairs(es) do e[3] = k; e[1][e[2]] = Theme[k] end end
	btn.MouseEnter:Connect(function() paint("Text") end)
	btn.MouseLeave:Connect(function() paint(active and "Text" or "Dim") end)
	return {Set = function(on) active = on; paint(on and "Text" or "Dim") end}
end
local function gearBuild(p, s)
	local pcs = {}
	local mid = UDim2.fromScale(.5, .5)
	local thick = math.max(1.5, s * .12)
	local inner = s * .42
	local ring = frame(p, {AnchorPoint = V2(.5, .5), Position = mid, Size = UDim2.fromOffset(inner, inner), BackgroundTransparency = 1})
	new("UICorner", {CornerRadius = UDim.new(1, 0)}, ring)
	pcs[1] = {new("UIStroke", {Thickness = thick}, ring), "Color"}
	local tw, tl = math.max(2, s * .15), s * .2
	for i = 0, 7 do
		local holder = frame(p, {AnchorPoint = V2(.5, .5), Position = mid, Size = UDim2.fromOffset(s, s), BackgroundTransparency = 1, Rotation = i * 45})
		local t = frame(holder, {AnchorPoint = V2(.5, 0), Position = UDim2.fromScale(.5, 0), Size = UDim2.fromOffset(tw, tl)})
		pcs[#pcs + 1] = {t, "BackgroundColor3"}
	end
	return pcs
end
local function searchBuild(p)
	local ring = frame(p, {Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1})
	new("UICorner", {CornerRadius = UDim.new(1, 0)}, ring)
	local st = new("UIStroke", {Thickness = 1.6}, ring)
	local h = frame(p, {AnchorPoint = V2(.5, .5), Position = UDim2.fromOffset(13.2, 13.2), Size = UDim2.fromOffset(2, 5.5), Rotation = -45})
	new("UICorner", {CornerRadius = UDim.new(0, 1)}, h)
	return {{st, "Color"}, {h, "BackgroundColor3"}}
end
local function brushBuild(p)
	local holder = frame(p, {AnchorPoint = V2(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, Rotation = 45})
	local tip = frame(holder, {Position = UDim2.fromOffset(6, 0), Size = UDim2.fromOffset(6, 7)})
	new("UICorner", {CornerRadius = UDim.new(0, 3)}, tip)
	local ferrule = frame(holder, {Position = UDim2.fromOffset(5, 8), Size = UDim2.fromOffset(8, 3)})
	new("UICorner", {CornerRadius = UDim.new(0, 1)}, ferrule)
	local handle = frame(holder, {Position = UDim2.fromOffset(7.5, 11), Size = UDim2.fromOffset(3, 7)})
	new("UICorner", {CornerRadius = UDim.new(0, 1.5)}, handle)
	return {{tip, "BackgroundColor3"}, {ferrule, "BackgroundColor3"}, {handle, "BackgroundColor3"}}
end

---------------------------------------------------------------- elements
local Container = {}
Container.__index = Container
function Container.new(body, tab, secName) return setmetatable({Body = body, Tab = tab, Section = secName, n = 0, Reveal = false}, Container) end

function Container:_key(name)
	local k = self.Tab.Id .. "/" .. self.Section .. "/" .. name
	if Lib.Used[k] then Lib.Used[k] += 1; k = k .. "#" .. Lib.Used[k] else Lib.Used[k] = 1 end
	return k
end
function Container:_row(h)
	self.n += 1
	return frame(self.Body, {Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, LayoutOrder = self.n})
end
function Container:_reg(name, row)
	Lib.Registry[#Lib.Registry + 1] = {Name = name, Tab = self.Tab, Section = self.Section, Frame = row, Reveal = self.Reveal, Kind = "option"}
end
function Container:_save(key, obj, o)
	if o.NoSave then Lib.NoSave[key] = true else Lib.Setters[key] = function(v) obj:Set(v) end end
end
local function fire(o, ...) if o.Callback then task.spawn(o.Callback, ...) end end

function Container:Label(str)
	local row = self:_row(14)
	local l = text(row, str, "Dim", {Size = UDim2.fromScale(1, 1), TextWrapped = true})
	return {Set = function(_, s) l.Text = s end}
end

function Container:Toggle(name, o)
	o = o or {}
	local key = self:_key(name)
	local row = self:_row(18)
	self:_reg(name, row)
	local box = new("Frame", {Size = UDim2.fromOffset(12, 12), Position = UDim2.new(0, 0, .5, -6), BorderSizePixel = 0, Visible = not o.NoBox}, row)
	local _, be = bind(box, "BackgroundColor3", "Background")
	corner(box, -2)
	stroke(box, "Border")
	local c1 = bframe(box, "Background", {AnchorPoint = V2(.5, .5), Position = UDim2.fromOffset(3.8, 7.4), Size = UDim2.fromOffset(2, 4.5), Rotation = -45, Visible = false})
	local c2 = bframe(box, "Background", {AnchorPoint = V2(.5, .5), Position = UDim2.fromOffset(7.4, 5.6), Size = UDim2.fromOffset(2, 8), Rotation = 45, Visible = false})
	local lbl, e = text(row, name, "Dim", {Position = UDim2.fromOffset(o.NoBox and 0 or 20, 0), Size = UDim2.new(1, o.Gear and -40 or -20, 1, 0)})
	local value, obj = false, {}
	function obj:Set(v, silent)
		value = v and true or false
		c1.Visible = value; c2.Visible = value
		be[3] = value and "Accent" or "Background"
		tween(box, {BackgroundColor3 = Theme[be[3]]})
		e[3] = (value or o.NoBox) and "Text" or "Dim"
		tween(lbl, {TextColor3 = Theme[e[3]]})
		Lib.Flags[key] = value
		if not silent then fire(o, value) end
	end
	function obj:Get() return value end
	if not o.NoBox then
		local btn = new("TextButton", {BackgroundTransparency = 1, Text = "", Size = UDim2.new(1, o.Gear and -22 or 0, 1, 0)}, row)
		btn.MouseButton1Click:Connect(function() obj:Set(not value) end)
	end
	if o.Gear then
		local gb = new("TextButton", {AnchorPoint = V2(1, .5), Position = UDim2.new(1, 0, .5, 0), Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1, Text = ""}, row)
		wireIcon(gb, gearBuild(gb, 14)).Set(false)
		Lib.Gears[#Lib.Gears + 1] = gb
		local pop = Lib:_Popup()
		local c = Container.new(pop.Body, self.Tab, self.Section)
		c.Reveal = function() pop:Open(gb, "right") end
		o.Gear(c)
		gb.MouseButton1Click:Connect(function() pop:Toggle(gb, "right") end)
	end
	self:_save(key, obj, o)
	obj:Set(o.Default or false, true)
	if o.Default then fire(o, true) end
	return obj
end
function Container:Toggles(list) for _, n in ipairs(list) do self:Toggle(n) end end

function Container:Slider(name, o)
	o = o or {}
	local key = self:_key(name)
	local min, max, step = o.Min or 0, o.Max or 100, o.Step or 1
	local fmt = o.Format or function(v) return tostring(v) end
	local row = self:_row(28)
	self:_reg(name, row)
	local lbl = text(row, "", "Dim", {Size = UDim2.new(1, 0, 0, 14)})
	local bar = bframe(row, "Border", {Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 6)})
	corner(bar, 3)
	local fill = bframe(bar, "Accent", {Size = UDim2.fromScale(0, 1)})
	corner(fill, 3)
	local knob = bframe(fill, "Text", {AnchorPoint = V2(.5, .5), Position = UDim2.fromScale(1, .5), Size = UDim2.fromOffset(9, 9), ZIndex = 2})
	new("UICorner", {CornerRadius = UDim.new(1, 0)}, knob)
	local hit = new("TextButton", {BackgroundTransparency = 1, Text = "", Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 14)}, row)
	local value, obj = min, {}
	function obj:Set(v, silent)
		v = math.clamp(tonumber(v) or min, min, max)
		v = math.floor((v - min) / step + .5) * step + min
		v = tonumber(string.format("%.4f", v))
		value = v
		fill.Size = UDim2.fromScale((max > min) and (v - min) / (max - min) or 0, 1)
		lbl.Text = name .. " | " .. fmt(v)
		Lib.Flags[key] = v
		if not silent then fire(o, v) end
	end
	function obj:Get() return value end
	hit.InputBegan:Connect(function(i)
		if isPress(i) then
			Lib.Drag = function()
				local a = (UIS:GetMouseLocation().X - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X * Lib.Scale)
				obj:Set(min + (max - min) * math.clamp(a, 0, 1))
			end
			Lib.Drag()
		end
	end)
	self:_save(key, obj, o)
	obj:Set(o.Default or min, true)
	if o.Default then fire(o, value) end
	return obj
end

function Container:Dropdown(name, o)
	o = o or {}
	local multi = o.Multi
	local key = self:_key(name)
	local row = self:_row(42)
	self:_reg(name, row)
	text(row, name, "Dim", {Size = UDim2.new(1, 0, 0, 14)})
	local box = new("TextButton", {Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 22), Text = "", AutoButtonColor = false, BorderSizePixel = 0}, row)
	bind(box, "BackgroundColor3", "Background"); corner(box, -2); stroke(box, "Border")
	local val = text(box, "", "Text", {Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -30, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd})
	for i = 0, 2 do bframe(box, "Dim", {Position = UDim2.new(1, -16, .5, -5 + i * 4), Size = UDim2.fromOffset(8, 1)}) end
	local pop = Lib:_Popup()
	local options, sel, refs = o.Options or {}, nil, {}
	if multi then sel = {}; for _, d in ipairs(o.Default or {}) do sel[d] = true end else sel = o.Default or options[1] end
	local function isSel(op)
		if multi then return sel[op] == true end
		return sel == op
	end
	local function show()
		if multi then
			local t = {}
			for _, op in ipairs(options) do if sel[op] then t[#t + 1] = op end end
			val.Text = #t > 0 and table.concat(t, ", ") or "none"
			Lib.Flags[key] = t
		else
			val.Text = sel ~= nil and tostring(sel) or "none"; Lib.Flags[key] = sel
		end
		for op, r in pairs(refs) do r[3] = isSel(op) and "Text" or "Dim"; r[1].TextColor3 = Theme[r[3]] end
	end
	local obj = {}
	local function rebuild()
		for _, c in ipairs(pop.Body:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		refs = {}
		for i, op in ipairs(options) do
			local b = new("TextButton", {Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = op, TextXAlignment = Enum.TextXAlignment.Left,
				Font = Theme.Font, TextSize = 12, LayoutOrder = i}, pop.Body)
			local _, r = bind(b, "TextColor3", "Dim"); refs[op] = r; regText(b)
			b.MouseButton1Click:Connect(function()
				if multi then sel[op] = not sel[op] or nil else sel = op; pop:Close() end
				show(); fire(o, Lib.Flags[key])
			end)
		end
		show()
	end
	function obj:Set(v, silent)
		if multi then sel = {}; for _, d in ipairs(type(v) == "table" and v or {}) do sel[d] = true end else sel = v end
		show()
		if not silent then fire(o, Lib.Flags[key]) end
	end
	function obj:Get() return Lib.Flags[key] end
	function obj:SetOptions(list) options = list; rebuild() end
	rebuild()
	box.MouseButton1Click:Connect(function()
		pop.Frame.Size = UDim2.fromOffset(box.AbsoluteSize.X / Lib.Scale, 0)
		pop:Toggle(box, "left")
	end)
	self:_save(key, obj, o)
	fire(o, Lib.Flags[key])
	return obj
end

-- PlayerList: a scrollable, live-searchable list of players for picking one (single)
-- or several (Multi = true). Rows highlight when selected, same visual language as
-- Dropdown's popover rows. Callback receives a Player instance (single) or an array
-- of Player instances (Multi), always excluding LocalPlayer.
function Container:PlayerList(name, o)
	o = o or {}
	local Players = cloneref and cloneref(game:GetService("Players")) or game:GetService("Players")
	local lp = Players.LocalPlayer
	local multi = o.Multi
	local rowCount = o.Rows or 5
	local key = self:_key(name)
	local listH = 20 + rowCount * 22
	local row = self:_row(listH)
	self:_reg(name, row)
	text(row, name, "Dim", {Size = UDim2.new(1, 0, 0, 14)})
	local searchBox = new("TextBox", {Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 20), Text = "",
		PlaceholderText = "search players...", ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
		BorderSizePixel = 0, Font = Theme.Font, TextSize = 12}, row)
	bind(searchBox, "BackgroundColor3", "Background"); bind(searchBox, "TextColor3", "Text"); bind(searchBox, "PlaceholderColor3", "Dim")
	new("UIPadding", {PaddingLeft = UDim.new(0, 8)}, searchBox); corner(searchBox, -2); stroke(searchBox, "Border"); regText(searchBox)
	local scroll = new("ScrollingFrame", {Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, listH - 40),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y}, row)
	local sll = new("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, scroll)
	local sel = multi and {} or nil -- set of Player -> true (multi), or a single Player (single)
	local rowBtns = {}
	local obj = {}
	local function isSel(p)
		if multi then return sel[p] == true end
		return sel == p
	end
	local function selectedList()
		local out = {}
		if multi then
			for p in pairs(sel) do if p.Parent == Players then out[#out + 1] = p end end
		elseif sel and sel.Parent == Players then
			out[1] = sel
		end
		return out
	end
	local function flagValue()
		if multi then
			local names = {}
			for _, p in ipairs(selectedList()) do names[#names + 1] = p.Name end
			return names
		end
		local list = selectedList()
		return list[1] and list[1].Name or nil
	end
	local function paintRows()
		for p, btn in pairs(rowBtns) do
			local on = isSel(p)
			btn.BackgroundColor3 = Theme[on and "Accent" or "Background"]
			local lbl = btn:FindFirstChildOfClass("TextLabel")
			if lbl then lbl.TextColor3 = Theme[on and "Text" or "Dim"] end
		end
	end
	local function pick(p)
		if multi then
			if sel[p] then sel[p] = nil else sel[p] = true end
		else
			sel = (sel == p) and nil or p
		end
		paintRows()
		Lib.Flags[key] = flagValue()
		fire(o, multi and selectedList() or (selectedList()[1]))
	end
	local query = ""
	local function rebuild()
		for _, c in ipairs(scroll:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		table.clear(rowBtns)
		local q = query:lower()
		local shown = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp then
				if q == "" or p.DisplayName:lower():find(q, 1, true) or p.Name:lower():find(q, 1, true) then
					shown[#shown + 1] = p
				end
			end
		end
		table.sort(shown, function(a, b) return a.DisplayName:lower() < b.DisplayName:lower() end)
		if #shown == 0 then
			text(scroll, q == "" and "no other players" or "no matches", "Dim", {Size = UDim2.new(1, 0, 0, 20)})
		end
		for i, p in ipairs(shown) do
			local btn = new("TextButton", {Size = UDim2.new(1, 0, 0, 20), BorderSizePixel = 0, AutoButtonColor = false,
				Text = "", LayoutOrder = i, BackgroundColor3 = Theme.Background}, scroll)
			corner(btn, -2)
			local lbl = text(btn, p.DisplayName .. "  (@" .. p.Name .. ")", "Dim", {Position = UDim2.fromOffset(6, 0),
				Size = UDim2.new(1, -8, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd})
			btn.MouseButton1Click:Connect(function() pick(p) end)
			rowBtns[p] = btn
		end
		paintRows()
	end
	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		query = searchBox.Text
		rebuild()
	end)
	conn(Players.PlayerAdded:Connect(rebuild))
	conn(Players.PlayerRemoving:Connect(function(p)
		if multi then sel[p] = nil elseif sel == p then sel = nil end
		task.defer(rebuild)
	end))
	function obj:Get()
		if multi then return selectedList() end
		local list = selectedList()
		return list[1]
	end
	function obj:Set(v, silent)
		if multi then
			sel = {}
			for _, p in ipairs(type(v) == "table" and v or {}) do
				if typeof(p) == "Instance" and p:IsA("Player") then sel[p] = true end
			end
		else
			sel = (typeof(v) == "Instance" and v:IsA("Player")) and v or nil
		end
		paintRows()
		Lib.Flags[key] = flagValue()
		if not silent then fire(o, multi and selectedList() or selectedList()[1]) end
	end
	function obj:Clear() obj:Set(multi and {} or nil) end
	rebuild()
	self:_save(key, obj, o)
	Lib.Flags[key] = flagValue()
	return obj
end
Container.AddPlayerList = Container.PlayerList

function Container:Keybind(name, o)
	o = o or {}
	local key = self:_key(name)
	local row = self:_row(18)
	self:_reg(name, row)
	text(row, name, "Dim", {Size = UDim2.new(1, -70, 1, 0)})
	local btn = new("TextButton", {AnchorPoint = V2(1, .5), Position = UDim2.new(1, 0, .5, 0), Size = UDim2.fromOffset(66, 16), AutoButtonColor = false,
		Text = "none", TextSize = 11, Font = Theme.Font, BorderSizePixel = 0}, row)
	bind(btn, "BackgroundColor3", "Background"); bind(btn, "TextColor3", "Text"); corner(btn, -2); stroke(btn, "Border"); regText(btn)
	local value, obj = nil, {}
	local function toKey(v)
		if typeof(v) == "EnumItem" then return v end
		if type(v) == "string" and v ~= "none" then
			local ok, k = pcall(function() return Enum.KeyCode[v] end)
			if ok then return k end
		end
		return nil
	end
	function obj:Set(v, silent)
		value = toKey(v)
		btn.Text = value and value.Name or "none"
		Lib.Flags[key] = value and value.Name or "none"
		if not silent then fire(o, value) end
	end
	function obj:Get() return value end
	btn.MouseButton1Click:Connect(function()
		btn.Text = "..."
		Lib.Listening = function(kc)
			Lib.Listening = false
			if kc == Enum.KeyCode.Escape or kc == Enum.KeyCode.Backspace then obj:Set(nil)
			elseif kc ~= Enum.KeyCode.Unknown then obj:Set(kc) else obj:Set(value) end
		end
	end)
	self:_save(key, obj, o)
	obj:Set(o.Default, true)
	return obj
end

function Container:ColorPicker(name, o)
	o = o or {}
	local key = self:_key(name)
	local row = self:_row(18)
	self:_reg(name, row)
	text(row, name, "Dim", {Size = UDim2.new(1, -30, 1, 0)})
	local sw = new("TextButton", {AnchorPoint = V2(1, .5), Position = UDim2.new(1, 0, .5, 0), Size = UDim2.fromOffset(24, 11), Text = "", AutoButtonColor = false, BorderSizePixel = 0}, row)
	corner(sw, -2); stroke(sw, "Border")
	local pop = Lib:_Popup(UDim2.fromOffset(170, 138))
	local sv = new("Frame", {Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(154, 100), BorderSizePixel = 0}, pop.Frame)
	local white = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, sv)
	new("UIGradient", {Transparency = NumberSequence.new(0, 1)}, white)
	local black = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0}, sv)
	new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new(1, 0)}, black)
	local cur = new("Frame", {AnchorPoint = V2(.5, .5), Size = UDim2.fromOffset(7, 7), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3}, sv)
	new("UICorner", {CornerRadius = UDim.new(1, 0)}, cur); new("UIStroke", {Color = Color3.new(1, 1, 1), Thickness = 1.5}, cur)
	local hue = new("Frame", {Position = UDim2.fromOffset(8, 116), Size = UDim2.fromOffset(154, 12), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1)}, pop.Frame)
	local kp = {}
	for i = 0, 6 do kp[#kp + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)) end
	new("UIGradient", {Color = ColorSequence.new(kp)}, hue)
	local hcur = new("Frame", {AnchorPoint = V2(.5, .5), Position = UDim2.new(0, 0, .5, 0), Size = UDim2.fromOffset(3, 16), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 3}, hue)
	local svb = new("TextButton", {BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 4}, sv)
	local hb = new("TextButton", {BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 4}, hue)
	local h, s, v = 0, 0, 1
	local obj = {}
	local function refresh()
		local c = Color3.fromHSV(h, s, v)
		sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		sw.BackgroundColor3 = c
		cur.Position = UDim2.fromScale(s, 1 - v)
		hcur.Position = UDim2.new(h, 0, .5, 0)
		Lib.Flags[key] = c
		return c
	end
	function obj:Set(c, silent)
		if typeof(c) ~= "Color3" then return end
		h, s, v = c:ToHSV()
		local col = refresh()
		if not silent then fire(o, col) end
	end
	function obj:Get() return Color3.fromHSV(h, s, v) end
	svb.InputBegan:Connect(function(i)
		if isPress(i) then
			Lib.Drag = function()
				local m = UIS:GetMouseLocation()
				s = math.clamp((m.X - sv.AbsolutePosition.X) / math.max(1, sv.AbsoluteSize.X), 0, 1)
				v = 1 - math.clamp((m.Y - sv.AbsolutePosition.Y) / math.max(1, sv.AbsoluteSize.Y), 0, 1)
				fire(o, refresh())
			end
			Lib.Drag()
		end
	end)
	hb.InputBegan:Connect(function(i)
		if isPress(i) then
			Lib.Drag = function()
				h = math.clamp((UIS:GetMouseLocation().X - hue.AbsolutePosition.X) / math.max(1, hue.AbsoluteSize.X), 0, .999)
				fire(o, refresh())
			end
			Lib.Drag()
		end
	end)
	sw.MouseButton1Click:Connect(function() pop:Toggle(sw, "right") end)
	self:_save(key, obj, o)
	obj:Set(o.Default or Color3.new(1, 1, 1), true)
	if o.Default then fire(o, obj:Get()) end
	return obj
end

function Container:TextBox(name, o)
	o = o or {}
	local key = self:_key(name)
	local row = self:_row(42)
	self:_reg(name, row)
	text(row, name, "Dim", {Size = UDim2.new(1, 0, 0, 14)})
	local tb = new("TextBox", {Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 22), Text = o.Default or "", PlaceholderText = o.Placeholder or "",
		ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0, Font = Theme.Font, TextSize = 12}, row)
	bind(tb, "BackgroundColor3", "Background"); bind(tb, "TextColor3", "Text"); bind(tb, "PlaceholderColor3", "Dim")
	new("UIPadding", {PaddingLeft = UDim.new(0, 8)}, tb); corner(tb, -2); stroke(tb, "Border"); regText(tb)
	local obj = {}
	function obj:Set(t, silent) tb.Text = tostring(t); Lib.Flags[key] = tb.Text; if not silent then fire(o, tb.Text, false) end end
	function obj:Get() return tb.Text end
	tb.FocusLost:Connect(function(enter) Lib.Flags[key] = tb.Text; fire(o, tb.Text, enter) end)
	self:_save(key, obj, o)
	Lib.Flags[key] = tb.Text
	return obj
end

function Container:Button(name, o)
	o = o or {}
	local row = self:_row(22)
	self:_reg(name, row)
	local b = new("TextButton", {Size = UDim2.fromScale(1, 1), Text = name, AutoButtonColor = false, BorderSizePixel = 0, Font = Theme.Font, TextSize = 12}, row)
	bind(b, "BackgroundColor3", "Background"); bind(b, "TextColor3", "Text"); corner(b, -2); regText(b)
	local st = stroke(b, "Border")
	b.MouseEnter:Connect(function() tween(st, {Color = Theme.Accent}) end)
	b.MouseLeave:Connect(function() tween(st, {Color = Theme.Border}) end)
	b.MouseButton1Click:Connect(function() fire(o) end)
end

-- PascalCase aliases so both styles work
Container.AddToggle, Container.AddSlider, Container.AddDropdown, Container.AddKeybind = Container.Toggle, Container.Slider, Container.Dropdown, Container.Keybind
Container.AddColorPicker, Container.AddTextBox, Container.AddButton, Container.AddLabel = Container.ColorPicker, Container.TextBox, Container.Button, Container.Label

---------------------------------------------------------------- config save / load
local CFG_ROOT = "TesseractLib"
local function fsOk() return (writefile and readfile and isfile and isfolder and makefolder and listfiles) and true or false end
function Lib:Save(name)
	if not fsOk() or name == "" then return false end
	if not isfolder(CFG_ROOT) then makefolder(CFG_ROOT) end
	if not isfolder(CFG_ROOT .. "/configs") then makefolder(CFG_ROOT .. "/configs") end
	local out = {}
	for k, v in pairs(self.Flags) do
		if not self.NoSave[k] then
			if typeof(v) == "Color3" then out[k] = {__c = {v.R, v.G, v.B}} else out[k] = v end
		end
	end
	writefile(CFG_ROOT .. "/configs/" .. name .. ".json", HttpService:JSONEncode(out))
	return true
end
function Lib:Load(name)
	if not fsOk() then return false end
	local path = CFG_ROOT .. "/configs/" .. name .. ".json"
	if not isfile(path) then return false end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
	if not ok or type(data) ~= "table" then return false end
	for k, v in pairs(data) do
		local setter = self.Setters[k]
		if setter then
			if type(v) == "table" and v.__c then v = Color3.new(v.__c[1], v.__c[2], v.__c[3]) end
			pcall(setter, v)
		end
	end
	return true
end
function Lib:ListConfigs()
	local out = {}
	if fsOk() and isfolder(CFG_ROOT .. "/configs") then
		for _, p in ipairs(listfiles(CFG_ROOT .. "/configs")) do
			local n = tostring(p):match("([^/\\]+)%.json$")
			if n then out[#out + 1] = n end
		end
	end
	table.sort(out)
	return out
end

local Presets = {
	tesseract = {Accent = Color3.fromRGB(108, 170, 186), Background = Color3.fromRGB(12, 12, 14), Panel = Color3.fromRGB(17, 17, 19), Border = Color3.fromRGB(38, 42, 46), Text = Color3.fromRGB(222, 222, 222), Dim = Color3.fromRGB(110, 114, 120)},
	midnight = {Accent = Color3.fromRGB(96, 130, 230), Background = Color3.fromRGB(9, 10, 18), Panel = Color3.fromRGB(13, 15, 26), Border = Color3.fromRGB(34, 38, 60), Text = Color3.fromRGB(220, 224, 240), Dim = Color3.fromRGB(105, 112, 145)},
	crimson = {Accent = Color3.fromRGB(215, 70, 80), Background = Color3.fromRGB(14, 10, 11), Panel = Color3.fromRGB(20, 14, 15), Border = Color3.fromRGB(52, 34, 36), Text = Color3.fromRGB(230, 220, 220), Dim = Color3.fromRGB(130, 105, 108)},
	violet = {Accent = Color3.fromRGB(160, 110, 235), Background = Color3.fromRGB(12, 10, 17), Panel = Color3.fromRGB(17, 14, 24), Border = Color3.fromRGB(44, 36, 62), Text = Color3.fromRGB(228, 222, 240), Dim = Color3.fromRGB(120, 108, 145)},
	emerald = {Accent = Color3.fromRGB(80, 200, 140), Background = Color3.fromRGB(9, 13, 11), Panel = Color3.fromRGB(13, 18, 15), Border = Color3.fromRGB(34, 50, 42), Text = Color3.fromRGB(220, 235, 227), Dim = Color3.fromRGB(100, 130, 114)},
	rose = {Accent = Color3.fromRGB(235, 130, 175), Background = Color3.fromRGB(15, 11, 13), Panel = Color3.fromRGB(21, 15, 18), Border = Color3.fromRGB(56, 38, 46), Text = Color3.fromRGB(238, 224, 230), Dim = Color3.fromRGB(140, 110, 122)},
	mono = {Accent = Color3.fromRGB(200, 200, 200), Background = Color3.fromRGB(10, 10, 10), Panel = Color3.fromRGB(15, 15, 15), Border = Color3.fromRGB(42, 42, 42), Text = Color3.fromRGB(235, 235, 235), Dim = Color3.fromRGB(120, 120, 120)},
}
Lib.Presets = Presets

---------------------------------------------------------------- window
function Lib:CreateWindow(opts)
	opts = opts or {}
	local W, H = (opts.Size and opts.Size.X) or 580, (opts.Size and opts.Size.Y) or 430
	if opts.MenuKey then Lib.MenuKey = opts.MenuKey end
	local Window = {}

	local Gui = new("ScreenGui", {Name = HttpService:GenerateGUID(false), ResetOnSpawn = false, IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999})
	if syn and syn.protect_gui then pcall(syn.protect_gui, Gui) end
	local okH, hui = pcall(function() return gethui and gethui() end)
	Gui.Parent = (okH and hui) or CoreGui
	Lib.Gui = Gui

	local Main = new("Frame", {Name = "Main", AnchorPoint = V2(.5, .5), Position = UDim2.fromScale(.5, .5),
		Size = UDim2.fromOffset(W, H), BorderSizePixel = 0, BackgroundTransparency = .03}, Gui)
	bind(Main, "BackgroundColor3", "Background")
	corner(Main, 2)
	local MainStroke = stroke(Main, "Border")
	scales[#scales + 1] = new("UIScale", {}, Main)
	new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 205))}, Main)
	bframe(Main, "Accent", {Size = UDim2.new(1, -8, 0, 1), Position = UDim2.fromOffset(4, 0), BackgroundTransparency = .35, ZIndex = 2})

	-- dragging
	local function startDrag()
		local s = UIS:GetMouseLocation()
		local sp = Main.Position
		Lib.Drag = function()
			local m = UIS:GetMouseLocation()
			Main.Position = UDim2.new(sp.X.Scale, sp.X.Offset + (m.X - s.X), sp.Y.Scale, sp.Y.Offset + (m.Y - s.Y))
		end
	end
	for _, r in ipairs({{UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 16)}, {UDim2.fromOffset(0, 0), UDim2.fromOffset(132, 66)}}) do
		local b = new("TextButton", {BackgroundTransparency = 1, Text = "", Position = r[1], Size = r[2], AutoButtonColor = false}, Main)
		b.InputBegan:Connect(function(i) if isPress(i) then startDrag() end end)
	end

	-- logo: rotating tesseract (4D hypercube projected to 2D)
	local CubeBox = frame(Main, {Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1})
	local TV, TE, edges, nodes = {}, {}, {}, {}
	for n = 0, 15 do
		TV[#TV + 1] = {n % 2 == 0 and -1 or 1, math.floor(n / 2) % 2 == 0 and -1 or 1, math.floor(n / 4) % 2 == 0 and -1 or 1, math.floor(n / 8) % 2 == 0 and -1 or 1}
	end
	for i = 1, 16 do
		for j = i + 1, 16 do
			local diff, axis = 0, 0
			for k = 1, 4 do
				if TV[i][k] ~= TV[j][k] then diff += 1; axis = k end
			end
			if diff == 1 then TE[#TE + 1] = {i, j, axis == 4} end
		end
	end
	for i = 1, #TE do
		local f = frame(CubeBox, {AnchorPoint = V2(.5, .5), Size = UDim2.fromOffset(10, 1.5)})
		bind(f, "BackgroundColor3", TE[i][3] and "Text" or "Cube")
		edges[i] = f
	end
	for i = 1, 16 do
		local d = frame(CubeBox, {AnchorPoint = V2(.5, .5), Size = UDim2.fromOffset(3, 3), ZIndex = 2})
		new("UICorner", {CornerRadius = UDim.new(1, 0)}, d)
		bind(d, "BackgroundColor3", "Text")
		nodes[i] = d
	end
	local function rot4(q, i, j, a)
		local c, sn = math.cos(a), math.sin(a)
		local qi, qj = q[i], q[j]
		q[i] = qi * c - qj * sn
		q[j] = qi * sn + qj * c
	end
	text(Main, opts.Name or "Tesseract", "Text", {Position = UDim2.fromOffset(58, 13), Size = UDim2.fromOffset(72, 18), TextSize = 14})
	text(Main, opts.Sub or "hub", "Accent", {Position = UDim2.fromOffset(58, 30), Size = UDim2.fromOffset(72, 18), TextSize = 14})

	-- sidebar
	local Nav = new("ScrollingFrame", {BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(16, 72),
		Size = UDim2.fromOffset(112, H - 72 - 46), ScrollBarThickness = 0, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y}, Main)
	new("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, Nav)
	local navN, firstCat = 0, true
	local selectTab
	local function nextNav() navN += 1; return navN end

	-- content + search overlay
	local Content = frame(Main, {Position = UDim2.fromOffset(140, 18), Size = UDim2.new(1, -152, 1, -30), BackgroundTransparency = 1})
	local Search = bframe(Content, "Background", {Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 20})
	local SBox = new("TextBox", {Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 26), Text = "", ClearTextOnFocus = false,
		PlaceholderText = "search any option, tab or setting...", TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0,
		Font = Theme.Font, TextSize = 12, ZIndex = 21}, Search)
	bind(SBox, "BackgroundColor3", "Panel"); bind(SBox, "TextColor3", "Text"); bind(SBox, "PlaceholderColor3", "Dim")
	new("UIPadding", {PaddingLeft = UDim.new(0, 10)}, SBox); corner(SBox, -1); stroke(SBox, "Border"); regText(SBox)
	local SRes = new("ScrollingFrame", {BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 42),
		Size = UDim2.new(1, 0, 1, -42), ScrollBarThickness = 2, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 21}, Search)
	new("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}, SRes)

	---------------------------------------------- sections / pages / tabs
	local Tab = {}
	Tab.__index = Tab
	local function buildSection(parent, tab, name, order)
		local sec = bframe(parent, "Panel", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order})
		corner(sec, 0); stroke(sec, "Border")
		local title = text(sec, name, "Dim", {Position = UDim2.fromOffset(5, -7), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 14), ZIndex = 3, BackgroundTransparency = 0})
		bind(title, "BackgroundColor3", "Background")
		new("UIPadding", {PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4)}, title)
		local body = frame(sec, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1})
		listLayout(body)
		new("UIPadding", {PaddingTop = UDim.new(0, 15), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, body)
		Lib.Registry[#Lib.Registry + 1] = {Name = name, Tab = tab, Section = "", Frame = sec, Kind = "section"}
		return Container.new(body, tab, name)
	end

	local function makePage(id, display, cat)
		local page = frame(Content, {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false})
		local tab = setmetatable({Id = id, Name = display, Cat = cat, Page = page, Cols = {}, sn = 0, Nav = false}, Tab)
		for i, side in ipairs({"left", "right"}) do
			local sf = new("ScrollingFrame", {BackgroundTransparency = 1, BorderSizePixel = 0, Position = i == 1 and UDim2.new() or UDim2.new(.5, 5, 0, 0),
				Size = UDim2.new(.5, -5, 1, 0), ScrollBarThickness = 2, ScrollBarImageColor3 = Color3.fromRGB(70, 74, 80), CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y}, page)
			new("UIListLayout", {Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder}, sf)
			new("UIPadding", {PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9), PaddingRight = UDim.new(0, 5)}, sf)
			tab.Cols[side] = sf
		end
		Lib.Tabs[id] = tab
		Lib.Registry[#Lib.Registry + 1] = {Name = display, Tab = tab, Section = "", Kind = "tab"}
		return tab
	end
	function Tab:AddSection(name, side)
		self.sn += 1
		return buildSection(self.Cols[side or "left"], self, name, self.sn)
	end
	Tab.Section = Tab.AddSection

	function Window:AddCategory(name)
		if not firstCat then frame(Nav, {Size = UDim2.new(1, 0, 0, 12), BackgroundTransparency = 1, LayoutOrder = nextNav()}) end
		firstCat = false
		local h = frame(Nav, {Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, LayoutOrder = nextNav()})
		text(h, name, "Text", {Size = UDim2.new(1, 0, 0, 16), TextSize = 13})
		bframe(h, "Accent", {Position = UDim2.fromOffset(0, 19), Size = UDim2.new(1, -8, 0, 1), BackgroundTransparency = .45})
		Lib.Headers[#Lib.Headers + 1] = h
	end
	function Window:AddTab(cat, name)
		local id = cat .. "." .. name
		local tab = makePage(id, name, cat)
		local b = new("TextButton", {Size = UDim2.new(1, 0, 0, 19), BackgroundTransparency = 1, Text = "", LayoutOrder = nextNav()}, Nav)
		local bar = bframe(b, "Accent", {Position = UDim2.new(0, 0, .5, -6), Size = UDim2.fromOffset(2, 12), Visible = false})
		local lbl, e = text(b, name, "Dim", {Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -8, 1, 0)})
		tab.Nav = {Set = function(on) bar.Visible = on; e[3] = on and "Text" or "Dim"; lbl.TextColor3 = Theme[e[3]] end}
		b.MouseButton1Click:Connect(function() selectTab(id) end)
		if not Lib.Current then selectTab(id) end
		return tab
	end

	---------------------------------------------- bottom icons
	local Icons = Lib.Icons
	local function iconButton(x, build, onClick)
		local btn = new("TextButton", {Position = UDim2.new(0, x, 1, -34), Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, Text = ""}, Main)
		local ic = wireIcon(btn, build(btn))
		btn.MouseButton1Click:Connect(onClick)
		return ic
	end

	---------------------------------------------- customizer popover (opens above the bottom icons)
	local CU_W, CU_H = 262, 330
	local CU = bframe(Main, "Background", {Name = "Customizer", Position = UDim2.fromOffset(12, H - 44 - CU_H), Size = UDim2.fromOffset(CU_W, CU_H),
		Visible = false, ZIndex = 40, BackgroundTransparency = 0})
	corner(CU, 2); stroke(CU, "Accent")
	local cuHead = frame(CU, {Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, ZIndex = 41})
	text(cuHead, "customization", "Text", {Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -40, 1, 0), ZIndex = 42})
	local cuX = new("TextButton", {AnchorPoint = V2(1, .5), Position = UDim2.new(1, -6, .5, 0), Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, Text = "x",
		Font = Theme.Font, TextSize = 13, ZIndex = 42}, cuHead)
	bind(cuX, "TextColor3", "Dim"); regText(cuX)
	bframe(CU, "Border", {Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 1), ZIndex = 41})
	local cuScroll = new("ScrollingFrame", {BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 1, -32),
		ScrollBarThickness = 2, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 41}, CU)
	new("UIListLayout", {Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder}, cuScroll)
	new("UIPadding", {PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9), PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 11)}, cuScroll)
	local function setCustomizer(on)
		CU.Visible = on
		Icons.customization.Set(on)
		if not on and Lib.OpenPopup then Lib.OpenPopup:Close() end
	end
	cuX.MouseButton1Click:Connect(function() setCustomizer(false) end)
	local cuTab = {Id = "customization", Name = "customization", Page = false}
	local cuN = 0
	local function cuSection(name)
		cuN += 1
		local c = buildSection(cuScroll, cuTab, name, cuN)
		c.Reveal = function() setCustomizer(true) end
		return c
	end

	---------------------------------------------- navigation / search
	function Window:Select(id)
		if not Lib.Tabs[id] then return end
		for tid, t in pairs(Lib.Tabs) do
			t.Page.Visible = tid == id
			if t.Nav then t.Nav.Set(tid == id) end
		end
		Icons.settings.Set(id == "settings")
		Search.Visible = false; Icons.search.Set(false)
		if Lib.OpenPopup then Lib.OpenPopup:Close() end
		Lib.Current = id
	end
	selectTab = function(id) Window:Select(id) end
	function Window:SetVisible(on)
		Main.Visible = on
		if not on and Lib.OpenPopup then Lib.OpenPopup:Close() end
	end
	function Window:SetScale(v)
		Lib.Scale = v
		for _, s in ipairs(scales) do s.Scale = v end
	end

	local function flash(f)
		local o = bframe(f, "Accent", {Size = UDim2.new(1, 6, 1, 2), Position = UDim2.fromOffset(-3, -1), BackgroundTransparency = .65, ZIndex = 5})
		corner(o, -2)
		tween(o, {BackgroundTransparency = 1}, 1.1)
		task.delay(1.2, function() o:Destroy() end)
	end
	local function pathOf(e)
		if e.Kind == "tab" then return "page" end
		if e.Kind == "section" then return e.Tab.Name end
		return e.Tab.Name .. " › " .. e.Section
	end
	local function goto_(e)
		if e.Tab.Page then selectTab(e.Tab.Id) else Search.Visible = false; Icons.search.Set(false) end
		task.delay(.06, function()
			if e.Reveal then e.Reveal()
			elseif e.Frame then
				local sf = e.Frame:FindFirstAncestorOfClass("ScrollingFrame")
				if sf then
					local dy = (e.Frame.AbsolutePosition.Y - sf.AbsolutePosition.Y) / Lib.Scale
					sf.CanvasPosition = V2(0, math.max(0, sf.CanvasPosition.Y + dy - 24))
				end
				flash(e.Frame)
			end
		end)
	end
	local function refreshSearch()
		for _, c in ipairs(SRes:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		local q = SBox.Text:lower()
		local list = {}
		for _, e in ipairs(Lib.Registry) do
			local nl = e.Name:lower()
			local hay = nl .. " " .. e.Tab.Name:lower() .. " " .. e.Section:lower()
			if q == "" or hay:find(q, 1, true) then
				e._rank = (q ~= "" and nl:find(q, 1, true) == 1) and 0 or ((q ~= "" and nl:find(q, 1, true)) and 1 or 2)
				list[#list + 1] = e
			end
		end
		table.sort(list, function(a, b)
			if a._rank ~= b._rank then return a._rank < b._rank end
			if a.Name ~= b.Name then return a.Name < b.Name end
			return pathOf(a) < pathOf(b)
		end)
		for i = 1, math.min(#list, 80) do
			local e = list[i]
			local b = new("TextButton", {Size = UDim2.new(1, -6, 0, 24), Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = i, ZIndex = 22}, SRes)
			bind(b, "BackgroundColor3", "Panel"); corner(b, -2)
			text(b, e.Name, "Text", {Position = UDim2.fromOffset(10, 0), Size = UDim2.new(.5, -10, 1, 0), ZIndex = 23})
			text(b, pathOf(e), "Dim", {Position = UDim2.fromScale(.5, 0), Size = UDim2.new(.5, -10, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 23})
			b.MouseButton1Click:Connect(function() goto_(e) end)
		end
	end
	SBox:GetPropertyChangedSignal("Text"):Connect(refreshSearch)
	local function searchOpen(on)
		Search.Visible = on
		Icons.search.Set(on)
		if on then SBox.Text = ""; SBox:CaptureFocus(); refreshSearch() end
	end

	Icons.search = iconButton(16, searchBuild, function() searchOpen(not Search.Visible) end)
	Icons.customization = iconButton(40, brushBuild, function() setCustomizer(not CU.Visible) end)
	Icons.settings = iconButton(64, function(p) return gearBuild(p, 18) end, function() selectTab("settings") end)
	for _, ic in pairs(Icons) do ic.Set(false) end

	---------------------------------------------- watermark
	local WM = bframe(Gui, "Panel", {Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X})
	corner(WM, 0); stroke(WM, "Border")
	new("UIPadding", {PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9)}, WM)
	local wmName = (opts.Name or "Tesseract") .. " " .. (opts.Sub or "hub")
	local WMText = text(WM, wmName, "Text", {Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X})

	---------------------------------------------- built-in customization popover content
	local CP = {}
	local function colorOpt(c, label, key)
		CP[key] = c:ColorPicker(label, {Default = Theme[key], Callback = function(col) Theme[key] = col; applyTheme() end})
	end
	local cA = cuSection("colors")
	colorOpt(cA, "accent", "Accent"); colorOpt(cA, "background", "Background"); colorOpt(cA, "panels", "Panel")
	colorOpt(cA, "borders", "Border"); colorOpt(cA, "text", "Text"); colorOpt(cA, "dim text", "Dim")
	local function applyPreset(n)
		local p = Presets[n]
		if not p then return end
		for k, c in pairs(p) do if CP[k] then CP[k]:Set(c) end end
	end
	Window.ApplyPreset = function(_, n) applyPreset(n) end
	local presetNames = {}
	for n in pairs(Presets) do presetNames[#presetNames + 1] = n end
	table.sort(presetNames)
	cA:Dropdown("theme preset", {Options = presetNames, Default = "tesseract", NoSave = true, Callback = applyPreset})
	cA:Toggle("rainbow accent", {Callback = function(v) Theme.Rainbow = v end})
	cA:Slider("rainbow speed", {Min = 1, Max = 20, Default = 5, Callback = function(v) Theme.RainbowSpeed = v / 5 end})

	local cW = cuSection("window")
	cW:Slider("opacity", {Min = 20, Max = 100, Default = 97, Format = function(v) return v .. "%" end, Callback = function(v) Main.BackgroundTransparency = 1 - v / 100 end})
	cW:Slider("corner radius", {Min = 0, Max = 14, Default = 4, Callback = function(v) Theme.Radius = v; applyLayout() end})
	cW:Slider("ui scale", {Min = 60, Max = 150, Default = 100, Step = 5, Format = function(v) return v .. "%" end, Callback = function(v) Window:SetScale(v / 100) end})
	cW:Toggle("outline", {Default = true, Callback = function(v) MainStroke.Enabled = v end})
	cW:Slider("outline thickness", {Min = 1, Max = 4, Default = 1, Callback = function(v) MainStroke.Thickness = v end})
	cW:Dropdown("font", {Options = {"Gotham", "GothamMedium", "SourceSans", "Ubuntu", "Code", "RobotoMono", "Nunito", "Jura", "Arial"}, Default = "Gotham",
		Callback = function(n) local ok, f = pcall(function() return Enum.Font[n] end); if ok and f then Theme.Font = f; applyFont() end end})
	cW:Slider("text size", {Min = 10, Max = 16, Default = 12, Callback = function(v) Theme.TextSize = v; applyFont() end})
	cW:Slider("element spacing", {Min = 2, Max = 14, Default = 6, Callback = function(v) Theme.Spacing = v; applyLayout() end})
	cW:Slider("animation speed", {Min = 0, Max = 50, Default = 12, Format = function(v) return v == 0 and "instant" or (v * 10 .. "ms") end, Callback = function(v) Theme.Tween = v / 100 end})

	local cL = cuSection("logo cube")
	cL:Toggle("show cube", {Default = true, Callback = function(v) Theme.CubeOn = v; CubeBox.Visible = v end})
	cL:Slider("spin speed", {Min = 0, Max = 40, Default = 10, Format = function(v) return v == 0 and "stopped" or (v / 10 .. "x") end, Callback = function(v) Theme.CubeSpeed = v / 10 end})
	cL:Slider("cube size", {Min = 4, Max = 11, Default = 9, Callback = function(v) Theme.CubeSize = v end})
	cL:Slider("line thickness", {Min = 1, Max = 4, Default = 1.5, Step = .5, Callback = function(v) Theme.CubeThick = v end})
	cL:Toggle("follow accent", {Default = true, Callback = function(v) Theme.CubeFollow = v; applyTheme() end})
	cL:ColorPicker("cube color", {Default = Theme.Cube, Callback = function(c) if not Theme.CubeFollow then Theme.Cube = c; applyTheme() end end})

	local cY = cuSection("layout")
	cY:Toggle("category headers", {Default = true, Callback = function(v) for _, h in ipairs(Lib.Headers) do h.Visible = v end end})
	cY:Toggle("gear icons", {Default = true, Callback = function(v) for _, b in ipairs(Lib.Gears) do b.Visible = v end end})
	cY:Toggle("watermark", {Default = true, Callback = function(v) Theme.Watermark = v; WM.Visible = v end})
	cY:Toggle("watermark fps", {Default = true, Callback = function(v) Theme.WMFps = v end})

	---------------------------------------------- built-in settings page (opened by the gear, no sidebar entry)
	if opts.Settings ~= false then
		local se = makePage("settings", "settings", "")
		local sA = se:AddSection("settings", "left")
		sA:Keybind("menu key", {Default = Lib.MenuKey, Callback = function(k) Lib.MenuKey = k or Enum.KeyCode.RightShift end})
		sA:Button("reset position", {Callback = function() Main.Position = UDim2.fromScale(.5, .5) end})
		sA:Button("reset theme", {Callback = function() applyPreset("tesseract") end})
		sA:Button("unload", {Callback = function() Lib.Unload() end})
		local sC = se:AddSection("configs", "right")
		local cfgName = sC:TextBox("config name", {Placeholder = "name...", NoSave = true})
		local cfgList = sC:Dropdown("saved configs", {Options = Lib:ListConfigs(), NoSave = true})
		sC:Button("save", {Callback = function()
			local n = cfgName:Get()
			if n == "" then n = cfgList:Get() or "" end
			if Lib:Save(n) then cfgList:SetOptions(Lib:ListConfigs()) end
		end})
		sC:Button("load", {Callback = function() local n = cfgList:Get(); if n and n ~= "" then Lib:Load(n) end end})
		sC:Button("refresh list", {Callback = function() cfgList:SetOptions(Lib:ListConfigs()) end})
	end

	---------------------------------------------- input + frame loop
	conn(UIS.InputBegan:Connect(function(i)
		local t = i.UserInputType
		if t == Enum.UserInputType.Keyboard then
			if Lib.Listening then Lib.Listening(i.KeyCode); return end
			if i.KeyCode == Lib.MenuKey and not UIS:GetFocusedTextBox() then Window:SetVisible(not Main.Visible) end
		elseif t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			local p = Lib.OpenPopup
			if p then
				local m = UIS:GetMouseLocation()
				if not inside(p.Frame, m) and not (p.Anchor and inside(p.Anchor, m)) then p:Close() end
			end
		end
	end))
	conn(UIS.InputChanged:Connect(function(i)
		if (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) and Lib.Drag then Lib.Drag() end
	end))
	conn(UIS.InputEnded:Connect(function(i) if isPress(i) then Lib.Drag = false end end))

	local a4 = 0
	local fpsAcc, fpsN = 0, 0
	conn(RunService.RenderStepped:Connect(function(dt)
		if Theme.Rainbow then
			Theme.Accent = Color3.fromHSV((os.clock() * .05 * Theme.RainbowSpeed) % 1, .45, .85)
			applyTheme()
		end
		if Main.Visible and Theme.CubeOn then
			a4 += dt * Theme.CubeSpeed
			local PX, PY, PW = {}, {}, {}
			local sc = Theme.CubeSize * 1.4
			for i, v in ipairs(TV) do
				local q = {v[1], v[2], v[3], v[4]}
				rot4(q, 1, 4, a4 * .9)
				rot4(q, 2, 4, a4 * .55)
				rot4(q, 1, 3, a4 * .7)
				rot4(q, 2, 3, a4 * .35)
				local f = 3 / (4 - q[4])
				PX[i] = 20 + q[1] * f * sc
				PY[i] = 20 + q[2] * f * sc
				PW[i] = q[4]
				local n = nodes[i]
				n.Position = UDim2.fromOffset(PX[i], PY[i])
				local k = 2 + 2.5 * math.clamp((q[4] + 2) / 4, 0, 1)
				n.Size = UDim2.fromOffset(k, k)
				n.BackgroundTransparency = .5 - .5 * math.clamp((q[4] + 2) / 4, 0, 1)
			end
			for i, ed in ipairs(TE) do
				local ia, ib = ed[1], ed[2]
				local ax1, ay1, bx1, by1 = PX[ia], PY[ia], PX[ib], PY[ib]
				local dx, dy = bx1 - ax1, by1 - ay1
				local fr = edges[i]
				fr.Position = UDim2.fromOffset((ax1 + bx1) / 2, (ay1 + by1) / 2)
				fr.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + Theme.CubeThick * .5, Theme.CubeThick)
				fr.Rotation = math.deg(math.atan2(dy, dx))
				local depth = math.clamp(((PW[ia] + PW[ib]) / 2 + 2) / 4, 0, 1)
				fr.BackgroundTransparency = math.min(.95, .7 - .65 * depth + (ed[3] and .2 or 0))
			end
		end
		fpsN += 1; fpsAcc += dt
		if fpsAcc >= .5 then
			WMText.Text = Theme.WMFps and (wmName .. " | " .. math.floor(fpsN / fpsAcc + .5) .. " fps") or wmName
			fpsAcc, fpsN = 0, 0
		end
	end))

	function Lib.Unload()
		for _, c in ipairs(Lib.Conns) do pcall(function() c:Disconnect() end) end
		Gui:Destroy()
		if genv.TesseractLib == Lib then genv.TesseractLib = nil end
	end
	Window.Unload = Lib.Unload
	Window.Gui, Window.Main = Gui, Main

	applyTheme(); applyLayout(); applyFont()
	return Window
end

return Lib
