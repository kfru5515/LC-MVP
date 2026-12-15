-- ModuleScript | 위치: ReplicatedStorage > WorldConfig
-- 월드 설정: 마을 위치/크기, 사망 페널티

local WorldConfig = {
	townCenter = Vector3.new(0, 0, 0),
	townRadius = 50, -- 이 반경 안이 안전지대 (공격·피격 불가)
	deathExpLossRate = 0.05, -- 사망 시 현재 레벨 필요 경험치의 5% 손실 (레벨 다운 없음)
}

-- 마을 NPC (townCenter 기준 offset 위치에 생성됨)
-- kind: "shop"(상점, shop = ItemData.shops의 키) / "healer"(치료·정화) / "guide"(안내)
WorldConfig.npcs = {
	{
		id = "merchant", name = "잡화상 마르코", kind = "shop", shop = "general",
		offset = Vector3.new(16, 0, -10), color = Color3.fromRGB(205, 165, 70), icon = "🧪",
		greeting = "어서 오세요! 물약과 주문서를 팝니다. 안 쓰는 물건은 사 드릴게요.",
	},
	{
		id = "smith", name = "대장장이 보른", kind = "shop", shop = "smith",
		offset = Vector3.new(-16, 0, -10), color = Color3.fromRGB(120, 120, 130), icon = "⚒",
		greeting = "무기와 방어구를 찾나? 튼튼한 걸로 골라 보게.",
	},
	{
		id = "healer", name = "사제 엘라", kind = "healer",
		offset = Vector3.new(0, 0, -20), color = Color3.fromRGB(235, 235, 245), icon = "💚",
		greeting = "다친 곳은 없으신가요? 치료해 드릴게요.",
	},
	{
		id = "guide", name = "안내인 노아", kind = "guide",
		offset = Vector3.new(12, 0, 16), color = Color3.fromRGB(80, 150, 210), icon = "❓",
		greeting = "처음 오셨나요? 간단히 알려 드릴게요.",
		tips = {
			"• 마을 안(파란 원)은 안전지대라 공격할 수 없어요.",
			"• 마을 밖에서 몬스터를 눌러 공격하세요. 골드와 아이템은 바닥에 떨어집니다. 눌러서 주우세요.",
			"• 스킬(K)에서 스킬을 골라 단축창에 직접 등록하세요. 새 스킬은 레벨이 오르면 열립니다.",
			"• 강화 주문서는 인벤토리에서 주문서를 누른 뒤 강화할 무기를 누르세요.",
			"• 카오틱 성향이 -100(풀카오틱)이 되면 죽을 때 아이템을 잃을 수 있어요. 사제에게 정화를 받을 수 있습니다.",
			"• 마을 안에서만 캐릭터를 바꿀 수 있어요. (캐릭터 창 > 캐릭터 변경)",
		},
	},
}

function WorldConfig.isInSafeZone(position)
	local c = WorldConfig.townCenter
	local flat = Vector3.new(position.X - c.X, 0, position.Z - c.Z)
	return flat.Magnitude <= WorldConfig.townRadius
end

return WorldConfig
