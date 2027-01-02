-- Script | 위치: ServerScriptService > Npcs
-- 마을 NPC 생성 (WorldConfig.npcs 목록). 대화는 ProximityPrompt(PC: E 키 / 모바일: 화면 버튼)로 시작한다.
-- 외형은 NpcLooks(직업별 옷차림·머리·소품)가 고정 파트로 조립한다. 물리 계산이 없어 부담이 적다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local NpcLooks = require(ReplicatedStorage:WaitForChild("NpcLooks"))
local npcOpenRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("NpcOpen")

-- NPC와 대화했을 때 다른 서버 스크립트(의뢰 등)에 알리는 신호: (player, npcId)
local ServerStorage = game:GetService("ServerStorage")
local talkedEvent = ServerStorage:FindFirstChild("NpcTalked")
if not talkedEvent then
	talkedEvent = Instance.new("BindableEvent")
	talkedEvent.Name = "NpcTalked"
	talkedEvent.Parent = ServerStorage
end

-- 장문인(Hq)과 같은 폴더를 쓴다 (따로 만들면 NPCs 폴더가 둘이 되어 NpcIdle이 한쪽만 움직였다)
local folder = workspace:FindFirstChild("NPCs") or Instance.new("Folder")
folder.Name = "NPCs"
folder.Parent = workspace

local center = WorldConfig.townCenter

local function groundHeight(x, z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder }
	-- 마을 땅은 평평하다: 지붕(연무장 정자 등) 위에 서지 않도록 땅 바로 위에서 쏜다
	local hit = workspace:Raycast(Vector3.new(x, center.Y + 9, z), Vector3.new(0, -40, 0), params)
	return hit and hit.Position.Y or center.Y
end

-- NPC 하나 세우기 (base = 발밑 CFrame, 바라보는 방향 포함)
local function spawnNpc(def, base, style)
	local model = Instance.new("Model")
	model.Name = def.id

	style = style or NpcLooks.STYLES[def.id] or (def.style and NpcLooks.STYLES[def.style]) or { robe = def.color }
	local torso = NpcLooks.build(model, base, style, "stand")
	model.PrimaryPart = torso

	local gui = Instance.new("BillboardGui")
	-- 이름판 크기: 일부는 스터드(멀수록 작아짐) + 일부는 픽셀. 예전엔 픽셀 고정이라 멀리 있는 NPC 이름도 같은 크기로 떠서
	-- 마을 광장에서 안내인·대장장이 이름이 한 줄에 겹쳤다. 15스터드 앞에서는 예전과 거의 같은 크기
	gui.Size = UDim2.new(5.5, 45, 1.1, 9)
	gui.StudsOffset = Vector3.new(0, 1.9, 0)
	gui.MaxDistance = 70
	gui.AlwaysOnTop = false
	gui.Adornee = model:FindFirstChild("Head")
	gui.Parent = gui.Adornee or model -- 머리에 붙여야 스트리밍으로 빠졌을 때 원점에 뜨지 않는다

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = (def.icon or "") .. " " .. def.name
	label.TextColor3 = def.sect and Color3.fromRGB(220, 230, 255) or Color3.fromRGB(255, 235, 150)
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	local fit = Instance.new("UITextSizeConstraint")
	fit.MaxTextSize = def.sect and 13 or 15
	fit.MinTextSize = 7
	fit.Parent = label
	label.Parent = gui
	-- 별호·맡은 일 (작은 글씨로 이름 위에): 문파 제자들이 저마다 누구인지 보이게
	if def.title then
		gui.Size = UDim2.new(6, 50, 1.5, 12)
		gui.StudsOffset = Vector3.new(0, 2.3, 0)
		label.Size = UDim2.new(1, 0, 0.56, 0)
		label.Position = UDim2.new(0, 0, 0.44, 0)
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, 0, 0.38, 0)
		t.TextScaled = true
		local tfit = Instance.new("UITextSizeConstraint")
		tfit.MaxTextSize = 11
		tfit.MinTextSize = 6
		tfit.Parent = t
		t.BackgroundTransparency = 1
		t.Text = "〈" .. def.title .. "〉"
		t.TextColor3 = def.titleColor or Color3.fromRGB(240, 200, 140)
		t.TextStrokeTransparency = 0.4
		t.Font = Enum.Font.GothamMedium
		t.Parent = gui
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "대화"
	prompt.ObjectText = def.name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = torso
	prompt.Triggered:Connect(function(player)
		npcOpenRemote:FireClient(player, def.id)
		talkedEvent:Fire(player, def.id)
	end)

	-- 최적화: NPC는 밟거나 부딪힐 일(Touched)이 없고, 장신구 같은 작은 파트의 그림자는 보이지도 않는다
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanTouch = false
			if math.max(d.Size.X, d.Size.Y, d.Size.Z) < 2 then
				d.CastShadow = false
			end
		end
	end
	model.Parent = folder
	return model
