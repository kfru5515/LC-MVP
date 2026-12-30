-- ModuleScript | 위치: ReplicatedStorage > JobData
-- 직업 5종과 직업별 스킬 10개 (Lv.1~8에 8개, Lv.12·20에 광역 무공 하나씩). 단축창은 10칸(F1~F10)이라 스킬 10개가 다 들어간다. 수치는 전부 임시 값이니 여기서 자유롭게 바꾸면 된다.
--
-- 직업 필드
--   baseStats  : 시작 능력치 (힘/민첩/체력/지능/지혜)
--   hpMult / mpMult / dmgMult : 최대 HP, 최대 MP, 공격 데미지 배율
--   damageStat : 공격력을 올리는 능력치. 평타·무기 스킬과 술법(power) 모두 이 능력치 보너스를 받는다
--                (검사·문주 힘 / 궁사 민첩 / 도사 지능 / 악사 지혜)
--   attackRange: 기본 공격 사거리
--
-- 밸런스 기준 (2026-12 패치, 한 대상 2분 전투 시뮬레이션, 검사 = 100):
--   궁사 ≈ 92~105 (먼 사거리 대신 HP 낮음) / 도사 ≈ 87~96 (범위·약화·치유) /
--   악사 ≈ 75~90 (아군 강화·회복) / 문주 ≈ 61~69 (가장 단단함·아군 강화·문파 창설)
--
-- 스킬 필드
--   level    : 사용 가능 레벨          mp : 소모 MP          cooldown : 재사용 시간(초)
--   kind     : "attack"(공격) / "heal"(회복) / "buff"(강화)
--   [attack] range=사거리, mult=무기 데미지 배수(0이면 데미지 없이 상태이상만),
--            power={주사위 수, 면 수, 고정값}=마법 데미지(지능 보너스 포함), hits=타격 횟수,
--            radius=대상 주변 범위, selfAoe=true면 내 주변 범위 공격,
--            rush=true면 대상 앞으로 돌진, stun=기절(초), slow={배율, 초}, weaken={배율, 초}, dot={초당 데미지, 초}
--   [heal]   heal={주사위 수, 면 수, 고정값}, radius=주변 아군 범위(없으면 자신만)
--   [buff]   buff={duration=초, dmg=, hit=, speed=, reduction=}, radius=주변 아군 범위(없으면 자신만)
--   icon / image : 아이콘(무림풍 한자 한 글자) / (선택) 이미지 에셋 ID
--   motion   : (선택) 시전 동작 (Motions.list 이름). 없으면 범위는 회전, 단일은 직업 연속 공격 2타

local JobData = {}

-- 이름·자리가 바뀐 스킬 (저장된 단축창을 옮긴다: PlayerData.fillCharacter)
--   문주는 창을 쓰므로 단결·사기 진작 자리에 창술 회선창·연환창이 들어왔다
JobData.renamedSkills = { ma_unity = "ma_whirl", ma_rally = "ma_chain" }

JobData.order = { "swordsman", "archer", "taoist", "master", "musician" }


