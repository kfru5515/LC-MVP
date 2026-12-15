-- ModuleScript | 위치: ReplicatedStorage > Motions
-- 직접 설계한 전투 모션 (애니메이션 에셋 없이 관절을 코드로 움직인다)
--
-- 각 모션 = 키프레임 목록. 키프레임 = { t = 초, ease = 이징, pose = { 관절이름 = { rx, ry, rz, px, py, pz } } }
--   rx/ry/rz : 각도(도). 부모 파트 기준. +rx = 앞으로 들기(팔·다리) / 뒤로 젖히기(허리·목)
--              +ry = 왼쪽으로 돌기, +rz = 오른쪽으로 벌리기. 무릎은 -rx가 굽히기.
--   px/py/pz : 위치 이동(스터드). Root에만 쓴다 (py 음수 = 앉기, pz 양수 = 뒤로 밀림)
--   pose에 없는 관절은 0(기본 자세)
-- 관절 이름 (R15): Root, Waist, Neck, Right/LeftShoulder, Right/LeftElbow, Right/LeftWrist, Right/LeftHip, Right/LeftKnee
--
-- 서버는 ReplicatedStorage.CombatMotion(RemoteEvent)로 재생 신호를 보내고,
-- 클라이언트(CombatMotionClient)가 Motions.play로 동작을 그린다. 직업 선택 화면 미리보기도 같은 함수를 쓴다.

local RunService = game:GetService("RunService")

local Motions = {}

-- 직업별 기본 공격 모션
Motions.JOB_ATTACK = {
	swordsman = "slash",
	archer = "bow",
	taoist = "fan",
	master = "thrust",
	musician = "strum",
}

local function with(base, extra)
	local t = table.clone(base)
	for k, v in pairs(extra) do
		t[k] = v
	end
	return t
end

local list = {}
Motions.list = list

---------------------------------------------------------------------
-- 검사: 오른쪽 어깨 위로 칼을 들었다가 대각선으로 내리베기 + 발 내딛기
---------------------------------------------------------------------
do
	local windup = {
		Root = { 0, 0, 0, 0, -0.15, 0 },
		Waist = { 0, -28, 0 },
		Neck = { 0, 20, 0 },
		RightShoulder = { 155, 0, 25 },
		RightElbow = { 55, 0, 0 },
		RightWrist = { -10, 0, 0 },
		LeftShoulder = { 25, 0, -25 },
		LeftElbow = { 30, 0, 0 },
		RightHip = { -10, 0, 0 },
		LeftHip = { 10, 0, 0 },
	}
	local strike = {
		Root = { 0, 0, 0, 0, -0.3, 0 },
		Waist = { 6, 30, 0 },
		Neck = { 0, -22, 0 },
		RightShoulder = { 55, 0, -45 },
		RightElbow = { 8, 0, 0 },
		RightWrist = { -70, 0, 0 },
		LeftShoulder = { -15, 0, -35 },
		LeftElbow = { 20, 0, 0 },
		RightHip = { 28, 0, 0 },
		RightKnee = { -30, 0, 0 },
		LeftHip = { -18, 0, 0 },
		LeftKnee = { -12, 0, 0 },
	}
	list.slash = {
		{ t = 0, pose = {} },
		{ t = 0.13, ease = "out", pose = windup },
		{ t = 0.23, ease = "in", pose = strike },
		{ t = 0.33, ease = "out", pose = with(strike, { Waist = { 8, 36, 0 }, RightShoulder = { 35, 0, -55 }, RightWrist = { -85, 0, -15 } }) },
		{ t = 0.62, ease = "inout", pose = {} },
	}
end

