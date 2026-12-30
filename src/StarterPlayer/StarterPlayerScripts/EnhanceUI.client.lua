-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > EnhanceUI
-- 강화 창: 인벤토리에서 주문서를 누르면 HUD가 script.Open(BindableEvent)을 불러 연다.
--   무기 강화부적면 무기 목록, 방어구 강화부적면 방어구(투구·갑옷·망토·보조·벨트·신발),
--   장신구 강화부적면 장신구(목걸이·반지·팔찌) 목록을 보여 준다.
--   왼쪽: 내 무기 목록 / 가운데: 고른 무기(돌아가는 금테) / 오른쪽 아래: 확률·피해·위험·주문서 수
--   [강화하기] → 기를 모으는 연출(약 1.1초) → 서버 판정(UseScrollRequest) → 결과 연출(EnhanceResult)
--   결과: 성공 = 금빛 섬광·불티·광주 / 실패 = 잿빛 연기·흔들림 / 소실 = 붉은 섬광·무기 파편

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ItemData = require(ReplicatedStorage:WaitForChild("ItemData"))
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local useScrollRemote = remotes:WaitForChild("UseScrollRequest")
local resultRemote = remotes:WaitForChild("EnhanceResult")
local stateRemote = remotes:WaitForChild("StateUpdate")
local WeaponModels = ReplicatedStorage:WaitForChild("WeaponModels", 10)

local openEvent = Instance.new("BindableEvent")
openEvent.Name = "Open"
openEvent.Parent = script

-- HUD와 같은 무림 테마 색
local C = {
	dim = Color3.fromRGB(6, 4, 3),
	panel = Color3.fromRGB(28, 21, 19),
	edge = Color3.fromRGB(206, 162, 84),
	edgeDim = Color3.fromRGB(112, 86, 52),
	gold = Color3.fromRGB(240, 198, 112),
	text = Color3.fromRGB(236, 224, 200),
	textDim = Color3.fromRGB(166, 146, 116),
	slot = Color3.fromRGB(42, 33, 29),
	inner = Color3.fromRGB(14, 10, 9),
	btn = Color3.fromRGB(120, 30, 24),
	btnText = Color3.fromRGB(250, 230, 184),
	green = Color3.fromRGB(110, 210, 120),
	yellow = Color3.fromRGB(240, 200, 90),
	red = Color3.fromRGB(235, 80, 64),
}
local METAL = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(0.35, Color3.fromRGB(150, 150, 150)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(245, 245, 245)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 110, 110)),
})

local function make(className, props, parent)
	local inst = Instance.new(className)
	for k, v in pairs(props) do
		inst[k] = v
	end
	inst.Parent = parent
	return inst
end
local function corner(inst, r)
	make("UICorner", { CornerRadius = r or UDim.new(0, 8) }, inst)
end
local function stroke(inst, color, thickness, metal)
	local s = make("UIStroke", { Color = color, Thickness = thickness or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, inst)
	if metal then
		make("UIGradient", { Color = METAL, Rotation = 90 }, s)
	end
	return s
end
local function label(parent, text, size, pos, props)
	local l = make("TextLabel", {
		BackgroundTransparency = 1,
		Size = size,
		Position = pos,
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = C.text,
		TextStrokeColor3 = Color3.fromRGB(8, 6, 5),
		TextStrokeTransparency = 0.5,
	}, parent)
	for k, v in pairs(props or {}) do
		l[k] = v
	end
	return l
end
local function tween(inst, t, props, style, dir)
	local tw = TweenService:Create(inst, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- 무기 아이콘 (WeaponModels의 모형을 비스듬히 세워 비춘다)
local ICON_POSE = CFrame.lookAt(Vector3.zero, Vector3.new(1, 1, 0), Vector3.zAxis)
local function weaponIcon(parent, def, size, position)
	local template = def and def.model and WeaponModels and WeaponModels:FindFirstChild(def.model)
	local grip = template and template.PrimaryPart and template.PrimaryPart:FindFirstChild("Grip")
	if not grip then
		return label(parent, def and def.icon or "⚔", size, position, { TextScaled = true, Font = Enum.Font.Gotham })
	end
	local vp = make("ViewportFrame", {
		BackgroundTransparency = 1,
		Size = size,
		Position = position,
		Ambient = Color3.fromRGB(200, 200, 200),
		LightColor = Color3.fromRGB(255, 245, 230),
		LightDirection = Vector3.new(-1, -1, -1),
	}, parent)
	local model = template:Clone()
	ItemData.tintModel(model, def)
	model:PivotTo(ICON_POSE * grip.CFrame:Inverse())
	model.Parent = vp
	local cf, ext = model:GetBoundingBox()
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	local radius = math.max(ext.X, ext.Y) * 0.5
	cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0, 0, radius / math.tan(math.rad(15)) * 1.1 + ext.Z * 0.5), cf.Position)
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp
end

