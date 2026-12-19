-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > DayNight
-- 낮과 밤이 바뀐다. 서버 시간(workspace:GetServerTimeNow)으로 계산하므로 모든 플레이어가 같은 시각을 본다.
-- 서버에서 Lighting을 바꾸지 않고 각자 화면에서 바꾸므로 네트워크 부담이 없다.
--   하루 = DAY_SECONDS 초. 낮(6~18시)이 밤보다 길게 흐른다.
--   시각마다 밝기·주변광·대기색·색보정을 키프레임 사이로 부드럽게 바꾸고,
--   밤에는 등불·횃불(PointLight·SpotLight·SurfaceLight)을 더 밝고 넓게 켠다.

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local DAY_SECONDS = 24 * 60 -- 하루 24분
local DAY_SHARE = 0.68 -- 하루 중 낮(6~18시)이 차지하는 실제 시간 비율

local function c(r, g, b)
	return Color3.fromRGB(r, g, b)
end
-- 시각별 조명 (clock 오름차순). 16.2시는 원래 맞춰 둔 늦은 오후 분위기 그대로
local KEYS = {
	{ clock = 0, bright = 1.1, amb = c(46, 50, 72), out = c(78, 88, 124), atmo = c(80, 92, 130), decay = c(36, 40, 66), tint = c(196, 212, 255), expo = 0.35, haze = 1.8 },
	{ clock = 4.8, bright = 1.1, amb = c(46, 50, 72), out = c(78, 88, 124), atmo = c(80, 92, 130), decay = c(36, 40, 66), tint = c(196, 212, 255), expo = 0.35, haze = 1.8 },
	{ clock = 6.2, bright = 1.8, amb = c(64, 58, 66), out = c(120, 106, 112), atmo = c(236, 190, 168), decay = c(120, 96, 116), tint = c(255, 228, 214), expo = 0.15, haze = 1.6 },
	{ clock = 9, bright = 2.8, amb = c(72, 68, 64), out = c(134, 128, 118), atmo = c(214, 212, 206), decay = c(128, 128, 144), tint = c(255, 250, 242), expo = 0.02, haze = 1.25 },
	{ clock = 13, bright = 2.9, amb = c(72, 68, 64), out = c(136, 130, 120), atmo = c(212, 212, 208), decay = c(126, 128, 146), tint = c(255, 252, 246), expo = 0, haze = 1.2 },
	{ clock = 16.2, bright = 2.6, amb = c(70, 62, 58), out = c(128, 116, 104), atmo = c(222, 208, 190), decay = c(132, 124, 140), tint = c(255, 244, 228), expo = 0.05, haze = 1.35 },
	{ clock = 18.2, bright = 1.9, amb = c(72, 54, 52), out = c(132, 98, 88), atmo = c(244, 168, 128), decay = c(150, 88, 92), tint = c(255, 214, 190), expo = 0.12, haze = 1.6 },
	{ clock = 19.6, bright = 1.2, amb = c(52, 50, 70), out = c(86, 88, 120), atmo = c(110, 100, 140), decay = c(52, 44, 76), tint = c(214, 210, 255), expo = 0.3, haze = 1.8 },
	{ clock = 24, bright = 1.1, amb = c(46, 50, 72), out = c(78, 88, 124), atmo = c(80, 92, 130), decay = c(36, 40, 66), tint = c(196, 212, 255), expo = 0.35, haze = 1.8 },
}

-- 실제 시간 → 게임 시각 (낮을 길게)
local function clockNow()
	local fixed = workspace:GetAttribute("ClockOverride") -- 개발 명령 /시간 N
	if fixed then
		return fixed
	end
	local f = (workspace:GetServerTimeNow() % DAY_SECONDS) / DAY_SECONDS -- 0~1
	-- 앞 DAY_SHARE 동안 6→18시, 나머지 동안 18→30(=6)시
	local h
	if f < DAY_SHARE then
		h = 6 + 12 * (f / DAY_SHARE)
	else
		h = 18 + 12 * ((f - DAY_SHARE) / (1 - DAY_SHARE))
	end
	return h % 24
end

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

-- 밤 정도 (0 = 한낮, 1 = 한밤)
local function nightAmount(h)
	if h >= 7 and h <= 17 then
		return 0
	elseif h > 17 and h < 20 then
		return (h - 17) / 3
	elseif h > 4 and h < 7 then
		return 1 - (h - 4) / 3
	end
	return 1
end

---------------------------------------------------------------------
-- 등불: 낮에는 은은하게, 밤에는 밝고 넓게
---------------------------------------------------------------------
local lights = {} -- [light] = { brightness, range }
local function track(d)
	if (d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight")) and not lights[d] then
		lights[d] = { d.Brightness, d.Range }
	end
end
for _, d in ipairs(workspace:GetDescendants()) do
	track(d)
end
workspace.DescendantAdded:Connect(track) -- 스트리밍으로 새로 들어온 등불
workspace.DescendantRemoving:Connect(function(d)
	lights[d] = nil
end)

local lastNight = -1
local function applyLights(n)
	local kB = lerp(0.6, 1.6, n)
	local kR = lerp(0.85, 1.35, n)
	for l, base in pairs(lights) do
		if l.Parent then
			l.Brightness = base[1] * kB
			l.Range = math.min(60, base[2] * kR)
		end
	end
end

local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
local accum = 0
RunService.Heartbeat:Connect(function(dt)
	accum += dt
	if accum < 0.25 then
		return -- 1초에 4번이면 충분 (하루 24분이라 변화가 느리다)
	end
	accum = 0
	local h = clockNow()
	local s = sample(h)
	Lighting.ClockTime = h
	Lighting.Brightness = s.bright
	Lighting.Ambient = s.amb
	Lighting.OutdoorAmbient = s.out
	Lighting.ExposureCompensation = s.expo
	if atmo then
		atmo.Color = s.atmo
		atmo.Decay = s.decay
		atmo.Haze = s.haze
	end
	if cc then
		cc.TintColor = s.tint
	end
	local n = nightAmount(h)
	workspace:SetAttribute("Night", n) -- 다른 클라이언트 스크립트용 (마을 사람 등)
	if math.abs(n - lastNight) > 0.03 then
		lastNight = n
		applyLights(n)
	end
end)
