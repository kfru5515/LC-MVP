-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > GrowthUI
-- 「友」 강호 소식 창 (왼쪽 위 ⚙ · 寶 · 黨 오른쪽, 또는 U 키) — 규칙은 ReplicatedStorage.Growth, 서버는 Growth.server
--   · 오늘의 수련장 3곳 (자정에 바뀐다) · 주말 수련 이벤트 · 내 보너스(복귀·친구 동행·수련 단약)
--   · 친구 초대: 로블록스 초대 창을 띄운다 (초대 링크에 내 userId를 실어 보낸다)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local SocialService = game:GetService("SocialService")

local Growth = require(ReplicatedStorage:WaitForChild("Growth"))
local isMobile = require(ReplicatedStorage:WaitForChild("Device")).isMobile

local player = Players.LocalPlayer

local C = {
	panel = Color3.fromRGB(24, 18, 16),
	row = Color3.fromRGB(46, 34, 26),
	edge = Color3.fromRGB(206, 162, 84),
	gold = Color3.fromRGB(240, 198, 112),
	text = Color3.fromRGB(236, 224, 200),
	dim = Color3.fromRGB(166, 146, 116),
	ok = Color3.fromRGB(46, 120, 62),
	hot = Color3.fromRGB(196, 72, 48),
}

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function corner(o, r)
	make("UICorner", { CornerRadius = r or UDim.new(0, 8) }, o)
end
local function stroke(o, t)
	make("UIStroke", { Color = C.edge, Thickness = t or 1.5, Transparency = 0.2 }, o)
end
local function label(parent, text, size, color, props)
	local l = make("TextLabel", {
		BackgroundTransparency = 1,
		Text = text,
		Font = Enum.Font.Gotham,
		TextSize = size or 13,
		TextColor3 = color or C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		RichText = true,
		Size = UDim2.new(1, 0, 0, (size or 13) + 6),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, parent)
	for k, v in pairs(props or {}) do
		l[k] = v
	end
	return l
end

local gui = make("ScreenGui", { Name = "GrowthUI", ResetOnSpawn = false, DisplayOrder = 7, IgnoreGuiInset = true }, player:WaitForChild("PlayerGui"))

local openBtn = make("TextButton", {
	BackgroundColor3 = Color3.fromRGB(18, 14, 12),
	BackgroundTransparency = 0.25,
	Text = "友",
	Font = Enum.Font.GothamBlack,
	TextSize = 20,
	TextColor3 = C.gold,
	AutoButtonColor = true,
	Visible = false,
}, gui)
corner(openBtn, UDim.new(1, 0))
stroke(openBtn)
-- 이벤트 중이면 빨간 점
local dot = make("Frame", { Size = UDim2.fromOffset(12, 12), Position = UDim2.new(1, -10, 0, -2), BackgroundColor3 = C.hot, Visible = false }, openBtn)
corner(dot, UDim.new(1, 0))
local function placeButton()
	local r = GuiService.TopbarInset
	local h = r.Height > 0 and r.Height or 58
	local size = math.clamp(h - 14, 36, 44)
	openBtn.Size = UDim2.fromOffset(size, size)
	openBtn.Position = UDim2.fromOffset(math.max(r.Min.X, 0) + 8 + (size + 8) * 3, math.max(r.Min.Y, 0) + (h - size) / 2)
end
placeButton()
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placeButton)

local W = isMobile and 340 or 400
local panel = make("Frame", {
	Size = UDim2.fromOffset(W, isMobile and 330 or 470),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.05,
	Visible = false,
}, gui)
corner(panel, UDim.new(0, 12))
stroke(panel, 2)
label(panel, "友  강호 소식", 20, C.gold, { Font = Enum.Font.GothamBlack, Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -60, 0, 26), AutomaticSize = Enum.AutomaticSize.None })
local closeBtn = make("TextButton", { Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, -42, 0, 10), BackgroundColor3 = C.row, Text = "X", Font = Enum.Font.GothamBlack, TextSize = 15, TextColor3 = C.text }, panel)
corner(closeBtn, UDim.new(0, 6))