---------------------------------------------------------------------
-- 창
---------------------------------------------------------------------
local gui = make("ScreenGui", { Name = "EnhanceUI", ResetOnSpawn = false, DisplayOrder = 8, IgnoreGuiInset = true, Enabled = false }, playerGui)
local dim = make("TextButton", { -- 뒤를 어둡게 + 뒤쪽 클릭 막기
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = C.dim,
	BackgroundTransparency = 0.45,
	Text = "",
	AutoButtonColor = false,
}, gui)
local screenFlash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 50 }, gui)

local W, H = 600, 400
local panel = make("Frame", {
	Size = UDim2.fromOffset(W, H),
	Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = C.panel,
}, gui)
corner(panel, UDim.new(0, 14))
stroke(panel, C.edge, 3, true)
make("UIGradient", {
	Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 160, 150)),
	Rotation = 90,
}, panel)
local scale = make("UIScale", {}, panel)
local function fit()
	local vs = gui.AbsoluteSize
	scale.Scale = math.clamp(math.min((vs.X - 20) / W, (vs.Y - 20) / H), 0.45, 1.15)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

local titleLabel = label(panel, "📜  무기 강화", UDim2.new(1, -120, 0, 40), UDim2.fromOffset(18, 6), { TextSize = 22, TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Left })
local closeBtn = make("TextButton", {
	Size = UDim2.fromOffset(34, 34),
	Position = UDim2.new(1, -44, 0, 9),
	BackgroundColor3 = C.btn,
	Text = "X",
	Font = Enum.Font.GothamBold,
	TextSize = 18,
	TextColor3 = C.btnText,
}, panel)
corner(closeBtn, UDim.new(0.5, 0))
make("Frame", { Size = UDim2.new(1, -32, 0, 2), Position = UDim2.fromOffset(16, 50), BackgroundColor3 = C.edgeDim, BorderSizePixel = 0 }, panel)

-- 왼쪽: 무기 목록
local pickLabel = label(panel, "무기 선택", UDim2.fromOffset(190, 20), UDim2.fromOffset(18, 58), { TextSize = 13, TextColor3 = C.textDim, TextXAlignment = Enum.TextXAlignment.Left })
local list = make("ScrollingFrame", {
	Size = UDim2.fromOffset(196, H - 98),
	Position = UDim2.fromOffset(16, 82),
	BackgroundColor3 = C.inner,
	BorderSizePixel = 0,
	ScrollBarThickness = 4,
	ScrollBarImageColor3 = C.edgeDim,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, panel)
corner(list, UDim.new(0, 8))
make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 8) }, list)

-- 가운데: 무기 받침 (돌아가는 금테 두 겹 + 빛)
local stageX = 232
local stage = make("Frame", { Size = UDim2.fromOffset(352, 160), Position = UDim2.fromOffset(stageX, 60), BackgroundTransparency = 1 }, panel)
local glow = make("Frame", {
	Size = UDim2.fromOffset(150, 150),
	Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = Color3.fromRGB(255, 200, 110),
	BackgroundTransparency = 0.88,
}, stage)
corner(glow, UDim.new(0.5, 0))
local ringA = make("Frame", { Size = UDim2.fromOffset(118, 118), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Rotation = 45 }, stage)
local ringAStroke = stroke(ringA, C.edge, 2, true)
local ringB = make("Frame", { Size = UDim2.fromOffset(136, 136), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1 }, stage)
corner(ringB, UDim.new(0.5, 0))
local ringBStroke = stroke(ringB, C.edgeDim, 1.5)
-- 금테 위 네 개의 구슬
local beads = {}
for i = 0, 3 do
	local b = make("Frame", { Size = UDim2.fromOffset(8, 8), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.gold }, stage)
	corner(b, UDim.new(0.5, 0))
	beads[i] = b
