-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > Townsfolk
-- 낙양성 광장을 거니는 마을 사람들 (구경거리). 내 화면에만 만들어지고 움직이므로 서버·네트워크 부담이 없다.
-- 플레이어가 성 근처에 오면 만들고, 멀어지면 지운다. 걷다가 멈춰 쉬고, 다시 다른 곳으로 걸어간다.
-- 걸을 때는 도포 아래 신발이 번갈아 앞뒤로 나가며 발을 든다. 밤(DayNight의 workspace 속성 "Night")에는
-- 절반쯤 집으로 들어가 광장이 한산해진다.
-- 최적화: 몸 파트는 몸통에 용접해 몸통·발만 workspace:BulkMoveTo 한 번으로 옮기고(모델 PivotTo 대신),
-- 땅 높이는 1스터드마다, 레이캐스트 제외 목록은 0.5초마다 한 번만 잰다. 멀거나 화면 밖의 사람은 덜 자주 그린다.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NpcLooks = require(ReplicatedStorage:WaitForChild("NpcLooks"))

local player = Players.LocalPlayer

local CENTER = Vector3.new(-38, 0, 2) -- 낙양성 광장 가운데
local AREA = { x0 = -94, x1 = 18, z0 = -38, z1 = 42 } -- 걸어 다니는 범위 (광장 안쪽)
local COUNT = require(game:GetService("ReplicatedStorage"):WaitForChild("Device")).lowFx and 5 or 9 -- 가벼운 그래픽이면 5명
local SPAWN_RANGE = 260 -- 이 안에 오면 만든다
local WALK_SPEED = 4.2
local folder -- 만들어 둔 마을 사람들 (내 화면에만 있다)
local people = {}
local rng = Random.new()

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local ignoreCache, ignoreAt = nil, 0
local function ignoreList()
	local now = os.clock()
	if ignoreCache and now - ignoreAt < 0.5 then
		return ignoreCache
	end
	ignoreAt = now
	local list = { folder }
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	local m = workspace:FindFirstChild("Monsters")
	if m then
		table.insert(list, m)
	end
	ignoreCache = list
	return list
end

-- 그 자리의 땅 높이 (광장 바닥이 아니면 nil: 노점·기둥 위 등)
local function groundAt(x, z)
	rayParams.FilterDescendantsInstances = ignoreList()
	local hit = workspace:Raycast(Vector3.new(x, CENTER.Y + 12, z), Vector3.new(0, -30, 0), rayParams)
	if hit and hit.Position.Y < CENTER.Y + 1.5 then
		return hit.Position.Y
	end
	return nil
end

-- a에서 b까지 허리 높이로 막힌 것이 없는가
local function clearPath(a, b)
	rayParams.FilterDescendantsInstances = ignoreList()
	local from = a + Vector3.new(0, 2.5, 0)
	local dir = (b + Vector3.new(0, 2.5, 0)) - from
	return workspace:Raycast(from, dir, rayParams) == nil
end

local function pickTarget(from)
	for _ = 1, 12 do
		local x = rng:NextNumber(AREA.x0, AREA.x1)
		local z = rng:NextNumber(AREA.z0, AREA.z1)
		local y = groundAt(x, z)
		if y then
			local p = Vector3.new(x, y, z)
			if (p - from).Magnitude > 8 and clearPath(from, p) then
				return p
			end
		end
	end
	return nil
end

local function spawnAll()
	folder = Instance.new("Folder")
	folder.Name = "Townsfolk"
	folder.Parent = workspace
	for i = 1, COUNT do
		local pos
		for _ = 1, 20 do
			local x, z = rng:NextNumber(AREA.x0, AREA.x1), rng:NextNumber(AREA.z0, AREA.z1)
			local y = groundAt(x, z)
			if y then
				pos = Vector3.new(x, y, z)
				break
			end
		end
		if pos then
			local model = Instance.new("Model")
			model.Name = "Villager" .. i
			local yaw = rng:NextNumber(0, math.pi * 2)
			local base = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
			NpcLooks.build(model, base, NpcLooks.villager(rng), "stand")
			for _, p in ipairs(model:GetDescendants()) do
				if p:IsA("BasePart") then
					p.CanCollide = false -- 내 캐릭터를 밀지 않게
					p.CanQuery = false
				end
			end
			model.WorldPivot = base
			model.Parent = folder
			-- 신발·발목: 걸을 때 번갈아 움직인다 (몸 기준 위치를 기억)
			-- 몸 파트는 몸통 하나에 용접해 몸통만 옮긴다 (예전에는 한 사람 30여 개 파트를 매 프레임 하나하나 옮겼다)
			local feet, body = {}, {}
			local torso = model:FindFirstChild("Torso")
			for _, p in ipairs(model:GetChildren()) do
				if p:IsA("BasePart") then
					local off = base:ToObjectSpace(p.CFrame)
					if p.Name == "Shoe" or p.Name == "Ankle" then
						table.insert(feet, { part = p, off = off, side = off.X < 0 and -1 or 1 })
					elseif torso and p ~= torso then
						local w = Instance.new("WeldConstraint")
						w.Part0 = torso
						w.Part1 = p
						w.Parent = p
						p.Anchored = false
						p.Massless = true
					else
						table.insert(body, { part = p, off = off }) -- 몸 기준 위치 (BulkMoveTo용)
					end
				end
			end
			table.insert(people, {
				feet = feet,
				body = body,
				homeAtNight = i > math.ceil(COUNT / 2),
				model = model,
				pos = pos,
				yaw = yaw,
				target = nil,
				waitUntil = os.clock() + rng:NextNumber(0, 4),
				phase = rng:NextNumber(0, 10),
			})
		end
	end
