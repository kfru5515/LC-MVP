-- ModuleScript | 위치: ReplicatedStorage > RobuxShop
-- 로벅스 상점 목록 (서버: Monetization, 클라이언트: ShopUI가 같이 쓴다).
-- id는 Creator Hub(또는 Open Cloud)에서 만든 게임패스·개발자 상품 번호. 0이면 아직 없는 상품이라 상점에 「준비 중」으로 보이고 살 수 없다.
-- 가격(price)은 화면 표시용 기본값이고, 실제 가격은 Roblox에 등록된 값을 ShopUI가 불러와 덮어쓴다.
--
-- 원칙 (2026-12-27 바꿈): 리니지식. 강화 주문서는 상점(금전)에서 팔지 않고, 사냥(30분에 한 장쯤)·의뢰와
--       확률 상품 「보물 상자」(주문서 각 1%)에서만 나온다. 확률 상품은 구매 전에 상점 창에 확률을 모두 보여 준다 (Roblox 확률형 상품 규정).

local RobuxShop = {}

-- 게임패스 (한 번 사면 계속). 효과는 서버가 플레이어 속성(attr)으로 켠다.
RobuxShop.passes = {
	{
		key = "exp", id = 0, price = 299, icon = "經", attr = "PassExp",
		name = "수련 비급", desc = "몬스터를 잡을 때 얻는 경험치 +50% (영구)",
	},
	{
		key = "gold", id = 0, price = 199, icon = "錢", attr = "PassGold",
		name = "만금 전낭", desc = "몬스터가 떨어뜨리는 금전 +50% (영구)",
	},
	-- 외형 (전투력과 무관)
	{
		key = "title", id = 0, price = 99, icon = "俠", attr = "PassTitle",
		name = "협객 표식", desc = "이름표에 금빛 「俠」 표식과 〔협객〕 칭호 (외형)",
	},
	{
		key = "glow", id = 0, price = 149, icon = "光", attr = "PassGlow",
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
RobuxShop.products = {
	{ key = "gold_s", id = 0, price = 49, icon = "金", name = "금전 5,000", desc = "금전 5,000", grant = { gold = 5000 } },
	{ key = "gold_m", id = 0, price = 199, icon = "金", name = "금전 30,000", desc = "금전 30,000 (작은 꾸러미보다 약 50% 이득)", grant = { gold = 30000 } },
	{ key = "gold_l", id = 0, price = 499, icon = "金", name = "금전 100,000", desc = "금전 100,000 (작은 꾸러미보다 약 2배 이득)", grant = { gold = 100000 } },
	-- 수련 단약: 일정 시간 동안 몬스터 처치 경험치 2배 (게임패스와 곱해진다). 사면 남은 시간에 이어 붙는다.
	{ key = "exp30", id = 0, price = 25, icon = "丹", name = "수련 단약 (30분)", desc = "30분 동안 처치 경험치 2배", grant = { expBoost = 30 * 60 } },
	{ key = "exp120", id = 0, price = 79, icon = "丹", name = "수련 단약 (2시간)", desc = "2시간 동안 처치 경험치 2배", grant = { expBoost = 120 * 60 } },
	{ key = "potions", id = 0, price = 25, icon = "藥", name = "물약 꾸러미", desc = "생기 물약 x30 · 마나 물약 x20", grant = { items = { { "potion_hp", 30 }, { "potion_mp", 20 } } } },
	{ key = "travel", id = 0, price = 49, icon = "移", name = "순간이동 주문서 10장", desc = "순간이동 주문서 x10", grant = { items = { { "scroll_teleport", 10 } } } },
	-- 확률 상품: 열면 아래 표(RobuxShop.boxes.treasure)에서 하나가 나온다. 확률은 상점 창에 그대로 보인다
	{ key = "box", id = 0, price = 39, icon = "寶", name = "보물 상자", desc = "열면 아래 중 하나 (제작 재료 꾸러미 43% · 강화 주문서 각 1%)", grant = { box = "treasure" } },
	{ key = "box10", id = 0, price = 349, icon = "寶", name = "보물 상자 10개", desc = "보물 상자 10번 열기 (1개보다 약 10% 이득)", grant = { box = "treasure", times = 10 } },
}

-- 확률 상품 내용물. chance 합은 1. 상점 창이 이 표를 그대로 보여 준다
RobuxShop.boxes = {
	treasure = {
		name = "보물 상자",
		{ chance = 0.01, items = { { "scroll_enhance", 1 } }, label = "무기 강화 주문서 1장", rare = true },
		{ chance = 0.01, items = { { "scroll_armor", 1 } }, label = "방어구 강화 주문서 1장", rare = true },
		{ chance = 0.01, items = { { "scroll_accessory", 1 } }, label = "장신구 강화 주문서 1장", rare = true },
		{ chance = 0.005, items = { { "mat_cheonma_core", 1 } }, label = "천마 혈정 1개", rare = true },
		{ chance = 0.015, items = { { "mat_dragon_scale", 1 } }, label = "용린 1개", rare = true },
		-- 제작 재료 꾸러미 (CraftData): 사냥으로는 낮은 확률이라 재료는 주로 여기서 모인다
		{ chance = 0.14, items = { { "mat_hide", 12 }, { "mat_ore", 12 } }, label = "하급 재료 꾸러미 (짐승 가죽·철광석 12개씩)" },
		{ chance = 0.13, items = { { "mat_steel", 8 }, { "mat_silk", 8 } }, label = "중급 재료 꾸러미 (정련 강철·비단실 8개씩)" },
		{ chance = 0.1, items = { { "mat_xuan", 6 }, { "mat_jade", 6 } }, label = "상급 재료 꾸러미 (현철·옥석 6개씩)" },
		{ chance = 0.06, items = { { "mat_heaven_silk", 4 }, { "mat_demon_crystal", 4 } }, label = "최상급 재료 꾸러미 (천잠사·마정석 4개씩)" },
		{ chance = 0.06, expBoost = 30 * 60, label = "수련 단약 (30분 경험치 2배)" },
		{ chance = 0.1, gold = 3000, label = "금전 3,000" },
		{ chance = 0.08, items = { { "scroll_teleport", 3 } }, label = "순간이동 주문서 3장" },
		{ chance = 0.16, items = { { "potion_hp2", 8 } }, label = "상급 생기 물약 8개" },
		{ chance = 0.12, items = { { "potion_mp2", 8 } }, label = "상급 마나 물약 8개" },
	},
}
-- 상자 열기 (서버): 결과 한 줄
function RobuxShop.rollBox(key)
	local box = RobuxShop.boxes[key]
	if not box then
		return nil
	end
	local r = math.random()
	local acc = 0
	for _, e in ipairs(box) do
		acc += e.chance
		if r <= acc then
			return e
		end
	end
	return box[#box]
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
