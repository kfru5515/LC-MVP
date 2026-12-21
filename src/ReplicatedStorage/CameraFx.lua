-- ModuleScript | 위치: ReplicatedStorage > CameraFx (클라이언트 전용)
-- 화면 흔들림과 기울기를 한곳에서 관리한다. 여러 스크립트(Movement·MonsterAnim)가 같이 쓴다.
--   CameraFx.shake(amount)  : 흔들림(trauma)을 더한다. 0.1 가벼움 / 0.3 묵직함 / 0.6 아주 큼. 시간이 지나면 저절로 잦아든다
--   CameraFx.lean(radians)  : 화면을 옆으로 기울일 목표 각도 (질주하며 방향을 틀 때). 부드럽게 따라간다
--   CameraFx.setEnabled(on) : 흔들림 끄기/켜기 (설정 창)
-- 카메라 스크립트가 시점을 정한 다음에 덧입히므로 캐릭터 조작에는 영향이 없다.
-- 사용자 지정 카메라(Scriptable, 컷신 등)일 때는 아무것도 하지 않는다.

local RunService = game:GetService("RunService")

local CameraFx = {}

local trauma = 0
local leanGoal, lean = 0, 0
local DECAY = 1.7 -- 초당 trauma 감소
local MAX_ANGLE = math.rad(3.2)
local MAX_OFFSET = 0.35

local enabled = true -- 설정 창(SettingsUI)에서 끌 수 있다

function CameraFx.shake(amount)
	if not enabled then
		return
	end
	trauma = math.min(1, trauma + (amount or 0.2))
end

function CameraFx.setEnabled(on)
	enabled = on ~= false
	if not enabled then
		trauma = 0
		leanGoal = 0
	end
end

function CameraFx.lean(radians)
	leanGoal = enabled and (radians or 0) or 0
end

if RunService:IsClient() then
	RunService:BindToRenderStep("LC_CameraFx", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local cam = workspace.CurrentCamera
		if not cam or cam.CameraType == Enum.CameraType.Scriptable then
			trauma = 0
			return
		end
		lean += (leanGoal - lean) * math.min(1, dt * 6)
		if trauma <= 0 and math.abs(lean) < 0.0005 then
			return
		end
		local s = trauma * trauma
		local t = os.clock() * 22
		local rx = math.noise(t, 1.3) * MAX_ANGLE * s
		local ry = math.noise(t, 7.1) * MAX_ANGLE * s
		local rz = math.noise(t, 13.7) * MAX_ANGLE * s + lean
		local ox = math.noise(t, 21.9) * MAX_OFFSET * s
		local oy = math.noise(t, 31.3) * MAX_OFFSET * s
		cam.CFrame = cam.CFrame * CFrame.new(ox, oy, 0) * CFrame.Angles(rx, ry, rz)
		trauma = math.max(0, trauma - DECAY * dt)
	end)
end

return CameraFx
