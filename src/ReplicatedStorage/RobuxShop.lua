-- ModuleScript | 위치: ReplicatedStorage > RobuxShop
-- 로벅스 상점 목록 (서버: Monetization, 클라이언트: ShopUI가 같이 쓴다).
-- id는 Creator Hub(또는 Open Cloud)에서 만든 게임패스·개발자 상품 번호. 0이면 아직 없는 상품이라 상점에 「준비 중」으로 보이고 살 수 없다.
-- 가격(price)은 화면 표시용 기본값이고, 실제 가격은 Roblox에 등록된 값을 ShopUI가 불러와 덮어쓴다.
--
-- 원칙: 확률형(뽑기) 상품은 두지 않는다. 사서 바로 무엇을 받는지 정해져 있다.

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
}

-- 개발자 상품 (살 때마다 지급). 지금 플레이 중인 캐릭터에게 들어간다.
RobuxShop.products = {
	{ key = "gold_s", id = 0, price = 49, icon = "金", name = "금전 5,000", desc = "금전 5,000", grant = { gold = 5000 } },
	{ key = "gold_m", id = 0, price = 199, icon = "金", name = "금전 30,000", desc = "금전 30,000 (작은 꾸러미보다 약 50% 이득)", grant = { gold = 30000 } },
	{ key = "gold_l", id = 0, price = 499, icon = "金", name = "금전 100,000", desc = "금전 100,000 (작은 꾸러미보다 약 2배 이득)", grant = { gold = 100000 } },
	{ key = "scroll5", id = 0, price = 99, icon = "符", name = "무기 강화 주문서 5장", desc = "무기 강화 주문서 x5", grant = { items = { { "scroll_enhance", 5 } } } },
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
