-- Script | 위치: ServerScriptService > MonsterSpawner
-- 몬스터 생성 / 간단한 추적·공격 AI / 사망 처리 / 리스폰
--
-- 스폰 포인트: Workspace > SpawnPoints 폴더 안의 Part에 Attribute "Monster" (예: "slime")를 지정.
-- SpawnPoints 폴더가 없으면 테스트용 포인트를 자동으로 만든다. (마을에서 100 스터드 이상 떨어진 곳)
-- 몬스터는 Anchored 큐브이고, AI가 CFrame으로 직접 이동시킨다. (Humanoid는 체력 관리 용도)
-- 안전지대 안의 플레이어는 공격 대상에서 제외하고, 몬스터도 안전지대로 들어오지 않는다.
-- 본거지 호법 무사: 대전(World > HqInteriors) 인장석 둘레에 스폰 포인트를 만든다 (Attribute "HqId").
--   그 본거지를 점령한 문파의 문파원은 공격하지 않는다 (ReplicatedStorage.HqState <id>_owner).
-- 밤 몬스터: 밤(GameClock.night > 0.7)이 되면 사냥터 둘레의 NightSpawnPoints에 흑풍랑·원귀가 나오고,
--   날이 밝으면 사라진다. 쓰러뜨리면 그 자리는 NIGHT_RESPAWN초 뒤에 다시 나온다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local MonsterData = require(ReplicatedStorage:WaitForChild("MonsterData"))
local CombatRules = require(ReplicatedStorage:WaitForChild("CombatRules"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local killedEvent = ServerStorage:WaitForChild("MonsterKilled")
local CombatFx = require(script.Parent:WaitForChild("CombatFx"))
local MonsterLooks = require(script.Parent:WaitForChild("MonsterLooks"))
local Api = require(script.Parent:WaitForChild("ServerApi")) -- 문파 확인용 (Api.ready 뒤에만 쓴다)

local LEASH_RANGE = 70 -- 스폰 위치에서 이만큼 벗어나면 싸움을 접고 돌아간다 (돌아가는 동안은 반응하지 않고, 돌아가면 체력이 다 찬다)
local CHASE_KEEP = 1.6 -- 한번 노린 대상은 인식 범위의 이 배수까지 계속 쫓는다 (경계에서 멈칫거리지 않게)
local PROVOKE_TIME = 8 -- 맞으면 이 시간 동안 때린 플레이어를 인식 범위와 상관없이 쫓는다 (원거리 공격에 멍하니 맞지 않게)
local PROVOKE_RANGE = 90
local EVADE_SPEED = 1.6 -- 복귀할 때 속도 배율
local TICK = 0.15 -- AI 갱신 주기 (전체 몬스터를 한 루프에서 처리)
local ACTIVE_RANGE = 160 -- 플레이어가 이 거리 안에 없고 제자리에 있는 몬스터는 AI를 건너뛴다
local WANDER_RADIUS = 16 -- 할 일이 없을 때 스폰 자리 둘레를 이만큼 어슬렁거린다
local WANDER_SPEED = 0.35 -- 어슬렁거릴 때 속도 배율
local NIGHT_RESPAWN = 75 -- 밤 몬스터가 쓰러진 뒤 다시 나오기까지 (초)
-- 박진감: 공격 예비 동작(붉게 번쩍이며 치켜듦) 뒤에 맞힌다. 그 사이 사거리 + DODGE_SLACK 밖으로 빠지면 회피
local WINDUP = 0.35
local WINDUP_BIG = 0.55 -- 큰 몬스터(크기 5 이상)는 더 길게 치켜든다
local DODGE_SLACK = 2.5
local AGGRO_BURST = 1.5 -- 처음 노린 뒤 1.2초 동안 달려드는 속도 배율

local monstersFolder = Instance.new("Folder")
monstersFolder.Name = "Monsters"
monstersFolder.Parent = workspace

---------------------------------------------------------------------
-- 스폰 포인트 (없으면 테스트용 생성)
---------------------------------------------------------------------
local spawnFolder = workspace:FindFirstChild("SpawnPoints")
if not spawnFolder then
	spawnFolder = Instance.new("Folder")
	spawnFolder.Name = "SpawnPoints"
	spawnFolder.Parent = workspace

	local defaults = {
		{ "slime", Vector3.new(100, 1, 0) },
		{ "slime", Vector3.new(110, 1, 25) },
		{ "slime", Vector3.new(110, 1, -25) },
		{ "goblin", Vector3.new(-140, 1, 15) },
		{ "goblin", Vector3.new(-150, 1, -25) },
		{ "orc", Vector3.new(0, 1, -220) },
	}
	for _, d in ipairs(defaults) do
		local p = Instance.new("Part")
		p.Name = "SpawnPoint"
		p.Size = Vector3.new(2, 1, 2)
		p.Position = d[2]
		p.Anchored = true
		p.CanCollide = false
		p.Transparency = 0.8
		p:SetAttribute("Monster", d[1])
		p.Parent = spawnFolder
	end
end

---------------------------------------------------------------------
-- 유틸
---------------------------------------------------------------------
-- 땅 높이: 지형과 건물(World)만 본다 (플레이어·몬스터 위에 올라타지 않게)
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
-- up: 얼마나 위에서 내려다볼지 (지붕 있는 대전 안에서는 낮게 잡아야 지붕에 올라타지 않는다)
local function groundHeightAt(position, up)
	groundParams.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("World") }
	up = up or 60
	local result = workspace:Raycast(position + Vector3.new(0, up, 0), Vector3.new(0, -(up + 140), 0), groundParams)
	return result and result.Position.Y or position.Y
end

-- 매 틱마다 한 번만 만드는 플레이어 스냅샷 (몬스터마다 다시 조회하지 않기 위함)
local snapshot = {}

local function takeSnapshot()
	table.clear(snapshot)
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 then
			table.insert(snapshot, {
				char = char,
				root = root,
				player = player,
				pos = root.Position,
				safe = WorldConfig.isInSafeZone(root.Position),
			})
		end
	end
end

-- 본거지를 점령한 문파의 문파원인가 (호법 무사가 공격하지 않는다)
local function isHqOwner(player, hqId)
	local hqState = ReplicatedStorage:FindFirstChild("HqState") -- Hq 스크립트가 만든다
	local owner = hqState and hqState:GetAttribute(hqId .. "_owner")
	if not owner or owner == "" or not Api.ready then
		return false
	end
	local data = Api.getData(player)
	return data ~= nil and data.clan == owner
end

-- 안전지대 밖에 있는 가장 가까운 플레이어 (hqId: 호법 무사면 점령 문파원은 건너뛴다)
local function nearestPlayer(position, range, hqId)
	local best, bestDist = nil, range
	for _, p in ipairs(snapshot) do
		if not p.safe and not (hqId and isHqOwner(p.player, hqId)) then
			local dist = (p.pos - position).Magnitude
			if dist < bestDist then
				best, bestDist = p, dist
			end
		end
	end
	return best, bestDist
end

-- 가장 가까운 플레이어(안전지대 포함)까지의 거리
local function nearestAny(position)
	local best = math.huge
	for _, p in ipairs(snapshot) do
		local d = (p.pos - position).Magnitude
		if d < best then
			best = d
		end
	end
	return best
end

-- 수평으로 목표를 향해 이동 (안전지대 안으로는 들어가지 않음)
-- 매 프레임(Heartbeat) 조금씩 움직여 부드럽게 보이게 한다. 땅 높이는 AI 틱마다 갱신한 값(m.groundY)으로 따라간다.
-- 옮길 위치(CFrame)만 돌려주고, 실제 이동은 Heartbeat에서 모든 몬스터를 BulkMoveTo 한 번으로 처리한다.
local function stepToward(m, dt)
	local root, goal = m.root, m.goal
	local pos = root.Position
	local flat = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z)
	local dist = flat.Magnitude - (m.stopDist or 0)
	if dist < 0.05 then
		return nil
	end
	local dir = flat.Unit
	local newPos = pos + dir * math.min(m.speed * dt, dist)
	-- 안전지대 안으로는 들어가지 않는다 (밀려서 이미 안에 들어와 있으면 빠져나가는 건 허용 — 예전엔 갇혀 굳었다)
	if WorldConfig.isInSafeZone(newPos) and not WorldConfig.isInSafeZone(pos) then
		return nil
	end
	local targetY = (m.groundY or (pos.Y - root.Size.Y / 2)) + root.Size.Y / 2
	local y = pos.Y + (targetY - pos.Y) * math.min(1, dt * 10)
	newPos = Vector3.new(newPos.X, y, newPos.Z)
	return CFrame.lookAt(newPos, newPos + dir)
