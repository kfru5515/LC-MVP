-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > NpcIdle
-- 마을 NPC·장문인(workspace.NPCs)을 살아 있는 것처럼: 천천히 숨쉬고(가슴이 펴졌다 오므라듦), 좌우로 무게를 옮기며,
-- 가까이 온 플레이어 쪽으로 고개를 돌린다.
-- 속성 Roam(반경)이 있는 NPC(마을 밖)는 제자리 둘레를 천천히 거닌다: 몇 초 서 있다가 가까운 곳으로 걸어가고(다리를 번갈아 내딛음),
--   가끔 제자리로 돌아와 원래 방향을 본다. 벽·물·낭떠러지 쪽으로는 가지 않는다. 서버 자리는 그대로라 대화·상점 거리는 같다.
-- NPC 파트는 서버에서 고정(Anchored)되어 있으므로 내 화면에서만 CFrame을 바꾼다 (서버·다른 플레이어에 영향 없음).
-- 최적화: 한 프레임에 움직일 파트를 모아 workspace:BulkMoveTo로 한 번에 옮긴다 (파트마다 CFrame을 넣는 것보다 훨씬 싸다).
-- 카메라에서 20 안은 매 프레임, FAR_RANGE 안은 1초에 30번, 그보다 멀면 15번, 화면 밖이면 4번만 갱신한다
-- (숨쉬기·고개 돌리기는 느린 동작이라 티가 나지 않는다).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local folder = workspace:WaitForChild("NPCs", 30)
if not folder then
	return
end

local ANIM_RANGE = require(game:GetService("ReplicatedStorage"):WaitForChild("Device")).lowFx and 50 or 70 -- 카메라에서 이 거리 안의 NPC만 움직인다 (가벼운 그래픽이면 50)
local LOOK_RANGE = 16 -- 플레이어가 이 안에 오면 고개를 돌린다
local FAR_RANGE = 35 -- 이보다 멀면 덜 자주 갱신
local FAR_INTERVAL = 1 / 15
local MAX_YAW = math.rad(55)
local MAX_PITCH = math.rad(12)
-- 머리보다 아래로 늘어져도 머리와 함께 돌아야 하는 부위
local HEAD_EXTRA = {
	Beard = true, BeardTip = true, Moustache = true, Sideburn = true, Jaw = true,
	LongHair = true, LongHairEnd = true, HairBack = true, HoodBack = true,
	HatTail = true, BandTail = true, Ribbon = true, Hood = true, HoodBand = true,
}

local states = setmetatable({}, { __mode = "k" })

-- 거닐 곳 고르기: 제자리 반경 안, 가는 길에 벽이 없고 발밑 땅 높이가 비슷한 곳
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local function pickStroll(s, model)
	local home = s.hip
	rayParams.FilterDescendantsInstances = { model.Parent, player.Character }
	for _ = 1, 4 do
		local goHome = math.random() < 0.3
		local a = math.random() * math.pi * 2
		local d = s.roam * (0.4 + math.random() * 0.6)
		local target = goHome and Vector3.zero or Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		local from = home + s.off + Vector3.new(0, 0.5, 0)
		local to = home + target + Vector3.new(0, 0.5, 0)
		local dir = to - from
		if dir.Magnitude < 0.5 then
			return target, goHome
		end
		local blocked = workspace:Raycast(from, dir + dir.Unit * 1.2, rayParams)
		local ground = workspace:Raycast(to + Vector3.new(0, 4, 0), Vector3.new(0, -9, 0), rayParams)
		if not blocked and ground and ground.Material ~= Enum.Material.Water then
			local dy = ground.Position.Y - s.footY -- 발밑 높이 차 (서 있으면 다리 길이 = 몸통 높이)
			if math.abs(dy) < 1.2 then
				return Vector3.new(target.X, dy, target.Z), goHome
			end
		end
	end
	return nil
end

-- 거닐기 한 걸음: 반환값 = 모델 전체를 옮길 CFrame (원래 자리 기준)
local WALK_SPEED = 2.4
local function strollStep(s, model, dt, now, paused)
	if s.target then
		local flat = Vector3.new(s.target.X - s.off.X, 0, s.target.Z - s.off.Z)
		local dist = flat.Magnitude
		if dist < 0.15 then
			s.target = nil
			s.waitUntil = now + 3 + math.random() * 6
		else
			-- 가려는 쪽으로 몸을 돌린 뒤 걷는다 (원래 방향 기준 각도)
			local localDir = s.facing.Rotation:VectorToObjectSpace(flat.Unit)
			local want = math.atan2(-localDir.X, -localDir.Z)
			local diff = (want - s.heading + math.pi) % (2 * math.pi) - math.pi
			s.heading += math.clamp(diff, -dt * 3, dt * 3)
			if math.abs(diff) < 0.6 then
				local step = math.min(dist, WALK_SPEED * dt)
				s.off += flat.Unit * step
				s.off = Vector3.new(s.off.X, s.off.Y + (s.target.Y - s.off.Y) * math.min(1, dt * 3), s.off.Z)
				s.walkAmp = math.min(1, s.walkAmp + dt * 4)
			end
		end
	else
		s.walkAmp = math.max(0, s.walkAmp - dt * 4)
		if s.backHome then
			-- 제자리에 돌아오면 원래 방향으로 천천히 돌아선다
			local diff = (0 - s.heading + math.pi) % (2 * math.pi) - math.pi
			s.heading += math.clamp(diff, -dt * 2, dt * 2)
		end
		if not paused and now >= s.waitUntil then
			local t, home = pickStroll(s, model)
			s.target, s.backHome = t, home
			s.waitUntil = now + 4 + math.random() * 5
		end
	end
	if s.walkAmp > 0 then
		s.gait += dt * 7
	end
	local pivot = s.hip
	return CFrame.new(s.off) * CFrame.new(pivot) * CFrame.Angles(0, s.heading, 0) * CFrame.new(-pivot)
