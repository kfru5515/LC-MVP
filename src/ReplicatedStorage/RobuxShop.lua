-- ModuleScript | 위치: ReplicatedStorage > RobuxShop
-- 로벅스 상점 목록 (서버: Monetization, 클라이언트: ShopUI가 같이 쓴다).
-- id는 Creator Hub(또는 Open Cloud)에서 만든 게임패스·개발자 상품 번호. 0이면 아직 없는 상품이라 상점에 「준비 중」으로 보이고 살 수 없다.
-- 가격(price)은 화면 표시용 기본값이고, 실제 가격은 Roblox에 등록된 값을 ShopUI가 불러와 덮어쓴다.
--
-- 원칙: 확률형(뽑기) 상품은 두지 않는다. 사서 바로 무엇을 받는지 정해져 있다.
--       PK·본거지 점령전이 있으므로 강화 주문서처럼 승패에 바로 닿는 물건은 팔지 않는다 (금전·시간 절약·외형 위주).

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
}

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
