-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > CombatFxClient
-- 서버가 만든 전투 연출을 내 화면에서 부드럽게 움직인다.
--   DmgPop(데미지 숫자) : 톡 커졌다가 위로 떠오르며 사라짐
--   HitFx(번쩍임·파편) : 미리 만든 Highlight/파티클을 돌려 쓴다 (매 타격 생성 없음)

local TweenService = game:GetService("TweenService")

local POP = TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local FLOAT = TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FADE = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local FLASH = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function animatePop(gui)
	local label = gui:WaitForChild("TextLabel", 1)
	if not label then
		return
	end
	local scale = Instance.new("UIScale")
	scale.Scale = 0.3
	scale.Parent = label
	TweenService:Create(scale, POP, { Scale = 1.35 }):Play()
	task.delay(0.12, function()
		if scale.Parent then
			TweenService:Create(scale, TweenInfo.new(0.1), { Scale = 1 }):Play()
		end
	end)
	local start = gui.StudsOffset
	TweenService:Create(gui, FLOAT, { StudsOffset = start + Vector3.new(0, 2.2, 0) }):Play()
	task.delay(0.5, function()
		if label.Parent then
			TweenService:Create(label, FADE, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

local localPlayer = game:GetService("Players").LocalPlayer
workspace.DescendantAdded:Connect(function(d)
	if d.Name == "DmgPop" and d:IsA("BillboardGui") then
		-- 설정 창에서 피해 숫자를 끄면 내 화면에서만 숨긴다
		if localPlayer:GetAttribute("HideDmgPop") then
			d.Enabled = false
			return
		end
		task.spawn(animatePop, d)
	end
end)

---------------------------------------------------------------------
-- 타격 번쩍임 + 파편 (서버 HitFx 신호)
-- Highlight를 매번 만들고 지우면 렌더링이 순간적으로 끊기므로,
-- 미리 만들어 둔 몇 개를 돌려 쓴다 (대상만 바꾼다).
---------------------------------------------------------------------
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local POOL_SIZE = 4
local fxFolder = Instance.new("Folder")
fxFolder.Name = "LocalHitFx"
fxFolder.Parent = workspace.CurrentCamera

local pool = {}
for i = 1, POOL_SIZE do
	local h = Instance.new("Highlight")
	h.Name = "HitFlash"
	h.FillColor = Color3.new(1, 1, 1)
	h.FillTransparency = 1
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Enabled = false
	h.Parent = fxFolder
	pool[i] = { h = h, tween = nil, token = 0 }
end
local nextSlot = 1

local function flash(model)
	-- 같은 대상이 이미 번쩍이는 중이면 그 칸을 다시 쓴다
	local slot
	for _, s in ipairs(pool) do
		if s.h.Adornee == model and s.h.Enabled then
			slot = s
			break
		end
	end
	if not slot then
		slot = pool[nextSlot]
		nextSlot = nextSlot % POOL_SIZE + 1
	end
	if slot.tween then
		slot.tween:Cancel()
	end
	slot.token += 1
	local token = slot.token
	local h = slot.h
	h.Adornee = model
	-- 하얗게 다 덮지 않고 살짝 밝아지며 테두리가 번쩍 (예전 0.15는 몸 전체가 흰 덩어리로 보였다)
	h.FillTransparency = 0.72
	h.OutlineColor = Color3.new(1, 1, 1)
	h.OutlineTransparency = 0.2
	h.Enabled = true
	slot.tween = TweenService:Create(h, FLASH, { FillTransparency = 1, OutlineTransparency = 1 })
	slot.tween:Play()
	task.delay(FLASH.Time + 0.02, function()
		if slot.token == token then
			h.Enabled = false
			h.Adornee = nil
		end
	end)
end

-- 파편: 하나의 파티클을 맞은 자리로 옮겨 터뜨린다
local burstAtt = Instance.new("Attachment")
burstAtt.Name = "HitBurst"
burstAtt.Parent = workspace.Terrain
local burstPe = Instance.new("ParticleEmitter")
burstPe.Rate = 0
burstPe.Lifetime = NumberRange.new(0.2, 0.35)
burstPe.Speed = NumberRange.new(10, 18)
burstPe.SpreadAngle = Vector2.new(180, 180)
burstPe.LightEmission = 1
burstPe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
burstPe.Drag = 6
burstPe.Parent = burstAtt

local function burst(position, color)
	burstAtt.WorldPosition = position
	burstPe.Color = ColorSequence.new(color)
	burstPe:Emit(14)
end

local hitFxRemote = ReplicatedStorage:WaitForChild("HitFx")
hitFxRemote.OnClientEvent:Connect(function(model, root, color)
	if typeof(model) ~= "Instance" or not model.Parent then
		return
	end
	flash(model)
	if typeof(root) == "Instance" and root:IsA("BasePart") then
		burst(root.Position, typeof(color) == "Color3" and color or Color3.fromRGB(255, 230, 140))
	end
end)