---------------------------------------------------------------------
-- 궁사: 몸을 옆으로 틀어 왼팔로 활을 과녕 쪽으로 곧게 미고, 오른손으로 시위를 턱 옆까지 당겼다가 놓기
-- (활은 왼손에 든다. 각도는 관절 계산으로 맞춘 값: 활끝이 위, 시위 쪽이 사수를 향하고
--  당길 때 오른손이 활과 같은 선 위에 온다. 시위는 아래 string 구간 동안 오른손을 따라간다)
---------------------------------------------------------------------
do
	local stance = {
		Root = { 0, 0, 0, 0, -0.15, 0 },
		Waist = { 0, -50, 0 },
		Neck = { 0, 45, 0 },
		LeftShoulder = { 120, 30, -10 },
		LeftElbow = { 0, 0, 0 },
		LeftWrist = { -80, 50, -40 },
		RightHip = { -8, 0, 0 },
		LeftHip = { 8, 0, 0 },
	}
	local aim = with(stance, { RightShoulder = { 115, 0, -80 }, RightElbow = { 0, 0, 0 } })
	local draw = with(stance, { RightShoulder = { 140, 60, -80 }, RightElbow = { 100, 0, 0 } })
	local release = with(stance, {
		RightShoulder = { 145, 70, -95 },
		RightElbow = { 118, 0, 0 },
		LeftWrist = { -72, 50, -40 },
	})
	list.bow = {
		{ t = 0, pose = {} },
		{ t = 0.14, ease = "out", pose = aim },
		{ t = 0.34, ease = "inout", pose = draw },
		{ t = 0.4, ease = "linear", pose = draw },
		{ t = 0.44, ease = "out", pose = release },
		{ t = 0.78, ease = "inout", pose = {} },
	}
	-- 시위: pull부터 당기기 시작, full에 끝까지, release에 탁 놓는다 (초)
	list.bow.string = { pull = 0.12, full = 0.34, release = 0.41 }
end

---------------------------------------------------------------------
-- 도사: 부채를 왼쪽 가슴 앞으로 모았다가 오른쪽으로 크게 휘두르며 손목 튕기기
---------------------------------------------------------------------
do
	local gather = {
		Root = { 0, 0, 0, 0, -0.1, 0 },
		Waist = { 0, 28, 0 },
		Neck = { 0, -18, 0 },
		RightShoulder = { 75, 0, -50 },
		RightElbow = { 80, 0, 0 },
		RightWrist = { 0, 0, -20 },
		LeftShoulder = { 35, 0, 30 },
		LeftElbow = { 100, 0, 0 },
		LeftWrist = { 0, 0, 20 },
	}
	local sweep = with(gather, {
		Root = { 0, 0, 0, 0, -0.2, 0 },
		Waist = { 0, -28, 0 },
		Neck = { 0, 20, 0 },
		RightShoulder = { 88, 0, 45 },
		RightElbow = { 10, 0, 0 },
		RightWrist = { 0, 0, 35 },
		RightHip = { 12, 0, 0 },
		LeftHip = { -10, 0, 0 },
	})
	list.fan = {
		{ t = 0, pose = {} },
		{ t = 0.16, ease = "out", pose = gather },
		{ t = 0.32, ease = "in", pose = sweep },
		{ t = 0.42, ease = "out", pose = with(sweep, { Waist = { 0, -32, 0 }, RightShoulder = { 92, 0, 55 }, RightWrist = { 0, 0, 42 } }) },
		{ t = 0.75, ease = "inout", pose = {} },
	}
end

