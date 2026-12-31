-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > MonsterAnim
-- 몬스터가 움직일 때 다리·팔·꼬리(Motor6D 이름 "Swing")를 흔든다. (내 화면에서만, 서버 부담 없음)
-- Mode "bend" 관절(무릎·팔꿈치)은 한쪽으로만 굽는다: 다리가 앞으로 나갈 때 무릎을 접어 발을 든다.
-- 가까이(ANIM_RANGE) 있는 몬스터만 계산하고, 멈추면 천천히 제자리로 돌아온다.
-- 공격: 서버가 모델 속성 "Attack"을 1씩 올리면 공격 동작을 한 번 한다.
--   사람형은 오른팔을 치켜들었다 내리치고, 네발 짐승은 앞발을 들어 할퀴고, 전갈은 집게를 휘두른다.
-- 멈춰 있을 때도 꼬리·뱀 몸통은 천천히 살랑인다.
-- 머리(Head)·턱(Jaw)·귀(Ear) 관절 (2026-12-31): 걸을 때 머리가 걸음 박자로 끄덕이고, 서 있으면 숨쉬며 두리번거린다.
--   네발 짐승은 예비 동작에서 머리를 치켜들며 입을 벌렸다가 내리칠 때 머리를 내밀며 턱을 콱 다물고,
--   포효 때는 고개를 쳐들고 입을 크게 벌리며 귀를 뒤로 젖힌다. 뛸 때는 헐떡이고, 가끔 귀를 털썩 턴다.
-- 죽으면: 옆으로 쓰러지고 → 몸이 흐려지며 → 혼백(빛 알갱이)이 피어오른다. (서버는 2초 뒤 모델을 지운다)
-- 박진감 연출:
--   "Roar"   (처음 노릴 때) : 머리 위 붉은 "!" + 발밑 충격파 + 몸을 치켜든다. 가까우면 화면이 울린다
--   "Windup" (공격 예비)    : 몸이 붉게 번쩍이며 팔·앞발을 치켜든 채 멈춘다 → 이때 보법으로 빠지면 회피
--   "Attack" (내리치기)     : 치켜든 자세에서 바로 내리친다. 큰 몬스터가 가까이서 치면 화면이 흔들린다
--   내가 쓰러뜨린 몬스터는 짧게 화면이 울린다

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CameraFx = require(ReplicatedStorage:WaitForChild("CameraFx"))
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))
local localPlayer = Players.LocalPlayer

local folder = workspace:WaitForChild("Monsters")
local ANIM_RANGE = require(game:GetService("ReplicatedStorage"):WaitForChild("Device")).lowFx and 85 or 120 -- 가벼운 그래픽이면 85
local SPEED_FOR_FULL = 10 -- 이 속도(스터드/초) 이상이면 최대로 흔든다
local IDLE_PARTS = { Tail = true, TailCurl = true, Tail2 = true, TailTip = true } -- 멈춰 있어도 살랑이는 부위 (꼬리 마디는 늦게 따라 물결친다)
local ATTACK_TIME = 0.42 -- 공격 동작 길이 (초)
-- 공격 때 더하는 각도 (라디안). t: 동작 진행 0~1 — 앞 45% 동안 치켜들고, 나머지 동안 내리친다.
-- X축 + 회전 = 팔·다리 끝이 앞(-Z)으로 나간다.
-- 치켜들기는 천천히 들어 올렸다가 꼭대기에서 잠깐 버티고(smoothstep), 내리치기는 앞 30% 동안 가속하며 단숨에 내려온 뒤
-- 반대쪽으로 조금 지나쳤다가(따라 휘두르기) 천천히 제자리로 돌아온다.
-- 공격 동작 종류 (서버가 모델 속성 "AtkStyles" = "thrust,sweep,chop" 처럼 주면 칠 때마다 다음 것으로)
--   chop 내리치기(기본) · thrust 찌르기 · sweep 옆으로 휩쓸기 · double 두 팔 내리치기 · palm 두 손 장풍
--   kick 발차기 · uppercut 올려베기 · backhand 되베기 · flurry 좌우 연타 · slam 땅 내려찍기.  돌려주는 값: x(앞뒤 각도), z(옆 각도 — 팔 바깥쪽이 +)
local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function attackStyled(j, t, style)
	local up = smooth(t / 0.45) -- 예비(들어 올리기)
	local d = t > 0.45 and (t - 0.45) / 0.55 or 0 -- 치기 진행
	local hs = d < 0.3 and smooth(d / 0.3) or 1 -- 한 번에 뻗기
	local env = d < 0.3 and 1 or 1 - smooth((d - 0.3) / 0.7) -- 뻗은 뒤 제자리로
	local hit = d > 0
	local name = j.part
	local side = (name == "Arm1") and -1 or 1
	local onArm2 = name == "Arm2"
	local foreOf2 = name == "Forearm" and j.parentName == "Arm2"
	local foreOf1 = name == "Forearm" and j.parentName == "Arm1"
	if j.quad then
		return 0, 0
	end
	if style == "thrust" then
		-- 뒤로 당겼다가 곧게 찌른다
		if onArm2 then
			return hit and (-0.5 + 2.1 * hs) * env or -0.5 * up, 0
		elseif foreOf2 then
			return hit and 0.8 * (1 - hs) * env or 0.8 * up, 0
		elseif name == "Arm1" then
			return 0.5 * up * env, 0
		end
	elseif style == "sweep" then
		-- 팔을 바깥으로 벌렸다가 몸 앞을 가로질러 휩쓴다
		if onArm2 then
			local x = 1.3 * (hit and env or up)
			local z = hit and (1.1 - 2.0 * hs) * env or 1.1 * up
			return x, z * side
		elseif foreOf2 then
			return 0.3 * (hit and env or up), 0
		elseif name == "Arm1" then
			return 0.3 * up * env, -0.3 * up * env
		end
	elseif style == "double" then
		-- 두 팔(쌍검)을 함께 치켜들었다 내리친다
		if onArm2 or name == "Arm1" then
			return hit and 2.1 * (1 - hs) * env + (hit and -0.3 * (1 - env) or 0) or 2.1 * up, 0.2 * up * side
		elseif foreOf2 or foreOf1 then
			return 0.7 * up * (hit and (1 - hs) or 1), 0
		end
	elseif style == "palm" then
		-- 두 손을 가슴으로 모았다가 앞으로 밀어 낸다 (장풍)
		if onArm2 or name == "Arm1" then
			return hit and (0.6 + 0.9 * hs) * env or 0.6 * up, hit and 0 or -0.25 * up * side
		elseif foreOf2 or foreOf1 then
			return hit and 1.2 * (1 - hs) * env or 1.2 * up, 0
		end
	elseif style == "kick" then
		-- 무릎을 들었다가 앞으로 걷어찬다 (팔은 가드)
		if name == "Leg2" then
			return hit and (0.6 + 1.0 * hs) * env or 0.6 * up, 0
		elseif name == "Shin" and j.parentName == "Leg2" then
			return hit and 0 or 0.9 * up, 0
		elseif name == "Arm1" or onArm2 then
			return 0.6 * up * env, 0
		end
	elseif style == "uppercut" then
		-- 낮게 끌어내렸다가 아래에서 위로 올려 벤다
		if onArm2 then
			return hit and (-0.6 + 3.1 * hs) * env or -0.6 * up, 0
		elseif foreOf2 then
			return 0.4 * (hit and hs * env or up), 0
		end
	elseif style == "backhand" then
		-- 병기를 반대편 어깨 너머로 감아 들었다가 바깥으로 되베기
		if onArm2 then
			local x = 1.2 * (hit and env or up)
			local z = hit and (-1.0 + 2.3 * hs) * env or -1.0 * up
			return x, z * side
		elseif foreOf2 then
			return 0.6 * (hit and (1 - hs) * env or up), 0
		elseif name == "Arm1" then
			return 0.3 * up * env, 0.35 * up * env * side
		end
	elseif style == "flurry" then
		-- 두 팔을 당겨 모았다가 오른손·왼손 차례로 빠르게 지른다 (할퀴기 연타)
		local function jab(a, b)
			local u = math.clamp((d - a) / (b - a), 0, 1)
			return math.sin(math.pi * u)
		end
		if onArm2 then
			return hit and (-0.3 + 2.0 * jab(0, 0.45)) or -0.3 * up, 0
		elseif foreOf2 then
			return hit and 1.0 * (1 - jab(0, 0.45)) or 1.0 * up, 0
		elseif name == "Arm1" then
			return hit and (-0.3 + 2.0 * jab(0.35, 0.8)) or -0.3 * up, 0
		elseif foreOf1 then
			return hit and 1.0 * (1 - jab(0.35, 0.8)) or 1.0 * up, 0
		end
	elseif style == "slam" then
		-- 두 팔을 머리 위로 크게 들었다가 땅을 내려찍으며 무릎을 굽힌다
		if onArm2 or name == "Arm1" then
			return hit and (2.6 * (1 - hs) - 0.35 * hs) * env or 2.6 * up, 0.15 * up * side
		elseif foreOf2 or foreOf1 then
			return 0.5 * up * (hit and (1 - hs) or 1), 0
		elseif name == "Leg1" or name == "Leg2" then
			return 0.45 * (hit and hs * env or 0), 0
		elseif name == "Shin" and (j.parentName == "Leg1" or j.parentName == "Leg2") then
			return 0.9 * (hit and hs * env or 0), 0
		end
	end
	return nil
