-- ModuleScript | 위치: ReplicatedStorage > CraftData
-- 장비 제작 (2026-12-27). 마을 대장간(무기)·갑주점(방어구·장신구) NPC의 「제작」 탭에서 만든다. 항상 성공.
--   Lv18 이상 장비는 상점에서 팔지 않고 제작으로만 얻는다 (ItemData crafted / 상점 목록에서 뺐다).
--   재료는 몬스터가 낮은 확률로 떨어뜨리고(MonsterData), 주로 보물 상자에서 나온다(RobuxShop).
--   한 벌에 재료가 많이 들어간다: 혼자 사냥으로는 한 부위에 몇 시간씩 걸린다 (tools/balance/econ.luau)
--
-- recipe = { id = 만들 아이템, shop = "smith"(대장간) / "armor"(갑주점), gold = 금전, cost = { { 재료 id, 개수 }, ... } }

local CraftData = {}

-- 재료 표시 순서 (제작 창 위쪽 「보유 재료」 줄)
CraftData.materials = {
	"mat_hide", "mat_ore", "mat_steel", "mat_silk", "mat_xuan", "mat_jade",
	"mat_heaven_silk", "mat_demon_crystal", "mat_dragon_scale", "mat_cheonma_core",
}

-- 단계·부위별 재료 틀. 금전은 아이템 가격(ItemData price)만큼
local T = {
	-- 1단계 제작 (Lv18 방어구·장신구, Lv20 무기): 가죽·철광석 + 정련 강철·비단실
	[1] = {
		weapon = { { "mat_steel", 25 }, { "mat_ore", 30 }, { "mat_hide", 12 }, { "mat_silk", 10 } },
		helmet = { { "mat_steel", 10 }, { "mat_ore", 12 }, { "mat_hide", 15 } },
		armor = { { "mat_steel", 20 }, { "mat_ore", 20 }, { "mat_hide", 25 } },
		cloak = { { "mat_silk", 15 }, { "mat_hide", 10 } },
		shield = { { "mat_steel", 12 }, { "mat_ore", 15 }, { "mat_hide", 8 } },
		offhand = { { "mat_silk", 12 }, { "mat_steel", 8 }, { "mat_ore", 8 } },
		belt = { { "mat_silk", 10 }, { "mat_hide", 12 } },
		boots = { { "mat_hide", 15 }, { "mat_silk", 8 } },
		necklace = { { "mat_silk", 12 }, { "mat_steel", 10 }, { "mat_ore", 12 } },
		ring = { { "mat_steel", 15 }, { "mat_ore", 15 } },
		bracelet = { { "mat_silk", 10 }, { "mat_ore", 10 } },
	},
	-- 2단계 제작 (Lv26): 정련 강철·비단실 + 현철·옥석, 갑옷·무기에는 용린
	[2] = {
		weapon = { { "mat_xuan", 30 }, { "mat_jade", 15 }, { "mat_steel", 30 }, { "mat_dragon_scale", 2 } },
		helmet = { { "mat_xuan", 12 }, { "mat_jade", 8 }, { "mat_steel", 15 } },
		armor = { { "mat_xuan", 25 }, { "mat_jade", 10 }, { "mat_steel", 25 }, { "mat_silk", 15 }, { "mat_dragon_scale", 1 } },
		cloak = { { "mat_silk", 20 }, { "mat_jade", 8 }, { "mat_xuan", 5 } },
		shield = { { "mat_xuan", 15 }, { "mat_steel", 20 }, { "mat_jade", 5 } },
		offhand = { { "mat_jade", 12 }, { "mat_xuan", 10 }, { "mat_silk", 10 } },
		belt = { { "mat_silk", 15 }, { "mat_jade", 8 }, { "mat_xuan", 5 } },
		boots = { { "mat_silk", 15 }, { "mat_xuan", 8 }, { "mat_steel", 10 } },
		necklace = { { "mat_jade", 20 }, { "mat_xuan", 8 }, { "mat_silk", 10 } },
		ring = { { "mat_xuan", 15 }, { "mat_jade", 15 } },
		bracelet = { { "mat_jade", 15 }, { "mat_silk", 10 } },
	},
	-- 3단계 제작 (Lv30 천마 일습): 현철·옥석 + 천잠사·마정석 + 용린·천마 혈정
	[3] = {
		weapon = { { "mat_demon_crystal", 30 }, { "mat_heaven_silk", 20 }, { "mat_xuan", 40 }, { "mat_dragon_scale", 3 }, { "mat_cheonma_core", 1 } },
		helmet = { { "mat_demon_crystal", 12 }, { "mat_xuan", 15 }, { "mat_heaven_silk", 8 }, { "mat_dragon_scale", 1 } },
		armor = { { "mat_demon_crystal", 25 }, { "mat_xuan", 30 }, { "mat_heaven_silk", 20 }, { "mat_dragon_scale", 2 }, { "mat_cheonma_core", 1 } },
		cloak = { { "mat_heaven_silk", 25 }, { "mat_demon_crystal", 8 }, { "mat_dragon_scale", 1 } },
		shield = { { "mat_demon_crystal", 15 }, { "mat_xuan", 20 }, { "mat_dragon_scale", 1 } },
		offhand = { { "mat_demon_crystal", 15 }, { "mat_heaven_silk", 10 }, { "mat_jade", 10 }, { "mat_dragon_scale", 1 } },
		belt = { { "mat_heaven_silk", 15 }, { "mat_demon_crystal", 8 }, { "mat_xuan", 10 } },
		boots = { { "mat_heaven_silk", 15 }, { "mat_demon_crystal", 8 }, { "mat_xuan", 10 } },
		necklace = { { "mat_demon_crystal", 20 }, { "mat_jade", 20 }, { "mat_dragon_scale", 1 } },
		ring = { { "mat_demon_crystal", 20 }, { "mat_jade", 15 }, { "mat_dragon_scale", 1 } },
		bracelet = { { "mat_demon_crystal", 12 }, { "mat_heaven_silk", 10 } },
	},
}