end

local function createMonster(id, position)
	local def = MonsterData[id]

	local model = Instance.new("Model")
	model.Name = def.name

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(def.size, def.size, def.size)
	root.Color = def.color
	root.Material = Enum.Material.SmoothPlastic
	root.Anchored = true
	root.Position = position
	root.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("MonsterId", id)
	-- 짐승·사람 모양 외형 (히트박스는 투명해진다). 실패하면 예전처럼 색 상자로 남는다
	MonsterLooks.build(model, root, id, def)

	local hum = Instance.new("Humanoid")
	hum.MaxHealth = def.hp
	hum.Health = def.hp
	hum.RequiresNeck = false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.Parent = model

	-- 머리 위 이름판: 등급 색 이름 + 금테 HP 바 (가까이 있을 때만 보인다)
	local tier = def.drops and def.drops[1] and def.drops[1].weaponTier or 1
	local nameColor = tier >= 3 and Color3.fromRGB(255, 146, 112) or tier == 2 and Color3.fromRGB(246, 214, 130) or Color3.fromRGB(236, 230, 214)
	local gui = Instance.new("BillboardGui")
	gui.Name = "NamePlate"
	gui.Size = UDim2.new(0, 130, 0, 34)
	gui.StudsOffset = Vector3.new(0, def.size / 2 + 1.6, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 150
	gui.LightInfluence = 0
	gui.Adornee = root
	-- 모델이 아니라 파트에 붙인다: 스트리밍으로 파트가 빠지면 모델에 남은 이름판이 원점(시작 광장)에 떠 보였다
	gui.Parent = root

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 0, 18)
	label.BackgroundTransparency = 1
	label.TextColor3 = nameColor
	label.TextStrokeColor3 = Color3.fromRGB(10, 6, 4)
	label.TextStrokeTransparency = 0.2
	label.Font = Enum.Font.GothamBold
	label.TextSize = 14
	label.Text = def.name
	label.Parent = gui

	local bar = Instance.new("Frame")
	bar.Name = "HpBar"
	bar.Size = UDim2.new(0.8, 0, 0, 9)
	bar.Position = UDim2.new(0.1, 0, 0, 21)
	bar.BackgroundColor3 = Color3.fromRGB(18, 12, 10)
	bar.BackgroundTransparency = 0.1
	bar.BorderSizePixel = 0
	bar.Parent = gui
	Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 4)
	local edge = Instance.new("UIStroke")
	edge.Color = Color3.fromRGB(150, 116, 60)
	edge.Thickness = 1
	edge.Parent = bar
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(206, 44, 38)
	fill.BorderSizePixel = 0
	fill.Parent = bar
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 4)
	local shine = Instance.new("UIGradient")
	shine.Rotation = 90
	shine.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 130, 130))
	shine.Parent = fill
	local hpText = Instance.new("TextLabel")
	hpText.Size = UDim2.new(1, 0, 1, 0)
	hpText.BackgroundTransparency = 1
	hpText.TextColor3 = Color3.new(1, 1, 1)
	hpText.TextStrokeTransparency = 0.3
	hpText.Font = Enum.Font.GothamBold
	hpText.TextSize = 9
	hpText.ZIndex = 2
	hpText.Parent = bar

	local function refresh()
		local r = math.clamp(hum.Health / def.hp, 0, 1)
		fill.Size = UDim2.new(r, 0, 1, 0)
		fill.BackgroundColor3 = r > 0.5 and Color3.fromRGB(206, 44, 38) or r > 0.25 and Color3.fromRGB(222, 110, 36) or Color3.fromRGB(150, 24, 24)
		hpText.Text = string.format("%d / %d", math.max(0, math.ceil(hum.Health)), def.hp)
	end
	refresh()
	hum.HealthChanged:Connect(refresh)

	model.Parent = monstersFolder

	return model, hum, root
