-- ModuleScript | 위치: ReplicatedStorage > CombatRules
-- 능력치 / 주사위 / 파생 수치 공식 모음.
-- 공식 수치를 바꾸고 싶으면 이 파일의 함수와 상수만 고치면 된다.

local Debris = game:GetService("Debris")

local CombatRules = {}

CombatRules.statNames = { "str", "dex", "con", "int", "wis" }
CombatRules.statLabels = {
	str = "힘",
	dex = "민첩",
	con = "체력",
	int = "지능",
	wis = "지혜",
}

CombatRules.baseStat = 10 -- 모든 능력치의 시작값
CombatRules.maxStat = 35 -- 능력치 상한
CombatRules.startStatPoints = 5 -- 시작 시 분배 가능한 포인트
CombatRules.statPointsPerLevel = 1 -- 레벨업당 얻는 포인트

---------------------------------------------------------------------
-- 주사위: roll(2, 6, 3) = 2d6+3
---------------------------------------------------------------------
function CombatRules.roll(count, sides, bonus)
	local total = bonus or 0
	for _ = 1, count do
		total += math.random(1, sides)
	end
	return total
end

function CombatRules.diceText(count, sides, bonus)
	bonus = bonus or 0
	if bonus == 0 then
		return string.format("%dd%d", count, sides)
	end
	return string.format("%dd%d%+d", count, sides, bonus)
end

---------------------------------------------------------------------
-- 능력치 → 파생 수치 (임시 공식)
---------------------------------------------------------------------
-- 능력치 피해 보너스 (리니지 STR 표). 예전 공식 (str-8)/2 대신
function CombatRules.damageBonus(str)
	return CombatRules.strDmg(str)
end

-- 민첩: 명중률 (최대 95%)
function CombatRules.hitChance(dex)
	return math.min(0.95, 0.75 + dex * 0.01)
end

-- 민첩: 치명타 확률 (5% + 민첩 1당 0.4%, 최대 30%). 치명타는 CRIT_MULT배 피해
CombatRules.CRIT_MULT = 1.6
function CombatRules.critChance(dex)
	return math.min(0.3, 0.05 + (dex or 0) * 0.004)
end

-- 정예 몬스터 (필드 몬스터가 ELITE.chance 확률로 정예로 나온다): 체력·공격·크기가 늘고 경험치·금전·드롭이 많다
CombatRules.ELITE = { chance = 0.06, hp = 2.5, dmg = 1.35, size = 1.2, exp = 3, gold = 3, drop = 2.5 }

-- 다음 레벨까지 필요한 경험치: 50 × 레벨² × 배율
--   Lv10까지는 배율 1 (처음 20분은 빠르게 오른다), 그 뒤로 레벨마다 9%씩 늘어난다 (Lv29: 2.71배).
--   천마 토벌까지 보통 플레이어 약 6~7시간 (Lv1~10 약 25분)
function CombatRules.expMult(level)
	return level <= 10 and 1 or 1 + (level - 10) * 0.09
end

function CombatRules.expToNext(level)
	return math.floor(50 * level * level * CombatRules.expMult(level))
end

-- 체력(CON): 최대 HP
function CombatRules.maxHp(level, con)
	return 50 + con * 5 + (level - 1) * 8
end

-- 지능: 최대 MP (마법 시스템은 아직 없음)
function CombatRules.maxMp(level, int, wis)
	return 10 + int * 2 + wis + (level - 1) * 2
end

-- 지혜: MP 회복량 (마법 시스템은 아직 없음)
function CombatRules.mpRegen(wis)
	return 1 + math.floor(wis / 4)
end


