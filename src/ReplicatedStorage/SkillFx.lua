-- ModuleScript | 위치: ReplicatedStorage > SkillFx
-- 스킬 이펙트 (클라이언트 전용). 서버가 Remotes.SkillFx로 (스킬id, 시전자 캐릭터, 정보)를 보내면 여기서 그린다.
-- 정보: from(시전 위치), start(돌진 전 위치), to(대상 위치), radius(범위), targets(대상 HumanoidRootPart 목록)
-- 모바일·저사양(LOW)에서는 조각과 입자 수를 절반으로 줄이고, 멀리 있는 이펙트는 그리지 않는다.

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")

local SkillFx = {}

local MAX_DIST = 220 -- 카메라에서 이보다 멀면 그리지 않는다
local LOW = false
local PPS = 24 -- 바닥 문양 해상도 (스터드당 픽셀)

local C = {
	sword = Color3.fromRGB(190, 228, 255),
	gold = Color3.fromRGB(255, 200, 90),
	red = Color3.fromRGB(235, 70, 50),
	sky = Color3.fromRGB(120, 185, 255),
	cyan = Color3.fromRGB(90, 225, 230),
	wind = Color3.fromRGB(150, 235, 190),
	poison = Color3.fromRGB(130, 225, 70),
	purple = Color3.fromRGB(175, 95, 235),
	fire = Color3.fromRGB(255, 125, 40),
	thunder = Color3.fromRGB(165, 210, 255),
	heal = Color3.fromRGB(110, 240, 140),
	earth = Color3.fromRGB(215, 170, 100),
	pink = Color3.fromRGB(255, 140, 200),
	ink = Color3.fromRGB(170, 30, 20),
	paper = Color3.fromRGB(238, 206, 110),
}
SkillFx.colors = C

local folder
local function getFolder()
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "SkillFxLocal"
		folder.Parent = workspace
	end
	return folder
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include

local function groundAt(pos)
	local res = workspace:Raycast(pos + Vector3.new(0, 8, 0), Vector3.new(0, -40, 0), groundParams)
	return res and (res.Position + Vector3.new(0, 0.15, 0)) or (pos - Vector3.new(0, 2.8, 0))
end

local function part(size, color, cf, shape, material)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = material or Enum.Material.Neon
	p.Color = color
	p.Size = size
	p.CFrame = cf
	if shape then
		p.Shape = shape
	end
	p.Parent = getFolder()
	return p
end

