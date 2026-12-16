# Tesseract UI Library

A small Roblox UI library for script executors, built and targeted for **Potassium**. It has a sidebar with categories and tabs, sections with controls, a built-in search, a theme customizer popover, a settings page with config save/load, and a rotating tesseract logo.

## Loading

```lua
local Lib = loadstring(game:HttpGet("https://raw.githubusercontent.com/nuj5/test/refs/heads/main/tesseract.lua"))()
```

Only one window per script run is supported. Loading the library again unloads the previous copy.

## Quick start

```lua
local Lib = loadstring(game:HttpGet("https://raw.githubusercontent.com/nuj5/test/refs/heads/main/tesseract.lua"))()

local Win = Lib:CreateWindow({Name = "Tesseract", Sub = "hub"})

Win:AddCategory("main")
local combat = Win:AddTab("main", "combat")

local general = combat:AddSection("general", "left")
general:Toggle("enabled", {Default = true, Callback = function(v) print("enabled", v) end})
general:Slider("amount", {Min = 1, Max = 20, Default = 5})
general:Dropdown("mode", {Options = {"a", "b", "c"}, Default = "a"})
```

## Structure

```
Window
 └─ Category   (sidebar heading)
     └─ Tab    (sidebar entry, one page)
         └─ Section  ("left" or "right" column)
             └─ Elements (toggle, slider, ...)
```

| Call | Returns |
| --- | --- |
| `Lib:CreateWindow(options)` | Window |
| `Win:AddCategory(name)` | nothing |
| `Win:AddTab(category, name)` | Tab (the first tab added is selected automatically) |
| `Tab:AddSection(name, side)` | Section (`side` is `"left"` or `"right"`, default `"left"`) |

### Window options

| Option | Default | Description |
| --- | --- | --- |
| `Name` | `"Tesseract"` | First line of the logo text and the watermark |
| `Sub` | `"hub"` | Second line of the logo text |
| `Size` | `Vector2.new(580, 430)` | Window size |
| `MenuKey` | `Enum.KeyCode.RightShift` | Key that shows and hides the window |
| `Settings` | `true` | Set to `false` to remove the built-in settings page |

## Elements

All elements are added to a section. Every element also exists with an `Add` prefix (`AddToggle`, `AddSlider`, and so on).

```lua
sec:Toggle(name, {Default, Callback, Gear, NoBox, NoSave})
sec:Slider(name, {Min, Max, Default, Step, Format, Callback, NoSave})
sec:Dropdown(name, {Options, Default, Multi, Callback, NoSave})
sec:Keybind(name, {Default, Callback, NoSave})
sec:ColorPicker(name, {Default, Callback, NoSave})
sec:TextBox(name, {Default, Placeholder, Callback, NoSave})
sec:Button(name, {Callback})
sec:Label(text)
sec:Toggles({"one", "two", "three"})   -- several plain toggles at once
```

| Element | Callback receives |
| --- | --- |
| Toggle | `boolean` |
| Slider | `number` |
| Dropdown | the selected string, or a table of strings when `Multi = true` |
| Keybind | an `Enum.KeyCode`, or `nil` when cleared |
| ColorPicker | `Color3` |
| TextBox | `text, enterPressed` |
| Button | nothing |

Notes:

- `Format` on a slider is a function that turns the value into display text, for example `function(v) return v .. "%" end`.
- A keybind only stores the key. Your script has to check it, for example with `UserInputService.InputBegan` and `keybind:Get()`.
- `NoSave = true` keeps an element out of saved configs.
- Elements with a `Default` fire their `Callback` once when created.

### Reading and writing values

Every element returns an object:

```lua
local toggle = sec:Toggle("enabled", {Default = true})

toggle:Get()             -- read the value
toggle:Set(false)        -- set the value and fire the callback
toggle:Set(false, true)  -- set the value silently (no callback)
```

Dropdowns also have `dropdown:SetOptions({"x", "y"})`, and labels have `label:Set("new text")`.

You can also read every value from `Lib.Flags`. The key is `"<category>.<tab>/<section>/<name>"`:

```lua
print(Lib.Flags["main.combat/general/enabled"])
```

If two elements in one section share a name, the second one's key gets `#2` added at the end.

## Gear menus

A toggle can have a gear icon that opens a small popup with more options. Pass a function to `Gear` and add elements to the container it receives:

```lua
general:Toggle("aimbot", {Gear = function(c)
	c:Slider("smoothing", {Min = 1, Max = 100, Default = 35})
	c:Keybind("hold key")
	c:ColorPicker("color", {Default = Color3.fromRGB(255, 255, 255)})
end})
```

## Bottom icons

- **Search:** finds any tab, section or option and jumps to it.
- **Paintbrush:** opens the customizer popover (colors, theme presets, opacity, scale, font, logo settings).
- **Gear:** opens the settings page (menu key, reset position, reset theme, unload, configs).

## Configs

The settings page has a config section for saving and loading by name. You can do the same from code:

```lua
Lib:Save("legit")
Lib:Load("legit")
print(table.concat(Lib:ListConfigs(), ", "))
```

Configs are stored in your executor's workspace folder under `TesseractLib/configs/<name>.json`. They need these executor functions: `writefile`, `readfile`, `isfile`, `isfolder`, `makefolder` and `listfiles`. If any is missing, saving and loading return `false`.

## Window controls

```lua
Win:SetVisible(true)       -- show or hide
Win:SetScale(1.2)          -- UI scale
Win:ApplyPreset("midnight")-- theme preset
Win.Unload()               -- remove the UI and disconnect everything
```

Theme presets: `tesseract`, `midnight`, `crimson`, `violet`, `emerald`, `rose`, `mono`.

Theme colors live in `Lib.Theme` (`Accent`, `Background`, `Panel`, `Border`, `Text`, `Dim`).

## Full example

```lua
local Lib = loadstring(game:HttpGet("https://raw.githubusercontent.com/nuj5/test/refs/heads/main/tesseract.lua"))()
local Win = Lib:CreateWindow({Name = "Tesseract", Sub = "hub", MenuKey = Enum.KeyCode.RightShift})

Win:AddCategory("main")
local combat = Win:AddTab("main", "combat")
local visuals = Win:AddTab("main", "visuals")

local aim = combat:AddSection("aim", "left")
aim:Toggle("enabled", {Default = true, Callback = function(v) print("aim", v) end, Gear = function(c)
	c:Slider("smoothing", {Min = 1, Max = 100, Default = 35, Format = function(v) return v .. "%" end})
	c:Keybind("aim key", {Default = Enum.KeyCode.E})
end})
aim:Dropdown("hitbox", {Options = {"head", "torso", "closest"}, Default = "head"})
aim:Dropdown("filters", {Options = {"team", "friends", "dead"}, Default = {"team"}, Multi = true})

local misc = combat:AddSection("misc", "right")
misc:TextBox("note", {Placeholder = "type here...", Callback = function(text, enter) print(text, enter) end})
misc:Button("print flags", {Callback = function()
	for k, v in pairs(Lib.Flags) do print(k, v) end
end})

local esp = visuals:AddSection("esp", "left")
esp:Toggle("boxes", {Gear = function(c) c:ColorPicker("color", {Default = Color3.new(1, 1, 1)}) end})
esp:Label("more options coming soon")
```
