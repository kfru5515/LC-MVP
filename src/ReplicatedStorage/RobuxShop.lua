-- ModuleScript | 위치: ReplicatedStorage > RobuxShop
-- 로벅스 상점 목록 (서버: Monetization, 클라이언트: ShopUI가 같이 쓴다).
-- id는 Creator Hub(또는 Open Cloud)에서 만든 게임패스·개발자 상품 번호. 0이면 아직 없는 상품이라 상점에 「준비 중」으로 보이고 살 수 없다.
-- 가격(price)은 화면 표시용 기본값이고, 실제 가격은 Roblox에 등록된 값을 ShopUI가 불러와 덮어쓴다.
--
-- 원칙 (2026-12-28 바꿈): 리니지식. 강화부적은 상점(금전)에서 팔지 않고, 사냥(30분에 한 장쯤)·의뢰와
--       확률 상품 「보따리」(리니지 클래식 큐브식)에서만 나온다. 확률 상품은 구매 전에 상점 창에 확률을 모두 보여 주고,
--       유료 확률 상품이 막힌 지역(PolicyService)의 플레이어에게는 팔지 않는다 (Roblox 규정).

local RobuxShop = {}

-- 게임패스 (한 번 사면 계속). 효과는 서버가 플레이어 속성(attr)으로 켠다.
RobuxShop.passes = {
	{
		key = "exp", id = 2134867381, price = 299, icon = "經", attr = "PassExp",
		name = "수련 비급", desc = "몬스터를 잡을 때 얻는 경험치 +50% (영구)",
	},
	{
		key = "gold", id = 2134783349, price = 199, icon = "錢", attr = "PassGold",
		name = "만금 전낭", desc = "몬스터가 떨어뜨리는 금전 +50% (영구)",
	},
	-- 외형 (전투력과 무관)
	{
		key = "title", id = 2134484074, price = 99, icon = "俠", attr = "PassTitle",
		name = "협객 표식", desc = "이름표에 금빛 「俠」 표식과 〔협객〕 칭호 (외형)",
	},
	{
		key = "glow", id = 2134849520, price = 149, icon = "光", attr = "PassGlow",
		name = "강화 빛 물들이기", desc = "+3 이상 무기의 강화 빛 색을 고른다 (외형)",
	},
}

-- 「강화 빛 물들이기」로 고를 수 있는 색 (key는 저장용)
RobuxShop.glowColors = {
	{ key = "default", name = "기본", color = nil },
	{ key = "jade", name = "비취", color = Color3.fromRGB(90, 230, 150) },
	{ key = "crimson", name = "홍련", color = Color3.fromRGB(255, 70, 110) },
	{ key = "ink", name = "묵광", color = Color3.fromRGB(150, 120, 255) },
	{ key = "snow", name = "설백", color = Color3.fromRGB(235, 250, 255) },
}
function RobuxShop.glowColor(key)
	for _, g in ipairs(RobuxShop.glowColors) do
		if g.key == key then
			return g
		end
	end
	return nil
end

