-- Script | 위치: ServerScriptService > MonsterSpawner
-- 몬스터 생성 / 간단한 추적·공격 AI / 사망 처리 / 리스폰
--
-- 스폰 포인트: Workspace > SpawnPoints 폴더 안의 Part에 Attribute "Monster" (예: "slime")를 지정.
-- SpawnPoints 폴더가 없으면 테스트용 포인트를 자동으로 만든다. (마을에서 100 스터드 이상 떨어진 곳)
-- 몬스터는 Anchored 큐브이고, AI가 CFrame으로 직접 이동시킨다. (Humanoid는 체력 관리 용도)
-- 안전지대 안의 플레이어는 공격 대상에서 제외하고, 몬스터도 안전지대로 들어오지 않는다.
-- 본거지 호법 무사: 대전(World > HqInteriors) 문파 신물(HqSeal) 둘레에 스폰 포인트를 만든다 (Attribute "HqId").
--   그 본거지를 점령한 문파의 문파원은 공격하지 않는다 (ReplicatedStorage.HqState <id>_owner).
-- 밤 몬스터: 밤(GameClock.night > 0.7)이 되면 사냥터 둘레의 NightSpawnPoints에 흑풍랑·원귀가 나오고,
--   날이 밝으면 사라진다. 쓰러뜨리면 그 자리는 NIGHT_RESPAWN초 뒤에 다시 나온다.
-- 필드 보스: BOSS_INTERVAL마다 접속자 평균 레벨에 맞는 보스(MonsterData boss=true)를 맞는 사냥터에 불러내고
--   모두에게 알린다 (Remotes.BossEvent, ReplicatedStorage 속성 BossName/BossPos/BossRegion).
--   BOSS_LIFETIME 안에 못 잡으면 사라진다. 쓰러지면 기여도(준 피해)만큼 모두에게 보상.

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
local BossPatterns = require(script.Parent:WaitForChild("BossPatterns")) -- 토벌 보스(천마) 패턴
local DuelArts = require(script.Parent:WaitForChild("DuelArts")) -- 강호인 비무 상대의 문파 무공

local LEASH_RANGE = 70 -- 스폰 위치에서 이만큼 벗어나면 싸움을 접고 돌아간다 (돌아가는 동안은 반응하지 않고, 돌아가면 체력이 다 찬다)
local CHASE_KEEP = 1.6 -- 한번 노린 대상은 인식 범위의 이 배수까지 계속 쫓는다 (경계에서 멈칫거리지 않게)
local PROVOKE_TIME = 8 -- 맞으면 이 시간 동안 때린 플레이어를 인식 범위와 상관없이 쫓는다 (원거리 공격에 멍하니 맞지 않게)
local PROVOKE_RANGE = 90
local EVADE_SPEED = 1.6 -- 복귀할 때 속도 배율
local TICK = 0.15 -- AI 갱신 주기 (전체 몬스터를 한 루프에서 처리)
-- 가파른 비탈: 앞쪽 땅이 (수평 거리 x SLOPE_MAX) 넘게 높으면 그쪽으로 오르지 않는다 (약 50도, 플레이어 MaxSlopeAngle과 맞춤)
local SLOPE_MAX = 1.2
-- 비탈에 막혀 이만큼(초) 아무도 못 때리면 싸움을 접고 집으로 돌아가 피를 채운다 (언덕 위에서 원거리로만 치는 꼼수 방지)
local STEEP_GIVEUP = 4
local ACTIVE_RANGE = 160 -- 플레이어가 이 거리 안에 없고 제자리에 있는 몬스터는 AI를 건너뛴다
local WANDER_RADIUS = 16 -- 할 일이 없을 때 스폰 자리 둘레를 이만큼 어슬렁거린다
local WANDER_SPEED = 0.35 -- 어슬렁거릴 때 속도 배율
local NIGHT_RESPAWN = 75 -- 밤 몬스터가 쓰러진 뒤 다시 나오기까지 (초)
-- 박진감: 공격 예비 동작(붉게 번쩍이며 치켜듦) 뒤에 맞힌다. 그 사이 사거리 + DODGE_SLACK 밖으로 빠지면 회피
local WINDUP = 0.35
local WINDUP_BIG = 0.55 -- 큰 몬스터(크기 5 이상)는 더 길게 치켜든다
local DODGE_SLACK = 2.5
local AGGRO_BURST = 1.5 -- 처음 노린 뒤 1.2초 동안 달려드는 속도 배율
local BOSS_FIRST = 4 * 60 -- 서버가 열리고 첫 보스까지 (초)
local BOSS_INTERVAL = 15 * 60 -- 보스가 쓰러지거나 사라진 뒤 다음 보스까지
local BOSS_LIFETIME = 12 * 60 -- 이 시간 안에 못 잡으면 사라진다
local SLAM_WARN = 1.3 -- 내려찍기 경고 시간 (붉은 원이 차오른다)
local BOSS_SHARE_MIN = 0.02 -- 이만큼 이상 피해를 줘야 기여 보상

-- 이름판에 붙일 몬스터 레벨: 그 몬스터가 나오는 사냥터 중 가장 낮은 권장 레벨 (WorldMap "Lv.a~b")
local monsterLevel = {}
do
	local WorldMap = require(ReplicatedStorage:WaitForChild("WorldMap"))
	for _, r in ipairs(WorldMap.regions) do
		local lo = tonumber(tostring(r.level or ""):match("(%d+)")) or 1 -- "낙양 성 밖" 등 숫자가 없으면 1
		if r.hunt then
			for _, h in ipairs(r.hunt) do
				for _, id in ipairs(h.monsters or {}) do
					monsterLevel[id] = math.min(monsterLevel[id] or 99, lo)
				end
			end
			-- 밤 몬스터는 사냥터 첫 몬스터가 강하면 원귀, 아니면 흑풍랑 (아래 밤 루프와 같은 규칙)
			local first = r.hunt[1] and MonsterData[r.hunt[1].monsters[1]]
			if first then
				local nid = first.exp >= 150 and "wraith" or "night_wolf"
				monsterLevel[nid] = math.min(monsterLevel[nid] or 99, lo + 3) -- 밤 몬스터는 그곳 낮 몬스터보다 강하다
			end
		end
	end