end

local function attackPose(j, t, style)
	if style and style ~= "chop" then
		local x, z = attackStyled(j, t, style)
		if x then
			return x, z
		end
		if not j.quad and (j.part == "Arm1" or j.part == "Arm2" or j.part == "Forearm" or j.part == "Leg2" or j.part == "Shin") then
			return 0, 0
		end
	end
	local u = math.min(t / 0.45, 1)
	local up = u * u * (3 - 2 * u)
	local d = t > 0.45 and (t - 0.45) / 0.55 or 0 -- 내리치기 진행
	local strike, follow = 1, 0
	if d > 0 then
		if d < 0.3 then
			local x = d / 0.3
			strike = 1 - x * x
		else
			strike = 0
			follow = math.sin(math.pi * (d - 0.3) / 0.7)
		end
	end
	local name = j.part
	if name == "Arm2" then
		return 2.2 * up * strike - 0.4 * follow
	elseif name == "Forearm" and j.parentName == "Arm2" then
		return 0.9 * up * strike
	elseif name == "Arm1" then
		return 0.4 * up * strike
	elseif j.quad and (name == "Leg1" or name == "Leg2") then
		return 1.1 * up * strike -- 앞발을 들었다가 할퀴며 내린다
	elseif j.quad and name == "Shin" and (j.parentName == "Leg1" or j.parentName == "Leg2") then
		return 0.8 * up * strike
	elseif name:sub(1, 4) == "Claw" then
		return (name == "Claw1" and -1 or 1) * 0.7 * math.sin(math.pi * t)
	end
	return 0
end

---------------------------------------------------------------------
-- 몬스터 스킬 효과음: start = 기를 모을 때(스킬 시작), hit = 때리는 순간("Attack" 신호)
--   { 소리, 높낮이, [소리, 높낮이, 늦게(초)] ... } — 큰 술법은 두 소리를 겹친다
--   "slam_<몬스터>"(지역 보스·장로 내려찍기)는 표에 없으면 SLAM 기본값. 몸집이 작을수록 높게 낸다
---------------------------------------------------------------------
local SKILL_SFX = {
	-- 사람 무인의 초식 (천마·비무 상대·호법 무사): 짐승 포효 대신 기합("kiai" = 기합 넷 중 하나)
	gunrim = { start = { "kiai", 0.95, "cast", 0.6, 0.15 }, hit = { "boom", 0.95 } }, -- 천마군림: 부양 → 내려찍기
	pacheon = { start = { "kiai", 1.0, "cast", 0.7, 0.1 }, hit = { "spin", 1.0, "whoosh", 0.8, 0.08, "slash", 1.05, 0.18 } }, -- 천마파천: 회전베기
	geomgang = { start = { "kiai", 1.05, "cast", 0.85, 0.1 }, hit = { "slash", 1.1, "whoosh", 1.15, 0.05 } }, -- 천마검강: 부채꼴 검기
	hyeolu = { start = { "kiai", 0.95, "cast", 0.55, 0.15 }, hit = { "whoosh", 1.3, "boom", 1.4, 0.1 } }, -- 혈우: 하늘에서 핏방울
	sohwan = { start = { "kiai", 0.9, "cast", 0.5, 0.25 } }, -- 혈영소환
	haeche = { start = { "kiai", 0.85, "rumble", 0.85, 0.2, "cast", 0.45, 0.4 }, hit = { "boom", 0.75, "rumble", 1.0, 0.15 } }, -- 천마해체대법
	slam_boss_tiger = { start = { "roar", 1.15 }, hit = { "boom", 1.05 } }, -- 백호왕: 포효 → 덮치기
	slam_boss_jiangshi = { start = { "cast", 0.5 }, hit = { "boom", 0.9 } }, -- 천년 강시: 기괴한 부양
	slam_boss_serpent = { start = { "roar", 1.45, "whoosh", 0.7, 0.3 }, hit = { "boom", 1.15 } }, -- 만독사왕: 쉭 하는 포효 → 덮치기
	slam_boss_bloodtao = { start = { "kiai", 1.0, "cast", 0.6, 0.15 }, hit = { "slash", 1.1, "boom", 1.0, 0.08 } }, -- 혈운도인: 혈기 모으기 → 비검과 함께 내리꽂힘
	slam_boss_heuksa = { start = { "kiai", 0.85, "whoosh", 0.8, 0.1 }, hit = { "slash", 0.95, "boom", 1.1, 0.06 } }, -- 흑사채주: 기합 → 쌍도와 함께 내리찍기
}
-- 지역 보스 고유 초식: 보스마다 다른 소리 (산적왕 = 거친 포효, 백호 = 짐승 울음·발톱, 수로채주 = 화포·쇠닻, 사왕 = 쉭쉭, 혈운 = 징·비검, 강시 = 비명)
for k, v in pairs({
	bandit_leap = { start = { "kiai", 0.9 }, hit = { "boom", 1.15 } },
	bandit_spin = { start = { "kiai", 0.9, "whoosh", 0.85, 0.1 }, hit = { "spin", 0.8, "whoosh", 1.0, 0.15 } },
	bandit_charge = { start = { "kiai", 0.95, "rumble", 1.5, 0.1 }, hit = { "hit", 0.8, "boom", 1.3, 0.05 } },
	tiger_roar = { start = { "roar", 0.85, "rumble", 0.8, 0.3 }, hit = { "roar", 0.7 } },
	tiger_pounce = { start = { "whoosh", 1.3 }, hit = { "boom", 0.95 } },
	tiger_claw = { start = { "slash", 0.7 }, hit = { "slash", 0.6, "slash", 0.75, 0.08 } },
	pirate_cannon = { start = { "cast", 0.5 }, hit = { "boom", 0.7, "boom", 0.9, 0.15, "boom", 1.1, 0.3 } },
	pirate_anchor = { start = { "kiai", 0.85, "whoosh", 0.6, 0.2 }, hit = { "boom", 0.8, "hit", 0.6, 0.05 } },
	pirate_wave = { start = { "kiai", 0.85, "rumble", 0.7, 0.1 }, hit = { "whoosh", 0.55, "boom", 0.6, 0.1 } },
	serpent_spit = { start = { "roar", 1.7 }, hit = { "fan", 0.6, "whoosh", 1.6, 0.05 } },
	serpent_tail = { start = { "whoosh", 0.5 }, hit = { "boom", 0.75 } },
	serpent_bog = { start = { "rumble", 1.6, "cast", 0.4, 0.2 }, hit = { "boom", 1.45 } },
	blood_swords = { start = { "kiai", 1.0, "cast", 0.9, 0.15, "slash", 1.3, 0.4 }, hit = { "whoosh", 1.25, "slash", 1.1, 0.06 } },
	blood_rain = { start = { "kiai", 0.95, "rumble", 1.2, 0.15 }, hit = { "whoosh", 1.4, "boom", 1.6, 0.08 } },
	blood_bagua = { start = { "kiai", 0.9, "cast", 0.5, 0.3 }, hit = { "boom", 0.85, "rumble", 1.1, 0.1 } },
	jiang_leap = { start = { "cast", 0.45 }, hit = { "boom", 0.75 } },
	jiang_miasma = { start = { "rumble", 0.6, "fan", 0.5, 0.2 }, hit = { "whoosh", 0.5 } },
	jiang_wail = { start = { "roar", 1.9 }, hit = { "boom", 1.5 } },
	-- 좌호법(권): 묵직한 주먹 소리 · 우호법(창): 날카로운 찌르기·회전
	fist_dash = { start = { "kiai", 0.9, "whoosh", 1.0, 0.15 }, hit = { "punch", 0.9, "boom", 1.25, 0.04 } },
	fist_wave = { start = { "kiai", 0.95, "cast", 0.8, 0.1 }, hit = { "punch", 1.0, "whoosh", 0.9, 0.05, "punch", 0.85, 0.14 } },
	fist_quake = { start = { "kiai", 0.85 }, hit = { "boom", 0.7, "rumble", 0.9, 0.08 } },
	fist_leap = { start = { "kiai", 0.95, "whoosh", 1.2, 0.1 }, hit = { "punch", 0.8, "boom", 1.05, 0.05 } },
	spear_thrust = { start = { "kiai", 1.0, "cast", 1.1, 0.25 }, hit = { "thrust", 1.1, "whoosh", 1.5, 0.04 } },
	spear_spin = { start = { "kiai", 1.0, "whoosh", 0.75, 0.1 }, hit = { "spin", 1.0, "whoosh", 1.2, 0.12, "slash", 1.0, 0.24 } },
	spear_rain = { start = { "kiai", 0.95, "cast", 0.65, 0.15, "whoosh", 1.6, 0.3 }, hit = { "thrust", 1.4, "boom", 1.4, 0.1 } },
	spear_charge = { start = { "kiai", 1.05 }, hit = { "thrust", 0.95, "hit", 0.9, 0.05 } },
}) do
	SKILL_SFX[k] = v