local body = make("ScrollingFrame", {
	Size = UDim2.new(1, -24, 1, -56),
	Position = UDim2.fromOffset(12, 48),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 4,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, panel)
make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, body)
make("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 8) }, body)

local function section(title, order)
	local f = make("Frame", { BackgroundColor3 = C.row, BackgroundTransparency = 0.3, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, body)
	corner(f, UDim.new(0, 8))
	make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, f)
	make("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, f)
	label(f, title, 15, C.gold, { Font = Enum.Font.GothamBold, LayoutOrder = 0 })
	return f
end

local launchSec = section("출시 기념 이벤트", 0)
local launchText = label(launchSec, "", 13, C.text, { LayoutOrder = 1 })
local dailySec = section("오늘의 수련장", 1)
local dailyText = label(dailySec, "", 13, C.text, { LayoutOrder = 1 })
local weekendSec = section("주말 수련 이벤트", 2)
local weekendText = label(weekendSec, "", 13, C.text, { LayoutOrder = 1 })
local mySec = section("내 보너스", 3)
local myText = label(mySec, "", 13, C.text, { LayoutOrder = 1 })
local inviteSec = section("친구 초대", 4)
local inviteText = label(inviteSec, "", 13, C.text, { LayoutOrder = 1 })
local inviteBtn = make("TextButton", {
	Size = UDim2.new(1, 0, 0, 38),
	BackgroundColor3 = C.ok,
	Text = "친구 초대하기",
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	TextColor3 = Color3.new(1, 1, 1),
	LayoutOrder = 2,
}, inviteSec)
corner(inviteBtn, UDim.new(0, 6))
local inviteNote = label(inviteSec, "", 12, C.dim, { LayoutOrder = 3 })

local function hm(sec)
	sec = math.max(0, math.floor(sec))
	local h, m = math.floor(sec / 3600), math.floor(sec % 3600 / 60)
	if h >= 24 then
		return string.format("%d일 %d시간", math.floor(h / 24), h % 24)
	end
	return h > 0 and string.format("%d시간 %d분", h, m) or string.format("%d분", m)
end

local function refresh()
	local now = os.time()
	local lines = {}
	for i, r in ipairs(Growth.dailyRegions(now)) do
		table.insert(lines, string.format("<b>%s</b>  %s <font color=\"#a6927a\">(%s)</font>", Growth.BAND_NAMES[i] or "", r.name, r.level or ""))
	end
	local untilMid = 86400 - ((now + 9 * 3600) % 86400)
	table.insert(lines, string.format("<font color=\"#a6927a\">이 사냥터에서 잡으면 경험치 %.1f배 · 금전 %.1f배 · %s 뒤에 바뀝니다</font>", Growth.DAILY_EXP, Growth.DAILY_GOLD, hm(untilMid)))
	dailyText.Text = table.concat(lines, "\n")

	local lon, lt = Growth.launch(now)
	launchSec.Visible = lon ~= nil
	if lon then
		launchText.Text = string.format("<font color=\"#f06a4a\"><b>진행 중!</b></font> 모든 처치 경험치 %.1f배 · %s 남음\n이 기간에 들어온 무인은 칭호 <b>〔%s〕</b>(영구)와 선물:\n%s%s", Growth.LAUNCH_EXP, hm(lt - now), Growth.FOUNDER_TITLE, Growth.LAUNCH_GIFT.text, player:GetAttribute("Founder") and "\n<font color=\"#7fd18a\">받았습니다</font>" or "")
	elseif lon == false then
		launchText.Text = string.format("%s 뒤에 시작 · %d일 동안 모든 처치 경험치 %.1f배\n기간 중에 들어오면 칭호 <b>〔%s〕</b>(영구)와 선물: %s", hm(lt - now), Growth.LAUNCH_DAYS, Growth.LAUNCH_EXP, Growth.FOUNDER_TITLE, Growth.LAUNCH_GIFT.text)
	end
	local on, t = Growth.weekend(now)
	if on then
		weekendText.Text = string.format("<font color=\"#f06a4a\"><b>진행 중!</b></font> 모든 처치 경험치 %.1f배 · %s 남음\n<font color=\"#a6927a\">매주 금요일 18시 ~ 일요일 24시</font>", Growth.WEEKEND_EXP, hm(t - now))
	else
		weekendText.Text = string.format("%s 뒤에 시작 (모든 처치 경험치 %.1f배)\n<font color=\"#a6927a\">매주 금요일 18시 ~ 일요일 24시</font>", hm(t - now), Growth.WEEKEND_EXP)
	end

	local my = {}
	local cb = player:GetAttribute("ComebackUntil") or 0
	if cb > now then
		table.insert(my, string.format("복귀 보너스: 경험치 %.1f배 · %s 남음", Growth.COMEBACK_EXP, hm(cb - now)))
	end
	if player:GetAttribute("FriendBonus") then
		table.insert(my, string.format("친구 동행: 같은 서버에 친구가 있어 경험치 +%d%%", math.floor((Growth.FRIEND_EXP - 1) * 100 + 0.5)))
	end
	local eb = player:GetAttribute("ExpBoostUntil") or 0
	if eb > now then
		table.insert(my, string.format("수련 단약: 경험치 2배 · %s 남음", hm(eb - now)))
	end
	if #my == 0 then
		table.insert(my, string.format("<font color=\"#a6927a\">지금은 없습니다. 친구와 같은 서버에서 사냥하면 경험치 +%d%%, %d일 넘게 쉬었다 돌아오면 2시간 동안 %.1f배</font>", math.floor((Growth.FRIEND_EXP - 1) * 100 + 0.5), Growth.COMEBACK_DAYS, Growth.COMEBACK_EXP))
	end
	myText.Text = table.concat(my, "\n")

	local n = player:GetAttribute("RefCount") or 0
	local pend = player:GetAttribute("RefPending") or 0
	inviteText.Text = string.format("내 초대로 처음 온 친구가 <b>Lv.%d</b>이 되면 <b>둘 다</b>:\n%s\n받은 초대 보상 %d / %d%s", Growth.REFERRAL_LEVEL, Growth.REFERRAL_REWARD.text, n, Growth.REFERRAL_MAX, pend > 0 and string.format(" (받을 것 %d)", pend) or "")
	if player:GetAttribute("Referred") then
		inviteNote.Text = string.format("나는 친구의 초대로 왔습니다: Lv.%d이 되면 보상을 받습니다.", Growth.REFERRAL_LEVEL)
	elseif inviteNote.Text == "" then
		inviteNote.Text = "초대 창에서 친구를 고르면 게임 초대 알림이 갑니다. 이미 이 게임을 해 본 계정은 보상 대상이 아닙니다."
	end
	dot.Visible = on or lon == true
end

local open = false
local function setOpen(v)
	open = v
	panel.Visible = v
	if v then
		refresh()
	end
end
openBtn.MouseButton1Click:Connect(function()
	setOpen(not open)
end)
closeBtn.MouseButton1Click:Connect(function()
	setOpen(false)
end)

local inviting = false
inviteBtn.MouseButton1Click:Connect(function()
	if inviting then
		return
	end
	inviting = true
	local ok, can = pcall(function()
		return SocialService:CanSendGameInviteAsync(player)
	end)
	if ok and can then
		pcall(function()
			local opts = Instance.new("ExperienceInviteOptions")
			opts.PromptMessage = "함께 강호를 누빌 친구를 불러 보세요!"
			opts.LaunchData = Growth.INVITE_PREFIX .. tostring(player.UserId)
			SocialService:PromptGameInvite(player, opts)
		end)
	else
		inviteNote.Text = "지금은 초대 창을 열 수 없습니다. (로블록스 설정에서 초대가 막혀 있거나 Studio 시험 중)"
	end
	task.wait(1)
	inviting = false
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.U then
		setOpen(not open)
	end
end)

local function onChar()
	openBtn.Visible = player.Character ~= nil
	if not player.Character then
		setOpen(false)
	end
end
player.CharacterAdded:Connect(onChar)
player.CharacterRemoving:Connect(function()
	task.defer(onChar)
end)
onChar()

task.spawn(function()
	while true do
		if open then
			refresh()
		else
			dot.Visible = (Growth.weekend()) or Growth.launch() == true
		end
		task.wait(open and 1 or 15)
	end
end)