JobData.jobs = {
	swordsman = {
		name = "검사",
		role = "근접 딜러",
		desc = "가장 앞에서 싸우는 근접 전투 직업. 체력이 높고 공격이 강하다.",
		baseStats = { str = 14, dex = 10, con = 13, int = 8, wis = 8 },
		damageStat = "str",
		hpMult = 1.2, mpMult = 0.8, dmgMult = 1.2, attackRange = 8, -- 2026-12 밸런스: 사냥 속도가 다른 직업의 2/3 수준이라 1.1 → 1.2
		skills = {
			{ id = "sw_strike", name = "섬광일검", icon = "斬", level = 1, mp = 3, cooldown = 3, kind = "attack", range = 8, mult = 1.9, desc = "閃光一劍. 번개처럼 한 번에 베어 낸다." },
			{ id = "sw_combo", name = "삼재연검", icon = "連", level = 2, mp = 6, cooldown = 6, kind = "attack", range = 8, mult = 0.85, hits = 3, desc = "三才連劍. 하늘·땅·사람의 세 초식으로 3번 연속 벤다." },
			{ id = "sw_guard", name = "검막호신", icon = "守", level = 3, mp = 8, cooldown = 25, kind = "buff", buff = { duration = 20, reduction = 0.3 }, desc = "劍幕護身. 20초 동안 받는 피해가 30% 줄어든다." },
			{ id = "sw_spin", name = "선풍회검", icon = "旋", level = 4, mp = 10, cooldown = 8, kind = "attack", selfAoe = true, radius = 10, mult = 1.3, desc = "旋風回劍. 몸을 회오리처럼 돌려 주변의 모든 적을 벤다." },
			{ id = "sw_spirit", name = "검심통명", icon = "鬪", level = 5, mp = 10, cooldown = 40, kind = "buff", buff = { duration = 30, dmg = 4, hit = 0.1 }, desc = "劍心通明. 검과 마음이 하나 되어 30초 동안 데미지와 명중률이 오른다." },
			{ id = "sw_charge", name = "비연돌검", icon = "突", level = 6, mp = 12, cooldown = 12, kind = "attack", range = 18, radius = 6, mult = 1.8, rush = true, stun = 1.5, desc = "飛燕突劍. 제비처럼 날아들어 베고, 대상과 그 주변 적을 기절시킨다." },
			{ id = "sw_wall", name = "부동검벽", icon = "鐵", level = 7, mp = 15, cooldown = 45, kind = "buff", buff = { duration = 8, reduction = 0.6 }, desc = "不動劍壁. 몸을 쇠처럼 굳혀 8초 동안 받는 피해가 60% 줄어든다." },
			{ id = "sw_burst", name = "검강폭렬", icon = "氣", level = 8, mp = 20, cooldown = 20, kind = "attack", selfAoe = true, radius = 12, mult = 2.2, desc = "劍罡爆裂. 검강을 터뜨려 주변 적에게 큰 피해를 준다." },
			{ id = "sw_wave", name = "노도검랑", icon = "浪", level = 12, mp = 18, cooldown = 14, kind = "attack", range = 22, radius = 9, mult = 1.6, slow = { 0.6, 3 }, motion = "slash3", desc = "怒濤劍浪. 성난 파도 같은 검기를 날려 대상 주변의 적을 휩쓴다." },
			{ id = "sw_rain", name = "만검귀종", icon = "萬", level = 20, mp = 32, cooldown = 28, kind = "attack", selfAoe = true, radius = 16, mult = 1.5, hits = 2, stun = 1, desc = "萬劍歸宗. 하늘에서 수많은 검이 쏟아져 넓은 범위의 적을 두 번 꿰뚫는다." },
		},
	},

	archer = {
		name = "궁사",
		role = "원거리 딜러",
		desc = "멀리서 빠르게 쏘는 날렵한 원거리 직업. 민첩이 명중과 공격력을 함께 올린다.",
		baseStats = { str = 10, dex = 15, con = 10, int = 9, wis = 9 },
		damageStat = "dex",
		hpMult = 1.0, mpMult = 0.9, dmgMult = 1.05, attackRange = 28, -- 2026-12-28 밸런스: Lv15 사냥 시험에서 검사의 0.73~0.74배 → 0.95 → 1.05
		skills = {
			{ id = "ar_aim", name = "관일신전", icon = "準", level = 1, mp = 3, cooldown = 3, kind = "attack", range = 30, mult = 1.6, desc = "貫日神箭. 해를 꿰뚫을 듯 정확하게 쏜다." },
			{ id = "ar_rapid", name = "연주삼전", icon = "速", level = 2, mp = 6, cooldown = 6, kind = "attack", range = 28, mult = 0.65, hits = 3, desc = "連珠三箭. 구슬을 꿰듯 화살 3발을 잇달아 쏜다." },
			{ id = "ar_wind", name = "추풍궁보", icon = "風", level = 3, mp = 8, cooldown = 35, kind = "buff", buff = { duration = 30, speed = 6, hit = 0.08 }, desc = "追風弓步. 바람을 타듯 30초 동안 이동 속도와 명중률이 오른다." },
			{ id = "ar_poison", name = "산독비전", icon = "毒", level = 4, mp = 8, cooldown = 10, kind = "attack", range = 28, radius = 6, mult = 0.8, dot = { 4, 8 }, desc = "散毒飛箭. 독안개를 퍼뜨리는 화살. 대상 주변 적을 8초 동안 중독시킨다." },
			{ id = "ar_multi", name = "낙화산전", icon = "散", level = 5, mp = 12, cooldown = 10, kind = "attack", range = 28, radius = 8, mult = 1.0, desc = "落花散箭. 꽃잎처럼 흩어지는 화살로 대상 주변의 적들을 함께 맞춘다." },
			{ id = "ar_trap", name = "박영쇄전", icon = "縛", level = 6, mp = 8, cooldown = 12, kind = "attack", range = 28, mult = 0.5, stun = 1.0, slow = { 0.3, 6 }, desc = "縛影鎖箭. 그림자를 꿰어 대상을 잠시 묶고 이동을 느리게 한다." },
			{ id = "ar_focus", name = "응안신궁", icon = "集", level = 7, mp = 12, cooldown = 40, kind = "buff", buff = { duration = 20, dmg = 6, hit = 0.15 }, desc = "鷹眼神弓. 매의 눈으로 20초 동안 데미지와 명중률이 크게 오른다." },
			{ id = "ar_storm", name = "만전낙우", icon = "雨", level = 8, mp = 20, cooldown = 20, kind = "attack", range = 28, radius = 12, mult = 2.0, desc = "萬箭落雨. 넓은 범위에 화살비를 퍼붓는다." },
			{ id = "ar_burst", name = "벽력폭전", icon = "爆", level = 12, mp = 16, cooldown = 13, kind = "attack", range = 30, radius = 10, mult = 1.5, slow = { 0.5, 4 }, motion = "bow3", desc = "霹靂爆箭. 화약을 단 화살이 터지며 대상 주변 적을 날려 버리고 느리게 만든다." },
			{ id = "ar_heaven", name = "천라전망", icon = "網", level = 20, mp = 30, cooldown = 28, kind = "attack", range = 30, radius = 15, mult = 1.2, hits = 2, slow = { 0.35, 5 }, motion = "bow3", desc = "天羅箭網. 하늘을 덮는 화살 그물로 넓은 범위를 두 번 꿰뚫고 묶어 둔다." },
		},
	},

	taoist = {
		name = "도사",
		role = "마법사 · 디버퍼",
		desc = "부적과 주술을 쓰는 직업. 마법 피해와 약화, 치유를 다룬다. 체력은 낮다.",
		baseStats = { str = 8, dex = 9, con = 9, int = 14, wis = 13 },
		damageStat = "int",
		hpMult = 0.9, mpMult = 1.4, dmgMult = 1.1, attackRange = 22, -- 2026-12-28 밸런스: Lv15 2분 사냥 시험에서 검사의 절반 → 1.0 → 1.1
		skills = {
			{ id = "ta_fire", name = "열화신부", icon = "炎", level = 1, mp = 4, cooldown = 3, kind = "attack", range = 22, power = { 2, 6, 2 }, desc = "烈火神符. 불꽃 부적으로 술법 피해를 준다." },
			{ id = "ta_heal", name = "회춘영부", icon = "癒", level = 1, mp = 6, cooldown = 5, kind = "heal", heal = { 2, 8, 4 }, desc = "回春靈符. 기혈을 돌려 자신의 체력을 회복한다." },
			{ id = "ta_weak", name = "쇄공봉부", icon = "弱", level = 3, mp = 8, cooldown = 15, kind = "attack", range = 22, mult = 0, weaken = { 0.5, 15 }, desc = "鎖功封符. 내공을 묶어 대상이 주는 피해를 15초 동안 절반으로 줄인다." },
			{ id = "ta_bolt", name = "장심뇌부", icon = "雷", level = 4, mp = 10, cooldown = 8, kind = "attack", range = 22, radius = 6, power = { 3, 6, 3 }, desc = "掌心雷符. 손바닥의 뇌기를 날려 대상 주변에 번개를 떨어뜨린다." },
			{ id = "ta_curse", name = "부골독부", icon = "呪", level = 5, mp = 8, cooldown = 12, kind = "attack", range = 22, radius = 6, power = { 1, 6, 1 }, dot = { 6, 10 }, desc = "腐骨毒符. 뼈를 썩이는 저주로 대상 주변 적에게 10초 동안 지속 피해를 준다." },
			{ id = "ta_ward", name = "팔괘호부", icon = "界", level = 6, mp = 15, cooldown = 40, kind = "buff", radius = 14, buff = { duration = 25, reduction = 0.25 }, desc = "八卦護符. 팔괘 결계를 펼쳐 주변 아군이 받는 피해를 25% 줄인다." },
			{ id = "ta_bind", name = "정신박부", icon = "鎖", level = 7, mp = 10, cooldown = 20, kind = "attack", range = 22, mult = 0, stun = 3, slow = { 0.4, 6 }, desc = "定身縛符. 부적을 붙여 대상을 3초 동안 꼼짝 못하게 묶는다." },
			{ id = "ta_storm", name = "오뢰천부", icon = "霆", level = 8, mp = 25, cooldown = 25, kind = "attack", selfAoe = true, radius = 14, power = { 5, 6, 6 }, desc = "五雷天符. 다섯 우레를 불러 주변 모든 적에게 번개를 내린다." },
			{ id = "ta_firewall", name = "화룡진부", icon = "龍", level = 12, mp = 20, cooldown = 15, kind = "attack", range = 22, radius = 10, power = { 4, 6, 4 }, dot = { 5, 6 }, motion = "fan3", desc = "火龍陣符. 불의 용이 대상 주변을 휘감아 태우고 6초 동안 불길이 남는다." },
			{ id = "ta_meteor", name = "낙성천부", icon = "星", level = 20, mp = 36, cooldown = 30, kind = "attack", range = 24, radius = 15, power = { 7, 6, 8 }, stun = 1, motion = "raise", desc = "落星天符. 하늘의 불별을 떨어뜨려 넓은 범위를 불태우고 잠시 기절시킨다." },
		},
	},

	master = {
		name = "문주",
		role = "지휘관 · 탱커",
		desc = "공격력은 낮지만 가장 단단하고 아군을 강화하는 지휘관. 문파를 만들 수 있는 유일한 직업.",
		baseStats = { str = 11, dex = 10, con = 13, int = 9, wis = 10 },
		damageStat = "str",
		hpMult = 1.3, mpMult = 1.0, dmgMult = 1.15, attackRange = 8, -- 2026-12-28 밸런스: Lv15 사냥 시험에서 검사의 절반(1.05에서도 0.65배) → 0.95 → 1.15 (HP 1.3배로 여전히 가장 단단하고 가장 느리다)
		canCreateClan = true,
		skills = {
			{ id = "ma_command", name = "천하호령", icon = "令", level = 1, mp = 8, cooldown = 30, kind = "buff", radius = 14, buff = { duration = 30, dmg = 3 }, desc = "天下號令. 창을 치켜들고 호령해 주변 아군의 데미지를 올린다." },
			{ id = "ma_bash", name = "봉두타창", icon = "擊", level = 1, mp = 5, cooldown = 8, kind = "attack", range = 9, radius = 5, mult = 1.0, stun = 1.5, desc = "鳳頭打槍. 창대로 내려쳐 대상과 바로 곁의 적을 1.5초 동안 기절시킨다." },
			{ id = "ma_whirl", name = "횡소천창", icon = "旋", level = 3, mp = 8, cooldown = 9, kind = "attack", selfAoe = true, radius = 10, mult = 1.1, slow = { 0.6, 3 }, desc = "橫掃千槍. 창을 크게 휘둘러 천군을 쓸어내듯 주변 적을 베고 느리게 만든다." },
			{ id = "ma_awe", name = "패왕진창", icon = "威", level = 4, mp = 12, cooldown = 20, kind = "attack", selfAoe = true, radius = 12, mult = 0, weaken = { 0.6, 12 }, slow = { 0.3, 8 }, desc = "覇王鎭槍. 창을 땅에 내리꽂은 패왕의 기세로 주변 적을 약화시키고 느리게 만든다." },
			{ id = "ma_chain", name = "매화사창", icon = "突", level = 5, mp = 7, cooldown = 7, kind = "attack", range = 10, mult = 0.75, hits = 4, desc = "梅花四槍. 매화잎이 흩날리듯 창끝을 네 번 빠르게 찔러 넣는다." },
			{ id = "ma_banner", name = "군기호령", icon = "旗", level = 6, mp = 14, cooldown = 45, kind = "buff", radius = 16, buff = { duration = 40, hit = 0.12, speed = 4 }, desc = "軍旗號令. 창에 군령기를 매달아 주변 아군의 명중률과 이동 속도를 올린다." },
			{ id = "ma_resolve", name = "철창부동", icon = "堅", level = 7, mp = 15, cooldown = 50, kind = "buff", buff = { duration = 10, reduction = 0.5 }, desc = "鐵槍不動. 흔들림 없는 마음으로 10초 동안 받는 피해가 절반이 된다." },
			{ id = "ma_charge", name = "돌격군령", icon = "戰", level = 8, mp = 25, cooldown = 60, kind = "buff", radius = 16, buff = { duration = 20, dmg = 8 }, desc = "突擊軍令. 돌격 명령으로 주변 아군의 데미지를 크게 올린다." },
			{ id = "ma_quake", name = "진각파창", icon = "震", level = 12, mp = 18, cooldown = 15, kind = "attack", selfAoe = true, radius = 13, mult = 1.4, stun = 1.2, desc = "震脚破槍. 땅을 짓밟아 주변 적을 쓰러뜨리고 잠시 기절시킨다." },
			{ id = "ma_dragon", name = "창룡출해", icon = "蛟", level = 20, mp = 30, cooldown = 26, kind = "attack", range = 18, radius = 12, mult = 1.4, hits = 2, rush = true, slow = { 0.5, 4 }, motion = "thrust3", desc = "蒼龍出海. 바다를 뚫고 나오는 용처럼 돌진해 대상 주변의 적을 두 번 꿰뚫는다." },
		},
	},

	musician = {
		name = "악사",
		role = "버퍼 · 음파 공격",
		desc = "악기로 아군을 강화하고 음파로 적을 공격한다. 지혜가 음파의 힘과 MP 회복을 올린다.",
		baseStats = { str = 8, dex = 11, con = 9, int = 12, wis = 13 },
		damageStat = "wis",
		hpMult = 1.0, mpMult = 1.4, dmgMult = 1.05, attackRange = 18, -- 2026-12-28 밸런스: 시뮬레이션은 Lv32까지 검사의 1.65배, 사냥 시험은 0.91배 → 0.95 → 1.0. 2026-12-30: PK에서 모든 직업에 지고 물약값이 가장 많아 HP 0.9→1.0, 데미지 1.0→1.05
		skills = {
			{ id = "mu_wave", name = "탄현비음", icon = "音", level = 1, mp = 3, cooldown = 3, kind = "attack", range = 18, power = { 2, 5, 2 }, desc = "彈絃飛音. 줄을 튕겨 날카로운 음공을 쏘아 피해를 준다." },
			{ id = "mu_might", name = "파진군곡", icon = "力", level = 1, mp = 8, cooldown = 40, kind = "buff", radius = 14, buff = { duration = 40, dmg = 3 }, desc = "破陣軍曲. 진을 깨뜨리는 군악으로 주변 아군의 데미지를 올린다." },
			{ id = "mu_heal", name = "청심보곡", icon = "和", level = 2, mp = 8, cooldown = 6, kind = "heal", radius = 14, heal = { 2, 8, 4 }, desc = "淸心補曲. 마음을 맑게 하는 가락으로 주변 아군의 체력을 회복한다." },
			{ id = "mu_discord", name = "섭혼마음", icon = "亂", level = 3, mp = 10, cooldown = 10, kind = "attack", selfAoe = true, radius = 10, power = { 2, 6, 3 }, stun = 1, desc = "攝魂魔音. 넋을 빼앗는 소리로 주변 적에게 피해를 주고 잠시 기절시킨다." },
			{ id = "mu_swift", name = "유수행곡", icon = "疾", level = 4, mp = 8, cooldown = 35, kind = "buff", radius = 14, buff = { duration = 30, speed = 6 }, desc = "流水行曲. 흐르는 물 같은 가락으로 주변 아군의 이동 속도를 올린다." },
			{ id = "mu_sleep", name = "몽접미음", icon = "眠", level = 5, mp = 12, cooldown = 20, kind = "attack", range = 18, radius = 6, mult = 0, stun = 2.5, desc = "夢蝶迷音. 나비 꿈 같은 가락으로 대상과 그 주변 적을 2.5초 동안 잠재운다." },
			{ id = "mu_guard", name = "고산호곡", icon = "護", level = 6, mp = 12, cooldown = 40, kind = "buff", radius = 14, buff = { duration = 30, reduction = 0.3 }, desc = "高山護曲. 산처럼 굳센 가락으로 주변 아군이 받는 피해를 30% 줄인다." },
			{ id = "mu_grand", name = "천뢰신음", icon = "樂", level = 8, mp = 25, cooldown = 25, kind = "attack", selfAoe = true, radius = 16, power = { 5, 6, 5 }, desc = "天籟神音. 하늘의 소리를 울려 주변 적에게 큰 피해를 준다." },
			{ id = "mu_ambush", name = "십면살음", icon = "伏", level = 12, mp = 18, cooldown = 14, kind = "attack", selfAoe = true, radius = 14, power = { 3, 6, 4 }, hits = 2, slow = { 0.5, 4 }, desc = "十面殺音. 사방에서 칼끝 같은 음공이 몰아쳐 주변 적을 두 번 베고 느리게 만든다." },
			{ id = "mu_guangling", name = "광릉절음", icon = "絶", level = 20, mp = 34, cooldown = 28, kind = "attack", range = 24, radius = 15, power = { 6, 6, 7 }, weaken = { 0.7, 8 }, motion = "strum3", desc = "廣陵絶音. 끊어진 절세의 곡조로 넓은 범위의 적을 찢고 8초 동안 약화시킨다." },
		},
	},
}

return JobData
