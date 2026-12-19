-- ModuleScript | 위치: ReplicatedStorage > Costumes
-- 직업별 무협 복식(도포·교령·허리띠·넓은 소매·머리 장식)을 파트로 만들어 캐릭터에 붙인다.
-- 서버(GameServer.applyVisuals)는 실제 캐릭터에, 클라이언트(HUD 직업 카드)는 미리보기 인형에 같은 옷을 입힌다.
-- 몸 파트를 옷 색으로 칠하고 깃·띠·자락·소매 끝만 얇게 덧댄다 (몸 위에 큰 상자를 씌우지 않는다).
-- R15·R6 모두 지원. 덧댄 파트는 Massless / 충돌 없음 / 그림자 없음.

local Costumes = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- robe: 겉옷 / trim: 깃·소매 끝 / inner: 속옷 깃 / sash: 허리띠 / pants: 바지
Costumes.STYLE = {
	swordsman = { robe = rgb(226, 230, 238), trim = rgb(48, 86, 150), inner = rgb(250, 250, 250), sash = rgb(40, 60, 110), pants = rgb(60, 66, 80), hat = "band", hatColor = rgb(48, 86, 150) },
	archer = { robe = rgb(96, 118, 74), trim = rgb(120, 84, 50), inner = rgb(230, 220, 196), sash = rgb(110, 72, 40), pants = rgb(70, 62, 50), hat = "band", hatColor = rgb(150, 50, 40), bracers = rgb(110, 72, 40) },
	taoist = { robe = rgb(214, 186, 104), trim = rgb(30, 30, 34), inner = rgb(244, 240, 228), sash = rgb(30, 30, 34), pants = rgb(40, 40, 44), hat = "taoist", hatColor = rgb(28, 28, 32) },
	musician = { robe = rgb(206, 170, 210), trim = rgb(110, 60, 130), inner = rgb(250, 244, 248), sash = rgb(150, 80, 150), pants = rgb(90, 70, 100), hat = "douli", hatColor = rgb(196, 166, 110) },
	master = { robe = rgb(126, 28, 30), trim = rgb(214, 170, 70), inner = rgb(246, 238, 220), sash = rgb(214, 170, 70), pants = rgb(46, 30, 30), hat = "crown", hatColor = rgb(214, 170, 70) },
}