-- 개발자 상품 (살 때마다 지급). 지금 플레이 중인 캐릭터에게 들어간다.
--   retired = true: 판매 중지 (2026-12-30, 금전 상품은 만렙에서 값어치가 거의 없어 내렸다). 상점에 안 보이고 살 수 없다.
--   이미 산 것이 늦게 처리되는 경우를 위해 목록과 지급 처리(ProcessReceipt)는 남겨 둔다
RobuxShop.products = {
	{ key = "gold_s", retired = true, id = 3755265855, price = 49, icon = "金", name = "금전 5,000", desc = "금전 5,000", grant = { gold = 5000 } },
	{ key = "gold_m", retired = true, id = 3755265861, price = 199, icon = "金", name = "금전 30,000", desc = "금전 30,000 (작은 꾸러미보다 약 50% 이득)", grant = { gold = 30000 } },
	{ key = "gold_l", retired = true, id = 3755265866, price = 499, icon = "金", name = "금전 100,000", desc = "금전 100,000 (작은 꾸러미보다 약 2배 이득)", grant = { gold = 100000 } },
	-- 수련 단약: 일정 시간 동안 몬스터 처치 경험치 2배 (게임패스와 곱해진다). 사면 남은 시간에 이어 붙는다.
	{ key = "exp30", id = 3755265879, price = 25, icon = "丹", name = "수련 단약 (30분)", desc = "30분 동안 처치 경험치 2배", grant = { expBoost = 30 * 60 } },
	{ key = "exp120", id = 3755265889, price = 79, icon = "丹", name = "수련 단약 (2시간)", desc = "2시간 동안 처치 경험치 2배", grant = { expBoost = 120 * 60 } },
	{ key = "potions", id = 3755265897, price = 25, icon = "藥", name = "물약 꾸러미", desc = "생기 물약 x30 · 마나 물약 x20", grant = { items = { { "potion_hp", 30 }, { "potion_mp", 20 } } } },
	{ key = "travel", id = 3755265912, price = 49, icon = "移", name = "순간이동 주문서 10장", desc = "순간이동 주문서 x10", grant = { items = { { "scroll_teleport", 10 } } } },
	-- 확률 상품 「보따리」 (리니지 클래식 큐브식): 10번 열 수 있고 한 번 열면 6분 뒤에 다시 연다.
	--   10번째에 행운 주머니를 확정으로 주고, 5% 확률로 한 단계 위 보따리 3개를 더 준다 (강호 → 명문 → 천하).
	--   계정당 주(수요일 0시 한국 시간에 초기화) 10개까지. 확률은 상점 창에 모두 보인다
	{
		key = "bundle", id = 3755036003, price = 199, icon = "袋", name = "강호 보따리", weekly = 10, random = true,
		desc = "10번 열 수 있는 보따리 (6분마다 1번) · 재료·물약·강화부적·탈것 외형 · 10번째에 행운 주머니 + 5% 확률로 명문 보따리 3개 · 계정당 주 10개",
		grant = { bundle = "gangho" },
	},
}

