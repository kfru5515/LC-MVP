-- Script | 위치: ServerScriptService > GameServer
-- 리모트, 접속/퇴장, 직업 선택, 스킬(F1~F10), MP/버프, 전투, 협의(俠義, 예전 라우풀), 마두(풀카오틱) 사망 패널티,
-- 장비 12칸, 바닥 드롭 줍기, 강화부적, 문파 창설, 채팅
-- 모든 중요 판정은 서버에서만 처리한다 (클라이언트는 요청만 보냄)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TextService = game:GetService("TextService")
local Debris = game:GetService("Debris")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local ItemData = require(ReplicatedStorage:WaitForChild("ItemData"))
local MonsterData = require(ReplicatedStorage:WaitForChild("MonsterData"))
local CombatRules = require(ReplicatedStorage:WaitForChild("CombatRules"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local WorldMap = require(ReplicatedStorage:WaitForChild("WorldMap"))
local JobData = require(ReplicatedStorage:WaitForChild("JobData"))
local WeaponModels = ReplicatedStorage:WaitForChild("WeaponModels")
local Motions = require(ReplicatedStorage:WaitForChild("Motions"))
local Costumes = require(ReplicatedStorage:WaitForChild("Costumes"))
local Titles = require(ReplicatedStorage:WaitForChild("Titles"))
local SectArts = require(ReplicatedStorage:WaitForChild("SectArts")) -- 문파 비전 (장착한 것의 효과)
local Growth = require(ReplicatedStorage:WaitForChild("Growth")) -- 오늘의 수련장·주말 이벤트·복귀·친구 보너스 배율

-- 무기를 드는 방향 (ItemData의 hold 값). 손 기준 회전.
--   forward: 날 끝이 앞으로 (검·창)
--   up     : 날 끝이 위로 (활·지팡이·피리)
--   down   : 끝이 아래로
local WEAPON_HOLD = {
	forward = CFrame.new(),
	up = CFrame.Angles(math.rad(90), 0, 0),
	down = CFrame.Angles(math.rad(-90), 0, 0),
	fan = CFrame.Angles(math.rad(45), 0, 0), -- 날이 앞·위 45도. 팔을 앞으로 뻗으면 부채 면이 정면을 본다
}
-- hold = "chest" (현악기, R15): 왼손에 붙여 배 앞에 가로로 받친다. 줄이 앞·위를 향한다.
-- (Motions.strum의 왼팔 자세에서 악기가 배 앞 가로가 되도록 관절 계산으로 구한 값)
local WEAPON_ZITHER = CFrame.new(1.165, -0.012, -0.514, -0.1227, 0.0223, 0.9922, -0.9658, 0.2276, -0.1246, -0.2286, -0.9735, -0.0064)
-- hold = "chest" (현악기): 몸통 기준 위치. 가슴 앞에 가로로, 줄이 앞·위를 향하게
local WEAPON_CHEST = CFrame.new(0, -0.5, -1.15) * CFrame.lookAt(Vector3.zero, Vector3.new(-1, -0.18, 0), Vector3.new(0, 0.55, -1).Unit)
local WEAPON_CHEST_R6 = CFrame.new(0, -0.2, -1.15) * CFrame.lookAt(Vector3.zero, Vector3.new(-1, -0.18, 0), Vector3.new(0, 0.55, -1).Unit)
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local CombatFx = require(script.Parent:WaitForChild("CombatFx"))
local ArmorLooks = require(script.Parent:WaitForChild("ArmorLooks"))

Players.CharacterAutoLoads = false -- 캐릭터를 선택하면 그때 생성한다

local ATTACK_COOLDOWN = 0.8
local PICKUP_RANGE = 12
local DROP_OWNER_SECONDS = 10 -- 처치한 사람만 줍을 수 있는 시간
local DROP_LIFETIME = 90 -- 바닥에 남아 있는 시간
local BASE_WALKSPEED = 20
-- 경공(질주·보법·이단 점프): 기력(氣)을 써서 빨리 움직인다
local STAMINA_MAX = 100
local SPRINT_BONUS = 12 -- 질주 중 추가 이동 속도
local MOUNT_SPRINT_BONUS = 8 -- 말 위에서 질주(Shift)하면 더 붙는 속도 (걷는 질주보다 작게)
local SPRINT_DRAIN = 16 -- 질주 중 초당 기력 소모
local STAMINA_REGEN = 32 -- 쉬는 동안 초당 기력 회복
local REGEN_DELAY = 0.7 -- 마지막으로 기력을 쓴 뒤 회복이 시작되기까지
local DASH_COST = 22
local DASH_COOLDOWN = 0.85
local DJUMP_COST = 16

-- 협의(俠義) 규칙: -100(마두) ~ 100(대협). 0보다 낮으면 사도(邪道). 저장 이름은 예전 그대로 data.lawful. 아래 수치는 임시 값이다.
local LAWFUL_MIN, LAWFUL_MAX = -100, 100
local LAWFUL_PER_KILL = 1 -- 몬스터 처치 시 성향 상승
local LAWFUL_PK_PENALTY = 30 -- 카오틱이 아닌 플레이어를 죽였을 때 성향 하락
local PK_CREDIT_SECONDS = 15 -- 마지막 공격 후 이 시간 안에 죽으면 공격자가 PK로 기록됨
local NEWBIE_PROTECT_LEVEL = 10 -- 초보 보호: 이 레벨 이하는 다른 플레이어를 공격할 수도, 공격받을 수도 없다 (2026-12-30)

-- 풀카오틱 사망 패널티
--   chance : 아이템을 잃을 확률 (90%)
--   second : 잃을 때 2개로 늘어날 확률 (10%)
--   third  : 2개일 때 3개로 늘어날 확률 (10%)
--   dropRatio : 잃은 아이템이 바닥에 떨어질 확률 (나머지는 소멸)
local CHAOTIC_LOSS = { chance = 0.9, second = 0.1, third = 0.1, dropRatio = 0.5 }

local CLAN_NAME_MIN, CLAN_NAME_MAX = 2, 8

---------------------------------------------------------------------
-- 리모트 / 이벤트 / 폴더
---------------------------------------------------------------------
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local function newRemote(name)
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r
end

local attackRemote = newRemote("AttackRequest") -- C -> S (몬스터 또는 플레이어 캐릭터 Model)
local skillRemote = newRemote("SkillRequest") -- C -> S (슬롯 번호, 대상 Model 또는 nil)
local useScrollRemote = newRemote("UseScrollRequest") -- C -> S (scrollUid, weaponUid)
local enhanceResultRemote = newRemote("EnhanceResult") -- S -> C ({ result = "success"/"fail"/"destroy", id, from, to })
local pickupRemote = newRemote("PickupRequest") -- C -> S (바닥 아이템 Part)
local pvpRemote = newRemote("PvpToggle") -- C -> S
local settingsRemote = newRemote("SettingsSave") -- C -> S (설정 표: SettingsUI)
local equipRemote = newRemote("EquipRequest") -- C -> S (uid)
local unequipRemote = newRemote("UnequipRequest") -- C -> S (슬롯 id)
local statRemote = newRemote("StatRequest") -- C -> S (능력치 이름)
local charListRemote = newRemote("CharList") -- S -> C (캐릭터 5슬롯 요약)
local charCreateRemote = newRemote("CharCreate") -- C -> S (슬롯, 직업 id)
local charSelectRemote = newRemote("CharSelect") -- C -> S (슬롯)
local charDeleteRemote = newRemote("CharDelete") -- C -> S (슬롯)
local charSwitchRemote = newRemote("CharSwitch") -- C -> S (캐릭터 선택 화면으로)
local hotbarSetRemote = newRemote("HotbarSet") -- C -> S (칸 번호, 스킬id / "item:id" / nil)
local useItemRemote = newRemote("UseItem") -- C -> S (아이템 uid)
local npcOpenRemote = newRemote("NpcOpen") -- S -> C (NPC id) / Npcs 스크립트가 보냄
local shopBuyRemote = newRemote("ShopBuy") -- C -> S (npcId, 아이템 id, 수량)
local shopSellRemote = newRemote("ShopSell") -- C -> S (npcId, uid, 수량)
local npcServiceRemote = newRemote("NpcService") -- C -> S (npcId, 서비스)
local clanCreateRemote = newRemote("ClanCreate") -- C -> S (문파 이름)
local chatSendRemote = newRemote("ChatSend") -- C -> S (문자열, Studio 개발 명령 전용. 채팅은 TextChatService)
local stateRequestRemote = newRemote("StateRequest") -- C -> S
local stateRemote = newRemote("StateUpdate") -- S -> C (상태 테이블)
local vitalsRemote = newRemote("VitalsUpdate") -- S -> C (mp, maxMp, 버프 목록)
local skillCooldownRemote = newRemote("SkillCooldown") -- S -> C (슬롯 번호, 재사용 시간)
local notifyRemote = newRemote("Notify") -- S -> C (메시지)
local skillFxRemote = newRemote("SkillFx") -- S -> C (스킬id, 시전자 캐릭터, 연출 정보) / 근처 플레이어에게만
local movementRemote = newRemote("Movement") -- C -> S ("sprint", 켜기/끄기) / ("dash") / ("djump")

local killedEvent = Instance.new("BindableEvent")
killedEvent.Name = "MonsterKilled" -- MonsterSpawner가 (userId, monsterId, 위치)로 호출
killedEvent.Parent = ServerStorage

local groundFolder = Instance.new("Folder")
groundFolder.Name = "GroundItems"
groundFolder.Parent = workspace

local pvpMode = {} -- [player] = true/false (플레이어 공격 모드)
local runtime = {} -- [player] = { mp, buffs, cooldowns, lastAttack, lastSkill }
local clanNames = {} -- 이번 서버에서 사용 중인 문파 이름

-- 문파 이름은 모든 서버를 통틀어 하나뿐이어야 한다 (본거지 점령·녹봉·축복이 이름으로 주인을 가리므로,
-- 다른 서버에서 같은 이름을 만들면 남의 본거지 혜택을 가로챌 수 있다).
-- ClanNames_v1[이름] = 처음 만든 플레이어 UserId. 같은 사람은 다시 쓸 수 있다.
local clanStore = nil
pcall(function()
	clanStore = DataStoreService:GetDataStore("ClanNames_v1")
end)
local function claimClanName(name, userId)
	if not clanStore then
		return RunService:IsStudio() -- 저장소를 못 쓰면 Studio 시험에서만 허용
	end
	local taken = false
	local ok = pcall(function()
		clanStore:UpdateAsync(name, function(old)
			if old ~= nil and old ~= userId then
				taken = true
				return nil -- 남의 이름: 바꾸지 않는다
			end
			return userId
		end)
	end)
	if not ok then
		return RunService:IsStudio() -- 저장소 오류: 실서버에서는 확인할 수 없으니 거절
	end
	return not taken
end

-- 같은 요청을 짧은 간격으로 반복하지 못하게 한다 (DataStore 저장을 부르는 요청·토글 연타 방지)
local lastRequest = {} -- [player][key] = os.clock()
local function throttled(player, key, interval)
	local now = os.clock()
	local t = lastRequest[player]
	if not t then
		t = {}
		lastRequest[player] = t
	end
	if t[key] and now - t[key] < interval then
		return true
	end
	t[key] = now
	return false
end
Players.PlayerRemoving:Connect(function(player)
	lastRequest[player] = nil
end)

-- 클라이언트가 보낸 수가 정상적인 유한한 수인지 (NaN·무한대는 비교를 모두 통과해 금전을 망가뜨린다)
local function finiteNumber(v)
	return typeof(v) == "number" and v == v and v > -math.huge and v < math.huge
end
local useConsumable -- 아래에서 정의
local handleDeath -- 아래에서 정의 (setupCharacter보다 뒤에 있는 함수를 쓰기 위한 선언)

local function rt(player)
	local r = runtime[player]
	if not r then
		r = { mp = 0, buffs = {}, cooldowns = {}, lastAttack = 0, lastSkill = 0 }
		runtime[player] = r
	end
	return r
end

local function notify(player, text)
	notifyRemote:FireClient(player, text)
end

---------------------------------------------------------------------
-- 인벤토리 / 장비 유틸
---------------------------------------------------------------------
local function expToNext(level)
	return CombatRules.expToNext(level) -- 50 × 레벨² × 배율 (Lv11부터 늘어난다)
end

local function findItem(data, uid)
	if not uid then
		return nil
	end
	for _, it in ipairs(data.inventory) do
		if it.uid == uid then
			return it
		end
	end
	return nil
end

-- 무기 칸은 예전 저장 데이터와 호환되도록 equippedUid를 그대로 쓴다.
local function getSlotUid(data, slot)
	if slot == "weapon" then
		return data.equippedUid
	end
	return data.equipment[slot]
end

local function setSlotUid(data, slot, uid)
	if slot == "weapon" then
		data.equippedUid = uid
	else
		data.equipment[slot] = uid
	end
end

local validSlots = {}
for _, s in ipairs(ItemData.slots) do
	validSlots[s.id] = true
end

local function removeItem(data, uid)
	for i, it in ipairs(data.inventory) do
		if it.uid == uid then
			table.remove(data.inventory, i)
			break
		end
	end
	for _, s in ipairs(ItemData.slots) do
		if getSlotUid(data, s.id) == uid then
			setSlotUid(data, s.id, nil)
		end
	end
end

local function addItem(data, itemId, count)
	local def = ItemData.items[itemId]
	if def.stackable then
		for _, it in ipairs(data.inventory) do
			if it.id == itemId then
				it.count = (it.count or 0) + count
				return it
			end
		end
		local it = { uid = PlayerData.NewUid(data), id = itemId, enhance = 0, count = count }
		table.insert(data.inventory, it)
		return it
	end

	local it = { uid = PlayerData.NewUid(data), id = itemId, enhance = 0 }
	table.insert(data.inventory, it)
	if def.type == "weapon" and not data.equippedUid and (not def.job or def.job == data.job) then
		data.equippedUid = it.uid
	end
	return it
end

-- 장착한 장비의 보너스 합계 (hp, dmg)
local function equipBonus(data)
	local hp, dmg = 0, 0
	for _, s in ipairs(ItemData.slots) do
		local item = findItem(data, getSlotUid(data, s.id))
		if item then
			local def = ItemData.items[item.id]
			local bonus = def.bonus
			if bonus then
				hp += bonus.hp or 0
				dmg += bonus.dmg or 0
			end
			local _, extraHp, extraDmg = ItemData.enhanceBonus(def, item.enhance)
			hp += extraHp
			dmg += extraDmg
		end
	end
	return hp, dmg
end

-- 방어력: 장착한 방어구의 def + 방어구 강화
local function defenseOf(data)
	local total = 0
	for _, s in ipairs(ItemData.slots) do
		local item = findItem(data, getSlotUid(data, s.id))
		if item then
			local def = ItemData.items[item.id]
			total += def.def or 0
			total += (ItemData.enhanceBonus(def, item.enhance))
		end
	end
	return total
end

-- AC = 10 - 방어구 방어력 - 덱스 AC
local function acOf(data)
	return 10 - defenseOf(data) - CombatRules.dexAc(data.stats.dex or 10)
end

---------------------------------------------------------------------
-- 직업 기반 수치
---------------------------------------------------------------------
local function jobOf(data)
	return data.job and JobData.jobs[data.job] or nil
end

local function maxHpOf(data)
	local job = jobOf(data)
	local hpBonus = equipBonus(data)
	local base = CombatRules.maxHp(data.level, data.stats.con)
	local artHp = 1 + SectArts.totals(data).hpPct -- 비전 (소림 역근경)
	return math.floor((math.floor(base * (job and job.hpMult or 1)) + hpBonus) * artHp)
end

local function maxMpOf(data)
	local job = jobOf(data)
	local base = CombatRules.maxMp(data.level, data.stats.int, data.stats.wis)
	return math.floor(base * (job and job.mpMult or 1))
end

---------------------------------------------------------------------
-- 버프 / MP 동기화
---------------------------------------------------------------------
local function buffTotals(player)
	local r = rt(player)
	local totals = { dmg = 0, hit = 0, speed = 0, reduction = 0 }
	local now = os.clock()
	for id, b in pairs(r.buffs) do
		if b.expires <= now then
			r.buffs[id] = nil
		else
			totals.dmg += b.dmg or 0
			totals.hit += b.hit or 0
			totals.speed += b.speed or 0
			totals.reduction += b.reduction or 0
		end
	end
	-- 장착한 문파 비전 (늘 켜져 있는 효과)
	local art = SectArts.totals(PlayerData.Get(player))
	totals.dmg += art.dmg
	totals.hit += art.hit
	totals.speed += art.speed
	totals.reduction += art.reduction
	totals.reduction = math.min(0.8, totals.reduction)
	return totals
end

-- 버프 효과를 캐릭터에 반영 (이동 속도, 받는 피해 감소)
local function applyBuffEffects(player)
	local totals = buffTotals(player)
	local char = player.Character
	if not char then
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		local r = rt(player)
		if r.moveLockUntil and os.clock() < r.moveLockUntil then
			hum.WalkSpeed = 0 -- 공격 모션 중에는 멈춰 있는다
		else
			local skin = char:GetAttribute("Mounted")
			local mounted = skin ~= nil
			local sprint = (r.sprinting and (r.stamina or STAMINA_MAX) > 0) and (mounted and MOUNT_SPRINT_BONUS or SPRINT_BONUS) or 0
			-- 탈것마다 빠르기가 다르다 (ItemData speed: 준마 16 … 기린 23)
			hum.WalkSpeed = BASE_WALKSPEED + totals.speed + sprint + (mounted and (char:GetAttribute("MountSpeed") or ItemData.mountSpeed(skin)) or 0)
		end
	end
	-- 받는 피해: 방어구는 AC(명중을 피하고 맞을 때마다 피해를 조금 막는다), 버프는 비율로 줄인다
	local data = PlayerData.Get(player)
	char:SetAttribute("DamageReduction", math.min(0.8, totals.reduction))
	if data then
		char:SetAttribute("AC", acOf(data))
		char:SetAttribute("ACDiv", CombatRules.AC_DIV[data.job] or 3)
	end
end

-- 공격·스킬 모션이 끝날 때까지 이동·점프를 막는다 (key: Motions 모션 이름, speed: 재생 속도)
local function lockMovement(player, key, speed)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local duration = Motions.length(key) / (speed or 1)
	if duration <= 0 then
		return
	end
	-- 말 위에서 공격·스킬을 쓰면 먼저 내린다 (Mounts)
	if char:GetAttribute("Mounted") then
		local A = require(script.Parent:WaitForChild("ServerApi"))
		if A.dismount then
			A.dismount(player)
		end
	end
	local r = rt(player)
	local untilTime = os.clock() + duration
	r.moveLockUntil = math.max(r.moveLockUntil or 0, untilTime)
	if hum:GetAttribute("BaseJumpPower") == nil then
		hum:SetAttribute("BaseJumpPower", hum.JumpPower)
		hum:SetAttribute("BaseJumpHeight", hum.JumpHeight)
	end
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hum.JumpHeight = 0
	task.delay(duration, function()
		local rr = runtime[player]
		if not rr or player.Character ~= char or not hum.Parent then
			return
		end
		if rr.moveLockUntil and os.clock() + 0.01 >= rr.moveLockUntil then
			rr.moveLockUntil = nil
			hum.JumpPower = hum:GetAttribute("BaseJumpPower") or 50
			hum.JumpHeight = hum:GetAttribute("BaseJumpHeight") or 7.2
			applyBuffEffects(player)
		end
	end)
end

local function pushVitals(player)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	local r = rt(player)
	local now = os.clock()
	local buffs = {}
	for _, b in pairs(r.buffs) do
		if b.expires > now then
			table.insert(buffs, { name = b.name, left = math.ceil(b.expires - now), icon = b.icon, dur = b.dur })
		end
	end
	table.sort(buffs, function(a, b)
		return a.name < b.name
	end)
	vitalsRemote:FireClient(player, r.mp, maxMpOf(data), buffs)
end

---------------------------------------------------------------------
-- 머리 위 이름표 (문파 이름 + 성향 색)
---------------------------------------------------------------------
local function lawfulColor(lawful)
	if lawful <= LAWFUL_MIN then
		return Color3.fromRGB(200, 40, 40)
	elseif lawful < 0 then
		return Color3.fromRGB(240, 130, 130)
	elseif lawful > 0 then
		return Color3.fromRGB(140, 190, 255)
	end
	return Color3.fromRGB(255, 255, 255)
end

local function refreshNameTag(player)
	local char = player.Character
	local data = PlayerData.Get(player)
	local head = char and char:FindFirstChild("Head")
	if not (char and data and head) then
		return
	end

	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- 기본 이름표는 끈다
	end

	local tag = head:FindFirstChild("NameTag")
	if not tag then
		tag = Instance.new("BillboardGui")
		tag.Name = "NameTag"
		tag.Size = UDim2.new(0, 220, 0, 40)
		tag.StudsOffset = Vector3.new(0, 2.9, 0)
		tag.MaxDistance = 90
		tag.AlwaysOnTop = true
		tag.Adornee = head
		tag.Parent = head

		local label = Instance.new("TextLabel")
		label.Name = "Label"
		label.AutoLocalize = false -- 플레이어 이름은 번역하지 않는다
		label.Size = UDim2.new(1, 0, 0, 22)
		label.Position = UDim2.new(0, 0, 1, -22)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.TextSize = 14
		label.TextStrokeTransparency = 0.4
		label.Parent = tag

		-- 칭호 (이름 위 작은 글씨)
		local titleLabel = Instance.new("TextLabel")
		titleLabel.Name = "Title"
		titleLabel.Size = UDim2.new(1, 0, 0, 16)
		titleLabel.BackgroundTransparency = 1
		titleLabel.Font = Enum.Font.GothamBold
		titleLabel.TextSize = 12
		titleLabel.TextStrokeTransparency = 0.3
		titleLabel.Parent = tag
	end

	local best = Titles.best(data)
	local supporter = player:GetAttribute("PassTitle") == true -- 상점 「협객 표식」
	local titleLabel = tag:FindFirstChild("Title")
	if titleLabel then
		if player:GetAttribute("Founder") and not (best and best.rank >= 4) then
			-- 출시 기념 〔개국공신〕 (ReplicatedStorage.Growth). 토벌자 이상 칭호를 얻으면 그쪽을 보인다
			titleLabel.Text = "〔" .. Growth.FOUNDER_TITLE .. "〕"
			titleLabel.TextColor3 = Growth.FOUNDER_COLOR
		elseif best then
			titleLabel.Text = "〔" .. best.name .. "〕"
			titleLabel.TextColor3 = best.color
		elseif supporter then
			titleLabel.Text = "〔협객〕"
			titleLabel.TextColor3 = Color3.fromRGB(240, 198, 112)
		else
			titleLabel.Text = ""
		end
	end

	local label = tag:FindFirstChild("Label")
	local text = player.DisplayName
	if data.clan then
		-- 본거지를 가진 문파는 이름 앞에 旗 (점령한 곳이 여럿이면 旗2 처럼 수)
		local owned = 0
		local hqState = ReplicatedStorage:FindFirstChild("HqState")
		if hqState then
			for key, v in pairs(hqState:GetAttributes()) do
				if v == data.clan and key:sub(-6) == "_owner" then
					owned += 1
				end
			end
		end
		local flag = owned > 1 and ("旗" .. owned .. " ") or (owned == 1 and "旗 " or "")
		text = flag .. "[" .. data.clan .. "] " .. text
	end
	if supporter then
		text = "俠 " .. text
	end
	label.Text = text
	label.TextColor3 = lawfulColor(data.lawful)
	player:SetAttribute("Clan", data.clan) -- 클라이언트 영토 표시가 쓴다
end

-- 사냥 기록 (칭호 조건). n = 0 이면 칭호만 다시 확인한다 (레벨업 등)
local function addRecord(player, data, key, n)
	local before = Titles.best(data)
	data.record = data.record or {}
	if key then
		data.record[key] = (data.record[key] or 0) + (n or 1)
	end
	local after = Titles.best(data)
	if after and (not before or after.rank > before.rank) then
		notify(player, "칭호 획득: 〔" .. after.name .. "〕")
		refreshNameTag(player)
	end
end

local function titleNextText(data)
	local t, progress = Titles.next(data)
	return t and string.format("다음 〔%s〕 %s", t.name, progress) or "모든 칭호를 얻었습니다"
end

---------------------------------------------------------------------
-- 장비 외형: 캐릭터에 간단한 파트를 붙인다 (다른 플레이어에게도 보인다)
-- 장착/해제할 때마다 다시 만든다. 나중에 실제 모델로 바꾸려면 이 함수만 고치면 된다.
---------------------------------------------------------------------
---------------------------------------------------------------------
-- 무기 강화 빛 (ItemData.weaponGlow): +3 은빛 반짝임 → +5 푸른 기운 → +7 보랏빛 불꽃 → +9 붉은 화염 → +10 황금 투기
-- 무기 전체를 감싸는 보이지 않는 상자에서 파티클을 뿜고, +7부터는 휘두를 때 잔상(Trail)이 남는다.
-- 밝기는 은은하게: 화면을 가리지 않도록 빛·파티클 세기를 낮게 잡았다. 클라이언트 설정(SettingsUI)에서 더 줄이거나 끌 수 있다.
-- 모든 강화 빛은 캐릭터의 EquipVisuals 폴더 안에 둔다 (장비를 바꾸거나 벗으면 폴더째 다시 만들어 남지 않는다).
---------------------------------------------------------------------
local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE_TEX = "rbxasset://textures/particles/fire_main.dds"

local function shadeColor(c, k)
	return Color3.new(math.min(1, c.R * k), math.min(1, c.G * k), math.min(1, c.B * k))
end

local FX_IMG = (function()
	local ok, t = pcall(function()
		return require(ReplicatedStorage:WaitForChild("FxTextures"))
	end)
	return ok and type(t) == "table" and t or {}
end)()
for _, k in ipairs({ "bolt", "spark", "flame", "seal", "glow" }) do
	FX_IMG[k] = FX_IMG[k] or ""
end
local function addWeaponGlow(model, level, mounted, torso, folder)
	local tier, glow = ItemData.weaponGlowTier(level)
	if tier == 0 then
		return
	end
	-- 무기 전체를 감싸는 보이지 않는 상자에서 뿜는다 (활·부채처럼 가는 부품 여러 개로 된 무기도 고르게)
	local anchor = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not anchor then
		return
	end
	local boxCf, boxSize = model:GetBoundingBox()
	local main = Instance.new("Part")
	main.Name = "EnhanceVolume"
	main.Size = Vector3.new(math.max(boxSize.X, 0.2), math.max(boxSize.Y, 0.2), math.max(boxSize.Z, 0.2))
	main.CFrame = boxCf
	main.Transparency = 1
	main.CanCollide = false
	main.CanQuery = false
	main.CanTouch = false
	main.Massless = true
	main.CastShadow = false
	main.Parent = model
	local mw = Instance.new("WeldConstraint")
	mw.Part0 = anchor
	mw.Part1 = main
	mw.Parent = main
	-- 상점 「강화 빛 물들이기」로 고른 색 (Monetization이 플레이어 속성 GlowColor에 둔다)
	local owner = torso and Players:GetPlayerFromCharacter(torso.Parent)
	local picked = owner and owner:GetAttribute("GlowColor")
	local c = typeof(picked) == "Color3" and picked or glow.color

	local light = Instance.new("PointLight")
	light.Name = "EnhanceLight"
	light.Color = c
	light.Range = 2 + tier * 0.6
	light.Brightness = 0.12 + tier * 0.06
	light.Shadows = false
	light.Parent = main

	-- 날 전체에서 반짝임
	local s = Instance.new("ParticleEmitter")
	s.Name = "EnhanceSpark"
	s.Texture = SPARK_TEX
	s.Shape = Enum.ParticleEmitterShape.Box
	s.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	s.Color = ColorSequence.new(shadeColor(c, 1.2), c)
	s.LightEmission = 0.6
	s.LightInfluence = 0.3
	s.Rate = ({ 2, 4, 6, 8, 12, 16, 22 })[tier]
	s.Lifetime = NumberRange.new(0.35, 0.7)
	s.Speed = NumberRange.new(0.2, 0.6)
	s.SpreadAngle = Vector2.new(180, 180)
	s.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.14 + tier * 0.02), NumberSequenceKeypoint.new(1, 0) })
	s.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	s.Parent = main

	-- +5: 날을 감싸는 은은한 기운
	if tier >= 2 then
		local a = Instance.new("ParticleEmitter")
		a.Name = "EnhanceAura"
		a.Texture = SPARK_TEX
		a.Shape = Enum.ParticleEmitterShape.Box
		a.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		a.Color = ColorSequence.new(c)
		a.LightEmission = 0.4
		a.LightInfluence = 0.4
		a.Rate = 5 + tier * 2
		a.Lifetime = NumberRange.new(0.25, 0.45)
		a.Speed = NumberRange.new(0, 0.2)
		a.LockedToPart = true
		a.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.12) })
		a.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.82), NumberSequenceKeypoint.new(1, 1) })
		a.Parent = main
	end

	-- +7: 날에서 피어오르는 불꽃 (+9부터 크고 붉게)
	if tier >= 3 then
		local f = Instance.new("ParticleEmitter")
		f.Name = "EnhanceFlame"
		f.Texture = FIRE_TEX
		f.Shape = Enum.ParticleEmitterShape.Box
		f.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		f.Color = ColorSequence.new(shadeColor(c, 1.3), shadeColor(c, 0.6))
		f.LightEmission = 0.55
		f.LightInfluence = 0.3
		f.Rate = ({ 0, 0, 8, 14, 18, 22, 30 })[tier]
		f.Lifetime = NumberRange.new(0.25, 0.5)
		f.Speed = NumberRange.new(0.5, 1.5)
		f.Acceleration = Vector3.new(0, tier >= 4 and 7 or 4, 0)
		f.RotSpeed = NumberRange.new(-90, 90)
		f.Rotation = NumberRange.new(0, 360)
		local sz = ({ 0, 0, 0.34, 0.48, 0.55, 0.6, 0.75 })[tier]
		f.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, sz), NumberSequenceKeypoint.new(1, 0) })
		f.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
		f.Parent = main
	end

	-- +7: 휘두를 때 잔상 (말 위에서 등에 멘 동안은 없음)
	if tier >= 3 and not mounted then
		local ax = main.Size
		local long = math.max(ax.X, ax.Y, ax.Z)
		local dir = (long == ax.X and Vector3.xAxis) or (long == ax.Y and Vector3.yAxis) or Vector3.zAxis
		local a0 = Instance.new("Attachment")
		a0.Name = "TrailA"
		a0.Position = dir * (long * 0.1)
		a0.Parent = main
		local a1 = Instance.new("Attachment")
		a1.Name = "TrailB"
		a1.Position = dir * (long * 0.5)
		a1.Parent = main
		local t = Instance.new("Trail")
		t.Name = "EnhanceTrail"
		t.Attachment0 = a0
		t.Attachment1 = a1
		t.Color = ColorSequence.new(shadeColor(c, 1.2), c)
		t.LightEmission = 0.5
		t.LightInfluence = 0.3
		t.Lifetime = tier >= 6 and 0.3 or (tier >= 4 and 0.22 or 0.15)
		t.MinLength = 0.15
		t.FaceCamera = false
		t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
		t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) })
		t.Parent = main
	end

	-- +9: 날을 타고 흐르는 번개 (두 점 사이를 빠르게 깜빡이는 Beam)
	if tier >= 5 then
		local ax = main.Size
		local long = math.max(ax.X, ax.Y, ax.Z)
		local dir = (long == ax.X and Vector3.xAxis) or (long == ax.Y and Vector3.yAxis) or Vector3.zAxis
		for k = 0, (tier >= 7 and 2 or 1) do
			local b0 = Instance.new("Attachment")
			b0.Name = "BoltA" .. k
			b0.Position = -dir * (long * 0.45)
			b0.Parent = main
			local b1 = Instance.new("Attachment")
			b1.Name = "BoltB" .. k
			b1.Position = dir * (long * 0.48)
			b1.Parent = main
			local bm = Instance.new("Beam")
			bm.Name = "EnhanceBolt"
			bm.Attachment0 = b0
			bm.Attachment1 = b1
			bm.Texture = FX_IMG.bolt ~= "" and FX_IMG.bolt or SPARK_TEX
			bm.TextureMode = Enum.TextureMode.Stretch
			bm.TextureSpeed = 4 + k * 2
			bm.LightEmission = 1
			bm.LightInfluence = 0
			bm.Brightness = 3
			bm.Color = ColorSequence.new(Color3.new(1, 1, 1), c)
			bm.Width0 = 0.35 + k * 0.1
			bm.Width1 = 0.2
			bm.CurveSize0 = (k % 2 == 0 and 1 or -1) * 0.6
			bm.CurveSize1 = (k % 2 == 0 and -1 or 1) * 0.5
			bm.FaceCamera = true
			bm.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0.3) })
			bm.Parent = main
		end
		local zap = Instance.new("ParticleEmitter")
		zap.Name = "EnhanceZap"
		zap.Texture = FX_IMG.spark ~= "" and FX_IMG.spark or SPARK_TEX
		zap.Shape = Enum.ParticleEmitterShape.Box
		zap.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		zap.Color = ColorSequence.new(Color3.new(1, 1, 1), c)
		zap.LightEmission = 1
		zap.LightInfluence = 0
		zap.Orientation = Enum.ParticleOrientation.VelocityParallel
		zap.Rate = tier >= 6 and 18 or 10
		zap.Lifetime = NumberRange.new(0.12, 0.22)
		zap.Speed = NumberRange.new(6, 12)
		zap.SpreadAngle = Vector2.new(180, 180)
		zap.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
		zap.Parent = main
		light.Range = 6 + tier
		light.Brightness = 0.6 + tier * 0.15
	end

	-- +10: 몸 주위로 피어오르는 황금 투기 (몸통을 감싸는 보이지 않는 원통에서, EquipVisuals 폴더 안)
	if tier >= 6 and torso and folder then
		local body = Instance.new("Part")
		body.Name = "EnhanceBodyAura"
		body.Shape = Enum.PartType.Cylinder
		body.Size = Vector3.new(torso.Size.Y * 2.2, torso.Size.X * 1.3, torso.Size.X * 1.3)
		body.CFrame = torso.CFrame * CFrame.new(0, -torso.Size.Y * 0.35, 0) * CFrame.Angles(0, 0, math.rad(90))
		body.Transparency = 1
		body.CanCollide = false
		body.CanQuery = false
		body.CanTouch = false
		body.Massless = true
		body.CastShadow = false
		body.Parent = folder
		local bw = Instance.new("WeldConstraint")
		bw.Part0 = torso
		bw.Part1 = body
		bw.Parent = body
		local o = Instance.new("ParticleEmitter")
		o.Name = "EnhanceBodyAura"
		o.Texture = SPARK_TEX
		o.Shape = Enum.ParticleEmitterShape.Cylinder
		o.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		o.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		o.Color = ColorSequence.new(Color3.fromRGB(255, 240, 170), c)
		o.LightEmission = 0.5
		o.LightInfluence = 0.3
		o.Rate = tier >= 7 and 40 or 24
		o.Lifetime = NumberRange.new(0.8, 1.3)
		o.Speed = NumberRange.new(0.4, 1)
		o.Acceleration = Vector3.new(0, 6, 0)
		o.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.36), NumberSequenceKeypoint.new(1, 0) })
		o.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
		o.Parent = body
		-- 몸을 감싸고 타오르는 기운 (불꽃 이미지)
		local fl = Instance.new("ParticleEmitter")
		fl.Name = "EnhanceBodyFlame"
		fl.Texture = FX_IMG.flame ~= "" and FX_IMG.flame or FIRE_TEX
		fl.Shape = Enum.ParticleEmitterShape.Cylinder
		fl.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		fl.Color = ColorSequence.new(Color3.new(1, 1, 1):Lerp(c, 0.3), c)
		fl.LightEmission = 0.8
		fl.LightInfluence = 0
		fl.Rate = tier >= 7 and 26 or 14
		fl.Lifetime = NumberRange.new(0.5, 0.8)
		fl.Speed = NumberRange.new(0.5, 1.2)
		fl.Acceleration = Vector3.new(0, 9, 0)
		fl.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0.1) })
		fl.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
		fl.Parent = body
		local bl = Instance.new("PointLight")
		bl.Name = "EnhanceBodyLight"
		bl.Color = c
		bl.Range = tier >= 7 and 16 or 11
		bl.Brightness = tier >= 7 and 2.2 or 1.4
		bl.Shadows = false
		bl.Parent = body
	end

	-- +11: 발밑에 도는 붉은 법진 + 하늘로 솟는 핏빛 기둥 (EquipVisuals 폴더 안, 몸을 따라다닌다)
	if tier >= 7 and torso and folder then
		local hrp = torso.Parent and torso.Parent:FindFirstChild("HumanoidRootPart")
		if hrp then
			local disc = Instance.new("Part")
			disc.Name = "EnhanceSigil"
			disc.Size = Vector3.new(9, 0.05, 9)
			disc.CFrame = hrp.CFrame * CFrame.new(0, -2.9, 0)
			disc.Transparency = 1
			disc.CanCollide, disc.CanQuery, disc.CanTouch, disc.Massless, disc.CastShadow = false, false, false, true, false
			disc.Parent = folder
			local dw = Instance.new("WeldConstraint")
			dw.Part0 = hrp
			dw.Part1 = disc
			dw.Parent = disc
			for _, face in ipairs({ Enum.NormalId.Top }) do
				local g = Instance.new("SurfaceGui")
				g.Face = face
				g.LightInfluence = 0
				g.Brightness = 3
				g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				g.PixelsPerStud = 24
				g.Parent = disc
				local img = Instance.new("ImageLabel")
				img.Name = "Sigil"
				img.BackgroundTransparency = 1
				img.AnchorPoint = Vector2.new(0.5, 0.5)
				img.Position = UDim2.fromScale(0.5, 0.5)
				img.Size = UDim2.fromScale(1, 1)
				img.Image = FX_IMG.seal ~= "" and FX_IMG.seal or ""
				img.ImageColor3 = c
				img.ImageTransparency = 0.15
				img.Parent = g
				-- 천천히 돈다 (서버에서 돌리면 모든 사람이 같이 본다)
				task.spawn(function()
					while img.Parent and disc.Parent do
						img.Rotation = (img.Rotation + 1.2) % 360
						task.wait(0.05)
					end
				end)
			end
			local pa = Instance.new("Attachment")
			pa.Parent = disc
			local pb = Instance.new("Attachment")
			pb.Position = Vector3.new(0, 14, 0)
			pb.Parent = disc
			local pillar = Instance.new("Beam")
			pillar.Name = "EnhancePillar"
			pillar.Attachment0 = pa
			pillar.Attachment1 = pb
			pillar.Texture = FX_IMG.glow ~= "" and FX_IMG.glow or SPARK_TEX
			pillar.TextureMode = Enum.TextureMode.Stretch
			pillar.LightEmission = 1
			pillar.LightInfluence = 0
			pillar.Brightness = 2
			pillar.FaceCamera = true
			pillar.Width0 = 5
			pillar.Width1 = 1.5
			pillar.Color = ColorSequence.new(c, Color3.new(1, 0.85, 0.85))
			pillar.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
			pillar.Parent = disc
			local em = Instance.new("ParticleEmitter")
			em.Name = "EnhanceEmbers"
			em.Texture = FX_IMG.glow ~= "" and FX_IMG.glow or SPARK_TEX
			em.Shape = Enum.ParticleEmitterShape.Disc
			em.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
			em.Color = ColorSequence.new(Color3.new(1, 0.8, 0.7), c)
			em.LightEmission = 1
			em.LightInfluence = 0
			em.Rate = 30
			em.Lifetime = NumberRange.new(1, 1.6)
			em.Speed = NumberRange.new(1, 3)
			em.Acceleration = Vector3.new(0, 5, 0)
			em.EmissionDirection = Enum.NormalId.Top
			em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
			em.Parent = disc
		end
	end
