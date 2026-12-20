-- Script | 위치: ServerScriptService > Stations
-- 역참(驛站) 이동: 마을·문파 앞 역참(workspace.World.Stations)에서 E → 가 본 역참 목록 → 골드를 내고 그곳 역참으로 이동.
--   역참에 24스터드 안으로 다가가면 그 역참을 「발견」한다 (data.stations[id] = true, 저장됨). 낙양은 처음부터 안다.
--   요금 = 10 + 거리 × 0.04 골드 (낙양 → 소주 약 80골드). 같은 역참·가 보지 않은 역참으로는 못 간다.
--   최근 8초 안에 피해를 받았으면 이동할 수 없다 (싸움·PK 도중 달아나기 막기).
-- 원격: StationOpen (S→C 목록), StationTravel (C→S 역참 id), StationArrive (S→C 도착, 화면 밝히기)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldMap = require(ReplicatedStorage:WaitForChild("WorldMap"))
local Api = require(script.Parent:WaitForChild("ServerApi")).waitReady()

local DISCOVER_RANGE = 24
local USE_RANGE = 16
local HURT_LOCK = 8
local COST_BASE, COST_PER_STUD = 10, 0.04

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remote(name)
	local r = remotes:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotes
	end
	return r
end
local openRemote = remote("StationOpen")
local travelRemote = remote("StationTravel")
local arriveRemote = remote("StationArrive")

---------------------------------------------------------------------
-- 역참 목록: { id, name, level, pos(바닥 가운데), front(바깥쪽 방향), post }
---------------------------------------------------------------------
local stations, byId = {}, {}
local folder = workspace:WaitForChild("World", 60)
folder = folder and folder:WaitForChild("Stations", 60)
if not folder then
	warn("[Stations] workspace.World.Stations 가 없습니다")
	return
end
for _, m in ipairs(folder:GetChildren()) do
	local post = m:FindFirstChild("StationPrompt")
	local base = m:FindFirstChild("Base")
	local id = post and post:GetAttribute("StationId")
	local r = id and WorldMap.byId[id]
	if r and base then
		local s = {
			id = id,
			name = r.name,
			level = r.level,
			pos = base.Position + Vector3.new(0, base.Size.Y / 2, 0),
			front = post.CFrame.LookVector, -- 마을 쪽(역참 앞)
			post = post,
		}
		table.insert(stations, s)
		byId[id] = s
	end
end

local function costTo(from, to)
	local d = (Vector3.new(from.X, 0, from.Z) - Vector3.new(to.X, 0, to.Z)).Magnitude
	return math.floor(COST_BASE + d * COST_PER_STUD), d
end

local function rootOf(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return root
	end
	return nil
end

local function nearestStation(pos, range)
	local best, bd = nil, range
	for _, s in ipairs(stations) do
		local d = (s.pos - pos).Magnitude
		if d <= bd then
			best, bd = s, d
		end
	end
	return best
end

local function known(data)
	data.stations = data.stations or {}
	data.stations.luoyang = true
	return data.stations
end

local function buildView(player, data, here)
	local k = known(data)
	local list = {}
	for _, s in ipairs(stations) do
		local cost, dist = costTo(here.pos, s.pos)
		table.insert(list, {
			id = s.id,
			name = s.name,
			level = s.level,
			known = k[s.id] == true,
			here = s.id == here.id,
			cost = cost,
			dist = math.floor(dist),
		})
	end
	table.sort(list, function(a, b)
		if a.known ~= b.known then
			return a.known
		end
		return a.dist < b.dist
	end)
	return { here = here.id, hereName = here.name, gold = data.gold or 0, list = list }
end

---------------------------------------------------------------------
-- 최근 피해 (이동 막기)
---------------------------------------------------------------------
local lastHurt = {}
local function watchCharacter(player, char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then
		return
	end
	local last = hum.Health
	hum.HealthChanged:Connect(function(h)
		if h < last - 0.5 then
			lastHurt[player] = os.clock()
		end
		last = h
	end)
end
local function onPlayer(player)
	player.CharacterAdded:Connect(function(c)
		watchCharacter(player, c)
	end)
	if player.Character then
		task.spawn(watchCharacter, player, player.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in ipairs(Players:GetPlayers()) do
	onPlayer(p)
end
Players.PlayerRemoving:Connect(function(p)
	lastHurt[p] = nil
end)

---------------------------------------------------------------------
-- 역참 이용 (E)
---------------------------------------------------------------------
for _, s in ipairs(stations) do
	local pp = s.post:FindFirstChildOfClass("ProximityPrompt")
	if pp then
		pp.KeyboardKeyCode = Enum.KeyCode.E
		pp.HoldDuration = 0
		pp.MaxActivationDistance = 10
		pp.Triggered:Connect(function(player)
			local data = Api.getData(player)
			if not data then
				return
			end
			local k = known(data)
			if not k[s.id] then
				k[s.id] = true
			end
			openRemote:FireClient(player, buildView(player, data, s))
		end)
	end
end

local busy = {}
travelRemote.OnServerEvent:Connect(function(player, id)
	if type(id) ~= "string" or busy[player] then
		return
	end
	local data = Api.getData(player)
	local root = rootOf(player)
	local dest = byId[id]
	if not (data and root and dest) then
		return
	end
	local function deny(msg)
		if msg then
			Api.notify(player, msg)
		end
		arriveRemote:FireClient(player, false) -- 어두워진 화면을 바로 밝힌다
	end
	local here = nearestStation(root.Position, USE_RANGE)
	if not here then
		return deny("역참 가까이에서만 이동할 수 있습니다.")
	end
	if here.id == dest.id then
		return deny()
	end
	if not known(data)[dest.id] then
		return deny("아직 가 보지 않은 역참입니다.")
	end
	if lastHurt[player] and os.clock() - lastHurt[player] < HURT_LOCK then
		return deny("싸우는 중에는 역참을 이용할 수 없습니다.")
	end
	local cost = costTo(here.pos, dest.pos)
	if (data.gold or 0) < cost then
		return deny(string.format("골드가 부족합니다 (%d 골드 필요).", cost))
	end
	busy[player] = true
	data.gold -= cost
	Api.pushState(player)
	-- 역참 앞 7스터드, 마을 쪽을 보고 선다
	local at = dest.pos + dest.front * 7
	pcall(function()
		player:RequestStreamAroundAsync(at, 5)
	end)
	task.wait(0.35) -- 클라이언트 화면이 어두워지는 동안
	local char = player.Character
	if char and rootOf(player) then
		char:PivotTo(CFrame.lookAt(at, at + dest.front) + Vector3.new(0, 3.2, 0))
		Api.notify(player, string.format("%s 역참에 도착했습니다. (-%d 골드)", dest.name, cost))
	end
	arriveRemote:FireClient(player, dest.name)
	task.wait(1)
	busy[player] = nil
end)
Players.PlayerRemoving:Connect(function(p)
	busy[p] = nil
end)

---------------------------------------------------------------------
-- 발견: 역참 가까이 지나가면 목록에 오른다
---------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(1)
		for _, player in ipairs(Players:GetPlayers()) do
			local data = Api.getData(player)
			local root = data and rootOf(player)
			if root then
				local s = nearestStation(root.Position, DISCOVER_RANGE)
				local k = known(data)
				if s and not k[s.id] then
					k[s.id] = true
					Api.notify(player, string.format("역참 발견: %s — 이제 다른 역참에서 이곳으로 올 수 있습니다.", s.name))
				end
			end
		end
	end
end)