end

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
	if m.steep then
		-- 앞이 절벽·가파른 비탈이면 오르지 않고 그 자리에서 바라만 본다
		return CFrame.lookAt(pos, pos + dir)
	end
	local newPos = pos + dir * math.min(m.speed * dt, dist)
	-- 안전지대 안으로는 들어가지 않는다 (밀려서 이미 안에 들어와 있으면 빠져나가는 건 허용 — 예전엔 갇혀 굳었다)
	if WorldConfig.isInSafeZone(newPos) and not WorldConfig.isInSafeZone(pos) then
		return nil
	end
	local targetY = (m.groundY or (pos.Y - root.Size.Y / 2)) + root.Size.Y / 2 + (m.def.hover or 0)
	local y = pos.Y + (targetY - pos.Y) * math.min(1, dt * 10)
	newPos = Vector3.new(newPos.X, y, newPos.Z)
	return CFrame.lookAt(newPos, newPos + dir)
end

-- 보스 광역기: 발밑에 붉은 원이 SLAM_WARN초 동안 차오른 뒤 내려찍는다. 그때 원 안(수평 거리)에 있는 플레이어 모두 피해.
local function bossSlam(model, root, def)
	local radius = def.slamRadius
	local groundY = root.Position.Y - def.size / 2
	local center = Vector3.new(root.Position.X, groundY + 0.15, root.Position.Z)
	local ring = Instance.new("Part")
	ring.Name = "BossSlamWarn"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.2, radius * 2, radius * 2)
	ring.CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90))
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 60, 40)
	ring.Transparency = 0.75
	ring.Parent = workspace
	local inner = ring:Clone()
	inner.Size = Vector3.new(0.25, 0.5, 0.5)
	inner.Transparency = 0.45
	inner.Parent = workspace
	model:SetAttribute("WindupTime", SLAM_WARN)
	model:SetAttribute("Windup", (model:GetAttribute("Windup") or 0) + 1)
	model:SetAttribute("Roar", (model:GetAttribute("Roar") or 0) + 1)
	-- 보스별 내려찍기 동작 (클라이언트 MonsterAnim: 산적왕 도약 내려찍기 · 백호왕 덮치기 · 강시 부양 낙하)
	model:SetAttribute("SkillName", "slam_" .. tostring(model:GetAttribute("MonsterId")))
	model:SetAttribute("SkillTime", SLAM_WARN)
	model:SetAttribute("Skill", (model:GetAttribute("Skill") or 0) + 1)
	CombatFx.mob("charge", { pos = center, color = Color3.fromRGB(255, 90, 50), t = SLAM_WARN })
	-- 안쪽 원이 바깥 원만큼 차오른다
	local t0 = os.clock()
	task.spawn(function()
		while os.clock() - t0 < SLAM_WARN and inner.Parent do
			local k = (os.clock() - t0) / SLAM_WARN
			inner.Size = Vector3.new(0.25, radius * 2 * k + 0.5, radius * 2 * k + 0.5)
			task.wait(0.05)
		end
	end)
	task.delay(SLAM_WARN, function()
		ring:Destroy()
		inner:Destroy()
		local hum = model:FindFirstChildOfClass("Humanoid")
		if not root.Parent or not hum or hum.Health <= 0 or model:GetAttribute("Stunned") then
			return
		end
		model:SetAttribute("Attack", (model:GetAttribute("Attack") or 0) + 1)
		CombatFx.mob("disc", { pos = center, r = radius, color = Color3.fromRGB(255, 170, 100), big = true })
		-- 충격파 (빠르게 퍼지며 사라진다)
		local wave = Instance.new("Part")
		wave.Shape = Enum.PartType.Cylinder
		wave.Size = Vector3.new(0.4, 2, 2)
		wave.CFrame = CFrame.new(center + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
		wave.Anchored, wave.CanCollide, wave.CanQuery, wave.CanTouch = true, false, false, false
		wave.Material = Enum.Material.Neon
		wave.Color = Color3.fromRGB(255, 200, 120)
		wave.Transparency = 0.2
		wave.Parent = workspace
		game:GetService("TweenService"):Create(wave, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.4, radius * 2.2, radius * 2.2),
			Transparency = 1,
		}):Play()
		game:GetService("Debris"):AddItem(wave, 0.5)
		for _, player in ipairs(Players:GetPlayers()) do
			local char = player.Character
			local tHum = char and char:FindFirstChildOfClass("Humanoid")
			local tRoot = char and char:FindFirstChild("HumanoidRootPart")
			if tHum and tRoot and tHum.Health > 0 and not WorldConfig.isInSafeZone(tRoot.Position) then
				local off = tRoot.Position - center
				if Vector3.new(off.X, 0, off.Z).Magnitude <= radius and math.abs(off.Y) < def.size + 8 then
					local damage = CombatRules.roll(def.attack[1], def.attack[2], def.attack[3]) * 1.4
					damage *= (model:GetAttribute("DamageMult") or 1) * (def.dmgMult or 1)
					damage = CombatRules.mitigate(char, damage) -- 광역기는 피하지 못하고 AC 방어·버프만
					tHum:TakeDamage(damage)
					CombatRules.showDamage(tRoot, tostring(damage), Color3.fromRGB(255, 70, 50))
					CombatFx.hit({ kind = "player", model = char, root = tRoot }, center, Color3.fromRGB(255, 120, 80))
				end
			end
		end
	end)
end

