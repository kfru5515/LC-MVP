-- ModuleScript | 위치: ReplicatedStorage > SkillFx
-- 스킬 이펙트 (클라이언트 전용). 서버가 Remotes.SkillFx로 (스킬id, 시전자 캐릭터, 정보)를 보내면 여기서 그린다.
-- 정보: from(시전 위치), start(돌진 전 위치), to(대상 위치), radius(범위), targets(대상 HumanoidRootPart 목록)
-- 모바일·저사양(LOW)에서는 입자 수를 절반으로 줄이고 빛·화면 흔들림을 생략하며, 멀리 있는 이펙트는 그리지 않는다.
-- 텍스처(FxTextures)가 있으면 칼날 궤적·법진·번개·불꽃 등을 이미지로 그리고, 없으면 기본 도형으로 대신한다.

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")

local okTex, IMG = pcall(function()
	return require(script.Parent:WaitForChild("FxTextures", 5))
end)
if not okTex or type(IMG) ~= "table" then
	IMG = {}
end
local function has(name)
	return type(IMG[name]) == "string" and IMG[name] ~= ""
end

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
	white = Color3.fromRGB(255, 255, 255),
}
SkillFx.colors = C

local BUILTIN = {
	spark = "rbxasset://textures/particles/sparkles_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
}

local function tex(name, fallback)
	if has(name) then
		return IMG[name]
	end
	return BUILTIN[fallback or name] or BUILTIN.spark
end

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

local function anchor(pos)
	local a = part(Vector3.new(0.2, 0.2, 0.2), Color3.new(), CFrame.new(pos))
	a.Transparency = 1
	return a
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
		elseif x:IsA("ImageLabel") then
			tween(x, t, { ImageTransparency = 1 })
		elseif x:IsA("Frame") and x.BackgroundTransparency < 1 then
			tween(x, t, { BackgroundTransparency = 1 })
		end
	end
end

local function flat(v, y)
	return Vector3.new(v.X, y, v.Z)
end

local function nearLocal(pos, dist)
	local ch = Players.LocalPlayer and Players.LocalPlayer.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	return hrp ~= nil and (hrp.Position - pos).Magnitude <= dist
end

---------------------------------------------------------------------
-- 화면 연출 (내 근처에서 터질 때만): 흔들림, 번쩍임, 순간 빛
---------------------------------------------------------------------
local shakeMag, shakeEnd, shakeLen = 0, 0, 0.001
RunService:BindToRenderStep("SkillFxShake", Enum.RenderPriority.Camera.Value + 1, function()
	local now = os.clock()
	if now >= shakeEnd or shakeMag <= 0 then
		return
	end
	local k = (shakeEnd - now) / shakeLen
	local m = shakeMag * k * k
	local cam = workspace.CurrentCamera
	if cam then
		cam.CFrame = cam.CFrame * CFrame.Angles(
			math.rad((math.random() - 0.5) * m),
			math.rad((math.random() - 0.5) * m),
			math.rad((math.random() - 0.5) * m * 0.5)
		)
	end
end)

local function shake(pos, mag, t)
	if LOW or not nearLocal(pos, 40) then
		return
	end
	local now = os.clock()
	if mag >= shakeMag * math.max(0, (shakeEnd - now) / shakeLen) then
		shakeMag, shakeLen, shakeEnd = mag, t, now + t
	end
end

local screenCC
local function screenFlash(pos, color, strength)
	if not nearLocal(pos, 45) then
		return
	end
	if not screenCC or not screenCC.Parent then
		screenCC = Instance.new("ColorCorrectionEffect")
		screenCC.Name = "SkillFxFlash"
		screenCC.Parent = Lighting
	end
	strength = strength or 0.25
	screenCC.TintColor = Color3.new(1, 1, 1):Lerp(color, 0.35)
	screenCC.Brightness = strength
	screenCC.Contrast = strength * 0.4
	tween(screenCC, 0.35, { TintColor = Color3.new(1, 1, 1), Brightness = 0, Contrast = 0 })
end

local function lightFlash(pos, color, range, bright, t)
	if LOW then
		return
	end
	local a = anchor(pos)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range or 14
	l.Brightness = bright or 3
	l.Shadows = false
	l.Parent = a
	tween(l, t or 0.3, { Brightness = 0 })
	Debris:AddItem(a, (t or 0.3) + 0.1)
end

---------------------------------------------------------------------
-- 이미지 판 (바닥·공중에 눕힌 SurfaceGui) / 빌보드
---------------------------------------------------------------------
local function flatGui(cf, radius, brightness)
	local p = part(Vector3.new(radius * 2, 0.1, radius * 2), Color3.new(), cf)
	p.Transparency = 1
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Top
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = PPS
	g.LightInfluence = 0
	g.Brightness = brightness or 2.5
	g.Parent = p
	local root = Instance.new("Frame")
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = g
	return p, root, g
end

local function imageIn(parent, image, color, transparency, scale, rot)
	local i = Instance.new("ImageLabel")
	i.AnchorPoint = Vector2.new(0.5, 0.5)
	i.Position = UDim2.fromScale(0.5, 0.5)
	i.Size = UDim2.fromScale(scale or 1, scale or 1)
	i.BackgroundTransparency = 1
	i.Image = image
	i.ImageColor3 = color
	i.ImageTransparency = transparency or 0
	i.Rotation = rot or 0
	i.Parent = parent
	return i
end

-- 판 하나에 이미지 한 장 (바닥·공중 어디든 cf의 XZ 평면)
local function flatImage(cf, radius, image, color, transparency, brightness)
	local p, root, g = flatGui(cf, radius, brightness)
	-- 판이 작아도 이미지가 뭉개지지 않게 해상도를 크기에 맞춘다
	g.PixelsPerStud = math.clamp(math.floor(256 / math.max(radius, 1)), 8, 64)
	local img = imageIn(root, image, color, transparency)
	return p, img, root
end

local function billboard(pos, size, image, color, transparency, brightness)
	local a = anchor(pos)
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.new(size, 0, size, 0)
	b.LightInfluence = 0
	b.Brightness = brightness or 3
	b.Parent = a
	local i = Instance.new("ImageLabel")
	i.Size = UDim2.fromScale(1, 1)
	i.BackgroundTransparency = 1
	i.Image = image
	i.ImageColor3 = color
	i.ImageTransparency = transparency or 0
	i.Parent = b
	local sc = Instance.new("UIScale")
	sc.Parent = i
	return a, i, sc, b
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

---------------------------------------------------------------------
-- 입자
---------------------------------------------------------------------
local function emit(pos, color, count, o)
	o = o or {}
	if LOW then
		count = math.ceil(count * 0.5)
	end
	if count <= 0 then
		return
	end
	local life = o.life or 0.35
	local size = o.size or 0.6
	local p = anchor(pos)
	local e = Instance.new("ParticleEmitter")
	e.Texture = o.texture or tex(o.tex or "spark")
	if typeof(color) == "ColorSequence" then
		e.Color = color
	else
		e.Color = ColorSequence.new(color)
	end
	e.LightEmission = o.light or 1
	e.LightInfluence = o.lightInfluence or 0
	if o.grow then
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(1, size) })
	else
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	end
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, o.alpha or 0), NumberSequenceKeypoint.new(1, 1) })
	local sp = o.speed or 18
	e.Speed = NumberRange.new(sp * 0.5, sp)
	e.SpreadAngle = o.spread or Vector2.new(180, 180)
	e.Lifetime = NumberRange.new(life, life * 1.6)
	e.Drag = o.drag or 5
	e.Acceleration = o.accel or Vector3.zero
	if o.streak then
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
		e.Rotation = NumberRange.new(0, 0)
	else
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-90, 90)
	end
	if o.dir then
		e.EmissionDirection = o.dir
	end
	e.Rate = 0
	e.Parent = p
	e:Emit(count)
	Debris:AddItem(p, life * 1.6 + 0.3)
end

-- 날카로운 불티 (속도 방향으로 늘어난 섬광)
local function sparks(pos, color, count, speed)
	if has("spark") then
		emit(pos, color, count, { tex = "spark", streak = true, size = 0.9, speed = speed or 40, life = 0.28, drag = 7 })
	else
		emit(pos, color, count, { speed = speed or 22 })
	end
end

local function smoke(pos, color, n, size)
	emit(pos, color, n or 10, {
		tex = "smoke", light = 0, lightInfluence = 1, size = size or 3, grow = true, speed = 4, life = 0.9,
		accel = Vector3.new(0, 3, 0), alpha = 0.35, drag = 1,
	})
end

local function flames(pos, n, scale)
	scale = scale or 1
	local col = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 236, 170)),
		ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 140, 40)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 40, 20)),
	})
	emit(pos, col, n or 18, {
		texture = has("flame") and IMG.flame or BUILTIN.fire, size = 2.4 * scale, grow = false, speed = 10 * scale,
		life = 0.5, accel = Vector3.new(0, 14, 0), drag = 3,
	})
end

---------------------------------------------------------------------
-- 기본 도형 연출
---------------------------------------------------------------------
-- 섬광 (별 모양 플레어 + 둥근 광휘 + 불티 + 순간 빛)
local function burst(pos, color, power)
	power = power or 1
	if has("flare") then
		local a, img, sc = billboard(pos, 4 * power, IMG.flare, Color3.new(1, 1, 1):Lerp(color, 0.5), 0, 4)
		sc.Scale = 0.35
		img.Rotation = math.random(0, 45)
		tween(sc, 0.18, { Scale = 1.3 })
		tween(img, 0.24, { ImageTransparency = 1, Rotation = img.Rotation + 25 })
		Debris:AddItem(a, 0.3)
	end
	if has("glow") then
		local a, img, sc = billboard(pos, 6 * power, IMG.glow, color, 0.25, 3)
		sc.Scale = 0.5
		tween(sc, 0.3, { Scale = 1.2 })
		tween(img, 0.35, { ImageTransparency = 1 })
		Debris:AddItem(a, 0.4)
	end
	-- 하얀 심 + 색 광구가 터지듯 부풀었다 사라진다 (텍스처가 없어도 보이는 핵심 섬광)
	local core = part(Vector3.new(0.6, 0.6, 0.6) * power, Color3.new(1, 1, 1):Lerp(color, 0.25), CFrame.new(pos), Enum.PartType.Ball)
	core.Transparency = 0.05
	tween(core, 0.16, { Size = Vector3.new(2.6, 2.6, 2.6) * power }, Enum.EasingStyle.Quart)
	fadeOut(core, 0.2)
	local shell = part(Vector3.new(1, 1, 1) * power, color, CFrame.new(pos), Enum.PartType.Ball)
	shell.Transparency = 0.45
	tween(shell, 0.28, { Size = Vector3.new(5, 5, 5) * power }, Enum.EasingStyle.Quart)
	fadeOut(shell, 0.3)
	sparks(pos, color, math.floor(12 * power), 30 + 12 * power)
	sparks(pos, Color3.new(1, 1, 1), math.floor(6 * power), 45 + 10 * power)
	lightFlash(pos, color, 10 + 6 * power, 2 + power, 0.25)
end

-- 퍼져 나가는 충격파 고리
local function ring(pos, r, color, t, thick)
	t = t or 0.5
	if has("ring") then
		local p, img = flatImage(CFrame.new(pos), r, IMG.ring, color, 0, 3)
		p.Size = Vector3.new(r * 0.3, 0.1, r * 0.3)
		tween(p, t, { Size = Vector3.new(r * 2.2, 0.1, r * 2.2) }, Enum.EasingStyle.Quart)
		tween(img, t, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(p, t + 0.1)
		return
	end
	local p, root = flatGui(CFrame.new(pos), r)
	p.Size = Vector3.new(r * 0.3, 0.1, r * 0.3)
	circleIn(root, 1, color, thick or 0.5, 0.75)
	tween(p, t, { Size = Vector3.new(r * 2, 0.1, r * 2) })
	fadeGui(root, t)
	Debris:AddItem(p, t + 0.1)
end

local function glyphLabel(parent, text, color, scale)
	local l = Instance.new("TextLabel")
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, 0.5)
	l.Size = UDim2.fromScale(scale or 0.4, scale or 0.4)
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextScaled = true
	l.TextColor3 = color
	l.Font = Enum.Font.Antique
	l.Parent = parent
	return l
