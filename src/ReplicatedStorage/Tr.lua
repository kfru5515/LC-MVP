-- 해외 유저용 번역 도우미 (클라이언트 전용)
--
-- Roblox 자동 번역은 화면에 뜬 글자를 모아(자동 텍스트 수집) 번역 표에 넣고, 그 표로 번역한다.
-- 그런데 "금전 +120", "산적 처치 3/10"처럼 숫자가 섞여 계속 바뀌는 글자는 숫자마다 다른 글자로 모여서
-- 번역 표가 지저분해지고 번역 한도도 낭비되며, 정작 다음 숫자는 번역이 없다.
--
-- 그래서 숫자·서식 태그가 섞인 글자는 이렇게 처리한다:
--   1) 숫자와 <font ...> 같은 태그를 {1}, {2}... 로 바꾼 "틀"을 만든다   ("금전 +{1}")
--   2) 틀을 화면에 안 보이는 수집용 글자로 한 번 띄워 자동 번역 표에 들어가게 한다 (모든 플레이어에서)
--   3) 한국어가 아닌 플레이어는 번역된 틀을 받아 숫자·태그를 제자리에 다시 넣는다 ("Gold +{1}" → "Gold +120")
--   4) 원래 글자는 자동 번역 대상에서 뺀다 (AutoLocalize = false)
-- 숫자가 없는 한글은 Roblox 자동 번역(AutoLocalize)이 그대로 처리한다.
-- 번역이 아직 없으면(표에 들어가 번역되기까지 며칠 걸릴 수 있다) 한국어 원문을 그대로 보여 준다.
local Players = game:GetService("Players")
local LocalizationService = game:GetService("LocalizationService")

local Tr = {}

local HANGUL = "[\234-\237][\128-\191][\128-\191]" -- UTF-8 한글 음절 (가~힣)
local MAX_CAPTURE = 600 -- 수집용 글자 최대 개수 (틀 종류 수)

local translator = nil
local active = false -- 한국어가 아닌 플레이어만 번역한다
task.spawn(function()
	local ok, t = pcall(function()
		return LocalizationService:GetTranslatorForPlayerAsync(Players.LocalPlayer)
	end)
	if ok and t then
		translator = t
		active = not string.lower(t.LocaleId):match("^ko")
		if active and Tr._onReady then
			Tr._onReady()
		end
	end
end)

function Tr.isActive()
	return active
end

function Tr.hasHangul(text)
	return type(text) == "string" and text:find(HANGUL) ~= nil
end

