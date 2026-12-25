-- 개발용: 맵 전체에서 공중에 뜬 장식·물 위 나무 고치기 (Studio 편집 모드에서 실행)
--   local F = require(game.ServerStorage._FloatFix)  F.run()        -- 고친다
--   F.run(true)                                                      -- 보고만
-- 1) 줄기(대나무·비석 받침·나무 줄기·야자·전나무)마다 위에서 쏜 광선으로 실제 땅(지형·바닥·계단·축대)을 찾고,
--    줄기 밑동이 땅보다 1.2스터드 넘게 떠 있으면 줄기와 거기 붙은 것(잎·비석 몸통·갓·수관)을 함께 내린다
-- 2) 줄기 밑이 물(지형 Water)이면 그 나무를 통째로 지운다 (강·호수 위 나무)
-- 3) 나무 모델(Poplar·Willow·Tree·Grove…)은 모델째로 같은 검사
-- 건물·본거지 대전·던전·성벽은 건드리지 않는다
local F = {}

local SKIP_TOP = { HqInteriors = true, Dungeons = true, Bounds = true, GreatGate = true, WaterFort = true, Bridges = true, Chimneys = true }
-- 줄기 이름 → 붙은 것 이름(앞부분), 붙은 것으로 볼 반지름
local STEMS = {
	Bamboo = { comps = { "BambooLeaf" }, r = 3.5 },
	SteleBase = { comps = { "Stele", "SteleCap" }, r = 3 },
	Trunk = { comps = { "Canopy", "Leaf", "Leaves", "Crown", "Branch", "Willow", "Frond", "Foliage" }, r = 9 },
	PalmTrunk = { comps = { "PalmLeaf", "Dates" }, r = 7 },
	PineTrunk = { comps = { "PineLayer", "PineSnow", "PineTop" }, r = 8 },
	DeadTrunk = { comps = { "DeadBranch" }, r = 5 },
}
-- 땅으로 치지 않는 것 (장식끼리 서로 받치는 걸로 보지 않게)
local NOT_GROUND = {
	"Bamboo", "Leaf", "Stele", "Trunk", "Canopy", "Crown", "Branch", "Palm", "Pine", "Reed", "Frond", "Foliage", "Willow",
	"Roof", "Ridge", "Upturn", "Eave", "Lantern", "Flag", "Banner", "Cord", "Petal", "Fx", "Emitter", "Light",
}

local function baseName(n)
	return (n:gsub("_%d+$", ""))
end
local function isNotGround(n)
	for _, k in ipairs(NOT_GROUND) do
		if n:find(k) then
			return true
		end
	end
	return false
