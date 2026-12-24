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

-- 직업별 기본 공격 모션 (직업 선택 화면 미리보기·첫 타)
Motions.JOB_ATTACK = {
	swordsman = "slash",
	archer = "bow",
	taoist = "fan",
	master = "thrust",
	musician = "strum",
}

-- 연속 공격 (기본 공격을 이어서 누르면 1 → 2 → 3타(마무리) → 다시 1타). 서버 GameServer가 고른다.
Motions.JOB_COMBO = {
	swordsman = { "slash", "slash2", "slash3" }, -- 대각 내리베기 → 역수 가로베기 → 뛰어올라 내려찍기
	archer = { "bow", "bow2", "bow3" }, -- 정자세 → 빠른 속사 → 낮게 앉아 강하게 쏘기
	taoist = { "fan", "fan2", "fan3" }, -- 부채 바람 → 왼손 장법 + 부채 펼치기 → 부채 들고 한 바퀴
	master = { "thrust", "thrust2", "thrust3" }, -- 찌르기 → 연속 두 번 찌르기 → 창 휘둘러 한 바퀴 돌고 찌르기
	musician = { "strum", "strum2", "strum3" }, -- 두 번 튕기기 → 빠른 연타 → 크게 긁어내리기
}
Motions.COMBO_WINDOW = 1.5 -- 이전 공격에서 이 시간(초) 안에 다시 공격하면 다음 타로 이어진다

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

	-- 2타: 칼을 왼쪽 옆구리로 감아 들었다가 오른쪽으로 크게 가로베기 (역수 베기)
	local coil = {
		Root = { 0, 0, 0, 0, -0.2, 0 },
		Waist = { 0, 38, 0 },
		Neck = { 0, -28, 0 },
		RightShoulder = { 80, 0, -75 },
		RightElbow = { 65, 0, 0 },
		RightWrist = { -20, 0, 0 },
		LeftShoulder = { 20, 0, -15 },
		LeftElbow = { 40, 0, 0 },
		RightHip = { -10, 0, 0 },
		LeftHip = { 12, 0, 0 },
	}
	local sweep = {
		Root = { 0, 0, 0, 0, -0.35, -0.15 },
		Waist = { 0, -38, 0 },
		Neck = { 0, 28, 0 },
		RightShoulder = { 82, 0, 62 },
		RightElbow = { 6, 0, 0 },
		RightWrist = { -18, 0, 0 },
		LeftShoulder = { 35, 0, -55 },
		LeftElbow = { 25, 0, 0 },
		RightHip = { 24, 0, 0 },
		RightKnee = { -28, 0, 0 },
		LeftHip = { -16, 0, 0 },
		LeftKnee = { -10, 0, 0 },
	}
	list.slash2 = {
		{ t = 0, pose = {} },
		{ t = 0.11, ease = "out", pose = coil },
		{ t = 0.21, ease = "in", pose = sweep },
		{ t = 0.3, ease = "out", pose = with(sweep, { Waist = { 0, -48, 0 }, RightShoulder = { 78, 0, 78 } }) },
		{ t = 0.58, ease = "inout", pose = {} },
	}

	-- 3타(마무리): 양손으로 칼자루를 모아 쥐고 → 무릎을 굽혀 모았다가 → 몸을 띄우며 머리 위로 치켜들고 → 앞으로 내딛으며 힘껏 내려찍기
	-- 왼손은 오른손 바로 아래 칼자루(0.5~0.6스터드)를 잡도록 관절 각도를 계산(tools/_PoseFK)으로 맞췄다.
	local gather = {
		Root = { 0, 0, 0, 0, -0.3, 0 },
		Waist = { 8, -10, 0 },
		Neck = { -6, 10, 0 },
		RightShoulder = { 54, 0, -60 },
		RightElbow = { 70, 0, 0 },
		RightWrist = { 20, 0, -40 },
		LeftShoulder = { 45, 20, 65 },
		LeftElbow = { 50, 0, 0 },
		RightHip = { 22, 0, 0 },
		RightKnee = { -34, 0, 0 },
		LeftHip = { 14, 0, 0 },
		LeftKnee = { -30, 0, 0 },
	}
	local rise = {
		Root = { 0, 0, 0, 0, 0.35, 0.1 },
		Waist = { 12, 0, 0 },
		Neck = { 8, 0, 0 },
		RightShoulder = { 160, 0, -32 }, -- 손을 머리 위로 높이 (칼날이 뒤통수에 닿지 않게)
		RightElbow = { 0, 0, 0 },
		RightWrist = { 10, 0, -90 }, -- 칼날은 등 뒤로 거의 수평
		LeftShoulder = { 140, 0, 55 },
		LeftElbow = { 0, 0, 0 },
		RightHip = { -12, 0, 0 },
		LeftHip = { 30, 0, 0 },
		LeftKnee = { -40, 0, 0 },
	}
	local chop = {
		Root = { 0, 0, 0, 0, -0.65, -0.35 },
		Waist = { -24, 0, 0 },
		Neck = { -14, 0, 0 },
		RightShoulder = { 66, 0, -36 },
		RightElbow = { 0, 0, 0 },
		RightWrist = { -55, -28, -60 },
		LeftShoulder = { 75, -40, 70 },
		LeftElbow = { 30, 0, 0 },
		RightHip = { 46, 0, 0 },
		RightKnee = { -62, 0, 0 },
		LeftHip = { -26, 0, 0 },
		LeftKnee = { -22, 0, 0 },
	}
	list.slash3 = {
		{ t = 0, pose = {} },
		{ t = 0.1, ease = "out", pose = gather },
		{ t = 0.25, ease = "out", pose = rise },
		{ t = 0.35, ease = "in", pose = chop },
		{ t = 0.47, ease = "out", pose = with(chop, { Root = { 0, 0, 0, 0, -0.7, -0.4 }, Waist = { -27, 0, 0 } }) },
		{ t = 0.85, ease = "inout", pose = {} },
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
		RightHip = { -2, 0, 0 },
		RightKnee = { -10, 0, 0 },
		LeftHip = { 14, 0, 0 },
		LeftKnee = { -12, 0, 0 },
	}
	local aim = with(stance, { RightShoulder = { 115, 0, -80 }, RightElbow = { 0, 0, 0 } })
	local draw = with(stance, { Root = { 0, 0, 0, 0, -0.2, 0.05 }, Waist = { 4, -54, 0 }, RightShoulder = { 140, 60, -80 }, RightElbow = { 100, 0, 0 } })
	local release = with(stance, {
		Root = { 0, 0, 0, 0, -0.18, 0.12 },
		Waist = { 7, -56, 0 },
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

	-- 활 모션 변형: 같은 팔 자세(활·시위 위치를 맞춘 값)에 시간 배율과 몸·다리 자세만 더한다
	local function variant(scale, extra)
		local out = {}
		for i, k in ipairs(list.bow) do
			local pose = k.pose
			if i > 1 and i < #list.bow then
				pose = with(pose, extra)
			end
			out[i] = { t = k.t * scale, ease = k.ease, pose = pose }
		end
		local st = list.bow.string
		out.string = { pull = st.pull * scale, full = st.full * scale, release = st.release * scale }
		return out
	end
	-- 2타: 빠른 속사 (몸을 앞으로 숙이고 짧게 당겨 바로 놓는다)
	list.bow2 = variant(0.72, {
		Root = { 0, 0, 0, 0, -0.25, -0.1 },
		Waist = { -10, -50, 0 },
		RightHip = { 18, 0, 0 },
		RightKnee = { -18, 0, 0 },
		LeftHip = { -10, 0, 0 },
	})
	-- 3타(마무리): 낮게 앉아 끝까지 당겼다가 강하게 쏘기
	list.bow3 = variant(1.12, {
		Root = { 0, 0, 0, 0, -0.75, 0 },
		Waist = { 4, -50, 0 },
		RightHip = { 40, 0, 0 },
		RightKnee = { -55, 0, 0 },
		LeftHip = { 30, 0, 0 },
		LeftKnee = { -50, 0, 0 },
	})
end

---------------------------------------------------------------------
-- 도사: 부채를 왼쪽 가슴 앞으로 모았다가 오른쪽으로 활짝 펼친 뒤, 대상 쪽으로 내뻗으며 손목을 꺾어 바람을 보낸다
-- (부채는 오른손에 날이 앞·위 45도로 든다. 팔을 앞으로 뻗으면 부채 면이 정면을 본다.
--  모든 자세는 _MotionBench로 정지 화면을 찍어 부채가 얼굴·몸을 뚫지 않는지 확인한 값)
---------------------------------------------------------------------
do
	local gather = {
		Root = { 0, 0, 0, 0, -0.1, 0 },
		Waist = { 0, 30, 0 },
		Neck = { 0, -15, 0 },
		RightShoulder = { 50, 0, -45 },
		RightElbow = { 95, 0, 0 },
		LeftShoulder = { 20, 0, -20 },
		LeftElbow = { 40, 0, 0 },
	}
	local spread = {
		Root = { 0, 0, 0, 0, -0.2, 0 },
		Waist = { 0, -20, 0 },
		Neck = { 0, 10, 0 },
		RightShoulder = { 80, 0, 55 },
		RightElbow = { 8, 0, 0 },
		LeftShoulder = { 20, 0, -45 },
		LeftElbow = { 30, 0, 0 },
		RightHip = { 10, 0, 0 },
		LeftHip = { -10, 0, 0 },
	}
	local thrust = {
		Root = { 0, 0, 0, 0, -0.3, 0 },
		Waist = { 0, 8, 0 },
		Neck = { 0, -5, 0 },
		RightShoulder = { 75, 0, 8 },
		RightElbow = { 4, 0, 0 },
		RightWrist = { -45, 0, 0 },
		LeftShoulder = { -10, 0, -40 },
		LeftElbow = { 20, 0, 0 },
		RightHip = { 25, 0, 0 },
		RightKnee = { -28, 0, 0 },
		LeftHip = { -14, 0, 0 },
	}
	list.fan = {
		{ t = 0, pose = {} },
		{ t = 0.14, ease = "out", pose = gather },
		{ t = 0.28, ease = "in", pose = spread },
		{ t = 0.4, ease = "out", pose = thrust },
		{ t = 0.52, ease = "out", pose = with(thrust, { RightWrist = { -58, 0, 0 } }) },
		{ t = 0.82, ease = "inout", pose = {} },
	}

	-- 2타: 부채는 든 자세 그대로 두고 왼손 장법(손바닥 밀기)으로 먼저 치고, 이어서 부채를 활짝 펼친다
	local chamber = {
		Root = { 0, 0, 0, 0, -0.15, 0 },
		Waist = { 0, -22, 0 },
		Neck = { 0, 18, 0 },
		LeftShoulder = { 35, 0, -25 },
		LeftElbow = { 105, 0, 0 },
		LeftWrist = { 0, 0, 0 },
		RightHip = { -8, 0, 0 },
	}
	local palm = {
		Root = { 0, 0, 0, 0, -0.3, -0.2 },
		Waist = { 0, 24, 0 },
		Neck = { 0, -18, 0 },
		LeftShoulder = { 88, 0, 8 },
		LeftElbow = { 4, 0, 0 },
		LeftWrist = { -70, 0, 0 },
		LeftHip = { 30, 0, 0 },
		LeftKnee = { -32, 0, 0 },
		RightHip = { -18, 0, 0 },
	}
	list.fan2 = {
		{ t = 0, pose = {} },
		{ t = 0.12, ease = "out", pose = chamber },
		{ t = 0.21, ease = "in", pose = palm },
		{ t = 0.3, ease = "out", pose = palm },
		{ t = 0.42, ease = "out", pose = spread },
		{ t = 0.74, ease = "inout", pose = {} },
	}

	-- 3타(마무리): 부채를 펼친 채 제자리 한 바퀴 돌며 바람을 휘감고, 마지막에 앞으로 내뻗기
	local function whirl(deg)
		return with(spread, { Root = { 0, deg, 0, 0, -0.25, 0 } })
	end
	list.fan3 = {
		{ t = 0, pose = {} },
		{ t = 0.1, ease = "out", pose = gather },
		{ t = 0.2, ease = "in", pose = whirl(0) },
		{ t = 0.31, ease = "linear", pose = whirl(120) },
		{ t = 0.42, ease = "linear", pose = whirl(240) },
		{ t = 0.52, ease = "out", pose = whirl(360) },
		{ t = 0.62, ease = "out", pose = with(thrust, { Root = { 0, 360, 0, 0, -0.3, 0 } }) },
		{ t = 0.9, ease = "inout", pose = { Root = { 0, 360, 0 } } },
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

	-- 2타: 허리에 당긴 창으로 짧고 빠르게 두 번 찌르기
	local jab = with(thrust, { Root = { 0, 0, 0, 0, -0.35, -0.3 } })
	list.thrust2 = {
		{ t = 0, pose = {} },
		{ t = 0.08, ease = "out", pose = lower },
		{ t = 0.16, ease = "inout", pose = load },
		{ t = 0.24, ease = "in", pose = jab },
		{ t = 0.31, ease = "out", pose = load },
		{ t = 0.39, ease = "in", pose = thrust },
		{ t = 0.48, ease = "out", pose = with(thrust, { Root = { 0, 0, 0, 0, -0.42, -0.6 } }) },
		{ t = 0.58, ease = "inout", pose = load },
		{ t = 0.68, ease = "inout", pose = lower },
		{ t = 0.82, ease = "inout", pose = {} },
	}

	-- 3타(마무리): 창을 허리에 수평으로 끼고 한 바퀴 휘둘러 돈 뒤, 그 기세로 찌르기
	local function sweep(deg)
		return with(load, { Root = { 0, deg, 0, 0, -0.45, 0 } })
	end
	list.thrust3 = {
		{ t = 0, pose = {} },
		{ t = 0.1, ease = "out", pose = lower },
		{ t = 0.2, ease = "inout", pose = sweep(0) },
		{ t = 0.31, ease = "in", pose = sweep(120) },
		{ t = 0.41, ease = "linear", pose = sweep(240) },
		{ t = 0.51, ease = "out", pose = sweep(360) },
		{ t = 0.61, ease = "in", pose = with(thrust, { Root = { 0, 360, 0, 0, -0.45, -0.6 } }) },
		{ t = 0.72, ease = "out", pose = with(thrust, { Root = { 0, 360, 0, 0, -0.45, -0.7 } }) },
		{ t = 0.82, ease = "inout", pose = with(load, { Root = { 0, 360, 0, 0, -0.3, 0 } }) },
		{ t = 0.92, ease = "inout", pose = with(lower, { Root = { 0, 360, 0, 0, -0.15, 0 } }) },
		{ t = 1.05, ease = "inout", pose = { Root = { 0, 360, 0 } } },
	}
end

---------------------------------------------------------------------
-- 악사: 왼손으로 받친 현악기 줄 위를 오른손으로 두 번 튕긴 뒤, 오른손을 밖으로 펼치기
-- (악기는 왼손에 붙어 배 앞에 가로로 놓인다. 왼팔 각도와 오른손 위치는 관절 계산(FK)으로
--  왼손이 악기 왼쪽 끝 아래를, 오른손이 줄 바로 위를 짚도록 맞춘 값)
---------------------------------------------------------------------
do
	local hold = {
		Root = { 0, 0, 0, 0, -0.08, 0 },
		Neck = { -15, 0, 0 },
		LeftShoulder = { 24, 0, 12 },
		LeftElbow = { 16, 0, 0 },
		RightHip = { 6, 0, 0 },
		RightKnee = { -10, 0, 0 },
		LeftHip = { 6, 0, 0 },
		LeftKnee = { -10, 0, 0 },
	}
	local play = with(hold, {
		RightShoulder = { 86, 0, -30 },
		RightElbow = { 8, 0, 0 },
		RightWrist = { -15, 0, 0 },
	})
	local pluck = with(hold, {
		Root = { 0, 0, 0, 0, -0.12, 0 },
		Waist = { -3, 5, 0 },
		Neck = { -18, 3, 0 },
		RightShoulder = { 76, 0, -42 },
		RightElbow = { 8, 0, 0 },
		RightWrist = { -45, 0, 0 },
	})
	local flourish = with(hold, {
		Root = { 0, 0, 0, 0, -0.15, 0 },
		Waist = { 0, -15, 0 },
		Neck = { 5, -10, 0 },
		RightShoulder = { 95, 0, 70 },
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

	-- 2타: 빠르게 네 번 연타하고 오른손을 위로 털어 올리기
	local flick = with(hold, {
		Root = { 0, 0, 0, 0, -0.1, 0 },
		Waist = { 6, 12, 0 },
		Neck = { 12, 0, 0 },
		RightShoulder = { 140, 0, 35 },
		RightElbow = { 20, 0, 0 },
		RightWrist = { 20, 0, 0 },
	})
	list.strum2 = {
		{ t = 0, pose = {} },
		{ t = 0.1, ease = "out", pose = play },
		{ t = 0.15, ease = "in", pose = pluck },
		{ t = 0.2, ease = "out", pose = play },
		{ t = 0.25, ease = "in", pose = pluck },
		{ t = 0.3, ease = "out", pose = play },
		{ t = 0.35, ease = "in", pose = pluck },
		{ t = 0.4, ease = "out", pose = play },
		{ t = 0.45, ease = "in", pose = pluck },
		{ t = 0.58, ease = "back", pose = flick },
		{ t = 0.68, ease = "out", pose = flick },
		{ t = 0.92, ease = "inout", pose = {} },
	}

	-- 3타(마무리): 오른손을 높이 들었다가 줄 전체를 크게 긁어내리고, 몸을 낮추며 두 팔을 펼치기
	local high = with(hold, {
		Waist = { 8, 0, 0 },
		Neck = { 5, 0, 0 },
		RightShoulder = { 118, 0, -18 },
		RightElbow = { 30, 0, 0 },
		RightWrist = { 10, 0, 0 },
	})
	local rake = with(hold, {
		Root = { 0, 0, 0, 0, -0.25, 0 },
		Waist = { -10, 0, 0 },
		Neck = { -20, 0, 0 },
		RightShoulder = { 62, 0, -46 },
		RightElbow = { 10, 0, 0 },
		RightWrist = { -55, 0, 0 },
		RightHip = { 12, 0, 0 },
		RightKnee = { -18, 0, 0 },
	})
	local finale = with(hold, {
		Root = { 0, 0, 0, 0, -0.35, 0 },
		Waist = { -6, -18, 0 },
		Neck = { 10, -12, 0 },
		RightShoulder = { 88, 0, 92 },
		RightElbow = { 6, 0, 0 },
		RightWrist = { 0, 0, 35 },
		RightHip = { 18, 0, 0 },
		RightKnee = { -24, 0, 0 },
		LeftHip = { -12, 0, 0 },
	})
	list.strum3 = {
		{ t = 0, pose = {} },
		{ t = 0.12, ease = "out", pose = play },
		{ t = 0.24, ease = "out", pose = high },
		{ t = 0.32, ease = "in", pose = rake },
		{ t = 0.4, ease = "out", pose = rake },
		{ t = 0.54, ease = "back", pose = finale },
		{ t = 0.66, ease = "out", pose = finale },
		{ t = 0.98, ease = "inout", pose = {} },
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
-- 피격: 몸이 뒤로 훅 젖혀지며 밀렸다가, 살짝 되튀며 자세를 다잡고 돌아오기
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
	-- 되튀기: 젖혀졌던 몸이 살짝 앞으로 돌아오며 자세를 다잡는다
	{ t = 0.2, ease = "out", pose = {
		Root = { 0, 0, 0, 0, -0.05, 0.05 },
		Waist = { -5, 0, 0 },
		Neck = { -7, 0, 0 },
		RightShoulder = { 8, 0, 10 },
		LeftShoulder = { 8, 0, -10 },
		RightElbow = { 15, 0, 0 },
		LeftElbow = { 15, 0, 0 },
	} },
	{ t = 0.5, ease = "inout", pose = {} },
}

---------------------------------------------------------------------
-- 샘플링
---------------------------------------------------------------------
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

-- 관절별 늦게 따라오기 (초): 허리가 먼저 돌고 어깨 → 팔꿈치 → 손목 순으로 조금씩 늦게 따라와
-- 채찍처럼 이어지는 움직임이 된다 (모든 관절이 같은 순간에 서고 출발하면 로봇처럼 보인다).
-- 무기를 든 오른손목은 짧게 (창·부채가 몸을 뚫지 않도록 맞춘 자세에서 크게 벗어나지 않게)
Motions.LAG = {
	Root = 0,
	RightHip = 0,
	LeftHip = 0,
	Waist = 0.012,
	RightKnee = 0.012,
	LeftKnee = 0.012,
	RightShoulder = 0.016,
	LeftShoulder = 0.022,
	RightElbow = 0.028,
	LeftElbow = 0.036,
	RightWrist = 0.032,
	LeftWrist = 0.045,
	Neck = 0.05,
}
local MAX_LAG = 0.05
-- 다른 모션이 재생 중일 때 새 모션을 틀면 이 시간 동안 섞는다 (공격 도중 맞으면 뚝 끊기지 않게)
local CROSSFADE = 0.12

---------------------------------------------------------------------
-- 무기 든 자세 (걷거나 서 있을 때도 유지)
-- 캐릭터 속성 HoldPose(서버가 무기를 달 때 설정)가 있으면, 여기 적힌 관절은 걷기 애니메이션 대신
-- 이 자세로 고정된다. (걷을 때 팔을 흔들면 부채·악기가 휘청거려서)
-- 공격 모션은 이 자세에서 시작해서 이 자세로 돌아온다.
---------------------------------------------------------------------
Motions.HOLD = {
	-- 도사: 오른손 부채를 가슴 옆에 펼쳐 들고, 왼손은 뒷집
	fan = {
		RightShoulder = { 10, 0, 5 },
		RightElbow = { 60, 0, 0 },
		RightWrist = { -40, 0, 0 },
		LeftShoulder = { -15, 0, -5 },
		LeftElbow = { 70, 0, 0 },
		LeftWrist = { 0, 0, 0 },
	},
	-- 악사: 왼손으로 악기를 배 앞에 가로로 받친다
	chest = {
		LeftShoulder = { 24, 0, 12 },
		LeftElbow = { 16, 0, 0 },
		LeftWrist = { 0, 0, 0 },
	},
}

-- 키프레임 사이를 잇는 방법
-- 예전에는 구간마다 따로 가감속을 걸어서 모든 관절이 키프레임마다 멈췄다가 다시 출발했다 (로봇처럼 뚝뚝 끊김).
-- 지금은 관절마다 키프레임을 지나는 "거리"를 매끄러운 곡선(단조 3차 보간)으로 시간에 맞춘다.
--  - 지나가는 길(자세)은 키프레임 사이를 최단 회전으로 잇는 그대로라서, 무기가 몸을 뚫지 않게 맞춘 자세 검사가 그대로 유효하다.
--  - 속도만 매끄러워진다: 같은 방향으로 이어지는 키프레임은 멈추지 않고 흘러 지나가고,
--    방향이 꺾이는 곳(칼을 치켜든 꼭대기 등)과 멈춰 있는 구간에서만 속도가 0이 된다.
local function relVec(a, b)
	-- a에서 b로 가는 회전·이동을 부모 좌표 기준 6차원 벡터로 (회전은 라디안, 이동 1스터드 ≈ 0.7라디안)
	local rel = a:Inverse() * b
	local axis, ang = rel:ToAxisAngle()
	local r = a:VectorToWorldSpace(axis) * ang
	local d = (b.Position - a.Position) * 0.7
	return r, d, math.sqrt(r:Dot(r) + d:Dot(d))
end

local splineCache = setmetatable({}, { __mode = "k" })
local NO_REST = {}
local function buildTracks(m, rest)
	local names = {}
	for _, k in ipairs(m) do
		for n in pairs(k.pose) do
			names[n] = true
		end
	end
	if rest then
		for n in pairs(rest) do
			names[n] = true
		end
	end
	local n = #m
	local tracks = {}
	for name in pairs(names) do
		local cfs, s = {}, { 0 }
		for i, k in ipairs(m) do
			cfs[i] = toCF(k.pose[name] or (rest and rest[name]))
		end
		local vr, vd = {}, {}
		for i = 1, n - 1 do
			local r, d, len = relVec(cfs[i], cfs[i + 1])
			vr[i], vd[i] = r, d
			s[i + 1] = s[i] + len
		end
		local slope, sec = {}, {}
		for i = 1, n - 1 do
			local dt = m[i + 1].t - m[i].t
			sec[i] = dt > 0 and (s[i + 1] - s[i]) / dt or 0
		end
		-- 시작은 조금 빠르게 (공격 반응이 굼뜨지 않게), 끝은 완전히 멈춘다
		slope[1] = n > 1 and sec[1] * 0.6 or 0
		slope[n] = 0
		for i = 2, n - 1 do
			local a, b = sec[i - 1], sec[i]
			if a <= 1e-4 or b <= 1e-4 then
				slope[i] = 0
			else
				-- 들어오는 방향과 나가는 방향이 얼마나 같은지 (반대로 꺾이면 그 자리에서 멈춘다)
				local la = math.sqrt(vr[i - 1]:Dot(vr[i - 1]) + vd[i - 1]:Dot(vd[i - 1]))
				local lb = math.sqrt(vr[i]:Dot(vr[i]) + vd[i]:Dot(vd[i]))
				local cos = (vr[i - 1]:Dot(vr[i]) + vd[i - 1]:Dot(vd[i])) / (la * lb)
				local keep = math.clamp((cos - 0.2) / 0.6, 0, 1)
				slope[i] = 2 * a * b / (a + b) * keep
			end
		end
		tracks[name] = { cfs = cfs, s = s, m = slope }
	end
	return tracks
end

local function tracksOf(m, rest)
	local byRest = splineCache[m]
	if not byRest then
		byRest = setmetatable({}, { __mode = "k" })
		splineCache[m] = byRest
	end
	local r = rest or NO_REST
	local t = byRest[r]
	if not t then
		t = buildTracks(m, rest)
		byRest[r] = t
	end
	return t
end

-- t초 시점의 관절별 CFrame
-- rest: 키프레임에 없는 관절의 기본 자세 (무기 든 자세). 없으면 0(기본 자세)
function Motions.sample(key, t, rest)
	local m = list[key]
	if not m then
		return {}
	end
	local n = #m
	local i = n - 1
	for j = 1, n - 1 do
		if t <= m[j + 1].t then
			i = j
			break
		end
	end
	if n < 2 then
		i = 1
	end
	local t0, t1 = m[i].t, (m[i + 1] or m[i]).t
	local h = t1 - t0
	local u = h > 0 and math.clamp((t - t0) / h, 0, 1) or 1
	local u2, u3 = u * u, u * u * u
	local h00, h10, h01, h11 = 2 * u3 - 3 * u2 + 1, u3 - 2 * u2 + u, -2 * u3 + 3 * u2, u3 - u2
	local out = {}
	for name, tr in pairs(tracksOf(m, rest)) do
		local a, b = tr.cfs[i], tr.cfs[i + 1] or tr.cfs[i]
		local sa, sb = tr.s[i], tr.s[i + 1] or tr.s[i]
		local ds = sb - sa
		if ds <= 1e-5 then
			out[name] = a
		else
			local sv = h00 * sa + h10 * h * tr.m[i] + h01 * sb + h11 * h * (tr.m[i + 1] or 0)
			out[name] = a:Lerp(b, math.clamp((sv - sa) / ds, 0, 1))
		end
	end
	return out
end

---------------------------------------------------------------------
-- 재생 (클라이언트 전용)
---------------------------------------------------------------------
local active = {} -- [model] = { key, start, speed }
local jointCache = setmetatable({}, { __mode = "k" })
local touched = {} -- 지난 프레임에 움직인 관절 (다음 프레임 전에 원래대로)

local function isJoint(d)
	return d:IsA("Motor6D") or d:IsA("AnimationConstraint")
end

local function jointsOf(model)
	local j = jointCache[model]
	if j then
		return j
	end
	j = {}
	for _, d in ipairs(model:GetDescendants()) do
		if isJoint(d) then
			j[d.Name] = d
		end
	end
	jointCache[model] = j
	-- 캐릭터는 관절이 하나씩 만들어지므로(아바타 적용 등), 관절이 더 생기면 다시 찾는다
	local added, removed
	local function changed(d)
		if isJoint(d) then
			if jointCache[model] == j then
				jointCache[model] = nil
			end
			added:Disconnect()
			removed:Disconnect()
		end
	end
	added = model.DescendantAdded:Connect(changed)
	removed = model.DescendantRemoving:Connect(changed)
	return j
end

function Motions.play(model, key, speed)
	if not model or not list[key] then
		return
	end
	local now = os.clock()
	local old = active[model]
	local entry = { key = key, start = now, speed = speed or 1 }
	if old and (now - old.start) * old.speed < Motions.length(old.key) + MAX_LAG then
		-- 이전 모션이 아직 진행 중: 그 모션은 계속 흘러가게 두고 새 모션 쪽으로 섞는다
		old.from = nil
		entry.from = old
		entry.blendStart = now
	end
	active[model] = entry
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
		for joint, base in pairs(touched) do
			joint.Transform = base -- 지워진 관절에 써도 오류가 나지 않는다 (예전 Parent 확인이 이 단계 시간의 1/3이었다)
		end
		table.clear(touched)
	end)
	-- 2) 애니메이터가 돈 뒤: 모션 자세를 그 위에 곱한다
	--    무기 든 자세(HOLD)에 있는 관절은 애니메이터 값을 버리고 그 자세로 덮어쓴다
	local holdCache = {} -- [holdName] = { joint = CFrame }
	local function holdOf(model)
		local name = model:GetAttribute("HoldPose")
		local pose = name and Motions.HOLD[name]
		if not pose then
			return nil, nil
		end
		local c = holdCache[name]
		if not c then
			c = {}
			for j, v in pairs(pose) do
				c[j] = toCF(v)
			end
			holdCache[name] = c
		end
		return pose, c
	end
	local function setJoint(joint, cf, replace)
		local base = joint.Transform
		if touched[joint] == nil then
			touched[joint] = base
		end
		joint.Transform = replace and cf or cf * base
	end
	-- 관절마다 늦게 따라오는 시간만큼 앞선 시점의 자세를 뽑는다 (늦기 값이 같은 관절끼리 한 번만 계산)
	local function sampleLagged(key, t, rest)
		local byLag = {}
		local out = {}
		for name, cf in pairs(Motions.sample(key, t, rest)) do
			local lag = Motions.LAG[name] or 0
			if lag > 0 then
				local s = byLag[lag]
				if not s then
					s = Motions.sample(key, math.max(0, t - lag), rest)
					byLag[lag] = s
				end
				out[name] = s[name] or cf
			else
				out[name] = cf
			end
		end
		return out
	end
	local Players = game:GetService("Players")
	local holdBlend = setmetatable({}, { __mode = "k" }) -- [character] = { name, applied, from, t0 }
	local HOLD_BLEND = 0.22
	RunService.PreSimulation:Connect(function()
		local now = os.clock()
		for model, a in pairs(active) do
			if not model.Parent then
				active[model] = nil
				continue
			end
			local t = (now - a.start) * a.speed
			if t >= Motions.length(a.key) + MAX_LAG then
				active[model] = nil
				continue
			end
			local joints = jointsOf(model)
			local holdPose = holdOf(model)
			local pose = sampleLagged(a.key, t, holdPose)
			-- 섞기: 이전 모션 자세 → 새 모션 자세
			local f = a.from
			if f and a.blendStart then
				local k = (now - a.blendStart) / CROSSFADE
				if k >= 1 then
					a.from = nil
				else
					k = k * k * (3 - 2 * k)
					local fromPose = sampleLagged(f.key, (now - f.start) * f.speed, holdPose)
					for name, cf in pairs(fromPose) do
						pose[name] = cf:Lerp(pose[name] or CFrame.identity, k) -- 새 모션에 없는 관절은 기본 자세로
					end
				end
			end
			for name, cf in pairs(pose) do
				local joint = joints[name]
				if joint then
					setJoint(joint, cf, holdPose ~= nil and holdPose[name] ~= nil)
				end
			end
		end
		-- 공격 중이 아닌 캐릭터: 무기 든 자세 유지
		-- 무기를 바꾸거나 빼서 든 자세가 바뀌면 0.22초 동안 이전 자세에서 새 자세(또는 걷기 애니메이션)로 섞는다
		for _, p in ipairs(Players:GetPlayers()) do
			local char = p.Character
			if char and not active[char] then
				local name = char:GetAttribute("HoldPose")
				local _, cfs = holdOf(char)
				local hb = holdBlend[char]
				if not hb then
					hb = { name = name, applied = {} }
					holdBlend[char] = hb
				end
				if hb.name ~= name then
					hb.from, hb.t0, hb.name = hb.applied, now, name
				end
				local joints = jointsOf(char)
				local applied = {}
				local k = hb.from and math.clamp((now - hb.t0) / HOLD_BLEND, 0, 1) or 1
				if k < 1 then
					k = k * k * (3 - 2 * k)
					for jn, fcf in pairs(hb.from) do
						local joint = joints[jn]
						if joint then
							local v = fcf:Lerp((cfs and cfs[jn]) or joint.Transform, k)
							setJoint(joint, v, true)
							applied[jn] = v
						end
					end
					for jn, cf in pairs(cfs or {}) do
						local joint = joints[jn]
						if joint and not hb.from[jn] then
							local v = joint.Transform:Lerp(cf, k)
							setJoint(joint, v, true)
							applied[jn] = v
						end
					end
				else
					hb.from = nil
					for jn, cf in pairs(cfs or {}) do
						local joint = joints[jn]
						if joint then
							setJoint(joint, cf, true)
							applied[jn] = cf
						end
					end
				end
				hb.applied = applied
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