end
local orig = setmetatable({}, { __mode = "k" }) -- [파트] = 서버가 놓은 원래 CFrame (다시 찾을 때 어긋나지 않게)

local function setup(model)
	local head = model:FindFirstChild("Head")
	local torso = model:FindFirstChild("Torso")
	if not head or not torso then
		return nil
	end
	orig[head] = orig[head] or head.CFrame
	orig[torso] = orig[torso] or torso.CFrame
	-- (NPC 크기가 바뀌어도 맞도록 파트 크기에서 잰다: 예전 고정값 0.62·1.15)
	local neck = orig[head].Position - Vector3.new(0, head.Size.Y * 0.45, 0)
	local hipY = orig[torso].Position.Y - torso.Size.Y / 2
	local hip = Vector3.new(orig[torso].Position.X, hipY, orig[torso].Position.Z)
	local roam = model:GetAttribute("Roam")
	local s = {
		roam = roam,
		off = Vector3.zero, -- 제자리에서 옮겨 간 만큼
		heading = 0, -- 원래 방향에서 돈 만큼
		walkAmp = 0,
		gait = 0,
		waitUntil = os.clock() + 2 + math.random() * 4,
		legs = {}, -- 거닐 때 흔드는 다리 { part, cf, side }
		rest = {}, -- 그 밖에 아래쪽 파트 (치맛자락 등): 거닐 때 같이 옮긴다
		head = head,
		neck = neck,
		hip = hip,
		footY = hipY - torso.Size.Y,
		count = #model:GetChildren(),
		headParts = {},
		bodyParts = {},
		yaw = 0,
		pitch = 0,
		seed = math.random() * 10,
		-- 모델이 바라보는 방향 (Torso 기준)
		facing = orig[torso],
	}
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") then
			orig[p] = orig[p] or p.CFrame
			local rel = { part = p, cf = orig[p] }
			if orig[p].Position.Y >= neck.Y - 0.05 or HEAD_EXTRA[p.Name] then
				table.insert(s.headParts, rel)
			elseif orig[p].Position.Y >= hipY and p.Name ~= "Cushion" and p.Name ~= "CushionRim" then
				table.insert(s.bodyParts, rel)
			elseif roam then
				if p.Name == "UpperLeg" or p.Name == "Ankle" or p.Name == "Shoe" then
					local side = orig[torso].RightVector:Dot(orig[p].Position - hip) > 0 and 1 or -1
					rel.side = side
					table.insert(s.legs, rel)
				else
					table.insert(s.rest, rel)
				end
			end
		end
	end
	states[model] = s
	return s
end

-- NPC 목록·파트 수 확인은 1초에 한 번 (예전에는 매 프레임 workspace와 모든 NPC의 자식을 훑었다)
local models, listAt = {}, -1
local tried = setmetatable({}, { __mode = "k" })
local function refreshModels(now)
	listAt = now
	models = {}
	for _, f in ipairs(workspace:GetChildren()) do
		if f.Name == "NPCs" and f:IsA("Folder") then
			for _, m in ipairs(f:GetChildren()) do
				table.insert(models, m)
				local s = states[m]
				if s and s.count ~= #m:GetChildren() then
					states[m] = nil -- 스트리밍으로 파트가 들어오고 나갔으면 다시 찾는다
				end
			end
		end
	end
end

-- 거리·화면 밖에 따라 갱신 간격 (숨쉬기·고개 돌리기는 느린 동작이라 멀면 덜 자주 그려도 티가 나지 않는다)
local NEAR_RANGE = 20
local function intervalFor(camDist, onScreen)
	if not onScreen then
		return 0.25
	elseif camDist < NEAR_RANGE then
		return 0
	elseif camDist < FAR_RANGE then
		return 1 / 30
	end
	return FAR_INTERVAL
end

