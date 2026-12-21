-- Script | 위치: ServerScriptService > Npcs
-- 마을 NPC 생성 (WorldConfig.npcs 목록). 대화는 ProximityPrompt(PC: E 키 / 모바일: 화면 버튼)로 시작한다.
-- 외형은 NpcLooks(직업별 옷차림·머리·소품)가 고정 파트로 조립한다. 물리 계산이 없어 부담이 적다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local NpcLooks = require(ReplicatedStorage:WaitForChild("NpcLooks"))
local npcOpenRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("NpcOpen")

-- NPC와 대화했을 때 다른 서버 스크립트(의뢰 등)에 알리는 신호: (player, npcId)
local ServerStorage = game:GetService("ServerStorage")
local talkedEvent = ServerStorage:FindFirstChild("NpcTalked")
if not talkedEvent then
	talkedEvent = Instance.new("BindableEvent")
	talkedEvent.Name = "NpcTalked"
	talkedEvent.Parent = ServerStorage
end

-- 장문인(Hq)과 같은 폴더를 쓴다 (따로 만들면 NPCs 폴더가 둘이 되어 NpcIdle이 한쪽만 움직였다)
local folder = workspace:FindFirstChild("NPCs") or Instance.new("Folder")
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

	local style = NpcLooks.STYLES[def.id] or { robe = def.color }
	local torso = NpcLooks.build(model, base, style, "stand")
	model.PrimaryPart = torso

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(0, 200, 0, 40)
	gui.StudsOffset = Vector3.new(0, 1.9, 0)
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