end

---------------------------------------------------------------------
-- 스폰 + AI (몬스터마다 스레드를 만들지 않고 하나의 루프에서 모두 처리한다)
---------------------------------------------------------------------
local active = {} -- [model] = { def, root, home, lastAttack }

local function spawnMonster(spawnPoint)
	local id = spawnPoint:GetAttribute("Monster")
	local def = MonsterData[id]
	if not def then
		warn("[MonsterSpawner] 알 수 없는 몬스터 id:", id)
		return
	end

	local hqId = spawnPoint:GetAttribute("HqId")
	local rayUp = hqId and 6 or nil -- 대전 안: 지붕 아래에서 바닥을 찾는다
	local groundY = groundHeightAt(spawnPoint.Position, rayUp)
	local home = Vector3.new(spawnPoint.Position.X, groundY + def.size / 2, spawnPoint.Position.Z)
	local model, hum, root = createMonster(id, home)
	if hqId then
		model:SetAttribute("HqId", hqId)
	end

	-- 처음 어슬렁거리는 때를 몬스터마다 다르게 (한꺼번에 움직이지 않게)
	active[model] = { def = def, root = root, home = home, lastAttack = 0, nextWander = os.clock() + math.random() * 6, hqId = hqId, rayUp = rayUp }

	-- 맞으면 때린 플레이어를 기억한다 (GameServer가 TakeDamage 직전에 LastHitBy를 적는다)
	local lastHealth = hum.Health
	hum.HealthChanged:Connect(function(h)
		local m = active[model]
		if m and h < lastHealth and not m.evading then
			local attacker = Players:GetPlayerByUserId(model:GetAttribute("LastHitBy") or 0)
			if attacker then
				m.provoker, m.provokeUntil = attacker, os.clock() + PROVOKE_TIME
			end
		end
		lastHealth = h
	end)

	hum.Died:Connect(function()
		active[model] = nil
		killedEvent:Fire(model:GetAttribute("LastHitBy"), id, Vector3.new(root.Position.X, root.Position.Y - def.size / 2, root.Position.Z))
		task.delay(2, function()
			model:Destroy()
		end)
		if spawnPoint:GetAttribute("Night") then
			-- 밤 몬스터는 아래 밤 루프가 다시 불러낸다 (밤일 때만)
			spawnPoint:SetAttribute("ReadyAt", os.clock() + NIGHT_RESPAWN)
			return
		end
		task.delay(def.respawn, function()
			if spawnPoint.Parent then
				spawnMonster(spawnPoint)
			end
		end)
	end)
	return model
