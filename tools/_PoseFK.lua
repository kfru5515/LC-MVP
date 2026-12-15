-- 개발 도구: 리그 관절을 계산으로 풀어서(FK) 손·무기 위치를 수치로 확인한다. 게임에서는 쓰지 않는다.
local FK = {}
local function toCF(v)
	if typeof(v) == "CFrame" then return v end
	v = v or {}
	return CFrame.new(v[4] or 0, v[5] or 0, v[6] or 0) * CFrame.Angles(math.rad(v[1] or 0), math.rad(v[2] or 0), math.rad(v[3] or 0))
end
function FK.solve(rig, pose)
	local joints = {}
	for _, d in ipairs(rig:GetDescendants()) do
		if d:IsA("AnimationConstraint") then joints[d.Attachment1.Parent] = d end
	end
	local cf = { HumanoidRootPart = CFrame.new() }
	local function get(part)
		if cf[part.Name] then return cf[part.Name] end
		local j = joints[part]
		local p0 = get(j.Attachment0.Parent)
		local r = p0 * j.Attachment0.CFrame * toCF(pose[j.Name]) * j.Attachment1.CFrame:Inverse()
		cf[part.Name] = r
		return r
	end
	for part in pairs(joints) do get(part) end
	return cf
end
-- 무기 배치: hand CFrame * offset * holdRot 에 Grip을 맞춘다
function FK.weapon(handCF, holdRot, template)
	local grip = template.PrimaryPart.Grip
	local target = handCF * holdRot
	local root = target * grip.CFrame:Inverse()
	return root, target
end
function FK.fmt(v) return string.format("(%.2f, %.2f, %.2f)", v.X, v.Y, v.Z) end
return FK
