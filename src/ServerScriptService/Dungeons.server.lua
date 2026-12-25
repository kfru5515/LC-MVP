-- Script | 위치: ServerScriptService > Dungeons
-- 던전 드나들기 (ReplicatedStorage.Dungeons, 지형·장식은 workspace.World.Dungeons.<id>)
--   들어가기 : 바깥 굴 입구 "DungeonGate" → 맵 밖 던전 안 "DungeonSpawn" (플레이어 속성 InDungeon = id)
--   나오기   : 입구 방 "DungeonExit" 또는 보스 방 "BossExit" 빛기둥 → 바깥 "GateOut"
--   주문서·죽음 등으로 던전 밖으로 나가면 InDungeon을 지운다 (1초마다 좌표로 확인)
--   ReplicatedStorage 속성 DG_<id>_Gate = 바깥 입구 위치 (클라이언트 지도·의뢰 거리 계산용)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dungeons = require(ReplicatedStorage:WaitForChild("Dungeons"))
local MonsterData = require(ReplicatedStorage:WaitForChild("MonsterData"))
local Api = require(script.Parent:WaitForChild("ServerApi")).waitReady()

local world = workspace:WaitForChild("World")
local root = world:WaitForChild("Dungeons", 30)
if not root then
	warn("[Dungeons] workspace.World.Dungeons 가 없습니다 (tools/_Dungeons.lua 로 지으세요)")
	return
end

local function teleport(player, cf)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return false
	end
	pcall(function()
		player:RequestStreamAroundAsync(cf.Position, 5)
	end)
	char:PivotTo(cf + Vector3.new(0, 3, 0))
	return true
end

local function prompt(parent, action, object, hold, dist)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = object or ""
	p.HoldDuration = hold or 0
	p.MaxActivationDistance = dist or 10
	p.RequiresLineOfSight = false
	p.Parent = parent
	return p
end

for _, d in ipairs(Dungeons.list) do
	local f = root:WaitForChild(d.id, 30)
	local interior = f and f:WaitForChild("Interior", 30)
	local gate = f and f:WaitForChild("Gate", 30)
	if not (interior and gate) then
		warn("[Dungeons] 던전이 지어지지 않았습니다:", d.id)
		continue
	end
	local spawnCF = interior:WaitForChild("DungeonSpawn").CFrame
	local outCF = gate:WaitForChild("GateOut").CFrame
	ReplicatedStorage:SetAttribute("DG_" .. d.id .. "_Gate", outCF.Position)
	ReplicatedStorage:SetAttribute("DG_" .. d.id .. "_Name", d.name)
	local boss = MonsterData[d.boss]
	local label = string.format("%s (%s) · Lv.%d~%d", d.name, d.han, d.band[1], d.band[2])

	prompt(gate:WaitForChild("DungeonGate"), "들어가기", label, 0.5, 12).Triggered:Connect(function(player)
		local data = Api.getData(player)
		if teleport(player, spawnCF) then
			player:SetAttribute("InDungeon", d.id)
			Api.notify(player, string.format("%s에 들어섰습니다. 가장 깊은 곳에 %s이(가) 도사리고 있습니다.", d.name, boss and boss.name or "무언가"))
			if data and data.level < d.band[1] - 2 then
				Api.notify(player, string.format("권장 레벨은 Lv.%d 이상입니다. 조심하십시오.", d.band[1]))
			end
		end
	end)
	local function leave(player)
		if teleport(player, outCF) then
			player:SetAttribute("InDungeon", nil)
		end
	end
	prompt(interior:WaitForChild("DungeonExit"), "밖으로 나가기", d.name, 0.3, 12).Triggered:Connect(leave)
	prompt(interior:WaitForChild("BossExit"), "밖으로 나가기", d.name .. " 지름길", 0.3, 12).Triggered:Connect(leave)
end

-- 던전 밖으로 나갔으면 (귀환 주문서·죽음·순간이동) 표시를 지운다
task.spawn(function()
	while true do
		task.wait(1)
		for _, player in ipairs(Players:GetPlayers()) do
			local cur = player:GetAttribute("InDungeon")
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local d = hrp and Dungeons.at(hrp.Position)
			if (d and d.id or nil) ~= cur then
				player:SetAttribute("InDungeon", d and d.id or nil)
			end
		end
	end
end)