local function createMonster(id, position, defOverride)
	local def = defOverride or MonsterData[id]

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
	if def.atkStyles then
		model:SetAttribute("AtkStyles", def.atkStyles) -- 평타 동작 조합 (MonsterAnim)
	end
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
	gui.Size = def.boss and UDim2.new(0, 220, 0, 44) or UDim2.new(0, 130, 0, 34)
	gui.StudsOffset = Vector3.new(0, def.size / 2 + 1.6, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = def.boss and 320 or 150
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
	local lvBase = monsterLevel[id] or def.showLevel -- 대전 호법 무사는 정해 둔 레벨
	label.Text = lvBase and string.format("Lv.%d %s", math.max(1, lvBase + (def.lvOff or 0)), def.name) or def.name
	-- 리니지 전투 수치: 레벨(명중), AC(맞기 어려움), 큰 몸집(무기 대형 주사위)
	local level = math.max(1, (lvBase or def.level or 1) + (def.lvOff or 0))
	model:SetAttribute("Level", level)
	model:SetAttribute("AC", (def.ac or CombatRules.monsterAc(level)) - (def.elite and 2 or 0))
	model:SetAttribute("Large", def.large == true)
	if def.elite then
		model:SetAttribute("Elite", true)
		label.Text = "【정예】 " .. label.Text
		label.TextColor3 = Color3.fromRGB(210, 150, 255)
	end
	if def.boss then
		model:SetAttribute("Boss", true)
		label.Text = "【보스】 " .. def.name
		label.TextSize = 19
		label.Size = UDim2.new(1, 0, 0, 24)
		label.TextColor3 = Color3.fromRGB(255, 200, 80)
	end
	label.Parent = gui

	local bar = Instance.new("Frame")
	bar.Name = "HpBar"
	bar.Size = UDim2.new(0.8, 0, 0, def.boss and 12 or 9)
	bar.Position = UDim2.new(0.1, 0, 0, def.boss and 28 or 21)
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
local onBossDied -- 필드 보스가 쓰러졌을 때 (아래 보스 루프에서 정의)
local bossRewards -- 기여도 보상 (필드·지역 보스 함께 씀, 아래 보스 루프에서 정의)

-- 정예 몬스터 데이터 (몬스터마다 한 번 만들어 둔다)
local eliteDefs = {}
local function eliteDef(id)
	if eliteDefs[id] then
		return eliteDefs[id]
	end
	local E = CombatRules.ELITE
	local base = MonsterData[id]
	local d = table.clone(base)
	d.elite = true
	d.hp = math.floor(base.hp * E.hp)
	d.size = base.size * E.size
	d.attackRange = d.size / 2 + 3
	d.dmgMult = E.dmg
	d.aggroRange = base.aggroRange + 6
	eliteDefs[id] = d
	return d
end

local function spawnMonster(spawnPoint)
	local id = spawnPoint:GetAttribute("Monster")
	local def = MonsterData[id]
	if not def then
		warn("[MonsterSpawner] 알 수 없는 몬스터 id:", id)
		return
	end
	-- 필드 몬스터는 가끔 정예로 나온다 (보스·밤 몬스터·호법 무사 제외)
	if not def.boss and not def.night and not def.duel and not def.noElite and not spawnPoint:GetAttribute("HqId") and not spawnPoint:GetAttribute("Night")
		and not spawnPoint:GetAttribute("Summoned") and math.random() < CombatRules.ELITE.chance then
		def = eliteDef(id)
	end

	local hqId = spawnPoint:GetAttribute("HqId")
	-- 같은 몬스터라도 조금씩 다르게: 레벨 -1~+2 (이름판 Lv), 체력은 레벨 차 7% + 무작위 ±6%, 공격·경험치·몸집도 살짝
	if not def.boss and not def.duel and not hqId and not spawnPoint:GetAttribute("Summoned") then
		local r = math.random()
		local lvOff = r < 0.2 and -1 or (r < 0.62 and 0 or (r < 0.9 and 1 or 2))
		local d = table.clone(def)
		d.hp = math.max(1, math.floor(def.hp * (1 + lvOff * 0.07 + (math.random() * 2 - 1) * 0.06)))
		d.dmgMult = (def.dmgMult or 1) * (1 + lvOff * 0.05)
		d.expMult = 1 + lvOff * 0.08
		d.size = def.size * (1 + lvOff * 0.025)
		d.attackRange = def.attackRange + (d.size - def.size) / 2
		d.lvOff = lvOff
		def = d
	end
	local rayUp = hqId and 6 or spawnPoint:GetAttribute("RayUp") -- 대전·던전 안: 지붕(천장) 아래에서 바닥을 찾는다
	local groundY = groundHeightAt(spawnPoint.Position, rayUp)
	local home = Vector3.new(spawnPoint.Position.X, groundY + def.size / 2, spawnPoint.Position.Z)
	local model, hum, root = createMonster(id, home, def)
	if hqId then
		model:SetAttribute("HqId", hqId)
	end

	-- 처음 어슬렁거리는 때를 몬스터마다 다르게 (한꺼번에 움직이지 않게)
	active[model] = { def = def, root = root, home = home, lastAttack = 0, nextWander = os.clock() + math.random() * 6, hqId = hqId, rayUp = rayUp, groundY = groundY, seed = math.random() * 10, wanderR = spawnPoint:GetAttribute("Wander") }
	-- 몸이 앞으로 얼마나 나와 있나 (범·곰처럼 긴 짐승은 머리가 몸 가운데보다 한참 앞이라, 가운데 기준으로 멈추면 주둥이가 플레이어를 뚫었다).
	-- 얇은 무기는 빼고 잰다. 멈추는 거리·사거리를 이만큼 늘린다
	do
		local ahead = 0
		for _, p in ipairs(model:GetDescendants()) do
			if p:IsA("BasePart") and p ~= root and p.Transparency < 1 then
				local sz = p.Size
				local thin = math.min(sz.X, sz.Y, sz.Z)
				if thin >= 0.5 then
					local v = root.CFrame:PointToObjectSpace(p.Position)
					ahead = math.max(ahead, -v.Z + thin / 2)
				end
			end
		end
		local stop = math.clamp(def.size * 0.75 + 1.5, def.attackRange * 0.8, def.attackRange - 0.6)
		local want = ahead + 1.6
		if want > stop then
			active[model].stopBonus = want - stop
		end
	end

	-- 맞으면 때린 플레이어를 기억한다 (GameServer가 TakeDamage 직전에 LastHitBy를 적는다)
	local lastHealth = hum.Health
	local contrib = def.boss and {} or nil -- 보스: [userId] = 준 피해
	hum.HealthChanged:Connect(function(h)
		local m = active[model]
		if m and h < lastHealth and not m.evading then
			m.hurtAt = os.clock()
			local uid = model:GetAttribute("LastHitBy") or 0
			local attacker = Players:GetPlayerByUserId(uid)
			if attacker then
				m.provoker, m.provokeUntil = attacker, os.clock() + PROVOKE_TIME
			end
			if contrib and uid ~= 0 then
				contrib[uid] = (contrib[uid] or 0) + (lastHealth - math.max(h, 0))
			end
		end
		lastHealth = h
	end)

	hum.Died:Connect(function()
		active[model] = nil
		killedEvent:Fire(model:GetAttribute("LastHitBy"), id, Vector3.new(root.Position.X, root.Position.Y - def.size / 2, root.Position.Z), def.elite == true, def.expMult)
		task.delay(2, function()
			model:Destroy()
		end)
		if spawnPoint:GetAttribute("Boss") then
			-- 필드 보스는 다시 나오지 않는다 (보스 루프가 다음 보스를 부른다)
			if onBossDied then
				task.spawn(onBossDied, model, id, def, contrib or {}, model:GetAttribute("LastHitBy"))
			end
			spawnPoint:Destroy()
			return
		end
		if spawnPoint:GetAttribute("Scripted") then
			-- 천마전 보스 (ServerScriptService.CheonmaHall이 세운다): 보상은 평소처럼, 다시 세우는 것은 CheonmaHall이 한다
			if spawnPoint:GetAttribute("Raid") then
				task.spawn(BossPatterns.rewards, def, contrib or {}, model:GetAttribute("LastHitBy"))
			elseif bossRewards then
				task.spawn(bossRewards, def, contrib or {}, model:GetAttribute("LastHitBy"), "천마전", spawnPoint.Position)
			end
			local ev = ServerStorage:FindFirstChild("ScriptedDied")
			if ev then
				ev:Fire(model, id)
			end
			spawnPoint:Destroy()
			return
		end
		if spawnPoint:GetAttribute("Summoned") or spawnPoint:GetAttribute("Duel") then
			-- 보스가 불러낸 부하 · 강호인 비무 상대: 다시 나오지 않는다
			spawnPoint:Destroy()
			return
		end
		if spawnPoint:GetAttribute("RegionBoss") then
			-- 지역 보스: 기여도 보상, 지도 표시는 "n분 뒤", 아래에서 평소처럼 respawn초 뒤 다시 나온다
			if bossRewards then
				task.spawn(bossRewards, def, contrib or {}, model:GetAttribute("LastHitBy"), "지역 보스", spawnPoint.Position)
			end
			ReplicatedStorage:SetAttribute("RB_" .. id .. "_Alive", false)
			ReplicatedStorage:SetAttribute("RB_" .. id .. "_Next", workspace:GetServerTimeNow() + def.respawn)
		end
		if spawnPoint:GetAttribute("Raid") then
			-- 토벌 보스: 기여도 보상, 그리고 아래에서 평소처럼 respawn초 뒤 다시 나온다
			task.spawn(BossPatterns.rewards, def, contrib or {}, model:GetAttribute("LastHitBy"))
			-- 지도 표시: 쓰러졌다, 다시 나오는 서버 시각
			ReplicatedStorage:SetAttribute("RaidAlive", false)
			ReplicatedStorage:SetAttribute("RaidNextAt", workspace:GetServerTimeNow() + def.respawn)
		end
		if spawnPoint:GetAttribute("Night") then
			-- 밤 몬스터는 아래 밤 루프가 다시 불러낸다 (밤일 때만)
			spawnPoint:SetAttribute("ReadyAt", os.clock() + NIGHT_RESPAWN)
			return
		end
		task.delay(def.respawn, function()
			if spawnPoint.Parent then
				spawnMonster(spawnPoint)
				if spawnPoint:GetAttribute("Raid") then
					BossPatterns.announceSpawn()
					ReplicatedStorage:SetAttribute("RaidAlive", true)
				elseif spawnPoint:GetAttribute("RegionBoss") then
					ReplicatedStorage:SetAttribute("RB_" .. id .. "_Alive", true)
				end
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

-- 본거지 호법 무사: 신물 앞 반원으로 선다 (실행할 때 만든다, 저장하지 않음)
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
			for gi, off in ipairs(spots) do
				local p = Instance.new("Part")
				p.Name = "HqGuardPoint"
				p.Size = Vector3.new(2, 1, 2)
				p.Position = Vector3.new(seal.Position.X + off.X, hqSpawn.Position.Y + 2, seal.Position.Z + off.Z) -- 대전 입구(-Z) 쪽을 막아 선다
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
				p.Transparency = 1
				-- 문파마다 다른 호법 무사 셋 (MonsterData hq_<문파>_<1~3>), 없으면 옛 호법 무사
				local gid = "hq_" .. inside.Name .. "_" .. gi
				p:SetAttribute("Monster", MonsterData[gid] and gid or "hq_guard")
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

-- 이동은 1초에 20번 (판단은 아래 AI 루프가 TICK마다)
--   위치는 어차피 1초에 20~30번만 클라이언트에 넘어가고, 클라이언트(MonsterAnim)가 그 사이를 부드럽게 이어 그린다.
--   예전에는 매 프레임(60번) 몬스터 몸통(붙은 파트 수십 개)을 옮겨 서버 시간의 대부분을 썼다
local MOVE_INTERVAL = 1 / 20
local moveAcc = 0
game:GetService("RunService").Heartbeat:Connect(function(frameDt)
	moveAcc += frameDt
	if moveAcc < MOVE_INTERVAL then
		return
	end
	local dt = math.min(moveAcc, 0.1)
	moveAcc = 0
	local parts, cframes = {}, {}
	local t = os.clock()
	for model, m in pairs(active) do
		if m.root.Parent then
			local cf = m.goal and stepToward(m, dt)
			-- 쫓는 몬스터끼리는 서로 밀어내 한자리에 겹치지 않게 한다 (여러 마리가 한 플레이어를 쫓으면 곰·호랑이가 한 덩어리로 겹쳤다)
			if m.aggro and m.goal then
				local base = cf or m.root.CFrame
				local p = base.Position
				local push = Vector3.zero
				local r1 = m.def.size * 0.6
				for _, o in pairs(active) do
					if o ~= m and o.aggro and o.root.Parent then
						local op = o.root.Position
						local dx, dz = p.X - op.X, p.Z - op.Z
						local minD = r1 + o.def.size * 0.6
						local d2 = dx * dx + dz * dz
						if d2 < minD * minD then
							if d2 < 1e-4 then
								dx, dz = m.seed - o.seed, 0.3
								d2 = dx * dx + dz * dz
							end
							local d = math.sqrt(d2)
							push += Vector3.new(dx / d, 0, dz / d) * (minD - d)
						end
					end
				end
				if push.Magnitude > 0.02 then
					local np = p + push.Unit * math.min(push.Magnitude, (m.speed or 8) * dt * 0.7)
					-- 다른 몬스터에 밀려 쫓던 플레이어 몸 속으로 파고들지는 않게: 멈추는 거리 밖으로 되돌린다
					local gx, gz = np.X - m.goal.X, np.Z - m.goal.Z
					local gd = math.sqrt(gx * gx + gz * gz)
					local need = (m.stopDist or 0) - 0.3
					if gd < need and gd > 1e-3 then
						np = Vector3.new(m.goal.X + gx / gd * need, np.Y, m.goal.Z + gz / gd * need)
					end
					if not WorldConfig.isInSafeZone(np) then
						cf = CFrame.new(np) * base.Rotation
					end
				end
			end
			if m.def.hover and m.groundY then
				-- 떠다니는 몬스터(원귀): 서 있을 때도 땅 위에서 천천히 오르내린다
				local base = cf or m.root.CFrame
				local p = base.Position
				local want = m.groundY + m.def.size / 2 + m.def.hover + math.sin(t * 1.8 + m.seed) * 0.6
				cf = CFrame.new(p.X, p.Y + (want - p.Y) * math.min(1, dt * 5), p.Z) * base.Rotation
			end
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

			-- 싸움이 끝났다 (아무도 노리지 않고, 집 근처이고, 6초 넘게 맞지 않았다): 체력을 다 채운다
			--   예전에는 멀리 끌려갔다 돌아올 때만 찼다. 그래서 플레이어가 떠나거나 죽으면 보스가 반피로 계속 남아
			--   다음 사람이 쉽게 잡았고, 토벌 보스는 처음 국면으로 돌아가지도 않았다
			if not m.aggro and not m.chase and not m.evading and now - (m.hurtAt or 0) > 6
				and Vector3.new(pos.X - home.X, 0, pos.Z - home.Z).Magnitude <= WANDER_RADIUS + 4 then
				local h = model:FindFirstChildOfClass("Humanoid")
				if h and h.Health > 0 and h.Health < h.MaxHealth then
					h.Health = h.MaxHealth
					if def.patterns then
						BossPatterns.tick(model, m, root, def, nil, now) -- 토벌 보스: 처음 국면으로 (남은 부하도 치운다)
					end
				end
			end

			-- 근처에 플레이어가 없고 제자리에 있으면 계산을 건너뛴다
			if atHome and nearDist > ACTIVE_RANGE then
				m.wander = nil
				continue
			end

			local speed = def.speed * (model:GetAttribute("SpeedMult") or 1) -- 감속 스킬
			local flatHome = Vector3.new(pos.X - home.X, 0, pos.Z - home.Z).Magnitude

			-- 너무 멀리 끌려왔다: 싸움을 접고 집까지 돌아간다 (도중에 다시 덤비며 경계에서 오락가락하지 않게)
			-- 결전장(def.arena)이 있으면 거리 대신 그 상자를 벗어났는지로 잰다 (천마신교 총단 담장 안은 끝까지 쫓는다)
			local arena = def.arena
			local outOfBounds
			if arena then
				outOfBounds = math.abs(pos.X - arena.center.X) > arena.half.X or math.abs(pos.Z - arena.center.Z) > arena.half.Z
			else
				outOfBounds = flatHome > LEASH_RANGE
			end
			if not m.evading and outOfBounds then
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
					m.steep = nil -- 집으로 돌아갈 때는 비탈을 가리지 않는다 (갇히지 않게)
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
				if arena then
					-- 결전장 안이면 어디까지든 쫓는다. 담장 밖으로 나간 상대는 놓아준다
					target, dist = pick(m.chase, math.huge)
					if target and (math.abs(target.pos.X - arena.center.X) > arena.half.X or math.abs(target.pos.Z - arena.center.Z) > arena.half.Z) then
						target, dist = nil, nil
					end
				else
					target, dist = pick(m.chase, def.aggroRange * CHASE_KEEP)
				end
			end
			if not target then
				target, dist = nearestPlayer(pos, def.aggroRange, m.hqId)
			end
			m.chase = target and target.player or nil
			-- 사거리는 수평 거리로 잰다 (비탈·점프로 높이가 달라도 붙어서 멀뚱히 서 있지 않게)
			local flatDist = target and Vector3.new(target.pos.X - pos.X, 0, target.pos.Z - pos.Z).Magnitude
			local inReach = target and flatDist <= def.attackRange + (m.stopBonus or 0) and math.abs(target.pos.Y - pos.Y) <= def.size + 5

			if target then
				-- 처음 노렸을 때: 포효(클라이언트 연출 신호 "Roar") + 잠깐 빠르게 달려든다
				if not m.aggro then
					m.aggro = true
					m.burstUntil = now + 1.2
					model:SetAttribute("Roar", (model:GetAttribute("Roar") or 0) + 1)
					-- 같은 결전장의 보스들(천마·좌우호법)은 하나가 덤비면 함께 그 적을 노린다
					if arena then
						for other, om in pairs(active) do
							if om ~= m and om.def.arena == arena and not om.chase and not om.evading then
								om.chase = target.player
							end
						end
					end
				end
				if def.patterns then
					BossPatterns.tick(model, m, root, def, target, now)
				end
				-- 문파 무공(비무 상대) · 지역 보스 고유 초식 (DuelArts). 초식이 있는 보스는 예전 내려찍기를 쓰지 않는다
				local mid = model:GetAttribute("MonsterId")
				local hasArts = DuelArts.has(mid)
				if def.duel or def.hqGuard or hasArts then
					if hasArts then
						local h = model:FindFirstChildOfClass("Humanoid")
						model:SetAttribute("ArtHaste", (h and h.Health < h.MaxHealth * 0.4) and 0.82 or nil) -- 몰리면 초식이 빨라진다
					end
					DuelArts.tick(model, m, root, def, target, now)
				end
				if def.slamRadius and not hasArts and not m.windupUntil and flatDist <= def.slamRadius and now >= (m.nextSlam or now + 4) then
					-- 보스 광역기: 발밑에 붉은 원 → SLAM_WARN초 뒤 원 안 전원에게 큰 피해 (보법으로 빠져나가면 피한다)
					m.nextSlam = now + 7 + math.random() * 2
					m.windupUntil = now + SLAM_WARN + 0.2
					bossSlam(model, root, def)
				elseif not m.nextSlam and def.slamRadius then
					m.nextSlam = now + 4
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
							if Vector3.new(off.X, 0, off.Z).Magnitude > def.attackRange + (m.stopBonus or 0) + DODGE_SLACK or math.abs(off.Y) > def.size + 6 then
								CombatRules.showDamage(tRoot, "회피!", Color3.fromRGB(170, 230, 255))
								return
							end
							-- 리니지 명중 판정: d20 + 몬스터 레벨 대 플레이어 AC
							if not CombatRules.monsterHitsPc((model:GetAttribute("Level") or 1) + (def.hitup or 0), victimChar:GetAttribute("AC") or 10) then
								CombatRules.showDamage(tRoot, "MISS", Color3.fromRGB(200, 200, 200))
								return
							end
							local damage = CombatRules.roll(def.attack[1], def.attack[2], def.attack[3])
							damage *= (model:GetAttribute("DamageMult") or 1) * (def.dmgMult or 1) -- 약화 스킬, 정예
							-- AC 방어(0~(10-AC)/직업 계수를 뺀다) → 방어 버프(비율)
							damage -= CombatRules.acDefense(victimChar:GetAttribute("AC") or 10, victimChar:GetAttribute("ACDiv") or 3)
							damage *= 1 - (victimChar:GetAttribute("DamageReduction") or 0)
							damage = math.floor(damage)
							if damage <= 0 then
								CombatRules.showDamage(tRoot, "방어", Color3.fromRGB(170, 200, 255))
								return
							end
							tHum:TakeDamage(damage)
							CombatRules.showDamage(tRoot, tostring(damage), Color3.fromRGB(255, 90, 90))
							-- 플레이어는 번쩍이며 움찔
							CombatFx.hit({ kind = "player", model = victimChar, root = tRoot }, root.Position, Color3.fromRGB(255, 110, 90))
						end)
					end
				else
					local burst = (m.burstUntil and now < m.burstUntil) and AGGRO_BURST or 1
					-- 멈추는 거리: 몸집만큼은 떨어져 선다 (예전엔 늑대 주둥이가 플레이어 몸을 뚫고 들어왔다). 사거리 안쪽은 지킨다
					local stop = math.clamp(def.size * 0.75 + 1.5, def.attackRange * 0.8, def.attackRange - 0.6)
					m.goal, m.speed, m.stopDist = target.pos, speed * burst, stop + (m.stopBonus or 0)
				end
			elseif m.aggro then -- 놓쳤다: 경계를 풀고 돌아간다
				if def.patterns then
					BossPatterns.tick(model, m, root, def, nil, now)
				end
				m.aggro, m.provoker = nil, nil
				m.goal, m.speed, m.stopDist = home, speed, 0
			elseif not m.hqId and nearDist <= ACTIVE_RANGE and (Vector3.new(pos.X - home.X, 0, pos.Z - home.Z)).Magnitude <= (m.wanderR or WANDER_RADIUS) + 4 then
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
					local wr = m.wanderR or WANDER_RADIUS -- 던전 굴 안은 좁게 (벽을 뚫고 다니지 않게)
					local a, r = math.random() * math.pi * 2, math.min(4, wr * 0.5) + math.random() * wr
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
				-- 가는 방향 몸 앞쪽 땅 높이를 미리 본다 (떠다니는 몬스터는 상관없다)
				m.steep = nil
				if not def.hover then
					local flat = Vector3.new(m.goal.X - pos.X, 0, m.goal.Z - pos.Z)
					if flat.Magnitude > 1 then
						local run = def.size / 2 + 2
						local ahead = groundHeightAt(pos + flat.Unit * run, m.rayUp)
						if ahead - m.groundY > run * SLOPE_MAX then
							if m.wander and m.goal == m.wander then
								-- 어슬렁거릴 곳이 비탈 위: 다른 데를 곧 다시 고른다 (그 자리에 굳지 않게)
								m.wander, m.goal = nil, nil
								m.nextWander = now + 1 + math.random() * 2
							elseif m.goal ~= home then
								-- 쫓는 중: 비탈 위 플레이어에게 기어오르지 않는다 (집으로 돌아갈 때는 막지 않는다)
								m.steep = true
							end
						end
					end
				end
			end
			if m.steep then
				m.steepSince = m.steepSince or now
				if now - m.steepSince > STEEP_GIVEUP and now - (m.lastAttack or 0) > STEEP_GIVEUP then
					m.steep, m.steepSince = nil, nil
					m.evading, m.aggro, m.provoker, m.chase, m.wander = true, nil, nil, nil, nil
					model:SetAttribute("Evading", true)
				end
			else
				m.steepSince = nil
			end
		end
	end
end)

---------------------------------------------------------------------
-- 토벌 보스 (MonsterData raid = true): 정해진 자리(lair)에 늘 있고, 쓰러지면 respawn초 뒤 다시 나온다
---------------------------------------------------------------------
do
	local raidFolder = Instance.new("Folder")
	raidFolder.Name = "RaidPoints"
	raidFolder.Parent = workspace
	BossPatterns.init({
		-- 보스가 부르는 부하 (다시 나오지 않는다)
		spawnAdd = function(id, pos)
			local p = Instance.new("Part")
			p.Name = "SummonPoint"
			p.Size = Vector3.new(2, 1, 2)
			p.Position = Vector3.new(pos.X, groundHeightAt(pos) + 1, pos.Z)
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Transparency = 1
			p:SetAttribute("Monster", id)
			p:SetAttribute("Summoned", true)
			p.Parent = raidFolder
			local model = spawnMonster(p)
			if not model then
				p:Destroy()
			end
			return model, p
		end,
		-- 부하를 보상 없이 치운다 (토벌 실패로 보스가 처음 상태로 돌아갈 때)
		despawnAdd = function(model, point)
			active[model] = nil
			model:Destroy()
			if point then
				point:Destroy()
			end
		end,
		groundY = function(pos)
			return groundHeightAt(pos)
		end,
	})
	-- 강호인 비무 상대 (ServerScriptService.Wanderers): 그 자리에 불러내고 / 승부가 안 나면 치운다
	local duelPoints = setmetatable({}, { __mode = "k" }) -- [model] = 비무 자리
	local duelSpawn = Instance.new("BindableFunction")
	duelSpawn.Name = "SpawnDuel" -- (몬스터 id, 위치 Vector3) -> model
	duelSpawn.Parent = game:GetService("ServerStorage")
	duelSpawn.OnInvoke = function(id, pos)
		local p = Instance.new("Part")
		p.Name = "DuelPoint"
		p.Size = Vector3.new(2, 1, 2)
		p.Position = Vector3.new(pos.X, groundHeightAt(pos) + 1, pos.Z)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Transparency = 1
		p:SetAttribute("Monster", id)
		p:SetAttribute("Duel", true)
		p.Parent = raidFolder
		local model = spawnMonster(p)
		if not model then
			p:Destroy()
			return nil
		end
		duelPoints[model] = p
		return model
	end
	local duelDespawn = Instance.new("BindableFunction")
	duelDespawn.Name = "DespawnDuel" -- (model) : 보상 없이 치운다
	duelDespawn.Parent = game:GetService("ServerStorage")
	duelDespawn.OnInvoke = function(model)
		if model and active[model] then
			active[model] = nil
		end
		if model then
			if duelPoints[model] then
				duelPoints[model]:Destroy()
				duelPoints[model] = nil
			end
			model:Destroy()
		end
		return true
	end
	-- 천마전 보스 (MonsterData scripted): ServerScriptService.CheonmaHall이 차례에 맞춰 세우고 치운다
	--   SpawnScripted(id, 위치, raid 여부) -> model : 그 자리 바닥(천장 아래)에 세운다. 쓰러지면 ScriptedDied(model, id)
	--   DespawnScripted(model) : 보상 없이 치운다 (안이 비어 처음 상태로 돌아갈 때)
	local scriptedPoints = setmetatable({}, { __mode = "k" })
	local scriptedDied = ServerStorage:FindFirstChild("ScriptedDied") or Instance.new("BindableEvent")
	scriptedDied.Name = "ScriptedDied"
	scriptedDied.Parent = ServerStorage
	local scriptedSpawn = Instance.new("BindableFunction")
	scriptedSpawn.Name = "SpawnScripted"
	scriptedSpawn.Parent = ServerStorage
	scriptedSpawn.OnInvoke = function(id, pos)
		local d = MonsterData[id]
		if not d then
			return nil
		end
		local p = Instance.new("Part")
		p.Name = "ScriptedPoint"
		p.Size = Vector3.new(2, 1, 2)
		p.Position = Vector3.new(pos.X, groundHeightAt(pos + Vector3.new(0, 2, 0), 6) + 1, pos.Z)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Transparency = 1
		p:SetAttribute("Monster", id)
		p:SetAttribute("RayUp", 6)
		p:SetAttribute("Scripted", true)
		p:SetAttribute(d.raid and "Raid" or "RegionBoss", true)
		p.Parent = raidFolder
		local model = spawnMonster(p)
		if not model then
			p:Destroy()
			return nil
		end
		scriptedPoints[model] = p
		return model
	end
	local scriptedDespawn = Instance.new("BindableFunction")
	scriptedDespawn.Name = "DespawnScripted"
	scriptedDespawn.Parent = ServerStorage
	scriptedDespawn.OnInvoke = function(model)
		if model then
			active[model] = nil
			if scriptedPoints[model] then
				scriptedPoints[model]:Destroy()
				scriptedPoints[model] = nil
			end
			model:Destroy()
		end
		return true
	end

	for id, d in pairs(MonsterData) do
		if (d.raid or d.regionBoss) and d.lair and not d.scripted then
			local p = Instance.new("Part")
			p.Name = d.raid and "RaidPoint" or "RegionBossPoint"
			p.Size = Vector3.new(2, 1, 2)
			if d.lairY then
				-- 던전 보스: lair.Y가 바닥 높이 (천장 아래에서 바닥을 찾는다)
				p.Position = Vector3.new(d.lair.X, groundHeightAt(d.lair + Vector3.new(0, 2, 0), 6) + 1, d.lair.Z)
				p:SetAttribute("RayUp", 6)
			else
				p.Position = Vector3.new(d.lair.X, groundHeightAt(Vector3.new(d.lair.X, 40, d.lair.Z)) + 1, d.lair.Z)
			end
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Transparency = 1
			p:SetAttribute("Monster", id)
			p:SetAttribute(d.raid and "Raid" or "RegionBoss", true)
			p.Parent = raidFolder
			spawnMonster(p)
			if d.raid then
				-- 지도 표시 (WorldMapUI): 천마 자리와 살아 있는지
				ReplicatedStorage:SetAttribute("RaidPos", p.Position)
				ReplicatedStorage:SetAttribute("RaidAlive", true)
			else
				-- 지역 보스 지도 표시 (WorldMapUI): RB_<id>_Pos / _Alive / _Next
				ReplicatedStorage:SetAttribute("RB_" .. id .. "_Pos", d.mapLair or p.Position) -- 던전 보스는 바깥 입구 자리
				ReplicatedStorage:SetAttribute("RB_" .. id .. "_Alive", true)
			end
		end
	end
end

---------------------------------------------------------------------
-- 필드 보스
---------------------------------------------------------------------
task.spawn(function()
	local WorldMap = require(ReplicatedStorage:WaitForChild("WorldMap"))
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local bossRemote = remotes:FindFirstChild("BossEvent") or Instance.new("RemoteEvent")
	bossRemote.Name = "BossEvent" -- S -> C : { state = "spawn"|"dead"|"gone", name, region, pos, killer, ranking }
	bossRemote.Parent = remotes
	local summon = ServerStorage:FindFirstChild("SummonBoss") or Instance.new("BindableEvent")
	summon.Name = "SummonBoss" -- 개발 명령 /보스 (GameServer)
	summon.Parent = ServerStorage

	local folder = Instance.new("Folder")
	folder.Name = "BossPoints"
	folder.Parent = workspace
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("World") }

	-- 순번에 따라 불러내는 필드 보스 (토벌 보스 천마·지역 보스는 늘 제자리에 있어서 끼지 않는다).
	-- 지금은 모두 지역 보스라 순번이 비어 있다: 아래 루프는 아무것도 부르지 않는다.
	-- devBosses: 개발 명령 "/보스 1"(내 앞에 불러내기)이 고르는 목록 — 지역 보스도 시험용으로 불러낼 수 있다
	local bosses, devBosses = {}, {}
	for id, d in pairs(MonsterData) do
		if d.boss and not d.raid then
			table.insert(devBosses, id)
			if not d.regionBoss then
				table.insert(bosses, id)
			end
		end
	end
	local function byBand(a, b)
		return MonsterData[a].band[1] < MonsterData[b].band[1]
	end
	table.sort(bosses, byBand)
	table.sort(devBosses, byBand)

	local current = nil -- { model, id, region, point, untilAt }
	local nextAt = os.clock() + BOSS_FIRST

	local function setInfo(name, regionName, pos)
		ReplicatedStorage:SetAttribute("BossName", name)
		ReplicatedStorage:SetAttribute("BossRegion", regionName)
		ReplicatedStorage:SetAttribute("BossPos", pos)
	end

	local function notifyAll(text)
		if not Api.ready then
			return
		end
		for _, p in ipairs(Players:GetPlayers()) do
			Api.notify(p, text)
		end
	end

	-- 접속자(캐릭터를 고른 사람) 평균 레벨
	local function averageLevel()
		local sum, n = 0, 0
		if Api.ready then
			for _, p in ipairs(Players:GetPlayers()) do
				local data = Api.getData(p)
				if data and data.level then
					sum += data.level
					n += 1
				end
			end
		end
		return n > 0 and sum / n or nil
	end

	local function groundAt(x, z)
		local hit = workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -800, 0), rp)
		if hit and hit.Material ~= Enum.Material.Water then
			return Vector3.new(x, hit.Position.Y, z)
		end
	end

	-- 보스 하나를 불러낸다. near: 그 위치 근처 (개발 시험용)
	local function spawnBoss(near)
		if current then
			return false
		end
		local lv = averageLevel() or 1
		local list = near and devBosses or bosses
		local id = list[1]
		if not id then
			return false
		end
		for _, b in ipairs(list) do
			local band = MonsterData[b].band
			if lv >= band[1] and lv <= band[2] then
				id = b
			end
		end
		local def = MonsterData[id]
		local pos, regionName
		if near then
			pos = groundAt(near.X + 30, near.Z)
			regionName = "근처"
		else
			-- 보스 레벨대에 맞는 사냥터 중 하나 (중심에서 조금 떨어진 곳)
			local cands = {}
			for _, r in ipairs(WorldMap.regions) do
				local lo, hi = tostring(r.level or ""):match("(%d+)%D+(%d+)")
				lo, hi = tonumber(lo), tonumber(hi)
				if lo and r.hunt and r.hunt[1] and lo <= def.band[2] and hi >= def.band[1] then
					table.insert(cands, r)
				end
			end
			for _ = 1, 12 do
				local r = cands[math.random(1, math.max(1, #cands))]
				if not r then
					break
				end
				local a = math.random() * math.pi * 2
				local at = r.hunt[1].at
				pos = groundAt(at.X + math.cos(a) * 40, at.Z + math.sin(a) * 40)
				if pos and not WorldConfig.isInSafeZone(pos) then
					regionName = r.name
					break
				end
				pos = nil
			end
		end
		if not pos then
			return false
		end
		local p = Instance.new("Part")
		p.Name = "BossPoint"
		p.Size = Vector3.new(2, 1, 2)
		p.Position = pos + Vector3.new(0, 1, 0)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Transparency = 1
		p:SetAttribute("Monster", id)
		p:SetAttribute("Boss", true)
		p.Parent = folder
		local model = spawnMonster(p)
		if not model then
			p:Destroy()
			return false
		end
		current = { model = model, id = id, region = regionName, point = p, untilAt = os.clock() + BOSS_LIFETIME }
		setInfo(def.name, regionName, pos)
		bossRemote:FireAllClients({ state = "spawn", name = def.name, region = regionName, pos = pos })
		notifyAll(string.format("【필드 보스】 %s이(가) %s에 나타났습니다! (지도에 표시)", def.name, regionName))
		return true
	end

	-- 기여도 보상: 피해를 BOSS_SHARE_MIN 이상 준 모두에게 경험치·금전, 1위에게 무기 강화부적 한 장.
	-- label: 알림 머리말 ("필드 보스"/"지역 보스"). near: 있으면 그 근처(400) 사람에게만 토벌 소식을 띄운다
	bossRewards = function(def, contrib, killerId, label, near)
		local ranking = {}
		for uid, dmg in pairs(contrib) do
			table.insert(ranking, { uid = uid, dmg = dmg })
		end
		table.sort(ranking, function(a, b)
			return a.dmg > b.dmg
		end)
		local goldAvg = (def.gold[1] + def.gold[2]) / 2
		local lines = {}
		for i, r in ipairs(ranking) do
			local player = Players:GetPlayerByUserId(r.uid)
			local share = math.clamp(r.dmg / def.hp, 0, 1)
			if player then
				table.insert(lines, { name = player.DisplayName, pct = math.floor(share * 100 + 0.5) })
			end
			local data = player and Api.ready and Api.getData(player)
			if data and share >= BOSS_SHARE_MIN then
				local exp = math.floor(def.exp * (0.4 + share))
				local gold = math.floor(goldAvg * (0.3 + share))
				data.gold += gold
				local extra = ""
				if i == 1 then
					Api.addItem(data, "scroll_enhance", 1)
					extra = " + 무기 강화부적 1장 (기여 1위)"
				end
				Api.notify(player, string.format("【%s】 기여도 %d%% — 경험치 %d · 금전 %d%s", label, math.floor(share * 100 + 0.5), exp, gold, extra))
				if Api.addRecord then
					Api.addRecord(player, data, "bosses", 1) -- 칭호: 보스 토벌
				end
				Api.grantExp(player, data, exp)
				Api.pushState(player)
			end
		end
		local killer = killerId and Players:GetPlayerByUserId(killerId)
		local ev = { state = "dead", name = def.name, killer = killer and killer.DisplayName or nil, ranking = lines }
		for _, p in ipairs(Players:GetPlayers()) do
			local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if not near or contrib[p.UserId] or (r and (r.Position - near).Magnitude < 400) then
				bossRemote:FireClient(p, ev)
				if Api.ready then
					Api.notify(p, string.format("【%s】 %s 토벌! 마지막 일격: %s", label, def.name, killer and killer.DisplayName or "누군가"))
				end
			end
		end
	end

	onBossDied = function(model, id, def, contrib, killerId)
		if current and current.model == model then
			current = nil
		end
		nextAt = os.clock() + BOSS_INTERVAL
		setInfo(nil, nil, nil)
		bossRewards(def, contrib, killerId, "필드 보스")
	end

	summon.Event:Connect(function(player, mode)
		local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		spawnBoss(mode == 1 and root and root.Position or nil)
	end)

	while true do
		task.wait(5)
		local now = os.clock()
		-- 다음 보스가 나올 서버 시각 (BossUI가 3분 전부터 알려 준다). 보스가 있으면 지운다
		ReplicatedStorage:SetAttribute("BossNextAt", (not current and #bosses > 0) and (workspace:GetServerTimeNow() + math.max(0, nextAt - now)) or nil)
		if current then
			if not current.model.Parent then
				current = nil
				nextAt = now + BOSS_INTERVAL
			elseif now > current.untilAt then
				-- 시간 안에 못 잡았다: 사라진다
				local def = MonsterData[current.id]
				active[current.model] = nil
				current.model:Destroy()
				current.point:Destroy()
				current = nil
				setInfo(nil, nil, nil)
				bossRemote:FireAllClients({ state = "gone", name = def.name })
				notifyAll(string.format("【필드 보스】 %s이(가) 모습을 감췄습니다.", def.name))
				nextAt = now + BOSS_INTERVAL
			end
		elseif #bosses > 0 and now >= nextAt and averageLevel() then -- 캐릭터를 고른 사람이 있을 때만
			if not spawnBoss() then
				nextAt = now + 30 -- 자리를 못 찾았으면 잠시 뒤 다시
			end
		end
	end
end)

