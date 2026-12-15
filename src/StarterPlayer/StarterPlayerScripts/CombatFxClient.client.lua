-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > CombatFxClient
-- 서버가 만든 전투 연출을 내 화면에서 부드럽게 움직인다.
--   DmgPop(데미지 숫자) : 톡 커졌다가 위로 떠오르며 사라짐
--   HitFlash(하이라이트) : 하얗게 번쩍인 뒤 서서히 사라짐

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

local function animateFlash(h)
	TweenService:Create(h, FLASH, { FillTransparency = 1 }):Play()
end

workspace.DescendantAdded:Connect(function(d)
	if d.Name == "DmgPop" and d:IsA("BillboardGui") then
		task.spawn(animatePop, d)
	elseif d.Name == "HitFlash" and d:IsA("Highlight") then
		animateFlash(d)
	end
end)
