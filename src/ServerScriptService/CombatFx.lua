-- ModuleScript | 위치: ServerScriptService > CombatFx
-- 전투 연출: 공격 모션, 타격 반응(번쩍임·파편·밀려남·움찔), 몬스터 들이받기
-- 모션은 직접 설계한 동작(ReplicatedStorage.Motions)이다. 서버는 모든 플레이어에게 "이 캐릭터가 이 동작"
-- 신호(CombatMotion)를 보내고, 각자의 화면에서 CombatMotionClient가 관절을 움직인다.
-- 번쩍임(HitFlash)과 데미지 숫자의 부드러운 움직임은 클라이언트 CombatFxClient가 맡는다.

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


-- 번쩍임 + 파편은 클라이언트(CombatFxClient)가 그린다.
-- 예전에는 매 타격마다 서버가 Highlight와 ParticleEmitter를 새로 만들었는데,
-- Highlight 생성/삭제가 렌더링 순간 렉(화면 끊김)을 만들어서 클라이언트가 미리 만든 것을 돌려 쓰도록 바꿈.
local hitFxRemote = ReplicatedStorage:FindFirstChild("HitFx")
if not hitFxRemote then
	hitFxRemote = Instance.new("RemoteEvent")
	hitFxRemote.Name = "HitFx"
	hitFxRemote.Parent = ReplicatedStorage
end

local function sendHitFx(model, root, color)
	for _, p in ipairs(Players:GetPlayers()) do
		local rp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if rp and (rp.Position - root.Position).Magnitude <= MOTION_RADIUS then
			hitFxRemote:FireClient(p, model, root, color)
		end
	end
end

-- 몬스터·NPC 무공 연출: 근처 플레이어 화면에서 SkillFx.mob(kind, info)가 그린다 (charge/disc/donut/rect/heal)
local mobFxRemote = ReplicatedStorage:FindFirstChild("MobFx")
if not mobFxRemote then
	mobFxRemote = Instance.new("RemoteEvent")
	mobFxRemote.Name = "MobFx"
	mobFxRemote.Parent = ReplicatedStorage
end
function CombatFx.mob(kind, info)
	if typeof(info) ~= "table" or typeof(info.pos) ~= "Vector3" then
		return
	end
	for _, p in ipairs(Players:GetPlayers()) do
		local rp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if rp and (rp.Position - info.pos).Magnitude <= MOTION_RADIUS then
			mobFxRemote:FireClient(p, kind, info)
		end
	end
end

-- 타격 반응. victim = { kind = "monster"|"player", model, root }, fromPos = 때린 쪽 위치
function CombatFx.hit(victim, fromPos, color)
	if not victim or not victim.model or not victim.root or not victim.model.Parent then
		return
	end
	sendHitFx(victim.model, victim.root, color or Color3.fromRGB(255, 230, 140))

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

-- 사람 무인(보스·비무 상대·호법 무사)이 초식 이름을 외친다: 머리 위 말풍선 (2.2초 뒤 사라진다).
-- 같은 무인이 다시 외치면 앞의 말풍선을 바꾼다. color = 테두리·글자 그림자 색
local TweenService = game:GetService("TweenService")
function CombatFx.say(model, text, color)
	local head = model and (model:FindFirstChild("Head", true) or model.PrimaryPart)
	if not head then
		return
	end
	local old = head:FindFirstChild("SpeechBubble")
	if old then
		old:Destroy()
	end
	color = color or Color3.fromRGB(255, 90, 70)
	-- 외침 신호: 클라이언트(SkillVoice)가 큰 기합(함성)을 낸다
	model:SetAttribute("ShoutText", text)
	model:SetAttribute("Shout", (model:GetAttribute("Shout") or 0) + 1)
	local g = Instance.new("BillboardGui")
	g.Name = "SpeechBubble"
	g.Size = UDim2.new(0, 260, 0, 54)
	g.StudsOffsetWorldSpace = Vector3.new(0, math.max(head.Size.Y, 1) * 0.6 + 3.2, 0)
	g.MaxDistance = 90
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.Parent = head
	local box = Instance.new("Frame")
	box.AnchorPoint = Vector2.new(0.5, 1)
	box.Position = UDim2.new(0.5, 0, 1, -8)
	box.Size = UDim2.new(0, 0, 0, 38)
	box.AutomaticSize = Enum.AutomaticSize.X
	box.BackgroundColor3 = Color3.fromRGB(20, 14, 14)
	box.BackgroundTransparency = 0.15
	box.Parent = g
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 10)
	local st = Instance.new("UIStroke")
	st.Color = color
	st.Thickness = 2
	st.Parent = box
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	pad.Parent = box
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(0, 0, 1, 0)
	l.AutomaticSize = Enum.AutomaticSize.X
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextSize = 22
	l.TextColor3 = Color3.fromRGB(255, 244, 220)
	l.TextStrokeColor3 = color
	l.TextStrokeTransparency = 0.35
	l.Text = text
	l.Parent = box
	-- 말풍선 꼬리
	local tail = Instance.new("Frame")
	tail.AnchorPoint = Vector2.new(0.5, 0)
	tail.Position = UDim2.new(0.5, 0, 1, -9)
	tail.Size = UDim2.new(0, 12, 0, 12)
	tail.Rotation = 45
	tail.BackgroundColor3 = box.BackgroundColor3
	tail.BackgroundTransparency = 0.15
	tail.ZIndex = 0
	tail.Parent = g
	-- 튀어나오듯 커졌다가, 끝에 흐려지며 사라진다
	local scale = Instance.new("UIScale")
	scale.Scale = 0.6
	scale.Parent = box
	TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(1.9, function()
		if g.Parent then
			TweenService:Create(box, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(l, TweenInfo.new(0.3), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			TweenService:Create(st, TweenInfo.new(0.3), { Transparency = 1 }):Play()
			TweenService:Create(tail, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
		end
	end)
	game:GetService("Debris"):AddItem(g, 2.3)
end

return CombatFx
