-- Script | 위치: ServerScriptService > Party
-- 파티(동행): 최대 5명이 한 무리가 되어 함께 사냥한다.
--   초대  : 파티장(또는 파티가 없는 사람)이 다른 무인을 초대 → 상대가 30초 안에 수락하면 들어온다
--   나가기: 아무 때나. 파티장이 나가면 다음 사람이 파티장, 한 명만 남으면 흩어진다
--   추방  : 파티장만
-- 다른 스크립트는 플레이어 속성으로 파티를 안다 (따로 모듈을 부르지 않아도 되게):
--   "PartyId"     = 같은 문자열이면 같은 파티 (없으면 nil)
--   "PartyLeader" = 파티장이면 true
-- GameServer가 쓰는 곳: 파티원끼리는 서로 공격할 수 없다(PK 보호), 근처 파티원은 처치 경험치를 나눠 받는다.
-- 리모트 (ReplicatedStorage.Remotes):
--   PartyInvite  C -> S (대상 UserId)
--   PartyRespond C -> S (초대한 사람 UserId, 수락 true/false)
--   PartyLeave   C -> S ()
--   PartyKick    C -> S (대상 UserId)
--   PartyEvent   S -> C ({ kind = "invite", from = UserId, name = 이름, expires = 서버시각 })

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Api = require(script.Parent:WaitForChild("ServerApi"))

local MAX_MEMBERS = 5
local INVITE_SECONDS = 30

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remote(name)
	local r = remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r
end
local inviteRemote = remote("PartyInvite")
local respondRemote = remote("PartyRespond")
local leaveRemote = remote("PartyLeave")
local kickRemote = remote("PartyKick")
local eventRemote = remote("PartyEvent")

local parties = {} -- [id] = { leader = Player, members = { Player, ... } }
local partyOf = {} -- [Player] = id
local invites = {} -- [대상 Player] = { [초대한 사람 UserId] = 만료 os.clock() }
local lastAction = {} -- [Player] = os.clock() (연타 막기)
local nextId = 0

local function notify(player, text)
	if Api.ready and Api.notify then
		Api.notify(player, text)
	end
end

local function throttled(player)
	local now = os.clock()
	if (lastAction[player] or 0) + 0.4 > now then
		return true
	end
	lastAction[player] = now
	return false
end

-- 속성 다시 쓰기 (클라이언트 파티 창·이름표·GameServer가 읽는다)
local function sync(id)
	local p = parties[id]
	if not p then
		return
	end
	for _, m in ipairs(p.members) do
		m:SetAttribute("PartyId", id)
		m:SetAttribute("PartyLeader", m == p.leader or nil)
	end
end

local function tellAll(id, text, except)
	local p = parties[id]
	if p then
		for _, m in ipairs(p.members) do
			if m ~= except then
				notify(m, text)
			end
		end
	end
end

local function removeMember(player, reason)
	local id = partyOf[player]
	local p = id and parties[id]
	partyOf[player] = nil
	if player.Parent then
		player:SetAttribute("PartyId", nil)
		player:SetAttribute("PartyLeader", nil)
	end
	if not p then
		return
	end
	local idx = table.find(p.members, player)
	if idx then
		table.remove(p.members, idx)
	end
	if reason then
		tellAll(id, reason)
	end
	if #p.members <= 1 then
		-- 혼자 남으면 흩어진다
		for _, m in ipairs(p.members) do
			partyOf[m] = nil
			m:SetAttribute("PartyId", nil)
			m:SetAttribute("PartyLeader", nil)
			notify(m, "파티원이 모두 떠나 파티가 흩어졌습니다.")
		end
		parties[id] = nil
		return
	end
	if p.leader == player then
		p.leader = p.members[1]
		tellAll(id, p.leader.DisplayName .. "님이 새 파티장입니다.")
	end
	sync(id)
end

local function addMember(id, player)
	local p = parties[id]
	table.insert(p.members, player)
	partyOf[player] = id
	sync(id)
end

