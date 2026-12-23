-- 쓰러졌을 때 화면: 붉게 어두워지고 가운데에 「쓰러졌습니다」와 부활까지 남은 시간
--   (예전에는 대화창 한 줄뿐이라 왜 멈췄는지, 언제 일어나는지 알기 어려웠다)
--   부활은 서버(GameServer)가 Players.RespawnTime 뒤 마을에서 시킨다. 새 캐릭터가 생기면 바로 걷힌다.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "DeathScreen"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 25
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local shade = Instance.new("Frame")
shade.Size = UDim2.fromScale(1, 1)
shade.BackgroundColor3 = Color3.fromRGB(40, 0, 0)
shade.BackgroundTransparency = 1
shade.BorderSizePixel = 0
shade.Parent = gui
local grad = Instance.new("UIGradient")
grad.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.2),
	NumberSequenceKeypoint.new(0.5, 0.75),
	NumberSequenceKeypoint.new(1, 0.2),
})
grad.Rotation = 90
grad.Parent = shade

local title = Instance.new("TextLabel")
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Position = UDim2.fromScale(0.5, 0.36)
title.Size = UDim2.fromOffset(420, 56)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBlack
title.TextSize = 40
title.TextColor3 = Color3.fromRGB(235, 70, 60)
title.TextStrokeTransparency = 0.4
title.Text = "쓰러졌습니다"
title.TextTransparency = 1
title.Parent = gui

local sub = Instance.new("TextLabel")
sub.AnchorPoint = Vector2.new(0.5, 0.5)
sub.Position = UDim2.new(0.5, 0, 0.36, 44)
sub.Size = UDim2.fromOffset(420, 24)
sub.BackgroundTransparency = 1
sub.Font = Enum.Font.GothamBold
sub.TextSize = 16
sub.TextColor3 = Color3.fromRGB(240, 224, 200)
sub.TextStrokeTransparency = 0.5
sub.Text = ""
sub.TextTransparency = 1
sub.Parent = gui
sub:SetAttribute("TrSkip", true) -- 숫자가 매 프레임 바뀐다 (아래에서 직접 영어/한글)

local english = false
pcall(function()
	english = player.LocaleId:sub(1, 2) ~= "ko"
end)

local token = 0
local function onDied()
	token += 1
	local my = token
	gui.Enabled = true
	shade.BackgroundTransparency = 1
	title.TextTransparency, sub.TextTransparency = 1, 1
	local info = TweenInfo.new(0.6)
	TweenService:Create(shade, info, { BackgroundTransparency = 0.35 }):Play()
	TweenService:Create(title, info, { TextTransparency = 0 }):Play()
	TweenService:Create(sub, info, { TextTransparency = 0 }):Play()
	local t0 = os.clock()
	while my == token and gui.Enabled do
		local left = math.max(0, Players.RespawnTime - (os.clock() - t0))
		if english then
			sub.Text = left > 0 and string.format("Reviving in town in %.0fs…", math.ceil(left)) or "Reviving…"
		else
			sub.Text = left > 0 and string.format("%.0f초 뒤 마을에서 깨어납니다…", math.ceil(left)) or "깨어나는 중…"
		end
		task.wait(0.1)
	end
end

local function hide()
	token += 1
	gui.Enabled = false
end

local function watch(char)
	hide()
	local hum = char:WaitForChild("Humanoid", 10)
	if hum then
		hum.Died:Connect(onDied)
	end
end

player.CharacterAdded:Connect(watch)
if player.Character then
	task.spawn(watch, player.Character)
end
