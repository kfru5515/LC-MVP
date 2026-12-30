-- ModuleScript | 위치: ReplicatedStorage > QuestData
-- 의뢰(퀘스트) 목록. 위에서부터 차례로 하나씩 진행하는 주 의뢰 줄기(강호 입문)다.
-- 목표(goal) 종류:
--   { kind = "kill",  monster = "몬스터id", count = 마리수 }
--   { kind = "talk",  npc = "NPC id" }          (WorldConfig.npcs의 id)
--   { kind = "visit", region = "지역id" }      (WorldMap.regions의 id, 마을 근처 70스터드 안으로 가면 완료)
--   { kind = "level", level = 레벨 }
-- 보상(reward): exp, gold, items = { {"아이템id", 개수}, ... }
-- 진행은 번호와 id를 함께 저장하므로 중간에 끼워 넣어도 하던 의뢰가 이어진다 (Quests.server).
-- 지역 추천 레벨(WorldMap level)에 맞게 차례를 잡는다.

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
		-- 직업 2단계 무기(철검급)를 주고 바로 쥐여 준다: 목검으로 화산 늑대(Lv6)에 가면 계속 쓰러진다 (2026-12-30 새 캐릭터 시험)
		reward = { exp = 40, gold = 50, jobWeapon = 2, items = { { "scroll_enhance", 1 } } },
	},
	{
		id = "q_bandit", title = "산적 소탕",
		desc = "길목을 막고 행인을 터는 산적들을 혼내 주자.",
		goal = { kind = "kill", monster = "bandit", count = 6 },
		reward = { exp = 140, gold = 150, items = { { "potion_hp", 3 } } },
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
		reward = { gold = 200, items = { { "potion_mp", 3 }, { "potion_hp", 6 } } },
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
		reward = { exp = 650, gold = 450, items = { { "potion_hp", 6 } } },
	},
	{
		id = "q_zhongnan", title = "종남산 늑대굴",
		desc = "종남산 기슭 늑대굴의 늑대가 늘었다. 늑대 12마리를 더 잡자.",
		goal = { kind = "kill", monster = "wolf", count = 12 },
		reward = { exp = 1100, gold = 600, items = { { "potion_hp", 8 } } },
	},
	{
		id = "q_chief", title = "산적 두목 토벌",
		desc = "종남산 아래에 산적 두목들이 진을 쳤다. 두목 3명을 쓰러뜨리자.",
		goal = { kind = "kill", monster = "bandit_chief", count = 3 },
		reward = { exp = 1100, gold = 800, items = { { "potion_hp", 6 } } },
	},
	{
		id = "q_lv10", title = "이류 무인",
		desc = "레벨 10에 도달해 강호에 이름을 알리자.",
		goal = { kind = "level", level = 10 },
		reward = { gold = 500, items = { { "scroll_enhance", 1 }, { "potion_mp", 5 } } },
	},
	{
		id = "q_hengshan", title = "북악의 눈보라",
		desc = "황하를 건너 북악 항산으로 가자.",
		goal = { kind = "visit", region = "hengshan_n" },
		reward = { exp = 600, gold = 400 },
	},
	{
		id = "q_snowwolf", title = "항산의 곰",
		desc = "항산 북쪽 기슭에서 사람을 덮치는 곰 6마리를 잡아 산길을 열자.",
		goal = { kind = "kill", monster = "bear", count = 6 },
		reward = { exp = 2500, gold = 1000, items = { { "potion_hp", 9 } } },
	},
	{
		id = "q_emei", title = "아미산의 독사",
		desc = "아미산 계곡에 독사가 들끓는다. 독사 8마리를 퇴치하자.",
		goal = { kind = "kill", monster = "snake", count = 8 },
		reward = { exp = 2500, gold = 900, items = { { "potion_hp", 8 } } },
	},
	{
		id = "q_peng", title = "하북의 마적",
		desc = "하북팽가 땅을 휩쓰는 말 탄 마적 5명을 쓰러뜨리자.",
		goal = { kind = "kill", monster = "mounted_bandit", count = 5 },
		reward = { exp = 4400, gold = 1400, items = { { "scroll_armor", 1 } } },
	},
	{
		id = "q_lv15", title = "일류 고수의 길",
		desc = "레벨 15에 도달하자. 이제 오악과 세가의 땅으로 나설 수 있다.",
		goal = { kind = "level", level = 15 },
		reward = { gold = 1500, items = { { "scroll_enhance", 1 }, { "potion_hp", 10 } } },
	},
	{
		id = "q_taishan", title = "동악 태산",
		desc = "오악의 으뜸 태산으로 가자. 산짐승이 사나우니 조심하자.",
		goal = { kind = "visit", region = "taishan" },
		reward = { exp = 2200, gold = 800 },
	},
	{
		id = "q_bear", title = "태산의 곰",
		desc = "태산 사냥터의 곰 8마리를 잡자.",
		goal = { kind = "kill", monster = "bear", count = 8 },
		reward = { exp = 8700, gold = 1800, items = { { "potion_hp2", 5 } } },
	},
	{
		id = "q_tiger", title = "산군(山君)",
		desc = "길손을 해치는 범 6마리를 잡자. 덤벼들기 전에 크게 울부짖는다.",
		goal = { kind = "kill", monster = "tiger", count = 6 },
		reward = { exp = 10900, gold = 2200, items = { { "potion_hp2", 9 } } },
	},
	{
		id = "q_scorpion", title = "공동산 전갈",
		desc = "공동파 아래 바위 틈의 독전갈 8마리를 퇴치하자.",
		goal = { kind = "kill", monster = "scorpion", count = 8 },
		reward = { exp = 10800, gold = 2000, items = { { "potion_hp2", 5 } } },
	},
	{
		id = "q_namgung", title = "남궁세가의 사냥 부탁",
		desc = "남궁세가 땅의 곰이 마을까지 내려온다. 곰 10마리를 잡아 달라는 부탁이다.",
		goal = { kind = "kill", monster = "bear", count = 10 },
		reward = { exp = 16300, gold = 2600, items = { { "potion_hp2", 6 } } },
	},
	{
		id = "q_tang", title = "사천당가의 독 재료",
		desc = "사천당가가 독 재료로 쓸 독거미를 구한다. 당가 뒤 독충 바위밭의 독거미 12마리를 잡자.",
		goal = { kind = "kill", monster = "poison_spider", count = 12 },
		reward = { exp = 19600, gold = 3000, items = { { "potion_hp2", 9 } } },
	},
	{
		id = "q_serpent", title = "독룡동의 만독사왕",
		desc = "혈독의 근원을 찾았다. 사천당가 뒷산 아래 지하동굴 독룡동, 독물 호수 독룡담에 사는 거대 독사 만독사왕을 쓰러뜨리자. 굴 입구는 당가 뒤 산기슭에 있다.",
		goal = { kind = "kill", monster = "boss_serpent", count = 1 },
		reward = { exp = 21000, gold = 3600, items = { { "potion_hp2", 12 } } },
	},
	{
		id = "q_lv20", title = "새외로 나설 때",
		desc = "레벨 20에 도달하자. 그래야 진마관 너머 새외에서 버틸 수 있다.",
		goal = { kind = "level", level = 20 },
		reward = { gold = 3000, items = { { "scroll_enhance", 1 }, { "scroll_accessory", 1 } } },
	},
	{
		id = "q_jiangshi", title = "남악의 강시",
		desc = "새외로 떠나기 전, 형산(남악)에 밤낮없이 돌아다니는 강시 8마리를 잠재우자.",
		goal = { kind = "kill", monster = "jiangshi", count = 8 },
		reward = { exp = 19000, gold = 3000, items = { { "scroll_armor", 1 } } },
	},
	{
		id = "q_pirate", title = "강남 물길의 수적",
		desc = "모용세가가 다스리는 강남 물길에 수적이 들끓는다. 수적 8명을 물리쳐 뱃길을 지키자.",
		goal = { kind = "kill", monster = "river_pirate", count = 8 },
		reward = { exp = 20500, gold = 3200, items = { { "potion_hp2", 8 } } },
	},
	{
		id = "q_waterfort", title = "장강수로채 토벌",
		desc = "장강을 휩쓸던 수적들이 동해 바닷가에 세운 소굴 장강수로채(남궁세가 동쪽 해안)에 쳐들어가 채주 철갑룡을 쓰러뜨리자. 여럿이 함께 가는 게 좋다.",
		goal = { kind = "kill", monster = "boss_pirate", count = 1 },
		reward = { exp = 26000, gold = 4500, items = { { "potion_hp2", 12 } } },
	},
	{
		id = "q_yeti", title = "곤륜 산기슭의 범",
		desc = "곤륜파 제자들이 산기슭에서 붉은 눈의 범들을 보았다고 한다. 호랑이 6마리를 쓰러뜨리자.",
		goal = { kind = "kill", monster = "tiger", count = 6 },
		reward = { exp = 22000, gold = 3400, items = { { "potion_hp2", 6 } } },
	},
	-- 새외
	{
		id = "q_xiyu", title = "진마관 너머",
		desc = "서쪽 진마관을 지나 새외의 서역 사막으로 가자. 중원의 법이 닿지 않는 땅이다.",
		goal = { kind = "visit", region = "xiyu" },
		reward = { exp = 7600, gold = 1200 },
	},
	{
		id = "q_sandbandit", title = "비단길의 마적",
		desc = "대상(隊商)을 터는 서역 마적 6명을 쓰러뜨리자.",
		goal = { kind = "kill", monster = "sand_bandit", count = 6 },
		reward = { exp = 17100, gold = 2000, items = { { "potion_hp2", 9 } } },
	},
	{
		id = "q_bloodwolf", title = "피에 굶주린 늑대",
		desc = "마교가 기른다는 혈랑 6마리를 잡자.",
		goal = { kind = "kill", monster = "blood_wolf", count = 6 },
		reward = { exp = 19900, gold = 2200, items = { { "liquor", 3 } } },
	},
	{
		id = "q_sandstorm", title = "모래바람 속 마적단",
		desc = "진마관 밖 대상로를 노리는 마적단이 다시 모였다. 서역 마적 12명을 쓰러뜨리자.",
		goal = { kind = "kill", monster = "sand_bandit", count = 12 },
		reward = { exp = 27900, gold = 4000, items = { { "potion_hp2", 11 } } },
	},
	{
		id = "q_bloodpack", title = "혈랑 무리의 우두머리",
		desc = "혈랑 무리가 서역 사막 남쪽 협곡 너머 혈랑곡에 굴을 팠다. 혈랑 10마리를 잡아 길을 되찾자.",
		goal = { kind = "kill", monster = "blood_wolf", count = 10 },
		reward = { exp = 33300, gold = 4500, items = { { "potion_hp2", 12 } } },
	},
	{
		id = "q_lv24", title = "마교에 맞설 힘",
		desc = "레벨 24에 도달하자. 천마신교 총단은 그보다 약하면 살아 돌아오기 어렵다.",
		goal = { kind = "level", level = 24 },
		reward = { gold = 5000, items = { { "scroll_enhance", 1 }, { "potion_hp2", 10 } } },
	},
	{
		id = "q_bloodtao", title = "혈운동천의 배신자",
		desc = "곤륜에서 파문당하고 마교에 몸을 판 혈운도인이 곤륜과 공동 남쪽 깊은 협곡 아래 지하 도관 혈운동천에 숨어 있다. 강시와 원귀를 뚫고 혈운전까지 내려가 그를 쓰러뜨리자.",
		goal = { kind = "kill", monster = "boss_bloodtao", count = 1 },
		reward = { exp = 30000, gold = 5200, items = { { "potion_hp2", 15 } } },
	},
	{
		id = "q_wanderer", title = "털린 대상 행렬",
		desc = "천마신교 가는 길에 마교에게 털린 대상 행렬이 있다고 한다. 살아남은 약장수를 찾아 사정을 들어 보자.",
		goal = { kind = "talk", npc = "wanderer" },
		reward = { exp = 5600, gold = 1200, items = { { "potion_hp2", 10 } } },
	},
	{
		id = "q_mogyo", title = "천산의 그림자",
		desc = "천산 기슭 천마신교 총단의 동태를 살피자.",
		goal = { kind = "visit", region = "mogyo" },
		reward = { exp = 6800, gold = 1500 },
	},
	{
		id = "q_cultist", title = "마교 교도 토벌",
		desc = "총단 앞을 지키는 마교 교도 8명을 쓰러뜨리자.",
		goal = { kind = "kill", monster = "demon_cultist", count = 8 },
		reward = { exp = 20300, gold = 4500, items = { { "potion_hp2", 12 } } },
	},
	{
		id = "q_demonblade", title = "혈마검수",
		desc = "핏빛 살기를 두른 혈마검수 5명을 쓰러뜨리자. 교도보다 빠르고 날카롭다.",
		goal = { kind = "kill", monster = "demon_blade", count = 5 },
		reward = { exp = 24900, gold = 5500, items = { { "potion_hp2", 18 } } },
	},
	{
		id = "q_heuksa", title = "흑사곡의 분타",
		desc = "서역 사막 남쪽 끝 「黑沙谷」 비석에서 협곡을 지나면 흑사곡이다. 마교 남부 분타 흑사채가 있다는 그곳을 살피자.",
		goal = { kind = "visit", region = "heuksa" },
		reward = { exp = 7200, gold = 1600 },
	},
	{
		id = "q_fortguard", title = "흑사채의 친위대",
		desc = "흑사채를 지키는 혈마 친위대 6명을 쓰러뜨리자. 단단하고 아프게 치니 물약을 넉넉히 챙기자.",
		goal = { kind = "kill", monster = "demon_guard", count = 6 },
		reward = { exp = 27600, gold = 6000, items = { { "potion_hp2", 18 } } },
	},
	{
		id = "q_heuksaboss", title = "흑사채주 사혈마",
		desc = "흑사채 혈제단 뒤를 지키는 분타주 사혈마를 쓰러뜨리자. 뛰어올라 쌍도로 내리찍으니 붉은 원을 피하자. 동료와 함께 가자.",
		goal = { kind = "kill", monster = "boss_heuksa", count = 1 },
		reward = { exp = 32000, gold = 6500, items = { { "potion_hp2", 15 }, { "scroll_armor", 1 } } },
	},
	{
		id = "q_elder", title = "마교 장로",
		desc = "마기를 두른 마교 장로를 쓰러뜨려 중원을 지키자. 총단 남쪽 뇌옥이나 흑사곡 마불사 폐허에 있다. 땅을 내려찍는 마공을 쓰니 붉은 원을 피하자. 혼자서는 버거울 수 있다.",
		goal = { kind = "kill", monster = "demon_elder", count = 1 },
		reward = { exp = 35200, gold = 8000, items = { { "potion_hp2", 24 } } },
	},
	{
		id = "q_lv30", title = "절정 고수",
		desc = "레벨 30에 도달하자.",
		goal = { kind = "level", level = 30 },
		reward = { gold = 6000, items = { { "potion_hp2", 12 } } },
	},
	{
		id = "q_heavenly_demon", title = "천마 토벌",
		desc = "총단 안마당의 천마를 쓰러뜨리자. 붉은 원은 피하고, 검은 원 안으로 들어가고, 금빛 원에 숨어야 산다. 동료와 함께 가자.",
		goal = { kind = "kill", monster = "heavenly_demon", count = 1 },
		reward = { exp = 84000, gold = 15000, items = { { "scroll_enhance", 2 }, { "scroll_armor", 1 }, { "scroll_accessory", 1 } } },
	},
}