local function bodyParts(model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local r15 = (hum and hum.RigType == Enum.HumanoidRigType.R15) or model:FindFirstChild("UpperTorso") ~= nil
	local f = function(a, b)
		return model:FindFirstChild(r15 and a or b)
	end
	return r15, {
		head = model:FindFirstChild("Head"),
		torso = f("UpperTorso", "Torso"),
		waist = f("LowerTorso", "Torso"),
		lArm = f("LeftLowerArm", "Left Arm"),
		rArm = f("RightLowerArm", "Right Arm"),
		lUpLeg = f("LeftUpperLeg", "Left Leg"),
		rUpLeg = f("RightUpperLeg", "Right Leg"),
		lLowLeg = f("LeftLowerLeg", "Left Leg"),
		rLowLeg = f("RightLowerLeg", "Right Leg"),
	}
end

-- 외형 파트 하나를 몸 부위에 붙인다
local function attach(folder, body, size, offset, color, material, shape, name)
	if not body then
		return nil
	end
	local p = Instance.new("Part")
	p.Name = name or "Costume"
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.Fabric
	if shape then
		p.Shape = shape
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.Massless = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CFrame = body.CFrame * offset
	local w = Instance.new("WeldConstraint")
	w.Part0 = body
	w.Part1 = p
	w.Parent = p
	p.Parent = folder
	return p
end

-- 원래 아바타의 셔츠·바지·모자류를 감춘다 (옷이 겹쳐 보이지 않게)
local function hideAvatarClothes(model)
	for _, d in model:GetChildren() do
		if d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") then
			d:Destroy()
		elseif d:IsA("Accessory") then
			local ok, t = pcall(function()
				return d.AccessoryType
			end)
			if ok and t ~= Enum.AccessoryType.Hair and t ~= Enum.AccessoryType.Face then
				d:Destroy()
			end
		end
	end
end

function Costumes.apply(model, jobId, folder)
	local S = Costumes.STYLE[jobId]
	if not S or not model then
		return
	end
	folder = folder or model
	local r15, B = bodyParts(model)
	if not (B.torso and B.waist and B.head) then
		return
	end
	hideAvatarClothes(model)
	local ts, ws, hs = B.torso.Size, B.waist.Size, B.head.Size

	-- 몸 자체를 옷 색으로 칠한다. 예전처럼 몸 위에 한 겹 큰 상자를 씌우면 부풀어 보이므로,
	-- 겉옷·바지는 몸 파트 색·재질을 바꾸고 깃·띠·자락·소매 끝만 얇게 덧댄다.
	-- (손·머리는 아바타 피부색 그대로 둔다)
	local bc = model:FindFirstChildOfClass("BodyColors")
	if bc then
		bc:Destroy()
	end
	local function dress(part, color, mat)
		if part and part:IsA("BasePart") then
			part.Color = color
			part.Material = mat or Enum.Material.Fabric
			if part:IsA("MeshPart") then
				pcall(function()
					part.TextureID = ""
				end)
			end
		end
	end
	local boots = S.boots or Color3.fromRGB(34, 28, 26)
	if r15 then
		for _, n in ipairs({ "UpperTorso", "LowerTorso", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm" }) do
			dress(model:FindFirstChild(n), S.robe)
		end
		for _, n in ipairs({ "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg" }) do
			dress(model:FindFirstChild(n), S.pants)
		end
		for _, n in ipairs({ "LeftFoot", "RightFoot" }) do
			dress(model:FindFirstChild(n), boots, Enum.Material.Leather)
		end
	else
		dress(model:FindFirstChild("Torso"), S.robe)
		dress(model:FindFirstChild("Left Arm"), S.robe)
		dress(model:FindFirstChild("Right Arm"), S.robe)
		dress(model:FindFirstChild("Left Leg"), S.pants)
		dress(model:FindFirstChild("Right Leg"), S.pants)
	end

	-- 교령: 왼쪽이 위로 겹친 V자 깃 (가슴에 붙은 얇은 띠)
	local front = -(ts.Z / 2 + 0.02)
	for _, side in ipairs({ -1, 1 }) do
		attach(folder, B.torso, Vector3.new(0.26, ts.Y * 0.9, 0.04), CFrame.new(side * ts.X * 0.13, 0.04, front) * CFrame.Angles(0, 0, math.rad(side * -26)), S.trim, nil, nil, "Collar")
	end
	attach(folder, B.torso, Vector3.new(0.42, ts.Y * 0.3, 0.03), CFrame.new(0, ts.Y * 0.32, front + 0.005), S.inner, nil, nil, "InnerCollar")
	attach(folder, B.torso, Vector3.new(ts.X * 0.42, 0.18, ts.Z * 0.5), CFrame.new(0, ts.Y / 2 - 0.02, ts.Z * 0.18), S.trim, nil, nil, "Collar")

	-- 허리띠 (몸에 딱 붙게) + 늘어진 띠 끝 두 가닥
	local wz = r15 and ws.Z or ts.Z
	local wx = r15 and ws.X or ts.X
	local waistY = r15 and 0.05 or -ts.Y * 0.38
	attach(folder, B.waist, Vector3.new(wx + 0.08, 0.3, wz + 0.08), CFrame.new(0, waistY, 0), S.sash, nil, nil, "Sash")
	for _, side in ipairs({ -0.16, 0.16 }) do
		attach(folder, B.waist, Vector3.new(0.16, 1.0, 0.04), CFrame.new(side - 0.25, waistY - 0.58, -(wz / 2 + 0.06)) * CFrame.Angles(0, 0, math.rad(side * 20)), S.sash, nil, nil, "SashTail")
	end

	-- 도포 자락: 허리 앞뒤로 내려오는 얇은 천 (다리 폭에 맞춘다)
	local skirtTop = r15 and -ws.Y / 2 or -ts.Y / 2
	local depth = wz / 2 + 0.04
	for _, z in ipairs({ -1, 1 }) do
		attach(folder, B.waist, Vector3.new(wx + 0.06, 1.45, 0.05), CFrame.new(0, skirtTop - 0.62, z * depth) * CFrame.Angles(math.rad(z * -6), 0, 0), S.robe, nil, nil, "RobeSkirt")
		attach(folder, B.waist, Vector3.new(wx + 0.08, 0.14, 0.07), CFrame.new(0, skirtTop - 1.3, z * (depth + 0.07)) * CFrame.Angles(math.rad(z * -6), 0, 0), S.trim, nil, nil, "RobeHem")
	end

	-- 각반 (정강이 아래 얇은 감발)
	if r15 then
		for _, leg in ipairs({ B.lLowLeg, B.rLowLeg }) do
			if leg then
				attach(folder, leg, Vector3.new(leg.Size.X + 0.04, 0.42, leg.Size.Z + 0.04), CFrame.new(0, -leg.Size.Y / 2 + 0.28, 0), S.inner, nil, nil, "Legging")
			end
		end
	end

	-- 소매 끝: 손목에서 살짝 벌어지는 소맷부리와 테만 덧댄다
	for _, arm in ipairs({ B.lArm, B.rArm }) do
		if arm then
			local a = arm.Size
			local endY = r15 and -a.Y / 2 + 0.12 or -a.Y / 2 + 0.55
			attach(folder, arm, Vector3.new(a.X + 0.14, 0.34, a.Z + 0.14), CFrame.new(0, endY + 0.12, 0), S.robe, nil, nil, "Sleeve")
			attach(folder, arm, Vector3.new(a.X + 0.18, 0.12, a.Z + 0.18), CFrame.new(0, endY - 0.08, 0), S.trim, nil, nil, "Cuff")
			if S.bracers then
				attach(folder, arm, Vector3.new(a.X + 0.08, 0.45, a.Z + 0.08), CFrame.new(0, endY + 0.5, 0), S.bracers, Enum.Material.Leather, nil, "Bracer")
			end
		end
	end

	-- 머리 장식
	local top = hs.Y / 2
	if S.hat == "band" then
		attach(folder, B.head, Vector3.new(hs.X + 0.1, 0.22, hs.Z + 0.1), CFrame.new(0, top * 0.45, 0), S.hatColor, nil, nil, "HeadBand")
		attach(folder, B.head, Vector3.new(0.15, 0.9, 0.1), CFrame.new(0.25, top * 0.2, hs.Z / 2 + 0.1) * CFrame.Angles(math.rad(25), 0, math.rad(-15)), S.hatColor, nil, nil, "BandTail")
		attach(folder, B.head, Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, top + 0.25, 0.1), rgb(30, 24, 20), Enum.Material.SmoothPlastic, Enum.PartType.Ball, "Topknot")
	elseif S.hat == "taoist" then
		-- 도관: 위가 평평한 검은 관 + 금빛 비녀
		attach(folder, B.head, Vector3.new(0.75, 0.55, 0.85), CFrame.new(0, top + 0.22, 0.05), S.hatColor, Enum.Material.SmoothPlastic, nil, "TaoistCap")
		attach(folder, B.head, Vector3.new(0.85, 0.08, 0.95), CFrame.new(0, top + 0.52, 0.05), S.hatColor, Enum.Material.SmoothPlastic, nil, "TaoistCapTop")
		attach(folder, B.head, Vector3.new(1.3, 0.08, 0.08), CFrame.new(0, top + 0.2, 0.05), rgb(214, 170, 70), Enum.Material.Metal, nil, "HairPin")
	elseif S.hat == "douli" then
		-- 대나무 삿갓: 아래로 넓어지는 원판 네 장 + 갓끈
		for k = 0, 3 do
			local r = 3.4 - k * 0.8
			attach(folder, B.head, Vector3.new(0.14, r, r), CFrame.new(0, top + 0.12 + k * 0.13, 0) * CFrame.Angles(0, 0, math.rad(90)), S.hatColor, Enum.Material.WoodPlanks, Enum.PartType.Cylinder, "Douli")
		end
		attach(folder, B.head, Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, top + 0.66, 0), S.hatColor, Enum.Material.WoodPlanks, Enum.PartType.Ball, "DouliTip")
	elseif S.hat == "crown" then
		-- 문주의 작은 금관 + 상투
		attach(folder, B.head, Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, top + 0.2, 0.05), rgb(30, 24, 20), Enum.Material.SmoothPlastic, Enum.PartType.Ball, "Topknot")
		attach(folder, B.head, Vector3.new(0.55, 0.42, 0.7), CFrame.new(0, top + 0.3, 0.05), S.hatColor, Enum.Material.Metal, nil, "Crown")
		attach(folder, B.head, Vector3.new(1.2, 0.08, 0.08), CFrame.new(0, top + 0.3, 0.05), S.hatColor, Enum.Material.Metal, nil, "HairPin")
		attach(folder, B.head, Vector3.new(0.18, 0.18, 0.18), CFrame.new(0, top + 0.56, -0.28), rgb(200, 40, 40), Enum.Material.Glass, Enum.PartType.Ball, "CrownGem")
	end
end

return Costumes