inviteRemote.OnServerEvent:Connect(function(player, targetId)
	if throttled(player) or typeof(targetId) ~= "number" then
		return
	end
	local target = Players:GetPlayerByUserId(targetId)
	if not target or target == player then
		return
	end
	if not (Api.ready and Api.getData(player) and Api.getData(target)) then
		notify(player, "캐릭터를 고른 무인만 초대할 수 있습니다.")
		return
	end
	local id = partyOf[player]
	if id and parties[id].leader ~= player then
		notify(player, "파티장만 초대할 수 있습니다.")
		return
	end
	if partyOf[target] then
		notify(player, target.DisplayName .. "님은 이미 다른 파티에 있습니다.")
		return
	end
	if id and #parties[id].members >= MAX_MEMBERS then
		notify(player, "파티는 " .. MAX_MEMBERS .. "명까지입니다.")
		return
	end
	invites[target] = invites[target] or {}
	local expires = os.clock() + INVITE_SECONDS
	invites[target][player.UserId] = expires
	eventRemote:FireClient(target, { kind = "invite", from = player.UserId, name = player.DisplayName, seconds = INVITE_SECONDS })
	notify(player, target.DisplayName .. "님에게 파티 초대를 보냈습니다.")
end)

respondRemote.OnServerEvent:Connect(function(player, inviterId, accept)
	if typeof(inviterId) ~= "number" then
		return
	end
	local list = invites[player]
	local expires = list and list[inviterId]
	if list then
		list[inviterId] = nil
	end
	local inviter = Players:GetPlayerByUserId(inviterId)
	if not expires or os.clock() > expires or not inviter then
		notify(player, "초대가 이미 끝났습니다.")
		return
	end
	if accept ~= true then
		notify(inviter, player.DisplayName .. "님이 파티 초대를 거절했습니다.")
		return
	end
	if partyOf[player] then
		notify(player, "먼저 지금 파티에서 나가야 합니다.")
		return
	end
	local id = partyOf[inviter]
	if id and parties[id].leader ~= inviter then
		notify(player, "초대한 사람이 더 이상 파티장이 아닙니다.")
		return
	end
	if not id then
		nextId += 1
		id = "P" .. nextId
		parties[id] = { leader = inviter, members = {} }
		addMember(id, inviter)
	end
	if #parties[id].members >= MAX_MEMBERS then
		notify(player, "파티가 가득 찼습니다.")
		return
	end
	addMember(id, player)
	invites[player] = nil
	tellAll(id, player.DisplayName .. "님이 파티에 들어왔습니다. (" .. #parties[id].members .. "/" .. MAX_MEMBERS .. ")")
end)

leaveRemote.OnServerEvent:Connect(function(player)
	if throttled(player) or not partyOf[player] then
		return
	end
	removeMember(player, player.DisplayName .. "님이 파티를 떠났습니다.") -- 남은 사람에게 알린다 (나간 본인은 이미 빠졌다)
	notify(player, "파티에서 나왔습니다.")
end)

kickRemote.OnServerEvent:Connect(function(player, targetId)
	if throttled(player) or typeof(targetId) ~= "number" then
		return
	end
	local id = partyOf[player]
	local target = Players:GetPlayerByUserId(targetId)
	if not id or parties[id].leader ~= player or not target or partyOf[target] ~= id or target == player then
		return
	end
	notify(target, "파티에서 내보내졌습니다.")
	removeMember(target, target.DisplayName .. "님을 파티에서 내보냈습니다.")
end)

Players.PlayerRemoving:Connect(function(player)
	if partyOf[player] then
		removeMember(player, player.DisplayName .. "님이 접속을 끊어 파티에서 빠졌습니다.")
	end
	invites[player] = nil
	lastAction[player] = nil
end)

-- 개발·시험용: Studio에서 가짜 무인(임시 플레이어)을 파티에 넣고 뺄 때 쓴다 (ServerStorage.PartyDebug). 실서버에는 없다
if game:GetService("RunService"):IsStudio() then
	local bf = Instance.new("BindableFunction")
	bf.Name = "PartyDebug"
	bf.OnInvoke = function(op, a, b)
		if op == "join" then -- a, b = Player (a가 파티장)
			local id = partyOf[a]
			if not id then
				nextId += 1
				id = "P" .. nextId
				parties[id] = { leader = a, members = {} }
				addMember(id, a)
			end
			if typeof(b) == "Instance" and b:IsA("Player") then
				if not partyOf[b] then
					addMember(id, b)
				end
			elseif typeof(b) == "Instance" then
				b:SetAttribute("PartyId", id) -- 임시 무인(가짜 캐릭터 Model)은 속성만
			end
			return id
		elseif op == "leave" then
			removeMember(a)
			return true
		end
	end
	bf.Parent = game:GetService("ServerStorage")
end