-- 제작 목록 (창에 이 순서로 보인다): { 단계, 틀, 아이템 id }
local LIST = {
	-- 1단계
	{ 1, "weapon", "jade_sword" }, { 1, "weapon", "phoenix_bow" }, { 1, "weapon", "jade_fan" },
	{ 1, "weapon", "dragon_guandao" }, { 1, "weapon", "thunder_zither" },
	{ 1, "helmet", "bright_helm" }, { 1, "armor", "bright_armor" }, { 1, "cloak", "crane_cloak" },
	{ 1, "shield", "turtle_shield" }, { 1, "offhand", "phoenix_quiver" }, { 1, "offhand", "taiji_seal" }, { 1, "offhand", "gold_bells" },
	{ 1, "belt", "gold_belt" }, { 1, "boots", "cloud_boots" },
	{ 1, "necklace", "jade_necklace" }, { 1, "ring", "gold_ring" }, { 1, "bracelet", "jade_bracelet" },
	-- 2단계
	{ 2, "weapon", "xuan_sword" }, { 2, "weapon", "silkworm_bow" }, { 2, "weapon", "xuan_fan" },
	{ 2, "weapon", "xuan_glaive" }, { 2, "weapon", "silkworm_zither" },
	{ 2, "helmet", "xuan_helm" }, { 2, "armor", "xuan_armor" }, { 2, "cloak", "silkworm_cloak" },
	{ 2, "shield", "xuan_shield" }, { 2, "offhand", "dragon_quiver" }, { 2, "offhand", "heaven_seal" }, { 2, "offhand", "jade_bells" },
	{ 2, "belt", "silkworm_belt" }, { 2, "boots", "feiyun_boots" },
	{ 2, "necklace", "bloodjade_necklace" }, { 2, "ring", "dragon_ring" }, { 2, "bracelet", "bloodjade_bracelet" },
	-- 3단계
	{ 3, "weapon", "demon_sword" }, { 3, "weapon", "blood_dragon_bow" }, { 3, "weapon", "blood_fan" },
	{ 3, "weapon", "demon_ji" }, { 3, "weapon", "demon_zither" },
	{ 3, "helmet", "demon_helm" }, { 3, "armor", "demon_armor" }, { 3, "cloak", "demon_cloak" },
	{ 3, "shield", "demon_shield" }, { 3, "offhand", "blood_quiver" }, { 3, "offhand", "demon_seal" }, { 3, "offhand", "demon_bells" },
	{ 3, "belt", "demon_belt" }, { 3, "boots", "demon_boots" },
	{ 3, "necklace", "dragon_necklace" }, { 3, "ring", "demon_ring" }, { 3, "bracelet", "demon_bracelet" },
}

