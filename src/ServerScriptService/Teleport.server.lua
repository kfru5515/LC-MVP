-- Script | 위치: ServerScriptService > Teleport
-- 순간이동 주문서·귀환 주문서 (ItemData scroll_teleport / scroll_return, use.teleport)
--   순간이동 주문서를 쓰면 가 본 지역 목록 창이 열리고, 고르면 3초 동안 시전한 뒤 그 지역 앞에 도착한다.
--   귀환 주문서는 바로 낙양성으로 시전한다.
--   시전 중에 맞거나, 3스터드 넘게 움직이거나, 죽으면 끊기고 주문서는 남는다. 도착해야 1장 소모.
--   최근 8초 안에 피해를 받았으면 시전을 시작할 수 없다 (싸움·PK 도중 달아나기 막기).
--   지역 가까이(70스터드) 지나가면 그 지역을 「발견」한다 (data.stations[id] = true, 저장됨). 낙양은 처음부터 안다.
--   도착 지점은 WorldMap.stationPos(지역): 마을·산문 앞 길목.
--   내 문파가 점령한 본거지로는 주문서 없이(소모 없이) 순간이동할 수 있다 (목록에 旗 무료).
-- 원격: TeleportOpen (S→C 목록), TeleportPick (C→S 지역 id), TeleportCast (S→C 시전 시작/끊김),
--       TeleportArrive (S→C 도착 이름, false = 끊김)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local WorldMap = require(ReplicatedStorage:WaitForChild("WorldMap"))
local Api = require(script.Parent:WaitForChild("ServerApi")).waitReady()

local CAST_TIME = 3
local MOVE_CANCEL = 3
local HURT_LOCK = 8
local DISCOVER_RANGE = 70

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
local openRemote = remote("TeleportOpen")
local pickRemote = remote("TeleportPick")
local castRemote = remote("TeleportCast")
local arriveRemote = remote("TeleportArrive")

---------------------------------------------------------------------
-- 도착 지점: { id, name, level, at(땅 위), face(바라볼 방향) }
---------------------------------------------------------------------
local places, byId = {}, {}
for _, r in ipairs(WorldMap.regions) do
	if not r.noStation then
		local p = WorldMap.stationPos(r)
		local toTown = Vector3.new(-p.X, 0, -p.Z)
		local face = toTown.Magnitude > 1 and toTown.Unit or Vector3.new(0, 0, 1)
		local place = { id = r.id, name = r.name, level = r.level, base = p, face = face, region = r }
		table.insert(places, place)
		byId[r.id] = place
	end
end

-- 땅 높이는 처음 쓸 때 잰다 (지형·바닥 파트 위)
local function landing(place)
	if place.at then
		return place.at
	end
	local hit = workspace:Raycast(place.base + Vector3.new(0, 200, 0), Vector3.new(0, -400, 0))
	place.at = Vector3.new(place.base.X, hit and hit.Position.Y or place.base.Y, place.base.Z)
	return place.at
end