end
local SLAM = { start = { "roar", 1.0 }, hit = { "boom", 1.1 } }
local function playSet(set, model)
	local r = model.PrimaryPart
	if not (set and r) then
		return
	end
	-- 몸집에 따라 높낮이 (큰 보스 = 낮고 묵직하게)
	local size = r.Size.Y
	local pitchMul = math.clamp(6 / math.max(size, 3), 0.8, 1.35)
	local i = 1
	while set[i] do
		local name, pitch = set[i], set[i + 1]
		local delay = (i > 1) and set[i + 2] or 0
		local step = (i > 1) and 3 or 2
		task.delay(delay, function()
			if r.Parent then
				if name == "kiai" then
					-- 기합: 무인마다 정해진 목소리(Sfx.kiai who=모델), 사람 목소리라 몸집 따라 너무 낮아지지 않게
					Sfx.kiai("mid", r.Position, pitch * math.clamp(pitchMul, 0.9, 1.1), 1.15, model)
					return
				end
				Sfx.play3D(name, r.Position, pitch * pitchMul * (0.96 + math.random() * 0.08), 1.15)
			end
		end)
		i += step
	end
end
local function skillSfx(model, name, phase)
	local def = SKILL_SFX[name] or (name and name:sub(1, 5) == "slam_" and SLAM)
	if def then
		playSet(def[phase], model)
	end
end

local states = setmetatable({}, { __mode = "k" }) -- [model] = { joints, last, phase, amount }
local dying = setmetatable({}, { __mode = "k" })
local hooked = setmetatable({}, { __mode = "k" }) -- 공격 신호를 이미 연결한 모델

---------------------------------------------------------------------
-- 보스 스킬 동작: 서버가 "SkillName"·"SkillTime"을 정하고 "Skill"을 1 올리면 그 스킬 동작을 한다.
--   charge(기 모으기, SkillTime초) → 서버의 "Attack" 신호에 맞춰 hit(내려찍기·회전·베기) → 제자리
--   cast 스킬은 때리는 순간 없이 SkillTime 동안 시전 동작만 한다 (혈우·혈영소환)
-- joint(j, ph, u, now): 관절별 더할 각도 x(앞뒤), z(옆으로; sx 쪽이 바깥) / body(ph, u, size, now): 몸 전체 CFrame
-- 몸 전체 움직임(도약·회전·공중 부양)은 히트박스를 내 화면에서만 옮겨 그린다 (판정은 서버 위치 그대로)
---------------------------------------------------------------------
local function E(u)
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function lerp(a, b, t)
	return a + (b - a) * t
end
-- 관절이 어느 쪽인지: 왼쪽(-1)·오른쪽(1). 팔꿈치·무릎은 붙은 팔·다리를 따른다
local function sideOf(j)
	local n = (j.part == "Forearm" or j.part == "Shin") and j.parentName or j.part
	return (n == "Arm1" or n == "Leg1" or n == "Leg3") and -1 or 1
end
local function kind(j)
	local n = j.part
	if n == "Forearm" then
		return "elbow"
	elseif n == "Shin" then
		local p = j.parentName
		return (j.quad and (p == "Leg1" or p == "Leg2")) and "fshin" or (j.quad and "hshin" or "knee")
	elseif n == "Arm1" or n == "Arm2" then
		return "arm"
	elseif n == "Leg1" or n == "Leg2" then
		return j.quad and "fleg" or "leg"
	elseif n == "Leg3" or n == "Leg4" then
		return "hleg"
	end
end
-- hit 진행 v를 두 토막으로: s = 내려치는 순간(앞 cut), r = 제자리로 돌아오기(나머지)
local function split(v, cut)
	return E(v / cut), (v <= cut) and 0 or E((v - cut) / (1 - cut))
end

local SKILLS = {}

-- 산적왕 흑호: 양날 도끼를 머리 위로 치켜들고 웅크렸다가 → 뛰어올라 → 내려찍는다
SKILLS.slam_boss_bandit = {
	hit = 0.85,
	joint = function(j, ph, u)
		local k = kind(j)
		if ph == "charge" then
			local c, jump = E(u / 0.7), E((u - 0.7) / 0.3)
			if k == "arm" then
				return 2.7 * c, sideOf(j) * -0.25 * c
			elseif k == "elbow" then
				return 0.7 * c
			elseif k == "leg" then
				return lerp(0.5 * c, 1.0, jump)
			elseif k == "knee" then
				return lerp(-0.9 * c, -1.4, jump)
			end
		else
			local s, r = split(u, 0.16)
			if k == "arm" then
				return lerp(2.7, 0.35, s) * (1 - r), sideOf(j) * -0.25 * (1 - s)
			elseif k == "elbow" then
				return 0.7 * (1 - s)
			elseif k == "leg" then
				return lerp(1.0, 0.8, s) * (1 - r)
			elseif k == "knee" then
				return lerp(-1.4, -1.3, s) * (1 - r)
			end
		end
	end,
	body = function(ph, u, size)
		if ph == "charge" then
			local c, jump = E(u / 0.7), E((u - 0.7) / 0.3)
			return CFrame.new(0, -0.08 * size * c * (1 - jump) + 0.5 * size * jump, 0) * CFrame.Angles(0.18 * c * (1 - jump) + 0.1 * jump, 0, 0)
		end
		local s, r = split(u, 0.16)
		local y = 0.5 * size * (1 - s) - 0.12 * size * s * (1 - r)
		return CFrame.new(0, y, -0.15 * size * s * (1 - r)) * CFrame.Angles(lerp(0.1, -0.35, s) * (1 - r), 0, 0)
	end,
}

-- 백호왕: 몸을 낮춰 웅크렸다가 앞발을 치켜들고 일어서 → 앞으로 덮쳐 내리찍는다
SKILLS.slam_boss_tiger = {
	hit = 0.9,
	joint = function(j, ph, u)
		local k = kind(j)
		if ph == "charge" then
			local c, rear = E(u / 0.6), E((u - 0.6) / 0.4)
			if k == "fleg" then
				return lerp(-0.3 * c, 1.4, rear)
			elseif k == "fshin" then
				return 0.9 * rear
			elseif k == "hleg" then
				return 0.5 * c
			elseif k == "hshin" then
				return -0.6 * c
			end
		else
			local a = E(u / 0.35)
			local r = u <= 0.35 and 0 or E((u - 0.35) / 0.65)
			if k == "fleg" then
				return lerp(1.4, -0.5, a) * (1 - r)
			elseif k == "fshin" then
				return 0.9 * (1 - a) * (1 - r)
			elseif k == "hleg" then
				return lerp(0.5, -0.7, a) * (1 - r)
			elseif k == "hshin" then
				return -0.6 * (1 - a) * (1 - r)
			end
		end
	end,
	body = function(ph, u, size)
		if ph == "charge" then
			local c, rear = E(u / 0.6), E((u - 0.6) / 0.4)
			return CFrame.new(0, -0.12 * size * c * (1 - rear) + 0.08 * size * rear, 0) * CFrame.Angles(-0.08 * c * (1 - rear) + 0.5 * rear, 0, 0)
		end
		local a = math.min(u / 0.35, 1)
		local r = u <= 0.35 and 0 or E((u - 0.35) / 0.65)
		local h = math.sin(math.pi * a) * 0.35 * size
		return CFrame.new(0, h, -0.55 * size * E(a) * (1 - r)) * CFrame.Angles(lerp(0.5, -0.3, E(a)) * (1 - r), 0, 0)
	end,
}