CraftData.tierNames = { "1단계 (Lv18~20)", "2단계 (Lv26)", "3단계 · 천마 일습 (Lv30)" }

CraftData.recipes = {}
CraftData.byId = {}

-- price를 금전으로 쓰려면 ItemData가 필요하다 (ReplicatedStorage에서 함께 불러온다)
local ItemData = require(script.Parent:WaitForChild("ItemData"))
-- 제작비 = 아이템 값 x 단계 배율 (2026-12-30: 만렙 금전이 남아돌아 소모처로 올림. 상점 판매가는 그대로 값의 40%)
CraftData.GOLD_MULT = { 1.5, 2, 2.5, 3 } -- 1단계 · 2단계 · 3단계(천마) · 문파 신물

for i, e in ipairs(LIST) do
	local tier, kind, id = e[1], e[2], e[3]
	local def = ItemData.items[id]
	assert(def, "CraftData: 없는 아이템 " .. id)
	local cost = {}
	for _, c in ipairs(T[tier][kind]) do
		table.insert(cost, { c[1], c[2] })
	end
	local r = {
		id = id,
		order = i,
		tier = tier,
		shop = kind == "weapon" and "smith" or "armor",
		gold = math.floor((def.price or 0) * CraftData.GOLD_MULT[tier]),
		cost = cost,
	}
	table.insert(CraftData.recipes, r)
	CraftData.byId[id] = r
end

-- 문파 신물 (Lv32, 최상위): 그 문파 장문인에게서 (shop = "sect:<문파 id>"), 비전을 전수받은 사람만
CraftData.tierNames[4] = "문파 신물 (Lv32)"
CraftData.SECT_COST = {
	weapon = { { "@sect", 25 }, { "mat_cheonma_core", 2 }, { "mat_dragon_scale", 6 }, { "mat_demon_crystal", 40 }, { "mat_heaven_silk", 30 } },
	armor = { { "@sect", 18 }, { "mat_cheonma_core", 1 }, { "mat_dragon_scale", 4 }, { "mat_demon_crystal", 30 }, { "mat_xuan", 30 }, { "mat_heaven_silk", 20 } },
	helm = { { "@sect", 10 }, { "mat_dragon_scale", 2 }, { "mat_demon_crystal", 15 }, { "mat_xuan", 15 } },
}
for _, e in ipairs(ItemData.sects or {}) do
	local sect = e[1]
	local function add(id, kind)
		local def = ItemData.items[id]
		local cost = {}
		for _, c in ipairs(CraftData.SECT_COST[kind]) do
			table.insert(cost, { c[1] == "@sect" and ("mat_sect_" .. sect) or c[1], c[2] })
		end
		local r = { id = id, order = #CraftData.recipes + 1, tier = 4, shop = "sect:" .. sect, gold = math.floor((def.price or 0) * CraftData.GOLD_MULT[4]), cost = cost }
		table.insert(CraftData.recipes, r)
		CraftData.byId[id] = r
	end
	for _, job in ipairs({ "swordsman", "archer", "taoist", "master", "musician" }) do
		add("sect_" .. sect .. "_" .. job, "weapon")
	end
	add("sect_" .. sect .. "_armor", "armor")
	add("sect_" .. sect .. "_helm", "helm")
end

-- 이 NPC 상점(shop 키)에서 만들 수 있는 것
function CraftData.forShop(shop)
	local out = {}
	for _, r in ipairs(CraftData.recipes) do
		if r.shop == shop then
			table.insert(out, r)
		end
	end
	return out
end

-- 가진 개수 (data.inventory 또는 클라이언트 상태의 inventory)
function CraftData.countIn(inventory, id)
	local n = 0
	for _, it in ipairs(inventory or {}) do
		if it.id == id then
			n += it.count or 1
		end
	end
	return n
end

-- 재료·금전이 다 있는가
function CraftData.canCraft(recipe, inventory, gold)
	if (gold or 0) < recipe.gold then
		return false
	end
	for _, c in ipairs(recipe.cost) do
		if CraftData.countIn(inventory, c[1]) < c[2] then
			return false
		end
	end
	return true
end

return CraftData
