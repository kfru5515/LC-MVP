-- ModuleScript | 위치: ReplicatedStorage > SectArts
-- 문파 비전(秘傳): 문파·세가마다 하나씩 있는 고유 무공. 장문인(가주)에게 시련을 받아 마치면 전수받고,
-- 배운 비전 가운데 slots(level)개까지 장착해 늘 효과를 받는다. (서버: ServerScriptService.SectArts, 효과 반영: GameServer)
--   시련: 그 문파 근처 사냥터의 몬스터(trial.monsters 중 아무거나)를 trial.count마리 처치 → 장문인에게 돌아와 전수
--   data.arts = { learned = { [문파 id] = true }, equipped = { 문파 id, ... }, trial = { sect = 문파 id, n = 처치 수 } }
-- 효과 키:
--   hpPct 최대 체력 % · reduction 받는 피해 감소 · crit 치명타 확률 · dmg 피해 + · hit 명중 + · speed 이동 +
--   expPct 경험치 % · goldPct 금전 % · leech 준 피해의 %만큼 체력 회복 · poison 타격 때 독 확률(추가 피해 40%)

local SectArts = {}

SectArts.list = {
	{ sect = "beggars", name = "타구봉법", han = "打狗棒法", level = 1, desc = "금전 +12%", fx = { goldPct = 0.12 },
		lore = "개방의 정보망이 돈 될 냄새를 먼저 맡는다.", trial = { monsters = { "wild_dog", "bandit" }, count = 12 } },
	{ sect = "shaolin", name = "역근경", han = "易筋經", level = 3, desc = "최대 체력 +10%", fx = { hpPct = 0.10 },
		lore = "근육과 힘줄을 바꾸는 소림의 내공 심법.", trial = { monsters = { "boar", "bandit" }, count = 15 } },
	{ sect = "wudang", name = "태극심법", han = "太極心法", level = 5, desc = "받는 피해 -6%", fx = { reduction = 0.06 },
		lore = "부드러움으로 단단함을 받아넘긴다.", trial = { monsters = { "boar", "monkey" }, count = 15 } },
	{ sect = "huashan", name = "매화검결", han = "梅花劍訣", level = 5, desc = "치명타 확률 +6%", fx = { crit = 0.06 },
		lore = "스물네 송이 검화가 급소에 핀다.", trial = { monsters = { "wolf", "bandit" }, count = 15 } },
	{ sect = "zhongnan", name = "선천공", han = "先天功", level = 8, desc = "경험치 +8%", fx = { expPct = 0.08 },
		lore = "왕중양 조사가 남긴 선천 진기. 비석 숲에서 얻은 깨달음이 수련을 빠르게 한다.", trial = { monsters = { "wolf", "bandit_chief" }, count = 15 } },
	{ sect = "zhuge", name = "팔괘진법", han = "八卦陣法", level = 10, desc = "받는 피해 -3% · 경험치 +4%", fx = { reduction = 0.03, expPct = 0.04 },
		lore = "발 디딜 자리를 진법으로 고른다.", trial = { monsters = { "bandit", "bandit_chief" }, count = 18 } },
	{ sect = "emei", name = "금정신공", han = "金頂神功", level = 10, desc = "준 피해의 3% 체력 회복", fx = { leech = 0.03 },
		lore = "자비의 기운이 상처를 다스린다.", trial = { monsters = { "snake", "monkey" }, count = 18 } },
	{ sect = "qingcheng", name = "송풍검법", han = "松風劍法", level = 12, desc = "치명타 +3% · 이동 +1", fx = { crit = 0.03, speed = 1 },
		lore = "대숲을 가르는 바람처럼 가볍고 날카롭게.", trial = { monsters = { "snake", "monkey", "poison_toad" }, count = 18 } },
	{ sect = "peng", name = "오호단문도", han = "五虎斷門刀", level = 12, desc = "피해 +5", fx = { dmg = 5 },
		lore = "다섯 범이 문을 끊는 묵직한 한 칼.", trial = { monsters = { "mounted_bandit", "bandit_chief" }, count = 18 } },
	{ sect = "kongtong", name = "칠상권", han = "七傷拳", level = 14, desc = "피해 +4 · 명중 +3%", fx = { dmg = 4, hit = 0.03 },
		lore = "내 몸을 먼저 다치게 하는 패도의 권.", trial = { monsters = { "scorpion", "mounted_bandit" }, count = 20 } },
	{ sect = "namgung", name = "창궁무애검법", han = "蒼穹無涯劍法", level = 14, desc = "피해 +3 · 명중 +4%", fx = { dmg = 3, hit = 0.04 },
		lore = "하늘처럼 끝이 없는 남궁의 검.", trial = { monsters = { "bear", "bandit_chief" }, count = 20 } },
	{ sect = "tang", name = "만천화우", han = "滿天花雨", level = 16, desc = "타격 때 15% 확률로 독 (추가 피해 40%)", fx = { poison = 0.15 },
		lore = "하늘 가득 꽃비처럼 쏟아지는 독 암기.", trial = { monsters = { "poison_spider", "centipede", "poison_toad" }, count = 20 } },
	{ sect = "diancang", name = "회풍낙엽검", han = "回風落葉劍", level = 20, desc = "명중 +6% · 치명타 +3%", fx = { hit = 0.06, crit = 0.03 },
		lore = "점창의 쾌검은 한 번이면 족하다.", trial = { monsters = { "tiger", "centipede" }, count = 22 } },
	{ sect = "murong", name = "두전성이", han = "斗轉星移", level = 20, desc = "피해 +2 · 받는 피해 -3% · 명중 +2%", fx = { dmg = 2, reduction = 0.03, hit = 0.02 },
		lore = "상대의 수로 상대를 꺾는 모용의 묘리.", trial = { monsters = { "river_pirate" }, count = 22 } },
	{ sect = "kunlun", name = "운룡대팔식", han = "雲龍大八式", level = 22, desc = "이동 +2 · 받는 피해 -4%", fx = { speed = 2, reduction = 0.04 },
		lore = "구름을 밟고 오르는 곤륜의 신법.", trial = { monsters = { "tiger", "bear" }, count = 24 } },
}

