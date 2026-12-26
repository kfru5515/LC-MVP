-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > GroundScatter
-- 들판 바닥 꾸미기 (내 화면에서만): 내 주변 땅에 풀포기·들꽃·고사리·자갈을 흩뿌린다.
--   예전 들판은 지형 풀 무늬만 있어 휑했다. 서버·다른 사람에게는 없는 파트라 부담이 없다.
--   땅을 CELL 칸으로 나누고 칸마다 좌표로 정한 Random으로 무엇을 놓을지 정한다 → 다시 와도 같은 자리에 같은 것이 있다.
--   내 둘레 RADIUS 안의 칸만 만들고, 멀어진 칸은 지운다. 한 프레임에 칸 몇 개씩만 만들어 끊김이 없다.
--   지형(풀·흙·모래) 위에만 놓는다: 길·마을 바닥·건물(파트)·물 위에는 놓지 않는다.
--   가벼운 그래픽(모바일·낮은 품질)이면 반경과 밀도를 줄인다.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lowFx = require(ReplicatedStorage:WaitForChild("Device")).lowFx
local player = Players.LocalPlayer

local CELL = 9
local RADIUS = lowFx and 50 or 85
local DENSITY = lowFx and 0.55 or 1
local PER_FRAME = 6 -- 한 프레임에 만드는 칸 수

local folder = Instance.new("Folder")
folder.Name = "GroundScatter"
folder.Parent = workspace

local terrain = workspace.Terrain
local Mat = Enum.Material
local SM = Mat.SmoothPlastic

local GRASSY = { [Mat.Grass] = true, [Mat.LeafyGrass] = true }
local DIRT = { [Mat.Ground] = true, [Mat.Mud] = true }
local SANDY = { [Mat.Sand] = true }

local FLOWERS = {
	Color3.fromRGB(250, 246, 236), Color3.fromRGB(250, 214, 70), Color3.fromRGB(240, 150, 180),
	Color3.fromRGB(176, 130, 220), Color3.fromRGB(230, 70, 60), Color3.fromRGB(140, 180, 240),
}

local rayAll = RaycastParams.new()
rayAll.FilterType = Enum.RaycastFilterType.Exclude
rayAll.IgnoreWater = false

local function newPart(size, cf, color, mat, shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or SM
	return p
end

local function tint(c, m)
	return Color3.new(math.clamp(c.R * m, 0, 1), math.clamp(c.G * m, 0, 1), math.clamp(c.B * m, 0, 1))
end

-- 땅 기울기를 따르는 바닥 CFrame
local function groundCF(pos, normal, yaw)
	local up = normal
	local fwd = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
	local right = fwd:Cross(up)
	if right.Magnitude < 0.01 then
		right = Vector3.xAxis
	end
	right = right.Unit
	fwd = up:Cross(right).Unit
	return CFrame.fromMatrix(pos, right, up, -fwd)
end

local function tuft(parts, base, rng, color, h)
	local n = rng:NextInteger(4, 6)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + rng:NextNumber() * 0.6
		local hh = h * (0.7 + rng:NextNumber() * 0.5)
		local lean = math.rad(12 + rng:NextNumber() * 18)
		local cf = base * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -0.12) * CFrame.Angles(-lean, 0, 0) * CFrame.new(0, hh / 2, 0)
		table.insert(parts, newPart(Vector3.new(0.14, hh, 0.05), cf, tint(color, 0.85 + rng:NextNumber() * 0.35)))
	end
end

