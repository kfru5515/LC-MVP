-- ModuleScript | 위치: ReplicatedStorage > QuestData
-- 의뢰(퀘스트) 목록. 위에서부터 차례로 하나씩 진행하는 주 의뢰 줄기(강호 입문)다.
-- 목표(goal) 종류:
--   { kind = "kill",  monster = "몬스터id", count = 마리수 }
--   { kind = "talk",  npc = "NPC id" }          (WorldConfig.npcs의 id)
--   { kind = "visit", region = "지역id" }      (WorldMap.regions의 id, 마을 근처 70스터드 안으로 가면 완료)
--   { kind = "level", level = 레벨 }
-- 보상(reward): exp, gold, items = { {"아이템id", 개수}, ... }
-- 새 의뢰는 목록 끝에 추가하면 된다. (중간에 끼워 넣으면 진행 중인 캐릭터의 번호가 밀린다)

local QuestData = {}

QuestData.main = {
	{
		id = "q_guide", title = "강호의 첫걸음",
		desc = "스폰 옆의 안내인 장삼에게 말을 걸어 보자.",
		goal = { kind = "talk", npc = "guide" },
		reward = { exp = 20, gold = 50 },
	},
	{
		id = "q_dogs", title = "성 밖의 들개",
		desc = "낙양성 밖에 들개가 들끓는다. 성문을 나가 들개를 퇴치하자.",
		goal = { kind = "kill", monster = "wild_dog", count = 5 },
		reward = { exp = 60, gold = 80, items = { { "potion_hp", 3 } } },
	},
	{
		id = "q_smith", title = "대장장이의 부탁",
		desc = "동쪽 연무장의 대장장이 마철산이 사람을 찾는다.",
		goal = { kind = "talk", npc = "smith" },
		reward = { exp = 40, gold = 50, items = { { "scroll_enhance", 1 } } },
	},
	{
		id = "q_bandit", title = "산적 소탕",
		desc = "길목을 막고 행인을 터는 산적들을 혼내 주자.",
		goal = { kind = "kill", monster = "bandit", count = 6 },
		reward = { exp = 140, gold = 150, items = { { "scroll_enhance", 1 } } },
	},
	{
		id = "q_boar", title = "날뛰는 멧돼지",
		desc = "멧돼지가 밭을 망친다. 낙양 동쪽 사냥터의 멧돼지를 잡자.",
		goal = { kind = "kill", monster = "boar", count = 5 },
		reward = { exp = 220, gold = 200, items = { { "potion_hp", 5 } } },
	},
	{
		id = "q_lv5", title = "수련의 시간",
		desc = "몸을 더 단련하자. 레벨 5에 도달하면 문파들을 둘러볼 수 있다.",
		goal = { kind = "level", level = 5 },
		reward = { gold = 200, items = { { "scroll_enhance", 2 }, { "potion_mp", 3 } } },
	},
	{
		id = "q_shaolin", title = "소림사 참배",
		desc = "동쪽 숭산 기슭의 소림사를 찾아가 보자.",
		goal = { kind = "visit", region = "shaolin" },
		reward = { exp = 180, gold = 150 },
	},
	{
		id = "q_wudang", title = "무당산의 원숭이",
		desc = "무당파 앞 산길에서 원숭이들이 순례자의 짐을 훔친다.",
		goal = { kind = "kill", monster = "monkey", count = 6 },
		reward = { exp = 420, gold = 300, items = { { "potion_hp", 5 } } },
	},
	{
		id = "q_wolf", title = "화산의 늑대 무리",
		desc = "화산 기슭에 늑대 무리가 나타났다. 늑대 8마리를 퇴치하자.",
		goal = { kind = "kill", monster = "wolf", count = 8 },
		reward = { exp = 650, gold = 450, items = { { "scroll_enhance", 2 } } },
	},
	{
		id = "q_lv10", title = "이류 무인",
		desc = "레벨 10에 도달해 강호에 이름을 알리자.",
		goal = { kind = "level", level = 10 },
		reward = { gold = 500, items = { { "scroll_enhance", 3 }, { "potion_mp", 5 } } },
	},
	{
		id = "q_chief", title = "산적 두목 토벌",
		desc = "종남산 아래에 산적 두목들이 진을 쳤다. 두목 3명을 쓰러뜨리자.",
		goal = { kind = "kill", monster = "bandit_chief", count = 3 },
		reward = { exp = 1100, gold = 800, items = { { "scroll_enhance", 2 } } },
	},
	{
		id = "q_hengshan", title = "북악의 눈보라",
		desc = "황하를 건너 북악 항산으로 가자.",
		goal = { kind = "visit", region = "hengshan_n" },
		reward = { exp = 600, gold = 400 },
	},
	{
		id = "q_snowwolf", title = "설랑 사냥",
		desc = "항산의 설랑 6마리를 잡아 눈길을 열자.",
		goal = { kind = "kill", monster = "snow_wolf", count = 6 },
		reward = { exp = 1800, gold = 1000, items = { { "scroll_enhance", 3 } } },
	},
	{
		id = "q_lv15", title = "일류 고수의 길",
		desc = "레벨 15에 도달하자. 이제 강호 어디든 갈 수 있다.",
		goal = { kind = "level", level = 15 },
		reward = { gold = 1500, items = { { "scroll_enhance", 5 } } },
	},
	-- 새외
	{
		id = "q_xiyu", title = "옥문관 너머",
		desc = "서쪽 옥문관을 지나 새외의 서역 사막으로 가자. 중원의 법이 닿지 않는 땅이다.",
		goal = { kind = "visit", region = "xiyu" },
		reward = { exp = 2000, gold = 1200 },
	},
	{
		id = "q_sandbandit", title = "비단길의 마적",
		desc = "대상(隊商)을 터는 서역 마적 6명을 쓰러뜨리자.",
		goal = { kind = "kill", monster = "sand_bandit", count = 6 },
		reward = { exp = 4000, gold = 2000, items = { { "scroll_enhance", 3 } } },
	},
	{
		id = "q_bloodwolf", title = "피에 굶주린 늑대",
		desc = "마교가 기른다는 혈랑 6마리를 잡자.",
		goal = { kind = "kill", monster = "blood_wolf", count = 6 },
		reward = { exp = 4500, gold = 2200, items = { { "liquor", 3 } } },
	},
	{
		id = "q_wanderer", title = "털린 대상 행렬",
		desc = "천마신교 가는 길에 마교에게 털린 대상 행렬이 있다고 한다. 살아남은 약장수를 찾아 사정을 들어 보자.",
		goal = { kind = "talk", npc = "wanderer" },
		reward = { exp = 2500, gold = 1200, items = { { "potion_hp2", 10 } } },
	},
	{
		id = "q_mogyo", title = "천산의 그림자",
		desc = "천산 기슭 천마신교 총단의 동태를 살피자.",
		goal = { kind = "visit", region = "mogyo" },
		reward = { exp = 3000, gold = 1500 },
	},
	{
		id = "q_cultist", title = "마교 교도 토벌",
		desc = "총단 앞을 지키는 마교 교도 8명을 쓰러뜨리자.",
		goal = { kind = "kill", monster = "demon_cultist", count = 8 },
		reward = { exp = 9000, gold = 4500, items = { { "scroll_enhance", 4 } } },
	},
	{
		id = "q_demonblade", title = "혈마검수",
		desc = "핏빛 살기를 두른 혈마검수 5명을 쓰러뜨리자. 교도보다 빠르고 날카롭다.",
		goal = { kind = "kill", monster = "demon_blade", count = 5 },
		reward = { exp = 11000, gold = 5500, items = { { "scroll_enhance", 4 }, { "scroll_armor", 2 } } },
	},
	{
		id = "q_elder", title = "마교 장로",
		desc = "마기를 두른 마교 장로를 쓰러뜨려 중원을 지키자. 땅을 내려찍는 마공을 쓰니 붉은 원을 피하자. 혼자서는 버거울 수 있다.",
		goal = { kind = "kill", monster = "demon_elder", count = 1 },
		reward = { exp = 15000, gold = 8000, items = { { "scroll_enhance", 6 }, { "scroll_accessory", 2 } } },
	},
	{
		id = "q_lv30", title = "절정 고수",
		desc = "레벨 30에 도달하자.",
		goal = { kind = "level", level = 30 },
		reward = { gold = 6000, items = { { "scroll_enhance", 8 } } },
	},
	{
		id = "q_heavenly_demon", title = "천마 토벌",
		desc = "총단 안마당의 천마를 쓰러뜨리자. 붉은 원은 피하고, 검은 원 안으로 들어가고, 금빛 원에 숨어야 산다. 동료와 함께 가자.",
		goal = { kind = "kill", monster = "heavenly_demon", count = 1 },
		reward = { exp = 30000, gold = 15000, items = { { "scroll_enhance", 10 }, { "scroll_armor", 5 }, { "scroll_accessory", 5 } } },
	},
}

function QuestData.goalCount(q)
	return q.goal.kind == "kill" and q.goal.count or 1
end

-- 진행 표시 문장 (클라이언트 추적창용)
function QuestData.goalText(q, n, names)
	local g = q.goal
	if g.kind == "kill" then
		return string.format("%s 처치 %d / %d", names.monster[g.monster] or g.monster, math.min(n, g.count), g.count)
	elseif g.kind == "talk" then
		return string.format("%s에게 말 걸기", names.npc[g.npc] or g.npc)
	elseif g.kind == "visit" then
		return string.format("%s 방문", names.region[g.region] or g.region)
	elseif g.kind == "level" then
		return string.format("레벨 %d 달성", g.level)
	end
	return ""
end

function QuestData.rewardText(q, itemNames)
	local r = q.reward or {}
	local parts = {}
	if r.exp then
		table.insert(parts, "경험치 " .. r.exp)
	end
	if r.gold then
		table.insert(parts, "금전 " .. r.gold)
	end
	for _, it in ipairs(r.items or {}) do
		table.insert(parts, (itemNames[it[1]] or it[1]) .. " x" .. it[2])
	end
	return table.concat(parts, ", ")
end

return QuestData