end
local slot = make("Frame", {
	Size = UDim2.fromOffset(96, 96),
	Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = C.slot,
}, stage)
corner(slot, UDim.new(0, 10))
local slotStroke = stroke(slot, C.gold, 2, true)
local slotFlash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 5 }, slot)
corner(slotFlash, UDim.new(0, 10))
local iconHolder = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, slot)
local levelBadge = label(slot, "", UDim2.fromOffset(60, 22), UDim2.new(1, -4, 0, 2), {
	AnchorPoint = Vector2.new(1, 0),
	TextSize = 16,
	TextColor3 = C.gold,
	TextXAlignment = Enum.TextXAlignment.Right,
	ZIndex = 4,
	TextStrokeTransparency = 0.1,
})
local fxLayer = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 20 }, stage)

-- 결과 문구 (가운데 위로 크게)
local resultLabel = label(stage, "", UDim2.fromOffset(340, 44), UDim2.new(0.5, 0, 0.5, 0), {
	AnchorPoint = Vector2.new(0.5, 0.5),
	TextSize = 34,
	Font = Enum.Font.GothamBlack,
	ZIndex = 30,
	TextStrokeTransparency = 0,
	TextTransparency = 1,
	TextStrokeColor3 = Color3.fromRGB(30, 16, 8),
})
local resultScale = make("UIScale", {}, resultLabel)

-- 아래: 정보
local info = make("Frame", { Size = UDim2.fromOffset(352, 120), Position = UDim2.fromOffset(stageX, 222), BackgroundColor3 = C.inner }, panel)
corner(info, UDim.new(0, 8))
stroke(info, C.edgeDim, 1)
local nameLabel = label(info, "", UDim2.new(1, -20, 0, 24), UDim2.fromOffset(10, 6), { TextSize = 17, TextColor3 = C.gold })
local stepLabel = label(info, "", UDim2.new(1, -20, 0, 20), UDim2.fromOffset(10, 30), { TextSize = 14 })
local chanceLabel = label(info, "", UDim2.new(0.5, -10, 0, 20), UDim2.fromOffset(10, 54), { TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left })
local scrollLabel = label(info, "", UDim2.new(0.5, -10, 0, 20), UDim2.new(0.5, 0, 0, 54), { TextSize = 13, TextColor3 = C.textDim, TextXAlignment = Enum.TextXAlignment.Right })
local riskLabel = label(info, "", UDim2.new(1, -20, 0, 36), UDim2.fromOffset(10, 78), { TextSize = 13, TextWrapped = true })
-- 일반 / 축복받은 강화부적 바꾸기 (둘 다 있을 때 누르면 바뀐다)
local blessBtn = make("TextButton", {
	Size = UDim2.fromOffset(150, 22),
	Position = UDim2.new(1, -158, 0, 6),
	BackgroundColor3 = C.inner,
	Text = "",
	Font = Enum.Font.GothamBold,
	TextSize = 12,
	TextColor3 = C.textDim,
	AutoButtonColor = true,
	ZIndex = 3,
}, info)
corner(blessBtn, UDim.new(0, 6))
stroke(blessBtn, C.edgeDim, 1)

local goBtn = make("TextButton", {
	Size = UDim2.fromOffset(220, 42),
	Position = UDim2.fromOffset(stageX + 176, H - 50),
	AnchorPoint = Vector2.new(0.5, 0),
	BackgroundColor3 = C.btn,
	Text = "강화하기",
	Font = Enum.Font.GothamBlack,
	TextSize = 20,
	TextColor3 = C.btnText,
	AutoButtonColor = true,
}, panel)
corner(goBtn, UDim.new(0, 10))
stroke(goBtn, C.edge, 2, true)
make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 140, 140)), Rotation = 90 }, goBtn)

