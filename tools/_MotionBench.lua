-- 개발 도구: 모션 키프레임을 정지 자세로 늘어놓고 무기 위치를 눈으로 확인한다. 게임에서는 쓰지 않는다.
local RS = game:GetService("ReplicatedStorage")
local FK = require(game.ServerStorage._PoseFK)
local M = {}
M.HOLD = {
	fan = CFrame.Angles(math.rad(55), 0, 0) * CFrame.Angles(0, 0, math.rad(90)),
	up = CFrame.Angles(math.rad(90), 0, 0),
	forward = CFrame.new(),
}
M.ZITHER = CFrame.new(1.165, -0.012, -0.514, -0.1227, 0.0223, 0.9922, -0.9658, 0.2276, -0.1246, -0.2286, -0.9735, -0.0064)
M.CHEST = CFrame.new(0, -0.5, -1.15) * CFrame.lookAt(Vector3.zero, Vector3.new(-1, -0.18, 0), Vector3.new(0, 0.55, -1).Unit)

function M.clear()
	local b = workspace:FindFirstChild("_Bench") if b then b:Destroy() end
	b = Instance.new("Folder") b.Name = "_Bench" b.Parent = workspace
	return b
end

-- pose: 관절이름 -> CFrame 또는 {rx,ry,rz,px,py,pz}
function M.place(folder, job, pose, base, weaponName, hold, holdOverride, chestOverride)
	local rig = RS.JobPreviews[job]:Clone()
	for _, d in rig:GetDescendants() do
		if d:IsA("Script") or d:IsA("LocalScript") then d:Destroy() end
	end
	local cfs = FK.solve(rig, pose)
	for _, p in rig:GetDescendants() do
		if p:IsA("BasePart") and cfs[p.Name] and p.Parent == rig then
			p.Anchored = true
			p.CFrame = base * cfs[p.Name]
		end
	end
	-- 프리뷰에 원래 달린 무기 등은 숨김
	for _, d in rig:GetChildren() do
		if d:IsA("Model") or d:IsA("Folder") then d:Destroy() end
	end
	rig.Parent = folder
	if weaponName then
		local t = RS.WeaponModels[weaponName]:Clone()
		local target
		if hold == "chest" then
			-- 게임과 같이 왼손에 붙인다 (GameServer WEAPON_ZITHER)
			target = chestOverride and rig.UpperTorso.CFrame * chestOverride or rig.LeftHand.CFrame * M.ZITHER
		elseif hold == "bow" then
			-- 활은 왼손에 세워 든다 (GameServer와 같음)
			target = rig.LeftHand.CFrame * M.HOLD.up
		else
			target = rig.RightHand.CFrame * (holdOverride or M.HOLD[hold] or M.HOLD.forward)
		end
		t:PivotTo(target * t.PrimaryPart.Grip.CFrame:Inverse())
		for _, p in t:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true end end
		t.Parent = rig
	end
	return rig
end

-- 모션의 여러 시점을 가로로 늘어놓는다
function M.strip(job, key, weaponName, hold, origin, times, opts)
	opts = opts or {}
	local Motions = require(RS.Motions:Clone())
	local folder = M.clear()
	local m = Motions.list[key]
	times = times or {}
	if #times == 0 then for _, k in m do table.insert(times, k.t) end end
	for i, t in times do
		local pose = Motions.sample(key, t)
		M.place(folder, job, pose, CFrame.new(origin + Vector3.new((i - 1) * 6, 0, 0)), weaponName, hold, opts.hold, opts.chest)
	end
	return #times
end
-- 여러 모션을 줄마다 늘어놓기 (rows = { {key, times?}, ... }), 무기 든 자세(rest)를 함께 쓴다
function M.sheet(job, rows, weaponName, hold, origin, rest)
	local Motions = require(RS.Motions:Clone())
	local folder = M.clear()
	for r, row in rows do
		local key = row[1]
		local times = row[2]
		if not times then
			times = {}
			for _, k in Motions.list[key] do
				table.insert(times, k.t)
			end
		end
		for i, t in times do
			local pose = Motions.sample(key, t, rest)
			M.place(folder, job, pose, CFrame.new(origin + Vector3.new((i - 1) * 6, 0, (r - 1) * -9)), weaponName, hold)
		end
	end
	return folder
end
return M
