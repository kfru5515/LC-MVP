-- ModuleScript | 위치: ReplicatedStorage > JobData
-- 직업 5종과 직업별 스킬 8개(F1~F8). 수치는 전부 임시 값이니 여기서 자유롭게 바꾸면 된다.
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
			{ id = "sw_strike", name = "강타", icon = "斬", level = 1, mp = 3, cooldown = 3, kind = "attack", range = 8, mult = 1.9, desc = "대상에게 강한 일격을 가한다." },
			{ id = "sw_combo", name = "연속 베기", icon = "連", level = 2, mp = 6, cooldown = 6, kind = "attack", range = 8, mult = 0.85, hits = 3, desc = "대상을 3번 연속으로 벤다." },
			{ id = "sw_guard", name = "방어 태세", icon = "守", level = 3, mp = 8, cooldown = 25, kind = "buff", buff = { duration = 20, reduction = 0.3 }, desc = "20초 동안 받는 피해가 30% 줄어든다." },
			{ id = "sw_spin", name = "회전 베기", icon = "旋", level = 4, mp = 10, cooldown = 8, kind = "attack", selfAoe = true, radius = 10, mult = 1.3, desc = "주변의 모든 적을 벤다." },
			{ id = "sw_spirit", name = "투지", icon = "鬪", level = 5, mp = 10, cooldown = 40, kind = "buff", buff = { duration = 30, dmg = 4, hit = 0.1 }, desc = "30초 동안 데미지와 명중률이 오른다." },
			{ id = "sw_charge", name = "돌진 베기", icon = "突", level = 6, mp = 12, cooldown = 12, kind = "attack", range = 18, mult = 1.8, rush = true, stun = 1.5, desc = "대상 앞으로 돌진해 베고 기절시킨다." },
			{ id = "sw_wall", name = "철벽", icon = "鐵", level = 7, mp = 15, cooldown = 45, kind = "buff", buff = { duration = 8, reduction = 0.6 }, desc = "8초 동안 받는 피해가 60% 줄어든다." },
			{ id = "sw_burst", name = "검기 폭발", icon = "氣", level = 8, mp = 20, cooldown = 20, kind = "attack", selfAoe = true, radius = 12, mult = 2.2, desc = "검기를 터뜨려 주변 적에게 큰 피해를 준다." },
		},
	},

	archer = {
		name = "궁사",
		role = "원거리 딜러",
		desc = "멀리서 빠르게 쏘는 날렵한 원거리 직업. 민첩이 명중과 공격력을 함께 올린다.",
		baseStats = { str = 10, dex = 15, con = 10, int = 9, wis = 9 },
		damageStat = "dex",
		hpMult = 1.0, mpMult = 0.9, dmgMult = 0.95, attackRange = 28,
		skills = {
			{ id = "ar_aim", name = "정조준 사격", icon = "準", level = 1, mp = 3, cooldown = 3, kind = "attack", range = 30, mult = 1.6, desc = "정확하게 조준해 강하게 쏜다." },
			{ id = "ar_rapid", name = "연발 사격", icon = "速", level = 2, mp = 6, cooldown = 6, kind = "attack", range = 28, mult = 0.65, hits = 3, desc = "화살 3발을 연속으로 쏜다." },
			{ id = "ar_wind", name = "질풍", icon = "風", level = 3, mp = 8, cooldown = 35, kind = "buff", buff = { duration = 30, speed = 6, hit = 0.08 }, desc = "30초 동안 이동 속도와 명중률이 오른다." },
			{ id = "ar_poison", name = "독 화살", icon = "毒", level = 4, mp = 8, cooldown = 10, kind = "attack", range = 28, mult = 0.8, dot = { 4, 8 }, desc = "독이 묻은 화살. 8초 동안 중독시킨다." },
			{ id = "ar_multi", name = "다중 사격", icon = "散", level = 5, mp = 12, cooldown = 10, kind = "attack", range = 28, radius = 8, mult = 1.0, desc = "대상 주변의 적들을 함께 맞춘다." },
			{ id = "ar_trap", name = "속박 사격", icon = "縛", level = 6, mp = 8, cooldown = 12, kind = "attack", range = 28, mult = 0.5, stun = 1.0, slow = { 0.3, 6 }, desc = "대상을 잠시 묶고 이동을 느리게 한다." },
			{ id = "ar_focus", name = "집중", icon = "集", level = 7, mp = 12, cooldown = 40, kind = "buff", buff = { duration = 20, dmg = 6, hit = 0.15 }, desc = "20초 동안 데미지와 명중률이 크게 오른다." },
			{ id = "ar_storm", name = "폭풍 화살", icon = "雨", level = 8, mp = 20, cooldown = 20, kind = "attack", range = 28, radius = 12, mult = 2.0, desc = "넓은 범위에 화살비를 퍼붓는다." },
		},
	},

	taoist = {
		name = "도사",
		role = "마법사 · 디버퍼",
		desc = "부적과 주술을 쓰는 직업. 마법 피해와 약화, 치유를 다룬다. 체력은 낮다.",
		baseStats = { str = 8, dex = 9, con = 9, int = 14, wis = 13 },
		damageStat = "int",
		hpMult = 0.9, mpMult = 1.4, dmgMult = 1.0, attackRange = 22,
		skills = {
			{ id = "ta_fire", name = "화염부", icon = "炎", level = 1, mp = 4, cooldown = 3, kind = "attack", range = 22, power = { 2, 6, 2 }, desc = "불꽃 부적으로 마법 피해를 준다." },
			{ id = "ta_heal", name = "치유", icon = "癒", level = 1, mp = 6, cooldown = 5, kind = "heal", heal = { 2, 8, 4 }, desc = "자신의 체력을 회복한다." },
			{ id = "ta_weak", name = "약화 주술", icon = "弱", level = 3, mp = 8, cooldown = 15, kind = "attack", range = 22, mult = 0, weaken = { 0.5, 15 }, desc = "대상이 주는 피해를 15초 동안 절반으로 줄인다." },
			{ id = "ta_bolt", name = "번개부", icon = "雷", level = 4, mp = 10, cooldown = 8, kind = "attack", range = 22, radius = 6, power = { 3, 6, 3 }, desc = "대상 주변에 번개를 떨어뜨린다." },
			{ id = "ta_curse", name = "독 주술", icon = "呪", level = 5, mp = 8, cooldown = 12, kind = "attack", range = 22, power = { 1, 6, 1 }, dot = { 6, 10 }, desc = "10초 동안 지속 피해를 준다." },
			{ id = "ta_ward", name = "결계", icon = "界", level = 6, mp = 15, cooldown = 40, kind = "buff", radius = 14, buff = { duration = 25, reduction = 0.25 }, desc = "주변 아군이 받는 피해를 25% 줄인다." },
			{ id = "ta_bind", name = "속박 주문", icon = "鎖", level = 7, mp = 10, cooldown = 20, kind = "attack", range = 22, mult = 0, stun = 3, slow = { 0.4, 6 }, desc = "대상을 3초 동안 묶는다." },
			{ id = "ta_storm", name = "뇌우", icon = "霆", level = 8, mp = 25, cooldown = 25, kind = "attack", selfAoe = true, radius = 14, power = { 5, 6, 6 }, desc = "주변 모든 적에게 번개를 내린다." },
		},
	},

	master = {
		name = "문주",
		role = "지휘관 · 탱커",
		desc = "공격력은 낮지만 가장 단단하고 아군을 강화하는 지휘관. 문파를 만들 수 있는 유일한 직업.",
		baseStats = { str = 11, dex = 10, con = 13, int = 9, wis = 10 },
		damageStat = "str",
		hpMult = 1.3, mpMult = 1.0, dmgMult = 0.95, attackRange = 8,
		canCreateClan = true,
		skills = {
			{ id = "ma_command", name = "호령", icon = "令", level = 1, mp = 8, cooldown = 30, kind = "buff", radius = 14, buff = { duration = 30, dmg = 3 }, desc = "창을 치켜들고 호령해 주변 아군의 데미지를 올린다." },
			{ id = "ma_bash", name = "창대 후려치기", icon = "擊", level = 1, mp = 5, cooldown = 8, kind = "attack", range = 9, mult = 1.0, stun = 1.5, desc = "창대로 대상을 후려쳐 1.5초 동안 기절시킨다." },
			{ id = "ma_whirl", name = "회선창", icon = "旋", level = 3, mp = 8, cooldown = 9, kind = "attack", selfAoe = true, radius = 10, mult = 1.1, slow = { 0.6, 3 }, desc = "창을 크게 휘둘러 주변 적을 베고 잠시 느리게 만든다." },
			{ id = "ma_awe", name = "위압", icon = "威", level = 4, mp = 12, cooldown = 20, kind = "attack", selfAoe = true, radius = 12, mult = 0, weaken = { 0.6, 12 }, slow = { 0.3, 8 }, desc = "창을 땅에 내리꽂아 주변 적을 약화시키고 느리게 만든다." },
			{ id = "ma_chain", name = "연환창", icon = "突", level = 5, mp = 7, cooldown = 7, kind = "attack", range = 10, mult = 0.75, hits = 4, desc = "창끝을 네 번 빠르게 찔러 넣는다." },
			{ id = "ma_banner", name = "군기", icon = "旗", level = 6, mp = 14, cooldown = 45, kind = "buff", radius = 16, buff = { duration = 40, hit = 0.12, speed = 4 }, desc = "창에 군기를 매달아 주변 아군의 명중률과 이동 속도를 올린다." },
			{ id = "ma_resolve", name = "불굴", icon = "堅", level = 7, mp = 15, cooldown = 50, kind = "buff", buff = { duration = 10, reduction = 0.5 }, desc = "10초 동안 받는 피해가 절반이 된다." },
			{ id = "ma_charge", name = "총공격 명령", icon = "戰", level = 8, mp = 25, cooldown = 60, kind = "buff", radius = 16, buff = { duration = 20, dmg = 8 }, desc = "주변 아군의 데미지를 크게 올린다." },
		},
	},

	musician = {
		name = "악사",
		role = "버퍼 · 음파 공격",
		desc = "악기로 아군을 강화하고 음파로 적을 공격한다. 지혜가 음파의 힘과 MP 회복을 올린다.",
		baseStats = { str = 8, dex = 11, con = 9, int = 12, wis = 13 },
		damageStat = "wis",
		hpMult = 0.9, mpMult = 1.4, dmgMult = 0.95, attackRange = 18,
		skills = {
			{ id = "mu_wave", name = "음파 타격", icon = "音", level = 1, mp = 3, cooldown = 3, kind = "attack", range = 18, power = { 2, 5, 2 }, desc = "음파를 쏘아 피해를 준다." },
			{ id = "mu_might", name = "힘의 선율", icon = "力", level = 1, mp = 8, cooldown = 40, kind = "buff", radius = 14, buff = { duration = 40, dmg = 3 }, desc = "주변 아군의 데미지를 올린다." },
			{ id = "mu_heal", name = "치유의 선율", icon = "和", level = 2, mp = 8, cooldown = 8, kind = "heal", radius = 14, heal = { 2, 6, 2 }, desc = "주변 아군의 체력을 회복한다." },
			{ id = "mu_discord", name = "불협화음", icon = "亂", level = 3, mp = 10, cooldown = 10, kind = "attack", selfAoe = true, radius = 10, power = { 2, 6, 3 }, stun = 1, desc = "주변 적에게 피해를 주고 잠시 기절시킨다." },
			{ id = "mu_swift", name = "질주의 선율", icon = "疾", level = 4, mp = 8, cooldown = 35, kind = "buff", radius = 14, buff = { duration = 30, speed = 6 }, desc = "주변 아군의 이동 속도를 올린다." },
			{ id = "mu_sleep", name = "수면의 곡", icon = "眠", level = 5, mp = 12, cooldown = 20, kind = "attack", range = 18, mult = 0, stun = 3, desc = "대상을 3초 동안 잠재운다." },
			{ id = "mu_guard", name = "수호의 선율", icon = "護", level = 6, mp = 12, cooldown = 40, kind = "buff", radius = 14, buff = { duration = 30, reduction = 0.25 }, desc = "주변 아군이 받는 피해를 25% 줄인다." },
			{ id = "mu_grand", name = "대합주", icon = "樂", level = 8, mp = 25, cooldown = 25, kind = "attack", selfAoe = true, radius = 16, power = { 4, 6, 4 }, desc = "모든 악기를 울려 주변 적에게 큰 피해를 준다." },
		},
	},
}

return JobData