end

-- 장신구 강화 +5 이상: 반지·팔찌에 작은 반짝임 (+8부터 금빛)
local function addTrinketGlow(part, level)
	if not part or (level or 0) < 5 then
		return
	end
	local e = Instance.new("ParticleEmitter")
	e.Name = "EnhanceGlow"
	e.Texture = SPARK_TEX
	e.Color = ColorSequence.new(level >= 8 and Color3.fromRGB(255, 214, 120) or Color3.fromRGB(200, 160, 255))
	e.LightEmission = 0.5
	e.Rate = level >= 8 and 3 or 1.5
	e.Lifetime = NumberRange.new(0.4, 0.7)
	e.Speed = NumberRange.new(0.2, 0.5)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16), NumberSequenceKeypoint.new(1, 0) })
	e.Parent = part
end

local function applyVisuals(player)
	local character = player.Character
	if not character then
		return
	end
	local hum = character:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end

	local r15 = hum.RigType == Enum.HumanoidRigType.R15
	local needed = r15 and { "Head", "UpperTorso", "LowerTorso", "RightHand", "LeftHand", "RightFoot", "LeftFoot" }
		or { "Head", "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
	for _, name in ipairs(needed) do
		if not character:WaitForChild(name, 5) then
			return
		end
	end

	local data = PlayerData.Get(player)
	if not data or player.Character ~= character then
		return
	end

	local old = character:FindFirstChild("EquipVisuals")
	if old then
		old:Destroy()
	end
	-- 예전 버전이 몸통에 직접 붙였던 황금 투기가 남아 있으면 치운다
	for _, d in ipairs(character:GetDescendants()) do
		if d.Name == "EnhanceBodyAura" then
			d:Destroy()
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "EquipVisuals"
	folder.Parent = character
	-- 직업 복식 (도포·깃·허리띠·소매·머리 장식)
	Costumes.apply(character, data.job, folder)

	local function add(bodyPart, size, offset, color, shape, material)
		if not bodyPart then
			return
		end
		local p = Instance.new("Part")
		p.Size = size
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		if shape then
			p.Shape = shape
		end
		p.Massless = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.CFrame = bodyPart.CFrame * offset
		p.Parent = folder

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = bodyPart
		weld.Part1 = p
		weld.Parent = p
		return p
	end

	local function colorOf(slot)
		local item = findItem(data, getSlotUid(data, slot))
		if not item then
			return nil
		end
		return ItemData.items[item.id].color or Color3.fromRGB(150, 150, 150)
	end

	local head = character:FindFirstChild("Head")
	local torso = character:FindFirstChild(r15 and "UpperTorso" or "Torso")
	local waist = character:FindFirstChild(r15 and "LowerTorso" or "Torso")
	local rHand = character:FindFirstChild(r15 and "RightHand" or "Right Arm")
	local lHand = character:FindFirstChild(r15 and "LeftHand" or "Left Arm")
	local feet = {
		character:FindFirstChild(r15 and "RightFoot" or "Right Leg"),
		character:FindFirstChild(r15 and "LeftFoot" or "Left Leg"),
	}
	local handY = r15 and 0 or -0.9 -- 팔 중심에서 손 위치까지
	local wristY = r15 and 0.1 or -0.6 -- 팔찌 위치
	local ts, ws, hs = torso.Size, waist.Size, head.Size
	local rs, ls = rHand.Size, lHand.Size
	local ball = Enum.PartType.Ball

	-- 방어구·목걸이 외형 (아이템마다 다른 모양, 강화 +5 이상은 불티)
	local worn = {}
	for _, slot in ipairs({ "armor", "helmet", "necklace", "cloak", "belt", "boots", "shield" }) do
		local item = findItem(data, getSlotUid(data, slot))
		if item then
			worn[slot] = { def = ItemData.items[item.id], enhance = item.enhance or 0 }
		end
	end
	ArmorLooks.apply({
		folder = folder,
		r15 = r15,
		F = function(part)
			return part.CFrame
		end,
		head = head,
		torso = torso,
		waist = waist,
		lHand = lHand,
		feet = feet,
		legs = {
			character:FindFirstChild(r15 and "RightLowerLeg" or "Right Leg"),
			character:FindFirstChild(r15 and "LeftLowerLeg" or "Left Leg"),
		},
		ts = ts,
		ws = ws,
		hs = hs,
		ls = ls,
		handY = handY,
		armW = (character:FindFirstChild(r15 and "LeftUpperArm" or "Left Arm") or torso).Size.X * (character:FindFirstChild(r15 and "LeftUpperArm" or "Left Arm") and 1 or 0.5),
		-- 문파 신물 세트(무기·갑옷·투구)를 다 갖추면 문파 색 기운 (ArmorLooks)
		sectSet = (function()
			local sect = SectArts.setOf(data)
			local mat = sect and ItemData.items["mat_sect_" .. sect]
			return mat and { sect = sect, color = mat.color } or nil
		end)(),
	}, worn)
	local c

	-- 무기 든 자세 (클라이언트 Motions.HOLD): 부채·현악기는 걸을 때도 팔을 고정한다
	character:SetAttribute("HoldPose", nil)

	c = colorOf("weapon")
	if c then
		local weaponItem = findItem(data, getSlotUid(data, "weapon"))
		local def = weaponItem and ItemData.items[weaponItem.id]
		-- 말 위에서는 무기를 등에 메므로(아래) 무기 든 자세도 쓰지 않는다 (두 손은 고삐)
		local mounted = character:GetAttribute("Mounted") ~= nil
		if def and r15 and not mounted and (def.hold == "fan" or def.hold == "chest") then
			character:SetAttribute("HoldPose", def.hold)
		end
		local template = def and def.model and WeaponModels:FindFirstChild(def.model)
		local grip = template and template.PrimaryPart and template.PrimaryPart:FindFirstChild("Grip")
		if grip then
			-- 3D 무기 모델: Grip 어태치먼트를 손에 맞추고, 날 끝(Grip의 앞쪽)을 hold 방향으로 향하게 한다
			local model = template:Clone()
			ItemData.tintModel(model, def)
			ItemData.fitWeapon(model, template, def, character)
			local root = model.PrimaryPart
			local holder, target
			if mounted then
				holder = torso
				local caped = findItem(data, getSlotUid(data, "cloak")) ~= nil
				if caped then
					-- 망토를 두른 채 말 탄 동안: 등에 메면 뒤로 들린 망토를 뚫는다 → 왼쪽 허리에 찬다
					-- (손잡이는 허리 앞, 날·끝은 뒤쪽으로 거의 수평하게 — 말 옆구리를 따라)
					if def.hold == "bow" then
						-- 활은 손잡이가 가운데라 눕히면 앞쪽 절반이 말 목을 뚫는다 → 왼쪽 옆구리 바깥에 비스듬히 세워 건다
						target = torso.CFrame * CFrame.new(-ts.X * 0.8, -ts.Y * 0.05, ts.Z * 0.1)
							* CFrame.lookAt(Vector3.zero, Vector3.new(-0.1, 1, 0.45), Vector3.new(-1, 0, 0))
					else
						target = torso.CFrame * CFrame.new(-ts.X * 0.62, -ts.Y * 0.38, -ts.Z * 0.15)
							* CFrame.lookAt(Vector3.zero, Vector3.new(-0.08, -0.22, 1), Vector3.new(-1, 0, 0))
					end
				else
					-- 말 탄 동안: 등에 비스듬히 멘다 (손잡이는 왼쪽 허리 뒤, 날·끝은 오른쪽 어깨 위로)
					target = torso.CFrame * CFrame.new(-ts.X * 0.18, -ts.Y * 0.1, ts.Z / 2 + 0.35)
						* CFrame.lookAt(Vector3.zero, Vector3.new(0.55, 1, 0), Vector3.new(0, 0, 1))
				end
			elseif def.hold == "chest" and r15 then
				-- 현악기: 왼손으로 받쳐 든다 (연주 모션에서 왼팔이 들려 악기가 가슴 앞에 온다)
				holder = lHand
				target = lHand.CFrame * WEAPON_ZITHER
			elseif def.hold == "chest" then
				-- R6: 팔 관절이 단순해 가슴 앞에 가로로 고정
				holder = torso
				target = torso.CFrame * WEAPON_CHEST_R6
			elseif def.hold == "bow" then
				-- 활: 왼손에 세워 든다 (오른손은 시위를 당긴다)
				holder = lHand
				target = lHand.CFrame * CFrame.new(0, handY, 0) * WEAPON_HOLD.up
			else
				holder = rHand
				local holdRot = WEAPON_HOLD[def.hold or "forward"] or WEAPON_HOLD.forward
				target = rHand.CFrame * CFrame.new(0, handY, 0) * holdRot
			end
			model:PivotTo(target * root.Grip.CFrame:Inverse())
			if mounted then
				-- 긴 무기(창·언월도)는 손잡이 아래 자루가 말 몸통 속으로 들어간다: 가장 낮은 점이 안장 위에 오도록
				-- 날 쪽(메는 방향)으로 밀어 올린다
				local low = math.huge
				for _, p in ipairs(model:GetDescendants()) do
					if p:IsA("BasePart") then
						for _, sx in ipairs({ -0.5, 0.5 }) do
							for _, sy in ipairs({ -0.5, 0.5 }) do
								for _, sz in ipairs({ -0.5, 0.5 }) do
									local y = torso.CFrame:PointToObjectSpace(p.CFrame * (p.Size * Vector3.new(sx, sy, sz))).Y
									low = math.min(low, y)
								end
							end
						end
					end
				end
				local floor = -ts.Y / 2 - 0.3 -- 몸통 아래 끝보다 조금 아래 (안장 위)
				local up = torso.CFrame:VectorToObjectSpace(target.LookVector).Y
				if low < floor and up > 0.2 then
					model:PivotTo(model:GetPivot() + target.LookVector * ((floor - low) / up))
				end
			end
			if model:GetAttribute("Bow") then
				-- 월드에서는 늘어나는 Beam 시위를 쓰고, 미리보기용 고정 시위는 숨긴다
				for _, d in ipairs(model:GetDescendants()) do
					if d:IsA("Beam") and d.Name:sub(1, 6) == "String" then
						d.Enabled = true
					elseif d:IsA("BasePart") and d.Name == "StaticString" then
						d.Transparency = 1
					end
				end
			end
			model.Parent = folder
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = holder
			weld.Part1 = root
			weld.Parent = root
			addWeaponGlow(model, weaponItem.enhance or 0, mounted, torso, folder)
		else
			add(rHand, Vector3.new(0.2, 0.5, 3.2), CFrame.new(0, handY, -1.7), c, nil, Enum.Material.Metal)
		end
	end

	local function levelOf(slot)
		local item = findItem(data, getSlotUid(data, slot))
		return item and item.enhance or 0
	end
	c = colorOf("ring1")
	if c then
		addTrinketGlow(add(rHand, Vector3.new(0.3, 0.3, 0.3), CFrame.new(rs.X / 2 + 0.05, handY, 0), c, ball, Enum.Material.Metal), levelOf("ring1"))
	end
	c = colorOf("ring2")
	if c then
		addTrinketGlow(add(lHand, Vector3.new(0.3, 0.3, 0.3), CFrame.new(-(ls.X / 2 + 0.05), handY, 0), c, ball, Enum.Material.Metal), levelOf("ring2"))
	end

	-- 팔찌: R15는 손이 아니라 아래팔 손목 쪽 (손에 두르면 손·무기를 뚫는다). 팔찌마다 모양이 다르다 (2026-12-28)
	--   가죽(끈 매듭·구리 징) · 은(겹 테 + 각인판 + 푸른 돌) · 옥(반투명 옥 + 금 테) · 혈옥(붉은 구슬 꿰미 + 금 걸쇠) · 천마(검붉은 팔목갑 + 붉은 빛 줄 + 가시)
	local BRACELET_LOOK = { leather_bracelet = "leather", silver_bracelet = "silver", jade_bracelet = "jade", bloodjade_bracelet = "bloodjade", demon_bracelet = "demon" }
	local function buildBracelet(arm, slot, c, outX)
		local item = findItem(data, getSlotUid(data, slot))
		local look = item and BRACELET_LOOK[item.id] or "plain"
		local as = arm.Size
		local y = -as.Y / 2 + 0.2
		local W, D = as.X + 0.06, as.Z + 0.06
		local M = Enum.Material
		local GOLDC = Color3.fromRGB(222, 178, 72)
		local fz = -D / 2 - 0.02 -- 팔 앞면 (손등 쪽)
		local base
		if look == "leather" then
			base = add(arm, Vector3.new(W, 0.26, D), CFrame.new(0, y, 0), c, nil, M.Leather)
			for _, dy in ipairs({ -0.1, 0.1 }) do
				add(arm, Vector3.new(W + 0.02, 0.04, D + 0.02), CFrame.new(0, y + dy, 0), Color3.fromRGB(60, 40, 26), nil, M.Leather)
			end
			add(arm, Vector3.new(0.14, 0.14, 0.14), CFrame.new(0, y, fz - 0.02), Color3.fromRGB(196, 140, 70), ball, M.Metal)
			add(arm, Vector3.new(0.06, 0.24, 0.04), CFrame.new(outX * (W / 2 + 0.02), y - 0.14, 0), Color3.fromRGB(60, 40, 26), nil, M.Leather)
		elseif look == "silver" then
			base = add(arm, Vector3.new(W, 0.18, D), CFrame.new(0, y, 0), Color3.fromRGB(205, 210, 220), nil, M.Metal)
			for _, dy in ipairs({ -0.11, 0.11 }) do
				add(arm, Vector3.new(W + 0.04, 0.05, D + 0.04), CFrame.new(0, y + dy, 0), Color3.fromRGB(236, 238, 246), nil, M.Metal)
			end
			add(arm, Vector3.new(0.32, 0.16, 0.05), CFrame.new(0, y, fz - 0.01), Color3.fromRGB(176, 182, 198), nil, M.Metal)
			add(arm, Vector3.new(0.1, 0.1, 0.1), CFrame.new(0, y, fz - 0.05), Color3.fromRGB(110, 180, 255), ball, M.Glass)
		elseif look == "jade" then
			base = add(arm, Vector3.new(W + 0.04, 0.2, D + 0.04), CFrame.new(0, y, 0), c, nil, M.Glass)
			base.Transparency = 0.12
			for _, dy in ipairs({ -0.12, 0.12 }) do
				add(arm, Vector3.new(W + 0.06, 0.035, D + 0.06), CFrame.new(0, y + dy, 0), GOLDC, nil, M.Metal)
			end
			add(arm, Vector3.new(0.16, 0.16, 0.05), CFrame.new(0, y, fz - 0.03) * CFrame.Angles(0, 0, math.rad(45)), GOLDC, nil, M.Metal)
		elseif look == "bloodjade" then
			-- 붉은 옥 구슬 꿰미: 팔 둘레 네 면에 구슬 셋씩
			for face = 0, 3 do
				for k = -1, 1 do
					local p
					if face == 0 then
						p = Vector3.new(k * W * 0.3, y, -D / 2 - 0.02)
					elseif face == 1 then
						p = Vector3.new(k * W * 0.3, y, D / 2 + 0.02)
					elseif face == 2 then
						p = Vector3.new(-W / 2 - 0.02, y, k * D * 0.3)
					else
						p = Vector3.new(W / 2 + 0.02, y, k * D * 0.3)
					end
					local bead = add(arm, Vector3.new(0.17, 0.17, 0.17), CFrame.new(p), c, ball, M.Glass)
					base = base or bead
				end
			end
			add(arm, Vector3.new(0.2, 0.12, 0.08), CFrame.new(0, y, fz - 0.06), GOLDC, nil, M.Metal)
		elseif look == "demon" then
			base = add(arm, Vector3.new(W + 0.02, 0.4, D + 0.02), CFrame.new(0, y + 0.05, 0), Color3.fromRGB(38, 22, 26), nil, M.Metal)
			add(arm, Vector3.new(W + 0.05, 0.05, D + 0.05), CFrame.new(0, y + 0.05, 0), Color3.fromRGB(255, 50, 50), nil, M.Neon)
			for _, dy in ipairs({ -0.15, 0.25 }) do
				add(arm, Vector3.new(W + 0.06, 0.05, D + 0.06), CFrame.new(0, y + dy, 0), GOLDC, nil, M.Metal)
			end
			for k = -1, 1 do
				add(arm, Vector3.new(0.12, 0.12, 0.2), CFrame.new(outX * (W / 2 + 0.06), y + 0.05 + k * 0.12, 0) * CFrame.Angles(0, 0, math.rad(45)), Color3.fromRGB(180, 30, 36), nil, M.Metal)
			end
		else
			base = add(arm, Vector3.new(W, 0.18, D), CFrame.new(0, y, 0), c, nil, M.Metal)
		end
		return base
	end
	for _, b in ipairs({ { "bracelet1", rHand, "RightLowerArm", rs, 1 }, { "bracelet2", lHand, "LeftLowerArm", ls, -1 } }) do
		c = colorOf(b[1])
		if c then
			local arm = r15 and character:FindFirstChild(b[3])
			if arm then
				addTrinketGlow(buildBracelet(arm, b[1], c, b[5]), levelOf(b[1]))
			else
				local hs2 = b[4]
				addTrinketGlow(add(b[2], Vector3.new(hs2.X + 0.12, 0.22, hs2.Z + 0.12), CFrame.new(0, wristY, 0), c), levelOf(b[1]))
			end
		end
	end
end

local function refreshVisuals(player)
	task.spawn(applyVisuals, player)
end

---------------------------------------------------------------------
-- 데미지 계산
---------------------------------------------------------------------
-- 현재 무기의 주사위와 고정 추가 데미지
-- 직업마다 공격력을 올리는 능력치 (JobData.damageStat): 검사·문주 힘, 궁사 민첩, 도사 지능, 악사 지혜
local function damageStatOf(data)
	local job = data.job and JobData.jobs[data.job]
	return job and job.damageStat or "str"
end

local function weaponEnhance(data)
	local item = findItem(data, data.equippedUid)
	return item and (item.enhance or 0) * ItemData.enhance.damagePerLevel or 0
end

-- 리니지식 무기 피해: 주사위 하나(작은 몸집 / 큰 몸집), 강화·능력치·장비 피해는 고정으로 더한다 (CombatRules 머리말)
--   능력치 피해: 궁사는 DEX 표, 나머지는 직업 주 능력치(검객·문주 힘, 도사 지능, 악사 지혜)에 STR 표
local function statDamageOf(data)
	local stat = damageStatOf(data)
	local v = data.stats[stat] or 10
	return stat == "dex" and CombatRules.dexDmg(v) or CombatRules.strDmg(v)
end

-- (작은 몸집 주사위, 큰 몸집 주사위, 고정 피해, 무기 명중, 강화)
local function getWeaponRoll(data)
	local small, large, hit, enh = 2, 2, 0, 0 -- 맨손
	local _, dmgBonus = equipBonus(data)
	local item = findItem(data, data.equippedUid)
	if item then
		local def = ItemData.items[item.id]
		small = def.small or (def.dice and def.dice[1] * def.dice[2]) or 4
		large = def.large or small
		hit = def.hit or 0
		enh = (item.enhance or 0) * ItemData.enhance.damagePerLevel
	end
	return small, large, statDamageOf(data) + dmgBonus + enh, hit, item and item.enhance or 0
end

local function jobDamageMult(data)
	local job = jobOf(data)
	return job and job.dmgMult or 1
end

-- 명중치 = 레벨 + 주 능력치 명중 + 덱스 명중 + 무기 명중 + 강화/2 + 버프 (버프 명중 0.1 = +2)
local function hitRateOf(player, data)
	local _, _, _, whit, enh = getWeaponRoll(data)
	local stat = damageStatOf(data)
	local rate = data.level + (stat == "dex" and 0 or CombatRules.statHit(data.stats[stat] or 10))
		+ CombatRules.dexHit(data.stats.dex or 10) + whit + math.floor(enh / 2)
	if player then
		rate += math.floor(buffTotals(player).hit * 20 + 0.5)
	end
	return rate
end

local function rollPlayerDamage(player, data, large)
	local small, big, flat = getWeaponRoll(data)
	local raw = math.random(1, large and big or small) + flat + buffTotals(player).dmg
	return math.max(1, math.floor(raw * jobDamageMult(data)))
end

local function averageDamage(data)
	local small, _, flat = getWeaponRoll(data)
	return math.floor(((small + 1) / 2 + flat) * jobDamageMult(data))
end

---------------------------------------------------------------------
-- 클라이언트 동기화
---------------------------------------------------------------------
local function pushState(player)
	local data = PlayerData.Get(player)
	if not data then
		return
	end

	local inventory = {}
	for _, it in ipairs(data.inventory) do
		local def = ItemData.items[it.id]
		table.insert(inventory, {
			uid = it.uid,
			id = it.id,
			name = def.name,
			type = def.type,
			slot = def.slot,
			enhance = it.enhance or 0,
			count = it.count,
			uses = it.uses, -- 보따리: 남은 개봉 횟수
			nextOpen = it.nextOpen, -- 보따리: 다음에 열 수 있는 시각 (os.time, 클라이언트는 GetServerTimeNow와 비교)
		})
	end

	local equipment = {}
	for _, s in ipairs(ItemData.slots) do
		equipment[s.id] = getSlotUid(data, s.id)
	end

	local wSmall, wLarge, flat, wHit = getWeaponRoll(data)
	local s = data.stats
	local bonusHp, bonusDmg = equipBonus(data)
	local job = jobOf(data)

	local hotbar = {}
	for i = 1, 10 do
		hotbar[i] = data.hotbar[tostring(i)] or false
	end

	-- 접속자 목록(Tab)에 레벨·직업·문파를 보여 준다 (Roblox 기본 leaderstats)
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		local lv = Instance.new("IntValue")
		lv.Name = "레벨"
		lv.Parent = ls
		local jb = Instance.new("StringValue")
		jb.Name = "직업"
		jb.Parent = ls
		local cl = Instance.new("StringValue")
		cl.Name = "문파"
		cl.Parent = ls
		ls.Parent = player
	end
	ls["레벨"].Value = data.level
	ls["직업"].Value = job and job.name or "-"
	ls["문파"].Value = data.clan or "-"

	stateRemote:FireClient(player, {
		hotbar = hotbar,
		level = data.level,
		exp = data.exp,
		expNext = expToNext(data.level),
		gold = data.gold,
		job = data.job,
		clan = data.clan,
		lawful = data.lawful,
		attackRange = job and job.attackRange or 8,
		attack = averageDamage(data),
		damageStat = damageStatOf(data),
		defense = defenseOf(data),
		ac = acOf(data),
		acDiv = CombatRules.AC_DIV[data.job] or 3,
		weaponSmall = wSmall,
		weaponLarge = wLarge,
		damageFlat = flat,
		damageText = string.format("소형 1~%d · 대형 1~%d %+d", wSmall, wLarge, flat),
		hitRate = hitRateOf(player, data),
		critChance = SectArts.totals(data).crit,
		sectPieces = (SectArts.setPieces(data)), -- 문파 신물 입은 부위 수 { [문파] = n } (세트 효과 표시)
		arts = data.arts, -- 문파 비전 (배운 것·장착·시련 진행)
		wq = data.wq, -- 강호인 부탁 진행 (Wanderers)
		wqDone = data.wqDone,
		title = (Titles.best(data) or {}).name,
		titleNext = titleNextText(data),
		maxHp = maxHpOf(data),
		maxMp = maxMpOf(data),
		mpRegen = CombatRules.mpRegen(s.wis),
		bonusHp = bonusHp,
		bonusDmg = bonusDmg,
		stats = s,
		statPoints = data.statPoints,
		equipment = equipment,
		pvp = pvpMode[player] == true,
		inventory = inventory,
		mountSkins = data.mountSkins, -- 탈것 외형 변경권: { [외형] = 끝나는 시각 } (Mounts)
		mountLook = data.mountLook,
		mountLookOff = data.mountLookOff, -- 원래 모습으로 타기 (외형 고르기)
		settings = (PlayerData.Account(player) or {}).settings,
	})
end

local function refreshMaxHealth(player, data, fullHeal)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		local newMax = maxHpOf(data)
		local delta = newMax - hum.MaxHealth
		hum.MaxHealth = newMax
		if fullHeal then
			hum.Health = newMax
		elseif delta > 0 then
			hum.Health = math.min(newMax, hum.Health + delta)
		else
			hum.Health = math.min(newMax, hum.Health)
		end
	end

	local r = rt(player)
	local maxMp = maxMpOf(data)
	if fullHeal then
		r.mp = maxMp
	else
		r.mp = math.min(r.mp, maxMp)
	end
	applyBuffEffects(player) -- 방어구가 바뀌면 받는 피해 감소도 바뀐다
end

---------------------------------------------------------------------
-- 바닥 드롭 (금전 / 아이템)
---------------------------------------------------------------------
local function createGroundDrop(position, kind, labelText, color, attributes)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(1.6, 1.6, 1.6)
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Anchored = true
	part.CanCollide = false
	part.CastShadow = false
	part.Position = position + Vector3.new(math.random(-20, 20) / 10, 1, math.random(-20, 20) / 10)
	part:SetAttribute("Kind", kind)
	for k, v in pairs(attributes) do
		part:SetAttribute(k, v)
	end
	-- 떨어진 물건이 그냥 빛나는 공 하나라 밋밋했다: 은은한 빛 + 위로 올라가는 반짝이 (2027-01-02)
	do
		local glow = Instance.new("PointLight")
		glow.Color = color
		glow.Range = 7
		glow.Brightness = 1.2
		glow.Shadows = false
		glow.Parent = part
		local sp = Instance.new("ParticleEmitter")
		sp.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.4))
		sp.LightEmission = 1
		sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.28), NumberSequenceKeypoint.new(1, 0) })
		sp.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 0.8) })
		sp.Lifetime = NumberRange.new(0.6, 1.1)
		sp.Rate = 5
		sp.Speed = NumberRange.new(1.2, 2.2)
		sp.SpreadAngle = Vector2.new(25, 25)
		sp.EmissionDirection = Enum.NormalId.Top
		sp.Parent = part
	end

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(0, 140, 0, 20)
	gui.StudsOffset = Vector3.new(0, 1.8, 0)
	gui.AlwaysOnTop = true
	gui.Adornee = part
	gui.Parent = part

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = labelText
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.Parent = gui

	part.Parent = groundFolder
	Debris:AddItem(part, DROP_LIFETIME)