-- 문파 신물 세트 효과 (심법): 같은 문파의 신물 무기·갑옷·투구 셋을 모두 입으면 늘 켜지는 패시브.
--   효과 키는 비전과 같다 (totals가 더한다). 세트를 갖추면 몸에 문파 색 기운이 감돈다 (ArmorLooks)
SectArts.SET_SLOTS = { "weapon", "armor", "helmet" }
SectArts.sets = {
	shaolin = { name = "금강불괴신공", han = "金剛不壞神功", desc = "최대 체력 +12% · 받는 피해 -5%", fx = { hpPct = 0.12, reduction = 0.05 } },
	wudang = { name = "태극신공", han = "太極神功", desc = "받는 피해 -8% · 준 피해의 2% 체력 회복", fx = { reduction = 0.08, leech = 0.02 } },
	huashan = { name = "자하신공", han = "紫霞神功", desc = "치명타 +8% · 피해 +2", fx = { crit = 0.08, dmg = 2 } },
	emei = { name = "아미구양공", han = "峨嵋九陽功", desc = "준 피해의 4% 체력 회복 · 최대 체력 +6%", fx = { leech = 0.04, hpPct = 0.06 } },
	kunlun = { name = "태허현공", han = "太虛玄功", desc = "이동 +2 · 받는 피해 -5% · 명중 +2%", fx = { speed = 2, reduction = 0.05, hit = 0.02 } },
	kongtong = { name = "칠상신공", han = "七傷神功", desc = "피해 +5 · 명중 +4%", fx = { dmg = 5, hit = 0.04 } },
	qingcheng = { name = "송학신공", han = "松鶴神功", desc = "치명타 +5% · 이동 +2", fx = { crit = 0.05, speed = 2 } },
	diancang = { name = "사일신공", han = "射日神功", desc = "명중 +8% · 치명타 +4%", fx = { hit = 0.08, crit = 0.04 } },
	zhongnan = { name = "중양신공", han = "重陽神功", desc = "경험치 +10% · 받는 피해 -4%", fx = { expPct = 0.10, reduction = 0.04 } },
	beggars = { name = "항룡십팔장", han = "降龍十八掌", desc = "피해 +4 · 금전 +10%", fx = { dmg = 4, goldPct = 0.10 } },
	tang = { name = "만독불침", han = "萬毒不侵", desc = "타격 때 독 확률 +15% · 받는 피해 -3%", fx = { poison = 0.15, reduction = 0.03 } },
	namgung = { name = "제왕검형", han = "帝王劍形", desc = "피해 +4 · 명중 +5%", fx = { dmg = 4, hit = 0.05 } },
	murong = { name = "성이신공", han = "星移神功", desc = "피해 +3 · 받는 피해 -5% · 명중 +3%", fx = { dmg = 3, reduction = 0.05, hit = 0.03 } },
	peng = { name = "혼원벽력공", han = "混元霹靂功", desc = "피해 +7", fx = { dmg = 7 } },
	zhuge = { name = "와룡심법", han = "臥龍心法", desc = "받는 피해 -5% · 경험치 +6%", fx = { reduction = 0.05, expPct = 0.06 } },
}

