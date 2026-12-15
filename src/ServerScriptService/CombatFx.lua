-- ModuleScript | 위치: ServerScriptService > CombatFx
-- 전투 연출: 공격 모션, 타격 반응(번쩍임·파편·밀려남·움찔), 몬스터 들이받기
-- 모션은 직접 설계한 동작(ReplicatedStorage.Motions)이다. 서버는 모든 플레이어에게 "이 캐릭터가 이 동작"
-- 신호(CombatMotion)를 보내고, 각자의 화면에서 CombatMotionClient가 관절을 움직인다.
-- 번쩍임(HitFlash)과 데미지 숫자의 부드러운 움직임은 클라이언트 CombatFxClient가 맡는다.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Motions = require(ReplicatedStorage:WaitForChild("Motions"))

local CombatFx = {}

local motionRemote = ReplicatedStorage:FindFirstChild("CombatMotion")
if not motionRemote then
	motionRemote = Instance.new("RemoteEvent")
	motionRemote.Name = "CombatMotion"
	motionRemote.Parent = ReplicatedStorage
end

-- character에 모션 재생. 렉을 줄이려고 근처(MOTION_RADIUS) 플레이어 화면에만 보낸다. speed: 재생 속도 배율
local Players = game:GetService("Players")
local MOTION_RADIUS = 220
function CombatFx.play(character, key, speed)
	if not (character and Motions.list[key]) then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart
	if not root then
		return
	end
	for _, p in ipairs(Players:GetPlayers()) do
		local rp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if rp and (rp.Position - root.Position).Magnitude <= MOTION_RADIUS then
			motionRemote:FireClient(p, character, key, speed or 1)
		end
	end
end

-- 직업 기본 공격 모션
function CombatFx.attack(character, jobId, speed)
	CombatFx.play(character, Motions.JOB_ATTACK[jobId] or "slash", speed or 1)
end


-- 맞은 자리에 파편이 튀는 효과
local function burst(root, color)
	local att = Instance.new("Attachment")
	att.Parent = root
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 0
	pe.Lifetime = NumberRange.new(0.2, 0.35)
	pe.Speed = NumberRange.new(10, 18)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.LightEmission = 1
	pe.Color = ColorSequence.new(color)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	pe.Drag = 6
	pe.Parent = att
	pe:Emit(14)
	Debris:AddItem(att, 0.6)
end

-- 하얕게 번쩍 (클라이언트가 HitFlash를 보고 서서히 사라지게 한다)
local function flash(model)
	local old = model:FindFirstChild("HitFlash")
	if old then
		old:Destroy()
	end
	local h = Instance.new("Highlight")
	h.Name = "HitFlash"
	h.FillColor = Color3.new(1, 1, 1)
	h.FillTransparency = 0.15
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h:SetAttribute("HitFlash", true)
	h.Parent = model
	Debris:AddItem(h, 0.3)
end

-- 타격 반응. victim = { kind = "monster"|"player", model, root }, fromPos = 때린 쪽 위치
function CombatFx.hit(victim, fromPos, color)
	if not victim or not victim.model or not victim.root or not victim.model.Parent then
		return
	end
	flash(victim.model)
	burst(victim.root, color or Color3.fromRGB(255, 230, 140))

	if victim.kind == "monster" then
		-- 몬스터(고정된 큐브): 때린 반대쪽으로 살짝 밀려난다
		local root = victim.root
		if fromPos and root.Anchored then
			local away = root.Position - fromPos
			away = Vector3.new(away.X, 0, away.Z)
			if away.Magnitude > 0.1 then
				root.CFrame = root.CFrame + away.Unit * 0.8
			end
		end
	else
		CombatFx.play(victim.model, "hurt", 1.4)
	end
end

-- 몬스터 공격: 대상 쪽으로 훅 들이받았다가 돌아온다
function CombatFx.lunge(root, targetPos)
	if not root or not root.Parent then
		return
	end
	local dir = targetPos - root.Position
	dir = Vector3.new(dir.X, 0, dir.Z)
	if dir.Magnitude < 0.1 then
		return
	end
	local step = dir.Unit * 1.2
	root.CFrame = root.CFrame + step
	task.delay(0.12, function()
		if root.Parent then
			root.CFrame = root.CFrame - step
		end
	end)
end

return CombatFx