end

for _, spawnPoint in ipairs(spawnFolder:GetChildren()) do
	if spawnPoint:IsA("BasePart") then
		spawnMonster(spawnPoint)
	end
end

-- 본거지 호법 무사: 인장석 앞 반원으로 선다 (실행할 때 만든다, 저장하지 않음)
task.spawn(function()
	local world = workspace:WaitForChild("World", 30)
	local interiors = world and world:WaitForChild("HqInteriors", 30)
	if not interiors then
		return
	end
	local guardFolder = Instance.new("Folder")
	guardFolder.Name = "HqGuardPoints"
	guardFolder.Parent = workspace
	local spots = (WorldConfig.hq and WorldConfig.hq.guardSpots) or { Vector3.new(-16, 0, -16), Vector3.new(16, 0, -16), Vector3.new(0, 0, -34) }
	for _, inside in ipairs(interiors:GetChildren()) do
		local seal = inside:FindFirstChild("HqSeal")
		local hqSpawn = inside:FindFirstChild("HqSpawn")
		if seal and hqSpawn then
			for _, off in ipairs(spots) do
				local p = Instance.new("Part")
				p.Name = "HqGuardPoint"
				p.Size = Vector3.new(2, 1, 2)
				p.Position = Vector3.new(seal.Position.X + off.X, hqSpawn.Position.Y + 2, seal.Position.Z + off.Z) -- 대전 입구(-Z) 쪽을 막아 선다
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
				p.Transparency = 1
				p:SetAttribute("Monster", "hq_guard")
				p:SetAttribute("HqId", inside.Name)
				p.Parent = guardFolder
				spawnMonster(p)
			end
		end
	end
end)

