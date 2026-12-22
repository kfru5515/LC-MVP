-- 모바일 원형 행동 버튼 (공격·질주·보법·말 타기가 같은 모양을 쓴다). 클라이언트 전용.
-- 모양: 바깥 은은한 색 후광 → 금속 금테 → 칠기 몸통(위가 밝은 색, 아래로 어두워짐) → 안쪽 가는 금 링
--       → 가운데 금박 한자 + 아래 작은 한글 이름. 누르면 살짝 눌렸다 튀어 오른다.
-- 켜짐(질주 중·말 탄 중·자동 공격 중): 후광이 밝아지고 금테가 굵어진다.
-- 대기 시간(보법): 몸통 위로 어두운 막이 아래에서부터 빠지며 차오른다.
local TweenService = game:GetService("TweenService")

local TouchButton = {}

local GOLD = Color3.fromRGB(240, 198, 112)
local INK = Color3.fromRGB(16, 10, 8)
local METAL = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 200)),
	ColorSequenceKeypoint.new(0.35, Color3.fromRGB(196, 146, 66)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(255, 226, 150)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(130, 90, 36)),
})
local PRESS = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RELEASE = TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local FADE = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function round(o)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, o)
end

local function lighten(c, k)
	return c:Lerp(Color3.new(1, 1, 1), k)
end

-- opts: parent, position(UDim2, 가운데 기준), size(px), glyph(한자), label(한글), tint(몸통 색)
function TouchButton.new(opts)
	local size = opts.size or 58
	local tint = opts.tint or Color3.fromRGB(90, 30, 24)

	local holder = new("Frame", {
		Name = opts.name or "TouchButton",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = opts.position,
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
	}, opts.parent)
	local scale = new("UIScale", {}, holder)

	-- 후광 (버튼보다 크고 가장자리로 갈수록 투명)
	local glow = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size + 18, size + 18),
		BackgroundColor3 = lighten(tint, 0.35),
		BackgroundTransparency = 0.78,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, holder)
	round(glow)
	new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(0.5, 0.55),
			NumberSequenceKeypoint.new(1, 0.95),
		}),
		Rotation = 90,
	}, glow)

	-- 몸통: 눌리는 부분 (Text 없음, 글자는 위에 얹는다)
	local button = new("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 2,
	}, holder)
	round(button)
	local body = new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, lighten(tint, 0.28)),
			ColorSequenceKeypoint.new(0.55, tint),
			ColorSequenceKeypoint.new(1, tint:Lerp(INK, 0.6)),
		}),
	}, button)
	local rim = new("UIStroke", { Thickness = 2.5, Color = Color3.new(1, 1, 1), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
	new("UIGradient", { Color = METAL, Rotation = 90 }, rim)

	-- 위쪽 윤기 (반달 모양 반사광)
	local shine = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 3),
		Size = UDim2.new(0.74, 0, 0.42, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.82,
		BorderSizePixel = 0,
		ZIndex = 3,
		Active = false,
	}, button)
	round(shine)
	new("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }),
	}, shine)

	-- 안쪽 가는 금 링
	local inner = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -9, 1, -9),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Active = false,
	}, button)
	round(inner)
	new("UIStroke", { Thickness = 1, Color = GOLD, Transparency = 0.55 }, inner)

	-- 대기 시간 막: 원 모양으로 잘리는 CanvasGroup 안에서 아래에서 위로 높이가 줄어든다
	local clip = new("CanvasGroup", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 4,
		Visible = false,
	}, button)
	round(clip)
	local shade = new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = INK,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
	}, clip)

	-- 한자 (금박) + 한글 이름
	local glyph = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, opts.label and -size * 0.08 or 0),
		Size = UDim2.fromScale(1, 0.6),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		Text = opts.glyph or "",
		TextSize = math.floor(size * (opts.label and 0.4 or 0.46)),
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeColor3 = INK,
		TextStrokeTransparency = 0.25,
		ZIndex = 5,
	}, button)
	new("UIGradient", { Color = METAL, Rotation = 90 }, glyph)
	local label
	if opts.label then
		label = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -size * 0.12),
			Size = UDim2.new(1, -8, 0, math.floor(size * 0.2)),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			Text = opts.label,
			TextSize = math.max(10, math.floor(size * 0.19)),
			TextColor3 = Color3.fromRGB(246, 232, 204),
			TextStrokeColor3 = INK,
			TextStrokeTransparency = 0.3,
			ZIndex = 5,
		}, button)
	end

	-- 누르기 반응
	button.MouseButton1Down:Connect(function()
		TweenService:Create(scale, PRESS, { Scale = 0.88 }):Play()
	end)
	local function up()
		TweenService:Create(scale, RELEASE, { Scale = 1 }):Play()
	end
	button.MouseButton1Up:Connect(up)
	button.MouseLeave:Connect(up)

	local api = { holder = holder, button = button, Activated = button.Activated }
	local active = false
	function api.setActive(on)
		on = on == true
		if on == active then
			return
		end
		active = on
		TweenService:Create(glow, FADE, { BackgroundTransparency = on and 0.35 or 0.78, Size = UDim2.fromOffset(size + (on and 26 or 18), size + (on and 26 or 18)) }):Play()
		rim.Thickness = on and 4 or 2.5
	end
	-- frac: 남은 대기 시간 비율 (1 = 방금 씀, 0 = 준비됨)
	function api.setCooldown(frac)
		frac = math.clamp(frac or 0, 0, 1)
		clip.Visible = frac > 0
		shade.Size = UDim2.fromScale(1, frac)
	end
	function api.setText(g, l)
		if g then
			glyph.Text = g
		end
		if l and label then
			label.Text = l
		end
	end
	function api.setTint(c)
		tint = c
		body.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, lighten(c, 0.28)),
			ColorSequenceKeypoint.new(0.55, c),
			ColorSequenceKeypoint.new(1, c:Lerp(INK, 0.6)),
		})
		glow.BackgroundColor3 = lighten(c, 0.35)
	end
	function api.setVisible(v)
		holder.Visible = v
	end
	return api
end

-- 버튼 색 (무협 칠기 톤)
TouchButton.TINT = {
	attack = Color3.fromRGB(150, 30, 26), -- 진홍
	stop = Color3.fromRGB(70, 58, 52), -- 먹회색 (자동 공격 중 → 누르면 멈춤)
	sprint = Color3.fromRGB(26, 96, 82), -- 청록
	dash = Color3.fromRGB(52, 54, 122), -- 남색
	mount = Color3.fromRGB(122, 74, 30), -- 갈색
}

return TouchButton