end

---------------------------------------------------------------------
-- 성향(라우풀)
---------------------------------------------------------------------
local function addLawful(player, delta, noPush)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	local old = data.lawful
	data.lawful = math.clamp(old + delta, LAWFUL_MIN, LAWFUL_MAX)
	if data.lawful == old then
		return
	end

	if data.lawful <= LAWFUL_MIN and old > LAWFUL_MIN then
		notify(player, "협의가 바닥나 마두(魔頭)로 낙인찍혔습니다! 사망하면 아이템을 잃을 수 있습니다.")
	elseif old <= LAWFUL_MIN and data.lawful > LAWFUL_MIN then
		notify(player, "마두(魔頭)의 낙인에서 벗어났습니다.")
	end
	refreshNameTag(player)
	if not noPush then
		pushState(player)
	end
end

---------------------------------------------------------------------
-- 사망 처리: 경험치 손실 + 풀카오틱 아이템 손실 + PK 기록
---------------------------------------------------------------------
local function applyDeathPenalty(player)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	local loss = math.floor(expToNext(data.level) * WorldConfig.deathExpLossRate)
	loss = math.min(loss, data.exp)
	data.exp -= loss
	-- 천마신교 총단·천마전 둘레에서 쓰러지면 정문 밖 무림맹 야영지에서 일어난다 (ServerScriptService.CheonmaHall)
	local where = "마을에서 부활"
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		local H = require(ReplicatedStorage:WaitForChild("CheonmaHall"))
		local a = H.reviveArea
		local p = root.Position
		if H.at(p) or (math.abs(p.X - a.center.X) <= a.half.X and math.abs(p.Z - a.center.Z) <= a.half.Z) then
			where = "무림맹 야영지에서 부활"
		end
	end
	notify(player, loss > 0 and string.format("사망했습니다. 경험치 -%d (%s)", loss, where) or string.format("사망했습니다. (%s)", where))