local function tween(inst, t, props, style, dir)
	local tw = TweenService:Create(inst, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function fadeOut(p, t, props)
	props = props or {}
	props.Transparency = 1
	tween(p, t, props)
	Debris:AddItem(p, t + 0.05)
end

local function fadeGui(root, t)
	for _, x in ipairs(root:GetDescendants()) do
		if x:IsA("UIStroke") then
			tween(x, t, { Transparency = 1 })
		elseif x:IsA("TextLabel") then
			tween(x, t, { TextTransparency = 1, TextStrokeTransparency = 1 })
		elseif x:IsA("Frame") and x.BackgroundTransparency < 1 then
			tween(x, t, { BackgroundTransparency = 1 })
		end
	end
end

local function flat(v, y)
	return Vector3.new(v.X, y, v.Z)
end

---------------------------------------------------------------------
-- 기본 도형
---------------------------------------------------------------------
-- 바닥에 눕힌 SurfaceGui 판 (원·문양을 그리는 캔버스)
local function flatGui(cf, radius)
	local p = part(Vector3.new(radius * 2, 0.1, radius * 2), Color3.new(), cf)
	p.Transparency = 1
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Top
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = PPS
	g.LightInfluence = 0
	g.Brightness = 2.5
	g.Parent = p
	local root = Instance.new("Frame")
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = g
	return p, root
end

local function circleIn(parent, scale, color, thick, fill)
	local c = Instance.new("Frame")
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	c.Position = UDim2.fromScale(0.5, 0.5)
	c.Size = UDim2.fromScale(scale, scale)
	c.BackgroundColor3 = color
	c.BackgroundTransparency = fill or 1
	c.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = c
	if thick then
		local s = Instance.new("UIStroke")
		s.Color = color
		s.Thickness = thick * PPS
		s.Parent = c
	end
	return c
end

-- 퍼져 나가는 충격파 고리
local function ring(pos, r, color, t, thick)
	t = t or 0.5
	local p, root = flatGui(CFrame.new(pos), r)
	p.Size = Vector3.new(r * 0.3, 0.1, r * 0.3)
	circleIn(root, 1, color, thick or 0.5, 0.75)
	tween(p, t, { Size = Vector3.new(r * 2, 0.1, r * 2) })
	fadeGui(root, t)
	Debris:AddItem(p, t + 0.1)
end

-- 바닥 문양 (원 두 겹 + 팔괘 사각 + 가운데 한자), 돌면서 커졌다가 사라진다
local function seal(pos, r, color, text, t)
	t = t or 1.4
	local p, root = flatGui(CFrame.new(pos), r)
	circleIn(root, 1, color, 0.35, 0.85)
	circleIn(root, 0.82, color, 0.16)
	for _, rot in ipairs({ 0, 45 }) do
		local q = Instance.new("Frame")
		q.AnchorPoint = Vector2.new(0.5, 0.5)
		q.Position = UDim2.fromScale(0.5, 0.5)
		q.Size = UDim2.fromScale(0.56, 0.56)
		q.Rotation = rot
		q.BackgroundTransparency = 1
		q.Parent = root
		local s = Instance.new("UIStroke")
		s.Color = color
		s.Thickness = 0.14 * PPS
		s.Parent = q
	end
	if text then
		local l = Instance.new("TextLabel")
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromScale(0.5, 0.5)
		l.Size = UDim2.fromScale(0.4, 0.4)
		l.BackgroundTransparency = 1
		l.Text = text
		l.TextScaled = true
		l.TextColor3 = color
		l.Font = Enum.Font.GothamBlack
		l.Parent = root
	end
	p.Size = Vector3.new(r * 1.1, 0.1, r * 1.1)
	tween(p, 0.25, { Size = Vector3.new(r * 2, 0.1, r * 2) }, Enum.EasingStyle.Back)
	tween(p, t, { CFrame = p.CFrame * CFrame.Angles(0, math.rad(150), 0) }, Enum.EasingStyle.Linear)
	task.delay(t * 0.6, function()
		fadeGui(root, t * 0.4)
	end)
	Debris:AddItem(p, t + 0.1)
end

-- 공중에 떠오르는 큰 한자 (스킬 이름 글자)
local function glyph(pos, text, color, size)
	size = size or 3.5
	local a = part(Vector3.new(0.2, 0.2, 0.2), color, CFrame.new(pos))
	a.Transparency = 1
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.new(size, 0, size, 0)
	b.LightInfluence = 0
	b.Brightness = 2
	b.Parent = a
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextScaled = true
	l.TextColor3 = color
	l.TextStrokeColor3 = Color3.fromRGB(60, 30, 15)
	l.TextStrokeTransparency = 0.2
	l.Font = Enum.Font.GothamBlack
	l.Parent = b
	local sc = Instance.new("UIScale")
	sc.Scale = 0.3
	sc.Parent = l
	tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(a, 1.1, { CFrame = a.CFrame + Vector3.new(0, 2, 0) })
	task.delay(0.6, function()
		tween(l, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
	end)
	Debris:AddItem(a, 1.2)
end

local TEX = {
	spark = "rbxasset://textures/particles/sparkles_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
}

-- 입자 한 번 터뜨리기
local function emit(pos, color, count, o)
	o = o or {}
	if LOW then
		count = math.ceil(count * 0.5)
	end
	local life = o.life or 0.35
	local size = o.size or 0.6
	local p = part(Vector3.new(0.2, 0.2, 0.2), color, CFrame.new(pos))
	p.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX[o.tex or "spark"]
	e.Color = ColorSequence.new(color)
	e.LightEmission = o.light or 1
	if o.grow then
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(1, size) })
	else
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	end
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, o.alpha or 0), NumberSequenceKeypoint.new(1, 1) })
	local sp = o.speed or 18
	e.Speed = NumberRange.new(sp * 0.5, sp)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Lifetime = NumberRange.new(life, life * 1.6)
	e.Drag = o.drag or 5
	e.Acceleration = o.accel or Vector3.zero
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-90, 90)
	e.Rate = 0
	e.Parent = p
	e:Emit(count)
	Debris:AddItem(p, life * 1.6 + 0.3)