-- 입은 문파 신물 부위 수: { [문파] = 개수 } 와 세 부위를 다 갖춘 문파 (없으면 nil)
function SectArts.setPieces(data)
	local counts = {}
	if not (data and type(data.inventory) == "table") then
		return counts, nil
	end
	local ItemData = require(script.Parent:WaitForChild("ItemData"))
	local worn = {}
	if data.equippedUid then
		worn[data.equippedUid] = "weapon"
	end
	for slot, uid in pairs(type(data.equipment) == "table" and data.equipment or {}) do
		worn[uid] = slot
	end
	local seen = {}
	for _, it in ipairs(data.inventory) do
		local slot = worn[it.uid]
		local def = slot and ItemData.items[it.id]
		if def and def.sect and (slot == "weapon" or slot == "armor" or slot == "helmet") and def.slot == slot then
			seen[def.sect] = seen[def.sect] or {}
			if not seen[def.sect][slot] then
				seen[def.sect][slot] = true
				counts[def.sect] = (counts[def.sect] or 0) + 1
			end
		end
	end
	for sect, n in pairs(counts) do
		if n >= 3 and SectArts.sets[sect] then
			return counts, sect
		end
	end
	return counts, nil
end

function SectArts.setOf(data)
	local _, sect = SectArts.setPieces(data)
	return sect
end

SectArts.bySect = {}
for _, a in ipairs(SectArts.list) do
	SectArts.bySect[a.sect] = a
end

-- 장착할 수 있는 비전 수
function SectArts.slots(level)
	return (level or 1) >= 20 and 3 or 2
end

-- 장착한 비전들의 효과 합 (없으면 0)
local KEYS = { "hpPct", "reduction", "crit", "dmg", "hit", "speed", "expPct", "goldPct", "leech", "poison" }
function SectArts.totals(data)
	local t = {}
	for _, k in ipairs(KEYS) do
		t[k] = 0
	end
	local a = data and data.arts
	if type(a) == "table" and type(a.equipped) == "table" then
		for _, sect in ipairs(a.equipped) do
			local art = SectArts.bySect[sect]
			if art and a.learned and a.learned[sect] then
				for k, v in pairs(art.fx) do
					t[k] += v
				end
			end
		end
	end
	-- 장착한 문파 신물 장비의 fx (ItemData: 문파 신물 무기·갑옷·투구)
	if data and type(data.inventory) == "table" then
		local ItemData = require(script.Parent:WaitForChild("ItemData"))
		local worn = {}
		if data.equippedUid then
			worn[data.equippedUid] = true
		end
		for _, uid in pairs(type(data.equipment) == "table" and data.equipment or {}) do
			worn[uid] = true
		end
		for _, it in ipairs(data.inventory) do
			local def = worn[it.uid] and ItemData.items[it.id]
			if def and def.fx then
				for k, v in pairs(def.fx) do
					if t[k] then
						t[k] += v
					end
				end
			end
		end
		-- 신물 세트 효과 (세 부위를 다 갖추면)
		local set = SectArts.sets[SectArts.setOf(data) or ""]
		if set then
			for k, v in pairs(set.fx) do
				if t[k] then
					t[k] += v
				end
			end
		end
	end
	return t
end

-- 배운 비전 수 (칭호 조건)
function SectArts.learnedCount(data)
	local n = 0
	local a = data and data.arts
	if type(a) == "table" and type(a.learned) == "table" then
		for sect in pairs(a.learned) do
			if SectArts.bySect[sect] then
				n += 1
			end
		end
	end
	return n
end

return SectArts
