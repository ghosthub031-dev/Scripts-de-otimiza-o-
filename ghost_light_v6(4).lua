-- Ghost Light 1.0.9 BETA | criado por ghost.scripts.01

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local UserInputService = game:GetService("UserInputService")
local localPlayer = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.GhostFPS then pcall(env.GhostFPS.Stop) end

local VERSION = "1.0.9"
local BUILD = "BETA"
local CREATOR = "ghost.scripts.01"
local CREATOR_LINK = "https://youtube.com/@ghost.scripts.01?si=w0CAeLkIYKkYyck8"
local KNOWN_GAMES = { [994732206] = "Blox Fruits" }
local gameName = KNOWN_GAMES[game.GameId] or "Universal"

local STYLES = { "MASSINHA", "BLOCOS", "ORIGINAL" }
local LEVELS = { "NIVEL 1", "NIVEL 2", "NIVEL 3", "PRO" }
local LEVEL_TEXT = {
	"Anti-trava: estilo no mapa, sem sombras, efeitos de tela e ondas.",
	"Recomendado: tudo do 1 e tira decals do mapa.",
	"Maximo: tudo do 2 e tira texturas e roupas.",
	"PRO: tudo do 3 e tira ceu, nuvens, luzes, acessorios e enfeites pequenos.",
}
local ATTACKS = { "NORMAIS", "LEVES", "MINIMOS" }
local ATTACK_TEXT = {
	"Nao mexe nos efeitos de ataque.",
	"Tira particulas, fumaca, fogo e rastros de armas, frutas e auras.",
	"Tira tambem raios, explosoes, luzes e pecas brilhantes dos golpes. Pode esconder aviso de ataque de boss ou jogador.",
}
local BODIES = { "NORMAL", "SEM ENFEITE", "SEM CABECA", "SO CABECA", "PALITO" }
local BODY_TEXT = {
	"Boneco normal.",
	"Sem acessorios e sem roupas.",
	"Sem cabeca, acessorios e roupas.",
	"So a cabeca aparece.",
	"Cabeca e linhas no lugar do corpo. Palito so no seu boneco; nos outros vira SO CABECA.",
}
local TARGETS = { "SO EU", "EU E OUTROS" }
local NAMES = { "AUTO", "MOSTRAR", "OCULTAR" }
local CAPS = { 30, 60, 120 }

local choice = { style = 1, level = 2, attacks = 2, body = 1, target = 1, names = 1, cap = 2 }

local active, busy, sweeping = false, false, false
local generation = 0
local originals = {}
local sticks = {}
local queue, head = {}, 1
local connections = {}
local oldQuality, oldCap
local lastResult = "Ainda nao medido."

local gui = Instance.new("ScreenGui")
gui.Name = "GhostLight"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 1000

