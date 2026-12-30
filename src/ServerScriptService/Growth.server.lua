-- Script | 위치: ServerScriptService > Growth
-- 유저 모으기·붙잡기 (규칙은 ReplicatedStorage.Growth)
--   · 오늘의 수련장·주말 이벤트: 배율은 GameServer 처치 처리에서 Growth.expMult/goldMult로 곱한다. 여기서는 접속할 때 알려 준다
--   · 복귀 보상: 계정(account.lastSeen)이 3일 넘게 비어 있다 돌아오면 account.comebackUntil (+ 속성 ComebackUntil)
--   · 친구 동행: 같은 서버에 로블록스 친구가 있으면 속성 FriendBonus = true
--   · 친구 초대: 초대 링크(LaunchData "ref:<userId>")로 처음 들어온 새 계정은 account.referrer 에 초대한 사람을 적는다.
--       그 친구의 캐릭터가 Lv.10이 되면 친구는 바로 보상, 초대한 사람 몫은 DataStore 「Referral_v1」에 쌓아 두고
--       초대한 사람이 접속해 있을 때(1분마다 확인) 받는다. 초대한 사람 보상은 10명까지 (account.refClaimed)
--   · 출시 기념: 이벤트 기간에 들어온 계정은 account.founder (속성 Founder → 이름표 〔개국공신〕), 선물 한 번 (account.launchGift)
-- 화면: GrowthUI (왼쪽 위 「友」 버튼). 속성 RefCount(보상 받은 초대 수)·RefPending 을 보여 준다

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local MessagingService = game:GetService("MessagingService")