local function flowers(parts, base, rng, grass)
	local col = FLOWERS[rng:NextInteger(1, #FLOWERS)]
	local n = rng:NextInteger(2, 4)
	for _ = 1, n do
		local off = CFrame.new((rng:NextNumber() - 0.5) * 1.4, 0, (rng:NextNumber() - 0.5) * 1.4)
		local h = 1.1 + rng:NextNumber() * 0.7 -- 지형 풀(높이 1~2) 위로 꽃이 보이게
		table.insert(parts, newPart(Vector3.new(0.06, h, 0.06), base * off * CFrame.new(0, h / 2, 0), tint(grass, 0.8)))
		table.insert(parts, newPart(Vector3.new(0.42, 0.14, 0.42), base * off * CFrame.new(0, h, 0) * CFrame.Angles(0, rng:NextNumber() * 3, 0), col))
		table.insert(parts, newPart(Vector3.new(0.16, 0.16, 0.16), base * off * CFrame.new(0, h + 0.04, 0), Color3.fromRGB(250, 210, 80)))
	end
	tuft(parts, base, rng, grass, 0.55)
end

local function fern(parts, base, rng, grass)
	local col = tint(grass, 0.7)
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2 + rng:NextNumber() * 0.4
		local cf = base * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(-38), 0, 0) * CFrame.new(0, 0.6, -0.9)
		table.insert(parts, newPart(Vector3.new(0.5, 0.05, 1.9), cf, tint(col, 0.9 + rng:NextNumber() * 0.25)))
	end
end

local function pebbles(parts, base, rng, color, scale)
	scale = scale or 1
	for _ = 1, rng:NextInteger(2, 3) do
		local s = (0.3 + rng:NextNumber() * 0.5) * scale
		local off = CFrame.new((rng:NextNumber() - 0.5) * 1.6 * scale, s * 0.3, (rng:NextNumber() - 0.5) * 1.6 * scale)
		table.insert(parts, newPart(Vector3.new(s * 1.3, s * 0.7, s), base * off * CFrame.Angles(rng:NextNumber(), rng:NextNumber() * 3, rng:NextNumber() * 0.5), tint(color, 0.85 + rng:NextNumber() * 0.3), Mat.Slate))
	end
end

local cells = {} -- [key] = { parts }

local function buildCell(cx, cz)
	local rng = Random.new((cx * 73856093 + cz * 19349663) % 2147483647)
	local parts = {}
	local tries = rng:NextNumber() < DENSITY and rng:NextInteger(1, 3) or 0
	for _ = 1, tries do
		local x = (cx + rng:NextNumber()) * CELL
		local z = (cz + rng:NextNumber()) * CELL
		local pick = rng:NextNumber()
		local yaw = rng:NextNumber() * math.pi * 2
		local hit = workspace:Raycast(Vector3.new(x, 900, z), Vector3.new(0, -1800, 0), rayAll)
		if hit and hit.Instance == terrain and hit.Normal.Y > 0.75 then
			local m = hit.Material
			local base = groundCF(hit.Position - hit.Normal * 0.05, hit.Normal, yaw)
			local grass = terrain:GetMaterialColor(m == Mat.LeafyGrass and Mat.LeafyGrass or Mat.Grass)
			if GRASSY[m] then
				if pick < 0.45 then
					flowers(parts, base, rng, grass)
				elseif pick < 0.7 then
					fern(parts, base, rng, grass)
				elseif pick < 0.85 then
					pebbles(parts, base, rng, Color3.fromRGB(140, 136, 128), 2)
				else
					tuft(parts, base, rng, grass, 1.8 + rng:NextNumber() * 0.8) -- 키 큰 억새
				end
			elseif DIRT[m] then
				if pick < 0.5 then
					pebbles(parts, base, rng, terrain:GetMaterialColor(Mat.Rock))
				elseif pick < 0.8 then
					tuft(parts, base, rng, Color3.fromRGB(150, 140, 80), 0.7) -- 마른 풀
				end
			elseif SANDY[m] and pick < 0.3 then
				pebbles(parts, base, rng, Color3.fromRGB(190, 170, 130))
			end
		end
	end
	for _, p in ipairs(parts) do
		p.Parent = folder
	end
	return parts
end

local lastCenter
local queue = {}
local function refresh(pos)
	local ccx, ccz = math.floor(pos.X / CELL), math.floor(pos.Z / CELL)
	local r = math.ceil(RADIUS / CELL)
	local want = {}
	queue = {}
	for dx = -r, r do
		for dz = -r, r do
			if dx * dx + dz * dz <= r * r then
				local key = (ccx + dx) .. "," .. (ccz + dz)
				want[key] = true
				if not cells[key] then
					table.insert(queue, { ccx + dx, ccz + dz, key, dx * dx + dz * dz })
				end
			end
		end
	end
	table.sort(queue, function(a, b)
		return a[4] < b[4]
	end)
	-- 멀어진 칸은 지운다 (조금 더 여유를 두고)
	local keep = (r + 2) * (r + 2)
	for key, parts in pairs(cells) do
		if not want[key] then
			local sx, sz = key:match("^(%-?%d+),(%-?%d+)$")
			local dx, dz = tonumber(sx) - ccx, tonumber(sz) - ccz
			if dx * dx + dz * dz > keep then
				for _, p in ipairs(parts) do
					p:Destroy()
				end
				cells[key] = nil
			end
		end
	end
end

RunService.Heartbeat:Connect(function()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local cam = workspace.CurrentCamera
	local pos = root and root.Position or (cam and cam.CFrame.Position)
	if not pos then
		return
	end
	if not lastCenter or (pos - lastCenter).Magnitude > CELL then
		lastCenter = pos
		rayAll.FilterDescendantsInstances = { folder, char }
		refresh(pos)
	end
	for _ = 1, PER_FRAME do
		local q = table.remove(queue, 1)
		if not q then
			break
		end
		if not cells[q[3]] then
			cells[q[3]] = buildCell(q[1], q[2])
		end
	end
end)
