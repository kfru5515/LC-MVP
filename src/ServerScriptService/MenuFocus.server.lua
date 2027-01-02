-- Script | 위치: ServerScriptService > MenuFocus
-- 캐릭터 선택 화면(캐릭터가 없는 동안)에는 스트리밍이 낙양성 주변을 불러오게 한다.
-- 캐릭터가 없으면 스트리밍 중심이 없어 선택 화면 뒤로 낙양성 한 조각만 공중에 떠 보였다 (2027-01-02).
-- 클라이언트 HUD의 시네마틱 카메라가 도는 중심(FOCUS)과 같은 곳.

local Players = game:GetService("Players")

local FOCUS = Vector3.new(-38, 12, 2)

local focusPart = Instance.new("Part")
focusPart.Name = "_MenuFocus"
focusPart.Anchored = true
focusPart.CanCollide = false
focusPart.CanQuery = false
focusPart.CanTouch = false
focusPart.Transparency = 1
focusPart.Size = Vector3.new(1, 1, 1)
focusPart.Position = FOCUS
focusPart.Parent = workspace

local function watch(player: Player)
	local function update()
		-- 캐릭터가 있으면 기본(캐릭터 중심)으로, 없으면 낙양성 중심으로
		player.ReplicationFocus = if player.Character then nil else focusPart
	end
	player.CharacterAdded:Connect(update)
	player.CharacterRemoving:Connect(function()
		player.ReplicationFocus = focusPart
	end)
	update()
end

for _, p in ipairs(Players:GetPlayers()) do
	watch(p)
end
Players.PlayerAdded:Connect(watch)