end

local function smoke(pos, color, n)
	emit(pos, color, n or 10, { tex = "smoke", light = 0, size = 3, grow = true, speed = 4, life = 0.9, accel = Vector3.new(0, 3, 0), alpha = 0.35, drag = 1 })
end

local function fireBurst(pos)
	emit(pos, C.fire, 16, { tex = "fire", size = 2.2, speed = 9, life = 0.45, accel = Vector3.new(0, 10, 0), drag = 3 })
	emit(pos, Color3.fromRGB(255, 220, 120), 10, { speed = 20 })
end

-- 몸에서 피어오르는 기운 (버프)
local function aura(char, color, t)
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX.spark
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
	e.Speed = NumberRange.new(2, 5)
	e.Acceleration = Vector3.new(0, 7, 0)
	e.SpreadAngle = Vector2.new(60, 60)
	e.Lifetime = NumberRange.new(0.6, 0.9)
	e.Rate = LOW and 8 or 22
	pcall(function()
		e.Shape = Enum.ParticleEmitterShape.Cylinder
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	end)
	e.Parent = hrp
	task.delay(t, function()
		e.Enabled = false
	end)
	Debris:AddItem(e, t + 1)
end

-- 바닥에서 솟는 빛기둥
local function pillar(pos, color, h, r, t)
	local p = part(Vector3.new(h, r * 0.4, r * 0.4), color, CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)
	p.Transparency = 0.3
	tween(p, t * 0.3, { Size = Vector3.new(h, r * 2, r * 2) }, Enum.EasingStyle.Back)
	task.delay(t * 0.3, function()
		tween(p, t * 0.7, { Transparency = 1, Size = Vector3.new(h, r * 0.2, r * 0.2) })
	end)
	Debris:AddItem(p, t + 0.1)
end

-- 지그재그 번개
local function bolt(a, b, color)
	local segs = LOW and 4 or 7
	local pts = { a }
	for i = 1, segs - 1 do
		local off = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 3
		table.insert(pts, a:Lerp(b, i / segs) + off)
	end
	table.insert(pts, b)
	for i = 1, #pts - 1 do
		local p1, p2 = pts[i], pts[i + 1]
		local s = part(Vector3.new(0.35, 0.35, (p2 - p1).Magnitude + 0.2), color, CFrame.lookAt((p1 + p2) / 2, p2))
		task.delay(0.08, function()
			fadeOut(s, 0.25)
		end)
	end
	emit(b, color, 14, { speed = 22 })
end

-- 두 점 사이 잔상 (돌진)
local function streak(a, b, color, width, t)
	local len = (b - a).Magnitude
	if len < 0.5 then
		return
	end
	local s = part(Vector3.new(width, width * 0.5, len), color, CFrame.lookAt((a + b) / 2, b))
	s.Transparency = 0.3
	fadeOut(s, t, { Size = Vector3.new(0.05, 0.05, len) })
end