end
local function startsWithAny(n, list)
	for _, k in ipairs(list) do
		if n:sub(1, #k) == k then
			return true
		end
	end
	return false
end

local terr = RaycastParams.new()
terr.FilterType = Enum.RaycastFilterType.Include
terr.FilterDescendantsInstances = { workspace.Terrain }

-- 땅 높이: 위에서 아래로, 장식은 건너뛰며 첫 '땅'을 찾는다
local function groundAt(x, z, fromY, ignore)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local list = { table.unpack(ignore) }
	params.FilterDescendantsInstances = list
	local origin = Vector3.new(x, fromY, z)
	for _ = 1, 25 do
		local r = workspace:Raycast(origin, Vector3.new(0, -(origin.Y + 300), 0), params)
		if not r then
			return nil
		end
		if r.Instance == workspace.Terrain or not isNotGround(r.Instance.Name) and r.Instance.Transparency < 0.9 and r.Instance.CanCollide then
			return r.Position.Y, r.Instance, r.Material
		end
		table.insert(list, r.Instance)
		params.FilterDescendantsInstances = list
	end
	return nil
end

-- 점 p와 선분 a-b 사이 수평 거리
local function distToAxis(p, a, b)
	local ab = b - a
	local t = math.clamp((p - a):Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
	local q = a + ab * t
	return Vector3.new(p.X - q.X, 0, p.Z - q.Z).Magnitude, t
end

function F.run(reportOnly)
	local W = workspace:FindFirstChild("World")
	local moved, removed, checked = 0, 0, 0
	local byParent = {}
	local log = {}
	local claimed = {} -- 잎·비석 몸통은 한 줄기에만 붙인다
	for _, top in ipairs(W:GetChildren()) do
		if not SKIP_TOP[top.Name] then
			-- 줄기들을 부모별로 모은다
			local groups = {}
			for _, p in ipairs(top:GetDescendants()) do
				if p:IsA("BasePart") and p.Parent then
					local n = baseName(p.Name)
					if STEMS[n] then
						groups[p.Parent] = groups[p.Parent] or {}
						table.insert(groups[p.Parent], p)
					end
				end
			end
			for parent, stems in pairs(groups) do
				local siblings = parent:GetChildren()
				for _, stem in ipairs(stems) do
					if stem.Parent then
						checked += 1
						local def = STEMS[baseName(stem.Name)]
						-- 줄기의 긴 축 (원기둥은 X축이 길이)
						local sz = stem.Size
						local up, len = stem.CFrame.UpVector, sz.Y
						if sz.X > sz.Y and sz.X >= sz.Z then
							up, len = stem.CFrame.RightVector, sz.X
						elseif sz.Z > sz.Y and sz.Z > sz.X then
							up, len = stem.CFrame.LookVector, sz.Z
						end
						if up.Y < 0 then
							up = -up
						end
						local bottom = stem.Position - up * (len / 2)
						local top = stem.Position + up * (len / 2)
						-- 마디로 쌓인 줄기: 같은 축(수평 1스터드 안)의 같은 이름 줄기를 한 그루로. 더 낮은 마디가 있으면 그쪽이 맡는다
						local comps = { stem }
						local lower = false
						for _, s in ipairs(stems) do
							if s ~= stem and s.Parent and distToAxis(s.Position, bottom - up * 200, top + up * 200) < 0.6 then
								if s.Position.Y < stem.Position.Y - 0.05 then
									lower = true
									break
								end
								table.insert(comps, s)
								local stTop = s.Position.Y + math.max(s.Size.X, s.Size.Y, s.Size.Z) / 2
								if stTop > top.Y then
									top = Vector3.new(top.X, stTop, top.Z)
								end
							end
						end
						if lower then
							continue
						end
						for _, s in ipairs(siblings) do
							if s ~= stem and not claimed[s] and s:IsA("BasePart") and startsWithAny(s.Name, def.comps) then
								local d, t = distToAxis(s.Position, bottom, top + up * def.r)
								if d < def.r and s.Position.Y > bottom.Y - 0.5 then
									claimed[s] = true
									table.insert(comps, s)
								end
							end
						end
						local gy, hit, mat = groundAt(bottom.X, bottom.Z, top.Y + 40, comps)
						local tr = workspace:Raycast(Vector3.new(bottom.X, top.Y + 200, bottom.Z), Vector3.new(0, -(top.Y + 500), 0), terr)
						local overWater = tr and tr.Material == Enum.Material.Water and (not gy or hit == workspace.Terrain)
						local key = parent:GetFullName():gsub("Workspace.World.", "")
						byParent[key] = byParent[key] or { moved = 0, removed = 0 }
						if overWater and baseName(stem.Name) ~= "SteleBase" then
							byParent[key].removed += 1
							removed += 1
							if not reportOnly then
								for _, c in ipairs(comps) do
									c:Destroy()
								end
							end
						elseif gy and bottom.Y - gy > 1.2 and bottom.Y - gy < 120 then
							local dy = bottom.Y - gy + 0.4 -- 조금 묻히게
							byParent[key].moved += 1
							moved += 1
							if #log < 12 then
								table.insert(log, string.format("%s/%s ↓%.1f", key, stem.Name, dy))
							end
							if not reportOnly then
								for _, c in ipairs(comps) do
									c.CFrame = c.CFrame - Vector3.new(0, dy, 0)
								end
							end
						end
					end
				end
			end
		end
	end
	local out = { string.format("checked %d · moved %d · removed %d%s", checked, moved, removed, reportOnly and " (보고만)" or "") }
	for k, v in pairs(byParent) do
		if v.moved + v.removed > 0 then
			table.insert(out, string.format("  %s: 내림 %d, 물 위 지움 %d", k, v.moved, v.removed))
		end
	end
	table.sort(out)
	return table.concat(out, "\n") .. "\n" .. table.concat(log, "\n")
end

return F