-- 천년 강시: 두 팔을 벌린 채 천천히 떠올라 한 바퀴 돌고 → 땅으로 내리꽂힌다
SKILLS.slam_boss_jiangshi = {
	hit = 0.8,
	joint = function(j, ph, u, now)
		local k = kind(j)
		if ph == "charge" then
			local c = E(u)
			if k == "arm" then
				return 0.5 * c + math.sin(now * 30) * 0.04 * c, sideOf(j) * 1.0 * c
			elseif k == "leg" then
				return -0.2 * c
			end
		else
			local s, r = split(u, 0.15)
			if k == "arm" then
				return lerp(0.5, -1.1, s) * (1 - r), sideOf(j) * 1.0 * (1 - s)
			elseif k == "leg" then
				return lerp(-0.2, 0.7, s) * (1 - r)
			elseif k == "knee" then
				return -1.0 * s * (1 - r)
			end
		end
	end,
	body = function(ph, u, size, now)
		if ph == "charge" then
			local c = E(u)
			return CFrame.new(0, 0.5 * size * c, 0) * CFrame.Angles(math.sin(now * 25) * 0.025 * c, math.pi * 2 * c, 0)
		end
		local s, r = split(u, 0.15)
		return CFrame.new(0, 0.5 * size * (1 - s) - 0.14 * size * s * (1 - r), 0) * CFrame.Angles(-0.25 * s * (1 - r), 0, 0)
	end,
}

-- 장강수로채주: 산적왕처럼 작살창을 치켜들고 뛰어올라 내리찍는다
SKILLS.slam_boss_pirate = SKILLS.slam_boss_bandit
-- 만독사왕: 백호왕처럼 몸을 웅크렸다가 덮친다 / 혈운도인: 천년 강시처럼 떠올라 돌다가 내리꽂힌다
SKILLS.slam_boss_serpent = SKILLS.slam_boss_tiger
SKILLS.slam_boss_bloodtao = SKILLS.slam_boss_jiangshi
-- 흑사채주: 산적왕처럼 뛰어올라 쌍도로 내리찍는다
SKILLS.slam_boss_heuksa = SKILLS.slam_boss_bandit

-- 천마군림: 두 팔을 하늘로 벌리고 떠올랐다가 → 땅을 내리찍는다
SKILLS.gunrim = {
	hit = 0.8,
	joint = function(j, ph, u)
		local k = kind(j)
		if ph == "charge" then
			local c = E(u)
			if k == "arm" then
				return 0.5 * c, sideOf(j) * 1.6 * c
			elseif k == "elbow" then
				return 0.3 * c
			elseif k == "leg" then
				return -0.15 * c
			end
		else
			local s, r = split(u, 0.15)
			if k == "arm" then
				return lerp(0.5, 1.1, s) * (1 - r), sideOf(j) * 1.6 * (1 - s) * (1 - r)
			elseif k == "elbow" then
				return 0.3 * (1 - r)
			elseif k == "leg" then
				return 0.8 * s * (1 - r)
			elseif k == "knee" then
				return -1.2 * s * (1 - r)
			end
		end
	end,
	body = function(ph, u, size, now)
		if ph == "charge" then
			local c = E(u)
			return CFrame.new(0, 0.35 * size * c + math.sin(now * 6) * 0.03 * size * c, 0) * CFrame.Angles(0.2 * c, 0, 0)
		end
		local s, r = split(u, 0.15)
		return CFrame.new(0, 0.35 * size * (1 - s) - 0.1 * size * s * (1 - r), 0) * CFrame.Angles(lerp(0.2, -0.35, s) * (1 - r), 0, 0)
	end,
}

-- 천마파천: 검을 뒤로 끌며 몸을 비틀었다가 → 검을 펼친 채 한 바퀴 휘돈다
SKILLS.pacheon = {
	hit = 0.9,
	joint = function(j, ph, u)
		local k = kind(j)
		local sx = sideOf(j)
		if ph == "charge" then
			local c = E(u)
			if k == "arm" then
				if sx > 0 then
					return -0.9 * c, 0.5 * c -- 오른팔: 검을 뒤로
				end
				return 1.2 * c, 0.6 * c -- 왼팔: 앞으로 가로질러
			elseif k == "leg" then
				return sx * 0.4 * c
			elseif k == "knee" then
				return -0.5 * c
			end
		else
			local s, r = split(u, 0.5)
			if k == "arm" then
				local x0, z0 = sx > 0 and -0.9 or 1.2, sx > 0 and 0.5 or 0.6
				return lerp(x0, 0.3, s) * (1 - r), lerp(z0, sx * 1.5, s) * (1 - r)
			elseif k == "leg" then
				return sx * 0.4 * (1 - s)
			elseif k == "knee" then
				return -0.5 * (1 - s)
			end
		end
	end,
	body = function(ph, u, size)
		if ph == "charge" then
			local c = E(u)
			return CFrame.new(0, -0.06 * size * c, 0) * CFrame.Angles(0, 0.8 * c, 0)
		end
		local a = math.min(u / 0.5, 1)
		local yaw = 0.8 - (0.8 + math.pi * 2) * E(a)
		return CFrame.new(0, 0.12 * size * math.sin(math.pi * a), 0) * CFrame.Angles(0, yaw, 0)
	end,
}

-- 천마검강: 거대한 검을 두 손으로 머리 위로 치켜들었다가 → 앞으로 내딛으며 내려벤다
SKILLS.geomgang = {
	hit = 0.75,
	joint = function(j, ph, u)
		local k = kind(j)
		local sx = sideOf(j)
		if ph == "charge" then
			local c = E(u)
			if k == "arm" then
				return 2.9 * c, sx * -0.3 * c
			elseif k == "elbow" then
				return 0.4 * c
			elseif k == "leg" then
				return (sx < 0 and 0.3 or -0.4) * c
			end
		else
			local s, r = split(u, 0.15)
			if k == "arm" then
				return lerp(2.9, 0.3, s) * (1 - r), sx * -0.3 * (1 - r)
			elseif k == "elbow" then
				return 0.4 * (1 - s)
			elseif k == "leg" then
				return lerp(sx < 0 and 0.3 or -0.4, sx < 0 and 0.9 or -0.5, s) * (1 - r)
			elseif k == "knee" then
				return (sx < 0 and -0.8 or -0.2) * s * (1 - r)
			end
		end
	end,
	body = function(ph, u, size)
		if ph == "charge" then
			local c = E(u)
			return CFrame.new(0, 0.05 * size * c, 0.08 * size * c) * CFrame.Angles(0.15 * c, 0, 0)
		end
		local s, r = split(u, 0.15)
		return CFrame.new(0, -0.05 * size * s * (1 - r), lerp(0.08, -0.3, s) * size * (1 - r)) * CFrame.Angles(lerp(0.15, -0.4, s) * (1 - r), 0, 0)
	end,
}

-- 혈우: 떠올라 한 팔을 하늘로 뻗고, 피비가 떨어질 때마다(0.8초마다) 팔을 내리치며 천천히 한 바퀴 돈다
local function inOut(u)
	return E(u / 0.12) * (1 - E((u - 0.86) / 0.14))
end
SKILLS.hyeolu = {
	cast = true,
	joint = function(j, ph, u, now, el)
		local k = kind(j)
		local e = inOut(u)
		local pulse = math.exp(-((el or 0) % 0.8) * 6) * e -- 매 0.8초 팔을 내리친다
		if k == "arm" then
			if sideOf(j) > 0 then
				return (3.0 - 0.9 * pulse) * e, 0.2 * e
			end
			return 0.4 * e, -1.2 * e
		elseif k == "elbow" then
			return 0.3 * pulse
		elseif k == "leg" then
			return -0.15 * e
		end
	end,
	body = function(ph, u, size)
		local e = inOut(u)
		return CFrame.new(0, 0.25 * size * e, 0) * CFrame.Angles(0.1 * e, math.pi * 2 * E(u), 0)
	end,
}

-- 혈영소환: 두 팔을 하늘로 활짝 펼치고 고개를 젖힌다
SKILLS.sohwan = {
	cast = true,
	joint = function(j, ph, u)
		local k = kind(j)
		local e = inOut(u)
		if k == "arm" then
			return 0.6 * e, sideOf(j) * 2.0 * e
		elseif k == "elbow" then
			return 0.5 * e
		end
	end,
	body = function(ph, u, size)
		local e = inOut(u)
		return CFrame.new(0, 0.15 * size * e, 0) * CFrame.Angles(0.25 * e, 0, 0)
	end,
}

