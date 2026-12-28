-- Script | 위치: ServerScriptService > Mounts
-- 탈것: 인벤토리에 탈것 아이템(ItemData type "mount", 예: 준마 고삐)이 있으면 Z 키·모바일 「騎」·인벤토리 클릭으로 타고 내린다.
--   타면 말 모델(MountLooks)을 HumanoidRootPart에 붙이고, HipHeight를 안장 높이로 올려 말 다리가 땅을 딛게 한다.
--   이동 속도 +16, 말 위 질주(Shift) +8 (GameServer.applyBuffEffects). 보법·이단 점프도 말 위에서 쓴다 (Movement).
--   물에 들어가면 내린다 (MountClient가 헤엄 상태를 보고 MountToggle).
--   타는 동안 무기는 등에 비스듬히 멘다 (GameServer.applyVisuals가 "Mounted" 속성을 본다).
--   공격·스킬을 쓰거나(GameServer.lockMovement) 맞으면 내린다. 최근 5초 안에 맞았으면 탈 수 없다.
--   캐릭터 속성 "Mounted" = 스킨 id → 모든 클라이언트(MountClient)가 탄 자세와 말 달리기 동작을 그린다.
--   외형 변경권(ItemData type "mountskin", 보따리): data.mountSkins = { [외형] = 끝나는 시각(os.time) }, data.mountLook = 마지막에 쓴 외형.
--   타면 기간이 남은 외형으로 그린다 (빠르기는 탄 탈것 그대로: 캐릭터 속성 "MountSpeed"). 기간이 끝나면 남은 다른 외형, 없으면 원래 모습.
--   외형 고르기(V 키 / 모바일 「外」, MountClient): MountLook(외형 id, 빈 문자열이면 원래 모습 = data.mountLookOff)
-- 원격: MountToggle (C→S), MountLook (C→S)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local ItemData = require(ReplicatedStorage:WaitForChild("ItemData"))
local MountLooks = require(ReplicatedStorage:WaitForChild("MountLooks"))
local Api = require(script.Parent:WaitForChild("ServerApi")).waitReady()

local HURT_LOCK = 5
local TOGGLE_COOLDOWN = 1.2

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local toggleRemote = remotes:FindFirstChild("MountToggle")
if not toggleRemote then
	toggleRemote = Instance.new("RemoteEvent")
	toggleRemote.Name = "MountToggle"
	toggleRemote.Parent = remotes
end

local lookRemote = remotes:FindFirstChild("MountLook")
if not lookRemote then
	lookRemote = Instance.new("RemoteEvent")
	lookRemote.Name = "MountLook"
	lookRemote.Parent = remotes
end

local lastHurt, lastToggle = {}, {}

local function parts(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return char, hum, root
	end
	return nil
end

-- 탈 탈것: 인벤토리에서 고른 것(data.mountChoice = 아이템 id)이 있으면 그것,
-- 없으면 가진 것 중 지금 레벨로 탈 수 있는 가장 좋은 것 (없으면 아무거나 하나 → 레벨 안내)
local function ownedMount(data)
	local best, any
	for _, it in ipairs(data.inventory) do
		local def = ItemData.items[it.id]
		if def and def.type == "mount" then
			if it.id == data.mountChoice then
				return def
			end
			any = any or def
			if (data.level or 1) >= (def.level or 1) and (not best or (def.speed or 16) > (best.speed or 16)) then
				best = def
			end
		end
	end
	return best or any
end

-- 지금 쓸 외형 (기간이 남은 것). 마지막에 쓴 것을 먼저, 끝났으면 가장 오래 남은 것. 끝난 외형은 지운다
local function activeLook(data)
	local skins = data.mountSkins
	if type(skins) ~= "table" or data.mountLookOff then
		return nil
	end
	local now = os.time()
	local best, bestT
	for skin, t in pairs(skins) do
		if type(t) ~= "number" or t <= now or not MountLooks.SKINS[skin] then
			skins[skin] = nil
		elseif not bestT or t > bestT then
			best, bestT = skin, t
		end
	end
	if data.mountLook and skins[data.mountLook] then
		return data.mountLook
	end
	return best
end

-- 땅에서 먼지가 피어오른다 (타고 내릴 때)
local function puff(pos)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(1, 1, 1)
	p.CFrame = CFrame.new(pos)
	p.Parent = workspace
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(190, 172, 140))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 4) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.6, 1)
	e.Speed = NumberRange.new(3, 6)
	e.SpreadAngle = Vector2.new(180, 20)
	e.Rate = 0
	e.Parent = p
	e:Emit(14)
	Debris:AddItem(p, 1.5)
