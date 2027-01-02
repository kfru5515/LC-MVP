-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > Weather
-- 빗줄기와 눈. 비 세기는 GameClock.rain()(DayNight가 workspace 속성 "Rain"으로도 올려 둔다)을 따른다.
--   카메라 위에 보이지 않는 판을 띄워 거기서 빗줄기 파티클을 아래로 뿌린다 (내 화면에서만).
--   새외 사막(서쪽 x < -1500)에서는 비 대신 모래바람, 높은 산(고도 150 이상)에서는 눈이 내린다.
--   본거지 대전 안(실내)에는 아무것도 내리지 않는다.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameClock = require(ReplicatedStorage:WaitForChild("GameClock"))
local WorldMap = require(ReplicatedStorage:WaitForChild("WorldMap"))
local LOW_FX = require(ReplicatedStorage:WaitForChild("Device")).lowFx

local DESERT_X = WorldMap.centralMinX or -1500
local SNOW_Y = 150

local sky = Instance.new("Part")
sky.Name = "WeatherSky"
sky.Anchored = true
sky.CanCollide = false
sky.CanQuery = false
sky.CanTouch = false
sky.Transparency = 1
sky.Size = Vector3.new(76, 1, 76)
sky.Parent = workspace.CurrentCamera -- 카메라 아래에 두면 다른 클라이언트·서버에 없다

local function emitter(props)
	local e = Instance.new("ParticleEmitter")
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Rate = 0
	e.LightInfluence = 1
	e.LockedToPart = false
	for k, v in pairs(props) do
		e[k] = v
	end
	e.Parent = sky
	return e
end

-- 빗줄기: 속도 방향으로 길게 늘인 가는 줄
local rain = emitter({
	Color = ColorSequence.new(Color3.fromRGB(214, 226, 240)),
	-- 2027-01-02: 흐린 하늘 앞에서 가는 줄이 거의 안 보였다 → 조금 굵고 길게, 빛을 덜 받고 스스로 살짝 밝게
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.15, 0.08), NumberSequenceKeypoint.new(1, 0.15) }),
	Size = NumberSequence.new(0.3),
	Squash = NumberSequence.new(-3.6), -- 음수 = 진행 방향으로 길게 (빗줄기)
	LightEmission = 0.45,
	LightInfluence = 0.55,
	Texture = "rbxasset://textures/particles/smoke_main.dds",
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	Speed = NumberRange.new(95, 115),
	Lifetime = NumberRange.new(0.5, 0.6),
	SpreadAngle = Vector2.new(4, 4),
	Acceleration = Vector3.new(3, 0, 0), -- 살짝 비껴 내리는 비
})
-- 눈송이: 느리게 흩날린다
local snow = emitter({
	Color = ColorSequence.new(Color3.fromRGB(250, 252, 255)),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.1), NumberSequenceKeypoint.new(1, 0.3) }),
	Size = NumberSequence.new(0.22),
	Speed = NumberRange.new(6, 10),
	Lifetime = NumberRange.new(4, 6),
	SpreadAngle = Vector2.new(30, 30),
	RotSpeed = NumberRange.new(-60, 60),
	Acceleration = Vector3.new(2, 0, 1),
})
-- 모래바람: 낮게 옆으로 흐르는 누런 먼지
local sand = emitter({
	Color = ColorSequence.new(Color3.fromRGB(214, 180, 128)),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.75), NumberSequenceKeypoint.new(1, 1) }),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 8) }),
	Speed = NumberRange.new(10, 18),
	Lifetime = NumberRange.new(3, 5),
	SpreadAngle = Vector2.new(60, 20),
	Acceleration = Vector3.new(14, 2, 4),
	Texture = "rbxasset://textures/particles/smoke_main.dds",
})

RunService.RenderStepped:Connect(function()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	if sky.Parent ~= cam then
		sky.Parent = cam -- 카메라가 바뀌면 따라간다
	end
	local pos = cam.CFrame.Position
	local r = workspace:GetAttribute("Rain") or GameClock.rain()
	local indoor = pos.X > 3000 -- 본거지 대전(지도 밖 x 4000 부근)은 실내
	local desert = pos.X < DESERT_X
	local high = pos.Y > SNOW_Y and not indoor
	-- 비는 카메라 위 32스터드에서, 모래바람은 땅 가까이에서
	-- 판은 카메라가 보는 쪽으로 조금 앞당긴다: 가운데 두면 빗줄기 절반이 카메라 뒤에 내려 화면에는 듬성듬성했다
	local lv = cam.CFrame.LookVector
	local ahead = Vector3.new(lv.X, 0, lv.Z)
	ahead = ahead.Magnitude > 0.01 and ahead.Unit * 20 or Vector3.zero
	sky.CFrame = CFrame.new(pos + ahead + Vector3.new(0, desert and 6 or (high and 24 or 32), 0))
	local q = LOW_FX and 0.4 or 1 -- 가벼운 그래픽이면 입자를 40%만 (비 1600개/초는 폰에 무겁다)
	rain.Rate = (not desert and not high and not indoor) and 1600 * r * q or 0
	snow.Rate = (high and not desert) and 260 * math.max(r, 0.25) * q or 0 -- 높은 산은 맑아도 조금씩 눈
	sand.Rate = (desert and not indoor) and 26 * r * q or 0
end)