-- 천마해체대법: 가부좌로 떠올라 두 바퀴 돌며 기를 모으고(갈수록 떨린다) → 사지를 펼치며 폭발, 내려앉는다
SKILLS.haeche = {
	hit = 1.2,
	joint = function(j, ph, u, now)
		local k = kind(j)
		if ph == "charge" then
			local c = E(u / 0.3)
			local shake = math.sin(now * 37) * 0.08 * u
			if k == "arm" then
				return 1.3 * c + shake, sideOf(j) * -0.5 * c
			elseif k == "elbow" then
				return 0.9 * c
			elseif k == "leg" then
				return 1.4 * c
			elseif k == "knee" then
				return -2.0 * c
			end
		else
			local s, r = split(u, 0.2)
			if k == "arm" then
				return lerp(1.3, 0.4, s) * (1 - r), sideOf(j) * lerp(-0.5, 2.2, s) * (1 - r)
			elseif k == "elbow" then
				return 0.9 * (1 - s)
			elseif k == "leg" then
				return lerp(1.4, -0.2, s) * (1 - r)
			elseif k == "knee" then
				return -2.0 * (1 - s)
			end
		end
	end,
	body = function(ph, u, size, now)
		if ph == "charge" then
			local c = E(u / 0.3)
			local jit = math.noise(now * 9, 1.7) * 0.06 * size * u
			return CFrame.new(jit, 0.55 * size * c, math.noise(now * 9, 4.1) * 0.06 * size * u) * CFrame.Angles(math.sin(now * 33) * 0.05 * u, math.pi * 4 * E(u), 0)
		end
		local s = E(u / 0.2)
		local fall = E((u - 0.2) / 0.5)
		local r = E((u - 0.7) / 0.3)
		return CFrame.new(0, 0.55 * size * (1 - fall) - 0.1 * size * fall * (1 - r), 0) * CFrame.Angles(0.35 * s * (1 - r), 0, 0)
	end,
}

-- 지역 보스 고유 초식 (서버 DuelArts.ARTS.boss_*): 생김새에 맞는 기존 동작을 빌려 쓴다
SKILLS.bandit_leap = SKILLS.slam_boss_bandit
SKILLS.bandit_spin = SKILLS.pacheon
SKILLS.bandit_charge = SKILLS.geomgang
SKILLS.tiger_roar = SKILLS.slam_boss_tiger
SKILLS.tiger_pounce = SKILLS.slam_boss_tiger
SKILLS.tiger_claw = SKILLS.slam_boss_tiger
SKILLS.pirate_cannon = SKILLS.hyeolu
SKILLS.pirate_anchor = SKILLS.geomgang
SKILLS.pirate_wave = SKILLS.pacheon
SKILLS.serpent_spit = SKILLS.slam_boss_serpent
SKILLS.serpent_tail = SKILLS.slam_boss_serpent
SKILLS.serpent_bog = SKILLS.slam_boss_serpent
SKILLS.blood_swords = SKILLS.geomgang
SKILLS.blood_rain = SKILLS.hyeolu
SKILLS.blood_bagua = SKILLS.gunrim
SKILLS.jiang_leap = SKILLS.slam_boss_jiangshi
SKILLS.jiang_miasma = SKILLS.hyeolu
SKILLS.jiang_wail = SKILLS.sohwan
SKILLS.fist_dash = SKILLS.geomgang
SKILLS.fist_wave = SKILLS.geomgang
SKILLS.fist_quake = SKILLS.gunrim
SKILLS.fist_leap = SKILLS.slam_boss_bandit
SKILLS.spear_thrust = SKILLS.geomgang
SKILLS.spear_spin = SKILLS.pacheon
SKILLS.spear_rain = SKILLS.hyeolu
SKILLS.spear_charge = SKILLS.geomgang

-- 지금 스킬 단계: ph("charge"|"hit"|"cast"), 진행 u(0~1), fade(끝날 때 서서히 0), 시작 뒤 지난 시간. 끝났으면 nil
local function skillPhase(sk, now)
	local def = SKILLS[sk.name]
	if not def then
		return nil
	end
	local el = now - sk.at
	if def.cast then
		if el > sk.dur then
			return nil
		end
		return def, "cast", el / sk.dur, 1, el
	end
	if sk.hitAt then
		local v = (now - sk.hitAt) / (def.hit or 0.8)
		if v > 1 then
			return nil
		end
		return def, "hit", v, 1, el
	end
	if el <= sk.dur then
		return def, "charge", el / sk.dur, 1, el
	end
	-- 때리는 신호가 끝내 안 오면 (기절·사망) 0.6초 버티다 0.4초에 걸쳐 풀린다
	local f = 1 - (el - sk.dur - 0.6) / 0.4
	if f <= 0 then
		return nil
	end
	return def, "charge", 1, math.min(1, f), el
end

-- 스킬이 곧바로 이어지면 (천마 콤보: 군림 → 파천) 앞 스킬 자세에서 0.25초 동안 섞어 넘긴다
local BLEND = 0.25
local function prevMix(s, now)
	local pv = s.skillPrev
	if not pv or now - pv.from > BLEND then
		s.skillPrev = nil
		return nil
	end
	local def, ph, u, fade, el = skillPhase(pv.sk, pv.from) -- 넘어가던 순간의 자세로 멈춘 채 섞는다
	if not def then
		s.skillPrev = nil
		return nil
	end
	return def, ph, u, fade, el, 1 - E((now - pv.from) / BLEND)
end

-- 평타 때 몸 전체: 예비 동안 살짝 뒤로 젖히며 무게를 싣고, 칠 때 앞으로 숙이며 반 걸음 내딛는다
--   (예전엔 팔다리만 움직이고 몸통은 말뚝처럼 서 있었다). 발밑을 축으로 기울인다. 공격 중이 아니면 nil
local function attackBody(s, now, size)
	if s.quad == nil then
		s.quad = false
		for _, j in ipairs(s.joints) do
			if j.quad then
				s.quad = true
				break
			end
		end
	end
	local at = (now - s.attackAt) / ATTACK_TIME
	local up, hs, env = 0, 0, 0
	if at >= 0 and at <= 1 then
		up = smooth(at / 0.45)
		if at > 0.45 then
			local d = (at - 0.45) / 0.55
			hs = smooth(d / 0.3)
			env = d < 0.3 and 1 or 1 - smooth((d - 0.3) / 0.7)
		end
	else
		local wt = (now - s.windupAt) / s.windupDur
		if wt >= 0 and wt <= 1.6 then
			up = smooth(wt)
		elseif wt > 1.6 and wt <= 2.2 then
			up = 1 - smooth((wt - 1.6) / 0.6)
		else
			return nil
		end
	end
	local back = up * (1 - hs) -- 예비: 젖히기 (치기 시작하면 풀린다)
	local fwd = hs * env -- 치기: 숙이며 내딛기 → 천천히 제자리
	if back < 1e-3 and fwd < 1e-3 then
		return nil
	end
	local quad = s.quad
	local pitch = (quad and 0.15 or 0.09) * back - (quad and 0.1 or 0.14) * fwd
	local lunge = math.min(size * (quad and 0.22 or 0.14), 1.3) * fwd - math.min(size * 0.04, 0.35) * back
	local h = size / 2
	return CFrame.new(0, 0, -lunge) * CFrame.new(0, -h, 0) * CFrame.Angles(pitch, 0, 0) * CFrame.new(0, h, 0)
end

-- 몸 전체 움직임 (히트박스 기준). 스킬 중이 아니면 평타 몸짓, 그것도 아니면 nil
local function skillBody(model, root, now)
	local s = states[model]
	local sk = s and s.skill
	if not sk then
		return s and #s.joints > 0 and attackBody(s, now, root.Size.Y) or nil
	end
	local def, ph, u, fade = skillPhase(sk, now)
	if not def then
		s.skill = nil
		return nil
	end
	local size = root.Size.Y
	local off = def.body(ph, u, size, now)
	if fade < 1 then
		off = CFrame.new():Lerp(off, fade)
	end
	local pd, pph, pu, pf, _, w = prevMix(s, now)
	if pd then
		off = off:Lerp(CFrame.new():Lerp(pd.body(pph, pu, size, now), pf), w)
	end
	return off
end

---------------------------------------------------------------------
-- 박진감 연출 도구
---------------------------------------------------------------------
local function myDistance(pos)
	local char = localPlayer.Character
	local r = char and char:FindFirstChild("HumanoidRootPart")
	return r and (r.Position - pos).Magnitude or math.huge
end