-- 보따리 (확률 상품). draws: 한 번 열 때 하나 / lucky: 10번째에 확정으로 하나 더 / upgrade: 10번째에 상위 보따리.
--   항목: items = { {아이템, 개수} }, gold, expBoost(초), sectMat(전수받은 문파의 신물 재료 개수), rare(★, 서버 알림)
--   chance 합은 1. 상점 창이 이 표를 그대로 보여 준다
RobuxShop.BUNDLE_USES = 10
RobuxShop.BUNDLE_COOLDOWN = 6 * 60
RobuxShop.bundleOrder = { "gangho", "myeongmun", "cheonha" }
RobuxShop.bundles = {
	gangho = {
		item = "bundle_gangho",
		name = "강호 보따리",
		draws = {
			{ chance = 0.07, items = { { "mountskin_redhare_3", 1 } }, label = "탈것 외형: 적토마 (3일)" },
			{ chance = 0.07, items = { { "mountskin_jadedeer_3", 1 } }, label = "탈것 외형: 옥록 (3일)" },
			{ chance = 0.05, items = { { "mountskin_goldtiger_3", 1 } }, label = "탈것 외형: 금호 (3일)" },
			{ chance = 0.03, items = { { "mountskin_azureqilin_3", 1 } }, label = "탈것 외형: 청린 (3일)", rare = true },
			{ chance = 0.20, items = { { "mat_steel", 8 }, { "mat_silk", 8 } }, label = "중급 재료 꾸러미 (정련 강철·비단실 8개씩)" },
			{ chance = 0.10, items = { { "mat_xuan", 6 }, { "mat_jade", 6 } }, label = "상급 재료 꾸러미 (현철·옥석 6개씩)" },
			{ chance = 0.03, items = { { "mat_heaven_silk", 3 }, { "mat_demon_crystal", 3 } }, label = "최상급 재료 꾸러미 (천잠사·마정석 3개씩)" },
			{ chance = 0.15, items = { { "potion_hp2", 10 }, { "potion_mp2", 5 } }, label = "상급 물약 꾸러미 (상급 생기 10·상급 마나 5)" },
			{ chance = 0.10, items = { { "liquor", 2 }, { "longjing_tea", 2 }, { "qinggong_pill", 2 } }, label = "객잔 음식 꾸러미 (화주·용정차·경공환 2개씩)" },
			{ chance = 0.10, items = { { "scroll_teleport", 5 } }, label = "순간이동 주문서 5장" },
			{ chance = 0.10, gold = 5000, label = "금전 5,000" },
		},
		lucky = {
			name = "강호 행운 주머니",
			{ chance = 0.75, items = { { "potion_hp2", 20 }, { "potion_mp2", 10 } }, label = "상급 물약 큰 꾸러미 (상급 생기 20·상급 마나 10)" },
			{ chance = 0.04, items = { { "mountskin_redhare_7", 1 } }, label = "탈것 외형: 적토마 (7일)", rare = true },
			{ chance = 0.03, items = { { "mountskin_jadedeer_7", 1 } }, label = "탈것 외형: 옥록 (7일)", rare = true },
			{ chance = 0.02, items = { { "mountskin_goldtiger_7", 1 } }, label = "탈것 외형: 금호 (7일)", rare = true },
			{ chance = 0.01, items = { { "mountskin_azureqilin_7", 1 } }, label = "탈것 외형: 청린 (7일)", rare = true },
			{ chance = 0.05, items = { { "mat_xuan", 6 }, { "mat_jade", 6 } }, label = "상급 재료 꾸러미 (현철·옥석 6개씩)" },
			{ chance = 0.05, items = { { "scroll_armor", 1 } }, label = "방어구 강화부적 1장", rare = true },
			{ chance = 0.04, items = { { "scroll_accessory", 1 } }, label = "장신구 강화부적 1장", rare = true },
			{ chance = 0.01, items = { { "scroll_enhance", 1 } }, label = "무기 강화부적 1장", rare = true },
		},
		upgrade = { chance = 0.05, to = "myeongmun", count = 3 },
	},
	myeongmun = {
		item = "bundle_myeongmun",
		name = "명문 보따리",
		draws = {
			{ chance = 0.25, items = { { "mat_xuan", 6 }, { "mat_jade", 6 } }, label = "상급 재료 꾸러미 (현철·옥석 6개씩)" },
			{ chance = 0.24, items = { { "mat_heaven_silk", 4 }, { "mat_demon_crystal", 4 } }, label = "최상급 재료 꾸러미 (천잠사·마정석 4개씩)" },
			{ chance = 0.15, items = { { "potion_hp2", 20 }, { "potion_mp2", 10 } }, label = "상급 물약 큰 꾸러미 (상급 생기 20·상급 마나 10)" },
			{ chance = 0.10, items = { { "liquor", 2 }, { "longjing_tea", 2 }, { "qinggong_pill", 2 } }, label = "객잔 음식 꾸러미 (화주·용정차·경공환 2개씩)" },
			{ chance = 0.10, gold = 15000, label = "금전 15,000" },
			{ chance = 0.07, items = { { "mat_dragon_scale", 1 } }, label = "용린 1개", rare = true },
			{ chance = 0.05, items = { { "scroll_armor", 1 } }, label = "방어구 강화부적 1장", rare = true },
			{ chance = 0.03, items = { { "scroll_accessory", 1 } }, label = "장신구 강화부적 1장", rare = true },
			{ chance = 0.01, items = { { "scroll_enhance", 1 } }, label = "무기 강화부적 1장", rare = true },
		},
		lucky = {
			name = "명문 행운 주머니",
			{ chance = 0.72, items = { { "mat_heaven_silk", 6 }, { "mat_demon_crystal", 6 } }, label = "최상급 재료 꾸러미 (천잠사·마정석 6개씩)" },
			{ chance = 0.05, items = { { "mountskin_goldtiger_30", 1 } }, label = "탈것 외형: 금호 (30일)", rare = true },
			{ chance = 0.03, items = { { "mountskin_azureqilin_30", 1 } }, label = "탈것 외형: 청린 (30일)", rare = true },
			{ chance = 0.10, items = { { "scroll_armor", 1 } }, label = "방어구 강화부적 1장", rare = true },
			{ chance = 0.06, items = { { "scroll_accessory", 1 } }, label = "장신구 강화부적 1장", rare = true },
			{ chance = 0.03, items = { { "scroll_enhance", 1 } }, label = "무기 강화부적 1장", rare = true },
			{ chance = 0.01, items = { { "scroll_armor_b", 1 } }, label = "축복받은 방어구 강화부적 1장", rare = true },
		},
		upgrade = { chance = 0.05, to = "cheonha", count = 3 },
	},
	cheonha = {
		item = "bundle_cheonha",
		name = "천하 보따리",
		draws = {
			{ chance = 0.25, items = { { "mat_dragon_scale", 2 } }, label = "용린 2개" },
			{ chance = 0.25, sectMat = 2, label = "문파 신물 재료 2개 (전수받은 문파)" },
			{ chance = 0.10, items = { { "scroll_armor", 1 } }, label = "방어구 강화부적 1장" },
			{ chance = 0.10, items = { { "mat_cheonma_core", 1 } }, label = "천마 혈정 1개", rare = true },
			{ chance = 0.10, gold = 50000, label = "금전 50,000" },
			{ chance = 0.07, items = { { "scroll_accessory", 1 } }, label = "장신구 강화부적 1장" },
			{ chance = 0.05, items = { { "scroll_armor_b", 1 } }, label = "축복받은 방어구 강화부적 1장", rare = true },
			{ chance = 0.03, items = { { "scroll_enhance", 1 } }, label = "무기 강화부적 1장", rare = true },
			{ chance = 0.03, items = { { "scroll_accessory_b", 1 } }, label = "축복받은 장신구 강화부적 1장", rare = true },
			{ chance = 0.02, items = { { "scroll_enhance_b", 1 } }, label = "축복받은 무기 강화부적 1장", rare = true },
		},
		lucky = {
			name = "천하 행운 주머니",
			{ chance = 0.30, items = { { "scroll_enhance_b", 1 } }, label = "축복받은 무기 강화부적 1장", rare = true },
			{ chance = 0.20, items = { { "scroll_enhance", 1 } }, label = "무기 강화부적 1장", rare = true },
			{ chance = 0.30, items = { { "mat_cheonma_core", 2 } }, label = "천마 혈정 2개", rare = true },
			{ chance = 0.15, sectMat = 5, label = "문파 신물 재료 5개 (전수받은 문파)", rare = true },
			{ chance = 0.05, items = { { "mountskin_azureqilin_30", 1 } }, label = "탈것 외형: 청린 (30일)", rare = true },
		},
	},
}

-- 표에서 하나 뽑기 (서버)
function RobuxShop.roll(list)
	local r = math.random()
	local acc = 0
	for _, e in ipairs(list) do
		acc += e.chance
		if r <= acc then
			return e
		end
	end
	return list[#list]
end

-- 주간 구매 제한의 주 번호: 수요일 0시(한국 시간)에 바뀐다. 1970-01-01은 목요일
function RobuxShop.weekId(t)
	local day = math.floor(((t or os.time()) + 9 * 3600) / 86400)
	return math.floor((day + 1) / 7)
end

function RobuxShop.productById(id)
	for _, p in ipairs(RobuxShop.products) do
		if p.id ~= 0 and p.id == id then
			return p
		end
	end
	return nil
end

function RobuxShop.passById(id)
	for _, p in ipairs(RobuxShop.passes) do
		if p.id ~= 0 and p.id == id then
			return p
		end
	end
	return nil
end

return RobuxShop
