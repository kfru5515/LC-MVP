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
-- 힘: 근접 추가 데미지
function CombatRules.damageBonus(str)
	return math.max(0, math.floor((str - 8) / 2))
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