-- 밤 몬스터: 사냥터마다 둘레에 자리를 만들고, 밤에만 불러낸다
task.spawn(function()
	local GameClock = require(ReplicatedStorage:WaitForChild("GameClock"))
	local WorldMap = require(ReplicatedStorage:WaitForChild("WorldMap"))
	local folder = Instance.new("Folder")
	folder.Name = "NightSpawnPoints"
	folder.Parent = workspace
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("World") }
	local points = {}
	for _, r in ipairs(WorldMap.regions) do
		local h = r.hunt and r.hunt[1]
		if h then
			-- 그 사냥터 첫 몬스터가 강하면 원귀(1마리), 아니면 흑풍랑(2마리)
			local first = MonsterData[h.monsters[1]]
			local id = (first and first.exp >= 150) and "wraith" or "night_wolf"
			local count = id == "night_wolf" and 2 or 1
			for k = 1, count do
				local a = k / count * math.pi * 2 + #points * 0.7
				local x, z = h.at.X + math.cos(a) * 28, h.at.Z + math.sin(a) * 28
				local hit = workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -800, 0), rp)
				local pos = Vector3.new(x, hit and hit.Position.Y or 0, z)
				if hit and hit.Material ~= Enum.Material.Water and not WorldConfig.isInSafeZone(pos) then
					local p = Instance.new("Part")
					p.Name = "NightPoint"
					p.Size = Vector3.new(2, 1, 2)
					p.Position = pos + Vector3.new(0, 1, 0)
					p.Anchored = true
					p.CanCollide = false
					p.CanQuery = false
					p.Transparency = 1
					p:SetAttribute("Monster", id)
					p:SetAttribute("Night", true)
					p:SetAttribute("Region", r.id)
					p.Parent = folder
					table.insert(points, { part = p })
				end
			end
		end
	end
	while true do
		local night = GameClock.night() > 0.7
		for _, pt in ipairs(points) do
			local alive = pt.model and pt.model.Parent and active[pt.model] ~= nil
			if night then
				if not alive and os.clock() >= (pt.part:GetAttribute("ReadyAt") or 0) then
					pt.model = spawnMonster(pt.part)
				end
			elseif alive then
				-- 날이 밝으면 안개처럼 흩어진다 (보상 없음)
				active[pt.model] = nil
				pt.model:Destroy()
				pt.model = nil
			end
		end
		task.wait(5)
	end
end)

-- 이동만 매 프레임 처리 (판단은 아래 AI 루프가 TICK마다)
game:GetService("RunService").Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local parts, cframes = {}, {}
	for model, m in pairs(active) do
		if m.goal and m.root.Parent then
			local cf = stepToward(m, dt)
			if cf then
				table.insert(parts, m.root)
				table.insert(cframes, cf)
			end
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

