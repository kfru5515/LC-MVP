-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > StatsUI
-- 능력치 창(C 키), 능력치 포인트 분배, 안전지대 표시

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CombatRules = require(ReplicatedStorage:WaitForChild("CombatRules"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local statRemote = remotes:WaitForChild("StatRequest")
local stateRemote = remotes:WaitForChild("StateUpdate")
local stateRequestRemote = remotes:WaitForChild("StateRequest")

local function make(className, props, parent)
	local inst = Instance.new(className)
	for k, v in pairs(props) do
		inst[k] = v
	end
	inst.Parent = parent
	return inst
end

local gui = make("ScreenGui", { Name = "StatsUI", ResetOnSpawn = false }, playerGui)

---------------------------------------------------------------------
-- 안전지대 표시
---------------------------------------------------------------------
local safeLabel = make("TextLabel", {
	Size = UDim2.new(0, 260, 0, 24),
	Position = UDim2.new(0, 10, 0, 138),
	BackgroundColor3 = Color3.fromRGB(30, 80, 120),
	BackgroundTransparency = 0.3,
	BorderSizePixel = 0,
	TextColor3 = Color3.fromRGB(180, 230, 255),
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	Text = "안전지대 (공격·피격 불가)",
	Visible = false,
}, gui)

RunService.Heartbeat:Connect(function()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	safeLabel.Visible = root ~= nil and WorldConfig.isInSafeZone(root.Position)
end)

---------------------------------------------------------------------
-- 능력치 창
---------------------------------------------------------------------
local panel = make("Frame", {
	Size = UDim2.new(0, 260, 0, 330),
	Position = UDim2.new(0, 10, 0, 168),
	BackgroundColor3 = Color3.fromRGB(20, 20, 25),
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	Visible = false,
}, gui)

local titleLabel = make("TextLabel", {
	Size = UDim2.new(1, -10, 0, 28),
	Position = UDim2.new(0, 5, 0, 4),
	BackgroundTransparency = 1,
	TextColor3 = Color3.new(1, 1, 1),
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamBold,
	TextSize = 15,
	Text = "능력치",
}, panel)

local rows = {}
for i, name in ipairs(CombatRules.statNames) do
	local y = 38 + (i - 1) * 30
	local label = make("TextLabel", {
		Size = UDim2.new(1, -60, 0, 26),
		Position = UDim2.new(0, 10, 0, y),
		BackgroundTransparency = 1,
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.Gotham,
		TextSize = 15,
		Text = "",
	}, panel)
	local plus = make("TextButton", {
		Size = UDim2.new(0, 30, 0, 24),
		Position = UDim2.new(1, -40, 0, y + 1),
		BackgroundColor3 = Color3.fromRGB(70, 110, 70),
		BorderSizePixel = 0,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		Text = "+",
		Visible = false,
	}, panel)
	plus.MouseButton1Click:Connect(function()
		statRemote:FireServer(name)
	end)
	rows[name] = { label = label, plus = plus }
end

local derivedLabel = make("TextLabel", {
	Size = UDim2.new(1, -20, 0, 110),
	Position = UDim2.new(0, 10, 0, 222),
	BackgroundTransparency = 1,
	TextColor3 = Color3.fromRGB(220, 220, 160),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Font = Enum.Font.Gotham,
	TextSize = 14,
	Text = "",
}, panel)

stateRemote.OnClientEvent:Connect(function(state)
	titleLabel.Text = "능력치 (C)    남은 포인트: " .. state.statPoints

	for _, name in ipairs(CombatRules.statNames) do
		local value = state.stats[name]
		local row = rows[name]
		row.label.Text = string.format("%s    %d", CombatRules.statLabels[name], value)
		row.plus.Visible = state.statPoints > 0 and value < CombatRules.maxStat
	end

	derivedLabel.Text = string.format(
		"공격 데미지: %s (평균 %d) · %s 비례\n명중률: %d%% · 치명타: %d%%\n방어력: %d (받는 피해 -%d%%)\n최대 HP: %d\n최대 MP: %d (회복 %d)",
		state.damageText,
		state.attack,
		CombatRules.statLabels[state.damageStat or "str"] or "힘",
		math.floor(state.hitChance * 100 + 0.5),
		math.floor((state.critChance or 0) * 100 + 0.5),
		state.defense or 0,
		math.floor((state.armorReduction or 0) * 100 + 0.5),
		state.maxHp,
		state.maxMp,
		state.mpRegen
	)
end)

stateRequestRemote:FireServer()

---------------------------------------------------------------------
-- 열기/닫기 (C 키 + 버튼)
---------------------------------------------------------------------
local function togglePanel()
	panel.Visible = not panel.Visible
end

local button = make("TextButton", {
	Size = UDim2.new(0, 140, 0, 44),
	Position = UDim2.new(1, -440, 1, -60),
	BackgroundColor3 = Color3.fromRGB(60, 60, 75),
	BorderSizePixel = 0,
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBold,
	TextSize = 15,
	Text = "능력치 (C)",
}, gui)
button.MouseButton1Click:Connect(togglePanel)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.C then
		togglePanel()
	end
end)