-- 칼날 궤적 (호를 조각으로 나눠 빠르게 이어 그린다). cf의 XZ 평면, 앞(-Z)을 중심으로 sweep 도
local function slash(cf, color, r, sweep, t, n)
	n = n or (LOW and 6 or 11)
	local total = math.rad(sweep)
	local a0 = -total / 2
	local step = total / n
	for i = 0, n - 1 do
		local a1, a2 = a0 + step * i, a0 + step * (i + 1)
		local p1 = cf * Vector3.new(math.sin(a1) * r, 0, -math.cos(a1) * r)
		local p2 = cf * Vector3.new(math.sin(a2) * r, 0, -math.cos(a2) * r)
		local w = 0.2 + 0.9 * math.sin(math.pi * (i + 0.5) / n)
		local seg = part(Vector3.new(w, 0.1, (p2 - p1).Magnitude + 0.15), color, CFrame.lookAt((p1 + p2) / 2, p2, cf.UpVector))
		seg.Transparency = 1
		task.delay(i * 0.09 / n, function()
			seg.Transparency = 0.05
			fadeOut(seg, t, { Size = Vector3.new(0.05, 0.05, seg.Size.Z) })
		end)
	end
end

-- 날아가는 물체 (화살·부적·음표 구슬). 도착하면 onHit(위치)
local function projectile(from, to, speed, head, trailColor, onHit, spin)
	local dist = (to - from).Magnitude
	local dur = math.max(0.06, dist / speed)
	local rot = CFrame.lookAt(from, from + ((to - from).Magnitude > 0.01 and (to - from) or Vector3.new(0, 0, -1))).Rotation
	head.CFrame = rot + from
	if trailColor then
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.15, 0)
		a0.Parent = head
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.15, 0)
		a1.Parent = head
		local tr = Instance.new("Trail")
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		tr.Color = ColorSequence.new(trailColor)
		tr.LightEmission = 1
		tr.Lifetime = 0.18
		tr.FaceCamera = true
		tr.Transparency = NumberSequence.new(0.2, 1)
		tr.Parent = head
	end
	task.spawn(function()
		local t0 = os.clock()
		while head.Parent do
			local e = os.clock() - t0
			local a = math.min(1, e / dur)
			local cf = rot + from:Lerp(to, a)
			if spin then
				cf = cf * CFrame.Angles(0, 0, e * spin)
			end
			head.CFrame = cf
			if a >= 1 then
				break
			end
			RunService.Heartbeat:Wait()
		end
		head.Transparency = 1
		for _, d in ipairs(head:GetChildren()) do
			if d:IsA("SurfaceGui") then
				d.Enabled = false
			end
		end
		Debris:AddItem(head, 0.3)
		if onHit then
			onHit(to)
		end
	end)
end

local function arrow(color)
	return part(Vector3.new(0.14, 0.14, 2.4), color, CFrame.new())
end

-- 부적 (노란 종이에 붉은 한자)
local function talisman(text)
	local p = part(Vector3.new(0.7, 1.1, 0.06), C.paper, CFrame.new(), nil, Enum.Material.SmoothPlastic)
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 60
		g.LightInfluence = 0
		g.Parent = p
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Text = text
		l.TextScaled = true
		l.TextColor3 = C.ink
		l.Font = Enum.Font.GothamBlack
		l.Parent = g
	end
	return p
end

-- 앞으로 날아가며 커지는 음파 고리
local function travelRing(from, to, color, r)
	local rot = CFrame.lookAt(from, to).Rotation * CFrame.Angles(math.rad(-90), 0, 0)
	local p, root = flatGui(rot + from, r)
	p.Size = Vector3.new(r, 0.1, r)
	circleIn(root, 1, color, 0.3, 0.8)
	local t = math.max(0.12, (to - from).Magnitude / 60)
	tween(p, t, { CFrame = rot + to, Size = Vector3.new(r * 2.4, 0.1, r * 2.4) }, Enum.EasingStyle.Linear)
	task.delay(t * 0.5, function()
		fadeGui(root, t * 0.6)
	end)
	Debris:AddItem(p, t + 0.2)
end