end

-- 바닥 법진 (팔괘 문양 + 가운데 한자), 돌면서 커졌다가 사라진다
local function seal(pos, r, color, text, t)
	t = t or 1.4
	if has("seal") then
		local p, img, root = flatImage(CFrame.new(pos), r, IMG.seal, color, 0, 3)
		if has("glow") then
			local under = imageIn(root, IMG.glow, color, 0.55, 1.25)
			under.ZIndex = 0
			task.delay(t * 0.6, function()
				tween(under, t * 0.4, { ImageTransparency = 1 })
			end)
		end
		if text then
			glyphLabel(root, text, Color3.new(1, 1, 1):Lerp(color, 0.6), 0.22)
		end
		p.Size = Vector3.new(r * 0.6, 0.1, r * 0.6)
		tween(p, 0.3, { Size = Vector3.new(r * 2, 0.1, r * 2) }, Enum.EasingStyle.Back)
		tween(p, t, { CFrame = p.CFrame * CFrame.Angles(0, math.rad(120), 0) }, Enum.EasingStyle.Linear)
		task.delay(t * 0.6, function()
			fadeGui(root, t * 0.4)
		end)
		Debris:AddItem(p, t + 0.1)
		if not LOW then
			emit(pos + Vector3.new(0, 0.3, 0), color, 10, {
				tex = "glow", size = 0.5, speed = 3, life = 0.9, accel = Vector3.new(0, 6, 0), drag = 1,
				spread = Vector2.new(70, 70), dir = Enum.NormalId.Top,
			})
		end
		lightFlash(pos + Vector3.new(0, 1, 0), color, r * 1.6, 2, t * 0.6)
		return
	end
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
		glyphLabel(root, text, color, 0.4)
	end
	p.Size = Vector3.new(r * 1.1, 0.1, r * 1.1)
	tween(p, 0.25, { Size = Vector3.new(r * 2, 0.1, r * 2) }, Enum.EasingStyle.Back)
	tween(p, t, { CFrame = p.CFrame * CFrame.Angles(0, math.rad(150), 0) }, Enum.EasingStyle.Linear)
	task.delay(t * 0.6, function()
		fadeGui(root, t * 0.4)
	end)
	Debris:AddItem(p, t + 0.1)
end

-- 공중에 떠오르는 큰 한자 (스킬 이름 글자) + 뒤에 은은한 광휘
local function glyph(pos, text, color, size)
	size = size or 3.5
	local a = anchor(pos)
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.new(size, 0, size, 0)
	b.LightInfluence = 0
	b.Brightness = 2.5
	b.Parent = a
	if has("glow") then
		local g = Instance.new("ImageLabel")
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.Position = UDim2.fromScale(0.5, 0.5)
		g.Size = UDim2.fromScale(1.8, 1.8)
		g.BackgroundTransparency = 1
		g.Image = IMG.glow
		g.ImageColor3 = color
		g.ImageTransparency = 0.45
		g.Parent = b
		task.delay(0.6, function()
			tween(g, 0.5, { ImageTransparency = 1 })
		end)
	end
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1):Lerp(color, 0.55)
	l.TextStrokeColor3 = Color3.fromRGB(50, 24, 12)
	l.TextStrokeTransparency = 0.15
	l.Font = Enum.Font.Antique
	l.Parent = b
	local sc = Instance.new("UIScale")
	sc.Scale = 1.8
	sc.Parent = l
	l.TextTransparency = 1
	tween(sc, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(l, 0.12, { TextTransparency = 0 })
	tween(a, 1.1, { CFrame = a.CFrame + Vector3.new(0, 2, 0) })
	task.delay(0.6, function()
		tween(l, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
	end)
	Debris:AddItem(a, 1.2)
end

-- 몸에서 피어오르는 기운 (버프)
local function aura(char, color, t)
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local e = Instance.new("ParticleEmitter")
	e.Texture = tex("glow", "spark")
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	e.Speed = NumberRange.new(2, 5)
	e.Acceleration = Vector3.new(0, 7, 0)
	e.SpreadAngle = Vector2.new(60, 60)
	e.Lifetime = NumberRange.new(0.6, 0.9)
	e.Rate = LOW and 8 or 24
	pcall(function()
		e.Shape = Enum.ParticleEmitterShape.Cylinder
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	end)
	e.Parent = hrp
	-- 몸을 감싸는 은은한 빛
	local h = Instance.new("Highlight")
	h.FillColor = color
	h.OutlineColor = color
	h.FillTransparency = 0.75
	h.OutlineTransparency = 0.4
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = char
	tween(h, t, { FillTransparency = 1, OutlineTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(t, function()
		e.Enabled = false
	end)
	Debris:AddItem(e, t + 1)
	Debris:AddItem(h, t + 0.05)
end

-- 바닥에서 솟는 빛기둥 (원기둥 + 부드러운 빛 Beam + 오르는 입자)
local function pillar(pos, color, h, r, t)
	local p = part(Vector3.new(h, r * 0.4, r * 0.4), color, CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)
	-- 한 프레임에 툭 나타나지 않게 0.06초 동안 차오른다
	p.Transparency = 1
	tween(p, 0.06, { Transparency = 0.45 }, Enum.EasingStyle.Linear)
	tween(p, t * 0.3, { Size = Vector3.new(h, r * 1.4, r * 1.4) }, Enum.EasingStyle.Back)
	task.delay(t * 0.3, function()
		tween(p, t * 0.7, { Transparency = 1, Size = Vector3.new(h, r * 0.2, r * 0.2) })
	end)
	Debris:AddItem(p, t + 0.1)
	if has("glow") then
		local base = anchor(pos)
		local a0 = Instance.new("Attachment")
		a0.Parent = base
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, h * 1.2, 0)
		a1.Parent = base
		local bm = Instance.new("Beam")
		bm.Attachment0 = a0
		bm.Attachment1 = a1
		bm.Texture = IMG.glow
		bm.TextureMode = Enum.TextureMode.Stretch
		bm.TextureLength = 1
		bm.FaceCamera = true
		bm.LightEmission = 1
		bm.LightInfluence = 0
		bm.Brightness = 4
		bm.Color = ColorSequence.new(color)
		bm.Width0 = r * 3.2
		bm.Width1 = r * 1.6
		bm.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		bm.Parent = base
		task.spawn(function()
			local t0 = os.clock()
			while bm.Parent do
				local k = (os.clock() - t0) / t
				if k >= 1 then
					break
				end
				local tr = math.clamp(k * 1.2, 0, 1)
				bm.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1 + 0.9 * tr), NumberSequenceKeypoint.new(1, 1) })
				RunService.Heartbeat:Wait()
			end
			base:Destroy()
		end)
	end
	emit(pos + Vector3.new(0, 0.5, 0), color, 16, {
		tex = "glow", size = 0.6, speed = 6, life = 0.8, accel = Vector3.new(0, 18, 0), drag = 1,
		spread = Vector2.new(25, 25), dir = Enum.NormalId.Top,
	})
	lightFlash(pos + Vector3.new(0, 2, 0), color, 18, 3, t)
end

-- 번개 (텍스처 Beam, 없으면 지그재그 조각)
local function bolt(a, b, color)
	if has("bolt") then
		local base = anchor(a)
		local a0 = Instance.new("Attachment")
		a0.Parent = base
		local a1 = Instance.new("Attachment")
		a1.WorldPosition = b
		a1.Parent = base
		local beams = {}
		for i, w in ipairs({ 5.5, 2.2 }) do
			local bm = Instance.new("Beam")
			bm.Attachment0 = a0
			bm.Attachment1 = a1
			bm.Texture = IMG.bolt
			bm.TextureMode = Enum.TextureMode.Stretch
			bm.FaceCamera = true
			bm.LightEmission = 1
			bm.LightInfluence = 0
			bm.Brightness = i == 1 and 3 or 6
			bm.Color = ColorSequence.new(i == 1 and color or Color3.new(1, 1, 1):Lerp(color, 0.3))
			bm.Width0 = w
			bm.Width1 = w
			bm.Segments = 1
			bm.Parent = base
			beams[i] = bm
		end
		task.spawn(function()
			for f = 1, 4 do
				for _, bm in ipairs(beams) do
					bm.CurveSize0 = (math.random() - 0.5) * 6
					bm.CurveSize1 = (math.random() - 0.5) * 6
					bm.Transparency = NumberSequence.new(f == 4 and 0.6 or 0)
				end
				task.wait(0.05)
			end
			for _, bm in ipairs(beams) do
				bm.Transparency = NumberSequence.new(1)
			end
			base:Destroy()
		end)
		burst(b, color, 1.4)
		lightFlash(b + Vector3.new(0, 3, 0), color, 30, 5, 0.35)
		return
	end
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
	lightFlash(b + Vector3.new(0, 3, 0), color, 26, 4, 0.3)
end

-- 두 점 사이 잔상 (돌진) — 빛 띠 Beam
local function streak(a, b, color, width, t)
	local len = (b - a).Magnitude
	if len < 0.5 then
		return
	end
	if has("trail") then
		local base = anchor(a)
		local a0 = Instance.new("Attachment")
		a0.Parent = base
		local a1 = Instance.new("Attachment")
		a1.WorldPosition = b
		a1.Parent = base
		local bm = Instance.new("Beam")
		bm.Attachment0 = a0
		bm.Attachment1 = a1
		bm.Texture = IMG.trail
		bm.TextureMode = Enum.TextureMode.Stretch
		bm.FaceCamera = true
		bm.LightEmission = 1
		bm.LightInfluence = 0
		bm.Brightness = 4
		bm.Color = ColorSequence.new(color)
		bm.Width0 = width * 0.4
		bm.Width1 = width * 2.2
		bm.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0.05) })
		bm.Parent = base
		task.spawn(function()
			local t0 = os.clock()
			while base.Parent do
				local k = (os.clock() - t0) / t
				if k >= 1 then
					break
				end
				bm.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9 + 0.1 * k), NumberSequenceKeypoint.new(1, 0.05 + 0.95 * k) })
				bm.Width1 = width * 2.2 * (1 - k * 0.7)
				RunService.Heartbeat:Wait()
			end
			base:Destroy()
		end)
		return
	end
	local s = part(Vector3.new(width, width * 0.5, len), color, CFrame.lookAt((a + b) / 2, b))
	s.Transparency = 0.3
	fadeOut(s, t, { Size = Vector3.new(0.05, 0.05, len) })
end

-- 칼날 궤적. cf의 XZ 평면, 앞(-Z) 쪽으로 sweep 도 휘두른다.
-- 텍스처가 있으면 초승달 이미지 두 겹(밝은 심 + 색 번짐)을 휘두르는 방향으로 돌리며 지운다.
local function slashSegments(cf, color, r, sweep, t, n)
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

