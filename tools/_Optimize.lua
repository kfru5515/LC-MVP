--!strict
-- _Optimize: 움직이지 않는 월드 파트의 물리·그림자·UI 부담을 줄이는 Studio 편집 모드 도구.
-- 사용법 (명령 창): require(game.ServerStorage._Optimize).run()
-- 여러 번 실행해도 결과가 같다(idempotent). 월드를 다시 짓는 도구(_WorldBuilder 등)를 돌린 뒤에는 다시 실행할 것.
--
-- 하는 일 (workspace.World · workspace.Nature 아래 BasePart만):
--   1. CanTouch 끄기        : 게임 코드에 Touched를 쓰는 곳이 없다. 닿음 검사 비용이 사라진다.
--   2. 작은 파트 그림자 끄기 : 가장 긴 변 < SMALL_SHADOW 인 장식 (방울·술·못·글자판 등). 그림자가 거의 안 보인다.
--   3. 아주 작은 파트 충돌 끄기 : 가장 긴 변 < TINY_COLLIDE. 밟고 설 수 없는 크기라 충돌 계산만 낭비.
--   4. 충돌 없는 파트는 CanQuery도 끄기 : 카메라 가림·지면 찾기 레이캐스트가 장식에 걸리지 않는다.
--   5. 간판(SurfaceGui) MaxDistance : 멀리서는 그리지 않는다 (MaxDistance가 0=무한인 것만).
-- 투명한 충돌 벽(경계 등)과 큰 바닥·벽은 건드리지 않는다.

local ChangeHistoryService = game:GetService("ChangeHistoryService")

local Optimize = {}

local SMALL_SHADOW = 2.5
local TINY_COLLIDE = 1.0
local SIGN_DISTANCE = 140

function Optimize.run()
	local recording = ChangeHistoryService:TryBeginRecording("LC Optimize")
	local stats = { touch = 0, shadow = 0, collide = 0, query = 0, signs = 0 }
	local roots = {}
	for _, name in ipairs({ "World", "Nature" }) do
		local r = workspace:FindFirstChild(name)
		if r then
			table.insert(roots, r)
		end
	end
	local n = 0
	for _, root in ipairs(roots) do
		for _, d in ipairs(root:GetDescendants()) do
			n += 1
			if n % 5000 == 0 then
				task.wait()
			end
			if d:IsA("BasePart") then
				local m = math.max(d.Size.X, d.Size.Y, d.Size.Z)
				if d.CanTouch then
					d.CanTouch = false
					stats.touch += 1
				end
				if m < SMALL_SHADOW and d.CastShadow then
					d.CastShadow = false
					stats.shadow += 1
				end
				if m < TINY_COLLIDE and d.CanCollide and d.Transparency < 1 then
					d.CanCollide = false
					stats.collide += 1
				end
				if not d.CanCollide and d.CanQuery and d.Transparency < 1 then
					d.CanQuery = false
					stats.query += 1
				end
			elseif d:IsA("SurfaceGui") and d.MaxDistance == 0 then
				d.MaxDistance = SIGN_DISTANCE
				stats.signs += 1
			end
		end
	end
	if recording then
		ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
	end
	return string.format("CanTouch off %d · 그림자 off %d · 충돌 off %d · 레이캐스트 off %d · 간판 거리 %d", stats.touch, stats.shadow, stats.collide, stats.query, stats.signs)
end

return Optimize
