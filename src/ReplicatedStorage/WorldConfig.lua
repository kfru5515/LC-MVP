-- ModuleScript | 위치: ReplicatedStorage > WorldConfig
-- 월드 설정: 마을 위치/크기, 사망 페널티

local WorldConfig = {
	townCenter = Vector3.new(0, 0, 0),
	townRadius = 50, -- 이 반경 안이 안전지대 (공격·피격 불가)
	deathExpLossRate = 0.05, -- 사망 시 현재 레벨 필요 경험치의 5% 손실 (레벨 다운 없음)
}

-- 마을 NPC (townCenter 기준 offset 위치에 생성됨, 마을 중앙을 바라본다)
-- kind: "shop"(상점, shop = ItemData.shops의 키) / "healer"(치료·정화) / "guide"(안내)
WorldConfig.npcs = {
	-- 위치: 낙양성 안 (서쪽 저잣거리 / 동쪽 연무장 / 광장 스폰 옆)
	{
		id = "merchant", name = "만물상 왕노인", kind = "shop", shop = "general",
		offset = Vector3.new(-54, 0, -25), color = Color3.fromRGB(205, 165, 70), icon = "🧪",
		greeting = "어서 오시게! 금창약이며 주문서며 없는 게 없다네. 쓰지 않는 물건은 값을 쳐 주지.",
	},
	{
		id = "smith", name = "대장장이 마철산", kind = "shop", shop = "smith",
		offset = Vector3.new(60, 0, 25), color = Color3.fromRGB(120, 120, 130), icon = "⚒",
		greeting = "병장기를 찾는가? 이 마철산이 두드린 쇠는 쉽게 부러지지 않네.",
	},
	{
		id = "healer", name = "의녀 백소소", kind = "healer",
		offset = Vector3.new(-66, 0, -22), color = Color3.fromRGB(235, 235, 245), icon = "💚",
		greeting = "어디 다친 데는 없으신지요? 상처도, 흐트러진 기운도 다스려 드릴게요.",
	},
	{
		id = "guide", name = "안내인 장삼", kind = "guide",
		offset = Vector3.new(9, 0, 9), color = Color3.fromRGB(80, 150, 210), icon = "❓",
		greeting = "낙양성에 처음 오셨구려! 강호 생활에 필요한 걸 일러 드리리다.",
		tips = {
			"• 화면 오른쪽 위 의뢰창을 따라가 보세요. 목적지 방향이 나오고, 지도(M)에는 ❗로 표시돼요.",
			"• 낙양성 성벽 안은 안전지대라 싸울 수 없어요. 성문 밖으로 나가 사냥하세요.",
			"• 서쪽 저잣거리에 만물상 왕노인과 의녀 백소소, 동쪽 연무장에 대장장이 마철산이 있어요.",
			"• 마을 밖에서 몬스터를 눌러 공격하세요. 골드와 아이템은 바닥에 떨어집니다. 눌러서 주우세요.",
			"• 스킬(K)에서 스킬을 골라 단축창에 직접 등록하세요. 새 스킬은 레벨이 오르면 열립니다.",
			"• 강화 주문서는 인벤토리에서 주문서를 누른 뒤 강화할 무기를 누르세요.",
			"• 카오틱 성향이 -100(풀카오틱)이 되면 죽을 때 아이템을 잃을 수 있어요. 의녀 백소소에게 정화를 받을 수 있습니다.",
			"• 낙양성 안에서만 캐릭터를 바꿀 수 있어요. (캐릭터 창 > 캐릭터 변경)",
		},
	},
}

function WorldConfig.isInSafeZone(position)
	local c = WorldConfig.townCenter
	local flat = Vector3.new(position.X - c.X, 0, position.Z - c.Z)
	return flat.Magnitude <= WorldConfig.townRadius
end

return WorldConfig
