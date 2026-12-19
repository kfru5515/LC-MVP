-- ModuleScript | 위치: ReplicatedStorage > GameClock
-- 게임 속 시각과 날씨. 서버 시간(workspace:GetServerTimeNow)으로 계산하므로
-- 서버(밤 몬스터)와 모든 클라이언트(조명·비)가 따로 계산해도 같은 값을 얻는다.
--   GameClock.clock()   → 0~24 시각 (개발 명령 /시간 N 으로 workspace 속성 ClockOverride 고정 가능)
--   GameClock.night(h)  → 밤 정도 0(한낮)~1(한밤)
--   GameClock.rain()    → 비 세기 0~1 (몇 분씩 오다 그친다. /날씨 N 으로 RainOverride 고정 가능)

local GameClock = {}

GameClock.DAY_SECONDS = 24 * 60 -- 하루 24분
GameClock.DAY_SHARE = 0.68 -- 하루 중 낮(6~18시)이 차지하는 실제 시간 비율

function GameClock.clock()
	local fixed = workspace:GetAttribute("ClockOverride")
	if fixed then
		return fixed
	end
	local f = (workspace:GetServerTimeNow() % GameClock.DAY_SECONDS) / GameClock.DAY_SECONDS
	local h
	if f < GameClock.DAY_SHARE then
		h = 6 + 12 * (f / GameClock.DAY_SHARE) -- 낮: 6→18시
	else
		h = 18 + 12 * ((f - GameClock.DAY_SHARE) / (1 - GameClock.DAY_SHARE)) -- 밤: 18→30(=6)시
	end
	return h % 24
end

function GameClock.night(h)
	h = h or GameClock.clock()
	if h >= 7 and h <= 17 then
		return 0
	elseif h > 17 and h < 20 then
		return (h - 17) / 3
	elseif h > 4 and h < 7 then
		return 1 - (h - 4) / 3
	end
	return 1
end

-- 비: 7분 단위 구간마다 비가 올지 정한다 (구간 번호로 만든 의사난수라 모두 같은 결과).
-- 대략 네 구간에 한 번 비가 오고, 구간 처음과 끝 1분 동안 서서히 오고 그친다.
local RAIN_BLOCK = 7 * 60
local function hash(n)
	local x = math.sin(n * 127.1 + 311.7) * 43758.5453
	return x - math.floor(x)
end
function GameClock.rain()
	local fixed = workspace:GetAttribute("RainOverride")
	if fixed then
		return fixed
	end
	local t = workspace:GetServerTimeNow()
	local block = math.floor(t / RAIN_BLOCK)
	if hash(block) > 0.25 then
		return 0
	end
	local into = t - block * RAIN_BLOCK
	local fade = math.min(into, RAIN_BLOCK - into) / 60
	return math.clamp(fade, 0, 1) * (0.55 + 0.45 * hash(block + 17))
end

return GameClock
