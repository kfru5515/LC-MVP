-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > DoorFade
-- 본거지 대전에 드나들 때 화면을 어둡게 했다가 밝힌다. 대전은 지도 밖 높은 곳에 따로 지어져 있어
-- 문을 열면 실제로는 먼 곳으로 순간이동한다 — 그 장면(지형이 휙 바뀌는 것)이 보이지 않게 가린다.
-- 서버(Hq)가 플레이어 속성 "HqDoor" = "<이름>|<시각>"을 주고 0.32초 뒤에 옮긴다.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "DoorFade"
gui.IgnoreGuiInset = true
gui.DisplayOrder = 60
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local black = Instance.new("Frame")
black.Size = UDim2.fromScale(1, 1)
black.BackgroundColor3 = Color3.fromRGB(8, 6, 6)
black.BackgroundTransparency = 1
black.BorderSizePixel = 0
black.Parent = gui

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0.5)
label.Position = UDim2.fromScale(0.5, 0.5)
label.Size = UDim2.new(0.8, 0, 0, 40)
label.BackgroundTransparency = 1
label.Font = Enum.Font.GothamBold
label.TextSize = 26
label.TextColor3 = Color3.fromRGB(236, 206, 140)
label.TextTransparency = 1
label.Parent = black

local seq = 0
player:GetAttributeChangedSignal("HqDoor"):Connect(function()
	local v = player:GetAttribute("HqDoor")
	if type(v) ~= "string" then
		return
	end
	seq += 1
	local my = seq
	label.Text = v:match("^(.-)|") or v
	TweenService:Create(black, TweenInfo.new(0.28), { BackgroundTransparency = 0 }):Play()
	TweenService:Create(label, TweenInfo.new(0.28), { TextTransparency = 0 }):Play()
	-- 옮겨진 뒤 주변이 불러와질 틈을 조금 두고 밝힌다
	task.delay(1.0, function()
		if my ~= seq then
			return
		end
		TweenService:Create(black, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(label, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
	end)
end)