local NOTE = { "♪", "♫", "♬" }
local function notes(pos, color, n)
	if LOW then
		n = math.ceil(n / 2)
	end
	for _ = 1, n do
		local start = pos + Vector3.new(math.random(-20, 20) / 10, math.random(0, 15) / 10, math.random(-20, 20) / 10)
		local a = part(Vector3.new(0.2, 0.2, 0.2), color, CFrame.new(start))
		a.Transparency = 1
		local b = Instance.new("BillboardGui")
		b.Size = UDim2.new(1.4, 0, 1.4, 0)
		b.LightInfluence = 0
		b.Parent = a
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Text = NOTE[math.random(#NOTE)]
		l.TextScaled = true
		l.TextColor3 = color
		l.TextStrokeColor3 = Color3.fromRGB(60, 30, 15)
		l.TextStrokeTransparency = 0.3
		l.Font = Enum.Font.GothamBlack
		l.Parent = b
		tween(a, 1, { CFrame = CFrame.new(start + Vector3.new(math.random(-10, 10) / 10, 3, math.random(-10, 10) / 10)) }, Enum.EasingStyle.Sine)
		task.delay(0.55, function()
			tween(l, 0.45, { TextTransparency = 1, TextStrokeTransparency = 1 })
		end)
		Debris:AddItem(a, 1.1)
	end
end

-- 하늘에서 쏟아지는 화살비
local function arrowRain(center, r, color)
	local n = LOW and 7 or 16
	for _ = 1, n do
		task.delay(math.random() * 0.7, function()
			local ang = math.random() * math.pi * 2
			local d = math.sqrt(math.random()) * r
			local hit = groundAt(center + Vector3.new(math.cos(ang) * d, 0, math.sin(ang) * d))
			local top = hit + Vector3.new(-4, 24, 2)
			projectile(top, hit, 110, arrow(color), color, function(p)
				if not LOW then
					emit(p, color, 5, { speed = 10 })
				end
			end)
		end)
	end
end

---------------------------------------------------------------------
-- 스킬별 연출
---------------------------------------------------------------------
local function eachTarget(info, fn)
	for _, t in ipairs(info.targets or {}) do
		if typeof(t) == "Instance" and t.Parent then
			fn(t.Position, t)
		end
	end
end

local function hitAll(info, color, count, o)
	eachTarget(info, function(p)
		emit(p, color, count or 10, o)
	end)
end

local function strikeCF(info, tilt)
	local from = info.from + Vector3.new(0, 0.6, 0)
	local to = flat(info.to, from.Y)
	if (to - from).Magnitude < 0.5 then
		local hrp = info.caster and info.caster:FindFirstChild("HumanoidRootPart")
		to = from + (hrp and hrp.CFrame.LookVector or Vector3.new(0, 0, -1))
	end
	return CFrame.lookAt(from, to) * CFrame.Angles(0, 0, math.rad(tilt or 0))
end

local function buff(info, color, text)
	glyph(info.from + Vector3.new(0, 4.5, 0), text, color, 3.5)
	ring(groundAt(info.from), info.radius or 4, color, 0.6, 0.4)
	local any = false
	eachTarget(info, function(_, t)
		any = true
		aura(t.Parent, color, 1.6)
	end)
	if not any then
		aura(info.caster, color, 1.6)
	end
end

local function buffSong(info, color, text)
	buff(info, color, text)
	notes(info.from + Vector3.new(0, 1.5, 0), color, 6)
end

local function shootTo(from, to, color, onHit, delay)
	task.delay(delay or 0, function()
		projectile(from, to, 150, arrow(color), color, onHit)
	end)
end

local function shoot(info, color, onHit, delay)
	shootTo(info.from + Vector3.new(0, 1, 0), info.to + Vector3.new(0, 0.5, 0), color, onHit, delay)
end

local function throw(info, text, color, onHit, size)
	local head = talisman(text)
	if size then
		head.Size = head.Size * size
	end
	projectile(info.from + Vector3.new(0, 1.2, 0), info.to + Vector3.new(0, 0.6, 0), 75, head, color, onHit, 14)
end

local P = {}
local RELEASE = 0.36 -- 활 모션에서 시위를 놓는 시점 (화살이 이때 날아간다)

-- 검객 ------------------------------------------------------------
P.sw_strike = function(info)
	task.delay(0.08, function()
		slash(strikeCF(info, -35), C.sword, 4.5, 150, 0.3)
		emit(info.to, C.sword, 14)
	end)
end
P.sw_combo = function(info)
	for i, tilt in ipairs({ -35, 35, 0 }) do
		task.delay(0.05 + 0.15 * (i - 1), function()
			slash(strikeCF(info, tilt), C.sword, 4.2, 140, 0.25)
			hitAll(info, C.sword, 8)
		end)
	end
end
P.sw_spin = function(info)
	local r = info.radius or 9
	slash(CFrame.new(info.from + Vector3.new(0, 0.3, 0)), C.sword, r * 0.7, 360, 0.35, LOW and 10 or 20)
	ring(groundAt(info.from), r, C.sword, 0.45, 0.5)
	task.delay(0.1, function()
		hitAll(info, C.sword, 8)
	end)
end
P.sw_charge = function(info)
	local s = info.start or info.from
	streak(s + Vector3.new(0, 0.5, 0), info.from + Vector3.new(0, 0.5, 0), C.sword, 1.4, 0.35)
	task.delay(0.05, function()
		slash(strikeCF(info, -50), C.gold, 5, 160, 0.3)
		hitAll(info, C.gold, 16)
		ring(groundAt(info.to), 4, C.gold, 0.4, 0.4)
	end)
end
P.sw_burst = function(info)
	local r = info.radius or 12
	local g = groundAt(info.from)
	seal(g, r, C.gold, "氣", 1.2)
	pillar(g, C.gold, 14, 2.5, 0.7)
	task.delay(0.2, function()
		ring(g, r, C.gold, 0.5, 0.8)
		hitAll(info, C.gold, 14)
	end)
end
P.sw_guard = function(info) buff(info, C.sky, "守") end
P.sw_spirit = function(info) buff(info, C.red, "鬪") end
P.sw_wall = function(info)
	buff(info, C.gold, "鐵")
	pillar(groundAt(info.from), C.gold, 7, 2.2, 0.6)
end

-- 궁수 ------------------------------------------------------------
P.ar_aim = function(info)
	shoot(info, C.gold, function(p) emit(p, C.gold, 14, { speed = 22 }) end, RELEASE)
end
P.ar_rapid = function(info)
	for i = 0, 2 do
		shoot(info, C.sword, function(p) emit(p, C.sword, 8) end, RELEASE + i * 0.15)
	end
end
P.ar_poison = function(info)
	shoot(info, C.poison, function(p)
		smoke(p, C.poison, 8)
		emit(p, C.poison, 10)
	end, RELEASE)
end
P.ar_trap = function(info)
	shoot(info, C.cyan, function(p)
		seal(groundAt(p), 3.5, C.cyan, "縛", 1.6)
		emit(p, C.cyan, 10)
	end, RELEASE)
end
P.ar_multi = function(info)
	local from = info.from + Vector3.new(0, 1, 0)
	local r = info.radius or 8
	for i = 1, 5 do
		local dest = info.to + Vector3.new(0, 0.5, 0)
		if i > 1 then
			local a = math.random() * math.pi * 2
			dest += Vector3.new(math.cos(a), 0, math.sin(a)) * (math.random() * r * 0.8)
		end
		shootTo(from, dest, C.gold, function(p) emit(p, C.gold, 6) end, RELEASE + 0.03 * i)
	end
end
P.ar_storm = function(info)
	local r = info.radius or 12
	seal(groundAt(info.to), r, C.gold, "雨", 1.4)
	task.delay(RELEASE, arrowRain, info.to, r, C.gold)
end
P.ar_wind = function(info) buff(info, C.wind, "風") end
P.ar_focus = function(info) buff(info, C.gold, "集") end

-- 도사 ------------------------------------------------------------
P.ta_fire = function(info)
	throw(info, "炎", C.fire, function(p)
		fireBurst(p)
		ring(groundAt(p), 3, C.fire, 0.35, 0.4)
	end)
end
P.ta_bolt = function(info)
	throw(info, "雷", C.thunder, function(p)
		local g = groundAt(p)
		bolt(g + Vector3.new(0, 24, 0), g, C.thunder)
		ring(g, info.radius or 6, C.thunder, 0.4, 0.5)
		hitAll(info, C.thunder, 8)
	end)
end
P.ta_curse = function(info)
	throw(info, "呪", C.purple, function(p)
		smoke(p, C.purple, 10)
		emit(p, C.purple, 10)
	end)
end
P.ta_weak = function(info)
	seal(groundAt(info.to), 3.5, C.purple, "弱", 1.4)
	smoke(info.to, Color3.fromRGB(90, 40, 120), 8)
end
P.ta_bind = function(info)
	seal(groundAt(info.to), 3.5, C.cyan, "鎖", 2)
	emit(info.to, C.cyan, 12)
end
P.ta_storm = function(info)
	local r = info.radius or 14
	local g = groundAt(info.from)
	seal(g, r, C.thunder, "霆", 1.6)
	local spots = {}
	eachTarget(info, function(p)
		table.insert(spots, p)
	end)
	while #spots < (LOW and 4 or 7) do
		local a = math.random() * math.pi * 2
		table.insert(spots, info.from + Vector3.new(math.cos(a), 0, math.sin(a)) * (math.random() * r))
	end
	for i, p in ipairs(spots) do
		task.delay(0.15 + i * 0.12, function()
			local gp = groundAt(p)
			bolt(gp + Vector3.new(0, 24, 0), gp, C.thunder)
		end)
	end
end
P.ta_heal = function(info)
	local g = groundAt(info.from)
	pillar(g, C.heal, 10, 1.6, 0.8)
	emit(info.from, C.heal, 14, { speed = 4, accel = Vector3.new(0, 10, 0), life = 0.7 })
	glyph(info.from + Vector3.new(0, 4.5, 0), "癒", C.heal, 3)
end
P.ta_ward = function(info)
	seal(groundAt(info.from), info.radius or 14, C.gold, "界", 1.6)
	buff(info, C.gold, "界")
end

-- 문주 ------------------------------------------------------------
P.ma_bash = function(info)
	task.delay(0.1, function()
		ring(groundAt(info.to), 4.5, C.earth, 0.35, 0.6)
		emit(info.to, C.earth, 16, { speed = 22 })
		smoke(groundAt(info.to), Color3.fromRGB(200, 180, 150), 6)
	end)
end
P.ma_awe = function(info)
	local g = groundAt(info.from)
	glyph(info.from + Vector3.new(0, 5, 0), "威", C.red, 5)
	ring(g, info.radius or 12, C.red, 0.6, 0.8)
	smoke(g, Color3.fromRGB(120, 30, 25), 10)
	hitAll(info, C.red, 8)
end
P.ma_command = function(info) buff(info, C.gold, "令") end
P.ma_unity = function(info) buff(info, C.sky, "結") end
P.ma_banner = function(info) buff(info, C.red, "旗") end
P.ma_charge = function(info)
	buff(info, C.red, "戰")
	ring(groundAt(info.from), info.radius or 16, C.gold, 0.7, 0.6)
end
P.ma_resolve = function(info) buff(info, C.gold, "堅") end
P.ma_rally = function(info)
	buff(info, C.heal, "振")
	hitAll(info, C.heal, 10, { speed = 4, accel = Vector3.new(0, 10, 0), life = 0.7 })
end

-- 악사 ------------------------------------------------------------
P.mu_wave = function(info)
	local from = info.from + Vector3.new(0, 1, 0)
	local to = info.to + Vector3.new(0, 1, 0)
	for i = 0, 2 do
		task.delay(i * 0.08, function()
			travelRing(from, to, C.cyan, 1.1)
		end)
	end
	task.delay(math.max(0.12, (to - from).Magnitude / 60), function()
		emit(to, C.cyan, 10)
		notes(to, C.cyan, 3)
	end)
end
P.mu_discord = function(info)
	local g = groundAt(info.from)
	for i = 0, 2 do
		task.delay(i * 0.12, function()
			ring(g, info.radius or 10, C.purple, 0.5, 0.4)
		end)
	end
	notes(info.from + Vector3.new(0, 1, 0), C.purple, 6)
	hitAll(info, C.purple, 8)
end
P.mu_sleep = function(info)
	local ball = part(Vector3.new(0.6, 0.6, 0.6), C.sky, CFrame.new(), Enum.PartType.Ball)
	projectile(info.from + Vector3.new(0, 1.2, 0), info.to + Vector3.new(0, 1, 0), 55, ball, C.sky, function(p)
		glyph(p + Vector3.new(0, 3, 0), "眠", Color3.fromRGB(170, 185, 255), 3)
		notes(p, C.sky, 3)
	end)
end
P.mu_heal = function(info)
	buffSong(info, C.heal, "和")
	hitAll(info, C.heal, 10, { speed = 4, accel = Vector3.new(0, 10, 0), life = 0.7 })
end
P.mu_might = function(info) buffSong(info, C.red, "力") end
P.mu_swift = function(info) buffSong(info, C.wind, "疾") end
P.mu_guard = function(info) buffSong(info, C.sky, "護") end
P.mu_grand = function(info)
	local r = info.radius or 16
	local g = groundAt(info.from)
	seal(g, r, C.pink, "樂", 1.6)
	for i, col in ipairs({ C.pink, C.gold, C.cyan }) do
		task.delay(i * 0.15, function()
			ring(g, r, col, 0.6, 0.5)
		end)
	end
	notes(info.from + Vector3.new(0, 1.5, 0), C.pink, 10)
	hitAll(info, C.pink, 10)
end

-- 원거리 기본 공격 ----------------------------------------------------
P["basic:archer"] = function(info)
	shoot(info, Color3.fromRGB(255, 230, 160), function(p) emit(p, C.gold, 5, { speed = 12 }) end, RELEASE + 0.04)
end
P["basic:taoist"] = function(info)
	throw(info, "符", C.gold, function(p) emit(p, C.gold, 6, { speed = 12 }) end, 0.7)
end
P["basic:musician"] = function(info)
	travelRing(info.from + Vector3.new(0, 1, 0), info.to + Vector3.new(0, 1, 0), C.cyan, 0.8)
end

---------------------------------------------------------------------
function SkillFx.play(id, character, info)
	if typeof(info) ~= "table" or typeof(info.from) ~= "Vector3" then
		return
	end
	if typeof(info.to) ~= "Vector3" then
		info.to = info.from
	end
	info.caster = character
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - info.from).Magnitude > MAX_DIST then
		return
	end
	if #getFolder():GetChildren() > (LOW and 150 or 400) then
		return -- 이펙트가 너무 많이 쌓였으면 건너뛴다
	end
	local handler = P[id]
	if handler then
		handler(info)
	end
end

function SkillFx.has(id)
	return P[id] ~= nil
end

function SkillFx.start()
	-- 터치 전용 기기(모바일)이거나 그래픽 품질이 낮으면 가벼운 모드
	LOW = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	pcall(function()
		local q = UserSettings().GameSettings.SavedQualityLevel.Value
		if q > 0 and q <= 3 then
			LOW = true
		end
	end)
	local list = { workspace.Terrain }
	local world = workspace:FindFirstChild("World")
	if world then
		table.insert(list, world)
	end
	groundParams.FilterDescendantsInstances = list
end

return SkillFx
