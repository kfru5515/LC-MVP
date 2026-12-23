-- Roblox 기본 화면 요소 정리
--   체력 막대: 다치면 오른쪽 위에 Roblox 기본 체력 막대가 뜬다. 체력은 HUD의 붉은 구슬이 보여 주므로 끈다.
--   가방(Backpack): 이 게임은 Tool을 쓰지 않는다 (단축창은 HUD). 빈 가방 칸이 생기지 않게 끈다.
local StarterGui = game:GetService("StarterGui")

local function apply()
	local ok = pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	end)
	return ok
end

-- 시작 직후에는 CoreGui가 아직 준비되지 않아 실패할 수 있다: 몇 번 다시 시도
for _ = 1, 10 do
	if apply() then
		break
	end
	task.wait(1)
end