---------------------------------------------------------------------
-- 문주: 창을 빙글 돌려 오른쪽 허리에 수평으로 당겼다가, 왼발을 내딛으며 두 손으로 앞으로 찌르기
-- (창은 오른손에 세워 든다. 각도는 관절 계산으로 맞춘 값: 두 자세 모두 창끝이 정면,
--  왼손은 창대 위를 잡는다. 손목은 130→190으로 이어져 찌르는 동안 창이 뒤집히지 않는다)
---------------------------------------------------------------------
do
	local load = {
		Root = { 0, 0, 0, 0, -0.3, 0 },
		Waist = { 0, -35, 0 },
		Neck = { 0, 30, 0 },
		RightShoulder = { -40, 10, -70 },
		RightElbow = { 130, 0, 0 },
		RightWrist = { 130, 0, 40 },
		LeftShoulder = { 50, 0, 60 },
		LeftElbow = { 0, 0, 0 },
		RightHip = { -15, 0, 0 },
		LeftHip = { 15, 0, 0 },
		LeftKnee = { -20, 0, 0 },
	}
	local thrust = {
		Root = { 0, 0, 0, 0, -0.4, -0.5 },
		Waist = { 0, 25, 0 },
		Neck = { 0, -20, 0 },
		RightShoulder = { 0, 30, -90 },
		RightElbow = { 130, 0, 0 },
		RightWrist = { 190, 0, 0 },
		LeftShoulder = { 60, 0, 70 },
		LeftElbow = { 0, 0, 0 },
		LeftHip = { 35, 0, 0 },
		LeftKnee = { -30, 0, 0 },
		RightHip = { -25, 0, 0 },
		RightKnee = { -10, 0, 0 },
	}
	-- 중간 자세: 창끝을 앞으로 비스듬히 내린 상태 (창이 몸을 관통하지 않게 거쳐 간다)
	local lower = {
		Root = { 0, 0, 0, 0, -0.15, 0 },
		Waist = { 0, -15, 0 },
		Neck = { 0, 12, 0 },
		RightShoulder = { -20, 0, -20 },
		RightElbow = { 60, 0, 0 },
		RightWrist = { -40, -60, 60 },
		LeftShoulder = { 25, 0, 30 },
	}
	list.thrust = {
		{ t = 0, pose = {} },
		{ t = 0.1, ease = "out", pose = lower },
		{ t = 0.2, ease = "inout", pose = load },
		{ t = 0.3, ease = "in", pose = thrust },
		{ t = 0.42, ease = "out", pose = with(thrust, { Root = { 0, 0, 0, 0, -0.42, -0.6 } }) },
		{ t = 0.54, ease = "inout", pose = load },
		{ t = 0.66, ease = "inout", pose = lower },
		{ t = 0.8, ease = "inout", pose = {} },
	}
end

---------------------------------------------------------------------
-- 악사: 가슴 앞 현악기 위로 두 손을 올리고 줄을 두 번 튕긴 뒤, 오른손을 밖으로 펼치기
---------------------------------------------------------------------
do
	local play = {
		Waist = { 0, 0, 6 },
		Neck = { -15, 0, 0 },
		RightShoulder = { 45, 0, -25 },
		RightElbow = { 75, 0, 0 },
		LeftShoulder = { 45, 0, 25 },
		LeftElbow = { 75, 0, 0 },
	}
	local pluck = with(play, { RightElbow = { 90, 0, 0 }, RightWrist = { -30, 0, 0 } })
	local flourish = with(play, {
		Waist = { 0, -15, -6 },
		Neck = { 5, -10, 0 },
		RightShoulder = { 80, 0, 55 },
		RightElbow = { 10, 0, 0 },
		RightWrist = { 0, 0, 30 },
	})
	list.strum = {
		{ t = 0, pose = {} },
		{ t = 0.12, ease = "out", pose = play },
		{ t = 0.19, ease = "in", pose = pluck },
		{ t = 0.26, ease = "out", pose = play },
		{ t = 0.33, ease = "in", pose = pluck },
		{ t = 0.48, ease = "back", pose = flourish },
		{ t = 0.6, ease = "out", pose = flourish },
		{ t = 0.9, ease = "inout", pose = {} },
	}
end