-- 글자 → 틀 + 끼워 넣을 값들
-- 태그(<...>)와 숫자(부호·소수점·쉼표·%·x 배수 포함)를 차례로 {n}으로 바꾼다
function Tr.template(text)
	local args, parts = {}, {}
	local function plain(seg)
		return (seg:gsub("[%+%-]?%d[%d,%.]*%%?", function(num)
			table.insert(args, num)
			return "{" .. #args .. "}"
		end))
	end
	local pos = 1
	while true do
		local a, b = text:find("<[^<>]*>", pos)
		if not a then
			table.insert(parts, plain(text:sub(pos)))
			break
		end
		table.insert(parts, plain(text:sub(pos, a - 1)))
		table.insert(args, text:sub(a, b))
		table.insert(parts, "{" .. #args .. "}")
		pos = b + 1
	end
	return table.concat(parts), args
end

-- 수집용 글자: 화면 구석에 투명하게 띄워 둔다 (자동 텍스트 수집이 틀을 번역 표에 넣도록)
local captureGui, captured, capturedCount = nil, {}, 0
local function capture(tpl)
	if captured[tpl] or capturedCount >= MAX_CAPTURE or not Tr.hasHangul(tpl) then
		return
	end
	captured[tpl] = true
	capturedCount += 1
	if not captureGui then
		local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not pg then
			return
		end
		captureGui = Instance.new("ScreenGui")
		captureGui.Name = "TrCapture"
		captureGui.ResetOnSpawn = false
		captureGui.DisplayOrder = -100
		captureGui.Parent = pg
	end
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromOffset(1, 1)
	l.Position = UDim2.fromOffset(0, 0)
	l.BackgroundTransparency = 1
	l.TextTransparency = 1
	l.Text = tpl
	l.AutoLocalize = true
	l.Parent = captureGui
end
Tr.capture = capture

local cache = {} -- [틀] = 번역된 틀 (없으면 false)
local function translateTemplate(tpl)
	local c = cache[tpl]
	if c ~= nil then
		return c or nil
	end
	local result = nil
	if translator then
		local ok, s = pcall(translator.Translate, translator, game, tpl)
		if ok and type(s) == "string" and s ~= tpl then
			-- 번역에 {n}이 하나라도 빠지면 쓰지 않는다 (태그가 빠지면 서식이 깨진다)
			local whole = true
			for i = 1, select(2, tpl:gsub("{%d+}", "")) do
				if not s:find("{" .. i .. "}", 1, true) then
					whole = false
					break
				end
			end
			if whole then
				result = s
			end
		end
	end
	-- 번역이 아직 없을 때는 잠깐만 기억한다 (나중에 번역 표가 채워지면 다시 찾는다)
	cache[tpl] = result or false
	if not result then
		task.delay(60, function()
			if cache[tpl] == false then
				cache[tpl] = nil
			end
		end)
	end
	return result
end

local function fill(tpl, args)
	return (tpl:gsub("{(%d+)}", function(i)
		return args[tonumber(i)] or ""
	end))
end

-- 숫자·태그가 섞인 한글 → (한국어가 아니면) 번역. 그 외에는 그대로.
-- 틀 수집은 한국어 플레이어에게서도 한다 (그래야 번역 표에 모인다)
function Tr.t(text)
	if not Tr.hasHangul(text) then
		return text
	end
	local tpl, args = Tr.template(text)
	if #args == 0 then
		-- 숫자 없는 글자: 수집용으로 띄우지 않는다 (보통 AutoLocalize가 처리). 직접 번역만 한다
		if active then
			return translateTemplate(text) or text
		end
		return text
	end
	capture(tpl)
	if not active then
		return text
	end
	local tr = translateTemplate(tpl)
	return tr and fill(tr, args) or text
end

---------------------------------------------------------------------
-- 화면 글자 자동 처리: 숫자·태그가 섞인 한글 글자를 찾아 위 방식으로 바꾼다
-- (각 스크립트를 고치지 않아도 되도록, 우리 게임 화면의 글자 바뀜을 지켜본다)
---------------------------------------------------------------------
local OUT = "TrOut" -- 우리가 바꿔 넣은 글자 (다시 처리하지 않게)
local OFF = "TrOff" -- 우리가 자동 번역을 꺼 둔 글자 (원래 꺼져 있던 이름표 등은 다시 켜지 않는다)
local SKIP = "TrSkip" -- 이 속성이 있으면 손대지 않는다 (채팅 기록처럼 줄마다 따로 처리하는 곳)

local function process(lbl)
	if lbl:GetAttribute(SKIP) then
		return
	end
	local text = lbl.Text
	if text == "" or lbl:GetAttribute(OUT) == text then
		return
	end
	if not Tr.hasHangul(text) then
		-- 숫자·기호만 있는 글자 (HP 138/138, 레벨 퍼센트 등)는 번역 수집 대상에서 뺀다
		if text:find("%d") and lbl.AutoLocalize then
			lbl.AutoLocalize = false
			lbl:SetAttribute(OFF, true)
		end
		return
	end
	local _, args = Tr.template(text)
	if #args == 0 then
		-- 고정 글자: Roblox 자동 번역에 맡긴다 (우리가 꺼 둔 경우에만 다시 켠다)
		if lbl:GetAttribute(OFF) then
			lbl.AutoLocalize = true
			lbl:SetAttribute(OFF, nil)
		end
		return
	end
	if not lbl.AutoLocalize and not lbl:GetAttribute(OFF) then
		return -- 원래부터 번역하지 않는 글자 (이름 등)
	end
	lbl.AutoLocalize = false
	lbl:SetAttribute(OFF, true)
	local out = Tr.t(text)
	if out ~= text then
		lbl:SetAttribute(OUT, out)
		lbl.Text = out
	end
end

local watched = setmetatable({}, { __mode = "k" })
local function watch(obj)
	if watched[obj] or not (obj:IsA("TextLabel") or obj:IsA("TextButton")) then
		return
	end
	watched[obj] = true
	process(obj)
	obj:GetPropertyChangedSignal("Text"):Connect(function()
		process(obj)
	end)
end

local IGNORE = { TouchGui = true, Freecam = true, TrCapture = true, BubbleChat = true, Chat = true }
function Tr.watchPlayerGui()
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local function addGui(g)
		if not g:IsA("LayerCollector") or IGNORE[g.Name] then
			return
		end
		for _, d in ipairs(g:GetDescendants()) do
			watch(d)
		end
		g.DescendantAdded:Connect(watch)
	end
	for _, g in ipairs(pg:GetChildren()) do
		addGui(g)
	end
	pg.ChildAdded:Connect(addGui)
	-- 번역기가 늦게 준비되면 지금 보이는 글자를 다시 처리한다
	Tr._onReady = function()
		for obj in pairs(watched) do
			if obj.Parent then
				process(obj)
			end
		end
	end
end

return Tr