task.spawn(function()
	while true do
		task.wait(TICK)
		takeSnapshot()

		local now = os.clock()
		for model, m in pairs(active) do
			local def, root, home = m.def, m.root, m.home

			m.goal = nil

			-- 기절 중이면 아무것도 하지 않는다 (스킬로 설정되는 Stunned 속성)
			if model:GetAttribute("Stunned") then
				continue
			end

			local pos = root.Position
			local atHome = (pos - home).Magnitude < 0.5
			local nearDist = nearestAny(pos)

			-- 근처에 플레이어가 없고 제자리에 있으면 계산을 건너뛴다
			if atHome and nearDist > ACTIVE_RANGE then
				m.wander = nil
				continue
			end

			local speed = def.speed * (model:GetAttribute("SpeedMult") or 1) -- 감속 스킬
			local flatHome = Vector3.new(pos.X - home.X, 0, pos.Z - home.Z).Magnitude

			-- 너무 멀리 끌려왔다: 싸움을 접고 집까지 돌아간다 (도중에 다시 덤비며 경계에서 오락가락하지 않게)
			if not m.evading and flatHome > LEASH_RANGE then
				m.evading, m.aggro, m.provoker, m.chase, m.wander = true, nil, nil, nil, nil
				model:SetAttribute("Evading", true) -- 돌아가는 동안은 피해를 받지 않는다 (GameServer.dealDamage)
			end
			if m.evading then
				if flatHome < 3 then
					m.evading = nil
					model:SetAttribute("Evading", nil)
					local h = model:FindFirstChildOfClass("Humanoid")
					if h and h.Health > 0 then
						h.Health = h.MaxHealth
					end
				else
					m.goal, m.speed, m.stopDist = home, speed * EVADE_SPEED, 0
					m.groundY = groundHeightAt(pos, m.rayUp)
					continue
				end
			end

			-- 누구를 노릴까: 나를 때린 플레이어 > 쫓던 대상(조금 더 넓게) > 인식 범위 안 가장 가까운 플레이어
			local target, dist = nil, nil
			local function pick(player, range)
				for _, p in ipairs(snapshot) do
					if p.player == player and not p.safe and not (m.hqId and isHqOwner(p.player, m.hqId)) then
						local d = (p.pos - pos).Magnitude
						if d <= range then
							return p, d
						end
					end
				end
			end
			if m.provoker and now < (m.provokeUntil or 0) then
				target, dist = pick(m.provoker, PROVOKE_RANGE)
			end
			if not target and m.chase then
				target, dist = pick(m.chase, def.aggroRange * CHASE_KEEP)
			end
			if not target then
				target, dist = nearestPlayer(pos, def.aggroRange, m.hqId)
			end
			m.chase = target and target.player or nil
			-- 사거리는 수평 거리로 잰다 (비탈·점프로 높이가 달라도 붙어서 멀뚱히 서 있지 않게)
			local flatDist = target and Vector3.new(target.pos.X - pos.X, 0, target.pos.Z - pos.Z).Magnitude
			local inReach = target and flatDist <= def.attackRange and math.abs(target.pos.Y - pos.Y) <= def.size + 5

			if target then
				-- 처음 노렸을 때: 포효(클라이언트 연출 신호 "Roar") + 잠깐 빠르게 달려든다
				if not m.aggro then
					m.aggro = true
					m.burstUntil = now + 1.2
					model:SetAttribute("Roar", (model:GetAttribute("Roar") or 0) + 1)
				end
				if m.windupUntil and now < m.windupUntil then
					-- 공격 준비 중: 멈춰서 노려본다 (이때 보법으로 빠져나가면 피할 수 있다)
				elseif inReach then
					if now - m.lastAttack >= def.attackCooldown then
						m.lastAttack = now
						-- 예비 동작: "Windup" 신호 → 붉게 번쩍이며 치켜든다 → WINDUP초 뒤 아직 닿으면 맞힌다
						local windup = def.size >= 5 and WINDUP_BIG or WINDUP
						m.windupUntil = now + windup
						model:SetAttribute("WindupTime", windup)
						model:SetAttribute("Windup", (model:GetAttribute("Windup") or 0) + 1)
						local victimChar = target.char
						task.delay(windup, function()
							m.windupUntil = nil
							local selfHum = model:FindFirstChildOfClass("Humanoid")
							if not root.Parent or (selfHum and selfHum.Health <= 0) or model:GetAttribute("Stunned") then
								return
							end
							local tHum = victimChar:FindFirstChildOfClass("Humanoid")
							local tRoot = victimChar:FindFirstChild("HumanoidRootPart")
							if not (tHum and tRoot and tHum.Health > 0) then
								return
							end
							model:SetAttribute("Attack", (model:GetAttribute("Attack") or 0) + 1) -- 클라이언트 공격 동작 신호 (MonsterAnim)
							CombatFx.lunge(root, tRoot.Position)
							local off = tRoot.Position - root.Position
							if Vector3.new(off.X, 0, off.Z).Magnitude > def.attackRange + DODGE_SLACK or math.abs(off.Y) > def.size + 6 then
								CombatRules.showDamage(tRoot, "회피!", Color3.fromRGB(170, 230, 255))
								return
							end
							local damage = CombatRules.roll(def.attack[1], def.attack[2], def.attack[3])
							damage *= model:GetAttribute("DamageMult") or 1 -- 약화 스킬
							damage *= 1 - (victimChar:GetAttribute("DamageReduction") or 0) -- 방어구·방어 버프
							damage = math.max(1, math.floor(damage))
							tHum:TakeDamage(damage)
							CombatRules.showDamage(tRoot, tostring(damage), Color3.fromRGB(255, 90, 90))
							-- 플레이어는 번쩍이며 움찔
							CombatFx.hit({ kind = "player", model = victimChar, root = tRoot }, root.Position, Color3.fromRGB(255, 110, 90))
						end)
					end
				else
					local burst = (m.burstUntil and now < m.burstUntil) and AGGRO_BURST or 1
					m.goal, m.speed, m.stopDist = target.pos, speed * burst, def.attackRange * 0.8
				end
			elseif m.aggro then -- 놓쳤다: 경계를 풀고 돌아간다
				m.aggro, m.provoker = nil, nil
				m.goal, m.speed, m.stopDist = home, speed, 0
			elseif not m.hqId and nearDist <= ACTIVE_RANGE and (Vector3.new(pos.X - home.X, 0, pos.Z - home.Z)).Magnitude <= WANDER_RADIUS + 4 then
				-- 플레이어가 근처에 있으면 제자리에 서 있지 않고 둘레를 어슬렁거린다 (뭉쳐 보이지 않게)
				if m.wander then
					local d = Vector3.new(m.wander.X - pos.X, 0, m.wander.Z - pos.Z).Magnitude
					if d < 1 then
						m.wander = nil
						m.nextWander = now + 3 + math.random() * 5
					else
						m.goal, m.speed, m.stopDist = m.wander, speed * WANDER_SPEED, 0
					end
				elseif now >= (m.nextWander or 0) then
					local a, r = math.random() * math.pi * 2, 4 + math.random() * WANDER_RADIUS
					local p = home + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
					if not WorldConfig.isInSafeZone(p) then
						m.wander = p
					end
					m.nextWander = now + 4 + math.random() * 5
				end
			elseif not atHome then
				m.wander = nil
				m.goal, m.speed, m.stopDist = home, speed, 0
			end
			if m.goal then
				m.groundY = groundHeightAt(pos, m.rayUp)
			end
		end
	end
end)
