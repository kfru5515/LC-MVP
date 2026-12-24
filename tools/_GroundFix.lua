-- 개발용: 지형 위 소품 높이 바로잡기 (Studio 편집 모드에서 실행, 몇 번 실행해도 같다)
--   require(game.ServerStorage._GroundFix).run()  → 고친 개수 보고
-- 지형을 여러 번 다시 다듬으면서 그 위에 놓인 나무·대숲·봉화대·뼈 무더기가 떠 있거나 땅에 묻힌 곳이 생겼다.
--   나무: 가장 낮은 줄기(Trunk)의 밑동을 땅에 맞춘다 (0.8 넘게 떴거나 3 넘게 묻혔으면)
--   대숲(Grove): 대나무 줄기 밑동들의 가운데 값만큼 옮긴다 (2 넘게 어긋났으면)
--   봉화대·뼈·마른 덤불 같은 작은 소품: 바닥을 땅에 맞춘다
-- 지형은 건드리지 않는다. 바닥을 땅보다 조금(0.3) 묻어 틈이 보이지 않게 한다.
local G = {}

local SINK = 0.3

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include

local function ground(x, z, from)
	rp.FilterDescendantsInstances = { workspace.Terrain }
	local r = workspace:Raycast(Vector3.new(x, from or 700, z), Vector3.new(0, -1400, 0), rp)
	return r and r.Position.Y, r and r.Material
end

local function shift(model, dy)
	model:PivotTo(model:GetPivot() + Vector3.new(0, dy, 0))
end

-- 원기둥은 X축이 길이라서 파트 방향마다 실제 밑동을 따로 구한다
local function lowPoint(p)
	local axes = { p.CFrame.RightVector * p.Size.X / 2, p.CFrame.UpVector * p.Size.Y / 2, p.CFrame.LookVector * p.Size.Z / 2 }
	local low = p.Position
	local best = math.huge
	for _, a in ipairs(axes) do
		for _, s in ipairs({ -1, 1 }) do
			local q = p.Position + a * s
			if q.Y < best then
				best, low = q.Y, q
			end
		end
	end
	return low
end

local function fixTree(m, log)
	local trunk
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and p.Name:lower():find("trunk") then
			if not trunk or p.Position.Y < trunk.Position.Y then
				trunk = p
			end
		end
	end
	if not trunk then
		return
	end
	local low = lowPoint(trunk)
	local g = ground(low.X, low.Z, low.Y + 60)
	if not g then
		return
	end
	local gap = low.Y - g
	if gap > 0.8 or gap < -3 then
		shift(m, -gap - SINK)
		log.trees += 1
	end
end

local function fixGrove(m, log)
	local gaps = {}
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and p.Name == "Bamboo" then
			local low = lowPoint(p)
			local g = ground(low.X, low.Z)
			if g then
				table.insert(gaps, low.Y - g)
			end
		end
	end
	if #gaps == 0 then
		return
	end
	table.sort(gaps)
	local med = gaps[math.ceil(#gaps / 2)]
	if math.abs(med) > 2 then
		shift(m, -med - SINK)
		log.groves += 1
	end
end

local function fixProp(m, log, maxBury)
	local ok, cf, size = pcall(function()
		return m:GetBoundingBox()
	end)
	if not ok then
		return
	end
	local bottom = cf.Position.Y - size.Y / 2
	local g = ground(cf.Position.X, cf.Position.Z)
	if not g then
		return
	end
	local gap = bottom - g
	if gap > 1 or gap < -(maxBury or 1.5) then
		shift(m, -gap - SINK)
		log.props += 1
	end
end

function G.run()
	local log = { trees = 0, groves = 0, props = 0 }
	local world = workspace:FindFirstChild("World")
	local land = world and world:FindFirstChild("Landscape")
	-- 나무
	local function trees(folder)
		if folder then
			for _, m in ipairs(folder:GetChildren()) do
				if m:IsA("Model") then
					fixTree(m, log)
				end
			end
		end
	end
	trees(workspace:FindFirstChild("Nature"))
	if land then
		trees(land:FindFirstChild("Roadside") and land.Roadside:FindFirstChild("Trees"))
		local biomes = land:FindFirstChild("Biomes")
		if biomes then
			for _, b in ipairs(biomes:GetChildren()) do
				for _, m in ipairs(b:GetChildren()) do
					if m:IsA("Model") then
						if m.Name == "Grove" then
							fixGrove(m, log)
						elseif m.Name == "Beacon" then
							fixProp(m, log, 1.5)
						else
							fixTree(m, log)
						end
					end
				end
			end
		end
	end
	-- 새외 사막 소품
	local saewoe = world and world:FindFirstChild("Saewoe")
	local decor = saewoe and saewoe:FindFirstChild("DesertDecor")
	if decor then
		for _, m in ipairs(decor:GetChildren()) do
			if m:IsA("Model") then
				fixProp(m, log, 1)
			end
		end
	end
	return string.format("trees %d · groves %d · props %d", log.trees, log.groves, log.props)
end

return G