---------------------------------------------------------------------
-- 범위 공격: 팔을 펼친 채 제자리 한 바퀴 회전
---------------------------------------------------------------------
do
	local arms = {
		RightShoulder = { 20, 0, 85 },
		RightElbow = { 0, 0, 0 },
		LeftShoulder = { 10, 0, -70 },
		Waist = { 0, -15, 0 },
	}
	local function spin(deg)
		return with(arms, { Root = { 0, deg, 0, 0, -0.2, 0 } })
	end
	list.spin = {
		{ t = 0, pose = {} },
		{ t = 0.1, ease = "out", pose = spin(-25) },
		{ t = 0.24, ease = "in", pose = spin(110) },
		{ t = 0.36, ease = "linear", pose = spin(240) },
		{ t = 0.48, ease = "out", pose = spin(360) },
		{ t = 0.72, ease = "inout", pose = { Root = { 0, 360, 0 } } },
	}
end

---------------------------------------------------------------------
-- 회복·강화: 두 팔을 하늘로 치켜들고 고개를 들기
---------------------------------------------------------------------
do
	local up = {
		Root = { 0, 0, 0, 0, 0.1, 0 },
		Waist = { 12, 0, 0 },
		Neck = { 20, 0, 0 },
		RightShoulder = { 165, 0, 25 },
		RightElbow = { 15, 0, 0 },
		LeftShoulder = { 165, 0, -25 },
		LeftElbow = { 15, 0, 0 },
	}
	list.raise = {
		{ t = 0, pose = {} },
		{ t = 0.25, ease = "back", pose = up },
		{ t = 0.55, ease = "out", pose = up },
		{ t = 0.9, ease = "inout", pose = {} },
	}
end

---------------------------------------------------------------------
-- 피격: 몸이 뒤로 훅 젖혀지며 밀렸다가 돌아오기
---------------------------------------------------------------------
list.hurt = {
	{ t = 0, pose = {} },
	{ t = 0.07, ease = "out", pose = {
		Root = { 0, 0, 0, 0, 0, 0.3 },
		Waist = { 18, 0, 0 },
		Neck = { 18, 0, 0 },
		RightShoulder = { 25, 0, 30 },
		LeftShoulder = { 25, 0, -30 },
		RightElbow = { 30, 0, 0 },
		LeftElbow = { 30, 0, 0 },
	} },
	{ t = 0.45, ease = "out", pose = {} },
}

---------------------------------------------------------------------
-- 샘플링
---------------------------------------------------------------------
local EASE = {
	linear = function(a)
		return a
	end,
	out = function(a)
		return 1 - (1 - a) * (1 - a)
	end,
	["in"] = function(a)
		return a * a
	end,
	inout = function(a)
		return a < 0.5 and 2 * a * a or 1 - (-2 * a + 2) ^ 2 / 2
	end,
	back = function(a)
		local c1, c3 = 1.70158, 2.70158
		return 1 + c3 * (a - 1) ^ 3 + c1 * (a - 1) ^ 2
	end,
}

local function toCF(v)
	if not v then
		return CFrame.identity
	end
	return CFrame.new(v[4] or 0, v[5] or 0, v[6] or 0) * CFrame.Angles(math.rad(v[1] or 0), math.rad(v[2] or 0), math.rad(v[3] or 0))
end