-- 공격 예비 동작 동안 몸을 붉게 번쩍인다 (모델마다 Highlight 하나를 돌려 쓴다)
local function telegraph(model, duration)
	local h = model:FindFirstChild("WindupGlow")
	if not h then
		h = Instance.new("Highlight")
		h.Name = "WindupGlow"
		h.FillColor = Color3.fromRGB(255, 60, 40)
		h.OutlineColor = Color3.fromRGB(255, 210, 120)
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = model
	end
	-- 예전엔 끝에 거의 불투명한 빨강(0.2)으로 덮여 몸 전체가 납작한 빨간 덩어리처럼 보였다.
	-- 지금은 테두리가 또렷해지고 몸은 붉은 기운이 은은하게 차오른 뒤, 내리칠 때 부드럽게 빠진다
	local tok = (h:GetAttribute("Tok") or 0) + 1
	h:SetAttribute("Tok", tok)
	h.Enabled = true
	h.FillTransparency = 0.94
	h.OutlineTransparency = 0.6
	TweenService:Create(h, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { FillTransparency = 0.76, OutlineTransparency = 0 }):Play()
	task.delay(duration, function()
		if h.Parent and h:GetAttribute("Tok") == tok then
			TweenService:Create(h, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
		end
	end)
	task.delay(duration + 0.2, function()
		if h.Parent and h:GetAttribute("Tok") == tok then
			h.Enabled = false
		end
	end)
end

-- 포효: 머리 위 "!" + 발밑 충격파 고리
-- 처음 노릴 때 내는 소리: 종류마다 제 울음 (예전엔 거대 짐승 포효 하나를 몸집 따라 높여 써서
-- 산적·늑대가 기괴하게 울었다). 사람은 짧은 기합, 범·곰은 으르렁, 늑대는 짧게 으르렁, 멧돼지는 꿀꿀,
-- 뱀·벌레는 쉭. 강시·원귀·두꺼비·원숭이는 소리 없이. 한꺼번에 여럿이 달려들어도 0.5초에 하나만
local HUMAN_ID = { "bandit", "pirate", "cultist", "demon_blade", "demon_elder", "demon_guard", "demon_sorcerer", "demon_jailer", "demon_assassin", "hq_", "duel", "heavenly", "boss_demon", "boss_bloodtao", "boss_heuksa" }
local lastAggroVoice = 0
local function aggroKind(id)
	for _, k in ipairs(HUMAN_ID) do
		if id:find(k, 1, true) then
			return "human"
		end
	end
	if id:find("tiger", 1, true) then
		return "growl", 1.0
	elseif id == "bear" then
		return "growl", 0.78
	elseif id:find("wolf", 1, true) or id == "wild_dog" or id == "demon_hound" then
		return "snarl", id == "wild_dog" and 1.15 or (id == "demon_hound" and 0.85 or 1.0)
	elseif id == "boar" then
		return "grunt", 0.7
	elseif id:find("snake", 1, true) or id:find("serpent", 1, true) or id == "scorpion" or id == "poison_spider" or id == "centipede" then
		return "hiss", id == "boss_serpent" and 0.85 or 1.15
	end
	return nil
end
local function aggroVoice(model, r)
	local now = os.clock()
	if now - lastAggroVoice < 0.5 then
		return
	end
	local id = model:GetAttribute("MonsterId") or ""
	local kind, pitch = aggroKind(id)
	if not kind then
		return
	end
	lastAggroVoice = now
	-- 큰 놈일수록 조금 낮게 (사람 목소리는 거의 그대로)
	local sizeMul = math.clamp(5 / math.max(r.Size.Y, 2), 0.85, 1.1)
	if kind == "human" then
		Sfx.kiai("short", r.Position, math.clamp(sizeMul, 0.95, 1.05), 0.6, model)
	elseif kind == "growl" then
		Sfx.play3D(math.random() < 0.5 and "growl1" or "growl2", r.Position, pitch * sizeMul * (0.96 + math.random() * 0.08), 0.8)
	else
		Sfx.play3D(kind, r.Position, pitch * sizeMul * (0.95 + math.random() * 0.1), 0.75)
	end
end

local function roarFx(model, root)
	local size = root.Size.Y
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(40, 40)
	bb.StudsOffset = Vector3.new(0, size * 0.5 + 2.6, 0)
	bb.AlwaysOnTop = true
	bb.Adornee = root
	bb.Parent = root
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = "!"
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(255, 70, 50)
	t.TextStrokeTransparency = 0
	t.TextStrokeColor3 = Color3.fromRGB(60, 10, 10)
	t.Parent = bb
	local sc = Instance.new("UIScale")
	sc.Scale = 0.2
	sc.Parent = t
	TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.2 }):Play()
	task.delay(0.8, function()
		TweenService:Create(t, TweenInfo.new(0.3), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
	task.delay(1.2, function()
		bb:Destroy()
	end)
	-- 발밑 충격파
	local ring = Instance.new("Part")
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 120, 80)
	ring.Transparency = 0.35
	ring.Size = Vector3.new(0.12, size, size)
	ring.CFrame = CFrame.new(root.Position - Vector3.new(0, size / 2 - 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { Size = Vector3.new(0.12, size * 4.5, size * 4.5), Transparency = 1 }):Play()
	task.delay(0.5, function()
		ring:Destroy()
	end)
	local d = myDistance(root.Position)
	if d < 30 then
		CameraFx.shake(math.clamp(0.04 + size * 0.025, 0.06, 0.3) * (1 - d / 30))
	end
end

---------------------------------------------------------------------
-- 죽음 연출
---------------------------------------------------------------------
local function spiritBurst(position, size)
	local a = Instance.new("Attachment")
	a.WorldPosition = position
	a.Parent = workspace.Terrain
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(255, 244, 210), Color3.fromRGB(170, 210, 255))
	e.LightEmission = 1
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25 + size * 0.05), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.8, 1.4)
	e.Speed = NumberRange.new(2, 5)
	e.SpreadAngle = Vector2.new(35, 35)
	e.Acceleration = Vector3.new(0, 4, 0)
	e.Drag = 1.5
	e.Rate = 0
	e.Parent = a
	e:Emit(math.floor(10 + size * 3))
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(200, 190, 175))
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(1, size * 0.9) })
	smoke.Lifetime = NumberRange.new(0.6, 1)
	smoke.Speed = NumberRange.new(1, 3)
	smoke.SpreadAngle = Vector2.new(80, 10)
	smoke.Rate = 0
	smoke.Parent = a
	smoke:Emit(6)
	task.delay(2, function()
		a:Destroy()
	end)
end

local function playDeath(model)
	if dying[model] then
		return
	end
	dying[model] = true
	local root = model.PrimaryPart
	if not root then
		return
	end
	local plate = model:FindFirstChild("NamePlate", true)
	if plate then
		plate.Enabled = false
	end
	local size = root.Size.Y
	if model:GetAttribute("LastHitBy") == localPlayer.UserId then
		CameraFx.shake(math.min(0.35, 0.1 + size * 0.03)) -- 내가 쓰러뜨렸다
	end
	-- 다리 흔들기를 멈춘다
	local s = states[model]
	if s then
		s.joints = {}
	end
	-- 옆으로 쓰러짐 (히트박스 기준으로 돌리면 용접된 몸 전체가 같이 넘어간다)
	local side = (math.random() < 0.5) and 1 or -1
	local goal = root.CFrame * CFrame.new(0, -size * 0.28, 0) * CFrame.Angles(0, 0, math.rad(84 * side))
	TweenService:Create(root, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = goal }):Play()
	task.delay(0.42, function()
		if model.Parent then
			spiritBurst(root.Position, size)
		end
	end)
	-- 흐려지며 사라짐
	task.delay(0.75, function()
		if not model.Parent then
			return
		end
		local info = TweenInfo.new(1, Enum.EasingStyle.Quad)
		for _, p in ipairs(model:GetDescendants()) do
			if p:IsA("BasePart") and p ~= root then
				TweenService:Create(p, info, { Transparency = 1 }):Play()
			elseif p:IsA("ParticleEmitter") then
				p.Enabled = false
			elseif p:IsA("PointLight") then
				TweenService:Create(p, info, { Brightness = 0 }):Play()
			end
		end
	end)
end