end

-- 풀카오틱이면 90% 확률로 아이템 1개 (그중 10%는 2개, 그중 10%는 3개)를 바닥에 떨어뜨리거나 잃는다.
-- 착용 중인 장비는 대상에서 제외한다.
local function chaoticDeathLoss(player, position)
	local data = PlayerData.Get(player)
	if not data or data.lawful > LAWFUL_MIN then
		return
	end
	if math.random() >= CHAOTIC_LOSS.chance then
		return
	end

	local count = 1
	if math.random() < CHAOTIC_LOSS.second then
		count = 2
		if math.random() < CHAOTIC_LOSS.third then
			count = 3
		end
	end

	local results = {}
	for _ = 1, count do
		local equipped = {}
		for _, s in ipairs(ItemData.slots) do
			local uid = getSlotUid(data, s.id)
			if uid then
				equipped[uid] = true
			end
		end

		local candidates = {}
		for _, it in ipairs(data.inventory) do
			if not equipped[it.uid] then
				table.insert(candidates, it)
			end
		end
		if #candidates == 0 then
			break
		end

		local item = candidates[math.random(#candidates)]
		local def = ItemData.items[item.id]
		local amount = item.count or 1
		local enhance = item.enhance or 0
		removeItem(data, item.uid)

		if math.random() < CHAOTIC_LOSS.dropRatio then
			createGroundDrop(position, "item", (def.icon or "") .. " " .. def.name, Color3.fromRGB(255, 120, 120), {
				ItemId = item.id,
				Amount = amount,
				Enhance = enhance,
			})
			table.insert(results, def.name .. " (바닥에 떨어짐)")
		else
			table.insert(results, def.name .. " (소멸)")
		end
	end

	if #results > 0 then
		notify(player, "마두 사망 패널티: " .. table.concat(results, ", "))
	end
end

-- 죽은 플레이어를 최근에 공격한 플레이어가 있으면 PK로 기록한다.
-- 죽은 플레이어가 카오틱이 아니었다면 공격자의 성향이 크게 떨어진다.
local function creditPk(victim)
	local char = victim.Character
	if not char then
		return
	end
	local attackerId = char:GetAttribute("LastHitByPlayer")
	local hitTime = char:GetAttribute("LastHitTime") or 0
	if not attackerId or os.time() - hitTime > PK_CREDIT_SECONDS then
		return
	end
	char:SetAttribute("LastHitByPlayer", nil)

	local attacker = Players:GetPlayerByUserId(attackerId)
	local victimData = PlayerData.Get(victim)
	if not attacker or attacker == victim or not victimData then
		return
	end

	if victimData.lawful >= 0 then
		addLawful(attacker, -LAWFUL_PK_PENALTY)
		notify(attacker, "무고한 무인을 해쳤습니다. 협의가 떨어집니다.")
	end
end

-- Studio 시험용 임시 무인 (workspace.DebugPlayers): 만들고, 죽으면 진짜 플레이어처럼 PK 판정, 임시 무인이 진짜 플레이어를 때리는 시험도
if game:GetService("RunService"):IsStudio() then
	local bf = Instance.new("BindableFunction")
	bf.Name = "DebugDummy"
	-- ("spawn", 이름, 위치, { Lawful, Pvp }) -> Model  |  ("hit", 임시 무인, 대상 Player, 피해) -> 맞았는지, 막힌 까닭
	bf.OnInvoke = function(op, a, b, c)
		if op == "spawn" then
			local folder = workspace:FindFirstChild("DebugPlayers") or Instance.new("Folder")
			folder.Name = "DebugPlayers"
			folder.Parent = workspace
			local m = Instance.new("Model")
			m.Name = a
			local root = Instance.new("Part")
			root.Name = "HumanoidRootPart"
			root.Size = Vector3.new(2, 2, 1)
			root.Transparency = 1
			root.Anchored = true
			root.CFrame = CFrame.new(b)
			root.Parent = m
			local torso = Instance.new("Part")
			torso.Name = "Head"
			torso.Size = Vector3.new(2, 5, 1)
			torso.Color = Color3.fromRGB(200, 60, 60)
			torso.Anchored = true
			torso.CanCollide = false
			torso.CFrame = CFrame.new(b)
			torso.Parent = m
			local hum = Instance.new("Humanoid")
			hum.MaxHealth = 300
			hum.Health = 300
			hum.Parent = m
			m.PrimaryPart = root
			m:SetAttribute("Lawful", (c and c.Lawful) or 0)
			m:SetAttribute("Pvp", (c and c.Pvp) or false)
			m.Parent = folder
			hum.Died:Connect(function()
				local attacker = Players:GetPlayerByUserId(m:GetAttribute("LastHitByPlayer") or 0)
				if attacker and os.time() - (m:GetAttribute("LastHitTime") or 0) <= PK_CREDIT_SECONDS then
					if (m:GetAttribute("Lawful") or 0) >= 0 then
						addLawful(attacker, -LAWFUL_PK_PENALTY)
						notify(attacker, "무고한 무인을 해쳤습니다. 협의가 떨어집니다.")
					end
				end
			end)
			return m
		elseif op == "hit" then
			local root = a:FindFirstChild("HumanoidRootPart")
			local vChar = b.Character
			local vHum = vChar and vChar:FindFirstChildOfClass("Humanoid")
			local vRoot = vChar and vChar:FindFirstChild("HumanoidRootPart")
			if not (root and vHum and vRoot) then
				return false, "nochar"
			end
			if not a:GetAttribute("Pvp") then
				return false, "pvp"
			end
			if WorldConfig.isInSafeZone(vRoot.Position) or WorldConfig.isInSafeZone(root.Position) then
				return false, "safe"
			end
			if a:GetAttribute("PartyId") and a:GetAttribute("PartyId") == b:GetAttribute("PartyId") then
				return false, "party"
			end
			vHum:TakeDamage(c or 10)
			return true
		end
	end
	bf.Parent = ServerStorage
	-- 시험용: 캐릭터 직업·레벨을 바로 바꾼다 (Studio에서만). ("job", 플레이어, 직업id, 레벨) — 스킬을 단축창 1~10에 채우고 다시 태어난다
	local dd = Instance.new("BindableFunction")
	dd.Name = "DebugData"
	dd.OnInvoke = function(op, player, a, b)
		local data = PlayerData.Get(player)
		if not data then
			return false
		end
		if op == "job" and JobData.jobs[a] then
			data.job = a
			data.level = b or data.level
			data.hotbar = {}
			for i, sk in ipairs(JobData.jobs[a].skills) do
				data.hotbar[tostring(i)] = sk.id
			end
			player:LoadCharacter()
			return true
		elseif op == "give" and ItemData.items[a] then
			-- ("give", 플레이어, 아이템id, 강화) -> uid
			local it = addItem(data, a, 1)
			if it and b then
				it.enhance = b
			end
			pushState(player)
			return it and it.uid
		elseif op == "gold" and type(a) == "number" then
			-- ("gold", 플레이어, 금전)
			data.gold += a
			pushState(player)
			return true
		elseif op == "bundleReady" then
			-- ("bundleReady", 플레이어): 가방의 보따리를 모두 지금 열 수 있게 (6분 대기 건너뛰기)
			for _, it in ipairs(data.inventory) do
				if it.nextOpen then
					it.nextOpen = 0
				end
			end
			return true
		elseif op == "learn" and type(a) == "string" then
			-- ("learn", 플레이어, 문파 id): 비전 전수 (문파 신물 제작 시험)
			data.arts = type(data.arts) == "table" and data.arts or {}
			data.arts.learned = type(data.arts.learned) == "table" and data.arts.learned or {}
			data.arts.learned[a] = true
			pushState(player)
			return true
		elseif op == "stats" and type(a) == "table" then
			-- ("stats", 플레이어, { str = 30, ... })
			for k, v in pairs(a) do
				if data.stats[k] then
					data.stats[k] = v
				end
			end
			data.statPoints = 0
			refreshMaxHealth(player, data, true)
			pushState(player)
			return true
		end
		return false
	end
	dd.Parent = ServerStorage
end

handleDeath = function(player, position)
	applyDeathPenalty(player)
	chaoticDeathLoss(player, position)
	creditPk(player)

	local r = rt(player)
	r.buffs = {}
	pushState(player)
end

---------------------------------------------------------------------
-- 캐릭터 준비 / 접속 / 퇴장
---------------------------------------------------------------------
local function setupCharacter(player, character)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	local hum = character:WaitForChild("Humanoid")
	hum.MaxSlopeAngle = 50 -- 기본 89도면 거의 절벽도 걸어 올라간다 (몬스터도 같은 기준, MonsterSpawner SLOPE_MAX)
	hum.MaxHealth = maxHpOf(data)
	hum.Health = hum.MaxHealth

	local r = rt(player)
	r.buffs = {}
	r.mp = maxMpOf(data)
	r.stamina = STAMINA_MAX
	r.sprinting = false
	player:SetAttribute("Stamina", STAMINA_MAX)
	player:SetAttribute("StaminaMax", STAMINA_MAX)
	character:SetAttribute("Sprinting", false)
	applyBuffEffects(player)

	hum.Died:Connect(function()
		local root = character:FindFirstChild("HumanoidRootPart")
		local position = root and (root.Position - Vector3.new(0, 2.5, 0)) or Vector3.new(0, 0, 0)
		handleDeath(player, position)

		-- 자동 부활이 꺼져 있으므로 직접 부활시킨다
		task.delay(Players.RespawnTime, function()
			if player.Parent and PlayerData.Get(player) and player.Character == character then
				player:LoadCharacter()
			end
		end)
	end)

	refreshNameTag(player)
	refreshVisuals(player)
	pushVitals(player)
end

---------------------------------------------------------------------
-- 소비 아이템 / 스킬 찾기
---------------------------------------------------------------------
local POTION_COOLDOWN = 1
local NPC_RANGE = 18

local function findSkill(job, id)
	for _, sk in ipairs(job.skills) do
		if sk.id == id then
			return sk
		end
	end
	return nil
end

-- 물약 사용 (인벤토리 클릭 / 단축창 "item:아이템id")
function useConsumable(player, data, itemId)
	local def = ItemData.items[itemId]
	if not def or def.type ~= "consumable" or not def.use then
		return false
	end
	-- 순간이동·귀환 주문서는 Teleport 스크립트가 시전·소모를 맡는다
	if def.use.teleport then
		local A = require(script.Parent:WaitForChild("ServerApi"))
		return A.teleportUse ~= nil and A.teleportUse(player, data, itemId) or false
	end

	local r = rt(player)
	local now = os.clock()
	if now - (r.lastPotion or 0) < POTION_COOLDOWN then
		return false
	end

	local stack = nil
	for _, it in ipairs(data.inventory) do
		if it.id == itemId and (it.count or 0) > 0 then
			stack = it
			break
		end
	end
	if not stack then
		notify(player, def.name .. "이(가) 없습니다.")
		return false
	end

	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then
		return false
	end

	r.lastPotion = now
	if def.use.hp then
		hum.Health = math.min(hum.MaxHealth, hum.Health + def.use.hp)
		CombatRules.showDamage(root, "+" .. def.use.hp, Color3.fromRGB(120, 255, 140))
	end
	if def.use.mp then
		r.mp = math.min(maxMpOf(data), r.mp + def.use.mp)
		CombatRules.showDamage(root, "+" .. def.use.mp .. " MP", Color3.fromRGB(110, 170, 255))
	end
	if def.use.buff then
		-- 객잔 음식: 같은 음식을 또 먹으면 시간만 새로 채운다
		local b = def.use.buff
		r.buffs["food_" .. itemId] = {
			name = b.name,
			icon = def.icon,
			dur = b.duration or 60,
			expires = os.clock() + (b.duration or 60),
			dmg = b.dmg,
			hit = b.hit,
			speed = b.speed,
			reduction = b.reduction,
		}
		applyBuffEffects(player)
		CombatRules.showDamage(root, b.name, Color3.fromRGB(255, 214, 120))
	end

	stack.count -= 1
	if stack.count <= 0 then
		removeItem(data, stack.uid)
	end
	pushVitals(player)
	pushState(player)
	return true
end

useItemRemote.OnServerEvent:Connect(function(player, uid)
	local data = PlayerData.Get(player)
	if not data or typeof(uid) ~= "number" then
		return
	end
	local item = findItem(data, uid)
	if not item then
		return
	end
	local def = ItemData.items[item.id]
	if def and def.type == "bundle" then
		-- 보따리 열기 (Monetization)
		local A = require(script.Parent:WaitForChild("ServerApi"))
		if A.bundleOpen then
			A.bundleOpen(player, data, item)
		end
		return
	end
	if def and def.type == "mountskin" then
		-- 탈것 외형 변경권 (Mounts)
		local A = require(script.Parent:WaitForChild("ServerApi"))
		if A.useMountSkin then
			A.useMountSkin(player, data, item)
		end
		return
	end
	useConsumable(player, data, item.id)
end)

---------------------------------------------------------------------
-- 캐릭터 5개: 선택 / 생성 / 삭제 / 변경
---------------------------------------------------------------------
-- 테스트용 시작 장비 (필요 없으면 아래 목록을 비우면 된다)
local STARTER_GEAR = {
	"leather_helm",
	"copper_necklace",
	"leather_armor",
	"old_cloak",
	"leather_belt",
	"leather_boots",
	"copper_ring",
	"copper_ring",
	"leather_bracelet",
	"leather_bracelet",
}

local function sendCharList(player)
	charListRemote:FireClient(player, PlayerData.List(player))
end

-- 새 캐릭터 초기 지급: 주문서, 물약, 시작 장비, 단축창 기본 배치
local function initNewCharacter(data)
	addItem(data, "scroll_enhance", 3)
	addItem(data, "potion_hp", 5)
	addItem(data, "potion_mp", 3)
	-- 시작 장비는 바로 입혀 준다 (가방에 넣어만 두면 처음 하는 사람은 맨몸으로 사냥하러 나간다)
	local function wear(it)
		local def = it and ItemData.items[it.id]
		if not (def and def.slot) then
			return
		end
		for _, slot in ipairs(ItemData.slotGroups[def.slot] or { def.slot }) do
			if not getSlotUid(data, slot) then
				setSlotUid(data, slot, it.uid)
				return
			end
		end
	end
	for _, itemId in ipairs(STARTER_GEAR) do
		wear(addItem(data, itemId, 1))
	end
	-- 보조 칸: 검사·문주 나무 방패, 궁수 화살통, 도사 호리병, 악사 대나무 피리
	wear(addItem(data, ItemData.starterOffhand[data.job] or "wooden_shield", 1))

	-- 1레벨에 쓸 수 있는 스킬은 미리 단축창에 넣어 둔다 (이후 변경은 스킬창에서)
	local job = JobData.jobs[data.job]
	local n = 0
	for _, sk in ipairs(job.skills) do
		if sk.level <= 1 and n < 10 then
			n += 1
			data.hotbar[tostring(n)] = sk.id
		end
	end
	-- 물약은 단축창이 아니라 HP·MP 구슬 옆 물약 버튼(R·T)으로 마신다: 스킬 10개가 단축창 10칸에 다 들어간다
end

local function validSlot(slot)
	return typeof(slot) == "number" and slot >= 1 and slot <= PlayerData.MAX_CHARS and slot % 1 == 0
end

local function onJoin(player)
	PlayerData.Load(player)
	if not player.Parent then
		return -- 불러오는 동안 나갔다
	end
	-- 실제 서버에서 저장소를 못 읽으면 빈 계정으로 들어가 캐릭터를 잃은 것처럼 보이고 저장도 안 되므로 내보낸다
	if PlayerData.LoadFailed(player) and not RunService:IsStudio() then
		player:Kick("캐릭터 정보를 불러오지 못했습니다. 잠시 후 다시 접속해 주세요.")
		return
	end
	rt(player)

	player.CharacterAdded:Connect(function(character)
		setupCharacter(player, character)
	end)
	if player.Character then
		player.Character:Destroy() -- 선택 전에는 캐릭터가 없어야 한다
	end

	sendCharList(player)
end

Players.PlayerAdded:Connect(onJoin)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onJoin, player)
end

Players.PlayerRemoving:Connect(function(player)
	PlayerData.Release(player)
	pvpMode[player] = nil
	runtime[player] = nil
end)

game:BindToClose(function()
	PlayerData.ReleaseAll()
end)

-- 클라이언트가 준비되면 호출: 캐릭터를 이미 고른 상태면 상태를, 아니면 선택 화면을 보낸다
stateRequestRemote.OnServerEvent:Connect(function(player)
	if throttled(player, "stateReq", 0.2) then
		return -- 연타로 전체 상태를 계속 보내게 하지 못하게
	end
	if PlayerData.Get(player) then
		pushState(player)
		pushVitals(player)
	else
		sendCharList(player)
	end
end)

charCreateRemote.OnServerEvent:Connect(function(player, slot, jobId)
	if PlayerData.Get(player) or not validSlot(slot) or typeof(jobId) ~= "string" then
		return
	end
	if throttled(player, "charWrite", 3) then
		return
	end
	local data = PlayerData.Create(player, slot, jobId)
	if not data then
		return
	end
	initNewCharacter(data)
	PlayerData.Save(player)
	sendCharList(player)
end)

charDeleteRemote.OnServerEvent:Connect(function(player, slot)
	if PlayerData.Get(player) or not validSlot(slot) then
		return
	end
	if throttled(player, "charWrite", 3) then
		return
	end
	if PlayerData.Delete(player, slot) then
		sendCharList(player)
	end
end)

-- 출석 보상: 캐릭터마다 하루(한국 시각 기준) 한 번. 이어서 접속하면 연속 일수가 늘고 보상이 커진다 (7일째 강화부적).
-- data.daily = { last = "YYYY-MM-DD", streak = n }
local function giveDailyReward(player, data)
	local today = os.date("!%Y-%m-%d", os.time() + 9 * 3600)
	local yesterday = os.date("!%Y-%m-%d", os.time() + 9 * 3600 - 86400)
	local d = data.daily or {}
	if d.last == today then
		return
	end
	local streak = (d.last == yesterday) and ((d.streak or 0) % 7 + 1) or 1
	data.daily = { last = today, streak = streak }
	local gold = 100 * streak
	data.gold += gold
	addItem(data, "potion_hp", 3)
	local extra = ""
	if streak == 7 then
		addItem(data, "scroll_enhance", 1)
		addItem(data, "scroll_armor", 1)
		addItem(data, "scroll_accessory", 1)
		extra = " + 무기·방어구·장신구 강화부적"
	end
	task.delay(3, function()
		if player.Parent then
			notify(player, string.format("출석 %d일째! 금전 %d · 체력 물약 3개%s (7일마다 강화부적)", streak, gold, extra))
		end
	end)
end

charSelectRemote.OnServerEvent:Connect(function(player, slot)
	if PlayerData.Get(player) or not validSlot(slot) then
		return
	end
	if throttled(player, "charSel", 1) then
		return
	end
	if not PlayerData.Select(player, slot) then
		return
	end

	runtime[player] = nil
	pvpMode[player] = nil
	local data = PlayerData.Get(player)
	rt(player).mp = maxMpOf(data)
	if data.clan then
		-- 이 기능 전에 만든 문파도 이름 등록부에 올려 둔다 (다른 서버에서 같은 이름을 못 쓰게)
		task.spawn(claimClanName, data.clan, player.UserId)
	end

	player:LoadCharacter() -- CharacterAdded -> setupCharacter
	giveDailyReward(player, data)
	pushState(player)
	pushVitals(player)
end)

-- 마을(안전지대)에서만 캐릭터를 바꿀 수 있다 (전투 중 도망 방지)
charSwitchRemote.OnServerEvent:Connect(function(player)
	if not PlayerData.Get(player) then
		return
	end
	if throttled(player, "charSel", 1) then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not WorldConfig.isInSafeZone(root.Position) then
		notify(player, "캐릭터 변경은 마을 안에서만 할 수 있습니다.")
		return
	end

	PlayerData.Deselect(player) -- 저장하고 선택 해제
	runtime[player] = nil
	rt(player)
	pvpMode[player] = nil
	if player.Character then
		player.Character:Destroy()
	end
	sendCharList(player)
end)

---------------------------------------------------------------------
-- 단축창 배치 (스킬창에서 직접 등록)
---------------------------------------------------------------------
hotbarSetRemote.OnServerEvent:Connect(function(player, slotIndex, entry)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	if typeof(slotIndex) ~= "number" or slotIndex < 1 or slotIndex > 10 or slotIndex % 1 ~= 0 then
		return
	end
	local key = tostring(slotIndex)

	if entry == nil then
		data.hotbar[key] = nil
	elseif typeof(entry) == "string" then
		if entry:sub(1, 5) == "item:" then
			local def = ItemData.items[entry:sub(6)]
			if not def or def.type ~= "consumable" then
				return
			end
		else
			local job = jobOf(data)
			local skill = job and findSkill(job, entry)
			if not skill or data.level < skill.level then
				return
			end
		end

		-- 같은 항목은 한 칸에만 둔다
		for k, v in pairs(data.hotbar) do
			if v == entry then
				data.hotbar[k] = nil
			end
		end
		data.hotbar[key] = entry
	else
		return
	end

	pushState(player)
end)

---------------------------------------------------------------------
-- NPC: 상점 / 치료
---------------------------------------------------------------------
local npcById = {}
for _, def in ipairs(WorldConfig.npcs) do
	npcById[def.id] = def
end

local function nearNpc(player, npcId)
	local folder = workspace:FindFirstChild("NPCs")
	local model = folder and folder:FindFirstChild(npcId)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return model ~= nil and model.PrimaryPart ~= nil and root ~= nil
		and (model.PrimaryPart.Position - root.Position).Magnitude <= NPC_RANGE
end

local function isEquipped(data, uid)
	for _, s in ipairs(ItemData.slots) do
		if getSlotUid(data, s.id) == uid then
			return true
		end
	end
	return false
end

shopBuyRemote.OnServerEvent:Connect(function(player, npcId, itemId, count)
	local data = PlayerData.Get(player)
	local npc = typeof(npcId) == "string" and npcById[npcId]
	if not data or not npc or npc.kind ~= "shop" or typeof(itemId) ~= "string" or not finiteNumber(count) then
		return
	end
	if not nearNpc(player, npcId) then
		return
	end

	local shop = ItemData.shops[npc.shop]
	local def = ItemData.items[itemId]
	if not shop or not def or not table.find(shop.items, itemId) or not def.price then
		return
	end

	count = math.clamp(math.floor(count), 1, def.stackable and 99 or 1)
	local cost = def.price * count
	if data.gold < cost then
		notify(player, "금전이 부족합니다.")
		return
	end

	data.gold -= cost
	addItem(data, itemId, count)
	notify(player, string.format("%s x%d 구매 (-%d 금전)", def.name, count, cost))
	pushState(player)
end)

shopSellRemote.OnServerEvent:Connect(function(player, npcId, uid, count)
	local data = PlayerData.Get(player)
	local npc = typeof(npcId) == "string" and npcById[npcId]
	if not data or not npc or npc.kind ~= "shop" or typeof(uid) ~= "number" or not finiteNumber(count) then
		return
	end
	if not nearNpc(player, npcId) then
		return
	end

	local item = findItem(data, uid)
	if not item then
		return
	end
	if isEquipped(data, uid) then
		notify(player, "착용 중인 장비는 팔 수 없습니다.")
		return
	end
	local def = ItemData.items[item.id]
	if not def then
		return
	end
	if def.type == "bundle" or def.type == "mountskin" then
		notify(player, def.type == "bundle" and "보따리는 팔 수 없습니다." or "탈것 외형 변경권은 팔 수 없습니다.")
		return
	end
	-- 강화부적은 사냥에서 얻기 쉬워서 상점에 팔 때 값을 크게 낮춘다 (팔아서 부자가 되는 길을 막는다)
	local unit = math.max(1, math.floor((def.price or 5) * (def.type == "scroll" and 0.1 or 0.4)))

	local amount = 1
	if def.stackable then
		amount = math.clamp(math.floor(count), 1, item.count or 1)
		item.count -= amount
		if item.count <= 0 then
			removeItem(data, uid)
		end
	else
		removeItem(data, uid)
	end

	data.gold += unit * amount
	notify(player, string.format("%s x%d 판매 (+%d 금전)", def.name, amount, unit * amount))
	pushState(player)
end)

---------------------------------------------------------------------
-- 장비 제작 (CraftData): 대장간·갑주점 NPC 앞에서 재료 + 금전으로 만든다. 항상 성공
---------------------------------------------------------------------
do
	local CraftData = require(ReplicatedStorage:WaitForChild("CraftData"))
	local craftRemote = newRemote("CraftRequest") -- C -> S (npcId, 아이템 id)
	craftRemote.OnServerEvent:Connect(function(player, npcId, itemId)
		local data = PlayerData.Get(player)
		local npc = typeof(npcId) == "string" and npcById[npcId]
		if not data or not npc or (npc.kind ~= "shop" and npc.kind ~= "master") or typeof(itemId) ~= "string" then
			return
		end
		local recipe = CraftData.byId[itemId]
		local shopKey = npc.kind == "master" and ("sect:" .. tostring(npc.hq)) or npc.shop
		if not recipe or recipe.shop ~= shopKey or not nearNpc(player, npcId) then
			return
		end
		-- 문파 신물: 그 문파 비전을 전수받은 사람만
		if npc.kind == "master" and not (type(data.arts) == "table" and type(data.arts.learned) == "table" and data.arts.learned[npc.hq]) then
			notify(player, "이 문파의 비전을 전수받아야 신물을 만들 수 있습니다.")
			return
		end
		if throttled(player, "craft", 0.5) then
			return
		end
		if not CraftData.canCraft(recipe, data.inventory, data.gold) then
			notify(player, "재료나 금전이 모자랍니다.")
			return
		end
		-- 재료 소모 (같은 재료가 여러 묶음이어도 앞에서부터)
		for _, c in ipairs(recipe.cost) do
			local need = c[2]
			for i = #data.inventory, 1, -1 do
				local it = data.inventory[i]
				if need > 0 and it and it.id == c[1] then
					local take = math.min(need, it.count or 1)
					it.count = (it.count or 1) - take
					need -= take
					if it.count <= 0 then
						removeItem(data, it.uid)
					end
				end
			end
		end
		data.gold -= recipe.gold
		local def = ItemData.items[itemId]
		addItem(data, itemId, 1)
		notify(player, string.format("⚒ %s 제작 완료! (-%d 금전)", def.name, recipe.gold))
		-- 2단계부터 주변이 보는 연출, 3단계(천마 일습)는 서버 전체 알림
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and recipe.tier >= 2 then
			CombatFx.mob("enchant", { pos = root.Position - Vector3.new(0, 2.5, 0), level = 5 + recipe.tier * 2, color = def.color })
		end
		if recipe.tier >= 3 then
			for _, p in ipairs(Players:GetPlayers()) do
				notify(p, string.format("⚒ %s님이 「%s」을(를) 제작했습니다!", player.DisplayName, def.name))
			end
		end
		pushState(player)
	end)
end

-- 정화 비용: 레벨 x 400 (2026-12-30. 300 고정이면 만렙 금전으로 PK 벌점을 바로 지울 수 있었다)
local PURIFY_COST_PER_LEVEL = 400
local STAT_RESET_COST_PER_LEVEL = 100 -- 능력치 초기화 비용 = 레벨 × 100 금전
local PURIFY_GAIN = 20

npcServiceRemote.OnServerEvent:Connect(function(player, npcId, service)
	local data = PlayerData.Get(player)
	local npc = typeof(npcId) == "string" and npcById[npcId]
	if not data or not npc or (npc.kind ~= "healer" and npc.kind ~= "trainer") or not nearNpc(player, npcId) then
		return
	end

	if npc.kind == "trainer" then
		-- 무관 사범: 능력치 초기화 (찍은 점수를 모두 돌려받는다)
		if service ~= "reset" then
			return
		end
		local job = jobOf(data)
		if not job then
			return
		end
		local cost = STAT_RESET_COST_PER_LEVEL * data.level
		local spent = 0
		for name, base in pairs(job.baseStats) do
			spent += math.max(0, (data.stats[name] or base) - base)
		end
		if spent <= 0 then
			notify(player, "되돌릴 능력치가 없습니다.")
		elseif data.gold < cost then
			notify(player, "금전이 부족합니다. (" .. cost .. " 금전)")
		else
			data.gold -= cost
			data.stats = table.clone(job.baseStats)
			data.statPoints += spent
			refreshMaxHealth(player, data, false)
			notify(player, "능력치를 초기화했습니다. 포인트 " .. spent .. "점을 다시 찍으세요.")
			pushState(player)
			pushVitals(player)
		end
		return
	end

	if service == "heal" then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			hum.Health = hum.MaxHealth
			rt(player).mp = maxMpOf(data)
			notify(player, "치료를 받았습니다.")
			pushVitals(player)
		end
	elseif service == "purify" then
		if data.lawful >= 0 then
			notify(player, "정화는 협의가 0보다 낮은 사도(邪道)일 때만 받을 수 있습니다.")
		elseif data.gold < PURIFY_COST_PER_LEVEL * data.level then
			notify(player, "금전이 부족합니다. (" .. PURIFY_COST_PER_LEVEL * data.level .. " 금전)")
		else
			data.gold -= PURIFY_COST_PER_LEVEL * data.level
			addLawful(player, PURIFY_GAIN, true)
			notify(player, "정화를 받았습니다. 협의 +" .. PURIFY_GAIN)
			pushState(player)
		end
	end
end)

---------------------------------------------------------------------
-- 문파 창설 (문주만)
---------------------------------------------------------------------
clanCreateRemote.OnServerEvent:Connect(function(player, name)
	local data = PlayerData.Get(player)
	if not data or typeof(name) ~= "string" then
		return
	end

	local job = jobOf(data)
	if not job or not job.canCreateClan then
		notify(player, "문파는 문주만 만들 수 있습니다.")
		return
	end
	if data.clan then
		notify(player, "이미 문파가 있습니다.")
		return
	end

	name = name:match("^%s*(.-)%s*$")
	local length = utf8.len(name)
	if not length or length < CLAN_NAME_MIN or length > CLAN_NAME_MAX then
		notify(player, "문파 이름은 " .. CLAN_NAME_MIN .. "~" .. CLAN_NAME_MAX .. "자여야 합니다.")
		return
	end
	if clanNames[name] then
		notify(player, "이미 사용 중인 문파 이름입니다.")
		return
	end
	if throttled(player, "clan", 3) then
		return
	end

	-- 다른 사람에게 보이는 이름이므로 Roblox 텍스트 필터를 통과해야 한다
	local ok, filtered = pcall(function()
		local result = TextService:FilterStringAsync(name, player.UserId, Enum.TextFilterContext.PublicChat)
		return result:GetNonChatStringForBroadcastAsync()
	end)
	if not ok or filtered ~= name then
		notify(player, "사용할 수 없는 문파 이름입니다.")
		return
	end

	-- 모든 서버에서 하나뿐인 이름인지 확인하고 차지한다
	if not claimClanName(name, player.UserId) then
		notify(player, "이미 다른 문주가 쓰고 있는 문파 이름입니다.")
		return
	end
	if data.clan or PlayerData.Get(player) ~= data then
		return -- 확인하는 동안 다른 요청으로 이미 바뀌었다
	end
	clanNames[name] = true
	data.clan = name
	notify(player, "문파 [" .. name .. "]을(를) 창설했습니다!")
	refreshNameTag(player)
	pushState(player)
end)

---------------------------------------------------------------------
-- 능력치 분배
---------------------------------------------------------------------
statRemote.OnServerEvent:Connect(function(player, statName)
	local data = PlayerData.Get(player)
	if not data or typeof(statName) ~= "string" then
		return
	end
	if data.stats[statName] == nil or table.find(CombatRules.statNames, statName) == nil then
		return
	end
	if data.statPoints <= 0 or data.stats[statName] >= CombatRules.maxStat then
		return
	end

	data.statPoints -= 1
	data.stats[statName] += 1

	if statName == "con" or statName == "int" or statName == "wis" then
		refreshMaxHealth(player, data, false)
	end
	pushState(player)
	pushVitals(player)
end)

---------------------------------------------------------------------
-- 장비 장착 / 해제
---------------------------------------------------------------------
equipRemote.OnServerEvent:Connect(function(player, uid)
	local data = PlayerData.Get(player)
	if not data or typeof(uid) ~= "number" then
		return
	end
	local item = findItem(data, uid)
	if not item then
		return
	end
	local def = ItemData.items[item.id]
	if not def or not def.slot then
		return
	end
	-- 착용 레벨
	if def.level and data.level < def.level then
		notify(player, def.name .. "은(는) Lv." .. def.level .. "부터 착용할 수 있습니다.")
		return
	end
	-- 직업 전용 무기는 해당 직업만 장착 가능
	if def.job and def.job ~= data.job then
		local jobDef = JobData.jobs[def.job]
		notify(player, (jobDef and jobDef.name or "다른 직업") .. " 전용 무기입니다.")
		return
	end
	-- 보조 칸 물건(방패·화살통·법기·피리)은 jobs에 적힌 직업만
	if def.jobs and not def.jobs[data.job] then
		local names = {}
		for _, jid in ipairs(JobData.order) do
			if def.jobs[jid] then
				table.insert(names, JobData.jobs[jid].name)
			end
		end
		notify(player, def.name .. "은(는) " .. table.concat(names, "·") .. " 전용입니다.")
		return
	end

	local group = ItemData.slotGroups[def.slot] or { def.slot }

	-- 이미 착용 중이면 무시
	for _, slot in ipairs(group) do
		if getSlotUid(data, slot) == uid then
			return
		end
	end

	-- 빈 칸에 넣고, 없으면 첫 칸을 교체한다
	local target = group[1]
	for _, slot in ipairs(group) do
		if not getSlotUid(data, slot) then
			target = slot
			break
		end
	end
	local setBefore = SectArts.setOf(data)
	setSlotUid(data, target, uid)
	-- 문파 신물 세 부위를 다 갖추면 세트 효과(심법) 알림
	local setAfter = SectArts.setOf(data)
	if setAfter and setAfter ~= setBefore then
		local S = SectArts.sets[setAfter]
		notify(player, string.format("문파 신물 세트 완성! 「%s(%s)」 — %s", S.name, S.han, S.desc))
	end

	refreshMaxHealth(player, data, false)
	refreshVisuals(player)
	pushState(player)
	pushVitals(player)
end)

unequipRemote.OnServerEvent:Connect(function(player, slot)
	local data = PlayerData.Get(player)
	if not data or typeof(slot) ~= "string" or not validSlots[slot] then
		return
	end
	if not getSlotUid(data, slot) then
		return
	end
	setSlotUid(data, slot, nil)

	refreshMaxHealth(player, data, false)
	refreshVisuals(player)
	pushState(player)
	pushVitals(player)
end)

---------------------------------------------------------------------
-- 개인 설정 저장 (계정 단위, 모든 캐릭터 공통): 정해진 키와 값만 받는다
---------------------------------------------------------------------
local SETTING_VALUES = {
	enhanceFx = { all = true, mine = true, off = true }, -- 강화 빛 보기: 모두 / 내 것만 / 끄기
	enhanceDim = { [true] = true, [false] = true }, -- 강화 빛 은은하게
	shake = { [true] = true, [false] = true }, -- 화면 흔들림
	bgm = { [true] = true, [false] = true }, -- 배경 음악
	damageNumbers = { [true] = true, [false] = true }, -- 피해 숫자
	autoPotion = { [0] = true, [30] = true, [50] = true }, -- 자동 물약 (체력 %)
	autoMana = { [0] = true, [20] = true, [40] = true }, -- 자동 마나 물약 (MP %)
	skillVoice = { all = true, boss = true, off = true }, -- 기합 소리: 모두 / 보스만 / 끄기
}
settingsRemote.OnServerEvent:Connect(function(player, t)
	if typeof(t) ~= "table" or throttled(player, "settings", 0.3) then
		return
	end
	local account = PlayerData.Account(player)
	if not account then
		return
	end
	local saved = type(account.settings) == "table" and account.settings or {}
	for key, allowed in pairs(SETTING_VALUES) do
		local v = t[key]
		if v ~= nil and allowed[v] then
			saved[key] = v
		end
	end
	account.settings = saved
end)

---------------------------------------------------------------------
-- 플레이어 공격 모드 토글
---------------------------------------------------------------------
pvpRemote.OnServerEvent:Connect(function(player)
	if throttled(player, "pvp", 1) then
		return
	end
	pvpMode[player] = not pvpMode[player]
	notify(player, pvpMode[player] and "플레이어 공격 모드: ON" or "플레이어 공격 모드: OFF")
	local d = PlayerData.Get(player)
	if pvpMode[player] and d and d.level <= NEWBIE_PROTECT_LEVEL then
		notify(player, string.format("Lv.%d 이하는 초보 보호 중이라 다른 무인과 싸울 수 없습니다 (공격도, 공격받는 것도 막힘).", NEWBIE_PROTECT_LEVEL))
	end
	pushState(player)
end)

---------------------------------------------------------------------
-- 전투 유틸 (몬스터 / 플레이어 공통)
---------------------------------------------------------------------
local function getAttacker(player)
	local data = PlayerData.Get(player)
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (data and hum and root) or hum.Health <= 0 then
		return nil
	end
	return data, hum, root
end

-- 플레이어끼리 공격(PK) 규칙: 공격하는 쪽이 공격 모드(PK ON)일 때만, 둘 다 마을(안전 지대) 밖이고, 같은 파티가 아닐 때.
-- 파티는 ServerScriptService.Party가 플레이어 속성 "PartyId"로 알려 준다. victim = Player 또는 임시 무인 Model
local function sameParty(a, b)
	local pa = a and a:GetAttribute("PartyId")
	return pa ~= nil and pa == (b and b:GetAttribute("PartyId"))
end
local function pkAllowed(attacker, attackerPos, victim, victimPos)
	if not pvpMode[attacker] then
		return false, "pvp"
	end
	local ad = PlayerData.Get(attacker)
	local vd = typeof(victim) == "Instance" and victim:IsA("Player") and PlayerData.Get(victim) or nil
	if (ad and ad.level <= NEWBIE_PROTECT_LEVEL) or (vd and vd.level <= NEWBIE_PROTECT_LEVEL) then
		return false, "newbie"
	end
	if WorldConfig.isInSafeZone(victimPos) or (attackerPos and WorldConfig.isInSafeZone(attackerPos)) then
		return false, "safe"
	end
	if sameParty(attacker, victim) then
		return false, "party"
	end
	return true
end

-- Studio 시험용 임시 무인: workspace.DebugPlayers 안의 캐릭터 Model을 플레이어처럼 때릴 수 있다 (실서버에서는 쓰지 않는다).
-- 속성: Lawful(협의, 기본 0) · PartyId · Pvp(임시 무인이 공격 모드인지) — DebugDummy 함수로 만든다
local IS_STUDIO_PK = game:GetService("RunService"):IsStudio()
local function dummyFolder()
	return IS_STUDIO_PK and workspace:FindFirstChild("DebugPlayers") or nil
end

-- 클라이언트가 보낸 대상이 공격 가능한지 확인한다. 가능하면 종류와 Humanoid/Root를 돌려준다.
local function resolveTarget(player, target)
	if typeof(target) ~= "Instance" or not target:IsA("Model") then
		return nil
	end
	local tHum = target:FindFirstChildOfClass("Humanoid")
	local tRoot = target:FindFirstChild("HumanoidRootPart") or target.PrimaryPart
	if not tHum or not tRoot or tHum.Health <= 0 then
		return nil
	end

	local monstersFolder = workspace:FindFirstChild("Monsters")
	if monstersFolder and target.Parent == monstersFolder then
		return "monster", tHum, tRoot
	end

	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local targetPlayer = Players:GetPlayerFromCharacter(target)
	if targetPlayer and targetPlayer ~= player and pkAllowed(player, myRoot and myRoot.Position, targetPlayer, tRoot.Position) then
		return "player", tHum, tRoot
	end
	local df = dummyFolder()
	if df and target.Parent == df and pkAllowed(player, myRoot and myRoot.Position, target, tRoot.Position) then
		return "player", tHum, tRoot
	end
	return nil
end

-- 중심에서 radius 안에 있는 공격 가능한 대상들 (몬스터 + 공격 모드가 켜진 경우 플레이어)
local function nearbyEnemies(player, center, radius)
	local list = {}

	local monstersFolder = workspace:FindFirstChild("Monsters")
	if monstersFolder then
		for _, m in ipairs(monstersFolder:GetChildren()) do
			local h = m:FindFirstChildOfClass("Humanoid")
			local rp = m.PrimaryPart
			if h and rp and h.Health > 0 and (rp.Position - center).Magnitude <= radius then
				table.insert(list, { kind = "monster", model = m, hum = h, root = rp })
			end
		end
	end

	if pvpMode[player] then
		local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local myPos = myRoot and myRoot.Position
		for _, other in ipairs(Players:GetPlayers()) do
			local char = other.Character
			local h = char and char:FindFirstChildOfClass("Humanoid")
			local rp = char and char:FindFirstChild("HumanoidRootPart")
			if other ~= player and h and rp and h.Health > 0 and pkAllowed(player, myPos, other, rp.Position) then
				if (rp.Position - center).Magnitude <= radius then
					table.insert(list, { kind = "player", model = char, hum = h, root = rp })
				end
			end
		end
		local df = dummyFolder()
		if df then
			for _, d in ipairs(df:GetChildren()) do
				local h = d:FindFirstChildOfClass("Humanoid")
				local rp = d:FindFirstChild("HumanoidRootPart")
				if h and rp and h.Health > 0 and (rp.Position - center).Magnitude <= radius and pkAllowed(player, myPos, d, rp.Position) then
					table.insert(list, { kind = "player", model = d, hum = h, root = rp })
				end
			end
		end
	end

	return list
end

-- center 주변의 살아 있는 플레이어 (자신 포함)
local function alliesNear(player, center, radius)
	local list = {}
	for _, other in ipairs(Players:GetPlayers()) do
		local char = other.Character
		local h = char and char:FindFirstChildOfClass("Humanoid")
		local rp = char and char:FindFirstChild("HumanoidRootPart")
		if h and rp and h.Health > 0 then
			if other == player or (rp.Position - center).Magnitude <= radius then
				table.insert(list, other)
			end
		end
	end
	return list
end

-- canCrit: 기본 공격·공격 스킬 (지속 피해는 치명타 없음)
local function dealDamage(player, victim, damage, color, canCrit)
	if victim.kind == "monster" then
		if victim.model:GetAttribute("Evading") then
			-- 너무 멀리 끌려와 제자리로 돌아가는 몬스터: 끌고 가서 일방적으로 때리지 못하게
			CombatRules.showDamage(victim.root, "면역", Color3.fromRGB(200, 200, 200))
			return
		end
		victim.model:SetAttribute("LastHitBy", player.UserId)
		-- 보스 호신강기 등: 받는 피해 배율 (BossPatterns가 건다)
		local taken = victim.model:GetAttribute("DamageTakenMult")
		if taken then
			damage = math.max(1, math.floor(damage * taken))
		end
	else
		victim.model:SetAttribute("LastHitByPlayer", player.UserId)
		victim.model:SetAttribute("LastHitTime", os.time())
		local reduction = victim.model:GetAttribute("DamageReduction") or 0
		damage = math.max(1, math.floor(damage * (1 - reduction)))
	end
	local crit = false
	local art = canCrit and SectArts.totals(PlayerData.Get(player)) or nil
	if canCrit then
		local data = PlayerData.Get(player)
		if data and math.random() < art.crit then
			crit = true
			damage = math.floor(damage * CombatRules.CRIT_MULT)
		end
	end
	victim.hum:TakeDamage(damage)
	if art then
		-- 비전: 금정신공(준 피해만큼 체력 회복) · 만천화우(독: 0.4초 뒤 추가 피해 40%)
		if art.leech > 0 then
			local myHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if myHum and myHum.Health > 0 then
				myHum.Health = math.min(myHum.MaxHealth, myHum.Health + damage * art.leech)
			end
		end
		if art.poison > 0 and math.random() < art.poison then
			local extra = math.max(1, math.floor(damage * 0.4))
			task.delay(0.4, function()
				if victim.hum.Parent and victim.hum.Health > 0 then
					dealDamage(player, victim, extra, Color3.fromRGB(120, 220, 90), false)
				end
			end)
		end
	end
	if crit then
		CombatRules.showDamage(victim.root, damage .. "!", Color3.fromRGB(255, 150, 40), true)
	else
		CombatRules.showDamage(victim.root, tostring(damage), color or Color3.fromRGB(255, 220, 80))
	end
	-- 타격 반응 (번쩍임·파편·밀려남·움찔)
	local pRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	CombatFx.hit(victim, pRoot and pRoot.Position, color)
end

local function showTracer(from, to, color)
	local dist = (to - from).Magnitude
	if dist < 1 then
		return
	end
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Size = Vector3.new(0.2, 0.2, dist)
	part.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -dist / 2)
	part.Parent = workspace
	Debris:AddItem(part, 0.15)