---------------------------------------------------------------------
-- 리니지(클래식) 전투 규칙
--   명중: d20 굴림. 공격자 주사위 = d20 + 명중치 - 10, 방어자 = 10 - 대상 AC. 1은 늘 빗나가고 20은 늘 맞는다.
--   플레이어 명중치 = 레벨 + 능력치 명중(STR표, 직업 주 능력치) + 덱스 명중(DEX표) + 무기 명중 + 강화/2 (+버프)
--   몬스터 명중: d20 + 몬스터 레벨 - 1 이 플레이어 방어 주사위(AC 0 이상이면 10 - AC, 음수면 10 + 1~|AC| 무작위)를 넘으면 맞는다
--   피해: 무기 주사위(작은 몸집/큰 몸집 따로) + 강화 + 능력치 피해(STR표, 활은 DEX표) + 장비 피해
--   AC 방어: 맞을 때마다 0 ~ (10 - AC) / 직업 계수 만큼 피해를 뺀다 (검객 2 · 문주·궁사 3 · 도사·악사 5)
--   AC는 10에서 시작해 방어구마다 내려간다 (AC = 10 - 방어구 방어력 합 - 덱스 AC)
--   (l1j-en/classic L1Attack 기준)
---------------------------------------------------------------------
-- 능력치별 명중 보정 (1~59, 표 밖은 끝값)
local STR_HIT = { -2, -2, -2, -2, -2, -2, -2, -2, -1, -1, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 5, 6, 6, 6,
	7, 7, 7, 8, 8, 8, 9, 9, 9, 10, 10, 10, 11, 11, 11, 12, 12, 12, 13, 13, 13, 14, 14, 14, 15, 15, 15, 16, 16, 16, 17, 17, 17 }
local DEX_HIT = { -2, -2, -2, -2, -2, -2, -1, -1, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16,
	17, 18, 19, 19, 19, 20, 20, 20, 21, 21, 21, 22, 22, 22, 23, 23, 23, 24, 24, 24, 25, 25, 25, 26, 26, 26, 27, 27, 27, 28 }
local STR_DMG, DEX_DMG = {}, {}
do
	local dmg = -6
	for str = 0, 127 do
		if str <= 22 then
			if str % 2 == 1 then dmg += 1 end
		elseif str <= 28 then
			if str % 3 == 2 then dmg += 1 end
		elseif str <= 32 then
			if str % 2 == 1 then dmg += 1 end
		elseif str <= 34 then
			dmg += 1
		elseif (str + 1) % 4 == 0 then
			dmg += 1
		end
		STR_DMG[str] = dmg
	end
	local d = { [15] = 1, [16] = 2, [17] = 3, [18] = 4, [19] = 4, [20] = 4, [21] = 5, [22] = 5, [23] = 5 }
	local v = 5
	for dex = 0, 127 do
		if dex <= 14 then
			DEX_DMG[dex] = 0
		elseif dex <= 23 then
			DEX_DMG[dex] = d[dex]
		else
			if (dex <= 35 and dex % 3 == 0) or (dex > 35 and dex % 4 == 0) then v += 1 end
			DEX_DMG[dex] = v
		end
	end