local Growth = require(ReplicatedStorage:WaitForChild("Growth"))
local ItemData = require(ReplicatedStorage:WaitForChild("ItemData"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local Api = require(script.Parent:WaitForChild("ServerApi")).waitReady()

local refStore
pcall(function()
	refStore = DataStoreService:GetDataStore("Referral_v1")
end)

local TOPIC = "LcReferral"

-- 계정 데이터가 불러와질 때까지 기다린다 (GameServer가 접속 때 불러온다)
local function waitAccount(player)
	for _ = 1, 600 do
		if not player.Parent then
			return nil
		end
		local acc = PlayerData.Account(player)
		if acc then
			return acc
		end
		task.wait(0.5)
	end
	return nil
end

local function giveReward(player, data, who, R)
	R = R or Growth.REFERRAL_REWARD
	local acc = PlayerData.Account(player)
	if acc and R.expBoost then
		acc.expBoostUntil = math.max(acc.expBoostUntil or 0, os.time()) + R.expBoost
		player:SetAttribute("ExpBoostUntil", acc.expBoostUntil)
	end
	for _, pair in ipairs(R.items) do
		if ItemData.items[pair[1]] then
			Api.addItem(data, pair[1], pair[2])
		end
	end
	Api.notify(player, string.format("%s: %s", who, R.text))
	Api.pushState(player)
end

-- 초대한 사람: 쌓인 보상 받기
local function claimPending(player)
	local acc = PlayerData.Account(player)
	local data = Api.getData(player)
	if not (acc and data and refStore) then
		return
	end
	local ok, rec = pcall(function()
		return refStore:GetAsync(tostring(player.UserId))
	end)
	if not ok or type(rec) ~= "table" then
		player:SetAttribute("RefCount", acc.refClaimed or 0)
		return
	end
	local total = math.min(#(rec.ids or {}), Growth.REFERRAL_MAX)
	local claimed = acc.refClaimed or 0
	while claimed < total do
		claimed += 1
		acc.refClaimed = claimed
		giveReward(player, data, string.format("친구 초대 보상 (%d번째 친구)", claimed))
	end
	player:SetAttribute("RefCount", claimed)
	player:SetAttribute("RefPending", math.max(0, #(rec.ids or {}) - claimed))
end

-- 초대받은 친구가 Lv.10 달성
local function onRefereeReached(player, acc, data)
	acc.refDone = true
	giveReward(player, data, "친구 초대 보상 (초대받은 무인)")
	local inviter = acc.referrer
	if not (refStore and type(inviter) == "number") then
		return
	end
	local me = player.UserId
	pcall(function()
		refStore:UpdateAsync(tostring(inviter), function(old)
			old = type(old) == "table" and old or { ids = {} }
			old.ids = old.ids or {}
			for _, id in ipairs(old.ids) do
				if id == me then
					return old -- 이미 적혔다
				end
			end
			if #old.ids < 50 then
				table.insert(old.ids, me)
			end
			return old
		end)
	end)
	pcall(function()
		MessagingService:PublishAsync(TOPIC, inviter)
	end)
	local p = Players:GetPlayerByUserId(inviter)
	if p then
		task.spawn(claimPending, p)
	end
end

pcall(function()
	MessagingService:SubscribeAsync(TOPIC, function(msg)
		local p = Players:GetPlayerByUserId(tonumber(msg.Data) or 0)
		if p then
			task.spawn(claimPending, p)
		end
	end)
end)

-- 친구 동행: 같은 서버 친구 여부 (입장·퇴장 때 다시 계산)
local friendCache = {} -- [player] = { [userId] = true/false }
local function isFriend(a, b)
	friendCache[a] = friendCache[a] or {}
	local c = friendCache[a][b.UserId]
	if c == nil then
		local ok, r = pcall(function()
			return a:IsFriendsWith(b.UserId)
		end)
		c = ok and r or false
		friendCache[a][b.UserId] = c
	end
	return c
end
local function refreshFriends()
	local list = Players:GetPlayers()
	for _, p in ipairs(list) do
		local any = false
		for _, q in ipairs(list) do
			if q ~= p and isFriend(p, q) then
				any = true
				break
			end
		end
		if (p:GetAttribute("FriendBonus") or false) ~= any then
			p:SetAttribute("FriendBonus", any or nil)
			if any then
				Api.notify(p, string.format("친구와 같은 서버에 있습니다: 처치 경험치 +%d%%", math.floor((Growth.FRIEND_EXP - 1) * 100 + 0.5)))
			end
		end
	end
end

local function eventText()
	local names = {}
	for i, r in ipairs(Growth.dailyRegions()) do
		table.insert(names, string.format("%s %s", Growth.BAND_NAMES[i] or "", r.name))
	end
	local t = string.format("오늘의 수련장: %s (처치 경험치 %.1f배 · 금전 %.1f배)", table.concat(names, " · "), Growth.DAILY_EXP, Growth.DAILY_GOLD)
	if Growth.weekend() then
		t ..= string.format(" / 주말 수련 이벤트 진행 중: 모든 처치 경험치 %.1f배", Growth.WEEKEND_EXP)
	end
	local on, at = Growth.launch()
	if on then
		t ..= string.format(" / 출시 기념 이벤트 진행 중: 모든 처치 경험치 %.1f배 (%d일 남음)", Growth.LAUNCH_EXP, math.ceil((at - os.time()) / 86400))
	end
	return t
end

local function onJoin(player)
	-- 초대 링크로 들어왔나
	local launch
	pcall(function()
		local jd = player:GetJoinData()
		launch = jd and jd.LaunchData
	end)
	local acc = waitAccount(player)
	if not acc then
		return
	end
	local now = os.time()
	local isNew = next(acc.chars or {}) == nil and not acc.lastSeen

	-- 초대한 사람 적기 (새 계정만, 자기 자신은 안 됨)
	if isNew and type(launch) == "string" and launch:sub(1, #Growth.INVITE_PREFIX) == Growth.INVITE_PREFIX then
		local inviter = tonumber(launch:sub(#Growth.INVITE_PREFIX + 1))
		if inviter and inviter ~= player.UserId and inviter > 0 then
			acc.referrer = inviter
		end
	end

	-- 복귀 보상
	if acc.lastSeen and now - acc.lastSeen >= Growth.COMEBACK_DAYS * 86400 then
		acc.comebackUntil = now + Growth.COMEBACK_SECONDS
		acc.comebackNotice = math.floor((now - acc.lastSeen) / 86400)
	end
	acc.lastSeen = now
	if (acc.comebackUntil or 0) > now then
		player:SetAttribute("ComebackUntil", acc.comebackUntil)
	end
	player:SetAttribute("RefCount", acc.refClaimed or 0)
	if acc.referrer then
		player:SetAttribute("Referred", true)
	end
	-- 출시 기념: 기간 중에 들어온 계정은 개국공신
	if Growth.launch(now) then
		acc.founder = true
	end
	if acc.founder then
		player:SetAttribute("Founder", true)
		Api.refreshNameTags()
	end
end

-- 캐릭터에 들어갈 때마다 알림 (복귀·이벤트·초대)
local announced = {}
local function announce(player)
	local acc = PlayerData.Account(player)
	if not acc or announced[player] then
		return
	end
	announced[player] = true
	task.delay(5, function()
		if not player.Parent then
			return
		end
		Api.notify(player, eventText())
		if acc.comebackNotice then
			Api.notify(player, string.format("%d일 만의 귀환을 환영합니다! 복귀 보너스: 2시간 동안 처치 경험치 %.1f배", acc.comebackNotice, Growth.COMEBACK_EXP))
			acc.comebackNotice = nil
		end
		if acc.referrer and not acc.refDone then
			Api.notify(player, string.format("친구 초대로 오셨군요! Lv.%d이 되면 나와 초대한 친구 모두 보상을 받습니다.", Growth.REFERRAL_LEVEL))
		end
	end)
end

local function hook(player)
	task.spawn(onJoin, player)
	player.CharacterAdded:Connect(function()
		task.wait(1)
		announce(player)
	end)
	if player.Character then
		task.spawn(announce, player)
	end
	task.defer(refreshFriends)
end
Players.PlayerAdded:Connect(hook)
-- 이 스크립트가 GameServer 준비를 기다리는 동안 먼저 들어온 사람
for _, p in ipairs(Players:GetPlayers()) do
	hook(p)
end
Players.PlayerRemoving:Connect(function(player)
	local acc = PlayerData.Account(player)
	if acc then
		acc.lastSeen = os.time()
	end
	friendCache[player] = nil
	announced[player] = nil
	for _, c in pairs(friendCache) do
		c[player.UserId] = nil
	end
	task.defer(refreshFriends)
end)

-- 20초마다: 초대받은 친구 Lv.10 확인 · 마지막 접속 시각 갱신 / 1분마다: 초대 보상 받기
local tick = 0
while true do
	task.wait(20)
	tick += 1
	for _, player in ipairs(Players:GetPlayers()) do
		local acc = PlayerData.Account(player)
		local data = Api.getData(player)
		if acc then
			acc.lastSeen = os.time()
			if data and acc.referrer and not acc.refDone and (data.level or 0) >= Growth.REFERRAL_LEVEL then
				task.spawn(onRefereeReached, player, acc, data)
			end
			if data and tick % 3 == 0 then
				task.spawn(claimPending, player)
			end
			if data and acc.founder and not acc.launchGift then
				acc.launchGift = true
				giveReward(player, data, string.format("출시 기념 선물 (칭호 〔%s〕 영구)", Growth.FOUNDER_TITLE), Growth.LAUNCH_GIFT)
			end
			if (player:GetAttribute("ComebackUntil") or 0) > 0 and (acc.comebackUntil or 0) <= os.time() then
				player:SetAttribute("ComebackUntil", nil)
			end
		end
	end
end