RunService.RenderStepped:Connect(function()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local camLook = cam.CFrame.LookVector
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local now = os.clock()
	if now - listAt > 1 then
		refreshModels(now)
	end
	local moveParts, moveCFrames = {}, {}
	for _, model in ipairs(models) do
		local s = states[model]
		if not s and model.Parent and now - (tried[model] or -9) > 1 then
			tried[model] = now -- 머리·몸통이 아직 안 온 NPC는 1초에 한 번만 다시 찾는다
			s = setup(model)
		end
		local camDist = s and (s.neck - camPos).Magnitude or math.huge
		if s and s.head.Parent and camDist < ANIM_RANGE and now >= (s.nextAt or 0) then
			local onScreen = camDist < 8 or (s.neck - camPos):Dot(camLook) > 0
			local dt = math.min(now - (s.lastAt or now - 1 / 60), 0.5) -- 건너뛴 시간만큼 한 번에 따라간다
			s.lastAt = now
			s.nextAt = now + intervalFor(camDist, onScreen)
			-- 숨쉬기: 상체가 아주 조금 오르내린다
			local breath = math.sin(now * 1.5 + s.seed) * 0.045
			-- 거닐기 (마을 밖 NPC): 모델 전체를 옮기는 CFrame. 플레이어가 곁에 와 있으면 멈춰 선다
			local roamT = CFrame.new()
			if s.roam then
				local near = root and (root.Position - (s.neck + s.off)).Magnitude < 9
				if near and s.target then
					s.target = nil
					s.waitUntil = now + 4
				end
				roamT = strollStep(s, model, dt, now, near)
			end
			local facingNow = roamT * s.facing
			-- 고개 돌리기: 플레이어가 가까우면 그쪽을, 아니면 가끔 두리번거린다
			local wantYaw, wantPitch = math.sin(now * 0.23 + s.seed) * math.rad(14), 0
			if root and (root.Position - roamT * s.neck).Magnitude < LOOK_RANGE then
				local rel = facingNow:PointToObjectSpace(root.Position + Vector3.new(0, 1.5, 0))
				wantYaw = math.clamp(math.atan2(-rel.X, -rel.Z), -MAX_YAW, MAX_YAW)
				local flat = math.sqrt(rel.X * rel.X + rel.Z * rel.Z)
				local dy = (root.Position.Y + 1.5) - (roamT * s.neck).Y
				wantPitch = math.clamp(math.atan2(dy, math.max(flat, 0.1)), -MAX_PITCH, MAX_PITCH)
			end
			local k = math.min(1, dt * 4)
			s.yaw += (wantYaw - s.yaw) * k
			s.pitch += (wantPitch - s.pitch) * k

			-- 상체: 숨쉴 때 가슴이 조금 펴지고(앞뒤 기울기), 아주 천천히 좌우로 무게를 옮긴다 (엉덩이를 축으로)
			local rot = s.facing.Rotation
			local chest = math.sin(now * 1.5 + s.seed) * math.rad(1.2)
			local shift = math.sin(now * 0.37 + s.seed * 2) * math.rad(1.6)
			-- 걸을 때는 걸음에 맞춰 몸이 살짝 오르내린다
			local bob = s.roam and math.abs(math.sin(s.gait)) * 0.08 * s.walkAmp or 0
			local bodyT = roamT * CFrame.new(0, breath * 0.5 + bob, 0)
				* CFrame.new(s.hip) * rot * CFrame.Angles(-chest, 0, shift) * rot:Inverse() * CFrame.new(-s.hip)
			if s.roam then
				-- 다리: 엉덩이를 축으로 번갈아 앞뒤로 / 나머지 아래쪽 파트는 몸과 함께 옮긴다
				local right = rot.RightVector
				for _, r in ipairs(s.legs) do
					local hipPt = s.hip + right * r.side * 0.5
					local swing = math.sin(s.gait + (r.side > 0 and math.pi or 0)) * math.rad(28) * s.walkAmp
					local legT = CFrame.new(hipPt) * rot * CFrame.Angles(swing, 0, 0) * rot:Inverse() * CFrame.new(-hipPt)
					table.insert(moveParts, r.part)
					table.insert(moveCFrames, roamT * legT * r.cf)
				end
				for _, r in ipairs(s.rest) do
					table.insert(moveParts, r.part)
					table.insert(moveCFrames, roamT * r.cf)
				end
			end
			for _, r in ipairs(s.bodyParts) do
				table.insert(moveParts, r.part)
				table.insert(moveCFrames, bodyT * r.cf)
			end
			-- 목을 축으로 돌린다 (NPC가 바라보는 방향 기준의 좌우·상하). 머리는 상체를 따라간 뒤 돈다
			local turn = CFrame.new(s.neck) * rot * CFrame.Angles(0, s.yaw, 0) * CFrame.Angles(s.pitch, 0, 0) * rot:Inverse() * CFrame.new(-s.neck)
			for _, r in ipairs(s.headParts) do
				table.insert(moveParts, r.part)
				table.insert(moveCFrames, bodyT * turn * r.cf)
			end
		end
	end
	if #moveParts > 0 then
		workspace:BulkMoveTo(moveParts, moveCFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