function Motions.length(key)
	local m = list[key]
	return m and m[#m].t or 0
end

-- t초 시점의 관절별 CFrame
function Motions.sample(key, t)
	local m = list[key]
	if not m then
		return {}
	end
	local a, b = m[1], m[#m]
	for i = 1, #m - 1 do
		if t <= m[i + 1].t then
			a, b = m[i], m[i + 1]
			break
		end
	end
	local span = b.t - a.t
	local alpha = span > 0 and math.clamp((t - a.t) / span, 0, 1) or 1
	alpha = (EASE[b.ease or "inout"] or EASE.inout)(alpha)
	local out = {}
	local names = {}
	for n in pairs(a.pose) do
		names[n] = true
	end
	for n in pairs(b.pose) do
		names[n] = true
	end
	for n in pairs(names) do
		-- 회전은 최단 경로로 섞는다 (각도 숫자를 따로 섞으면 무기가 엉뚱한 쪽으로 휘돌아 몸을 통과한다)
		out[n] = toCF(a.pose[n]):Lerp(toCF(b.pose[n]), alpha)
	end
	return out
end

---------------------------------------------------------------------
-- 재생 (클라이언트 전용)
---------------------------------------------------------------------
local active = {} -- [model] = { key, start, speed }
local jointCache = setmetatable({}, { __mode = "k" })
local touched = {} -- 지난 프레임에 움직인 관절 (다음 프레임 전에 원래대로)

local function jointsOf(model)
	local j = jointCache[model]
	if j then
		return j
	end
	j = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") or d:IsA("AnimationConstraint") then
			j[d.Name] = d
		end
	end
	jointCache[model] = j
	return j
end

function Motions.play(model, key, speed)
	if not model or not list[key] then
		return
	end
	active[model] = { key = key, start = os.clock(), speed = speed or 1 }
end

function Motions.stop(model)
	active[model] = nil
end

local started = false
function Motions.start()
	if started or not RunService:IsClient() then
		return
	end
	started = true
	-- 1) 애니메이터가 돌기 전: 지난 프레임에 더한 모션을 지운다
	RunService.PreAnimation:Connect(function()
		for joint in pairs(touched) do
			if joint.Parent then
				joint.Transform = touched[joint]
			end
		end
		table.clear(touched)
	end)
	-- 2) 애니메이터가 돈 뒤: 모션 자세를 그 위에 곱한다
	RunService.PreSimulation:Connect(function()
		local now = os.clock()
		for model, a in pairs(active) do
			if not model.Parent then
				active[model] = nil
				continue
			end
			local t = (now - a.start) * a.speed
			if t >= Motions.length(a.key) then
				active[model] = nil
				continue
			end
			local joints = jointsOf(model)
			for name, cf in pairs(Motions.sample(a.key, t)) do
				local joint = joints[name]
				if joint then
					local base = joint.Transform
					if touched[joint] == nil then
						touched[joint] = base
					end
					joint.Transform = cf * base
				end
			end
		end
	end)
	-- 3) 활시위: string 구간이 있는 모션이면 시위 중심(Nock)을 오른손 쪽으로 끌어당긴다
	local pulled = {} -- 이번 프레임에 당긴 Nock
	local wasPulled = {}
	local bowCache = setmetatable({}, { __mode = "k" })
	local function findNock(model)
		local n = bowCache[model]
		if n and n.Parent and n:IsDescendantOf(model) then
			return n
		end
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("Attachment") and d.Name == "Nock" then
				bowCache[model] = d
				return d
			end
		end
		return nil
	end
	local function setNock(nock, alpha, hand, showArrow)
		local rest = nock:GetAttribute("Rest") or Vector3.zero
		local grip = nock.Parent
		if alpha > 0 and hand then
			nock.WorldPosition = grip.CFrame:PointToWorldSpace(rest):Lerp(hand.Position, alpha)
		else
			nock.Position = rest
		end
		local arrow = grip:FindFirstChild("ArrowBeam")
		if arrow then
			arrow.Enabled = showArrow
		end
	end
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		table.clear(pulled)
		for model, a in pairs(active) do
			local s = list[a.key] and list[a.key].string
			if s and model.Parent then
				local nock = findNock(model)
				if nock then
					local t = (now - a.start) * a.speed
					local alpha = 0
					if t >= s.pull and t < s.release then
						alpha = math.clamp((t - s.pull) / (s.full - s.pull), 0, 1)
						alpha = alpha * alpha * (3 - 2 * alpha)
					end
					local hand = model:FindFirstChild("RightHand") or model:FindFirstChild("Right Arm")
					setNock(nock, alpha, hand, alpha > 0.15)
					pulled[nock] = true
				end
			end
		end
		for nock in pairs(wasPulled) do
			if not pulled[nock] and nock.Parent then
				setNock(nock, 0, nil, false)
			end
		end
		table.clear(wasPulled)
		for nock in pairs(pulled) do
			wasPulled[nock] = true
		end
	end)
end

return Motions