end

local function despawnAll()
	if folder then
		folder:Destroy()
	end
	folder = nil
	people = {}
	ignoreCache = nil
end

local function angleTo(a, b)
	local d = (b - a + math.pi) % (math.pi * 2) - math.pi
	return d
end

RunService.Heartbeat:Connect(function(dt)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local near = root and (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(CENTER.X, 0, CENTER.Z)).Magnitude < SPAWN_RANGE
	if near and not folder then
		spawnAll()
	elseif not near and folder then
		despawnAll()
	end
	if not folder then
		return
	end
	local now = os.clock()
	local night = (workspace:GetAttribute("Night") or 0) > 0.6
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position or Vector3.zero
	local camLook = cam and cam.CFrame.LookVector or Vector3.zAxis
	local moveParts, moveCFrames = {}, {}
	for _, v in ipairs(people) do
		-- 밤에는 절반이 집에 들어간다 (보이지 않게 치웠다가 아침에 다시)
		local away = night and v.homeAtNight
		if away ~= (v.model.Parent == nil) then
			v.model.Parent = (not away) and folder or nil
		end
		if away then
			continue
		end
		-- 카메라에서 130 넘게 먼 사람은 걷기 계산도 멈춘다 (마을 밖 사냥터에서 보이지도 않는데 계속 걷던 것)
		if (v.pos - camPos).Magnitude > 130 then
			continue
		end
		local walking = false
		if v.target then
			local to = Vector3.new(v.target.X - v.pos.X, 0, v.target.Z - v.pos.Z)
			local dist = to.Magnitude
			-- 앞을 플레이어가 막고 있으면 잠깐 선다
			local blocked = root and (root.Position - v.pos).Magnitude < 3.2
			if dist < 0.6 then
				v.target = nil
				v.waitUntil = now + rng:NextNumber(2, 7)
			elseif not blocked then
				local wantYaw = math.atan2(-to.X, -to.Z)
				v.yaw += angleTo(v.yaw, wantYaw) * math.min(1, dt * 5)
				-- 출발할 때는 천천히 속도를 올리고, 도착 직전에는 늦춘다
				local pace = (0.35 + 0.65 * (v.amt or 0)) * math.clamp(dist / 1.5, 0.4, 1)
				local step = math.min(dist, WALK_SPEED * pace * dt)
				local nextPos = v.pos + to.Unit * step
				-- 땅 높이는 1스터드 걸을 때마다 한 번만 잰다 (광장 바닥은 평평하다)
				local y = v.gy
				if not v.gyAt or (nextPos - v.gyAt).Magnitude > 1 then
					y = groundAt(nextPos.X, nextPos.Z)
					v.gy, v.gyAt = y, nextPos
				end
				if y then
					v.pos = Vector3.new(nextPos.X, y, nextPos.Z)
					walking = true
				else
					v.target = nil -- 바닥이 끊기면 다른 곳으로
					v.gyAt = nil
				end
			end
		elseif now >= v.waitUntil then
			v.target = pickTarget(v.pos)
			v.waitUntil = now + 3
		end
		-- 걸음 섞기: 걷기 시작·멈춤이 뚝 끊기지 않게 0~1로 서서히 바뀐다
		v.amt = (v.amt or 0) + ((walking and 1 or 0) - (v.amt or 0)) * math.min(1, dt * 6)
		local amt = v.amt
		-- 걸을 때 몸이 살짝 오르내리고 좌우로 흔들린다. 서 있을 때는 숨쉬듯 아주 조금
		local t = now * 7 + v.phase
		local bob = math.abs(math.sin(t)) * 0.12 * amt + math.sin(now * 1.6 + v.phase) * 0.025 * (1 - amt)
		local sway = math.sin(t) * math.rad(3) * amt
		-- 그리는 횟수: 가까우면 매 프레임, 40 넘으면 1초에 30번, 90 넘으면 10번, 화면 밖이면 5번 (걷기 위치 계산은 매 프레임)
		if now < (v.drawAt or 0) then
			continue
		end
		local camDist = (v.pos - camPos).Magnitude
		local onScreen = camDist < 10 or (v.pos - camPos):Dot(camLook) > 0
		v.drawAt = now + (not onScreen and 0.2 or camDist > 90 and 0.1 or camDist > 40 and 1 / 30 or 0)
		local body = CFrame.new(v.pos + Vector3.new(0, bob, 0)) * CFrame.Angles(0, v.yaw, 0) * CFrame.Angles(0, 0, sway)
		for _, b in ipairs(v.body) do
			table.insert(moveParts, b.part)
			table.insert(moveCFrames, body * b.off)
		end
		-- 발: 한쪽이 앞으로 나갈 때 다른 쪽은 뒤로, 앞으로 나가는 발은 살짝 든다 (몸이 오르내린 만큼은 빼서 땅에 붙인다)
		local ground = CFrame.new(v.pos) * CFrame.Angles(0, v.yaw, 0)
		for _, f in ipairs(v.feet) do
			if amt > 0.02 then
				local w = math.sin(t) * f.side * amt
				local lift = math.max(0, -math.cos(t) * f.side) * 0.22 * amt
				table.insert(moveParts, f.part)
				table.insert(moveCFrames, ground * CFrame.new(0, lift, -w * 0.5) * f.off)
			else
				table.insert(moveParts, f.part)
				table.insert(moveCFrames, ground * f.off)
			end
		end
	end
	if #moveParts > 0 then
		workspace:BulkMoveTo(moveParts, moveCFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