end

-- 스킬 이펙트: 서버는 "무엇을 어디서 어디로"만 보내고, 그리는 건 각 클라이언트(SkillFx 모듈)가 한다.
-- 렉을 줄이려고 근처(FX_RADIUS 안) 플레이어에게만 보낸다.
local FX_RADIUS = 260
local function fireFx(id, character, info)
	if not character or not info or not info.from then
		return
	end
	for _, other in ipairs(Players:GetPlayers()) do
		local rp = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if rp and (rp.Position - info.from).Magnitude <= FX_RADIUS then
			skillFxRemote:FireClient(other, id, character, info)
		end
	end
end

local function rootsOfVictims(list)
	local out = {}
	for _, v in ipairs(list) do
		table.insert(out, v.root)
	end
	return out
end

local function rootsOfPlayers(list)
	local out = {}
	for _, p in ipairs(list) do
		local rp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if rp then
			table.insert(out, rp)
		end
	end
	return out
end

-- 몬스터 상태이상 (속성 + 토큰으로 만료 처리)
local bossStunImmune = setmetatable({}, { __mode = "k" }) -- [model] = 이 시각까지 기절 면역 (죽은 보스 모델은 저절로 빠진다)
local function setMonsterStatus(model, attr, value, duration)
	-- 필드 보스: 기절은 짧게(40%) 걸리고 그 뒤 6초 동안 면역, 감속·약화는 절반만
	if model:GetAttribute("Boss") then
		if attr == "Stunned" then
			local now = os.clock()
			if (bossStunImmune[model] or 0) > now then
				if model.PrimaryPart then
					CombatRules.showDamage(model.PrimaryPart, "저항", Color3.fromRGB(200, 200, 200))
				end
				return
			end
			duration *= 0.4
			bossStunImmune[model] = now + duration + 6
		elseif typeof(value) == "number" then
			value = 1 - (1 - value) * 0.5
		end
	end
	local token = (model:GetAttribute(attr .. "Token") or 0) + 1
	model:SetAttribute(attr .. "Token", token)
	model:SetAttribute(attr, value)
	task.delay(duration, function()
		if model.Parent and model:GetAttribute(attr .. "Token") == token then
			model:SetAttribute(attr, nil)
		end
	end)