end

local function dismount(player, why)
	local char, hum, root = player.Character, nil, nil
	if not char or not char:GetAttribute("Mounted") then
		return
	end
	hum = char:FindFirstChildOfClass("Humanoid")
	root = char:FindFirstChild("HumanoidRootPart")
	local m = char:FindFirstChild("Mount")
	if m then
		m:Destroy()
	end
	if root then
		local j = root:FindFirstChild("MountRoot")
		if j then
			j:Destroy()
		end
	end
	char:SetAttribute("Mounted", nil)
	char:SetAttribute("MountSpeed", nil)
	char:SetAttribute("MountItem", nil)
	if Api.refreshVisuals then
		Api.refreshVisuals(player) -- 등에 멘 무기를 다시 손에
	end
	if hum then
		local base = hum:GetAttribute("BaseHipHeight")
		if base then
			hum.HipHeight = base
		end
		if root and hum.Health > 0 then
			puff(root.Position - Vector3.new(0, hum.HipHeight + root.Size.Y / 2, 0))
		end
	end
	Api.refreshMove(player)
	if why then
		Api.notify(player, why)
	end
end

local function mount(player)
	local data = Api.getData(player)
	local char, hum, root = parts(player)
	if not (data and char) then
		return
	end
	local def = ownedMount(data)
	if not def then
		Api.notify(player, "탈것이 없습니다. 서쪽 저잣거리 만물상 왕노인에게서 「준마 고삐」(Lv.5)를 살 수 있습니다.")
		return
	end
	if def.level and (data.level or 1) < def.level then
		Api.notify(player, string.format("Lv.%d부터 탈 수 있습니다.", def.level))
		return
	end
	if lastHurt[player] and os.clock() - lastHurt[player] < HURT_LOCK then
		Api.notify(player, "싸우는 중에는 탈것을 부를 수 없습니다.")
		return
	end
	if hum.Sit or hum:GetState() == Enum.HumanoidStateType.Swimming then
		return
	end

	if hum:GetAttribute("BaseHipHeight") == nil then
		hum:SetAttribute("BaseHipHeight", hum.HipHeight)
	end
	local base = hum:GetAttribute("BaseHipHeight")
	local r15 = hum.RigType == Enum.HumanoidRigType.R15
	-- R15: 엉덩이(HumanoidRootPart 아래) 높이 = HipHeight / R6: 다리 2스터드가 더해진다
	hum.HipHeight = r15 and MountLooks.SADDLE or (MountLooks.SADDLE - 2)

	local look = activeLook(data) or def.mount
	local model = MountLooks.build(look)
	local body = model.PrimaryPart
	-- 안장(원점)을 HumanoidRootPart 바닥(엉덩이)에 맞춘다
	local saddle = CFrame.new(0, -root.Size.Y / 2, 0.15)
	local bodyOffset = body.CFrame -- 안장 기준 몸통 자리 (만든 직후 = 원점 기준)
	model:PivotTo(root.CFrame * saddle) -- 붙이기 전에 제자리로 (용접은 상대 위치를 지킨다)
	local j = Instance.new("Motor6D")
	j.Name = "MountRoot"
	j.Part0 = root
	j.Part1 = body
	j.C0 = saddle
	j.C1 = bodyOffset:Inverse()
	j.Parent = root
	model.Parent = char
	char:SetAttribute("Mounted", look)
	char:SetAttribute("MountSpeed", def.speed or 16) -- 외형이 바뀌어도 빠르기는 탄 탈것 것 (GameServer)
	char:SetAttribute("MountItem", def.mount)
	if Api.refreshVisuals then
		Api.refreshVisuals(player) -- 무기를 등에 멘다 (두 손은 고삐)
	end
	-- 땅 위로 올려 놓는다 (HipHeight가 늘어난 만큼)
	root.CFrame = root.CFrame + Vector3.new(0, math.max(0, hum.HipHeight - base), 0)
	puff(root.Position - Vector3.new(0, hum.HipHeight + root.Size.Y / 2, 0))
	Api.refreshMove(player)
end

