-- 개발 도구: 모션 키프레임을 정지 자세로 늘어놓고 무기 위치를 눈으로 확인한다. 게임에서는 쓰지 않는다.
local RS = game:GetService("ReplicatedStorage")
local FK = require(game.ServerStorage._PoseFK)
local M = {}
M.HOLD = {
	fan = CFrame.Angles(math.rad(55), 0, 0) * CFrame.Angles(0, 0, math.rad(90)),
	up = CFrame.Angles(math.rad(90), 0, 0),
	forward = CFrame.new(),
}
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
			target = rig.UpperTorso.CFrame * (chestOverride or M.CHEST)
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
return M