local function slashImage(cf, color, r, sweep, t, flip)
	-- 이미지의 초승달은 위쪽(앞)을 향한다. 판을 앞쪽으로 휘두르듯 돌린다.
	local dir = flip and -1 or 1
	local swing = math.rad(math.clamp(sweep, 60, 200) * 0.35) * dir
	local startCF = cf * CFrame.Angles(0, swing, 0)
	local endCF = cf * CFrame.Angles(0, -swing * 0.6, 0)
	local layers = {
		{ scale = 1.0, col = color, tr = 0.15, bright = 3 },
		{ scale = 0.9, col = Color3.new(1, 1, 1):Lerp(color, 0.25), tr = 0, bright = 5 },
	}
	for _, L in ipairs(layers) do
		local rr = r * L.scale
		local p, img = flatImage(startCF, rr, IMG.slash, L.col, 1, L.bright)
		if flip then
			img.Rotation = 0
			-- 좌우 반전: 가로 크기를 음수로 줄 수 없으니 이미지를 180도 돌린 판을 뒤집어 쓴다
			p.CFrame = startCF * CFrame.Angles(0, 0, math.pi)
		end
		local target = flip and (endCF * CFrame.Angles(0, 0, math.pi)) or endCF
		tween(img, 0.05, { ImageTransparency = L.tr })
		tween(p, t * 0.45, { CFrame = target, Size = Vector3.new(rr * 2.15, 0.1, rr * 2.15) }, Enum.EasingStyle.Quart)
		task.delay(t * 0.3, function()
			tween(img, t * 0.7, { ImageTransparency = 1 })
		end)
		Debris:AddItem(p, t + 0.1)
	end
end

local function slash(cf, color, r, sweep, t, n, flip)
	if has("slash") and sweep < 300 then
		slashImage(cf, color, r, sweep, t, flip)
	else
		slashSegments(cf, color, r, sweep, t, n)
	end
end

-- 회오리 (바람·회전베기)
local function swirl(pos, r, color, t, spin)
	if not has("wind") then
		return
	end
	local p, img = flatImage(CFrame.new(pos), r, IMG.wind, color, 1, 3)
	p.Size = Vector3.new(r, 0.1, r)
	tween(img, 0.06, { ImageTransparency = 0.1 }, Enum.EasingStyle.Linear)
	tween(p, t, { Size = Vector3.new(r * 2.4, 0.1, r * 2.4), CFrame = p.CFrame * CFrame.Angles(0, math.rad(spin or 300), 0) }, Enum.EasingStyle.Quad)
	task.delay(t * 0.4, function()
		tween(img, t * 0.6, { ImageTransparency = 1 })
	end)
	Debris:AddItem(p, t + 0.1)
end