end

local function startDot(player, victim, damagePerSecond, duration)
	task.spawn(function()
		for _ = 1, duration do
			task.wait(1)
			if not victim.model.Parent or victim.hum.Health <= 0 then
				break
			end
			dealDamage(player, victim, damagePerSecond, Color3.fromRGB(150, 220, 90))
		end
	end)
end

---------------------------------------------------------------------
-- 기본 공격
---------------------------------------------------------------------
attackRemote.OnServerEvent:Connect(function(player, target)
	local data, _, root = getAttacker(player)
	if not data then
		return
	end

	local r = rt(player)
	local now = os.clock()
	if now - r.lastAttack < ATTACK_COOLDOWN then
		return
	end

	-- 안전지대에서는 공격 불가
	if WorldConfig.isInSafeZone(root.Position) then
		return
	end

	local kind, tHum, tRoot = resolveTarget(player, target)
	if not kind then
		return
	end

	local job = jobOf(data)
	local range = (job and job.attackRange or 8) + 3
	if (tRoot.Position - root.Position).Magnitude > range then
		return
	end

	-- 연속 공격: 직전 공격에서 COMBO_WINDOW초 안이면 다음 타(1 → 2 → 3타 마무리 → 1), 아니면 1타부터
	if now - (r.lastAttack or -99) <= Motions.COMBO_WINDOW then
		r.combo = (r.combo or 0) % 3 + 1
	else
		r.combo = 1
	end
	r.lastAttack = now
	local combo = Motions.JOB_COMBO[data.job]
	local motionKey = combo and combo[r.combo] or Motions.JOB_ATTACK[data.job] or "slash"

	-- 공격 모션: 직업별 연속 동작 재생
	-- (대상 쪽으로 몸 돌리기는 클라이언트 HUD가 한다. 서버가 플레이어 캐릭터의 CFrame을 바꾸면
	--  클라이언트 위치가 강제로 덮어써져 화면이 툭 끊기기 때문)
	CombatFx.play(player.Character, motionKey, 1)
	lockMovement(player, motionKey, 1)
	if range > 14 then
		fireFx("basic:" .. tostring(data.job), player.Character, { from = root.Position, to = tRoot.Position })
	end

	local victim = { kind = kind, model = target, hum = tHum, root = tRoot }

	-- 명중 판정 (리니지: d20 + 명중치 대 대상 AC)
	local hitRate = hitRateOf(player, data)
	local hit
	if kind == "monster" then
		hit = CombatRules.pcHitsMonster(hitRate, target:GetAttribute("AC") or 10)
	else
		hit = CombatRules.pcHitsPc(hitRate, target:GetAttribute("AC") or 10)
	end
	if not hit then
		CombatRules.showDamage(tRoot, "MISS", Color3.fromRGB(200, 200, 200))
		return
	end

	dealDamage(player, victim, rollPlayerDamage(player, data, target:GetAttribute("Large") == true), nil, true)
end)

---------------------------------------------------------------------
-- 스킬 (F1~F10)
---------------------------------------------------------------------
local function skillDamage(player, data, skill)
	local base
	if skill.power then
		-- 술법 피해: 주사위 + 직업 능력치 피해(리니지 표) + 무기 강화
		base = CombatRules.roll(skill.power[1], skill.power[2], skill.power[3]) + statDamageOf(data) + weaponEnhance(data)
	else
		-- 무공: 무기 주사위 하나(작은 몸집 기준) + 고정 피해
		local small, _, flat = getWeaponRoll(data)
		base = math.random(1, small) + flat
	end
	base += buffTotals(player).dmg
	return math.max(1, math.floor(base * (skill.mult or 1) * jobDamageMult(data)))
end

local function castAttack(player, data, root, skill, target)
	if WorldConfig.isInSafeZone(root.Position) then
		notify(player, "안전지대에서는 공격할 수 없습니다.")
		return false
	end

	local main = nil
	local center = root.Position
	local startPos = root.Position -- 돌진 전 위치 (이펙트용)

	if not skill.selfAoe then
		local kind, tHum, tRoot = resolveTarget(player, target)
		local model = target

		-- 대상을 지정하지 않았으면 사거리 안에서 가장 가까운 적을 자동으로 고른다
		if not kind then
			local list = nearbyEnemies(player, root.Position, skill.range)
			table.sort(list, function(a, b)
				return (a.root.Position - root.Position).Magnitude < (b.root.Position - root.Position).Magnitude
			end)
			local first = list[1]
			if first then
				kind, model, tHum, tRoot = first.kind, first.model, first.hum, first.root
			end
		end

		if not kind then
			notify(player, "대상이 없습니다.")
			return false
		end
		if (tRoot.Position - root.Position).Magnitude > skill.range + 3 then
			notify(player, "사거리 밖입니다.")
			return false
		end

		main = { kind = kind, model = model, hum = tHum, root = tRoot }
		center = tRoot.Position
	end

	-- 피해를 받는 대상 목록
	local victims = {}
	if skill.radius then
		victims = nearbyEnemies(player, center, skill.radius)
		if main then
			local present = false
			for _, v in ipairs(victims) do
				if v.model == main.model then
					present = true
					break
				end
			end
			if not present then
				table.insert(victims, main)
			end
		end
	elseif main then
		victims = { main }
	end

	if #victims == 0 then
		notify(player, "주변에 대상이 없습니다.")
		return false
	end

	-- 돌진: 대상 바로 앞으로 이동
	if skill.rush and main then
		local away = root.Position - main.root.Position
		away = Vector3.new(away.X, 0, away.Z)
		if away.Magnitude < 0.1 then
			away = Vector3.new(0, 0, 1)
		end
		local dest = main.root.Position + away.Unit * 4
		-- 도착 높이는 그 자리 땅 높이 + 지금 발에서 몸통까지 높이 (예전엔 지금 높이 그대로 옮겨
		-- 오르막 위 대상에게 돌진하면 땅에 파묻혔다가 튕겨 날아갔다). 가는 길에 벽이 있으면 그 앞에서 멈춘다.
		local char = root.Parent
		local rushRay = RaycastParams.new()
		rushRay.FilterType = Enum.RaycastFilterType.Exclude
		rushRay.FilterDescendantsInstances = { char, main.model }
		rushRay.IgnoreWater = true
		local below = workspace:Raycast(root.Position, Vector3.new(0, -12, 0), rushRay)
		local lift = below and (root.Position.Y - below.Position.Y) or 3
		lift = math.clamp(lift, 2, 4)
		local flatTo = Vector3.new(dest.X - root.Position.X, 0, dest.Z - root.Position.Z)
		local wall = flatTo.Magnitude > 0.5 and workspace:Raycast(root.Position, flatTo, rushRay)
		if wall and wall.Normal.Y < 0.6 then
			dest = wall.Position - flatTo.Unit * 2
		end
		local ground = workspace:Raycast(Vector3.new(dest.X, math.max(root.Position.Y, main.root.Position.Y) + 8, dest.Z), Vector3.new(0, -60, 0), rushRay)
		local y = ground and ground.Position.Y + lift or root.Position.Y
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.lookAt(
			Vector3.new(dest.X, y, dest.Z),
			Vector3.new(main.root.Position.X, y, main.root.Position.Z)
		)
	end


	-- 상태이상 / 지속 피해 (몬스터에게만 상태이상이 적용된다)
	for _, v in ipairs(victims) do
		if v.kind == "monster" then
			if skill.stun then
				setMonsterStatus(v.model, "Stunned", true, skill.stun)
			end
			if skill.slow then
				setMonsterStatus(v.model, "SpeedMult", skill.slow[1], skill.slow[2])
			end
			if skill.weaken then
				setMonsterStatus(v.model, "DamageMult", skill.weaken[1], skill.weaken[2])
			end
		end
		if skill.dot then
			startDot(player, v, skill.dot[1], skill.dot[2])
		end
	end

	-- 직접 피해 (mult가 0인 스킬은 피해 없이 상태이상만)
	if skill.mult ~= 0 then
		local hits = skill.hits or 1
		task.spawn(function()
			for i = 1, hits do
				for _, v in ipairs(victims) do
					if v.hum.Health > 0 then
						dealDamage(player, v, skillDamage(player, data, skill), Color3.fromRGB(255, 170, 60), true)
					end
				end
				if i < hits then
					task.wait(0.15)
				end
			end
		end)
	end

	return true, {
		from = root.Position,
		start = startPos,
		to = main and main.root.Position or root.Position,
		radius = skill.radius,
		targets = rootsOfVictims(victims),
	}
