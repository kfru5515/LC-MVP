-- ModuleScript | 위치: ReplicatedStorage > Growth
-- 유저 모으기·붙잡기 (2026-12-30). 서버(Growth.server, GameServer)와 화면(GrowthUI)이 같이 쓴다.
--   1) 오늘의 수련장: 날마다 바뀌는 사냥터 3곳(초반·중반·후반 하나씩)에서 처치 경험치 1.5배·금전 1.3배
--   2) 주말 수련 이벤트: 금요일 18시 ~ 일요일 24시 (한국 시각) 모든 처치 경험치 1.5배
--   3) 복귀 보상: 3일 넘게 안 들어오다 돌아오면 2시간 동안 처치 경험치 1.5배
--   4) 친구 동행: 같은 서버에 로블록스 친구가 있으면 처치 경험치 +10%
--   5) 친구 초대: 초대받아 처음 들어온 친구가 Lv.10이 되면 초대한 사람·친구 둘 다 보상 (초대한 사람은 10명까지)
--   6) 출시 기념 이벤트: LAUNCH_START부터 LAUNCH_DAYS일 동안 모든 처치 경험치 1.5배,
--      이 기간에 들어온 계정은 「개국공신」 칭호(영구)와 출시 선물 한 번 (출시 날짜가 바뀌면 LAUNCH_START만 고친다)
-- 배율은 모두 곱한다. 시간은 전부 서버 os.time() 기준 한국 시각(UTC+9)으로 계산하므로 모든 서버에서 같다.

local WorldMap = require(script.Parent:WaitForChild("WorldMap"))

local Growth = {}

Growth.DAILY_EXP = 1.5
Growth.DAILY_GOLD = 1.3
Growth.DAILY_RADIUS = 90 -- 오늘의 수련장 사냥터 중심에서 이 거리 안에서 잡으면
Growth.WEEKEND_EXP = 1.5
Growth.COMEBACK_DAYS = 3
Growth.COMEBACK_SECONDS = 2 * 3600
Growth.COMEBACK_EXP = 1.5
Growth.FRIEND_EXP = 1.1
Growth.REFERRAL_LEVEL = 10
Growth.REFERRAL_MAX = 10
-- 초대 보상 (둘 다 같은 것). expBoost = 수련 단약과 같은 「처치 경험치 2배」 시간(초)
Growth.REFERRAL_REWARD = {
	expBoost = 3600,
	items = { { "potion_hp2", 10 }, { "potion_mp2", 5 }, { "scroll_teleport", 5 } },
	text = "수련 단약 1시간 · 상급 생기 물약 10 · 상급 마나 물약 5 · 순간이동 주문서 5",
}
Growth.INVITE_PREFIX = "ref:" -- 초대 링크 LaunchData = "ref:<초대한 사람 userId>"

Growth.LAUNCH_START = 1798729200 -- 2027-01-01 00:00 한국 시각 (출시 날짜)
Growth.LAUNCH_DAYS = 14
Growth.LAUNCH_EXP = 1.5
Growth.FOUNDER_TITLE = "개국공신"
Growth.FOUNDER_COLOR = Color3.fromRGB(255, 196, 90)
Growth.LAUNCH_GIFT = {
	expBoost = 2 * 3600,
	items = { { "potion_hp2", 20 }, { "potion_mp2", 10 }, { "scroll_teleport", 10 } },
	text = "수련 단약 2시간 · 상급 생기 물약 20 · 상급 마나 물약 10 · 순간이동 주문서 10",
}

-- 출시 기념 이벤트: 진행 중이면 true, 끝나는 시각 / 아직이면 false, 시작 시각 / 끝났으면 nil
function Growth.launch(t)
	t = t or os.time()
	local s, e = Growth.LAUNCH_START, Growth.LAUNCH_START + Growth.LAUNCH_DAYS * 86400
	if t < s then
		return false, s
	elseif t < e then
		return true, e
	end
	return nil
end

local KST = 9 * 3600

function Growth.dayIndex(t)
	return math.floor(((t or os.time()) + KST) / 86400)
end

-- 한국 시각 요일 (os.date wday: 1=일 ... 7=토), 시
local function kst(t)
	return os.date("!*t", (t or os.time()) + KST)
end

-- 주말 이벤트 중이면 true, 끝나는 시각
--   금 18:00 ~ 월 00:00
function Growth.weekend(t)
	t = t or os.time()
	local d = kst(t)
	local midnight = t - (d.hour * 3600 + d.min * 60 + d.sec) -- 오늘 0시 (한국)
	if d.wday == 6 and d.hour >= 18 then
		return true, midnight + 3 * 86400
	elseif d.wday == 7 then
		return true, midnight + 2 * 86400
	elseif d.wday == 1 then
		return true, midnight + 86400
	end
	-- 다음 시작 (금 18시)
	local daysToFri = (6 - d.wday) % 7
	return false, midnight + daysToFri * 86400 + 18 * 3600
end

-- 오늘의 수련장 후보: 사냥터가 있고 레벨이 적힌 지역을 초반(~Lv.12)·중반(~Lv.22)·후반으로 나눈다
local BANDS = { {}, {}, {} }
for _, r in ipairs(WorldMap.regions) do
	local lo = r.hunt and type(r.level) == "string" and tonumber(r.level:match("Lv%.(%d+)"))
	if lo then
		local b = lo <= 12 and 1 or lo <= 22 and 2 or 3
		table.insert(BANDS[b], r)
	end
end
Growth.BAND_NAMES = { "초반", "중반", "후반" }

-- 그날의 세 곳 (날짜로 정해져 모든 서버가 같다)
function Growth.dailyRegions(t)
	local day = Growth.dayIndex(t)
	local out = {}
	for b, list in ipairs(BANDS) do
		if #list > 0 then
			-- 띠마다 다른 걸음으로 돌린다 (같은 날 같은 순서로 겹치지 않게)
			local i = (day * (2 * b - 1) + b * 3) % #list + 1
			table.insert(out, list[i])
		end
	end
	return out
end

-- 이 자리가 오늘의 수련장 사냥터 안인가
function Growth.inDaily(pos, t)
	if typeof(pos) ~= "Vector3" then
		return false
	end
	for _, r in ipairs(Growth.dailyRegions(t)) do
		for _, h in ipairs(r.hunt) do
			local dx, dz = pos.X - h.at.X, pos.Z - h.at.Z
			if dx * dx + dz * dz <= Growth.DAILY_RADIUS * Growth.DAILY_RADIUS then
				return true, r
			end
		end
	end
	return false
end

-- 처치 경험치 배율 (서버). player 속성: ComebackUntil, FriendBonus
function Growth.expMult(player, pos)
	local now = os.time()
	local m = 1
	if Growth.inDaily(pos, now) then
		m *= Growth.DAILY_EXP
	end
	if Growth.weekend(now) then
		m *= Growth.WEEKEND_EXP
	end
	if Growth.launch(now) then
		m *= Growth.LAUNCH_EXP
	end
	if player and (player:GetAttribute("ComebackUntil") or 0) > now then
		m *= Growth.COMEBACK_EXP
	end
	if player and player:GetAttribute("FriendBonus") then
		m *= Growth.FRIEND_EXP
	end
	return m
end

function Growth.goldMult(pos)
	return Growth.inDaily(pos) and Growth.DAILY_GOLD or 1
end

return Growth