end
local function clampIdx(t, i)
	i = math.floor(i or 1)
	return t[math.clamp(i, 1, #t)]
end
function CombatRules.statHit(v)
	return clampIdx(STR_HIT, v)
end
function CombatRules.dexHit(v)
	return clampIdx(DEX_HIT, v)
end
function CombatRules.strDmg(v)
	return STR_DMG[math.clamp(math.floor(v or 0), 0, 127)]
end
function CombatRules.dexDmg(v)
	return DEX_DMG[math.clamp(math.floor(v or 0), 0, 127)]
end

-- 덱스 AC 보너스 (16·19·23·26에서 1씩)
function CombatRules.dexAc(dex)
	dex = dex or 0
	return (dex >= 16 and 1 or 0) + (dex >= 19 and 1 or 0) + (dex >= 23 and 1 or 0) + (dex >= 26 and 1 or 0)
end

-- 직업별 AC 방어 계수 (클수록 AC가 피해를 덜 막는다)
CombatRules.AC_DIV = { swordsman = 2, master = 3, archer = 3, taoist = 5, musician = 5 }

-- 플레이어 → 몬스터 명중 판정
function CombatRules.pcHitsMonster(hitRate, monsterAc)
	local d = math.random(1, 20)
	if d == 1 then
		return false
	elseif d == 20 then
		return true
	end
	return d + hitRate - 10 > 10 - (monsterAc or 10)
end
-- 명중 확률 (화면 표시·계산기용)
function CombatRules.pcHitChance(hitRate, monsterAc)
	local need = 20 - hitRate - (monsterAc or 10) -- d20 > need 이면 맞는다
	local n = 0
	for d = 2, 19 do
		if d > need then n += 1 end
	end
	return (n + 1) / 20
end

-- 플레이어 → 플레이어 (상대 AC가 음수면 방어 주사위가 1.5배)
function CombatRules.pcHitsPc(hitRate, targetAc)
	local d = math.random(1, 20)
	if d == 1 then
		return false
	elseif d == 20 then
		return true
	end
	local def = targetAc >= 0 and (10 - targetAc) or (10 + math.random(1, math.max(1, math.floor(-targetAc * 1.5))))
	return d + hitRate - 10 > def
end

-- 몬스터 → 플레이어 명중 판정
function CombatRules.monsterHitsPc(level, targetAc)
	local d = math.random(1, 20)
	if d == 1 then
		return false
	elseif d == 20 then
		return true
	end
	targetAc = targetAc or 10
	local def = targetAc >= 0 and (10 - targetAc) or (10 + math.random(1, -targetAc))
	return d + (level or 1) - 1 > def
end
function CombatRules.monsterHitChance(level, targetAc)
	local hits, total = 0, 0
	local function one(def)
		for d = 1, 20 do
			total += 1
			if d == 20 or (d > 1 and d + level - 1 > def) then hits += 1 end
		end
	end
	if targetAc >= 0 then
		one(10 - targetAc)
	else
		for k = 1, -targetAc do one(10 + k) end
	end
	return hits / total
end

-- AC 방어: 맞을 때마다 0 ~ (10 - AC) / 계수 만큼 뺀다
function CombatRules.acDefense(ac, div)
	local m = math.floor(math.max(0, 10 - (ac or 10)) / (div or 3))
	return math.random(0, m)
end
function CombatRules.acDefenseAvg(ac, div)
	return math.floor(math.max(0, 10 - (ac or 10)) / (div or 3)) / 2
end

-- 몬스터 AC: 그 레벨 플레이어가 대략 80% 맞히도록 (명중치 = 레벨 + 주 능력치 명중 + 강화/2 를 가정)
function CombatRules.monsterAc(level)
	level = math.max(1, level or 1)
	local stat = math.min(35, 14 + level)
	local hit = level + CombatRules.statHit(stat) + math.floor(math.min(6, 3 + level / 8) / 2)
	return math.clamp(16 - hit, -45, 8)
end

-- 바닥에 쓰러진 몬스터가 남긴 피해를 보여 줄 때 등: 플레이어가 받는 피해 줄이기 (AC 방어 + 버프 감소). 명중 판정은 하지 않는다 (광역기)
function CombatRules.mitigate(char, dmg)
	if not char then
		return dmg
	end
	dmg -= CombatRules.acDefense(char:GetAttribute("AC") or 10, char:GetAttribute("ACDiv") or 3)
	dmg *= 1 - (char:GetAttribute("DamageReduction") or 0)
	return math.max(1, math.floor(dmg))
end

---------------------------------------------------------------------
-- 데미지 숫자 표시 (서버에서만 호출)
---------------------------------------------------------------------
-- big: 치명타처럼 크게 보여 준다
function CombatRules.showDamage(adornee, text, color, big)
	if not adornee then
		return
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = "DmgPop" -- 클라이언트 CombatFxClient가 튀어오르는 움직임을 넣는다
	gui.Size = big and UDim2.new(0, 140, 0, 52) or UDim2.new(0, 90, 0, 36)
	gui.StudsOffset = Vector3.new(math.random(-10, 10) / 10, adornee.Size.Y / 2 + 3, 0)
	gui.AlwaysOnTop = true
	gui.Adornee = adornee
	gui.Parent = adornee

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.AutoLocalize = false -- 숫자뿐이라 번역 대상이 아니다 (자동 번역이 숫자마다 따로 모아 한도를 낭비하지 않게)
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.TextStrokeColor3 = Color3.fromRGB(60, 30, 20)
	label.Font = Enum.Font.FredokaOne
	label.TextSize = big and 36 or 24
	if big then
		label.TextStrokeColor3 = Color3.fromRGB(110, 20, 0)
	end
	label.Parent = gui

	Debris:AddItem(gui, 0.9)
end

return CombatRules