---------------------------------------------------------------------
-- 다리·꼬리 흔들기
---------------------------------------------------------------------
local function setup(model)
	local joints = {}
	for _, d in ipairs(model:GetDescendants()) do
		if (d:IsA("Motor6D") or d:IsA("Weld")) and d.Name == "Swing" then
			local partName = d.Parent and d.Parent.Name or ""
			table.insert(joints, {
				part = partName,
				parentName = d.Part0 and d.Part0.Name or "",
				quad = model:FindFirstChild("Paw", true) ~= nil, -- 네발 짐승
				weld = d,
				motor = d:IsA("Motor6D"), -- Motor6D는 Transform만 바꾼다 (예전 Weld는 C0를 바꿨다: 훨씬 비싸다)
				base = d.C0,
				amp = math.rad(d:GetAttribute("Amp") or 20),
				phase = (d:GetAttribute("Phase") or 0) * math.pi * 2,
				axis = d:GetAttribute("Axis") or "X",
				bend = d:GetAttribute("Mode") == "bend",
				idle = IDLE_PARTS[partName] or partName:sub(1, 3) == "Seg",
				kind = (partName == "Head" and "head") or (partName == "Jaw" and "jaw") or (partName == "Ear" and "ear") or nil,
				side = d.C0.Position.X >= 0 and 1 or -1,
			})
		end
	end
	local root = model.PrimaryPart
	local s = { joints = joints, last = root and root.Position, phase = 0, amount = 0, count = #model:GetDescendants(), seed = math.random() * 10, attackAt = -1, windupAt = -1, windupDur = 0.35, roarAt = -1 }
	states[model] = s
	if not hooked[model] then
		hooked[model] = true
		model:GetAttributeChangedSignal("Attack"):Connect(function()
			local st = states[model]
			if st and st.skill and not st.skill.hitAt and not (SKILLS[st.skill.name] or {}).cast then
				-- 보스 스킬의 때리는 순간: 스킬 동작의 hit 단계로 넘어간다
				st.skill.hitAt = os.clock()
				skillSfx(model, st.skill.name, "hit")
				local r = model.PrimaryPart
				if r and myDistance(r.Position) < 45 then
					CameraFx.shake(0.32)
				end
				return
			end
			if st then
				-- 예비 동작에서 이미 치켜들었으면 바로 내리치기부터 (공격 동작의 45% 지점)
				local raised = os.clock() - st.windupAt < st.windupDur + 0.3
				st.attackAt = os.clock() - (raised and ATTACK_TIME * 0.45 or 0)
				st.windupAt = -1
			end
			local r = model.PrimaryPart
			if r and r.Size.Y >= 4 and myDistance(r.Position) < 12 then
				CameraFx.shake(math.min(0.3, r.Size.Y * 0.04)) -- 큰 몬스터가 바로 옆에서 내리친다
			end
		end)
		model:GetAttributeChangedSignal("Windup"):Connect(function()
			local st = states[model]
			local dur = model:GetAttribute("WindupTime") or 0.35
			if st then
				st.windupAt = os.clock()
				st.windupDur = dur
				-- 평타 동작 조합: 예비 동작을 시작할 때 다음 동작으로 (예비 자세부터 그 동작에 맞게)
				local styles = model:GetAttribute("AtkStyles")
				if styles then
					st.styleList = st.styleList or string.split(styles, ",")
					st.styleIdx = (st.styleIdx or 0) % #st.styleList + 1
					st.atkStyle = st.styleList[st.styleIdx]
				end
			end
			if model.PrimaryPart and myDistance(model.PrimaryPart.Position) < ANIM_RANGE then
				telegraph(model, dur)
			end
		end)
		model:GetAttributeChangedSignal("Skill"):Connect(function()
			local st = states[model]
			local name = model:GetAttribute("SkillName")
			if model.PrimaryPart and myDistance(model.PrimaryPart.Position) < 160 then
				skillSfx(model, name, "start")
				if name and not SKILLS[name] then
					-- 전용 동작이 없는 스킬(마교 장로 내려찍기 등): 기를 다 모은 때 충격음
					task.delay(math.max(0.2, model:GetAttribute("SkillTime") or 1), skillSfx, model, name, "hit")
				end
			end
			if st and name and SKILLS[name] then
				local now = os.clock()
				if st.skill and skillPhase(st.skill, now) then
					st.skillPrev = { sk = st.skill, from = now }
				end
				st.skill = { name = name, at = now, dur = math.max(0.2, model:GetAttribute("SkillTime") or 1) }
			end
		end)
		model:GetAttributeChangedSignal("Roar"):Connect(function()
			local st = states[model]
			if st then
				st.roarAt = os.clock()
			end
			local r = model.PrimaryPart
			if r and myDistance(r.Position) < ANIM_RANGE then
				roarFx(model, r)
				aggroVoice(model, r)
			end
		end)
	end
	-- 죽음 감지
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum and not s.deathHooked then
		s.deathHooked = true
		hum.HealthChanged:Connect(function(h)
			if h <= 0 then
				playDeath(model)
			end
		end)
		if hum.Health <= 0 then
			playDeath(model)
		end
	end
	return s
end

---------------------------------------------------------------------
-- 움직임 보간: 몬스터는 서버가 고정(Anchored) 파트를 CFrame으로 옮기는데, 이 값은 초당 20~30번만 넘어와서
-- 60fps 화면에서는 한두 프레임씩 멈췄다 튀며 움직인다. 내 화면에서만, 마지막으로 받은 위치를
-- 그 속도로 아주 짧게 이어 그리고(최대 0.12초: 서버가 1초에 20번 옮기고 값이 조금 늦게 오기도 한다) 부드럽게 따라가게 해서 매끄럽게 보이게 한다.
-- (판정·피해는 서버 위치 그대로라서 보이는 것만 50ms 정도 늦다)
---------------------------------------------------------------------
local smooth = setmetatable({}, { __mode = "k" }) -- [root] = { srv, srvT, vel, disp, written }
-- 카메라 근처 몬스터 목록: 0.5초마다 다시 만든다 (예전에는 두 루프가 매 프레임 몬스터 200여 마리를 다 훑었다)
local nearList, nearAt = {}, -1
local function nearMonsters(camPos, now)
	if now - nearAt > 0.5 then
		nearAt = now
		nearList = {}
		for _, model in ipairs(folder:GetChildren()) do
			local root = model.PrimaryPart
			if root and (root.Position - camPos).Magnitude < ANIM_RANGE + 70 then
				table.insert(nearList, model)
			end
		end
	end
	return nearList
end
local SNAP_DIST = 25 -- 이보다 멀리 한 번에 바뀌면 (순간이동·리스폰) 보간 없이 바로
RunService:BindToRenderStep("LC_MonsterSmooth", Enum.RenderPriority.First.Value, function(dt)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local camLook = cam.CFrame.LookVector
	local now = os.clock()
	for _, model in ipairs(nearMonsters(camPos, now)) do
		local root = model.Parent and model.PrimaryPart
		if root and root.Anchored and not dying[model] and (root.Position - camPos).Magnitude < ANIM_RANGE + 40 then
			local st = smooth[root]
			local cf = root.CFrame
			if not st then
				st = { srv = cf, srvT = now, vel = Vector3.zero, disp = cf, written = cf }
				smooth[root] = st
			elseif cf ~= st.written then
				-- 서버에서 새 위치가 왔다
				local gap = now - st.srvT
				local d = cf.Position - st.srv.Position
				if d.Magnitude > SNAP_DIST then
					st.disp, st.vel = cf, Vector3.zero
				elseif gap > 1e-3 then
					local v = d / math.max(gap, 1 / 60)
					st.vel = st.vel:Lerp(v, 0.6) -- 튀는 값을 조금 눌러 둔다
				end
				st.srv, st.srvT = cf, now
			end
			-- 화면 밖(카메라 뒤)이거나 70보다 멀면 보간해 옮기지 않고 서버 위치 그대로 둔다
			--   (몸통을 옮기면 붙은 파트가 다 같이 움직여 비싸다. 멀리서는 끊겨 움직이는 게 티가 나지 않는다)
			local toRoot = cf.Position - camPos
			if toRoot.Magnitude > 70 or (toRoot:Dot(camLook) < -root.Size.Magnitude and toRoot.Magnitude > 12) then
				if st.offOn then
					-- 스킬로 옮겨 그리던 몸을 서버 위치로 되돌린다
					st.offOn = false
					cf = st.srv
					root.CFrame = cf
				end
				st.disp, st.written = cf, cf
				continue
			end
			local ahead = math.min(now - st.srvT, 0.12)
			if ahead >= 0.12 then
				st.vel = st.vel * 0.5 -- 한동안 새 값이 없으면 멈춘 것: 더 밀어 그리지 않는다
			end
			local target = st.srv.Rotation + (st.srv.Position + st.vel * ahead)
			local off = skillBody(model, root, now)
			if off or st.offOn then
				-- 보스 스킬: 도약·회전·부양을 몸 전체에 더해 그린다 (매 프레임)
				st.disp = st.disp:Lerp(target, 1 - math.exp(-dt * 22))
				local final = off and st.disp * off or st.disp
				st.offOn = off ~= nil
				st.written = final
				root.CFrame = final
			-- 이미 따라잡았으면 쓰지 않는다 (서 있는 몬스터까지 매 프레임 옮기지 않게)
			elseif (st.disp.Position - target.Position).Magnitude > 0.002 or st.disp.LookVector:Dot(target.LookVector) < 0.99999 then
				local k = 1 - math.exp(-dt * 22)
				st.disp = st.disp:Lerp(target, k)
				st.written = st.disp
				root.CFrame = st.disp
			end
		end
	end
end)

-- 머리·턱·귀: 걷기 흔들기 대신 저마다의 움직임 (at = 공격·예비 진행 0~1, rt = 포효 진행 0~1, 없으면 nil)
local function ease(x) -- (위 smooth 이름은 아래 보간 표가 가린다)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function softJoint(j, s, now, idleK, at, rt)
	local seed = s.seed
	local up, d = 0, 0
	if at then
		up = ease(at / 0.45)
		d = at > 0.45 and (at - 0.45) / 0.55 or 0
	end
	local strike = d > 0 and math.sin(math.pi * math.min(d / 0.6, 1)) or 0
	local roar = rt and math.sin(math.pi * rt) or 0
	if j.kind == "head" then
		-- + 가 고개를 드는 쪽, - 가 숙이는 쪽 (앞이 -Z)
		local pitch = math.sin(s.phase * 2 + 0.6) * j.amp * s.amount + math.sin(now * 1.4 + seed) * 0.025 * idleK
		local look = (math.sin(now * 0.37 + seed * 3) * 0.6 + math.sin(now * 0.83 + seed) * 0.4) * (j.quad and 0.38 or 0.3) * idleK
		local tilt = math.sin(now * 0.29 + seed * 2) * 0.07 * idleK
		if j.quad then
			pitch += 0.28 * up * (d > 0 and (1 - math.min(d / 0.2, 1)) or 1) - 0.45 * strike + 0.45 * roar
		else
			pitch += 0.1 * up * (d > 0 and 0 or 1) - 0.2 * strike + 0.22 * roar
		end
		look *= 1 - roar
		return CFrame.Angles(pitch, look, tilt)
	elseif j.kind == "jaw" then
		local open = s.amount * (0.06 + 0.05 * math.sin(now * 10 + seed)) -- 뛸 때 헐떡임
		open += math.max(0, math.sin(now * 0.45 + seed * 4)) ^ 10 * 0.3 * idleK -- 가끔 하품하듯
		if at then
			open += d > 0 and 0.55 * (1 - ease(d / 0.12)) or 0.55 * up -- 벌렸다가 콱 다문다
		end
		open += 0.75 * roar
		return CFrame.Angles(-open, 0, 0)
	elseif j.kind == "ear" then
		local twitch = math.max(0, math.sin(now * 0.8 + seed * 5 + j.side * 1.7)) ^ 14 * 0.6
		local back = 0.15 * s.amount + 0.5 * up + 0.7 * roar
		return CFrame.Angles(back, 0, -j.side * twitch)
	end
	return CFrame.new()
end

RunService.Heartbeat:Connect(function(frameDt)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local camLook = cam.CFrame.LookVector
	local now = os.clock()
	for _, model in ipairs(nearMonsters(camPos, now)) do
		local root = model.Parent and model.PrimaryPart
		if root and not dying[model] and (root.Position - camPos).Magnitude < ANIM_RANGE then
			local s = states[model]
			if not s or (#s.joints == 0 and now - (s.checkedAt or 0) > 1 and #model:GetDescendants() ~= s.count) then
				s = setup(model) -- 파트가 아직 다 안 왔으면 다시 찾는다 (관절 없는 몬스터는 1초에 한 번만 센다)
				s.checkedAt = now
			elseif #s.joints == 0 and now - (s.checkedAt or 0) > 1 then
				s.checkedAt = now
			end
			-- 갱신 간격: 가까우면 매 프레임, 40 넘으면 1초에 30번, 80 넘으면 15번, 화면 밖이면 4번
			--   (관절 C0를 매 프레임 바꾸는 게 가장 비싸다. 건너뛴 시간은 아래에서 한 번에 따라간다)
			if now < (s.drawAt or 0) then
				continue
			end
			local camDist = (root.Position - camPos).Magnitude
			local onScreen = camDist < 12 or (root.Position - camPos):Dot(camLook) > -root.Size.Magnitude
			s.drawAt = now + (not onScreen and 0.25 or camDist > 80 and 1 / 15 or camDist > 40 and 1 / 30 or 0)
			local dt = math.min(now - (s.drawnAt or now - frameDt), 0.5)
			s.drawnAt = now
			if #s.joints > 0 then
				local pos = root.Position
				local moved = s.last and Vector3.new(pos.X - s.last.X, 0, pos.Z - s.last.Z).Magnitude or 0
				s.last = pos
				local raw = moved / math.max(dt, 1 / 240)
				s.speed = (s.speed or raw) + (raw - (s.speed or raw)) * math.min(1, dt * 6) -- 걸음 박자가 흔들리지 않게
				local speed = s.speed
				local target = math.clamp(speed / SPEED_FOR_FULL, 0, 1)
				s.amount += (target - s.amount) * math.min(1, dt * 6)
				if s.amount > 0.01 then
					s.phase += dt * (6 + speed * 0.5)
				end
				local idleK = 1 - s.amount
				-- 보스 스킬 중이면 일반 공격·예비·포효 동작 대신 스킬 동작
				local skDef, skPh, skU, skFade, skEl
				if s.skill then
					skDef, skPh, skU, skFade, skEl = skillPhase(s.skill, now)
					if not skDef then
						s.skill = nil
					end
				end
				local pvDef, pvPh, pvU, pvFade, pvEl, pvW
				if skDef then
					pvDef, pvPh, pvU, pvFade, pvEl, pvW = prevMix(s, now)
				end
				local at = (now - s.attackAt) / ATTACK_TIME
				local attacking = at >= 0 and at <= 1
				-- 예비 동작: 공격 동작의 치켜드는 부분(0~45%)을 예비 시간에 맞춰 천천히, 끝까지 들고 버틴다
				local wt = (now - s.windupAt) / s.windupDur
				if not attacking and wt >= 0 and wt <= 1.6 then
					attacking, at = true, 0.45 * math.min(1, wt)
				elseif not attacking and wt > 1.6 and wt <= 2.2 then
					-- 공격이 안 이어지면 치켜든 팔을 천천히 내린다 (예전엔 한 프레임에 툭 떨어졌다)
					local r = (wt - 1.6) / 0.6
					attacking, at = true, 0.45 * (1 - r * r * (3 - 2 * r))
				end
				-- 포효: 0.5초 동안 몸을 치켜들었다 내린다
				local rt = (now - s.roarAt) / 0.5
				local roarT = (rt >= 0 and rt <= 1 and not skDef) and rt or nil
				local atkT = (attacking and not skDef) and at or nil
				if not attacking and rt >= 0 and rt <= 1 then
					attacking, at = true, 0.45 * math.sin(math.pi * rt)
				end
				if skDef then
					attacking = false
				end
				for _, j in ipairs(s.joints) do
					if j.weld.Parent and j.kind then
						j.weld.Transform = softJoint(j, s, now, idleK, atkT, roarT)
					elseif j.weld.Parent then
						local wave = math.sin(s.phase + j.phase)
						local a = (j.bend and math.max(0, wave) or wave) * j.amp * s.amount
						if j.idle then
							-- 멈춰 있을 때 천천히 살랑
							a += math.sin(now * 1.7 + j.phase + s.seed) * j.amp * 0.45 * idleK
						elseif j.part == "Arm1" or j.part == "Arm2" then
							-- 서 있을 때 팔이 숨쉬듯 아주 조금 흔들린다 (완전히 멈춘 팔은 인형처럼 보인다)
							a += math.sin(now * 1.5 + j.phase + s.seed) * 0.05 * idleK
						end
						local zr = 0
						if attacking then
							local ax, az = attackPose(j, at, s.atkStyle)
							a += ax
							zr += az or 0
						end
						if skDef and j.axis ~= "Y" then
							local x, z = skDef.joint(j, skPh, skU, now, skEl)
							x, z = (x or 0) * skFade, (z or 0) * skFade
							if pvDef then
								local px, pz = pvDef.joint(j, pvPh, pvU, now, pvEl)
								x = lerp(x, (px or 0) * pvFade, pvW)
								z = lerp(z, (pz or 0) * pvFade, pvW)
							end
							a = a * (1 - 0.7 * skFade) + x -- 걷기 흔들림은 줄이고 스킬 자세를 얹는다
							zr = z
						end
						local rot = j.axis == "Y" and CFrame.Angles(0, a, 0) or (zr ~= 0 and CFrame.Angles(a, 0, zr) or CFrame.Angles(a, 0, 0))
						if j.motor then
							j.weld.Transform = rot
						else
							j.weld.C0 = j.base * rot
						end
					end
				end
			end
		end
	end
end)