local function rootOf(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return root, hum, char
	end
	return nil
end

local function known(data)
	data.stations = data.stations or {}
	data.stations.luoyang = true
	return data.stations
end

local function stackOf(data, itemId)
	for _, it in ipairs(data.inventory) do
		if it.id == itemId and (it.count or 1) > 0 then
			return it
		end
	end
	return nil
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- 내 문파가 점령한 본거지인가 (주문서 없이 이동)
local function ownHq(data, placeId)
	local st = ReplicatedStorage:FindFirstChild("HqState")
	local r = byId[placeId] and byId[placeId].region
	return data.clan ~= nil and r ~= nil and r.hq ~= nil and st ~= nil and st:GetAttribute(placeId .. "_owner") == data.clan
end

local function buildView(data, root)
	local k = known(data)
	local list = {}
	for _, p in ipairs(places) do
		table.insert(list, {
			id = p.id,
			name = p.name,
			level = p.level,
			free = ownHq(data, p.id),
			known = k[p.id] == true or ownHq(data, p.id), -- 점령한 본거지는 가 본 적 없어도 간다
			dist = math.floor((flat(p.base) - flat(root.Position)).Magnitude),
		})
	end
	table.sort(list, function(a, b)
		if a.known ~= b.known then
			return a.known
		end
		return a.dist < b.dist
	end)
	local stack = stackOf(data, "scroll_teleport")
	return { list = list, scrolls = stack and (stack.count or 1) or 0 }
end

---------------------------------------------------------------------
-- 최근 피해 (시전 막기·끊기)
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

---------------------------------------------------------------------
-- 시전
---------------------------------------------------------------------
local casting = {} -- [player] = true

-- 발밑 마법진 (다른 사람에게도 보인다)
local function castCircle(root, hipDrop, color)
	local p = Instance.new("Part")
	p.Name = "TeleportCircle"
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(0.12, 7, 7)
	p.CFrame = CFrame.new(root.Position - Vector3.new(0, hipDrop, 0)) * CFrame.Angles(0, 0, math.rad(90))
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.45
	p.Parent = workspace
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 12
	light.Brightness = 1.5
	light.Parent = p
	return p
end

local function startCast(player, data, placeId, itemId)
	if casting[player] then
		return
	end
	local root, hum, char = rootOf(player)
	local dest = byId[placeId]
	if not (root and dest) then
		return
	end
	local def = itemId == "scroll_return" and "귀환" or "순간이동"
	if itemId and not stackOf(data, itemId) then
		Api.notify(player, def .. " 주문서가 없습니다.")
		return
	end
	if lastHurt[player] and os.clock() - lastHurt[player] < HURT_LOCK then
		Api.notify(player, "싸우는 중에는 주문서를 쓸 수 없습니다.")
		return
	end
	if Api.dismount then
		Api.dismount(player)
	end
	casting[player] = true
	local started = os.clock()
	local startPos = root.Position
	local color = itemId == "scroll_return" and Color3.fromRGB(255, 196, 90) or Color3.fromRGB(110, 190, 255)
	local circle = castCircle(root, hum.HipHeight + root.Size.Y / 2 - 0.1, color)
	castRemote:FireClient(player, { name = dest.name, time = CAST_TIME, kind = def })

	local reason = nil
	while os.clock() - started < CAST_TIME do
		task.wait(0.1)
		local r2, h2 = rootOf(player)
		if not r2 or player.Character ~= char then
			reason = "죽거나 사라져"
			break
		end
		if lastHurt[player] and lastHurt[player] > started then
			reason = "공격을 받아"
			break
		end
		if (flat(r2.Position) - flat(startPos)).Magnitude > MOVE_CANCEL then
			reason = "움직여서"
			break
		end
		circle.CFrame = circle.CFrame * CFrame.Angles(math.rad(8), 0, 0)
		circle.Transparency = 0.45 - 0.25 * ((os.clock() - started) / CAST_TIME)
	end
	circle:Destroy()

	if reason then
		casting[player] = nil
		castRemote:FireClient(player, false)
		Api.notify(player, def .. "이(가) " .. reason .. " 끊겼습니다.")
		return
	end

	-- 주문서 1장 소모 (시전 중 버렸을 수도 있으니 다시 찾는다). itemId가 없으면 무료 (점령 본거지)
	if itemId then
		local stack = stackOf(data, itemId)
		if not stack then
			casting[player] = nil
			castRemote:FireClient(player, false)
			return
		end
		stack.count = (stack.count or 1) - 1
		if stack.count <= 0 then
			Api.removeItem(data, stack.uid)
		end
		Api.pushState(player)
	end

	local at = landing(dest)
	pcall(function()
		player:RequestStreamAroundAsync(at, 5)
	end)
	local r3 = rootOf(player)
	if r3 then
		local flash = castCircle(r3, hum.HipHeight + r3.Size.Y / 2 - 0.1, color)
		flash.Transparency = 0.2
		Debris:AddItem(flash, 0.4)
		char:PivotTo(CFrame.lookAt(at, at + dest.face) + Vector3.new(0, hum.HipHeight + r3.Size.Y / 2 + 0.5, 0))
		Api.notify(player, string.format("%s에 도착했습니다.", dest.name))
		arriveRemote:FireClient(player, dest.name)
	end
	task.wait(0.5)
	casting[player] = nil
end

-- GameServer.useConsumable → 여기 (주문서를 인벤토리·단축창에서 썼을 때)
Api.teleportUse = function(player, data, itemId)
	local def = require(ReplicatedStorage:WaitForChild("ItemData")).items[itemId]
	local target = def and def.use and def.use.teleport
	if not target then
		return false
	end
	if casting[player] then
		return false
	end
	if type(target) == "string" then
		task.spawn(startCast, player, data, target, itemId)
	else
		local root = rootOf(player)
		if root then
			openRemote:FireClient(player, buildView(data, root))
		end
	end
	return false -- 소모는 도착할 때
end

pickRemote.OnServerEvent:Connect(function(player, id)
	if type(id) ~= "string" or not byId[id] then
		return
	end
	local data = Api.getData(player)
	if not data then
		return
	end
	if not known(data)[id] and not ownHq(data, id) then
		Api.notify(player, "아직 가 보지 않은 지역입니다.")
		return
	end
	startCast(player, data, id, (not ownHq(data, id)) and "scroll_teleport" or nil)
end)

-- 지도의 「旗 본거지로」 버튼: 점령 본거지가 있는 문파원은 주문서 없이도 목록을 연다 (무료 칸만 이동 가능)
local openRequest = remote("TeleportOpenRequest")
local lastOpen = {}
openRequest.OnServerEvent:Connect(function(player)
	local now = os.clock()
	if lastOpen[player] and now - lastOpen[player] < 0.5 then
		return
	end
	lastOpen[player] = now
	local data = Api.getData(player)
	local root = rootOf(player)
	if not (data and root) then
		return
	end
	for _, p in ipairs(places) do
		if ownHq(data, p.id) then
			openRemote:FireClient(player, buildView(data, root))
			return
		end
	end
	Api.notify(player, "점령한 본거지가 없습니다.")
end)

Players.PlayerRemoving:Connect(function(p)
	lastHurt[p] = nil
	lastOpen[p] = nil
	casting[p] = nil
end)

---------------------------------------------------------------------
-- 발견: 지역 가까이 지나가면 목록에 오른다
---------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(1)
		for _, player in ipairs(Players:GetPlayers()) do
			local data = Api.getData(player)
			local root = data and rootOf(player)
			if root then
				local k = known(data)
				local here = flat(root.Position)
				for _, p in ipairs(places) do
					if not k[p.id] then
						local d = math.min((flat(p.base) - here).Magnitude, (flat(p.region.pos) - here).Magnitude)
						if d <= DISCOVER_RANGE then
							k[p.id] = true
							Api.notify(player, string.format("지역 발견: %s — 이제 순간이동 주문서로 올 수 있습니다.", p.name))
						end
					end
				end
			end
		end
	end
end)