-- uid: 인벤토리에서 누른 탈것 아이템 (없으면 Z 키·버튼 = 타기/내리기)
--   다른 탈것을 타고 있으면 내려서 고른 것으로 갈아탄다
toggleRemote.OnServerEvent:Connect(function(player, uid)
	local now = os.clock()
	if lastToggle[player] and now - lastToggle[player] < TOGGLE_COOLDOWN then
		return
	end
	lastToggle[player] = now
	local char = player.Character
	local data = Api.getData(player)
	if (type(uid) == "number" or type(uid) == "string") and data then
		for _, it in ipairs(data.inventory) do
			local def = ItemData.items[it.id]
			if it.uid == uid and def and def.type == "mount" then
				local riding = char and char:GetAttribute("Mounted")
				if riding and char:GetAttribute("MountItem") == def.mount then
					dismount(player)
					return
				end
				data.mountChoice = it.id
				if riding then
					dismount(player)
				end
				mount(player)
				return
			end
		end
	end
	if char and char:GetAttribute("Mounted") then
		dismount(player)
	else
		mount(player)
	end
end)

-- 외형 고르기: skin = 기간이 남은 외형 id, "" = 원래 모습. 타고 있으면 바로 바꿔 탄다
lookRemote.OnServerEvent:Connect(function(player, skin)
	local now = os.clock()
	if lastToggle[player] and now - lastToggle[player] < TOGGLE_COOLDOWN then
		return
	end
	local data = Api.getData(player)
	if not data or type(skin) ~= "string" then
		return
	end
	if skin == "" then
		data.mountLookOff = true
		Api.notify(player, "탈것을 원래 모습으로 탑니다.")
	else
		local t = type(data.mountSkins) == "table" and tonumber(data.mountSkins[skin])
		if not t or t <= os.time() then
			Api.notify(player, "기간이 남은 외형이 아닙니다.")
			return
		end
		data.mountLook = skin
		data.mountLookOff = nil
		Api.notify(player, string.format("탈것 외형 「%s」로 바꿨습니다.", ItemData.mountSkinName[skin] or skin))
	end
	lastToggle[player] = now
	local char = player.Character
	if char and char:GetAttribute("Mounted") then
		dismount(player)
		mount(player)
	end
	Api.pushState(player)
end)

Api.dismount = function(player, why)
	dismount(player, why)
end

-- 외형 변경권 쓰기 (가방에서 누르면 GameServer가 부른다): 한 장 쓰고 그 외형 기간을 늘린다. 타고 있으면 바로 바꿔 탄다
Api.useMountSkin = function(player, data, item)
	local def = ItemData.items[item.id]
	if not (def and def.type == "mountskin" and MountLooks.SKINS[def.skin]) then
		return false
	end
	if type(data.mountSkins) ~= "table" then
		data.mountSkins = {}
	end
	local now = os.time()
	local from = math.max(tonumber(data.mountSkins[def.skin]) or 0, now)
	data.mountSkins[def.skin] = from + def.days * 86400
	data.mountLook = def.skin
	data.mountLookOff = nil
	item.count = (item.count or 1) - 1
	if item.count <= 0 then
		Api.removeItem(data, item.uid)
	end
	local left = data.mountSkins[def.skin] - now
	Api.notify(player, string.format("탈것 외형 「%s」 적용! 남은 기간 %d일 %d시간 (빠르기는 그대로)", ItemData.mountSkinName[def.skin] or def.skin, left // 86400, (left % 86400) // 3600))
	local char = player.Character
	if char and char:GetAttribute("Mounted") then
		dismount(player)
		mount(player)
	end
	Api.pushState(player)
	return true
end

---------------------------------------------------------------------
-- 맞으면 내린다 / 탈 수 없게 잠깐 막는다
---------------------------------------------------------------------
local function watch(player, char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then
		return
	end
	local last = hum.Health
	hum.HealthChanged:Connect(function(h)
		if h < last - 0.5 then
			lastHurt[player] = os.clock()
			if char:GetAttribute("Mounted") and h > 0 then
				dismount(player, "공격을 받아 탈것에서 내렸습니다.")
			end
		end
		last = h
	end)
end
local function onPlayer(player)
	player.CharacterAdded:Connect(function(c)
		watch(player, c)
	end)
	if player.Character then
		task.spawn(watch, player, player.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in ipairs(Players:GetPlayers()) do
	onPlayer(p)
end
Players.PlayerRemoving:Connect(function(p)
	lastHurt[p] = nil
	lastToggle[p] = nil
end)