end

local function castHeal(player, data, root, skill)
	local recipients = { player }
	if skill.radius then
		recipients = alliesNear(player, root.Position, skill.radius)
	end

	for _, other in ipairs(recipients) do
		local char = other.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local rp = char and char:FindFirstChild("HumanoidRootPart")
		if hum and rp and hum.Health > 0 then
			local amount = CombatRules.roll(skill.heal[1], skill.heal[2], skill.heal[3]) + math.floor(data.stats.wis * 0.5)
			hum.Health = math.min(hum.MaxHealth, hum.Health + amount)
			CombatRules.showDamage(rp, "+" .. amount, Color3.fromRGB(120, 255, 140))
		end
	end
	return true, { from = root.Position, radius = skill.radius, targets = rootsOfPlayers(recipients) }
end

local function castBuff(player, data, root, skill)
	local recipients = { player }
	if skill.radius then
		recipients = alliesNear(player, root.Position, skill.radius)
	end

	local b = skill.buff
	for _, other in ipairs(recipients) do
		local r = rt(other)
		r.buffs[skill.id] = {
			name = skill.name,
			icon = skill.icon,
			dur = b.duration,
			expires = os.clock() + b.duration,
			dmg = b.dmg,
			hit = b.hit,
			speed = b.speed,
			reduction = b.reduction,
		}
		applyBuffEffects(other)
		pushVitals(other)
		if other ~= player then
			notify(other, player.DisplayName .. "님의 " .. skill.name .. " 효과를 받았습니다.")
		end
	end
	return true, { from = root.Position, radius = skill.radius, targets = rootsOfPlayers(recipients) }
end

skillRemote.OnServerEvent:Connect(function(player, slotIndex, target)
	if typeof(slotIndex) ~= "number" then
		return
	end
	local data, _, root = getAttacker(player)
	if not data then
		return
	end

	local job = jobOf(data)
	if not job then
		notify(player, "먼저 직업을 선택하세요.")
		return
	end
	local entry = data.hotbar[tostring(slotIndex)]
	if typeof(entry) ~= "string" then
		return
	end
	if entry:sub(1, 5) == "item:" then
		if useConsumable(player, data, entry:sub(6)) then
			skillCooldownRemote:FireClient(player, slotIndex, POTION_COOLDOWN)
		end
		return
	end
	local skill = findSkill(job, entry)
	if not skill then
		return
	end

	local r = rt(player)
	local now = os.clock()
	if now - r.lastSkill < 0.3 then
		return
	end
	if data.level < skill.level then
		notify(player, skill.name .. ": Lv." .. skill.level .. " 이상 사용 가능합니다.")
		return
	end
	if (r.cooldowns[skill.id] or 0) > now then
		return
	end
	if r.mp < skill.mp then
		notify(player, "MP가 부족합니다.")
		return
	end

	local ok, fx = false, nil
	if skill.kind == "attack" then
		ok, fx = castAttack(player, data, root, skill, target)
	elseif skill.kind == "heal" then
		ok, fx = castHeal(player, data, root, skill)
	elseif skill.kind == "buff" then
		ok, fx = castBuff(player, data, root, skill)
	end
	if not ok then
		return
	end

	-- 스킬 모션: 범위 공격은 회전, 회복·강화는 두 손 들기, 나머지는 직업 기본 공격
	if skill.kind == "attack" then
		if skill.motion and Motions.list[skill.motion] then
			-- 스킬이 정한 동작 (고레벨 광역 무공: 뛰어올라 내려찍기 · 낮게 앉아 쏘기 등)
			CombatFx.play(player.Character, skill.motion, 1.1)
			lockMovement(player, skill.motion, 1.1)
		elseif skill.selfAoe then
			CombatFx.play(player.Character, "spin", 1.2)
			lockMovement(player, "spin", 1.2)
		else
			-- 단일 대상 스킬은 연속 공격 2타 동작 (기본 공격과 달라 보이게)
			local combo = Motions.JOB_COMBO[data.job]
			local key = combo and combo[2] or Motions.JOB_ATTACK[data.job] or "slash"
			CombatFx.play(player.Character, key, 1.1)
			lockMovement(player, key, 1.1)
		end
	else
		CombatFx.play(player.Character, "raise", 1.2)
		lockMovement(player, "raise", 1.2)
	end
	if fx then
		fireFx(skill.id, player.Character, fx)
	end

	r.lastSkill = now
	r.mp -= skill.mp
	r.cooldowns[skill.id] = now + skill.cooldown
	skillCooldownRemote:FireClient(player, slotIndex, skill.cooldown)
	pushVitals(player)
end)

---------------------------------------------------------------------
-- 바닥 아이템 줍기
---------------------------------------------------------------------
pickupRemote.OnServerEvent:Connect(function(player, part)
	if typeof(part) ~= "Instance" or not part:IsA("BasePart") or part.Parent ~= groundFolder then
		return
	end

	local data, _, root = getAttacker(player)
	if not data then
		return
	end

	if (part.Position - root.Position).Magnitude > PICKUP_RANGE then
		notify(player, "너무 멉니다.")
		return
	end

	local ownerId = part:GetAttribute("OwnerId")
	local ownerUntil = part:GetAttribute("OwnerUntil") or 0
	if ownerId and ownerId ~= player.UserId and os.time() < ownerUntil then
		notify(player, "아직 주울 수 없습니다.")
		return
	end

	local kind = part:GetAttribute("Kind")
	if kind == "gold" then
		local amount = part:GetAttribute("Amount") or 0
		data.gold += amount
		notify(player, "금전 +" .. amount)
	elseif kind == "item" then
		local itemId = part:GetAttribute("ItemId")
		local def = ItemData.items[itemId]
		if not def then
			return
		end
		local item = addItem(data, itemId, part:GetAttribute("Amount") or 1)
		local enhance = part:GetAttribute("Enhance")
		if enhance and item and not def.stackable then
			item.enhance = enhance
		end
		notify(player, "획득: " .. def.name)
	else
		return
	end

	part:Destroy()
	pushState(player)
end)

---------------------------------------------------------------------
-- 경험치 지급 + 레벨업 (몬스터 처치, 의뢰 보상에서 공용)
---------------------------------------------------------------------
-- 새로 배운 스킬을 단축창 빈칸에 넣고 알려 준다 (레벨업, 개발용 /레벨 명령에서 공용)
local function learnSkills(player, data, oldLevel)
	local job = jobOf(data)
	if job then
		for _, skill in ipairs(job.skills) do
			if skill.level > oldLevel and skill.level <= data.level then
				-- 새 스킬은 단축창 빈칸(1~10)에 바로 넣어 준다 (처음 하는 사람이 스킬창을 몰라도 쓸 수 있게)
				-- 예전 캐릭터는 7·8번에 물약이 들어 있다: 그 칸은 물약 버튼이 따로 생겼으니 스킬에 내준다
				local placed = nil
				local onBar = false
				for _, k in ipairs({ "7", "8" }) do
					if data.hotbar[k] == "item:potion_hp" or data.hotbar[k] == "item:potion_mp" then
						data.hotbar[k] = nil
					end
				end
				for i = 1, 10 do
					if data.hotbar[tostring(i)] == skill.id then
						onBar = true
					end
				end
				if not onBar then
					for i = 1, 10 do
						if not data.hotbar[tostring(i)] then
							data.hotbar[tostring(i)] = skill.id
							placed = i
							break
						end
					end
				end
				if placed then
					notify(player, "새 스킬 습득: " .. skill.name .. " (단축창 " .. placed .. "번 칸에 넣었습니다)")
				else
					notify(player, "새 스킬 습득: " .. skill.name .. " (스킬창에서 단축창에 등록하세요)")
				end
			end
		end
	end
end

local function grantExp(player, data, amount)
	amount = math.floor(amount * (1 + SectArts.totals(data).expPct)) -- 비전 (종남 선천공 등)
	local oldLevel = data.level
	data.exp += amount

	local gained = 0
	while data.exp >= expToNext(data.level) do
		data.exp -= expToNext(data.level)
		data.level += 1
		gained += 1
	end
	if gained > 0 then
		data.statPoints += gained * CombatRules.statPointsPerLevel
		notify(player, "레벨 업! Lv." .. data.level .. " (능력치 포인트 +" .. gained * CombatRules.statPointsPerLevel .. ")")
		refreshMaxHealth(player, data, true)
		addRecord(player, data, nil, 0) -- 레벨 조건 칭호

		learnSkills(player, data, oldLevel)
	end
	return gained
end

-- 다른 서버 스크립트(의뢰 등)가 쓸 수 있게 기능을 공개한다 (ServerScriptService.ServerApi)
do
	local Api = require(script.Parent:WaitForChild("ServerApi"))
	Api.getData = PlayerData.Get
	Api.addItem = addItem
	Api.grantExp = grantExp
	Api.notify = notify
	Api.addRecord = addRecord
	Api.pushState = function(player)
		pushState(player)
	end
	Api.removeItem = removeItem
	Api.equipWeapon = function(player, data, uid) -- 의뢰 보상 무기를 바로 쥐여 줄 때
		setSlotUid(data, "weapon", uid)
		refreshMaxHealth(player, data, false)
		refreshVisuals(player)
	end
	Api.refreshMove = applyBuffEffects -- 이동 속도 다시 계산 (탈것 타기/내리기)
	Api.refreshVisuals = function(player) -- 장비 외형 다시 붙이기 (말 타면 무기를 등으로)
		refreshVisuals(player)
	end
	-- 버프 걸기: buff = { name, duration(초), dmg, hit, speed, reduction }
	Api.refreshNameTags = function() -- 본거지 주인이 바뀌면 (Hq) 모든 이름표를 다시
		for _, p in ipairs(Players:GetPlayers()) do
			refreshNameTag(p)
		end
	end
	-- 문파 비전을 바꿨을 때: 최대 체력·이동·받는 피해·상태창 다시 계산
	Api.refreshStats = function(player)
		local data = PlayerData.Get(player)
		if data then
			refreshMaxHealth(player, data, false)
		end
		applyBuffEffects(player)
		pushState(player)
		pushVitals(player)
	end
	Api.addBuff = function(player, id, buff)
		local r = rt(player)
		r.buffs[id] = {
			name = buff.name,
			icon = buff.icon,
			dur = buff.duration or 60,
			expires = os.clock() + (buff.duration or 60),
			dmg = buff.dmg,
			hit = buff.hit,
			speed = buff.speed,
			reduction = buff.reduction,
		}
		applyBuffEffects(player)
		pushVitals(player)
	end
	Api.ready = true
end

---------------------------------------------------------------------
-- 몬스터 처치: 경험치·성향은 즉시, 금전과 아이템은 바닥에 떨어진다
---------------------------------------------------------------------
-- 점령한 본거지의 땅인가: 위치에서 가장 가까운 본거지(정전·사냥터 기준)가 그 문파의 것이면 true
local HQ_CFG = WorldConfig.hq
local function inOwnedLand(data, position)
	if not data.clan then
		return false
	end
	local hqState = ReplicatedStorage:FindFirstChild("HqState")
	if not hqState then
		return false
	end
	local bestId, bestDist = nil, HQ_CFG.huntBonusRange or 260
	local flat = Vector3.new(position.X, 0, position.Z)
	for _, r in ipairs(WorldMap.regions) do
		if r.hq then
			local d = (Vector3.new(r.pos.X, 0, r.pos.Z) - flat).Magnitude
			for _, h in ipairs(r.hunt or {}) do
				d = math.min(d, (Vector3.new(h.at.X, 0, h.at.Z) - flat).Magnitude)
			end
			local gate = hqState:GetAttribute(r.id .. "_gate") -- 본거지 정문 (산 중턱에 있어 마을과 멀다)
			if typeof(gate) == "Vector3" then
				d = math.min(d, (Vector3.new(gate.X, 0, gate.Z) - flat).Magnitude)
			end
			if d < bestDist then
				bestId, bestDist = r.id, d
			end
		end
	end
	return bestId ~= nil and hqState:GetAttribute(bestId .. "_owner") == data.clan
end

killedEvent.Event:Connect(function(userId, monsterId, position, elite, expMult)
	local player = userId and Players:GetPlayerByUserId(userId)
	local def = MonsterData[monsterId]
	if not player or not def then
		return
	end
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	local E = elite and CombatRules.ELITE or nil -- 정예 몬스터: 경험치·금전·드롭 확률이 늘어난다

	-- 점령 문파원은 자기 본거지 땅에서 경험치·금전 보너스
	local bonus = inOwnedLand(data, position) and (1 + (HQ_CFG.huntBonus or 0.1)) or 1
	-- 게임패스 「수련 비급」: 처치 경험치 +50% (Monetization이 PassExp 속성을 켠다)
	-- 수련 단약(상점): 남은 시간 동안 처치 경험치 2배
	local boost = (player:GetAttribute("ExpBoostUntil") or 0) > os.time() and 2 or 1
	boost *= expMult or 1 -- 레벨 편차: 높은 레벨로 나온 몬스터는 경험치를 조금 더
	boost *= Growth.expMult(player, position) -- 오늘의 수련장 · 주말 이벤트 · 복귀 · 친구 동행 (ReplicatedStorage.Growth)
	local gained = grantExp(player, data, math.floor(def.exp * bonus * (E and E.exp or 1) * (player:GetAttribute("PassExp") and 1.5 or 1) * boost))
	if E then
		notify(player, string.format("정예 %s 처치! 경험치·금전 %d배", def.name, E.exp))
	end

	-- 함께 사냥: 근처(40스터드)에서 같이 싸우던 다른 플레이어도 경험치 절반 (레벨 차 10 이내, 보스는 기여 보상이 따로 있어 제외)
	-- 파티원은 더 넓게(80스터드)·더 많이(70%) 받고 레벨 차도 15까지 (Party). 보스도 파티원에게는 30%
	local partyShared = {}
	if position and player:GetAttribute("PartyId") then
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and sameParty(player, other) then
				local oData = PlayerData.Get(other)
				local oChar = other.Character
				local oHum = oChar and oChar:FindFirstChildOfClass("Humanoid")
				local oRoot = oChar and oChar:FindFirstChild("HumanoidRootPart")
				if oData and oHum and oRoot and oHum.Health > 0
					and (oRoot.Position - position).Magnitude <= 80
					and math.abs(oData.level - data.level) <= 15 then
					partyShared[other] = true
					grantExp(other, oData, math.floor(def.exp * (def.boss and 0.3 or 0.7) * (expMult or 1)))
					pushState(other)
				end
			end
		end
	end
	if not def.boss and position then
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and not partyShared[other] then
				local oData = PlayerData.Get(other)
				local oChar = other.Character
				local oHum = oChar and oChar:FindFirstChildOfClass("Humanoid")
				local oRoot = oChar and oChar:FindFirstChild("HumanoidRootPart")
				if oData and oHum and oRoot and oHum.Health > 0
					and (oRoot.Position - position).Magnitude <= 40
					and math.abs(oData.level - data.level) <= 10
					and not WorldConfig.isInSafeZone(oRoot.Position) then
					grantExp(other, oData, math.floor(def.exp * 0.5))
					pushState(other)
				end
			end
		end
	end

	local ownerUntil = os.time() + DROP_OWNER_SECONDS

	-- 금전 드롭
	-- 게임패스 「만금 전낭」: 금전 +50%
	local gold = math.floor(math.random(def.gold[1], def.gold[2]) * bonus * (E and E.gold or 1) * (player:GetAttribute("PassGold") and 1.5 or 1) * (1 + SectArts.totals(data).goldPct) * Growth.goldMult(position))
	createGroundDrop(position, "gold", "💰 금전 " .. gold, Color3.fromRGB(255, 210, 60), {
		Amount = gold,
		OwnerId = userId,
		OwnerUntil = ownerUntil,
	})

	-- 아이템 드롭
	for _, drop in ipairs(def.drops) do
		local dropId = drop.id
		if drop.weaponTier then
			-- 잡은 플레이어 직업의 해당 단계 무기
			local list = data and ItemData.jobWeapons[data.job]
			dropId = list and list[drop.weaponTier]
		elseif drop.sectMat then
			-- 문파 신물 재료: 잡은 플레이어가 비전을 전수받은 문파 가운데 하나 (전수받은 문파가 없으면 안 나온다)
			local learned = data and type(data.arts) == "table" and data.arts.learned
			local pool = {}
			if type(learned) == "table" then
				for sect, on in pairs(learned) do
					if on then
						table.insert(pool, sect)
					end
				end
			end
			table.sort(pool)
			dropId = #pool > 0 and ("mat_sect_" .. pool[math.random(#pool)]) or nil
		end
		-- 강화부적은 3%가 축복받은 강화부적으로 나온다 (리니지 클래식)
		if dropId and ItemData.items[dropId .. "_b"] and ItemData.items[dropId].type == "scroll" and math.random() < ItemData.enhance.blessDropChance then
			dropId ..= "_b"
		end
		local itemDef = dropId and ItemData.items[dropId]
		if itemDef and (not drop.minLevel or (data and data.level >= drop.minLevel)) and math.random() < drop.chance * (E and E.drop or 1) then
			local color = itemDef.type == "scroll" and Color3.fromRGB(120, 200, 255)
				or itemDef.type == "material" and (itemDef.rare and Color3.fromRGB(255, 120, 90) or Color3.fromRGB(255, 196, 120))
				or Color3.fromRGB(255, 255, 255)
			createGroundDrop(position, "item", (itemDef.icon or "") .. " " .. itemDef.name, color, {
				ItemId = dropId,
				Amount = 1,
				OwnerId = userId,
				OwnerUntil = ownerUntil,
			})
		end
	end

	-- 협의: 처치마다 +1. 다만 협의가 음수(사도·마두)면 제 레벨에 맞는 몬스터에서만, 30% 확률로 오른다
	--   (2026-12-30: 고레벨이 초보 사냥터 몬스터를 몰아 잡으면 PK 벌점 -30이 몇 분 만에 지워졌다)
	if data.lawful >= 0 or (def.exp >= expToNext(data.level) * 0.002 and math.random() < 0.3) then
		addLawful(player, LAWFUL_PER_KILL, true)
	end
	addRecord(player, data, "kills", 1)
	if E then
		addRecord(player, data, "elites", 1)
	end
	pushState(player)
	if gained > 0 then
		pushVitals(player)
	end
end)

---------------------------------------------------------------------
-- 강화부적 사용 (주문서 1장 소모, 무기 1개에 적용)
---------------------------------------------------------------------
local lastScroll = {}


-- 강화 결과 빛 (주변 사람에게도 보이게 서버에서 잠깐 뿜는다): 성공 = 금빛 불티, 실패 = 잿빛 연기, 소실 = 붉은 파편
local ENHANCE_FX = {
	success = { ColorSequence.new(Color3.fromRGB(255, 236, 160), Color3.fromRGB(255, 170, 60)), 1, 70, 14 },
	fail = { ColorSequence.new(Color3.fromRGB(170, 166, 160), Color3.fromRGB(90, 88, 86)), 0, 30, 5 },
	destroy = { ColorSequence.new(Color3.fromRGB(255, 90, 70), Color3.fromRGB(120, 20, 20)), 0.6, 60, 12 },
}
local function enhanceFx(player, result)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local fx = ENHANCE_FX[result]
	if not (root and fx) then
		return
	end
	local att = Instance.new("Attachment")
	att.Name = "EnhanceFx"
	att.Position = Vector3.new(0, 0.5, 0)
	att.Parent = root
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = fx[1]
	e.LightEmission = fx[2]
	e.Rate = fx[3]
	e.Speed = NumberRange.new(fx[4] * 0.5, fx[4])
	e.SpreadAngle = Vector2.new(180, 180)
	e.Lifetime = NumberRange.new(0.6, 1.2)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	e.Acceleration = result == "fail" and Vector3.new(0, 4, 0) or Vector3.new(0, -6, 0)
	e.Parent = att
	task.delay(0.35, function()
		e.Enabled = false
	end)
	Debris:AddItem(att, 2)
end