---------------------------------------------------------------------
-- 상태
---------------------------------------------------------------------
local state = nil -- 서버가 보낸 마지막 상태 (inventory, equipment)
local selectedUid = nil
local busy = false
local spinSpeed = 30 -- 금테 회전 속도 (도/초)
local waiting = nil -- 서버 결과를 기다리는 동안의 BindableEvent
local mode = "weapon" -- "weapon"(무기) / "armor"(방어구) / "accessory"(장신구): 연 강화부적 종류
local blessed = false -- 축복받은 강화부적으로 강화하는지
local function noun()
	return ItemData.enhanceNouns[mode] or "무기"
end

-- 지금 강화할 수 있는 아이템 목록 (이름은 예전 그대로 weapons)
local function weapons()
	local list = {}
	for _, it in ipairs(state and state.inventory or {}) do
		local def = ItemData.items[it.id]
		if ItemData.enhanceTarget(def) == mode then
			table.insert(list, it)
		end
	end
	return list
end
local function scrollItem(b)
	if b == nil then
		b = blessed
	end
	for _, it in ipairs(state and state.inventory or {}) do
		local def = ItemData.items[it.id]
		if def and def.type == "scroll" and (def.target or "weapon") == mode and (def.blessed == true) == b and (it.count or 0) > 0 then
			return it
		end
	end
end
local function equippedSet()
	local set = {}
	for _, uid in pairs(state and state.equipment or {}) do
		set[uid] = true
	end
	return set
end
local function findWeapon(uid)
	for _, it in ipairs(weapons()) do
		if it.uid == uid then
			return it
		end
	end
end

local refresh

