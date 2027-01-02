-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > DayNight
-- 낮과 밤이 바뀐다. 서버 시간(workspace:GetServerTimeNow)으로 계산하므로 모든 플레이어가 같은 시각을 본다.
-- 서버에서 Lighting을 바꾸지 않고 각자 화면에서 바꾸므로 네트워크 부담이 없다.
--   하루 = GameClock.DAY_SECONDS 초. 낮(6~18시)이 밤보다 길게 흐른다.
--   비가 오면(GameClock.rain) 흐리고 어둡고 안개가 짙어진다 (빗줄기는 Weather 스크립트).
--   시각마다 밝기·주변광·대기색·색보정을 키프레임 사이로 부드럽게 바꾸고,
--   밤에는 등불·횃불(PointLight·SpotLight·SurfaceLight)을 더 밝고 넓게 켠다.
--   본거지 대전 안(LocalPlayer 속성 InHq, 서버 Hq가 붙인다)에서는 실내 조명: 햇빛·주변광·노출을 낮추고 따뜻하게.

local Lighting = game:GetService("Lighting")

-- 빛 번짐(Bloom)을 약하게: 흰 옷·얼굴·바위가 하얗게 날아가지 않게 (2026-12-28. 예전: 세기 0.6 · 크기 30 · 문턱 1.15)
do
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if bloom then
		bloom.Intensity = 0.22
		bloom.Size = 18
		bloom.Threshold = 1.7
	end
	local rays = Lighting:FindFirstChildOfClass("SunRaysEffect")
	if rays then
		rays.Intensity = 0.05
	end
end
local RunService = game:GetService("RunService")

local GameClock = require(game:GetService("ReplicatedStorage"):WaitForChild("GameClock")) -- 시각·밤·비 계산 (서버와 같은 식)

local function c(r, g, b)
	return Color3.fromRGB(r, g, b)
end
-- 시각별 조명 (clock 오름차순). 16.2시는 원래 맞춰 둔 늦은 오후 분위기 그대로
-- 밤(19.6~4.8시)은 달빛처럼 푸르게, 몬스터·길이 보일 만큼 밝힌다 (2027-01-02. 예전 밤은 주변광 46,50,72 · 노출 0.35로 거의 까맸다)
local KEYS = {
	{ clock = 0, bright = 1.5, amb = c(60, 66, 96), out = c(104, 116, 164), atmo = c(86, 100, 140), decay = c(40, 46, 78), tint = c(200, 214, 255), expo = 0.55, haze = 1.8 },
	{ clock = 4.8, bright = 1.5, amb = c(60, 66, 96), out = c(104, 116, 164), atmo = c(86, 100, 140), decay = c(40, 46, 78), tint = c(200, 214, 255), expo = 0.55, haze = 1.8 },
	{ clock = 6.2, bright = 1.8, amb = c(64, 58, 66), out = c(120, 106, 112), atmo = c(236, 190, 168), decay = c(120, 96, 116), tint = c(255, 228, 214), expo = 0.15, haze = 1.6 },
	{ clock = 9, bright = 2.45, amb = c(72, 68, 64), out = c(134, 128, 118), atmo = c(214, 212, 206), decay = c(128, 128, 144), tint = c(255, 250, 242), expo = 0.02, haze = 1.25 },
	{ clock = 13, bright = 2.5, amb = c(72, 68, 64), out = c(136, 130, 120), atmo = c(212, 212, 208), decay = c(126, 128, 146), tint = c(255, 252, 246), expo = 0, haze = 1.2 },
	{ clock = 16.2, bright = 2.3, amb = c(70, 62, 58), out = c(128, 116, 104), atmo = c(222, 208, 190), decay = c(132, 124, 140), tint = c(255, 244, 228), expo = 0.05, haze = 1.35 },
	{ clock = 18.2, bright = 1.9, amb = c(72, 54, 52), out = c(132, 98, 88), atmo = c(244, 168, 128), decay = c(150, 88, 92), tint = c(255, 214, 190), expo = 0.12, haze = 1.6 },
	{ clock = 19.6, bright = 1.5, amb = c(62, 62, 90), out = c(108, 110, 152), atmo = c(110, 100, 140), decay = c(52, 44, 76), tint = c(214, 210, 255), expo = 0.5, haze = 1.8 },
	{ clock = 24, bright = 1.5, amb = c(60, 66, 96), out = c(104, 116, 164), atmo = c(86, 100, 140), decay = c(40, 46, 78), tint = c(200, 214, 255), expo = 0.55, haze = 1.8 },
}

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function sample(h)
	for i = 1, #KEYS - 1 do
		local a, b = KEYS[i], KEYS[i + 1]
		if h >= a.clock and h <= b.clock then
			local t = (h - a.clock) / (b.clock - a.clock)
			t = t * t * (3 - 2 * t)
			return {
				bright = lerp(a.bright, b.bright, t),
				amb = a.amb:Lerp(b.amb, t),
				out = a.out:Lerp(b.out, t),
				atmo = a.atmo:Lerp(b.atmo, t),
				decay = a.decay:Lerp(b.decay, t),
				tint = a.tint:Lerp(b.tint, t),
				expo = lerp(a.expo, b.expo, t),
				haze = lerp(a.haze, b.haze, t),
			}
		end
	end
	return KEYS[1]
end