useScrollRemote.OnServerEvent:Connect(function(player, scrollUid, weaponUid)
	if typeof(scrollUid) ~= "number" or typeof(weaponUid) ~= "number" then
		return
	end

	local now = os.clock()
	if lastScroll[player] and now - lastScroll[player] < 0.5 then
		return
	end
	lastScroll[player] = now

	local data = PlayerData.Get(player)
	if not data then
		return
	end

	local scroll = findItem(data, scrollUid)
	local weapon = findItem(data, weaponUid) -- 강화할 아이템 (무기 또는 방어구)
	if not scroll or not ItemData.items[scroll.id] or ItemData.items[scroll.id].type ~= "scroll" or (scroll.count or 0) < 1 then
		return
	end
	local target = ItemData.items[scroll.id].target or "weapon"
	if not weapon or ItemData.enhanceTarget(ItemData.items[weapon.id]) ~= target then
		notify(player, target == "armor" and "방어구(투구·갑옷·망토·보조·벨트·신발)에만 사용할 수 있습니다."
			or target == "accessory" and "장신구(목걸이·반지·팔찌)에만 사용할 수 있습니다."
			or "무기에만 사용할 수 있습니다.")
		return
	end
	weapon.enhance = weapon.enhance or 0

	local cfg = ItemData.enhance
	if weapon.enhance >= cfg.maxLevel then
		notify(player, "이미 최대 강화입니다.")
		return
	end
	-- 강화 수수료 (아이템 값과 현재 수치에 비례, ItemData.enhanceFee)
	local fee = ItemData.enhanceFee(ItemData.items[weapon.id], weapon.enhance)
	if (data.gold or 0) < fee then
		notify(player, string.format("강화 수수료 %d 금전이 모자랍니다.", fee))
		return
	end
	data.gold -= fee

	-- 주문서 1장 소모
	scroll.count -= 1
	if scroll.count <= 0 then
		removeItem(data, scroll.uid)
	end

	local name = ItemData.items[weapon.id].name
	local blessed = ItemData.items[scroll.id].blessed == true
	local from = weapon.enhance
	local result
	-- 결과표에서 하나 (일반: +1 / 축복받은: +1~+3 또는 +1·+2, ItemData.enhanceOutcomes)
	local outcomes = ItemData.enhanceOutcomes(weapon.enhance, blessed)
	local r = math.random()
	local to
	for _, o in ipairs(outcomes) do
		if r < o.p then
			to = o.to
			break
		end
		r -= o.p
	end
	if not to and weapon.enhance < cfg.safeLevel and #outcomes > 0 then
		to = outcomes[#outcomes].to -- 안전 수치 아래는 반드시 성공 (확률 합의 끝자리 오차)
	end
	if to then
		weapon.enhance = to
		result = "success"
		notify(player, string.format("%s +%d 강화 성공!%s", name, to, (to - from > 1) and string.format(" (축복 +%d)", to - from) or ""))
	elseif weapon.enhance >= cfg.safeLevel then
		-- 안전 강화 수치 이상에서 실패하면 아이템 소실
		removeItem(data, weapon.uid)
		refreshVisuals(player)
		result = "destroy"
		notify(player, name .. " 강화 실패... 아이템이 사라졌습니다.")
	else
		result = "fail"
		notify(player, "강화 실패 (아이템 유지)")
	end

	-- 강화 창이 결과 연출을 하도록 알리고, 주변에도 빛을 뿜는다
	enhanceResultRemote:FireClient(player, { result = result, id = weapon.id, uid = weapon.uid, from = from, to = weapon.enhance })
	enhanceFx(player, result)
	-- 고강화 무기: +7부터 주변 모두가 보는 큰 연출, +9부터 서버 전체 알림 (리니지식)
	if result == "success" and target == "weapon" and weapon.enhance >= 7 then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local _, glow = ItemData.weaponGlowTier(weapon.enhance)
		if root then
			CombatFx.mob("enchant", { pos = root.Position - Vector3.new(0, 2.5, 0), level = weapon.enhance, color = glow and glow.color })
		end
		if weapon.enhance >= 9 then
			for _, p in ipairs(Players:GetPlayers()) do
				notify(p, string.format("✦ %s님이 +%d %s 강화에 성공했습니다!", player.DisplayName, weapon.enhance, name))
			end
		end
	end
	-- 최대 HP·받는 피해 감소·외형(무기·방어구·장신구 강화 빛)을 다시 맞춘다 (실패는 바뀐 것이 없다)
	if result ~= "fail" and target ~= "weapon" then
		refreshMaxHealth(player, data, false)
	end
	if result == "success" then
		refreshVisuals(player)
	end
	pushState(player)
end)

Players.PlayerRemoving:Connect(function(player)
	lastScroll[player] = nil
end)

---------------------------------------------------------------------
-- 채팅: 플레이어 사이 채팅은 클라이언트(HUD)가 TextChatService로 보낸다 (필터링·나이 확인은 Roblox가 한다)
---------------------------------------------------------------------

-- 개발용 명령어 (Studio 테스트에서만 동작, 실제 서버에서는 무시된다)
--   /레벨 20   (또는 /lv 20) : 레벨을 20으로. 오른 만큼 능력치 포인트도 받는다
--   /금전 5000 (또는 /골드, /gold, /money) : 금전을 5000으로
--   /강화 9    (또는 /enh 9)     : 장착한 무기를 +9로 (강화 창 시험용)
--   /장비 4    (또는 /gear 4)    : 직업 4단계 무기 +5와 방어구 한 벌 +3(3단계 이하 Lv18, 4단계 Lv26)을 받아 착용
--   /주문서 10 (또는 /scroll 10) : 강화부적·축복받은 강화부적 10장씩
--   /이동 5    (또는 /travel 5)  : 순간이동·귀환 주문서 5장씩과 준마 고삐(없으면)
--   /시간 21   (또는 /time 21)   : 시각을 21시로 고정 (낮·밤 확인용). /시간 99 면 원래대로 흐른다
--   /날씨 10   (또는 /rain 10)   : 비 세기를 10/10으로 고정 (0이면 맑음). /날씨 99 면 원래대로
--   /보스 0    (또는 /boss 0)    : 필드 보스를 지금 부른다 (0: 평소처럼 사냥터에, 1: 내 앞 30스터드에)
--   /의뢰 12   (또는 /quest 12)  : 12번째 의뢰로 건너뛴다 (주 의뢰 뒤는 반복 강호 의뢰)
--   /외형 1    (또는 /skin 1)    : 보따리 탈것 외형 변경권 4종(7일)을 1장씩과 준마 고삐(없으면). 1~4를 주면 그 외형을 바로 적용
--                                  (1 적토마 · 2 옥록 · 3 금호 · 4 청린, 0이면 변경권만)
--   /보따리 3  (또는 /bundle 3)  : 강호 보따리 3개, 가방의 보따리 개봉 대기 초기화
--   /최종 9    (또는 /final 9)   : 최종 장비 한 벌을 +9로 착용 (Lv32 미만이면 Lv32로). 문파 신물 무기·갑옷·투구(전수받은 문파, 없으면 소림)
--                                  + 천마 일습 나머지(망토·보조·허리띠·신발·목걸이·반지 2·팔찌 2). 강화 0~11
--   /문파 3    (또는 /sect 3)    : 착용한 문파 신물 무기·갑옷·투구를 3번째 문파 것으로 바꾼다 (강화 수치 유지)
--                                  1 소림 2 무당 3 화산 4 아미 5 곤륜 6 공동 7 청성 8 점창 9 종남 10 개방 11 당가 12 남궁 13 모용 14 팽가 15 제갈
local IS_STUDIO = game:GetService("RunService"):IsStudio()
local function devCommand(player, text)
	if not IS_STUDIO then
		return false
	end
	local cmd, arg = text:match("^/(%S+)%s+(%d+)$")
	if not cmd then
		return false
	end
	local data = PlayerData.Get(player)
	if not data then
		return true
	end
	local n = tonumber(arg)
	if cmd == "레벨" or cmd == "lv" or cmd == "level" then
		local oldLevel = data.level
		local newLevel = math.clamp(n, 1, 99)
		data.level = newLevel
		data.exp = 0
		if newLevel > oldLevel then
			data.statPoints += (newLevel - oldLevel) * CombatRules.statPointsPerLevel
		end
		refreshMaxHealth(player, data, true)
		notify(player, "[개발] 레벨 " .. oldLevel .. " → " .. newLevel)
		if newLevel > oldLevel then
			learnSkills(player, data, oldLevel)
			pushState(player)
		end
	elseif cmd == "금전" or cmd == "골드" or cmd == "gold" or cmd == "money" then
		data.gold = n
		notify(player, "[개발] 금전 " .. n)
	elseif cmd == "강화" or cmd == "enh" then
		-- 장착한 무기의 강화 수치를 바꾼다 (강화 창의 실패·소실 연출 시험용)
		local wuid = getSlotUid(data, "weapon")
		local weapon = wuid and findItem(data, wuid)
		if not weapon then
			notify(player, "[개발] 장착한 무기가 없습니다.")
			return true
		end
		weapon.enhance = math.clamp(n, 0, ItemData.enhance.maxLevel)
		notify(player, "[개발] 무기 강화 +" .. weapon.enhance)
		refreshVisuals(player)
	elseif cmd == "의뢰" or cmd == "quest" then
		data.quest = { i = math.max(1, n), n = 0 }
		notify(player, "[개발] " .. n .. "번째 의뢰로")
	elseif cmd == "장비" or cmd == "gear" then
		-- 직업 N단계 무기(+5)와 상점 최고 방어구 한 벌(+3)을 받아 바로 착용한다 (고레벨 사냥터 시험용)
		local tier = math.clamp(n, 1, 4)
		local list = ItemData.jobWeapons[data.job]
		if list and list[tier] then
			local w = addItem(data, list[tier], 1)
			w.enhance = 5
			setSlotUid(data, "weapon", w.uid)
		end
		for id, def in pairs(ItemData.items) do
			if def.slot and def.slot ~= "weapon" and def.def and def.level == (tier >= 4 and 26 or 18) and (not def.jobs or def.jobs[data.job]) then
				local it = addItem(data, id, 1)
				it.enhance = 3
				setSlotUid(data, (ItemData.slotGroups[def.slot] or { def.slot })[1], it.uid)
			end
		end
		refreshMaxHealth(player, data, true)
		refreshVisuals(player)
		notify(player, "[개발] " .. tier .. "단계 무기 +5 · 방어구 한 벌 +3 착용")
	elseif cmd == "최종" or cmd == "final" or cmd == "문파" or cmd == "sect" then
		-- 최종 장비: 문파 신물(무기·갑옷·투구) + 천마 일습(3단계 제작) 나머지 칸
		local final = cmd == "최종" or cmd == "final"
		if final and data.level < 32 then
			devCommand(player, "/레벨 32")
		end
		local function wear(id, enh, slot)
			if not ItemData.items[id] then
				return
			end
			local old = getSlotUid(data, slot)
			local oi = old and findItem(data, old)
			if oi then
				removeItem(data, oi.uid) -- 갈아입은 개발용 장비가 가방에 쌓이지 않게
			end
			local it = addItem(data, id, 1)
			it.enhance = enh
			setSlotUid(data, slot, it.uid)
		end
		local sect
		if final then
			local learned = type(data.arts) == "table" and type(data.arts.learned) == "table" and data.arts.learned or {}
			for _, e in ipairs(ItemData.sects) do
				if learned[e[1]] then
					sect = e
					break
				end
			end
			sect = sect or ItemData.sects[1]
		else
			sect = ItemData.sects[n]
			if not sect then
				notify(player, "[개발] 문파 번호는 1~" .. #ItemData.sects)
				return true
			end
		end
		-- 문파 신물: /최종은 n, /문파는 지금 착용한 것의 강화 수치를 그대로
		local function enhOf(slot)
			local u = getSlotUid(data, slot)
			local it = u and findItem(data, u)
			return it and it.enhance or 0
		end
		local enh = math.clamp(final and n or 0, 0, ItemData.enhance.maxLevel)
		wear("sect_" .. sect[1] .. "_" .. data.job, final and enh or enhOf("weapon"), "weapon")
		wear("sect_" .. sect[1] .. "_armor", final and enh or enhOf("armor"), "armor")
		wear("sect_" .. sect[1] .. "_helm", final and enh or enhOf("helmet"), "helmet")
		if final then
			for _, e in ipairs({ { "demon_cloak", "cloak" }, { "demon_belt", "belt" }, { "demon_boots", "boots" }, { "dragon_necklace", "necklace" },
				{ "demon_ring", "ring1" }, { "demon_ring", "ring2" }, { "demon_bracelet", "bracelet1" }, { "demon_bracelet", "bracelet2" } }) do
				wear(e[1], enh, e[2])
			end
			for _, id in ipairs({ "demon_shield", "blood_quiver", "demon_seal", "demon_bells" }) do
				local def = ItemData.items[id]
				if def and (not def.jobs or def.jobs[data.job]) then
					wear(id, enh, def.slot)
					break
				end
			end
		end
		refreshMaxHealth(player, data, true)
		refreshVisuals(player)
		pushState(player)
		notify(player, final and string.format("[개발] 최종 장비 +%d 착용 (%s 신물 · 천마 일습) · /문파 1~%d 로 문파 바꾸기", enh, sect[2], #ItemData.sects)
			or string.format("[개발] %s 신물 무기·갑옷·투구로 바꿨습니다", sect[2]))
	elseif cmd == "주문서" or cmd == "scroll" then
		addItem(data, "scroll_enhance", math.clamp(n, 1, 99))
		addItem(data, "scroll_armor", math.clamp(n, 1, 99))
		addItem(data, "scroll_accessory", math.clamp(n, 1, 99))
		addItem(data, "scroll_enhance_b", math.clamp(n, 1, 99))
		addItem(data, "scroll_armor_b", math.clamp(n, 1, 99))
		addItem(data, "scroll_accessory_b", math.clamp(n, 1, 99))
		notify(player, "[개발] 무기·방어구·장신구 강화부적·축복받은 강화부적 +" .. n)
	elseif cmd == "이동" or cmd == "travel" then
		addItem(data, "scroll_teleport", math.clamp(n, 1, 99))
		addItem(data, "scroll_return", math.clamp(n, 1, 99))
		local hasHorse = false
		for _, it in ipairs(data.inventory) do
			if it.id == "mount_horse" then
				hasHorse = true
			end
		end
		if not hasHorse then
			addItem(data, "mount_horse", 1)
		end
		notify(player, "[개발] 순간이동·귀환 주문서 +" .. n .. (hasHorse and "" or ", 준마 고삐"))
	elseif cmd == "외형" or cmd == "skin" then
		local hasHorse = false
		for _, it in ipairs(data.inventory) do
			if (ItemData.items[it.id] or {}).type == "mount" then
				hasHorse = true
			end
		end
		if not hasHorse then
			addItem(data, "mount_horse", 1)
		end
		for _, e in ipairs(ItemData.mountSkins) do
			addItem(data, "mountskin_" .. e[1] .. "_7", 1)
		end
		local pick = ItemData.mountSkins[n]
		if pick then
			-- 고른 외형을 바로 적용 (Mounts.useMountSkin이 변경권 한 장을 쓴다)
			local A = require(script.Parent:WaitForChild("ServerApi"))
			for _, it in ipairs(data.inventory) do
				if it.id == "mountskin_" .. pick[1] .. "_7" then
					A.useMountSkin(player, data, it)
					break
				end
			end
		end
		notify(player, "[개발] 탈것 외형 변경권 4종(7일)" .. (hasHorse and "" or " · 준마 고삐") .. " — 가방에서 변경권을 누르고 Z로 탄다 · V 키로 외형 고르기")
	elseif cmd == "보따리" or cmd == "bundle" then
		for _ = 1, math.clamp(n, 1, 20) do
			addItem(data, "bundle_gangho", 1)
		end
		for _, it in ipairs(data.inventory) do
			if it.nextOpen then
				it.nextOpen = 0
			end
		end
		notify(player, "[개발] 강호 보따리 +" .. math.clamp(n, 1, 20) .. " · 보따리 개봉 대기 초기화")
	elseif cmd == "시간" or cmd == "time" then
		-- DayNight(클라이언트)가 이 속성이 있으면 그 시각으로 고정한다
		workspace:SetAttribute("ClockOverride", n < 24 and n or nil)
		notify(player, n < 24 and ("[개발] 시각 " .. n .. "시로 고정") or "[개발] 시각 고정 해제")
	elseif cmd == "날씨" or cmd == "rain" then
		-- GameClock.rain()이 이 속성이 있으면 그 세기로 고정한다
		workspace:SetAttribute("RainOverride", n <= 10 and n / 10 or nil)
		notify(player, n <= 10 and ("[개발] 비 세기 " .. n .. "/10") or "[개발] 날씨 고정 해제")
	elseif cmd == "보스" or cmd == "boss" then
		-- MonsterSpawner의 보스 루프가 듣는다
		local summon = ServerStorage:FindFirstChild("SummonBoss")
		if summon then
			summon:Fire(player, n)
			notify(player, "[개발] 필드 보스 소환")
		end
	else
		return false
	end
	pushState(player)
	pushVitals(player)
	return true
end

-- 채팅은 TextChatService로만 오간다 (Roblox 규정: 플레이어 사이 채팅은 TextChatService 필수, 나이 확인·보호자 설정 반영).
-- 이 원격은 Studio 시험용 개발 명령(/레벨 등)만 받는다. 실제 서버에서는 아무것도 하지 않는다.
chatSendRemote.OnServerEvent:Connect(function(player, text)
	if typeof(text) ~= "string" or #text > 200 then
		return
	end
	devCommand(player, text:match("^%s*(.-)%s*$"))
end)


---------------------------------------------------------------------
-- 주기 처리: 버프 만료, MP 자연 회복 (1초마다, 값이 바뀐 사람에게만 알린다)
---------------------------------------------------------------------
task.spawn(function()
	local tick = 0
	while true do
		task.wait(1)
		tick += 1
		local now = os.clock()

		for player, r in pairs(runtime) do
			local data = player.Parent and PlayerData.Get(player)
			if data then
				local changed = false

				for id, b in pairs(r.buffs) do
					if b.expires <= now then
						r.buffs[id] = nil
						changed = true
					end
				end
				if changed then
					applyBuffEffects(player)
				end

				if tick % 3 == 0 then
					local maxMp = maxMpOf(data)
					if r.mp < maxMp then
						r.mp = math.min(maxMp, r.mp + CombatRules.mpRegen(data.stats.wis))
						changed = true
					end
				end

				if changed then
					pushVitals(player)
				end
			end
		end
	end
end)

---------------------------------------------------------------------
-- 경공: 질주(Shift) / 보법(Q) / 이단 점프 — 기력은 서버가 관리하고 Player 속성 "Stamina"로 알려 준다
---------------------------------------------------------------------
local function useStamina(r, amount)
	r.stamina = math.max(0, (r.stamina or STAMINA_MAX) - amount)
	r.staminaUsedAt = os.clock()
end

local function setSprint(player, on)
	local r = rt(player)
	on = on and (r.stamina or STAMINA_MAX) > 5
	if r.sprinting == on then
		return
	end
	r.sprinting = on
	local char = player.Character
	if char then
		char:SetAttribute("Sprinting", on)
	end
	applyBuffEffects(player)
end

movementRemote.OnServerEvent:Connect(function(player, action, value)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or not PlayerData.Get(player) then
		return
	end
	local r = rt(player)
	local now = os.clock()
	if action == "sprint" then
		setSprint(player, value == true)
	elseif action == "dash" then
		if (r.moveLockUntil and now < r.moveLockUntil) or now < (r.dashReadyAt or 0) then
			return
		end
		r.dashReadyAt = now + DASH_COOLDOWN * 0.8 -- 지연을 감안해 조금 너그럽게
		useStamina(r, DASH_COST)
	elseif action == "djump" then
		if now < (r.djumpReadyAt or 0) then
			return
		end
		r.djumpReadyAt = now + 0.25
		useStamina(r, DJUMP_COST)
	end
end)

task.spawn(function()
	local last = os.clock()
	while true do
		task.wait(0.1)
		local now = os.clock()
		local dt = now - last
		last = now
		for _, player in ipairs(Players:GetPlayers()) do
			local r = runtime[player]
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if r and hum and r.stamina then
				local moving = hum.MoveDirection.Magnitude > 0.1 and hum.WalkSpeed > 0
				if r.sprinting and moving then
					useStamina(r, SPRINT_DRAIN * dt)
					if r.stamina <= 0 then
						setSprint(player, false)
					end
				elseif now - (r.staminaUsedAt or 0) > REGEN_DELAY and r.stamina < STAMINA_MAX then
					r.stamina = math.min(STAMINA_MAX, r.stamina + STAMINA_REGEN * dt)
				end
				local shown = math.floor(r.stamina + 0.5)
				if player:GetAttribute("Stamina") ~= shown then
					player:SetAttribute("Stamina", shown)
				end
			end
		end
	end
end)