-- 땅 갈라짐 (어두운 금 + 흙먼지 + 튀는 돌)
local function crack(pos, r, t)
	t = t or 1.6
	if has("crack") then
		local p, img = flatImage(CFrame.new(pos) * CFrame.Angles(0, math.random() * 6.28, 0), r, IMG.crack, Color3.fromRGB(46, 32, 22), 0.05, 1)
		local g = p:FindFirstChildOfClass("SurfaceGui")
		g.LightInfluence = 1
		p.Size = Vector3.new(r, 0.1, r)
		tween(p, 0.12, { Size = Vector3.new(r * 2, 0.1, r * 2) }, Enum.EasingStyle.Quart)
		task.delay(t * 0.6, function()
			tween(img, t * 0.4, { ImageTransparency = 1 })
		end)
		Debris:AddItem(p, t + 0.1)
	end
	if LOW then
		return
	end
	for _ = 1, 7 do
		local s = 0.4 + math.random() * 0.7
		local rock = part(Vector3.new(s, s, s), Color3.fromRGB(120, 104, 86), CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), nil, Enum.Material.Slate)
		local a = math.random() * math.pi * 2
		local d = r * (0.5 + math.random() * 0.7)
		local peak = pos + Vector3.new(math.cos(a) * d * 0.5, 2.5 + math.random() * 3, math.sin(a) * d * 0.5)
		local land = pos + Vector3.new(math.cos(a) * d, -0.2, math.sin(a) * d)
		tween(rock, 0.22, { CFrame = CFrame.new(peak) * CFrame.Angles(math.random() * 6, math.random() * 6, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		task.delay(0.22, function()
			tween(rock, 0.25, { CFrame = CFrame.new(land) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.6, function()
				fadeOut(rock, 0.4, { Size = Vector3.new(0.05, 0.05, 0.05) })
			end)
		end)
	end
end

-- 반구 보호막
local function dome(pos, r, color, t)
	local s = part(Vector3.new(r * 0.5, r * 0.5, r * 0.5), color, CFrame.new(pos), Enum.PartType.Ball, Enum.Material.ForceField)
	s.Transparency = 1
	tween(s, 0.08, { Transparency = 0.2 }, Enum.EasingStyle.Linear)
	tween(s, 0.3, { Size = Vector3.new(r * 2, r * 2, r * 2) }, Enum.EasingStyle.Back)
	task.delay(t * 0.5, function()
		fadeOut(s, t * 0.5)
	end)
end

-- 날아가는 물체 (화살·부적·음표 구슬). 도착하면 onHit(위치)
local function projectile(from, to, speed, head, trailColor, onHit, spin, glowSize)
	local dist = (to - from).Magnitude
	local dur = math.max(0.06, dist / speed)
	local rot = CFrame.lookAt(from, from + ((to - from).Magnitude > 0.01 and (to - from) or Vector3.new(0, 0, -1))).Rotation
	head.CFrame = rot + from
	if trailColor then
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.25, 0)
		a0.Parent = head
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.25, 0)
		a1.Parent = head
		local tr = Instance.new("Trail")
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		tr.Color = ColorSequence.new(trailColor)
		tr.LightEmission = 1
		tr.Lifetime = 0.22
		tr.FaceCamera = true
		tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
		tr.Transparency = NumberSequence.new(0.1, 1)
		if has("trail") then
			tr.Texture = IMG.trail
			tr.TextureMode = Enum.TextureMode.Stretch
		end
		tr.Parent = head
		if has("glow") and glowSize then
			local b = Instance.new("BillboardGui")
			b.Size = UDim2.new(glowSize, 0, glowSize, 0)
			b.LightInfluence = 0
			b.Brightness = 3
			b.Parent = head
			local i = Instance.new("ImageLabel")
			i.Size = UDim2.fromScale(1, 1)
			i.BackgroundTransparency = 1
			i.Image = IMG.glow
			i.ImageColor3 = trailColor
			i.ImageTransparency = 0.2
			i.Parent = b
		end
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
			if d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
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
	local p = part(Vector3.new(0.14, 0.14, 2.6), Color3.new(1, 1, 1):Lerp(color, 0.5), CFrame.new())
	return p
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
		l.Font = Enum.Font.Antique
		l.Parent = g
	end
	return p
end

-- 앞으로 날아가며 커지는 음파 고리
local function travelRing(from, to, color, r)
	local rot = CFrame.lookAt(from, to).Rotation * CFrame.Angles(math.rad(-90), 0, 0)
	local t = math.max(0.12, (to - from).Magnitude / 60)
	if has("ring") then
		local p, img = flatImage(rot + from, r, IMG.ring, color, 0.05, 3)
		p.Size = Vector3.new(r, 0.1, r)
		tween(p, t, { CFrame = rot + to, Size = Vector3.new(r * 2.6, 0.1, r * 2.6) }, Enum.EasingStyle.Linear)
		task.delay(t * 0.5, function()
			tween(img, t * 0.6, { ImageTransparency = 1 })
		end)
		Debris:AddItem(p, t + 0.2)
		return
	end
	local p, root = flatGui(rot + from, r)
	p.Size = Vector3.new(r, 0.1, r)
	circleIn(root, 1, color, 0.3, 0.8)
	tween(p, t, { CFrame = rot + to, Size = Vector3.new(r * 2.4, 0.1, r * 2.4) }, Enum.EasingStyle.Linear)
	task.delay(t * 0.5, function()
		fadeGui(root, t * 0.6)
	end)
	Debris:AddItem(p, t + 0.2)
end

local NOTE = { "♪", "♫", "♬" }
local function notes(pos, color, n)
	if has("note") then
		emit(pos, color, n * 2, {
			tex = "note", size = 0.9, speed = 4, life = 1.1, accel = Vector3.new(0, 4, 0), drag = 1.5,
			spread = Vector2.new(80, 80), dir = Enum.NormalId.Top, light = 0.6,
		})
		return
	end
	if LOW then
		n = math.ceil(n / 2)
	end
	for _ = 1, n do
		local start = pos + Vector3.new(math.random(-20, 20) / 10, math.random(0, 15) / 10, math.random(-20, 20) / 10)
		local a = anchor(start)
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
	local n = LOW and 8 or 20
	for _ = 1, n do
		task.delay(math.random() * 0.8, function()
			local ang = math.random() * math.pi * 2
			local d = math.sqrt(math.random()) * r
			local hit = groundAt(center + Vector3.new(math.cos(ang) * d, 0, math.sin(ang) * d))
			local top = hit + Vector3.new(-4, 26, 2)
			projectile(top, hit, 120, arrow(color), color, function(p)
				if not LOW then
					sparks(p, color, 5, 24)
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

local function hitAll(info, color, power)
	power = power or 0.8
	eachTarget(info, function(p)
		burst(p, color, power)
		-- 타격점: 엇갈린 섬광 두 줄 + 발밑 충격파 + 흩어지는 파편
		if not LOW then
			for k = 0, 1 do
				local a = math.random() * math.pi
				local d = Vector3.new(math.cos(a), 0.6 - k * 1.2, math.sin(a)).Unit * (2.2 + power * 1.6)
				streak(p - d, p + d, k == 0 and Color3.new(1, 1, 1) or color, 0.35 * power + 0.15, 0.18)
			end
		end
		ring(groundAt(p), 2.2 + power * 2, color, 0.35, 0.35)
		emit(p, color, math.floor(8 * power), { tex = "shard", size = 0.5, speed = 26, life = 0.45, drag = 4, accel = Vector3.new(0, -30, 0) })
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
	local g = groundAt(info.from)
	ring(g, info.radius or 4, color, 0.6, 0.4)
	seal(g, 3.2, color, nil, 1.1)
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
		projectile(from, to, 160, arrow(color), color, onHit, nil, 1.6)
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
	projectile(info.from + Vector3.new(0, 1.2, 0), info.to + Vector3.new(0, 0.6, 0), 75, head, color, onHit, 14, 2.2 * (size or 1))
end

local P = {}

-- 고레벨(Lv.6~8) 스킬 공통 연출 ------------------------------------------
-- 가장자리를 따라 차례로 솟는 빛기둥 고리
local function pillarRing(center, r, color, n, h)
	n = LOW and math.ceil(n / 2) or n
	for i = 1, n do
		local a = (i / n) * math.pi * 2
		task.delay(i * 0.035, function()
			pillar(center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), color, h or 7, 0.6, 0.75)
		end)
	end
end
-- 바닥에서 피어올라 흩날리는 불티
local function embers(center, color, n, up)
	emit(center + Vector3.new(0, 0.6, 0), color, n or 26, {
		tex = "glow", size = 0.42, speed = 9, life = 1.1, accel = Vector3.new(0, up or 10, 0), drag = 1.6,
		spread = Vector2.new(70, 70), dir = Enum.NormalId.Top,
	})
end
-- 중심에서 바깥으로 뻗어 나가는 빛살 (n갈래)
local function rays(center, r, color, n, width, y)
	n = LOW and math.ceil(n / 2) or n
	local off = math.random() * math.pi
	for i = 1, n do
		local a = off + (i / n) * math.pi * 2
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local base = center + Vector3.new(0, y or 1, 0)
		streak(base + d * 1.2, base + d * r, color, width or 0.6, 0.3)
	end
end
local RELEASE = 0.36 -- 활 모션에서 시위를 놓는 시점 (화살이 이때 날아간다)

-- 검객 ------------------------------------------------------------
P.sw_strike = function(info)
	task.delay(0.08, function()
		slash(strikeCF(info, -35), C.sword, 4.8, 150, 0.32)
		burst(info.to, C.sword, 1)
	end)
end
P.sw_combo = function(info)
	for i, tilt in ipairs({ -35, 35, 0 }) do
		task.delay(0.05 + 0.15 * (i - 1), function()
			slash(strikeCF(info, tilt), C.sword, 4.4, 140, 0.26, nil, i == 2)
			hitAll(info, C.sword, i == 3 and 1.1 or 0.7)
			if i == 3 then
				shake(info.from, 1.2, 0.18)
			end
		end)
	end
end
P.sw_spin = function(info)
	local r = info.radius or 9
	local g = groundAt(info.from)
	local cf = CFrame.new(info.from + Vector3.new(0, 0.3, 0))
	if has("slash") then
		for k = 0, 1 do
			slashImage(cf * CFrame.Angles(0, k * math.pi, 0), C.sword, r * 0.7, 180, 0.38)
		end
	else
		slashSegments(cf, C.sword, r * 0.7, 360, 0.35, LOW and 10 or 20)
	end
	swirl(g + Vector3.new(0, 0.2, 0), r * 0.6, C.sword, 0.45, -420)
	ring(g, r, C.sword, 0.45, 0.5)
	task.delay(0.1, function()
		hitAll(info, C.sword, 0.8)
	end)
	shake(info.from, 1, 0.2)
end
P.sw_charge = function(info)
	local s = info.start or info.from
	streak(s + Vector3.new(0, 1, 0), info.from + Vector3.new(0, 1, 0), C.sword, 1.6, 0.4)
	-- 잔상: 돌진 길 양옆으로 엷은 검광 두 줄
	local dir = flat(info.from - s, 0)
	if dir.Magnitude > 0.5 then
		local side = Vector3.new(-dir.Unit.Z, 0, dir.Unit.X) * 1.1
		streak(s + side + Vector3.new(0, 1.6, 0), info.from + side + Vector3.new(0, 1.6, 0), C.gold, 0.6, 0.35)
		streak(s - side + Vector3.new(0, 0.5, 0), info.from - side + Vector3.new(0, 0.5, 0), C.gold, 0.6, 0.35)
	end
	emit(s + Vector3.new(0, 0.5, 0), Color3.fromRGB(200, 190, 170), 8, { tex = "smoke", light = 0, lightInfluence = 1, size = 2.5, grow = true, speed = 3, life = 0.6, alpha = 0.5, drag = 2 })
	task.delay(0.05, function()
		slash(strikeCF(info, -50), C.gold, 5.4, 160, 0.32)
		hitAll(info, C.gold, 1.3)
		ring(groundAt(info.to), 4.5, C.gold, 0.4, 0.4)
		rays(groundAt(info.to), 6, C.gold, 6, 0.4, 0.8)
		sparks(info.to + Vector3.new(0, 1, 0), C.white, 18, 46)
		shake(info.to, 1.6, 0.22)
	end)
end
P.sw_burst = function(info)
	-- 검기 폭발: 몸 둘레로 검기가 모여 → 공중에 X자 검광 → 사방으로 뻗는 검기와 이중 충격파
	local r = info.radius or 12
	local g = groundAt(info.from)
	seal(g, r, C.gold, "氣", 1.5)
	seal(g, r * 0.55, C.sword, nil, 1.2)
	pillar(g, C.gold, 18, 2.8, 0.9)
	swirl(g + Vector3.new(0, 0.3, 0), r * 0.5, C.sword, 0.45, -540)
	emit(info.from + Vector3.new(0, 1, 0), C.sword, 20, { tex = "glow", size = 0.5, speed = 16, life = 0.3, drag = 6 })
	screenFlash(info.from, C.gold, 0.2)
	task.delay(0.12, function()
		local cf = CFrame.new(info.from + Vector3.new(0, 2.2, 0))
		slash(cf * CFrame.Angles(0, 0, math.rad(45)), C.white, r * 0.6, 200, 0.3)
		slash(cf * CFrame.Angles(0, 0, math.rad(-45)), C.gold, r * 0.6, 200, 0.3, nil, true)
	end)
	task.delay(0.2, function()
		ring(g, r, C.gold, 0.5, 0.8)
		rays(g, r * 1.05, C.sword, 10, 0.7, 1.1)
		task.delay(0.08, function()
			ring(g, r * 0.7, C.white, 0.4, 0.5)
		end)
		task.delay(0.22, function()
			ring(g, r * 1.25, C.gold, 0.6, 0.35)
		end)
		pillarRing(g, r * 0.85, C.gold, 8, 6)
		embers(g, C.gold, 28)
		hitAll(info, C.gold, 1.2)
		crack(g, r * 0.4, 1.5)
		shake(info.from, 2.6, 0.38)
	end)
end
P.sw_guard = function(info)
	buff(info, C.sky, "守")
	dome(info.from, 4, C.sky, 0.9)
end
P.sw_spirit = function(info)
	buff(info, C.red, "鬪")
	flames(groundAt(info.from) + Vector3.new(0, 0.5, 0), 10, 0.6)
end
P.sw_wall = function(info)
	-- 철벽: 금빛 방패 막 + 둘레에 솟는 쇠기둥 + 몸을 두른 금강 법진
	local g = groundAt(info.from)
	buff(info, C.gold, "鐵")
	pillar(g, C.gold, 9, 2.4, 0.7)
	pillarRing(g, 4.2, C.earth, 6, 5)
	seal(g, 5, C.gold, "金", 1.4)
	dome(info.from, 5, C.gold, 1.2)
	sparks(info.from + Vector3.new(0, 1.5, 0), C.gold, 16, 30)
	shake(info.from, 0.8, 0.15)
end

-- 궁수 ------------------------------------------------------------
P.ar_aim = function(info)
	shoot(info, C.gold, function(p)
		burst(p, C.gold, 1.3)
		ring(groundAt(p), 2.5, C.gold, 0.3, 0.3)
	end, RELEASE)
end
P.ar_rapid = function(info)
	for i = 0, 2 do
		shoot(info, C.sword, function(p)
			burst(p, C.sword, 0.6)
		end, RELEASE + i * 0.13)
	end
end
P.ar_poison = function(info)
	shoot(info, C.poison, function(p)
		smoke(p, C.poison, 10, 3.5)
		burst(p, C.poison, 0.8)
		emit(p, C.poison, 10, { tex = "glow", size = 0.5, speed = 6, life = 0.9, accel = Vector3.new(0, 4, 0), drag = 2 })
	end, RELEASE)
end
P.ar_trap = function(info)
	shoot(info, C.cyan, function(p)
		local g = groundAt(p)
		seal(g, 3.8, C.cyan, "縛", 1.6)
		burst(p, C.cyan, 0.8)
		-- 땅에서 솟은 빛사슬 네 줄이 대상을 휘감는다
		for i = 1, 4 do
			local a = i * math.pi / 2 + math.pi / 4
			local from = g + Vector3.new(math.cos(a) * 4.5, 0.2, math.sin(a) * 4.5)
			streak(from, p + Vector3.new(0, 0.6, 0), C.cyan, 0.35, 0.6)
		end
		emit(p, C.cyan, 10, { tex = "glow", size = 0.4, speed = 3, life = 0.9, drag = 1 })
	end, RELEASE)
end
P.ar_multi = function(info)
	local from = info.from + Vector3.new(0, 1, 0)
	local r = info.radius or 8
	for i = 1, 6 do
		local dest = info.to + Vector3.new(0, 0.5, 0)
		if i > 1 then
			local a = math.random() * math.pi * 2
			dest += Vector3.new(math.cos(a), 0, math.sin(a)) * (math.random() * r * 0.8)
		end
		shootTo(from, dest, C.gold, function(p)
			burst(p, C.gold, 0.5)
		end, RELEASE + 0.03 * i)
	end
end
P.ar_storm = function(info)
	-- 폭풍 화살: 하늘에 법진 → 화살비 두 차례 → 땅 곳곳에서 금빛 섬광
	local r = info.radius or 12
	local g = groundAt(info.to)
	seal(g, r, C.gold, "雨", 1.9)
	seal(g + Vector3.new(0, 22, 0), r * 0.8, C.gold, nil, 1.4)
	-- 시위를 떠난 신호탄 한 발이 하늘로
	streak(info.from + Vector3.new(0, 1.5, 0), g + Vector3.new(0, 22, 0), C.white, 0.5, 0.3)
	task.delay(RELEASE, arrowRain, info.to, r, C.gold)
	task.delay(RELEASE + 0.35, arrowRain, info.to, r * 0.8, C.white)
	for i = 1, (LOW and 3 or 6) do
		task.delay(RELEASE + 0.25 + i * 0.07, function()
			local a, d = math.random() * math.pi * 2, math.random() * r * 0.85
			local q = g + Vector3.new(math.cos(a) * d, 0.5, math.sin(a) * d)
			burst(q, C.gold, 0.6)
		end)
	end
	task.delay(RELEASE + 0.5, function()
		ring(g, r, C.gold, 0.5, 0.6)
		pillarRing(g, r * 0.9, C.gold, 6, 5)
		embers(g, C.gold, 18)
		shake(info.to, 1.4, 0.3)
	end)
end
P.ar_wind = function(info)
	buff(info, C.wind, "風")
	swirl(groundAt(info.from) + Vector3.new(0, 0.3, 0), 3.5, C.wind, 0.8, 360)
end
P.ar_focus = function(info)
	-- 집중: 사방의 기운이 눈으로 빨려 들어온다
	buff(info, C.gold, "集")
	local g = groundAt(info.from)
	emit(info.from + Vector3.new(0, 1.6, 0), C.gold, 22, { tex = "glow", size = 0.4, speed = 8, life = 0.6, accel = Vector3.new(0, 5, 0), drag = 3 })
	seal(g, 4.5, C.gold, nil, 1.2)
	ring(g, 6, C.white, 0.5, 0.3)
	glyph(info.from + Vector3.new(0, 7, 0), "眼", C.gold, 2.4)
end

-- 도사 ------------------------------------------------------------
P.ta_fire = function(info)
	throw(info, "炎", C.fire, function(p)
		flames(p, 22, 1)
		burst(p, C.fire, 1.4)
		smoke(p + Vector3.new(0, 1, 0), Color3.fromRGB(70, 55, 45), 6, 3)
		ring(groundAt(p), 3.5, C.fire, 0.35, 0.4)
		shake(p, 1, 0.18)
	end)
end
P.ta_bolt = function(info)
	throw(info, "雷", C.thunder, function(p)
		local g = groundAt(p)
		bolt(g + Vector3.new(0, 28, 0), g, C.thunder)
		ring(g, info.radius or 6, C.thunder, 0.4, 0.5)
		hitAll(info, C.thunder, 0.8)
		shake(g, 1.6, 0.25)
	end)
end
P.ta_curse = function(info)
	throw(info, "呪", C.purple, function(p)
		smoke(p, Color3.fromRGB(80, 30, 110), 12, 3.5)
		burst(p, C.purple, 1)
		glyph(p + Vector3.new(0, 3, 0), "呪", C.purple, 2.6)
	end)
end
P.ta_weak = function(info)
	seal(groundAt(info.to), 3.8, C.purple, "弱", 1.4)
	smoke(info.to, Color3.fromRGB(90, 40, 120), 8)
end
P.ta_bind = function(info)
	local g = groundAt(info.to)
	seal(g, 3.8, C.cyan, "鎖", 2)
	burst(info.to, C.cyan, 0.9)
	-- 부적 사슬: 다섯 방향에서 뻗어 와 대상을 묶는다
	for i = 1, 5 do
		local a = i * math.pi * 2 / 5
		local from = g + Vector3.new(math.cos(a) * 6, 2.5, math.sin(a) * 6)
		task.delay(i * 0.04, function()
			streak(from, info.to + Vector3.new(0, 0.8, 0), C.cyan, 0.3, 0.8)
			glyph(from, "符", C.paper, 1.4)
		end)
	end
	pillar(g, C.cyan, 6, 1.2, 0.6)
end
P.ta_storm = function(info)
	local r = info.radius or 14
	local g = groundAt(info.from)
	seal(g, r, C.thunder, "霆", 1.8)
	screenFlash(info.from, C.thunder, 0.2)
	local spots = {}
	eachTarget(info, function(p)
		table.insert(spots, p)
	end)
	while #spots < (LOW and 4 or 7) do
		local a = math.random() * math.pi * 2
		table.insert(spots, info.from + Vector3.new(math.cos(a), 0, math.sin(a)) * (math.random() * r))
	end
	-- 머리 위로 먹구름이 몰려든다
	smoke(g + Vector3.new(0, 24, 0), Color3.fromRGB(60, 62, 80), LOW and 8 or 16, 9)
	for i, p in ipairs(spots) do
		task.delay(0.15 + i * 0.12, function()
			local gp = groundAt(p)
			bolt(gp + Vector3.new(0, 28, 0), gp, C.thunder)
			ring(gp, 3, C.thunder, 0.3, 0.4)
			sparks(gp + Vector3.new(0, 0.5, 0), C.white, 10, 34)
			shake(gp, 1.2, 0.15)
		end)
	end
	-- 마지막에 한가운데로 굵은 벼락 (두 줄이 겹친다)
	task.delay(0.3 + #spots * 0.12, function()
		bolt(g + Vector3.new(0, 34, 0), g, C.white)
		bolt(g + Vector3.new(1.5, 34, -1), g, C.thunder)
		ring(g, r, C.thunder, 0.5, 0.7)
		rays(g, r * 0.9, C.thunder, 8, 0.5, 0.6)
		embers(g, C.thunder, 20)
		screenFlash(info.from, C.thunder, 0.2)
		shake(g, 2.2, 0.3)
	end)
end
P.ta_heal = function(info)
	local g = groundAt(info.from)
	pillar(g, C.heal, 10, 1.6, 0.9)
	seal(g, 3.5, C.heal, nil, 1.2)
	glyph(info.from + Vector3.new(0, 4.5, 0), "癒", C.heal, 3)
end
P.ta_ward = function(info)
	local r = info.radius or 14
	local g = groundAt(info.from)
	seal(g, r, C.gold, "界", 1.8)
	dome(info.from, r * 0.6, C.gold, 1.4)
	buff(info, C.gold, "界")
	-- 결계 둘레에 팔괘 부적 여덟 장이 떠오른다
	local marks = { "乾", "坤", "震", "巽", "坎", "離", "艮", "兌" }
	for i = 1, (LOW and 4 or 8) do
		local a = i * math.pi * 2 / (LOW and 4 or 8)
		task.delay(i * 0.05, function()
			glyph(g + Vector3.new(math.cos(a) * r * 0.6, 3, math.sin(a) * r * 0.6), marks[i], C.gold, 1.8)
		end)
	end
	pillarRing(g, r * 0.6, C.gold, 8, 5)
end

-- 문주 (창) ------------------------------------------------------------
-- 창끝 찌르기: 내 앞에서 대상 쪽으로 곧게 뻗는 빛줄기
local function spearThrust(info, color, reach, width, side)
	local from = info.from + Vector3.new(0, 1.2, 0)
	local to = (info.to or info.from) + Vector3.new(0, 1.2, 0)
	local dir = flat(to - from, 0)
	if dir.Magnitude < 0.1 then
		dir = Vector3.new(0, 0, -1)
	end
	dir = dir.Unit
	local sideV = Vector3.new(-dir.Z, 0, dir.X) * (side or 0)
	local a = from + dir * 1.5 + sideV
	local b = a + dir * (reach or ((to - from).Magnitude + 1.5))
	streak(a, b, color, width or 0.7, 0.22)
	burst(b, color, 0.6)
end
P.ma_bash = function(info)
	-- 창대를 옆으로 크게 휘둘러 내려친다
	task.delay(0.06, function()
		slash(strikeCF(info, 70), C.earth, 5.2, 120, 0.3)
	end)
	task.delay(0.14, function()
		local g = groundAt(info.to)
		ring(g, 5, C.earth, 0.35, 0.6)
		crack(g, 4, 1.6)
		burst(info.to, C.earth, 1.2)
		smoke(g, Color3.fromRGB(200, 180, 150), 8, 3)
		shake(info.to, 2, 0.25)
	end)
end
P.ma_whirl = function(info)
	local r = info.radius or 10
	local g = groundAt(info.from)
	local cf = CFrame.new(info.from + Vector3.new(0, 0.6, 0))
	if has("slash") then
		for k = 0, 2 do
			task.delay(k * 0.07, function()
				slashImage(cf * CFrame.Angles(0, k * math.pi * 2 / 3, 0), C.red, r * 0.85, 150, 0.36)
			end)
		end
	else
		slashSegments(cf, C.red, r * 0.85, 360, 0.36, LOW and 10 or 20)
	end
	swirl(g + Vector3.new(0, 0.2, 0), r * 0.7, C.gold, 0.5, 520)
	ring(g, r, C.red, 0.45, 0.6)
	smoke(g, Color3.fromRGB(190, 170, 140), 10, 3)
	task.delay(0.12, function()
		hitAll(info, C.red, 0.9)
	end)
	shake(info.from, 1.3, 0.22)
end
P.ma_chain = function(info)
	-- 네 번 찌르기: 좌우로 조금씩 엇갈리며, 마지막은 길고 굵게
	local sides = { -0.5, 0.5, -0.25, 0 }
	for i = 1, 4 do
		task.delay(0.04 + 0.15 * (i - 1), function()
			local last = i == 4
			spearThrust(info, last and C.gold or C.red, nil, last and 1.2 or 0.6, sides[i])
			hitAll(info, last and C.gold or C.red, last and 1.1 or 0.6)
			if last then
				ring(groundAt(info.to), 3.5, C.gold, 0.35, 0.4)
				shake(info.to, 1.4, 0.2)
			end
		end)
	end
end
P.ma_awe = function(info)
	local g = groundAt(info.from)
	-- 창을 땅에 내리꽂는다: 발밑 균열과 솟구치는 흙먼지
	crack(g, 5, 1.6)
	pillar(g, C.red, 7, 1.2, 0.5)
	glyph(info.from + Vector3.new(0, 5, 0), "威", C.red, 5.5)
	ring(g, info.radius or 12, C.red, 0.6, 0.8)
	task.delay(0.1, function()
		ring(g, (info.radius or 12) * 0.7, C.gold, 0.5, 0.5)
	end)
	smoke(g, Color3.fromRGB(120, 30, 25), 10)
	hitAll(info, C.red, 0.8)
	screenFlash(info.from, C.red, 0.18)
	shake(info.from, 1.8, 0.3)
end
P.ma_command = function(info) buff(info, C.gold, "令") end
P.ma_banner = function(info)
	buff(info, C.red, "旗")
	local g = groundAt(info.from)
	pillar(g, C.red, 9, 1.4, 0.7)
	ring(g, info.radius or 16, C.red, 0.6, 0.4)
	embers(g, C.red, 16, 6)
end
P.ma_charge = function(info)
	-- 총공격 명령: 창을 땅에 꽂으며 큰 "戰" 자 → 붉은 기둥 고리 → 전군을 휩쓰는 함성의 파동
	local r = info.radius or 16
	local g = groundAt(info.from)
	buff(info, C.red, "戰")
	glyph(info.from + Vector3.new(0, 9, 0), "戰", C.red, 7)
	seal(g, r, C.red, "軍", 1.6)
	crack(g, 4, 1.4)
	pillar(g, C.red, 14, 2.2, 0.8)
	screenFlash(info.from, C.red, 0.16)
	for i = 0, 2 do
		task.delay(i * 0.14, function()
			ring(g, r * (0.6 + i * 0.25), i == 1 and C.gold or C.red, 0.55, 0.5)
		end)
	end
	pillarRing(g, r * 0.8, C.red, 8, 7)
	flames(g + Vector3.new(0, 0.5, 0), 14, 0.8)
	embers(g, C.gold, 22)
	shake(info.from, 1.8, 0.3)
end
P.ma_resolve = function(info)
	buff(info, C.gold, "堅")
	dome(info.from, 4.5, C.gold, 1.1)
	pillarRing(groundAt(info.from), 3.8, C.gold, 5, 5)
	sparks(info.from + Vector3.new(0, 1.5, 0), C.gold, 12, 26)
end

-- 악사 ------------------------------------------------------------
P.mu_wave = function(info)
	local from = info.from + Vector3.new(0, 1, 0)
	local to = info.to + Vector3.new(0, 1, 0)
	for i = 0, 2 do
		task.delay(i * 0.08, function()
			travelRing(from, to, C.cyan, 1.2)
		end)
	end
	task.delay(math.max(0.12, (to - from).Magnitude / 60), function()
		burst(to, C.cyan, 0.9)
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
	swirl(g + Vector3.new(0, 0.3, 0), (info.radius or 10) * 0.5, C.purple, 0.6, -360)
	notes(info.from + Vector3.new(0, 1, 0), C.purple, 6)
	hitAll(info, C.purple, 0.7)
end
P.mu_sleep = function(info)
	local ball = part(Vector3.new(0.6, 0.6, 0.6), C.sky, CFrame.new(), Enum.PartType.Ball)
	projectile(info.from + Vector3.new(0, 1.2, 0), info.to + Vector3.new(0, 1, 0), 55, ball, C.sky, function(p)
		glyph(p + Vector3.new(0, 3, 0), "眠", Color3.fromRGB(170, 185, 255), 3)
		notes(p, C.sky, 3)
		emit(p, C.sky, 8, { tex = "glow", size = 0.6, speed = 2, life = 1.2, accel = Vector3.new(0, 2, 0), drag = 1 })
	end, nil, 2.2)
end
P.mu_heal = function(info)
	buffSong(info, C.heal, "和")
	eachTarget(info, function(p)
		emit(p, C.heal, 10, { tex = "glow", size = 0.5, speed = 4, accel = Vector3.new(0, 10, 0), life = 0.7 })
	end)
end
P.mu_might = function(info) buffSong(info, C.red, "力") end
P.mu_swift = function(info)
	buffSong(info, C.wind, "疾")
	swirl(groundAt(info.from) + Vector3.new(0, 0.3, 0), 3.2, C.wind, 0.7, 360)
end
P.mu_guard = function(info)
	buffSong(info, C.sky, "護")
	local g = groundAt(info.from)
	dome(info.from, 4.5, C.sky, 1.1)
	seal(g, info.radius or 14, C.sky, nil, 1.4)
	pillarRing(g, 4, C.sky, 6, 4)
end
P.mu_grand = function(info)
	local r = info.radius or 16
	local g = groundAt(info.from)
	seal(g, r, C.pink, "樂", 1.8)
	screenFlash(info.from, C.pink, 0.18)
	for i, col in ipairs({ C.pink, C.gold, C.cyan }) do
		task.delay(i * 0.15, function()
			ring(g, r, col, 0.6, 0.5)
		end)
	end
	notes(info.from + Vector3.new(0, 1.5, 0), C.pink, 10)
	-- 가장자리를 따라 세 빛깔 기둥이 차례로 솟고, 음표가 하늘로 쏟아진다
	pillarRing(g, r * 0.85, C.pink, 6, 6)
	task.delay(0.18, function()
		pillarRing(g, r * 0.55, C.cyan, 5, 5)
	end)
	task.delay(0.36, function()
		pillar(g, C.gold, 16, 2.2, 0.8)
		rays(g, r, C.gold, 8, 0.45, 0.8)
		ring(g, r * 1.2, C.white, 0.6, 0.3)
	end)
	emit(info.from + Vector3.new(0, 2, 0), C.pink, 18, { tex = "glow", size = 0.5, speed = 12, life = 1, accel = Vector3.new(0, 6, 0), drag = 1.5 })
	notes(info.from + Vector3.new(0, 3, 0), C.gold, 8)
	hitAll(info, C.pink, 0.9)
	shake(info.from, 1.4, 0.3)
end

-- 원거리 기본 공격 ----------------------------------------------------
P["basic:archer"] = function(info)
	shoot(info, Color3.fromRGB(255, 230, 160), function(p)
		burst(p, C.gold, 0.5)
	end, RELEASE + 0.04)
end
P["basic:taoist"] = function(info)
	throw(info, "符", C.gold, function(p)
		burst(p, C.gold, 0.6)
	end, 0.7)
end
P["basic:musician"] = function(info)
	travelRing(info.from + Vector3.new(0, 1, 0), info.to + Vector3.new(0, 1, 0), C.cyan, 0.8)
end

-- 중급(Lv.3~5) 스킬 덧연출: 위 기본 연출에 한 겹 더 얹는다 (고레벨만큼 크지는 않게) ---------
local function extend(id, fn)
	local base = P[id]
	P[id] = function(info)
		base(info)
		fn(info)
	end
end
extend("sw_spin", function(info)
	local r = info.radius or 9
	local g = groundAt(info.from)
	task.delay(0.08, function()
		rays(g, r * 0.95, C.sword, 6, 0.4, 1)
		sparks(info.from + Vector3.new(0, 1, 0), C.white, 10, 36)
	end)
end)
extend("sw_spirit", function(info)
	local g = groundAt(info.from)
	pillarRing(g, 3.2, C.red, 4, 5)
	embers(g, C.red, 14, 8)
end)
extend("sw_guard", function(info)
	seal(groundAt(info.from), 4.2, C.sky, "守", 1.1)
end)
extend("ar_poison", function(info)
	task.delay(RELEASE + 0.15, function()
		local g = groundAt(info.to)
		ring(g, 4, C.poison, 0.45, 0.4)
		glyph(info.to + Vector3.new(0, 3.2, 0), "毒", C.poison, 2.2)
	end)
end)
extend("ar_multi", function(info)
	task.delay(RELEASE + 0.2, function()
		local g = groundAt(info.to)
		ring(g, info.radius or 8, C.gold, 0.4, 0.35)
		rays(g, (info.radius or 8) * 0.8, C.gold, 6, 0.3, 0.8)
	end)
end)
extend("ar_wind", function(info)
	local g = groundAt(info.from)
	embers(g, C.wind, 14, 12)
	ring(g, 5, C.wind, 0.5, 0.3)
end)
extend("ta_bolt", function(info)
	task.delay(0.45, function()
		local g = groundAt(info.to)
		bolt(g + Vector3.new(2, 26, -1.5), g, C.white)
		sparks(g + Vector3.new(0, 0.5, 0), C.thunder, 12, 34)
		crack(g, 2.4, 1)
	end)
end)
extend("ta_curse", function(info)
	task.delay(0.45, function()
		local g = groundAt(info.to)
		seal(g, 3.4, C.purple, nil, 1.2)
		pillar(g, C.purple, 6, 1, 0.6)
	end)
end)
extend("ta_weak", function(info)
	glyph(info.to + Vector3.new(0, 3.6, 0), "弱", C.purple, 2.4)
	pillar(groundAt(info.to), C.purple, 5, 0.9, 0.5)
end)
extend("mu_discord", function(info)
	local g = groundAt(info.from)
	rays(g, (info.radius or 10) * 0.9, C.purple, 6, 0.35, 0.8)
	emit(info.from + Vector3.new(0, 1.5, 0), C.purple, 12, { tex = "glow", size = 0.4, speed = 10, life = 0.6, drag = 3 })
end)
extend("mu_sleep", function(info)
	task.delay(0.3, function()
		seal(groundAt(info.to), 3, C.sky, nil, 1.4)
	end)
end)
extend("mu_swift", function(info)
	embers(groundAt(info.from), C.wind, 14, 12)
end)

---------------------------------------------------------------------
-- 광역 무공 (2026-12): 범위가 생긴 스킬은 범위 표시를 덧붙이고, Lv.12·20 광역 무공은 새로 그린다
---------------------------------------------------------------------
local function areaMark(info, color, t)
	local r = info.radius
	if r then
		local g = groundAt(info.to)
		ring(g, r, color, t or 0.45, 0.45)
		hitAll(info, color, 0.6)
	end
end
extend("sw_charge", function(info)
	task.delay(0.08, function()
		areaMark(info, C.gold)
	end)
end)
extend("ar_poison", function(info)
	task.delay(RELEASE + 0.15, function()
		local g = groundAt(info.to)
		smoke(g, C.poison, LOW and 6 or 12, (info.radius or 6) * 0.8)
		areaMark(info, C.poison, 0.7)
	end)
end)
extend("ta_curse", function(info)
	task.delay(0.3, function()
		seal(groundAt(info.to), info.radius or 6, C.purple, "呪", 1.4)
		areaMark(info, C.purple)
	end)
end)
extend("ma_bash", function(info)
	task.delay(0.14, function()
		areaMark(info, C.earth)
	end)
end)
extend("mu_sleep", function(info)
	task.delay(0.35, function()
		local g = groundAt(info.to)
		dome(info.to, info.radius or 6, C.sky, 1)
		areaMark(info, C.sky, 0.8)
		eachTarget(info, function(p)
			glyph(p + Vector3.new(0, 3, 0), "眠", Color3.fromRGB(170, 185, 255), 2)
		end)
		notes(g + Vector3.new(0, 1, 0), C.sky, 4)
	end)
end)

-- 노도검랑: 검을 내려찍으면 땅을 타고 파도 같은 검기 세 겹이 대상까지 밀려가 터진다
P.sw_wave = function(info)
	local r = info.radius or 9
	local a = groundAt(info.from)
	local b = groundAt(info.to)
	task.delay(0.18, function()
		slash(strikeCF(info, -80), C.sky, 6, 170, 0.3)
		crack(a, 3, 1.2)
		for k = 0, 2 do
			task.delay(k * 0.06, function()
				streak(a + Vector3.new(0, 0.6 + k * 0.9, 0), b + Vector3.new(0, 0.6 + k * 0.9, 0), k == 1 and C.white or C.sky, 1.4 - k * 0.3, 0.35)
			end)
		end
		travelRing(a, b, C.sky, 3)
	end)
	task.delay(0.42, function()
		seal(b, r, C.sky, "浪", 1.3)
		ring(b, r, C.sky, 0.5, 0.8)
		task.delay(0.1, function()
			ring(b, r * 1.2, C.white, 0.5, 0.35)
		end)
		rays(b, r, C.sky, 8, 0.5, 1)
		emit(b + Vector3.new(0, 0.5, 0), C.sky, 24, { tex = "glow", size = 0.5, speed = 18, life = 0.5, accel = Vector3.new(0, 14, 0), drag = 3 })
		hitAll(info, C.sky, 1.1)
		shake(info.to, 1.8, 0.28)
	end)
end
-- 만검귀종: 머리 위에 검의 법진 → 수십 자루 검빛이 하늘에서 꽂힌다 (두 차례) → 금빛 대폭발
P.sw_rain = function(info)
	local r = info.radius or 16
	local g = groundAt(info.from)
	seal(g, r, C.gold, "萬", 2.2)
	seal(g + Vector3.new(0, 26, 0), r * 0.75, C.sword, "劍", 1.8)
	pillar(g, C.gold, 24, 3, 1)
	screenFlash(info.from, C.gold, 0.22)
	for wave = 0, 1 do
		local n = LOW and 8 or 18
		for i = 1, n do
			task.delay(0.25 + wave * 0.45 + math.random() * 0.35, function()
				local ang = math.random() * math.pi * 2
				local d = math.sqrt(math.random()) * r
				local hit = g + Vector3.new(math.cos(ang) * d, 0, math.sin(ang) * d)
				hit = groundAt(hit)
				streak(hit + Vector3.new(0, 26, 0), hit + Vector3.new(0, 0.2, 0), wave == 0 and C.sword or C.gold, 0.5, 0.22)
				if not LOW or i % 2 == 0 then
					sparks(hit + Vector3.new(0, 0.3, 0), C.white, 4, 22)
				end
			end)
		end
		task.delay(0.6 + wave * 0.45, function()
			hitAll(info, wave == 0 and C.sword or C.gold, 1)
			ring(g, r * (0.7 + wave * 0.35), wave == 0 and C.sword or C.gold, 0.45, 0.6)
			shake(info.from, 1.6 + wave, 0.25)
		end)
	end
	task.delay(1.15, function()
		rays(g, r * 1.05, C.gold, 12, 0.6, 1.2)
		pillarRing(g, r * 0.9, C.gold, 10, 9)
		embers(g, C.gold, 36)
		crack(g, r * 0.5, 1.8)
		lightFlash(info.from, C.gold, r * 2, 4, 0.5)
	end)
end
-- 벽력폭전: 붉은 화살 한 발 → 꽂힌 곳에서 화염 폭발 + 충격파 두 겹 + 연기
P.ar_burst = function(info)
	local r = info.radius or 10
	shoot(info, C.fire, function(p)
		local g = groundAt(p)
		flames(g, LOW and 4 or 9, 1.4)
		burst(p, C.fire, 1.6)
		ring(g, r, C.fire, 0.45, 0.8)
		task.delay(0.1, function()
			ring(g, r * 1.25, C.gold, 0.5, 0.4)
		end)
		smoke(g, Color3.fromRGB(70, 60, 55), LOW and 6 or 14, r * 0.6)
		rays(g, r, C.fire, 8, 0.6, 0.9)
		crack(g, r * 0.45, 1.4)
		sparks(p, C.gold, 20, 50)
		lightFlash(p, C.fire, r * 2.2, 4, 0.35)
		hitAll(info, C.fire, 1)
		shake(p, 2.2, 0.3)
	end, RELEASE)
end
-- 천라전망: 하늘에 그물 법진 → 화살비 두 번 → 빛그물이 내려앉아 적을 묶는다
P.ar_heaven = function(info)
	local r = info.radius or 15
	local g = groundAt(info.to)
	streak(info.from + Vector3.new(0, 1.5, 0), g + Vector3.new(0, 26, 0), C.cyan, 0.6, 0.3)
	seal(g + Vector3.new(0, 24, 0), r, C.cyan, "網", 1.8)
	seal(g, r, C.cyan, nil, 2.2)
	task.delay(RELEASE, arrowRain, info.to, r, C.cyan)
	task.delay(RELEASE + 0.4, arrowRain, info.to, r * 0.9, C.white)
	task.delay(RELEASE + 0.75, function()
		-- 빛그물: 가장자리에서 가운데로 모이는 여덟 줄
		for i = 1, (LOW and 4 or 8) do
			local a = i / (LOW and 4 or 8) * math.pi * 2
			streak(g + Vector3.new(math.cos(a) * r, 0.4, math.sin(a) * r), g + Vector3.new(0, 0.4, 0), C.cyan, 0.3, 0.7)
		end
		ring(g, r, C.cyan, 0.6, 0.7)
		ring(g, r * 0.5, C.white, 0.5, 0.4)
		pillarRing(g, r * 0.95, C.cyan, 8, 6)
		hitAll(info, C.cyan, 1)
		shake(info.to, 1.6, 0.3)
	end)
end
-- 화룡진부: 불 부적 → 대상 주변을 도는 불의 고리(용) → 솟는 불기둥과 남는 불길
P.ta_firewall = function(info)
	local r = info.radius or 10
	throw(info, "龍", C.fire, function(p)
		local g = groundAt(p)
		seal(g, r, C.fire, "龍", 2.2)
		burst(p, C.fire, 1.4)
		for i = 1, (LOW and 6 or 12) do
			local a = i / (LOW and 6 or 12) * math.pi * 2
			task.delay(i * 0.04, function()
				local q = g + Vector3.new(math.cos(a) * r * 0.8, 0, math.sin(a) * r * 0.8)
				flames(q, LOW and 2 or 3, 1.1)
				pillar(q, C.fire, 8, 0.8, 0.6)
			end)
		end
		swirl(g + Vector3.new(0, 0.4, 0), r * 0.8, C.fire, 0.9, 540)
		task.delay(0.4, function()
			flames(g, LOW and 4 or 8, 1.8)
			ring(g, r, C.gold, 0.5, 0.6)
			embers(g, C.fire, 30, 14)
			lightFlash(p, C.fire, r * 2.4, 3, 0.8)
			hitAll(info, C.fire, 1)
			shake(p, 1.6, 0.3)
		end)
	end, 1.4)
end
-- 낙성천부: 하늘의 법진 → 불타는 별(유성)이 비스듬히 떨어져 대폭발 → 화염 고리와 불티
P.ta_meteor = function(info)
	local r = info.radius or 15
	local g = groundAt(info.to)
	seal(g, r, C.fire, "星", 2.4)
	seal(g + Vector3.new(0, 34, 0), r * 0.6, C.gold, nil, 1.4)
	glyph(info.from + Vector3.new(0, 5, 0), "星", C.gold, 3.5)
	local star = part(Vector3.new(4, 4, 4), C.fire, CFrame.new(), Enum.PartType.Ball, Enum.Material.Neon)
	projectile(g + Vector3.new(-18, 48, 10), g + Vector3.new(0, 1, 0), 70, star, C.fire, function(p)
		screenFlash(p, C.fire, 0.3)
		burst(p, C.fire, 2.2)
		burst(p, C.gold, 1.6)
		ring(g, r, C.fire, 0.55, 1)
		task.delay(0.1, function()
			ring(g, r * 1.3, C.gold, 0.6, 0.5)
		end)
		pillar(g, C.gold, 26, 4, 0.9)
		rays(g, r * 1.1, C.fire, 12, 0.7, 1.2)
		flames(g, LOW and 5 or 12, 2)
		pillarRing(g, r * 0.8, C.fire, 10, 7)
		crack(g, r * 0.6, 2)
		smoke(g, Color3.fromRGB(60, 50, 45), LOW and 8 or 18, r * 0.8)
		embers(g, C.fire, 40, 16)
		lightFlash(p, C.fire, r * 3, 5, 0.6)
		hitAll(info, C.fire, 1.2)
		shake(p, 3.2, 0.45)
	end, nil, 6)
end
-- 진각파창: 발을 구르면 땅이 갈라지며 흙먼지 충격파가 세 겹으로 퍼진다
P.ma_quake = function(info)
	local r = info.radius or 13
	local g = groundAt(info.from)
	seal(g, r, C.earth, "震", 1.6)
	crack(g, r * 0.6, 2)
	for k = 0, 2 do
		task.delay(k * 0.12, function()
			ring(g, r * (0.5 + k * 0.3), k == 1 and C.gold or C.earth, 0.5, 0.8 - k * 0.2)
			smoke(g, Color3.fromRGB(200, 180, 150), LOW and 5 or 10, r * (0.4 + k * 0.25))
		end)
	end
	rays(g, r, C.earth, 10, 0.6, 0.7)
	emit(g + Vector3.new(0, 0.5, 0), Color3.fromRGB(150, 120, 90), 24, { tex = "smoke", light = 0, lightInfluence = 1, size = 1.4, speed = 14, life = 0.6, accel = Vector3.new(0, -20, 0), drag = 2, spread = Vector2.new(80, 80), dir = Enum.NormalId.Top })
	task.delay(0.1, function()
		hitAll(info, C.earth, 1.1)
	end)
	shake(info.from, 3, 0.4)
end
-- 창룡출해: 돌진 궤적을 따라 푸른 용 같은 물결 → 도착점에서 창끝 두 번 + 소용돌이 물기둥
P.ma_dragon = function(info)
	local r = info.radius or 12
	local s = info.start or info.from
	local g = groundAt(info.to)
	streak(s + Vector3.new(0, 1, 0), info.from + Vector3.new(0, 1, 0), C.cyan, 2, 0.45)
	streak(s + Vector3.new(0, 2.2, 0), info.from + Vector3.new(0, 2.2, 0), C.white, 0.6, 0.4)
	glyph(info.from + Vector3.new(0, 5, 0), "蛟", C.cyan, 3.2)
	task.delay(0.08, function()
		spearThrust(info, C.cyan, 9, 1.4, 0)
		seal(g, r, C.cyan, "龍", 1.8)
		swirl(g + Vector3.new(0, 0.4, 0), r * 0.7, C.cyan, 0.8, 720)
		pillar(g, C.cyan, 22, 3.2, 0.9)
		ring(g, r, C.cyan, 0.5, 0.8)
		hitAll(info, C.cyan, 1)
		shake(info.to, 2.2, 0.3)
	end)
	task.delay(0.26, function()
		spearThrust(info, C.white, 11, 1, 0.6)
		ring(g, r * 1.2, C.white, 0.5, 0.4)
		rays(g, r, C.cyan, 10, 0.5, 1.2)
		emit(g + Vector3.new(0, 1, 0), C.sky, 28, { tex = "glow", size = 0.5, speed = 20, life = 0.6, accel = Vector3.new(0, -18, 0), drag = 2, spread = Vector2.new(60, 60), dir = Enum.NormalId.Top })
		hitAll(info, C.white, 0.9)
	end)
end
-- 십면살음: 사방 열 곳에서 칼빛 음파가 가운데로 몰려든다 (두 번)
P.mu_ambush = function(info)
	local r = info.radius or 14
	local g = groundAt(info.from)
	seal(g, r, C.purple, "伏", 1.8)
	notes(info.from + Vector3.new(0, 1.5, 0), C.purple, 8)
	for wave = 0, 1 do
		task.delay(0.1 + wave * 0.18, function()
			local n = LOW and 5 or 10
			for i = 1, n do
				local a = (i + wave * 0.5) / n * math.pi * 2
				local from = g + Vector3.new(math.cos(a) * r, 1.4, math.sin(a) * r)
				streak(from, g + Vector3.new(0, 1.4, 0), wave == 0 and C.purple or C.pink, 0.45, 0.3)
			end
			ring(g, r, wave == 0 and C.purple or C.pink, 0.4, 0.6)
			hitAll(info, wave == 0 and C.purple or C.pink, 0.9)
			shake(info.from, 1.2, 0.2)
		end)
	end
	task.delay(0.45, function()
		pillarRing(g, r * 0.8, C.purple, 10, 5)
		notes(g + Vector3.new(0, 2, 0), C.pink, 6)
	end)
end
-- 광릉절음: 거문고 줄 일곱 가닥이 대상 위로 뻗어 → 핏빛 음공 법진 → 하늘로 솟는 일곱 기둥과 끊어지는 현
P.mu_guangling = function(info)
	local r = info.radius or 15
	local g = groundAt(info.to)
	local from = info.from + Vector3.new(0, 1.4, 0)
	for i = 1, (LOW and 4 or 7) do
		task.delay(i * 0.03, function()
			local off = Vector3.new((math.random() * 2 - 1) * r * 0.5, 0, (math.random() * 2 - 1) * r * 0.5)
			streak(from, g + off + Vector3.new(0, 1.2, 0), i % 2 == 0 and C.ink or C.pink, 0.25, 0.5)
		end)
	end
	glyph(info.from + Vector3.new(0, 5, 0), "絶", C.ink, 3.4)
	task.delay(0.3, function()
		seal(g, r, C.ink, "散", 2.2)
		screenFlash(info.to, C.ink, 0.2)
		for i = 1, 7 do
			local a = i / 7 * math.pi * 2
			task.delay(i * 0.05, function()
				pillar(g + Vector3.new(math.cos(a) * r * 0.65, 0, math.sin(a) * r * 0.65), i % 2 == 0 and C.pink or C.ink, 14, 1, 0.8)
			end)
		end
		ring(g, r, C.ink, 0.6, 0.8)
		task.delay(0.15, function()
			ring(g, r * 1.2, C.pink, 0.6, 0.4)
		end)
		rays(g, r, C.pink, 7, 0.35, 1.4)
		notes(g + Vector3.new(0, 1.5, 0), C.ink, 10)
		lightFlash(info.to, C.pink, r * 2, 3, 0.6)
		hitAll(info, C.ink, 1.1)
		shake(info.to, 2, 0.35)
	end)
end

---------------------------------------------------------------------
-- 화려함 층: 모든 스킬에 공통으로 덧입히는 시전·돌진·강화 연출
--   직업별 대표색 두 가지, 스킬 레벨로 단계(1: Lv.1~7, 2: Lv.8~12, 3: Lv.20)를 나눠 점점 크게 터진다.
---------------------------------------------------------------------
local okJob, JobData = pcall(function()
	return require(script.Parent:WaitForChild("JobData", 5))
end)
local SKILL = {}
if okJob and type(JobData) == "table" and type(JobData.jobs) == "table" then
	for _, job in pairs(JobData.jobs) do
		for _, sk in ipairs(job.skills or {}) do
			SKILL[sk.id] = sk
		end
	end
end
local JOB_COLOR = {
	sw = { C.sword, C.gold },
	ar = { C.wind, C.gold },
	ta = { C.fire, C.paper },
	ma = { C.gold, C.red },
	mu = { C.pink, C.purple },
}

-- 돌진하는 몸 뒤로 남는 잔상
local function afterimages(char, a, b, color)
	if LOW or not char then
		return
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local parts = {}
	for _, x in ipairs(char:GetDescendants()) do
		if x:IsA("BasePart") and x ~= hrp and x.Transparency < 0.9 and #parts < 18 then
			table.insert(parts, x)
		end
	end
	local base = hrp.CFrame
	for i = 1, 4 do
		task.delay(i * 0.03, function()
			local off = a:Lerp(b, i / 5) - base.Position
			for _, x in ipairs(parts) do
				if x.Parent then
					local g = x:Clone()
					for _, c in ipairs(g:GetChildren()) do
						if not c:IsA("SpecialMesh") then
							c:Destroy()
						end
					end
					g.Anchored = true
					g.CanCollide = false
					g.CanQuery = false
					g.CanTouch = false
					g.CastShadow = false
					g.Material = Enum.Material.Neon
					g.Color = color
					g.Transparency = 0.45 + i * 0.08
					if g:IsA("MeshPart") then
						pcall(function()
							g.TextureID = ""
						end)
					end
					g.CFrame = x.CFrame + off
					g.Parent = getFolder()
					fadeOut(g, 0.35)
				end
			end
		end)
	end
end

-- 시전자 주위를 감아 오르는 기운 (두 가닥 나선)
local function spiralUp(pos, color, h, n)
	n = LOW and math.ceil(n / 2) or n
	for i = 1, n do
		task.delay(i * 0.025, function()
			for k = 0, 1 do
				local a = i * 0.7 + k * math.pi
				local y = (i / n) * h
				local p = pos + Vector3.new(math.cos(a) * 1.8, y, math.sin(a) * 1.8)
				local b = part(Vector3.new(0.45, 0.45, 0.45), color, CFrame.new(p), Enum.PartType.Ball)
				tween(b, 0.4, { Size = Vector3.new(0.1, 0.1, 0.1), CFrame = CFrame.new(p + Vector3.new(0, 1.5, 0)) })
				fadeOut(b, 0.4)
			end
		end)
	end
end

local function flourish(id, info)
	local sk = SKILL[id]
	if not sk then
		return
	end
	local cols = JOB_COLOR[string.sub(id, 1, 2)] or { C.gold, C.white }
	local c1, c2 = cols[1], cols[2]
	local lv = sk.level or 1
	local tier = lv >= 20 and 3 or (lv >= 8 and 2 or 1)
	local g = groundAt(info.from)

	-- 시전: 발밑 기파 + 솟구치는 불티 + 손끝 섬광
	ring(g, 3 + tier * 1.5, c1, 0.4, 0.4)
	emit(g + Vector3.new(0, 0.4, 0), c1, 8 + tier * 6, {
		tex = "glow", size = 0.5, speed = 12, life = 0.6, accel = Vector3.new(0, 22, 0), drag = 2,
		spread = Vector2.new(35, 35), dir = Enum.NormalId.Top,
	})
	emit(g + Vector3.new(0, 0.3, 0), c2, 6 + tier * 4, { tex = "spark", streak = true, size = 0.7, speed = 30, life = 0.3, spread = Vector2.new(80, 10) })
	lightFlash(info.from, c1, 12 + tier * 4, 2 + tier, 0.35)

	if sk.rush and info.start and (info.start - info.from).Magnitude > 2 then
		afterimages(info.caster, info.start, info.from, c1)
		streak(info.start + Vector3.new(0, 1, 0), info.from + Vector3.new(0, 1, 0), Color3.new(1, 1, 1), 0.5, 0.25)
		ring(groundAt(info.start), 4, c2, 0.4, 0.5)
	end

	if sk.kind == "buff" or sk.kind == "heal" then
		local c = sk.kind == "heal" and C.heal or c1
		spiralUp(g, c, 6 + tier, 14)
		pillar(g, c, 8 + tier * 2, 1.2, 0.7)
		task.delay(0.15, function()
			ring(g, (sk.radius or 6) * 0.9, c2, 0.6, 0.3)
		end)
		return
	end

	-- 공격: 맞는 자리에 두 겹 충격파, 높은 단계일수록 법진·빛기둥·화면 연출
	local r = info.radius or sk.radius or 5
	local tg = sk.selfAoe and g or groundAt(info.to)
	task.delay(0.12, function()
		ring(tg, r * 1.05, c1, 0.45, 0.5)
		task.delay(0.1, function()
			ring(tg, r * 1.3, c2, 0.5, 0.3)
		end)
	end)
	if tier >= 2 then
		task.delay(0.05, function()
			emit(tg + Vector3.new(0, 0.5, 0), c2, 20, {
				tex = "glow", size = 0.45, speed = 14, life = 1, accel = Vector3.new(0, 12, 0), drag = 1.5,
				spread = Vector2.new(80, 80), dir = Enum.NormalId.Top,
			})
			screenFlash(tg, c1, 0.12)
			shake(tg, 0.8, 0.2)
		end)
	end
	if tier >= 3 then
		pillar(g, c1, 16, 1.6, 0.9)
		task.delay(0.3, function()
			pillar(tg, Color3.new(1, 1, 1):Lerp(c1, 0.4), 30, 2.4, 1)
			for i = 1, (LOW and 3 or 6) do
				local a = i / 6 * math.pi * 2
				task.delay(i * 0.04, function()
					streak(tg + Vector3.new(0, 1, 0), tg + Vector3.new(math.cos(a) * r * 1.2, 1, math.sin(a) * r * 1.2), c2, 0.8, 0.35)
				end)
			end
			screenFlash(tg, c1, 0.3)
			shake(tg, 1.6, 0.35)
		end)
	end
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
		local ok, err = pcall(flourish, id, info)
		if not ok then
			warn("[SkillFx] flourish " .. tostring(id) .. ": " .. tostring(err))
		end
	end
end

function SkillFx.has(id)
	return P[id] ~= nil
end

function SkillFx.start()
	-- 터치 전용 기기(모바일)이거나 그래픽 품질이 낮으면 가벼운 모드
	LOW = require(script.Parent:WaitForChild("Device")).lowFx
	local list = { workspace.Terrain }
	local world = workspace:FindFirstChild("World")
	if world then
		table.insert(list, world)
	end
	groundParams.FilterDescendantsInstances = list
	-- 텍스처를 미리 받아 두어 첫 사용 때 깜빡이지 않게
	task.spawn(function()
		local list2 = {}
		for _, id in pairs(IMG) do
			if type(id) == "string" and id ~= "" then
				local d = Instance.new("Decal")
				d.Texture = id
				table.insert(list2, d)
			end
		end
		if #list2 > 0 then
			pcall(function()
				game:GetService("ContentProvider"):PreloadAsync(list2)
			end)
		end
	end)
end

---------------------------------------------------------------------
-- 몬스터·NPC 무공 연출: 서버(CombatFx.mob)가 MobFx로 (종류, 정보)를 보낸다.
--   charge {pos, color, t}            기 모으기 — 사방에서 빛줄기가 빨려 들고 광구가 부풀어 오른다
--   disc   {pos, r, color, big}       원형 폭발 — 충격파 두 겹·빛살·흙먼지·불티, 크면 땅 균열·빛기둥
--   donut  {pos, r1, r2, color}       고리 폭발 — 안쪽은 비우고 바깥 고리에서 터진다
--   rect   {pos, dir, len, w, color}  곧은 검기 — 띠를 따라 섬광이 달리고 끝에서 터진다
--   heal   {pos, r, color}            회복 — 감아 오르는 기운과 빛기둥
---------------------------------------------------------------------
local MOB = {}
MOB.charge = function(o)
	local c = o.color or C.red
	local t = math.clamp(o.t or 1, 0.3, 5)
	local center = o.pos + Vector3.new(0, 2.5, 0)
	local n = LOW and 4 or 9
	for i = 1, n do
		task.delay((i - 1) / n * t * 0.8, function()
			local a = math.random() * math.pi * 2
			local from = center + Vector3.new(math.cos(a) * 7, (math.random() - 0.3) * 4, math.sin(a) * 7)
			streak(from, center, i % 3 == 0 and Color3.new(1, 1, 1) or c, 0.25, 0.25)
		end)
	end
	local ball = part(Vector3.new(0.4, 0.4, 0.4), c, CFrame.new(center), Enum.PartType.Ball)
	ball.Transparency = 0.25
	tween(ball, t, { Size = Vector3.new(2.4, 2.4, 2.4) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(ball, t)
	emit(groundAt(o.pos) + Vector3.new(0, 0.3, 0), c, 10, {
		tex = "glow", size = 0.45, speed = 6, life = 0.8, accel = Vector3.new(0, 14, 0), drag = 1,
		spread = Vector2.new(40, 40), dir = Enum.NormalId.Top,
	})
	ring(groundAt(o.pos), 5, c, math.min(t, 0.8), 0.3)
end
MOB.disc = function(o)
	local c = o.color or C.red
	local r = o.r or 8
	local g = o.pos
	local power = math.clamp(r / 8, 0.7, 2.6)
	ring(g, r, c, 0.45, 0.6)
	task.delay(0.08, function()
		ring(g, r * 1.25, Color3.new(1, 1, 1):Lerp(c, 0.5), 0.5, 0.3)
	end)
	burst(g + Vector3.new(0, 1.5, 0), c, power)
	rays(g, r, c, 8, 0.5, 0.8)
	smoke(g + Vector3.new(0, 0.6, 0), Color3.fromRGB(120, 100, 80), math.floor(6 + r * 0.6), 2 + r * 0.12)
	embers(g, c, math.floor(10 + r), 12)
	if o.big or r >= 12 then
		crack(g, r * 0.8, 1.8)
		pillar(g, c, 10 + r * 0.6, 1 + r * 0.06, 0.6)
		screenFlash(g, c, 0.18)
	end
	lightFlash(g + Vector3.new(0, 2, 0), c, r * 2, 3, 0.4)
	shake(g, math.clamp(r / 10, 0.5, 2), 0.25)
end
MOB.donut = function(o)
	local c = o.color or C.red
	local r1, r2 = o.r1 or 4, o.r2 or 12
	local g = o.pos
	ring(g, r2, c, 0.45, 0.6)
	ring(g, r1, Color3.new(1, 1, 1), 0.35, 0.3)
	local n = LOW and 6 or 12
	for i = 1, n do
		local a = i / n * math.pi * 2
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local m = (r1 + r2) / 2
		task.delay(i * 0.012, function()
			burst(g + d * m + Vector3.new(0, 1, 0), c, 0.6)
		end)
		streak(g + d * r1 + Vector3.new(0, 0.8, 0), g + d * r2 + Vector3.new(0, 0.8, 0), c, 0.5, 0.3)
	end
	embers(g, c, 14, 10)
	shake(g, 0.8, 0.2)
end
MOB.rect = function(o)
	local c = o.color or C.red
	local dir = typeof(o.dir) == "Vector3" and Vector3.new(o.dir.X, 0, o.dir.Z) or Vector3.new(0, 0, -1)
	if dir.Magnitude < 0.01 then
		dir = Vector3.new(0, 0, -1)
	end
	dir = dir.Unit
	local len, w = o.len or 20, o.w or 5
	local a = o.pos + Vector3.new(0, 1.2, 0)
	local b = a + dir * len
	streak(a, b, Color3.new(1, 1, 1), w * 0.35, 0.3)
	streak(a, b, c, w * 0.8, 0.45)
	local n = LOW and 3 or 6
	for i = 1, n do
		task.delay(i * 0.035, function()
			local p = a:Lerp(b, i / n)
			sparks(p, c, 6, 34)
			if i % 2 == 0 then
				ring(groundAt(p), w * 0.7, c, 0.35, 0.35)
			end
		end)
	end
	task.delay(n * 0.035, function()
		burst(b, c, math.clamp(w / 5, 0.7, 1.8))
		smoke(groundAt(b) + Vector3.new(0, 0.5, 0), Color3.fromRGB(120, 100, 80), 6, 2.4)
		if len >= 30 then
			crack(groundAt(b), w, 1.4)
		end
	end)
	lightFlash(a, c, len * 0.6, 3, 0.35)
	shake(a, 0.7, 0.2)
end
MOB.heal = function(o)
	local c = o.color or C.heal
	local g = o.pos
	pillar(g, c, 12, 1.4, 0.8)
	spiralUp(g, c, 8, 16)
	ring(g, o.r or 6, c, 0.6, 0.4)
	emit(g + Vector3.new(0, 1, 0), c, 18, {
		tex = "glow", size = 0.5, speed = 8, life = 1, accel = Vector3.new(0, 10, 0), drag = 1.5,
		spread = Vector2.new(60, 60), dir = Enum.NormalId.Top,
	})
end

-- 고강화 성공 (+7 이상): 하늘로 솟는 빛기둥, 법진, 겹 충격파, 빛살. 단계가 높을수록 크고 길다
MOB.enchant = function(o)
	local lv = o.level or 7
	local c = o.color or C.gold
	local k = math.clamp(lv - 6, 1, 5) -- +7:1 … +11:5
	local g = groundAt(o.pos + Vector3.new(0, 2, 0))
	seal(g, 4 + k * 1.5, c, "強", 1.2 + k * 0.3)
	pillar(g, c, 14 + k * 8, 1.6 + k * 0.4, 1 + k * 0.25)
	for i = 0, k do
		task.delay(i * 0.12, function()
			ring(g, 5 + i * 3 + k, i % 2 == 0 and c or Color3.new(1, 1, 1), 0.6, 0.6)
		end)
	end
	rays(g, 6 + k * 2, c, 6 + k * 2, 0.7, 1.2)
	embers(g, c, 20 + k * 10, 14)
	burst(g + Vector3.new(0, 3, 0), c, 1 + k * 0.4)
	if k >= 3 then
		for i = 1, (LOW and 2 or 4) do
			task.delay(0.1 * i, function()
				local a = math.random() * math.pi * 2
				bolt(g + Vector3.new(math.cos(a) * 3, 30, math.sin(a) * 3), g + Vector3.new(0, 1, 0), C.thunder)
			end)
		end
	end
	lightFlash(g + Vector3.new(0, 4, 0), c, 30 + k * 8, 4, 1)
	screenFlash(g, c, 0.15 + k * 0.05)
	shake(g, 0.8 + k * 0.3, 0.4)
end

function SkillFx.mob(kind, info)
	if typeof(info) ~= "table" or typeof(info.pos) ~= "Vector3" then
		return
	end
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - info.pos).Magnitude > MAX_DIST then
		return
	end
	if #getFolder():GetChildren() > (LOW and 150 or 400) then
		return
	end
	local f = MOB[kind]
	if f then
		f(info)
	end
end

-- 테스트용: Studio에서 위치를 직접 주고 연출만 볼 때
SkillFx._debug = { burst = burst, slash = slash, seal = seal, ring = ring, bolt = bolt, pillar = pillar, crack = crack }

return SkillFx