-- 반복 강호 의뢰: 주 의뢰를 다 마치면 이 목록을 차례로 끝없이 돈다 (Lv30 이후 할 일: 강화부적 벌이)
QuestData.repeatables = {
	{
		id = "r_cultist", title = "[강호 의뢰] 마교 소탕",
		desc = "천마가 쓰러져도 마교는 끝나지 않는다. 총단 앞의 마교 교도 20명을 쓰러뜨리자. (반복 의뢰)",
		goal = { kind = "kill", monster = "demon_cultist", count = 20 },
		reward = { exp = 30000, gold = 6000, items = { { "scroll_armor", 1 } } },
	},
	{
		id = "r_blade", title = "[강호 의뢰] 혈마검수 사냥",
		desc = "혈마검수 12명을 쓰러뜨려 마교의 칼날을 꺾자. (반복 의뢰)",
		goal = { kind = "kill", monster = "demon_blade", count = 12 },
		reward = { exp = 30000, gold = 6000, items = { { "potion_hp2", 10 } } },
	},
	{
		id = "r_elder", title = "[강호 의뢰] 장로 토벌",
		desc = "다시 일어선 마교 장로 3명을 쓰러뜨리자. 동료와 함께 가면 수월하다. (반복 의뢰)",
		goal = { kind = "kill", monster = "demon_elder", count = 3 },
		reward = { exp = 40000, gold = 8000, items = { { "scroll_enhance", 1 } } },
	},
	{
		id = "r_demon", title = "[강호 의뢰] 천마 재토벌",
		desc = "천마가 다시 깨어났다. 동료를 모아 다시 쓰러뜨리자. 지도에 天魔 표시로 남은 시간이 보인다. (반복 의뢰)",
		goal = { kind = "kill", monster = "heavenly_demon", count = 1 },
		reward = { exp = 60000, gold = 12000, items = { { "scroll_enhance", 1 }, { "scroll_armor", 1 }, { "scroll_accessory", 1 } } },
	},
}

-- i번째 의뢰 (주 의뢰 다음부터는 반복 의뢰를 차례로 돈다)
function QuestData.get(i)
	if type(i) ~= "number" or i < 1 then
		return nil
	end
	local main = QuestData.main
	if i <= #main then
		return main[i]
	end
	local reps = QuestData.repeatables
	return reps[(i - #main - 1) % #reps + 1]
end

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
	if r.jobWeapon then
		table.insert(parts, "새 무기 1자루")
	end
	for _, it in ipairs(r.items or {}) do
		table.insert(parts, (itemNames[it[1]] or it[1]) .. " x" .. it[2])
	end
	return table.concat(parts, ", ")
end

return QuestData