end

-- 낙양성 NPC
for _, def in ipairs(WorldConfig.npcs) do
	if def.hq or def.sect or def.gate then
		continue -- 본거지 장문인은 Hq 스크립트가 대전 안에, 문파 제자는 아래에서 본거지 마당에 세운다
	end
	if def.pos then
		-- 낙양 밖 NPC (절대 좌표): 높은 곳에서 땅을 찾는다
		local hit = workspace:Raycast(def.pos + Vector3.new(0, 200, 0), Vector3.new(0, -400, 0), (function()
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { folder }
			return rp
		end)())
		local py = hit and hit.Position.Y or def.pos.Y
		local fp = def.face or (def.pos + Vector3.new(0, 0, -1))
		local m = spawnNpc(def, CFrame.lookAt(Vector3.new(def.pos.X, py, def.pos.Z), Vector3.new(fp.X, py, fp.Z)))
		-- 마을 밖 NPC는 제자리 둘레를 천천히 거닌다 (NpcIdle이 내 화면에서 움직인다). 객잔 안 주인은 좁게
		local roam = def.roam or ((def.style == "inn_host" or def.style == "inn_hostess") and 2.5 or 4.5)
		if roam > 0 then
			m:SetAttribute("Roam", roam)
		end
		continue
	end
	local x, z = center.X + def.offset.X, center.Z + def.offset.Z
	local y = groundHeight(x, z)
	-- face 지점(가게 앞이면 거리 쪽)을, 없으면 마을 중앙을 바라보게 세운다
	local f = def.face and (center + def.face) or center
	spawnNpc(def, CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(f.X, y, f.Z)))
end

---------------------------------------------------------------------
-- 문파 제자: 본거지 정전 문(HqEntrance) 앞 양옆에 세운다. 본거지 크기가 바뀌어도 문을 기준으로 따라간다.
---------------------------------------------------------------------
-- 장문인 차림새를 바탕으로 젊은 제자 차림을 만든다 (수염·노인 표시를 빼고 소품을 바꾼다)
local BLACK = Color3.fromRGB(26, 22, 20)
local function discipleStyle(def)
	-- 제자마다 따로 정한 차림이 있으면 그것을 쓴다 (NpcLooks: disciple_<문파>_<1|2>)
	if NpcLooks.STYLES[def.id] then
		return NpcLooks.STYLES[def.id]
	end
	local base = NpcLooks.STYLES["master_" .. def.sect] or {}
	local st = table.clone(base)
	st.old = nil
	st.beard = nil
	st.beardColor = nil
	st.female = def.female or nil
	if st.hairStyle ~= "bald" then
		st.hair = BLACK
		st.hairStyle = def.female and "bun" or (st.hairStyle == "messy" and "messy" or "topknot")
	end
	if def.female and st.hat ~= "nun" then
		st.hat = nil
	end
	if def.slot == 1 then
		st.prop = def.sect == "shaolin" and "beads" or nil
		st.back = nil
	else
		st.prop = def.sect == "beggars" and "dogstaff" or (def.sect == "shaolin" and "staff" or nil)
		st.back = (def.sect == "shaolin" or def.sect == "beggars") and nil or "sword"
	end
	return st