local function connect(signal, fn)
	connections[#connections + 1] = signal:Connect(fn)
end

local function set(obj, prop, value)
	local ok, old = pcall(function() return obj[prop] end)
	if not ok or old == value then return end
	local saved = originals[obj]
	if not saved then
		saved = {}
		originals[obj] = saved
	end
	if saved[prop] == nil then saved[prop] = { old } end
	pcall(function() obj[prop] = value end)
end

local EFFECTS = { "ParticleEmitter", "Trail", "Smoke", "Fire", "Sparkles" }
local LIGHTS = { "PointLight", "SpotLight", "SurfaceLight" }
local SKY = { "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp" }
local INTERACTIVE = { "TouchTransmitter", "ClickDetector", "ProximityPrompt" }

local function isAny(obj, classes)
	for _, class in ipairs(classes) do
		if obj:IsA(class) then return true end
	end
	return false
end

local function isInteractive(part)
	for _, class in ipairs(INTERACTIVE) do
		if part:FindFirstChildOfClass(class) then return true end
	end
	return false
end

local function characterOf(obj)
	if obj:IsA("Model") and obj:FindFirstChildOfClass("Humanoid") then return obj end
	local model = obj:FindFirstAncestorOfClass("Model")
	while model do
		if model:FindFirstChildOfClass("Humanoid") then return model end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

local function blockColor(c)
	local function step(v) return math.floor(v * 4 + 0.5) / 4 end
	return Color3.new(step(c.R), step(c.G), step(c.B))
end

local function quietEffect(obj)
	if choice.attacks == 1 then return false end
	if isAny(obj, EFFECTS) then
		set(obj, "Enabled", false)
		if obj:IsA("ParticleEmitter") then
			set(obj, "Lifetime", NumberRange.new(0))
			set(obj, "Rate", 0)
		end
		return true
	end
	if choice.attacks == 3 then
		if obj:IsA("Beam") or isAny(obj, LIGHTS) then set(obj, "Enabled", false) return true end
		if obj:IsA("Explosion") then set(obj, "Visible", false) return true end
	end
	return false
end

local function isEffectPart(part)
	if part.CanCollide or characterOf(part) or part:FindFirstAncestorOfClass("Tool") then return false end
	if isInteractive(part) then return false end
	return part.Material == Enum.Material.Neon or part.Material == Enum.Material.ForceField
		or part.Transparency > 0.05
end

local function isTinyDecoration(part)
	if part.CanCollide or part:FindFirstAncestorOfClass("Tool") or isInteractive(part) then return false end
	local size = part.Size
	return math.max(size.X, size.Y, size.Z) <= 1.5
end

local function addStick(part)
	if sticks[part] then return end
	local size = part.Size
	local function line(boxSize, offset)
		local box = Instance.new("BoxHandleAdornment")
		box.Adornee = part
		box.Size = boxSize
		box.CFrame = CFrame.new(0, offset, 0)
		box.Color3 = Color3.new(1, 1, 1)
		box.AlwaysOnTop = false
		box.ZIndex = 0
		box.Parent = gui
		return box
	end
	local lines = { line(Vector3.new(0.18, size.Y, 0.18), 0) }
	if part.Name == "UpperTorso" or part.Name == "Torso" then
		lines[2] = line(Vector3.new(size.X + 1, 0.18, 0.18), size.Y / 2 - 0.2)
	elseif part.Name == "LowerTorso" then
		lines[2] = line(Vector3.new(size.X, 0.18, 0.18), -size.Y / 2)
	end
	sticks[part] = lines
end

local function applyBody(obj, model)
	local mode = choice.body
	if mode == 1 then return end
	local isMe = model == localPlayer.Character
	if not isMe then
		if choice.target == 1 or not model:FindFirstChild("Head") then return end
		if mode == 5 then mode = 4 end
	end
	if obj:FindFirstAncestorOfClass("Tool") then return end

	if obj:IsA("Shirt") then set(obj, "ShirtTemplate", "")
	elseif obj:IsA("Pants") then set(obj, "PantsTemplate", "")
	elseif obj:IsA("ShirtGraphic") then set(obj, "Graphic", "")
	elseif obj:IsA("Decal") then
		if mode == 3 then set(obj, "Transparency", 1) end
	elseif obj:IsA("BasePart") then
		if obj:FindFirstAncestorOfClass("Accessory") then
			set(obj, "Transparency", 1)
		elseif obj.Name == "Head" then
			if mode == 3 then
				set(obj, "Transparency", 1)
				local face = obj:FindFirstChildOfClass("Decal")
				if face then set(face, "Transparency", 1) end
			end
		elseif mode >= 4 then
			if mode == 5 and obj.Name ~= "HumanoidRootPart" then addStick(obj) end
			set(obj, "Transparency", 1)
		end
	end
end

local function hideNames(obj, model)
	local hide = choice.names == 3 or (choice.names == 1 and choice.level == 4 and choice.style ~= 3)
	if not hide or not model then return end
	if obj:IsA("BillboardGui") then
		set(obj, "Enabled", false)
	elseif obj:IsA("Humanoid") then
		set(obj, "DisplayDistanceType", Enum.HumanoidDisplayDistanceType.None)
	end
end

local function optimize(obj, spawned)
	if obj:IsA("Terrain") or quietEffect(obj) then return end
	if spawned and choice.attacks == 3 and obj:IsA("BasePart") and isEffectPart(obj) then
		set(obj, "CastShadow", false)
		return set(obj, "LocalTransparencyModifier", 1)
	end

	local model = characterOf(obj)
	if model then
		applyBody(obj, model)
		hideNames(obj, model)
	end

	local style, level = choice.style, choice.level
	if style == 3 then
		if obj:IsA("BasePart") then set(obj, "CastShadow", false) end
		return
	end

	if obj:IsA("BasePart") then
		set(obj, "CastShadow", false)
		if not model then
			set(obj, "Material", style == 1 and Enum.Material.SmoothPlastic or Enum.Material.Plastic)
			set(obj, "Reflectance", 0)
			if style == 2 then
				local saved = originals[obj]
				set(obj, "Color", blockColor(saved and saved.Color and saved.Color[1] or obj.Color))
			end
			if level == 4 and isTinyDecoration(obj) then set(obj, "LocalTransparencyModifier", 1) end
		elseif level == 4 then
			set(obj, "Material", Enum.Material.SmoothPlastic)
			if obj:FindFirstAncestorOfClass("Accessory") then set(obj, "Transparency", 1) end
		end
		if level >= 3 and obj:IsA("MeshPart") then set(obj, "TextureID", "") end
	elseif obj:IsA("PostEffect") then
		set(obj, "Enabled", false)
	elseif obj:IsA("Atmosphere") then
		set(obj, "Density", 0)
		set(obj, "Haze", 0)
	elseif level == 4 and obj:IsA("Sky") then
		for _, face in ipairs(SKY) do set(obj, face, "") end
		set(obj, "CelestialBodiesShown", false)
		set(obj, "StarCount", 0)
	elseif level == 4 and obj:IsA("Clouds") then
		set(obj, "Enabled", false)
	elseif obj:IsA("Decal") then
		if level >= 3 or (level == 2 and not model) then set(obj, "Transparency", 1) end
	elseif level >= 3 and obj:IsA("SurfaceAppearance") then
		set(obj, "Parent", nil)
	elseif level >= 3 and obj:IsA("SpecialMesh") then
		set(obj, "TextureId", "")
	elseif level >= 3 and obj:IsA("Shirt") then
		set(obj, "ShirtTemplate", "")
	elseif level >= 3 and obj:IsA("Pants") then
		set(obj, "PantsTemplate", "")
	elseif level >= 3 and obj:IsA("ShirtGraphic") then
		set(obj, "Graphic", "")
	end
end

local function globalSettings()
	set(Lighting, "GlobalShadows", false)
	if choice.style ~= 3 then
		set(Lighting, "FogEnd", 1e9)
		set(Lighting, "EnvironmentDiffuseScale", 0)
		set(Lighting, "EnvironmentSpecularScale", 0)
	end
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		set(terrain, "WaterWaveSize", 0)
		set(terrain, "WaterWaveSpeed", 0)
		set(terrain, "WaterReflectance", 0)
	end
end

local function restore(pause)
	generation += 1
	active = false
	queue, head = {}, 1
	for _, lines in pairs(sticks) do
		for _, box in ipairs(lines) do box:Destroy() end
	end
	sticks = {}
	local saved = originals
	originals = {}
	local start = os.clock()
	for obj, props in pairs(saved) do
		for prop, box in pairs(props) do
			pcall(function() obj[prop] = box[1] end)
		end
		if pause and os.clock() - start > 0.004 then
			pause()
			start = os.clock()
		end
	end
	if oldQuality then
		pcall(function() settings().Rendering.QualityLevel = oldQuality end)
		oldQuality = nil
	end
	if oldCap then
		pcall(setfpscap, oldCap)
		oldCap = nil
	end
end

local function sweep()
	if sweeping then return end
	sweeping = true
	task.spawn(function()
		local keys = {}
		for obj in pairs(originals) do keys[#keys + 1] = obj end
		local start = os.clock()
		for _, obj in ipairs(keys) do
			local props = originals[obj]
			if props and not props.Parent and obj ~= Lighting and not obj:IsDescendantOf(game) then
				originals[obj] = nil
			end
			if os.clock() - start > 0.002 then
				task.wait()
				start = os.clock()
			end
		end
		for part, lines in pairs(sticks) do
			if not part:IsDescendantOf(game) then
				for _, box in ipairs(lines) do box:Destroy() end
				sticks[part] = nil
			end
		end
		sweeping = false
	end)
end

local DARK = Color3.fromRGB(10, 10, 15)
local CARD = Color3.fromRGB(22, 22, 31)
local PURPLE = Color3.fromRGB(190, 130, 255)
local PURPLE_DARK = Color3.fromRGB(91, 48, 139)
local WHITE = Color3.fromRGB(245, 240, 252)
local MUTED = Color3.fromRGB(166, 155, 180)
local OUTLINE = Color3.fromRGB(111, 66, 151)

local function create(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function box(class, str, x, y, w, h, parent, color)
	local o = create(class, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color or CARD, BorderSizePixel = 0, TextColor3 = WHITE,
		Font = Enum.Font.GothamBold, TextSize = 12, TextWrapped = true, Text = str,
	}, parent)
	create("UICorner", { CornerRadius = UDim.new(0, 3) }, o)
	if class == "TextButton" then
		create("UIStroke", { Color = OUTLINE, Thickness = 1, Transparency = 0.18 }, o)
	end
	return o
end

local openButton = box("TextButton", "GHOST LIGHT", 10, 110, 130, 34, gui, DARK)

local panel = create("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(450, 300), BackgroundColor3 = DARK, BorderSizePixel = 0,
	Active = true, Visible = true,
}, gui)
create("UICorner", { CornerRadius = UDim.new(0, 5) }, panel)
create("UIStroke", { Color = PURPLE, Thickness = 1.5, Transparency = 0.08 }, panel)
local scale = create("UIScale", {}, panel)

local header = box("TextLabel", "GHOST LIGHT  /  " .. gameName, 8, 6, 340, 28, panel, DARK)
header.TextSize = 15
header.TextXAlignment = Enum.TextXAlignment.Left
header.TextColor3 = PURPLE
local betaTag = box("TextLabel", "BETA", 354, 6, 48, 28, panel, PURPLE_DARK)
betaTag.TextSize = 11
local closeButton = box("TextButton", "X", 412, 6, 30, 28, panel)

local pages, tabButtons, rows = {}, {}, {}
local currentTab = 1
local TABS = { "VISUAL", "EFEITOS", "PERSONAGEM", "SISTEMA", "INFO" }
for i, name in ipairs(TABS) do
	tabButtons[i] = box("TextButton", name, 8, 42 + (i - 1) * 36, 108, 32, panel)
	tabButtons[i].TextSize = 10
	pages[i] = create("Frame", {
		Position = UDim2.fromOffset(124, 42), Size = UDim2.fromOffset(318, 210),
		BackgroundTransparency = 1,
	}, panel)
end

local applyNote = box("TextLabel", "", 8, 258, 108, 34, panel, DARK)
applyNote.TextSize = 11
local activateButton = box("TextButton", "APLICAR OTIMIZACAO", 124, 258, 200, 34, panel, PURPLE_DARK)
local restoreButton = box("TextButton", "RESTAURAR", 330, 258, 112, 34, panel)

local dirty = false
local refresh

local function selector(page, y, title, key, options, perRow)
	if title then
		box("TextLabel", title, 0, y, 318, 14, pages[page], DARK).TextSize = 11
		y += 16
	end
	local width = math.floor((318 - (perRow - 1) * 4) / perRow)
	local buttons = {}
	for i, name in ipairs(options) do
		local column, line = (i - 1) % perRow, math.floor((i - 1) / perRow)
		buttons[i] = box("TextButton", tostring(name), column * (width + 4), y + line * 30, width, 26, pages[page])
		buttons[i].TextSize = 11
		connect(buttons[i].Activated, function()
			choice[key] = i
			if key == "cap" then
				if active and setfpscap then pcall(setfpscap, CAPS[i]) end
			else
				dirty = true
			end
			refresh()
		end)
	end
	rows[#rows + 1] = { key = key, buttons = buttons }
end

selector(1, 0, "Estilo", "style", STYLES, 3)
selector(1, 48, "Nivel", "level", LEVELS, 4)
local styleText = box("TextLabel", "", 0, 98, 318, 108, pages[1])

selector(2, 0, "Efeitos de armas e frutas", "attacks", ATTACKS, 3)
local attackText = box("TextLabel", "", 0, 50, 318, 110, pages[2])

selector(3, 0, "Boneco", "body", BODIES, 3)
selector(3, 76, "Aplicar em", "target", TARGETS, 2)
selector(3, 122, "Nomes e barras de vida (AUTO esconde no PRO)", "names", NAMES, 3)
local bodyText = box("TextLabel", "", 0, 168, 318, 42, pages[3])
bodyText.TextSize = 11

local statsText = box("TextLabel", "Medindo...", 0, 0, 318, 158, pages[4])
statsText.TextXAlignment = Enum.TextXAlignment.Left
selector(4, 162, "Limite de FPS (menor esquenta menos)", "cap", CAPS, 3)

local infoCard = box("TextLabel", "GHOST LIGHT\nCriador: " .. CREATOR .. "\nVersao: " .. VERSION .. "  |  " .. BUILD .. "\nJogo: " .. gameName, 0, 0, 318, 82, pages[5])
infoCard.TextColor3 = WHITE
infoCard.TextSize = 13
infoCard.TextXAlignment = Enum.TextXAlignment.Left
local linkButton = box("TextButton", "YOUTUBE  /  COPIAR LINK DO CANAL", 0, 90, 318, 32, pages[5])
local reportButton = box("TextButton", "COPIAR RELATORIO DO MAPA", 0, 130, 318, 32, pages[5])
local safetyNote = box("TextLabel", "Otimizacao visual local. Nao apaga itens nem altera o jogo para outros jogadores.", 0, 172, 318, 38, pages[5])
safetyNote.TextSize = 10
safetyNote.TextColor3 = MUTED

refresh = function()
	for _, row in ipairs(rows) do
		for i, b in ipairs(row.buttons) do
			b.BackgroundColor3 = choice[row.key] == i and PURPLE or CARD
		end
	end
	for i, page in ipairs(pages) do
		page.Visible = i == currentTab
		tabButtons[i].BackgroundColor3 = i == currentTab and PURPLE or CARD
	end
	styleText.Text = choice.style == 3
		and "ORIGINAL: mantem cores, texturas e ceu. So sombras, agua e limite de FPS. Niveis nao se aplicam; Ataques e Corpo sim."
		or LEVEL_TEXT[choice.level]
	attackText.Text = ATTACK_TEXT[choice.attacks]
	bodyText.Text = BODY_TEXT[choice.body]
	applyNote.Text = active and dirty and "Aperte ATIVAR para aplicar" or ""
end

local loading = create("TextButton", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = DARK, BorderSizePixel = 0,
	Text = "", AutoButtonColor = false, Modal = true, Visible = false, ZIndex = 10,
}, gui)
local function loadingLabel(y, size)
	return create("TextLabel", {
		Position = UDim2.fromScale(0.1, y), Size = UDim2.fromScale(0.8, 0.1),
		BackgroundTransparency = 1, TextColor3 = WHITE, Text = "",
		Font = Enum.Font.GothamBold, TextSize = size, TextWrapped = true, ZIndex = 11,
	}, loading)
end
loadingLabel(0.22, 24).Text = "GHOST LIGHT"
loadingLabel(0.31, 13).Text = "" .. VERSION .. "  /  " .. BUILD .. "  •  " .. CREATOR
loadingLabel(0.37, 12).Text = gameName
local status = loadingLabel(0.43, 15)
local percent = loadingLabel(0.62, 14)
local barBack = create("Frame", {
	Position = UDim2.fromScale(0.2, 0.56), Size = UDim2.fromScale(0.6, 0.025),
	BackgroundColor3 = CARD, BorderSizePixel = 0, ZIndex = 11,
}, loading)
create("UICorner", { CornerRadius = UDim.new(0, 3) }, barBack)
create("UIStroke", { Color = OUTLINE, Thickness = 1 }, barBack)
local bar = create("Frame", {
	Size = UDim2.fromScale(0, 1), BackgroundColor3 = PURPLE, BorderSizePixel = 0, ZIndex = 12,
}, barBack)
create("UICorner", { CornerRadius = UDim.new(0, 3) }, bar)

local function progress(message, fraction)
	status.Text = message
	percent.Text = math.floor(fraction * 100) .. "%"
	bar.Size = UDim2.fromScale(fraction, 1)
end

local function measure(seconds)
	local start, count = os.clock(), 0
	while os.clock() - start < seconds do
		RunService.RenderStepped:Wait()
		count += 1
	end
	return math.floor(count / (os.clock() - start) + 0.5)
end

local function runApply()
	progress("Preparando...", 0)
	restore(task.wait)
	if setfpscap then
		if getfpscap then pcall(function() oldCap = getfpscap() end) end
		pcall(setfpscap, CAPS[choice.cap])
	end
	progress("Medindo o FPS antes...", 0)
	task.wait(1)
	local before = measure(2)
	local run = generation
	active, dirty = true, false

	progress("Ajustando luz, sombras e agua...", 0)
	pcall(function()
		oldQuality = settings().Rendering.QualityLevel
		settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
	end)
	globalSettings()
	task.wait(0.4)

	local steps = {
		{ "Otimizando iluminacao...", Lighting:GetDescendants() },
		{ "Otimizando mapa, efeitos e bonecos...", workspace:GetDescendants() },
	}
	local total, done = #steps[1][2] + #steps[2][2], 0
	for _, step in ipairs(steps) do
		local start = os.clock()
		for _, obj in ipairs(step[2]) do
			if run ~= generation then return end
			pcall(optimize, obj)
			done += 1
			if os.clock() - start > 0.004 then
				progress(step[1], done / math.max(total, 1))
				task.wait()
				start = os.clock()
			end
		end
	end

	progress("Medindo o FPS depois...", 1)
	task.wait(2)
	local after = measure(2)
	lastResult = "Antes: " .. before .. " FPS | Depois: " .. after .. " FPS"
	local note = ""
	if after < before - 2 then note = "\nPiorou: restaure ou tente outra opcao."
	elseif after <= before + 2 then note = "\nQuase igual (pode ser o limite de FPS)." end
	progress(lastResult .. note, 1)
	task.wait(3)
end

local function apply()
	if busy then return end
	busy = true
	panel.Visible = false
	loading.Visible = true
	task.spawn(function()
		local ok, err = pcall(runApply)
		loading.Visible = false
		busy = false
		if not ok then
			warn("[Ghost Light] " .. tostring(err))
			lastResult = "Erro ao aplicar. Veja o console."
		end
		refresh()
	end)
end

local function report()
	local lines = { "Ghost Light " .. VERSION .. " | GameId " .. game.GameId .. " | PlaceId " .. game.PlaceId, lastResult }
	local classes = { "BasePart", "MeshPart", "ParticleEmitter", "Trail", "Beam", "Decal", "PointLight" }
	local start = os.clock()
	for _, child in ipairs(workspace:GetChildren()) do
		if not child:FindFirstChildOfClass("Humanoid") then
			local counts = {}
			for _, obj in ipairs(child:GetDescendants()) do
				for _, class in ipairs(classes) do
					if obj:IsA(class) then counts[class] = (counts[class] or 0) + 1 end
				end
				if os.clock() - start > 0.004 then
					task.wait()
					start = os.clock()
				end
			end
			local parts = {}
			for _, class in ipairs(classes) do
				if counts[class] then parts[#parts + 1] = class .. "=" .. counts[class] end
			end
			if #parts > 0 then
				lines[#lines + 1] = child.Name .. " (" .. child.ClassName .. "): " .. table.concat(parts, " ")
			end
		end
	end
	return table.concat(lines, "\n")
end

local function copy(value)
	if setclipboard and pcall(setclipboard, value) then return true end
	print(value)
	return false
end

local function read(fn)
	local ok, value = pcall(fn)
	if ok and type(value) == "number" then return value end
	return nil
end

local function milliseconds(value)
	if not value or value <= 0 then return "sem dado" end
	if value < 1 then value *= 1000 end
	return string.format("%.1f ms", value)
end

local function statsReport(fps, worst, spikes)
	local memory = read(function() return Stats:GetTotalMemoryUsageMb() end)
	local ping = read(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
	local draws = read(function() return Stats.SceneDrawcallCount end)
	local triangles = read(function() return Stats.SceneTriangleCount end)
	return table.concat({
		string.format(" FPS real: %d  |  pior quadro: %.0f ms", fps, worst * 1000),
		" Engasgos (acima de 50 ms): " .. spikes,
		" Render no processador: " .. milliseconds(read(function() return Stats.RenderCPUFrameTime end)),
		" Render na placa grafica: " .. milliseconds(read(function() return Stats.RenderGPUFrameTime end)),
		" Memoria do jogo: " .. (memory and math.floor(memory) .. " MB" or "sem dado"),
		" Ping: " .. (ping and math.floor(ping) .. " ms" or "sem dado"),
		" Desenhos: " .. (draws or "-") .. "  |  Triangulos: " .. (triangles or "-"),
		" " .. lastResult,
		" Temperatura e uso da CPU: o Roblox nao informa.",
	}, "\n")
end

local function fitPanel()
	local camera = workspace.CurrentCamera
	if camera then
		local v = camera.ViewportSize
		scale.Scale = math.min(1, (v.X - 16) / 450, (v.Y - 16) / 300)
	end
end

local function onAdded(obj)
	if not active then return end
	local ok, done = pcall(quietEffect, obj)
	if not (ok and done) then queue[#queue + 1] = obj end
end

connect(workspace.DescendantAdded, onAdded)
connect(Lighting.DescendantAdded, onAdded)

connect(localPlayer.CharacterAdded, function(character)
	task.delay(1.5, function()
		if not active then return end
		for _, obj in ipairs(character:GetDescendants()) do queue[#queue + 1] = obj end
	end)
end)

local dragStart, startPosition, moved
connect(openButton.InputBegan, function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragStart, startPosition, moved = input.Position, openButton.Position, false
	end
end)
connect(UserInputService.InputChanged, function(input)
	if not dragStart then return end
	if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
	local dx, dy = input.Position.X - dragStart.X, input.Position.Y - dragStart.Y
	if math.abs(dx) + math.abs(dy) > 8 then moved = true end
	if moved then
		openButton.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + dx,
			startPosition.Y.Scale, startPosition.Y.Offset + dy)
	end
end)
connect(UserInputService.InputEnded, function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragStart = nil
	end
end)
connect(openButton.Activated, function()
	if moved then moved = false return end
	fitPanel()
	panel.Visible = not panel.Visible
end)

connect(closeButton.Activated, function() panel.Visible = false end)
for i, b in ipairs(tabButtons) do
	connect(b.Activated, function() currentTab = i refresh() end)
end
connect(activateButton.Activated, apply)
connect(restoreButton.Activated, function()
	if busy then return end
	busy = true
	task.spawn(function()
		pcall(restore, task.wait)
		busy, dirty = false, false
		refresh()
	end)
end)
local reporting = false
connect(reportButton.Activated, function()
	if reporting then return end
	reporting = true
	reportButton.Text = "CONTANDO..."
	task.spawn(function()
		local ok, text = pcall(report)
		reportButton.Text = ok and (copy(text) and "COPIADO!" or "VEJA O CONSOLE") or "FALHOU"
		reporting = false
	end)
end)
connect(linkButton.Activated, function()
	linkButton.Text = copy(CREATOR_LINK) and "LINK COPIADO!" or "LINK NO CONSOLE"
end)

local frames, elapsed, worst, spikes = 0, 0, 0, 0
connect(RunService.RenderStepped, function(dt)
	frames += 1
	elapsed += dt
	worst = math.max(worst, dt)
	if dt > 0.05 then spikes += 1 end
	if elapsed >= 1 then
		local fps = math.floor(frames / elapsed + 0.5)
		openButton.Text = "GHOST LIGHT  |  " .. fps .. " FPS"
		if panel.Visible and currentTab == 4 then statsText.Text = statsReport(fps, worst, spikes) end
		frames, elapsed, worst, spikes = 0, 0, 0, 0
	end
end)

local lastLight, lastSweep = 0, os.clock()
connect(RunService.Heartbeat, function()
	local start = os.clock()
	while head <= #queue and os.clock() - start < 0.002 do
		local obj = queue[head]
		queue[head] = false
		head += 1
		pcall(optimize, obj, true)
	end
	if head > #queue then queue, head = {}, 1 end

	if active and start - lastLight > 0.5 then
		lastLight = start
		globalSettings()
	end
	if start - lastSweep > 30 then
		lastSweep = start
		sweep()
	end
end)

if not pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end) then
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
end

env.GhostFPS = {
	Stop = function()
		restore()
		for _, c in ipairs(connections) do c:Disconnect() end
		gui:Destroy()
		env.GhostFPS = nil
	end,
}

refresh()
fitPanel()
