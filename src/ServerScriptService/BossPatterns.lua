-- ModuleScript | 위치: ServerScriptService > BossPatterns
-- 토벌 보스(MonsterData patterns = true)의 패턴. MonsterSpawner AI 루프가 틱마다 BossPatterns.tick을 부른다.
-- 패턴을 쓰는 동안 m.windupUntil을 걸어 보스가 멈춰 서고, 끝나면 평소처럼 쫓아와 벤다.
--
-- 천마(heavenly_demon) 국면
--   1국면 (체력 100~60%)  천마군림(발밑 원) · 천마파천(도넛: 보스 곁 검은 원만 안전) · 천마검강(부채꼴 검기) · 혈우(발밑 추적 원 3번)
--   60%  혈영소환: 혈마검수·교도를 불러내고, 그들이 살아 있는 동안 호신강기(받는 피해 25%)
--   2국면 (60~25%)  패턴 간격이 짧아지고, 군림 → 파천이 이어진다 (밖으로 나갔다가 바로 안으로)
--   25%  천마해체대법: 5초 동안 기를 모은다. 금빛 원 두 개 안에 있지 않으면 최대 체력의 75% 피해
--   3국면 (25~0%)  광폭: 간격 더 짧게, 경고 시간 15% 짧게, 검강 5갈래, 피해 1.2배
-- 피해는 최대 체력 비율로 준다 (방어구는 절반만 줄여 준다): 장비가 좋아도 패턴을 피해야 산다.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatRules = require(ReplicatedStorage:WaitForChild("CombatRules"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local CombatFx = require(script.Parent:WaitForChild("CombatFx"))
local Api = require(script.Parent:WaitForChild("ServerApi"))

local P = {}

local RED = Color3.fromRGB(255, 50, 40)
local DARK = Color3.fromRGB(40, 0, 30)
local GOLD = Color3.fromRGB(255, 210, 90)
local RANGE = 90 -- 이 거리 안의 플레이어만 패턴에 맞는다

local ctx -- MonsterSpawner가 넘겨 준다: { spawnAdd = function(id, pos) -> model, point, despawnAdd = function(model, point), groundY = function(pos) -> y }

function P.init(c)
	ctx = c
end

local function alive(model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	return model.Parent ~= nil and hum ~= nil and hum.Health > 0
end

-- 천마가 초식 이름을 외친다: 머리 위 말풍선 (CombatFx.say)
local function shout(root, text, color)
	local model = root and root.Parent
	if model and model:IsA("Model") then
		CombatFx.say(model, text, color or Color3.fromRGB(255, 80, 60))
	else
		CombatRules.showDamage(root, text, color or Color3.fromRGB(255, 80, 60), true)
	end
end

-- 바닥 표시: 원판 (Cylinder를 눕힌다)
local function disc(center, radius, color, transparency, y)
	local d = Instance.new("Part")
	d.Name = "BossTelegraph"
	d.Shape = Enum.PartType.Cylinder
	d.Size = Vector3.new(0.2, radius * 2, radius * 2)
	d.CFrame = CFrame.new(center + Vector3.new(0, y or 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
	d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
	d.Material = Enum.Material.Neon
	d.Color = color
	d.Transparency = transparency
	d.Parent = workspace
	return d
end

-- 차오르는 원판 (경고 시간 동안 안쪽이 바깥 크기까지 커진다)
local function fillDisc(center, radius, color, warn)
	local outer = disc(center, radius, color, 0.75)
	local inner = disc(center, 0.25, color, 0.45, 0.2)
	TweenService:Create(inner, TweenInfo.new(warn, Enum.EasingStyle.Linear), { Size = Vector3.new(0.25, radius * 2, radius * 2) }):Play()
	return { outer, inner }
end

-- 직사각형 (origin에서 dir 쪽으로 length, 폭 width)
local function fillRect(origin, dir, length, width, warn)
	local cf = CFrame.lookAt(origin, origin + dir)
	local function bar(len, t)
		local b = Instance.new("Part")
		b.Name = "BossTelegraph"
		b.Size = Vector3.new(width, 0.2, len)
		b.CFrame = cf * CFrame.new(0, 0.15, -len / 2)
		b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = true, false, false, false, false
		b.Material = Enum.Material.Neon
		b.Color = RED
		b.Transparency = t
		b.Parent = workspace
		return b
	end
	local outer = bar(length, 0.75)
	local inner = bar(0.5, 0.45)
	TweenService:Create(inner, TweenInfo.new(warn, Enum.EasingStyle.Linear), {
		Size = Vector3.new(width, 0.2, length),
		CFrame = cf * CFrame.new(0, 0.2, -length / 2),
	}):Play()
	return { outer, inner }, cf
end

local function clear(parts)
	for _, p in ipairs(parts) do
		p:Destroy()
	end
end

-- 터지는 충격파 연출
local function burst(center, radius, color, noMob)
	if not noMob then
		CombatFx.mob("disc", { pos = center, r = radius, color = color, big = radius >= 17 })
	end
	local w = disc(center, 1, color, 0.2, 0.3)
	TweenService:Create(w, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.4, radius * 2.2, radius * 2.2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(w, 0.5)
end

-- 패턴 대상 (살아 있고, 안전지대 밖이고, 보스 가까이 있는 플레이어)
local function victims(root)
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hum and hrp and hum.Health > 0 and not WorldConfig.isInSafeZone(hrp.Position)
			and (hrp.Position - root.Position).Magnitude <= RANGE then
			table.insert(list, { char = char, hum = hum, root = hrp })
		end
	end
	return list
end

-- 최대 체력 비율 피해 (방어구 감소는 절반만)
local function hurt(st, v, pct, center, color)
	local reduction = v.char:GetAttribute("DamageReduction") or 0
	local damage = v.hum.MaxHealth * pct * st.mult * (1 - reduction * 0.5)
	-- 리니지 AC 방어: 맞을 때마다 0~(10-AC)/직업 계수를 뺀다 (최대 체력 비율 피해라 AC 영향은 작다)
	damage -= CombatRules.acDefense(v.char:GetAttribute("AC") or 10, v.char:GetAttribute("ACDiv") or 3)
	damage = math.max(1, math.floor(damage))
	v.hum:TakeDamage(damage)
	CombatRules.showDamage(v.root, tostring(damage), color or RED)
	CombatFx.hit({ kind = "player", model = v.char, root = v.root }, center, Color3.fromRGB(255, 110, 80))
end

local function flat(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function signal(model, warn)
	model:SetAttribute("WindupTime", warn)
	model:SetAttribute("Windup", (model:GetAttribute("Windup") or 0) + 1)
end

-- 스킬 동작 신호: 클라이언트(MonsterAnim)가 이름에 맞는 동작(기 모으기 → 때리기)을 한다
local function skill(model, name, dur)
	model:SetAttribute("SkillName", name)
	model:SetAttribute("SkillTime", dur)
	model:SetAttribute("Skill", (model:GetAttribute("Skill") or 0) + 1)
	local root = model.PrimaryPart
	if root then
		CombatFx.mob("charge", { pos = root.Position - Vector3.new(0, root.Size.Y / 2, 0), color = RED, t = dur })
	end
end

local function strike(model)
	model:SetAttribute("Attack", (model:GetAttribute("Attack") or 0) + 1)
end

local function feet(root, def)
	return Vector3.new(root.Position.X, root.Position.Y - def.size / 2, root.Position.Z)
end

---------------------------------------------------------------- 패턴
local patterns = {}

-- 천마군림: 발밑 큰 원 → 밖으로
function patterns.gunrim(model, root, def, st, target, delay0)
	local warn = 1.4 * st.warnMult
	local r = 17
	task.delay(delay0 or 0, function()
		if not alive(model) then
			return
		end
		local center = feet(root, def)
		local parts = fillDisc(center, r, RED, warn)
		signal(model, warn)
		skill(model, "gunrim", warn)
		shout(root, "천마군림(天魔君臨)!")
		task.delay(warn, function()
			clear(parts)
			if not alive(model) then
				return
			end
			strike(model)
			burst(center, r, Color3.fromRGB(255, 160, 110))
			for _, v in ipairs(victims(root)) do
				if flat(v.root.Position, center) <= r and math.abs(v.root.Position.Y - center.Y) < 14 then
					hurt(st, v, 0.32, center)
				end
			end
		end)
	end)
	return (delay0 or 0) + warn
end

-- 천마파천: 보스 곁 검은 원(반지름 7)만 안전, 그 바깥 30까지 전부 피해 → 안으로
function patterns.pacheon(model, root, def, st, target, delay0)
	local warn = 1.6 * st.warnMult
	local rIn, rOut = 7, 30
	task.delay(delay0 or 0, function()
		if not alive(model) then
			return
		end
		local center = feet(root, def)
		local parts = fillDisc(center, rOut, RED, warn)
		local safe = disc(center, rIn, DARK, 0.15, 0.3) -- 검은 원: 여기는 안전
		table.insert(parts, safe)
		signal(model, warn)
		skill(model, "pacheon", warn)
		shout(root, "천마파천(天魔破天)!", Color3.fromRGB(200, 120, 255))
		task.delay(warn, function()
			clear(parts)
			if not alive(model) then
				return
			end
			strike(model)
			burst(center, rOut, Color3.fromRGB(190, 60, 255), true)
			CombatFx.mob("donut", { pos = center, r1 = rIn, r2 = rOut, color = Color3.fromRGB(190, 60, 255) })
			for _, v in ipairs(victims(root)) do
				local d = flat(v.root.Position, center)
				if d > rIn and d <= rOut and math.abs(v.root.Position.Y - center.Y) < 14 then
					hurt(st, v, 0.32, center, Color3.fromRGB(210, 120, 255))
				end
			end
		end)
	end)
	return (delay0 or 0) + warn
end

-- 천마검강: 노리는 대상 쪽으로 부채꼴 검기 (1·2국면 3갈래, 3국면 5갈래)
function patterns.geomgang(model, root, def, st, target)
	local warn = 1.15 * st.warnMult
	local origin = feet(root, def)
	local aim = target and Vector3.new(target.pos.X - origin.X, 0, target.pos.Z - origin.Z) or root.CFrame.LookVector
	if aim.Magnitude < 0.1 then
		aim = Vector3.new(0, 0, -1)
	end
	aim = aim.Unit
	local angles = st.phase >= 3 and { -50, -25, 0, 25, 50 } or { -28, 0, 28 }
	local L, W = 50, 7
	local rects = {}
	local all = {}
	for _, a in ipairs(angles) do
		local dir = CFrame.Angles(0, math.rad(a), 0):VectorToWorldSpace(aim)
		local parts, cf = fillRect(origin, dir, L, W, warn)
		table.insert(rects, cf)
		for _, p in ipairs(parts) do
			table.insert(all, p)
		end
	end
	signal(model, warn)
	skill(model, "geomgang", warn)
	shout(root, "천마검강(天魔劍罡)!")
	task.delay(warn, function()
		clear(all)
		if not alive(model) then
			return
		end
		strike(model)
		for _, cf in ipairs(rects) do
			CombatFx.mob("rect", { pos = origin, dir = cf.LookVector, len = L, w = W, color = RED })
		end
		for _, v in ipairs(victims(root)) do
			for _, cf in ipairs(rects) do
				local l = cf:PointToObjectSpace(v.root.Position)
				if math.abs(l.X) <= W / 2 + 0.8 and l.Z <= 0 and -l.Z <= L and math.abs(l.Y) < 14 then
					hurt(st, v, 0.26, v.root.Position)
					break
				end
			end
		end
	end)
	return warn
end

-- 혈우: 모든 플레이어 발밑에 원이 세 번 따라 붙는다 → 계속 움직여야 한다
function patterns.hyeolu(model, root, def, st)
	local warn = 1.2 * st.warnMult
	local r = 7
	local waves = 3
	local gap = 0.8
	signal(model, warn)
	skill(model, "hyeolu", (waves - 1) * gap + warn)
	shout(root, "혈우(血雨)!", Color3.fromRGB(255, 40, 60))
	for w = 0, waves - 1 do
		task.delay(w * gap, function()
			if not alive(model) then
				return
			end
			for _, v in ipairs(victims(root)) do
				local center = Vector3.new(v.root.Position.X, v.root.Position.Y - 3, v.root.Position.Z)
				local parts = fillDisc(center, r, Color3.fromRGB(220, 20, 40), warn)
				task.delay(warn, function()
					clear(parts)
					if not alive(model) then
						return
					end
					burst(center, r, Color3.fromRGB(255, 60, 70))
					for _, u in ipairs(victims(root)) do
						if flat(u.root.Position, center) <= r and math.abs(u.root.Position.Y - center.Y) < 10 then
							hurt(st, u, 0.14, center)
						end
					end
				end)
			end
		end)
	end
	return (waves - 1) * gap + warn
end

-- 혈영소환 (60%): 부하를 부르고, 그들이 살아 있는 동안 호신강기 (최대 25초)
function patterns.sohwan(model, root, def, st)
	shout(root, "혈영소환(血影召喚)! 호신강기!", Color3.fromRGB(255, 200, 120))
	signal(model, 1)
	skill(model, "sohwan", 1.6)
	local adds = {}
	st.adds = {}
	local ids = { "demon_blade", "demon_blade", "demon_cultist", "demon_cultist" }
	for i, id in ipairs(ids) do
		local a = (i / #ids) * math.pi * 2
		local p = root.Position + Vector3.new(math.cos(a) * 14, 0, math.sin(a) * 14)
		local add, point
		if ctx then
			add, point = ctx.spawnAdd(id, p)
		end
		if add then
			table.insert(adds, add)
			table.insert(st.adds, { add, point })
		end
	end
	-- 호신강기: 받는 피해 25%, 금빛 막
	model:SetAttribute("DamageTakenMult", 0.25)
	local shield = Instance.new("Part")
	shield.Name = "BossShield"
	shield.Shape = Enum.PartType.Ball
	shield.Size = Vector3.new(def.size * 1.7, def.size * 1.7, def.size * 1.7)
	shield.Anchored, shield.CanCollide, shield.CanQuery, shield.CanTouch, shield.CastShadow = true, false, false, false, false
	shield.Material = Enum.Material.ForceField
	shield.Color = GOLD
	shield.Transparency = 0.2
	shield.CFrame = root.CFrame
	shield.Parent = model
	local t0 = os.clock()
	task.spawn(function()
		while alive(model) and os.clock() - t0 < 25 do
			local any = false
			for _, a in ipairs(adds) do
				if alive(a) then
					any = true
				end
			end
			if not any then
				break
			end
			shield.CFrame = root.CFrame
			task.wait(0.1)
		end
		shield:Destroy()
		if model.Parent then
			model:SetAttribute("DamageTakenMult", nil)
			if alive(model) then
				shout(root, "호신강기가 깨졌다!", Color3.fromRGB(200, 230, 255))
			end
		end
	end)
	return 1.2
end

-- 천마해체대법 (25%): 5초 동안 기를 모은다. 금빛 원 두 개 안에 있지 않으면 최대 체력의 75%
function patterns.haeche(model, root, def, st)
	local warn = 5
	local center = feet(root, def)
	local parts = fillDisc(center, 34, Color3.fromRGB(120, 0, 20), warn)
	local safes = {}
	local base = math.random() * math.pi * 2
	for i = 0, 1 do
		local a = base + i * math.pi + (math.random() - 0.5) * 0.8
		local d = 16 + math.random() * 10
		local x, z = center.X + math.cos(a) * d, center.Z + math.sin(a) * d
		local y = ctx and ctx.groundY(Vector3.new(x, center.Y, z)) or center.Y
		local c = Vector3.new(x, y, z)
		table.insert(safes, c)
		table.insert(parts, disc(c, 6, GOLD, 0.25, 0.35))
	end
	signal(model, warn)
	skill(model, "haeche", warn)
	shout(root, "천마해체대법(天魔解體大法)! 금빛 원으로!", GOLD)
	task.delay(warn, function()
		clear(parts)
		if not alive(model) then
			return
		end
		strike(model)
		burst(center, 40, Color3.fromRGB(255, 40, 30))
		for _, v in ipairs(victims(root)) do
			local safe = false
			for _, c in ipairs(safes) do
				if flat(v.root.Position, c) <= 6.5 then
					safe = true
				end
			end
			if not safe then
				hurt(st, v, 0.75, center)
			end
		end
		st.phase = 3
		st.warnMult, st.mult = 0.85, 1.2
		shout(root, "광폭(狂暴)!", Color3.fromRGB(255, 30, 30))
	end)
	return warn + 0.4
end

---------------------------------------------------------------- 진행
local states = setmetatable({}, { __mode = "k" }) -- [model] = 패턴 상태

local ORDER = {
	[1] = { "gunrim", "geomgang", "pacheon", "hyeolu" },
	[2] = { "combo", "geomgang", "hyeolu", "pacheon", "geomgang" },
	[3] = { "combo", "geomgang", "hyeolu", "gunrim", "geomgang", "pacheon" },
}
local INTERVAL = { 5.5, 4.2, 3.2 } -- 패턴 사이 (경고 시간을 뺀 쉬는 틈)

-- MonsterSpawner AI 루프에서 틱마다. target: 지금 노리는 플레이어 스냅샷 (없으면 nil)
function P.tick(model, m, root, def, target, now)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local st = states[model]
	-- 전멸·도망으로 제자리에 돌아가 체력이 다 찼다: 처음 국면부터 다시
	--   남아 있던 부하도 치운다 (예전에는 남아서, 다시 도전할 때마다 부하가 4마리씩 쌓였다)
	if st and st.summoned and hum and hum.Health >= hum.MaxHealth then
		for _, e in ipairs(st.adds or {}) do
			if alive(e[1]) and ctx and ctx.despawnAdd then
				ctx.despawnAdd(e[1], e[2])
			end
		end
		st = nil
	end
	if not st then
		st = { phase = 1, idx = 0, warnMult = 1, mult = 1, next = now + 4 }
		states[model] = st
	end
	if not target then
		return false
	end
	if m.windupUntil and now < m.windupUntil then
		return true
	end
	local ratio = hum and hum.Health / hum.MaxHealth or 1
	local name
	if not st.summoned and ratio <= 0.6 then
		st.summoned = true
		st.phase = math.max(st.phase, 2)
		name = "sohwan"
	elseif not st.dissolved and ratio <= 0.25 then
		st.dissolved = true
		name = "haeche"
	elseif now >= st.next then
		local list = ORDER[st.phase]
		st.idx = st.idx % #list + 1
		name = list[st.idx]
	else
		return false
	end
	local busy
	if name == "combo" then
		-- 군림(밖으로) 이 터지자마자 파천(안으로)
		local t1 = patterns.gunrim(model, root, def, st, target)
		busy = patterns.pacheon(model, root, def, st, target, t1 + 0.1)
	else
		busy = patterns[name](model, root, def, st, target)
	end
	m.windupUntil = now + busy + 0.2
	st.next = now + busy + INTERVAL[st.phase]
	return true
end

---------------------------------------------------------------- 보상
-- 토벌 보상: 준 피해 비율만큼. 1~3위는 주문서 추가. (막타 보상·드롭은 평소 처치와 같이 따로 나온다)
function P.rewards(def, contrib, killerId)
	local ranking = {}
	for uid, dmg in pairs(contrib) do
		table.insert(ranking, { uid = uid, dmg = dmg })
	end
	table.sort(ranking, function(a, b)
		return a.dmg > b.dmg
	end)
	local goldAvg = (def.gold[1] + def.gold[2]) / 2
	local names = {}
	for i, r in ipairs(ranking) do
		local player = Players:GetPlayerByUserId(r.uid)
		local share = math.clamp(r.dmg / def.hp, 0, 1)
		local data = player and Api.ready and Api.getData(player)
		if data and share >= 0.02 then
			local exp = math.floor(def.exp * (0.5 + share))
			local gold = math.floor(goldAvg * (0.4 + share))
			data.gold += gold
			-- 주문서는 귀하다 (리니지식): 1위 무기 2·방어구 1·장신구 1, 2~3위 무기 1, 나머지는 없음
			local got = {}
			local function give(id, k, label)
				if k > 0 then
					Api.addItem(data, id, k)
					table.insert(got, label .. " " .. k .. "장")
				end
			end
			give("scroll_enhance", i == 1 and 2 or (i <= 3 and 1 or 0), "무기 강화부적")
			give("scroll_armor", i == 1 and 1 or 0, "방어구 강화부적")
			give("scroll_accessory", i == 1 and 1 or 0, "장신구 강화부적")
			Api.notify(player, string.format("【천마 토벌】 기여도 %d%% (%d위) — 경험치 %d · 금전 %d%s",
				math.floor(share * 100 + 0.5), i, exp, gold, #got > 0 and (" · " .. table.concat(got, " · ")) or ""))
			if Api.addRecord then
				Api.addRecord(player, data, "bosses", 1)
			end
			Api.grantExp(player, data, exp)
			Api.pushState(player)
			if #names < 3 then
				table.insert(names, player.DisplayName)
			end
		end
	end
	if Api.ready then
		local killer = killerId and Players:GetPlayerByUserId(killerId)
		local text = string.format("【천마 토벌】 천마가 쓰러졌습니다! 마지막 일격: %s%s",
			killer and killer.DisplayName or "누군가", #names > 0 and (" · 공로: " .. table.concat(names, ", ")) or "")
		for _, p in ipairs(Players:GetPlayers()) do
			Api.notify(p, text)
		end
	end
end

function P.announceSpawn()
	if not Api.ready then
		return
	end
	for _, p in ipairs(Players:GetPlayers()) do
		Api.notify(p, "【천마】 천마신교 총단 안마당에 천마가 강림했습니다. (권장 Lv.28 이상, 여럿이 함께)")
	end
end

return P