end

local function groundBelow(x, topY, z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder }
	local hit = workspace:Raycast(Vector3.new(x, topY, z), Vector3.new(0, -40, 0), params)
	return hit and hit.Position.Y
end

local villages = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("Villages")
local entranceOf = {}
if villages then
	for _, v in ipairs(villages:GetChildren()) do
		local id = v:GetAttribute("RegionId")
		local e = v:FindFirstChild("HqEntrance")
		if id and e then
			entranceOf[id] = e
		end
	end
end
-- tools/_DisciplePosts.lua가 문파마다 다르게 정해 둔 자리 (World.Villages.<마을>.Posts.<제자 id>): 있으면 거기, 없으면 정전 문 앞
local postOf = {}
if villages then
	for _, v in ipairs(villages:GetChildren()) do
		local posts = v:FindFirstChild("Posts")
		if posts then
			for _, mk in ipairs(posts:GetChildren()) do
				if mk:IsA("BasePart") and mk.Name:sub(1, 9) == "disciple_" then
					postOf[mk.Name] = mk
				end
			end
		end
	end
end
for _, def in ipairs(WorldConfig.npcs) do
	local e = def.sect and entranceOf[def.sect]
	local mk = def.sect and postOf[def.id]
	if mk then
		-- 표지는 이미 발밑 땅에 있다: 살짝 위에서만 다시 재어 (옆 장식 받침 위로 올라서지 않게)
		local y = groundBelow(mk.Position.X, mk.Position.Y + 0.6, mk.Position.Z) or mk.Position.Y
		spawnNpc(def, mk.CFrame + Vector3.new(0, y - mk.Position.Y, 0), discipleStyle(def))
	elseif e then
		local cf = e.CFrame
		local foot = cf.Position - Vector3.new(0, e.Size.Y / 2, 0) -- 문 아래 바닥
		local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z).Unit -- 정전 밖(마당) 방향
		local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z).Unit
		local side = def.slot == 1 and 1 or -1
		-- 정전 계단을 다 내려온 마당, 가운데 길 양옆 (문 폭 기준이라 본거지 크기를 따라간다)
		local spot = foot + look * (e.Size.X * 3.6) + right * side * (e.Size.X * 1.25)
		local y = groundBelow(spot.X, foot.Y + 8, spot.Z) or foot.Y
		local p = Vector3.new(spot.X, y, spot.Z)
		local faceAt = foot + look * (e.Size.X * 5.5) -- 마당 가운데 길 쪽(들어오는 손님)을 비스듬히 바라본다
		spawnNpc(def, CFrame.lookAt(p, Vector3.new(faceAt.X, y, faceAt.Z)), discipleStyle(def))
	end
end

---------------------------------------------------------------------
-- 진마관(서역 대관문) 대제자·관병: tools/_GreatGate.lua가 놓아 둔 표지(World.GreatGate.Spots.<id>)에 세운다
---------------------------------------------------------------------
local greatGate = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("GreatGate")
local gateSpots = greatGate and greatGate:FindFirstChild("Spots")
if gateSpots then
	for _, def in ipairs(WorldConfig.npcs) do
		local spot = def.gate and gateSpots:FindFirstChild(def.id)
		if spot then
			-- 표지를 놓은 뒤 땅이 바뀌었을 수 있다 (모래를 더 깔았거나 깎았거나): 발밑 땅을 다시 찾아 세운다
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { gateSpots, folder }
			local hit = workspace:Raycast(spot.Position + Vector3.new(0, 2.5, 0), Vector3.new(0, -12, 0), rp)
			local cf = spot.CFrame
			if hit then
				cf = cf + Vector3.new(0, hit.Position.Y - cf.Position.Y, 0)
			end
			spawnNpc(def, cf)
		end
	end
end