---------------------------------------------------------------------
-- 등불: 낮에는 은은하게, 밤에는 밝고 넓게
---------------------------------------------------------------------
local lights = {} -- [light] = { brightness, range }
local function track(d)
	if (d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight")) and not lights[d] then
		lights[d] = { d.Brightness, d.Range, managed = d.Enabled } -- 처음부터 꺼져 있던 등불은 켜지 않는다
		-- 본거지 대전 안 등불은 낮밤에 따라 줄이지 않는다 (낮에도 대전 안은 등불로 밝혀야 보인다)
		local interiors = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("HqInteriors")
		local dungeons = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("Dungeons")
		lights[d].interior = (interiors ~= nil and d:IsDescendantOf(interiors)) or (dungeons ~= nil and d:IsDescendantOf(dungeons))
	end
end
for _, d in ipairs(workspace:GetDescendants()) do
	track(d)
end
workspace.DescendantAdded:Connect(track) -- 스트리밍으로 새로 들어온 등불
workspace.DescendantRemoving:Connect(function(d)
	lights[d] = nil
end)

-- 최적화: 카메라에서 LIGHT_RANGE보다 먼 등불은 꺼 둔다 (등불 400여 개를 모두 켜 두면 그래픽 부담이 크다).
-- 0.5초마다 거리만 확인하고, 상태가 바뀐 등불만 Enabled를 바꾼다.
local LIGHT_RANGE = 240
local function cullLights()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	for l, base in pairs(lights) do
		local part = l.Parent
		if base.managed and part and part:IsA("BasePart") then
			local on = (part.Position - camPos).Magnitude < LIGHT_RANGE + base[2]
			if base.on ~= on then
				base.on = on
				l.Enabled = on
			end
		end
	end
end

local lastNight = -1
local function applyLights(n)
	local kB = lerp(0.6, 1.6, n)
	local kR = lerp(0.85, 1.35, n)
	for l, base in pairs(lights) do
		if l.Parent and base.interior then
			l.Brightness = base[1]
			l.Range = base[2]
		elseif l.Parent then
			l.Brightness = base[1] * kB
			l.Range = math.min(60, base[2] * kR)
		end
	end
end

local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
local localPlayer = game:GetService("Players").LocalPlayer
local indoor = 0 -- 0 = 바깥, 1 = 대전 안 (약 1초에 걸쳐 바뀐다)
-- 대전 안: 바깥 시간(밤·비)과 상관없이 항상 같은 밝고 따뜻한 실내 조명 (예전 값은 바깥을 절반으로 줄여 밤에는 거의 안 보였다)
local INDOOR_AMB = c(112, 98, 84)
local INDOOR_OUT = c(132, 116, 100)
local INDOOR_TINT = c(255, 238, 216)
local INDOOR_BRIGHT = 2.2
local INDOOR_EXPO = 0.1
-- 던전(지하 동굴) 안: 대전보다 훨씬 어둡게 (결정·횃불 빛으로 보이게)
local CAVE_AMB = c(44, 46, 50)
local CAVE_OUT = c(38, 40, 44)
local CAVE_TINT = c(226, 232, 236)
local CAVE_BRIGHT = 0.6
local CAVE_EXPO = -0.35
local accum = 0
local cullAccum = 0
RunService.Heartbeat:Connect(function(dt)
	accum += dt
	if accum < 0.25 then
		return -- 1초에 4번이면 충분 (하루 24분이라 변화가 느리다)
	end
	accum = 0
	local h = GameClock.clock()
	local s = sample(h)
	local r = GameClock.rain()
	local GREY = Color3.fromRGB(150, 156, 166)
	local goal = (localPlayer:GetAttribute("InHq") or localPlayer:GetAttribute("InDungeon")) and 1 or 0 -- 던전도 실내 조명
	indoor += (goal - indoor) * 0.45
	if math.abs(goal - indoor) < 0.02 then
		indoor = goal
	end
	local k = indoor
	if k > 0 then
		r = r * (1 - k) -- 대전 안에는 비가 오지 않는다
	end
	Lighting.ClockTime = h
	local outB = s.bright * (1 - 0.35 * r)
	local cave = localPlayer:GetAttribute("InDungeon") ~= nil
	local inB, inAmb, inOut, inExpo, inTint = INDOOR_BRIGHT, INDOOR_AMB, INDOOR_OUT, INDOOR_EXPO, INDOOR_TINT
	if cave then
		inB, inAmb, inOut, inExpo, inTint = CAVE_BRIGHT, CAVE_AMB, CAVE_OUT, CAVE_EXPO, CAVE_TINT
	end
	Lighting.Brightness = outB + (inB - outB) * k
	Lighting.Ambient = s.amb:Lerp(inAmb, k)
	Lighting.OutdoorAmbient = s.out:Lerp(GREY, 0.3 * r):Lerp(inOut, k)
	local outE = s.expo - 0.08 * r
	Lighting.ExposureCompensation = outE + (inExpo - outE) * k
	if atmo then
		atmo.Color = s.atmo:Lerp(GREY, 0.55 * r)
		atmo.Decay = s.decay:Lerp(Color3.fromRGB(96, 102, 112), 0.5 * r)
		atmo.Haze = (s.haze + 1.1 * r) * (1 - 0.7 * k)
		atmo.Density = (0.3 + 0.16 * r) * (1 - 0.6 * k)
	end
	if cc then
		cc.TintColor = s.tint:Lerp(Color3.fromRGB(226, 232, 240), 0.6 * r):Lerp(inTint, 0.5 * k)
		cc.Saturation = 0.1 - 0.22 * r
	end
	workspace:SetAttribute("Rain", r) -- Weather 스크립트용
	local n = GameClock.night(h)
	workspace:SetAttribute("Night", n) -- 다른 클라이언트 스크립트용 (마을 사람 등)
	if math.abs(n - lastNight) > 0.03 then
		lastNight = n
		applyLights(n)
	end
	cullAccum += 1
	if cullAccum >= 2 then -- 0.5초마다
		cullAccum = 0
		cullLights()
	end
end)