local function rebuildList()
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("TextButton") then
			c:Destroy()
		end
	end
	local eq = equippedSet()
	local ws = weapons()
	-- 장착한 무기를 맨 위로, 그다음 강화 수치 높은 순
	table.sort(ws, function(a, b)
		local ea, eb = eq[a.uid] and 1 or 0, eq[b.uid] and 1 or 0
		if ea ~= eb then
			return ea > eb
		end
		return (a.enhance or 0) > (b.enhance or 0)
	end)
	for i, it in ipairs(ws) do
		local def = ItemData.items[it.id]
		local sel = it.uid == selectedUid
		local row = make("TextButton", {
			LayoutOrder = i,
			Size = UDim2.new(1, 0, 0, 46),
			BackgroundColor3 = sel and Color3.fromRGB(70, 50, 30) or C.slot,
			Text = "",
			AutoButtonColor = true,
		}, list)
		corner(row, UDim.new(0, 6))
		stroke(row, sel and C.gold or C.edgeDim, sel and 2 or 1)
		weaponIcon(row, def, UDim2.fromOffset(40, 40), UDim2.fromOffset(3, 3))
		label(row, ((it.enhance or 0) > 0 and ("+" .. it.enhance .. " ") or "") .. def.name, UDim2.new(1, -52, 0, 22), UDim2.fromOffset(48, 4), {
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextColor3 = (it.enhance or 0) >= ItemData.enhance.safeLevel and C.yellow or C.text,
		})
		label(row, eq[it.uid] and "장착 중" or "", UDim2.new(1, -52, 0, 16), UDim2.fromOffset(48, 25), {
			TextSize = 11,
			TextColor3 = C.green,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		row.MouseButton1Click:Connect(function()
			if busy then
				return
			end
			selectedUid = it.uid
			Sfx.play2D("click")
			refresh()
		end)
	end
	if #ws == 0 then
		label(list, "강화할 " .. noun() .. "가 없습니다.", UDim2.new(1, 0, 0, 40), UDim2.new(), { TextSize = 13, TextColor3 = C.textDim })
	end
end

local shownIconFor = nil
function refresh()
	if not state then
		return
	end
	local w = selectedUid and findWeapon(selectedUid)
	if not w then
		local ws = weapons()
		local eq = equippedSet()
		for _, it in ipairs(ws) do
			if eq[it.uid] then
				w = it
			end
		end
		w = w or ws[1]
		selectedUid = w and w.uid
	end
	rebuildList()

	local cfg = ItemData.enhance
	local sc = scrollItem()
	local normal, bless = scrollItem(false), scrollItem(true)
	scrollLabel.Text = string.format("📜 x%d  ✨ x%d", normal and normal.count or 0, bless and bless.count or 0)
	blessBtn.Text = blessed and "✨ 축복받은 강화부적" or "📜 일반 강화부적"
	blessBtn.TextColor3 = blessed and C.gold or C.textDim
	if not w then
		if shownIconFor ~= false then
			iconHolder:ClearAllChildren()
			shownIconFor = false
		end
		levelBadge.Text = ""
		nameLabel.Text = noun() .. "를 고르세요"
		stepLabel.Text, chanceLabel.Text, riskLabel.Text = "", "", ""
		goBtn.Active, goBtn.AutoButtonColor, goBtn.Text = false, false, "강화하기"
		goBtn.BackgroundColor3 = Color3.fromRGB(60, 50, 46)
		return
	end
	local def = ItemData.items[w.id]
	local lv = w.enhance or 0
	if shownIconFor ~= w.uid then
		iconHolder:ClearAllChildren()
		weaponIcon(iconHolder, def, UDim2.new(1, -10, 1, -10), UDim2.fromOffset(5, 5))
		shownIconFor = w.uid
	end
	levelBadge.Text = lv > 0 and ("+" .. lv) or ""
	nameLabel.Text = (lv > 0 and ("+" .. lv .. " ") or "") .. def.name
	local can = true
	if lv >= cfg.maxLevel then
		stepLabel.Text = "최대 강화에 이르렀습니다"
		chanceLabel.Text = ""
		riskLabel.Text = ""
		can = false
	else
		if mode == "armor" then
			local d0, h0 = ItemData.armorEnhanceBonus(def, lv)
			local d1, h1 = ItemData.armorEnhanceBonus(def, lv + 1)
			stepLabel.Text = string.format("+%d → +%d   AC -%d → -%d · HP +%d → +%d", lv, lv + 1, d0, d1, h0, h1)
		elseif mode == "accessory" then
			local h0, a0 = ItemData.accessoryEnhanceBonus(def, lv)
			local h1, a1 = ItemData.accessoryEnhanceBonus(def, lv + 1)
			local parts = {}
			if h1 > 0 then
				table.insert(parts, string.format("HP +%d → +%d", h0, h1))
			end
			if a1 > 0 or a0 > 0 then
				table.insert(parts, string.format("공격 +%d → +%d", a0, a1))
			end
			stepLabel.Text = string.format("+%d → +%d   %s", lv, lv + 1, table.concat(parts, " · "))
		else
			local per = cfg.damagePerLevel
			local text = string.format("+%d  →  +%d      추가 피해 +%d → +%d · 명중 +%d → +%d", lv, lv + 1, lv * per, (lv + 1) * per, math.floor(lv / 2), math.floor((lv + 1) / 2))
			-- 이번 강화로 무기 빛이 바뀌면 알려 준다
			local t0 = ItemData.weaponGlowTier(lv)
			local t1, g1 = ItemData.weaponGlowTier(lv + 1)
			if t1 > t0 and g1 then
				text ..= string.format("   ✦ %s 발현", g1.name)
			end
			stepLabel.Text = text
		end
		-- 성공 확률과 오를 수 있는 수치 (축복받은 강화부적은 +1~+3 또는 +1·+2)
		local outs = ItemData.enhanceOutcomes(lv, blessed)
		local p, lo, hi = 0, nil, nil
		for _, o in ipairs(outs) do
			p += o.p
			lo = math.min(lo or o.to, o.to)
			hi = math.max(hi or o.to, o.to)
		end
		chanceLabel.Text = string.format("성공 확률 %d%%%s · 수수료 %d 금전", math.floor(p * 100 + 0.5), (hi and hi > lo) and string.format(" (+%d~+%d)", lo, hi) or "", ItemData.enhanceFee(def, lv))
		chanceLabel.TextColor3 = p >= 0.99 and C.green or (p >= 0.6 and C.yellow or C.red)
		if lv >= cfg.safeLevel then
			riskLabel.Text = "⚠ 실패하면 " .. noun() .. "가 사라집니다!"
			riskLabel.TextColor3 = C.red
		else
			riskLabel.Text = string.format("+%d까지는 반드시 성공합니다. 그 위로는 실패하면 %s가 사라집니다.", cfg.safeLevel, noun())
			riskLabel.TextColor3 = C.textDim
		end
	end
	if not sc then
		can = false
		riskLabel.Text = blessed and "축복받은 강화부적이 없습니다. 보따리·사냥(드물게)에서 얻을 수 있어요."
			or "강화부적이 없습니다. 사냥·의뢰·보따리에서 얻을 수 있어요."
		riskLabel.TextColor3 = C.textDim
	end
	goBtn.Active, goBtn.AutoButtonColor = can and not busy, can and not busy
	goBtn.BackgroundColor3 = (can and not busy) and C.btn or Color3.fromRGB(60, 50, 46)
	goBtn.Text = busy and "기를 모으는 중…" or "강화하기"
end

---------------------------------------------------------------------
-- 연출 도우미
---------------------------------------------------------------------
local function spark(color, size, from, to, t, rot)
	local s = make("Frame", {
		Size = UDim2.fromOffset(size, size),
		Position = from,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Rotation = rot or 45,
		ZIndex = 21,
	}, fxLayer)
	tween(s, t, { Position = to, BackgroundTransparency = 1, Size = UDim2.fromOffset(size * 0.3, size * 0.3), Rotation = (rot or 45) + 180 })
	task.delay(t + 0.05, function()
		s:Destroy()
	end)
end
local CENTER = UDim2.fromScale(0.5, 0.5)
local function burst(n, colors, dist, t)
	for i = 1, n do
		local a = math.random() * math.pi * 2
		local d = dist * (0.5 + math.random() * 0.6)
		spark(colors[math.random(#colors)], math.random(5, 10), CENTER, UDim2.new(0.5, math.cos(a) * d, 0.5, math.sin(a) * d), t * (0.7 + math.random() * 0.5), math.random(0, 90))
	end
end
local function shake(inst, amount, t)
	local base = inst.Position
	local start = os.clock()
	while os.clock() - start < t do
		local k = 1 - (os.clock() - start) / t
		inst.Position = base + UDim2.fromOffset((math.random() - 0.5) * 2 * amount * k, (math.random() - 0.5) * 2 * amount * k)
		task.wait()
	end
	inst.Position = base
end
local function showResult(text, color, big)
	resultLabel.Text = text
	resultLabel.TextColor3 = color
	resultLabel.TextTransparency = 0
	resultLabel.TextStrokeTransparency = 0
	resultScale.Scale = 0.3
	tween(resultScale, 0.35, { Scale = big and 1.15 or 1 }, Enum.EasingStyle.Back)
	task.delay(1.6, function()
		tween(resultLabel, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
	end)
end
local function flashScreen(color, from)
	screenFlash.BackgroundColor3 = color
	screenFlash.BackgroundTransparency = from
	tween(screenFlash, 0.6, { BackgroundTransparency = 1 })
end

-- 내 캐릭터에 보이는 3D 빛 (나에게만, 카메라 아래에 둔다)
local function worldFx(kind)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local cam = workspace.CurrentCamera
	local base = root.Position - Vector3.new(0, 3, 0)
	local function part(props)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		for k, v in pairs(props) do
			p[k] = v
		end
		p.Parent = cam
		return p
	end
	if kind == "success" then
		-- 금빛 광주 + 퍼지는 고리
		local beam = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 4, 4), CFrame = CFrame.new(base + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 214, 120), Transparency = 0.25 })
		tween(beam, 0.35, { Size = Vector3.new(26, 5, 5), CFrame = CFrame.new(base + Vector3.new(0, 13, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
		task.delay(0.35, function()
			tween(beam, 0.7, { Transparency = 1, Size = Vector3.new(30, 1, 1), CFrame = CFrame.new(base + Vector3.new(0, 15, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
		end)
		local ring = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 2, 2), CFrame = CFrame.new(base + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 230, 160), Transparency = 0.2 })
		tween(ring, 0.8, { Size = Vector3.new(0.2, 22, 22), Transparency = 1 })
		task.delay(1.3, function()
			beam:Destroy()
			ring:Destroy()
		end)
	elseif kind == "destroy" then
		-- 붉은 파편이 튀며 떨어진다
		for i = 1, 14 do
			local a = math.random() * math.pi * 2
			local s = part({ Size = Vector3.new(0.5, 0.5, 1.2), CFrame = CFrame.new(root.Position) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), Color = (i % 2 == 0) and Color3.fromRGB(255, 70, 50) or Color3.fromRGB(80, 20, 20), Material = (i % 2 == 0) and Enum.Material.Neon or Enum.Material.Metal })
			local to = root.Position + Vector3.new(math.cos(a) * 6, -2.5, math.sin(a) * 6)
			tween(s, 0.7, { CFrame = CFrame.new(to) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.8, function()
				s:Destroy()
			end)
		end
	else
		-- 잿빛 연기 한 무더기
		for i = 1, 6 do
			local b = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), CFrame = CFrame.new(root.Position + Vector3.new((math.random() - 0.5) * 2, 0, (math.random() - 0.5) * 2)), Color = Color3.fromRGB(150, 146, 140), Material = Enum.Material.SmoothPlastic, Transparency = 0.4 })
			tween(b, 1.1, { Size = Vector3.new(5, 5, 5), CFrame = b.CFrame + Vector3.new(0, 4 + i * 0.4, 0), Transparency = 1 })
			task.delay(1.2, function()
				b:Destroy()
			end)
		end
	end
end

---------------------------------------------------------------------
-- 강화하기
---------------------------------------------------------------------
local function doEnhance()
	if busy or not goBtn.Active then
		return
	end
	local w = selectedUid and findWeapon(selectedUid)
	local sc = scrollItem()
	if not (w and sc) then
		return
	end
	busy = true
	refresh()
	Sfx.play2D("cast")
	-- 1) 기를 모은다: 금빛 기운이 바깥에서 무기로 모여들고 금테가 빨라진다
	spinSpeed = 220
	tween(glow, 1.1, { BackgroundTransparency = 0.6, Size = UDim2.fromOffset(170, 170) })
	tween(ringAStroke, 1.1, { Thickness = 4 })
	task.spawn(function()
		for _ = 1, 16 do
			local a = math.random() * math.pi * 2
			spark(C.gold, math.random(5, 9), UDim2.new(0.5, math.cos(a) * 150, 0.5, math.sin(a) * 90), CENTER, 0.5, math.random(0, 90))
			task.wait(0.06)
		end
	end)
	task.spawn(shake, slot, 2.5, 1.1)
	task.wait(1.1)
	-- 2) 서버 판정
	waiting = Instance.new("BindableEvent")
	local got
	local conn = waiting.Event:Connect(function(r)
		got = r
	end)
	useScrollRemote:FireServer(sc.uid, w.uid)
	local t0 = os.clock()
	while not got and os.clock() - t0 < 4 do
		task.wait()
	end
	conn:Disconnect()
	waiting = nil
	spinSpeed = 30
	tween(glow, 0.4, { BackgroundTransparency = 0.88, Size = UDim2.fromOffset(150, 150) })
	tween(ringAStroke, 0.4, { Thickness = 2 })
	-- 3) 결과 연출
	if not got then
		showResult("응답이 없습니다", C.textDim)
	elseif got.result == "success" then
		Sfx.play2D("levelup")
		slotFlash.BackgroundTransparency = 0
		tween(slotFlash, 0.6, { BackgroundTransparency = 1 })
		flashScreen(Color3.fromRGB(255, 220, 140), 0.55)
		burst(28, { C.gold, Color3.fromRGB(255, 255, 220), Color3.fromRGB(255, 170, 70) }, 170, 0.9)
		slotStroke.Color = Color3.fromRGB(255, 240, 180)
		tween(slotStroke, 1.2, { Color = C.gold })
		showResult("강화 성공!  +" .. got.to, C.gold, true)
		worldFx("success")
	elseif got.result == "destroy" then
		Sfx.play2D("death")
		flashScreen(Color3.fromRGB(200, 30, 20), 0.45)
		task.spawn(shake, panel, 8, 0.5)
		-- 무기 그림이 깨져 흩어진다
		for _, d in ipairs(iconHolder:GetChildren()) do
			if d:IsA("ViewportFrame") then
				tween(d, 0.4, { ImageTransparency = 1 })
			elseif d:IsA("TextLabel") then
				tween(d, 0.4, { TextTransparency = 1 })
			end
		end
		burst(22, { C.red, Color3.fromRGB(90, 20, 18), Color3.fromRGB(60, 50, 46) }, 140, 0.8)
		showResult(noun() .. "가 부서졌습니다…", C.red, true)
		worldFx("destroy")
		shownIconFor = nil
	else
		Sfx.play2D("error")
		task.spawn(shake, slot, 7, 0.45)
		burst(14, { Color3.fromRGB(150, 146, 140), Color3.fromRGB(100, 96, 92) }, 90, 1.0)
		showResult("강화 실패", Color3.fromRGB(200, 196, 190))
		worldFx("fail")
	end
	task.wait(0.4)
	busy = false
	refresh()
end
goBtn.MouseButton1Click:Connect(doEnhance)

resultRemote.OnClientEvent:Connect(function(r)
	if waiting then
		waiting:Fire(r)
	end
end)

---------------------------------------------------------------------
-- 열기 / 닫기
---------------------------------------------------------------------
local function close()
	if busy then
		return
	end
	gui.Enabled = false
	Sfx.play2D("click")
end
closeBtn.MouseButton1Click:Connect(close)
dim.MouseButton1Click:Connect(close)
UserInputService.InputBegan:Connect(function(input, processed)
	if gui.Enabled and input.KeyCode == Enum.KeyCode.Escape then
		close()
	end
end)

blessBtn.Activated:Connect(function()
	if busy then
		return
	end
	blessed = not blessed
	Sfx.play2D("click")
	refresh()
end)

openEvent.Event:Connect(function(scrollUid, lastState)
	state = lastState or state
	-- 누른 강화부적 종류에 맞춰 무기 / 방어구 / 장신구 강화 창이 되고, 축복받은 것이면 축복으로 시작한다
	local newMode = "weapon"
	for _, it in ipairs(state and state.inventory or {}) do
		if it.uid == scrollUid then
			local def = ItemData.items[it.id]
			newMode = def and def.target or "weapon"
			blessed = def and def.blessed == true or false
		end
	end
	if newMode ~= mode then
		mode = newMode
		selectedUid = nil
	end
	titleLabel.Text = "📜  " .. noun() .. " 강화"
	pickLabel.Text = noun() .. " 선택"
	shownIconFor = nil
	gui.Enabled = true
	fit()
	resultLabel.TextTransparency = 1
	resultLabel.TextStrokeTransparency = 1
	panel.Size = UDim2.fromOffset(W, H)
	scale.Scale = scale.Scale * 0.85
	tween(scale, 0.25, { Scale = math.clamp(math.min((gui.AbsoluteSize.X - 20) / W, (gui.AbsoluteSize.Y - 20) / H), 0.45, 1.15) }, Enum.EasingStyle.Back)
	refresh()
end)

stateRemote.OnClientEvent:Connect(function(s)
	state = s
	if gui.Enabled and not busy then
		refresh()
	end
end)

-- 금테 회전 + 구슬 공전
local beadAngle = 0
RunService.RenderStepped:Connect(function(dt)
	if not gui.Enabled then
		return
	end
	ringA.Rotation = (ringA.Rotation + spinSpeed * dt) % 360
	beadAngle = (beadAngle - spinSpeed * 0.7 * dt) % 360
	for i = 0, 3 do
		local a = math.rad(beadAngle + i * 90)
		beads[i].Position = UDim2.new(0.5, math.cos(a) * 68, 0.5, math.sin(a) * 68)
	end
	ringBStroke.Transparency = 0.3 + math.sin(os.clock() * 3) * 0.2
end)
