-- Script | 위치: ServerScriptService > Npcs
-- 마을 NPC 생성 (WorldConfig.npcs 목록). 대화는 ProximityPrompt(PC: E 키 / 모바일: 화면 버튼)로 시작한다.
-- NPC는 고정된 파트 몇 개로만 만들어서 서버/클라이언트 부담이 거의 없다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local npcOpenRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("NpcOpen")

-- NPC와 대화했을 때 다른 서버 스크립트(의뢰 등)에 알리는 신호: (player, npcId)
local ServerStorage = game:GetService("ServerStorage")
local talkedEvent = ServerStorage:FindFirstChild("NpcTalked")
if not talkedEvent then
	talkedEvent = Instance.new("BindableEvent")
	talkedEvent.Name = "NpcTalked"
	talkedEvent.Parent = ServerStorage
end

local folder = Instance.new("Folder")
folder.Name = "NPCs"
folder.Parent = workspace

local center = WorldConfig.townCenter

local function groundHeight(x, z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder }
	local hit = workspace:Raycast(Vector3.new(x, center.Y + 100, z), Vector3.new(0, -300, 0), params)
	return hit and hit.Position.Y or center.Y
end

local function part(model, name, size, color, cframe, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = name ~= "Head" -- 몸통은 통과 못 하게, 머리는 제외
	p.CastShadow = false
	if shape then
		p.Shape = shape
	end
	p.CFrame = cframe
	p.Parent = model
	return p
end

for _, def in ipairs(WorldConfig.npcs) do
	if def.hq then
		continue -- 본거지 장문인은 Hq 스크립트가 본거지 안에 세운다
	end
	local x, z = center.X + def.offset.X, center.Z + def.offset.Z
	local y = groundHeight(x, z)

	-- 마을 중앙을 바라보게 세운다
	local base = CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(center.X, y, center.Z))

	local model = Instance.new("Model")
	model.Name = def.id

	local skin = Color3.fromRGB(235, 200, 165)
	local pants = Color3.fromRGB(60, 55, 70)

	part(model, "Legs", Vector3.new(1.6, 2.2, 1), pants, base * CFrame.new(0, 1.1, 0))
	local torso = part(model, "Torso", Vector3.new(2, 2.2, 1.2), def.color, base * CFrame.new(0, 3.3, 0))
	part(model, "Arms", Vector3.new(3, 0.8, 0.8), def.color, base * CFrame.new(0, 3.9, 0))
	part(model, "Head", Vector3.new(1.4, 1.4, 1.4), skin, base * CFrame.new(0, 5.1, 0), Enum.PartType.Ball)

	model.PrimaryPart = torso

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(0, 200, 0, 40)
	gui.StudsOffset = Vector3.new(0, 4.4, 0)
	gui.MaxDistance = 70
	gui.AlwaysOnTop = false
	gui.Adornee = model:FindFirstChild("Head")
	gui.Parent = gui.Adornee or model -- 머리에 붙여야 스트리밍으로 빠졌을 때 원점에 뜨지 않는다

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = (def.icon or "") .. " " .. def.name
	label.TextColor3 = Color3.fromRGB(255, 235, 150)
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.GothamBold
	label.TextSize = 15
	label.Parent = gui

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "대화"
	prompt.ObjectText = def.name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = torso
	prompt.Triggered:Connect(function(player)
		npcOpenRemote:FireClient(player, def.id)
		talkedEvent:Fire(player, def.id)
	end)

	model.Parent = folder
end
