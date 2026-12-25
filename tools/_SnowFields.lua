-- 개발용: 설인·설랑 사냥터를 눈밭으로 (Studio 편집 모드에서 실행)
--   local S = require(game.ServerStorage._SnowFields)  S.build()
-- 곤륜 산기슭(설인·설랑)과 항산 북쪽 기슭(설랑) 사냥터가 흙·풀밭이라 사막처럼 보였다.
--   1) 반지름 안 땅 겉면(흙·풀·모래·진흙·잎)을 눈으로, 가장자리는 듬성듬성 섞어 자연스럽게. 바위는 높은 곳만 빙하로
--   2) 근처 나무의 잎 색을 서리 낀 빛으로 바꾼다
--   3) 눈 덮인 전나무·얼음 바위·눈 둔덕 장식 + 머리 위에서 눈이 내린다 (파티클)
-- 결과: workspace.World.SnowFields.<id>
local S = {}
local Mat = Enum.Material
local T = workspace.Terrain

local FIELDS = {
	{ id = "kunlun_foot", at = Vector3.new(-1000, 0, -300), r = 110 },
	{ id = "hengshan_north", at = Vector3.new(-180, 0, -490), r = 90 },
}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { T }
local function ground(x, z)
	local r = workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -900, 0), rp)
	return r and r.Position.Y, r and r.Material
end

local SOFT = { Mat.Ground, Mat.Grass, Mat.LeafyGrass, Mat.Sand, Mat.Mud, Mat.Sandstone }

local function P(parent, size, cf, color, mat, name, shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Mat.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape == "ball" then
		p.Shape = Enum.PartType.Ball
	elseif shape == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Name = name or "Part"
	p.CastShadow = size.Magnitude > 6
	p.CanCollide = size.Magnitude > 4
	p.Parent = parent
	return p
end

-- 눈 덮인 전나무: 줄기 + 짙은 초록 층 셋 + 층마다 흰 눈 모자
local function pine(m, base, h)
	P(m, Vector3.new(0.9, h * 0.4, 0.9), CFrame.new(base + Vector3.new(0, h * 0.2, 0)), rgb(80, 56, 40), Mat.Wood, "PineTrunk")
	for i = 0, 2 do
		local w = h * (0.55 - i * 0.14)
		local y = h * (0.32 + i * 0.22)
		P(m, Vector3.new(w, h * 0.2, w), CFrame.new(base + Vector3.new(0, y, 0)) * CFrame.Angles(0, i * 0.6, 0), rgb(40, 74, 56), Mat.LeafyGrass, "PineLayer")
		P(m, Vector3.new(w * 0.85, h * 0.06, w * 0.85), CFrame.new(base + Vector3.new(0, y + h * 0.11, 0)) * CFrame.Angles(0, i * 0.6, 0), rgb(244, 248, 252), Mat.Snow, "PineSnow")
	end
	P(m, Vector3.new(h * 0.12, h * 0.16, h * 0.12), CFrame.new(base + Vector3.new(0, h * 0.98, 0)), rgb(244, 248, 252), Mat.Snow, "PineTop")
end

function S.build()
	local world = workspace:FindFirstChild("World")
	local root = world:FindFirstChild("SnowFields") or Instance.new("Folder")
	root.Name = "SnowFields"
	root.Parent = world
	local out = {}
	for fi, f in ipairs(FIELDS) do
		local old = root:FindFirstChild(f.id)
		if old then
			old:Destroy()
		end
		local m = Instance.new("Model")
		m.Name = f.id
		m.Parent = root
		local rng = Random.new(fi * 97)
		local c = f.at
		-- 1) 땅 겉면을 눈으로: 8칸 격자, 가장자리로 갈수록 듬성듬성
		local cells = 0
		for x = -f.r, f.r, 8 do
			for z = -f.r, f.r, 8 do
				local d = math.sqrt(x * x + z * z) / f.r
				if d <= 1 and (d < 0.7 or rng:NextNumber() > (d - 0.7) / 0.3) then
					local px, pz = c.X + x, c.Z + z
					local y = ground(px, pz)
					if y then
						local region = Region3.new(Vector3.new(px - 4, y - 10, pz - 4), Vector3.new(px + 4, y + 6, pz + 4)):ExpandToGrid(4)
						for _, mat in ipairs(SOFT) do
							T:ReplaceMaterial(region, 4, mat, Mat.Snow)
						end
						if y > 30 then
							T:ReplaceMaterial(region, 4, Mat.Rock, Mat.Glacier)
						end
						cells += 1
					end
				end
			end
		end
		-- 2) 근처 나무 잎을 서리 낀 빛으로 (초록 계열 작은 파트만)
		local frosted = 0
		for _, inst in ipairs(world:GetDescendants()) do
			if inst:IsA("BasePart") and not inst:IsDescendantOf(root) then
				local p = inst.Position
				if (Vector3.new(p.X, 0, p.Z) - Vector3.new(c.X, 0, c.Z)).Magnitude < f.r * 1.05 and inst.Size.Magnitude < 40 then
					local col = inst.Color
					if col.G > col.R * 1.08 and col.G > col.B * 1.05 then
						inst.Color = col:Lerp(rgb(236, 242, 248), 0.6)
						if inst.Material == Mat.Grass or inst.Material == Mat.LeafyGrass then
							inst.Material = Mat.Snow
						end
						frosted += 1
					end
				end
			end
		end
		-- 3) 장식: 가장자리를 두르는 전나무 (가운데 사냥 자리는 비운다) + 얼음 바위 + 눈 둔덕
		for i = 1, 14 do
			local a = i / 14 * math.pi * 2 + rng:NextNumber() * 0.3
			local rr = f.r * (0.68 + rng:NextNumber() * 0.28)
			local x, z = c.X + math.cos(a) * rr, c.Z + math.sin(a) * rr
			local y = ground(x, z)
			if y then
				pine(m, Vector3.new(x, y - 0.5, z), 14 + rng:NextNumber() * 10)
			end
		end
		for i = 1, 8 do
			local a = rng:NextNumber() * math.pi * 2
			local rr = f.r * (0.35 + rng:NextNumber() * 0.5)
			local x, z = c.X + math.cos(a) * rr, c.Z + math.sin(a) * rr
			local y = ground(x, z)
			if y then
				local s = 3 + rng:NextNumber() * 4
				local rock = P(m, Vector3.new(s * 1.3, s, s), CFrame.new(x, y + s * 0.3, z) * CFrame.Angles(rng:NextNumber(), rng:NextNumber() * 3, rng:NextNumber() * 0.4), rgb(176, 210, 236), Mat.Ice, "IceRock")
				rock.Transparency = 0.15
				P(m, Vector3.new(s * 2.2, s * 0.6, s * 1.8), CFrame.new(x + s, y + 0.1, z + s * 0.4) * CFrame.Angles(0, rng:NextNumber() * 3, 0), rgb(246, 248, 252), Mat.Snow, "SnowDrift", "ball").CanCollide = false
			end
		end
		-- 4) 내리는 눈: 사냥터 위 넓은 판에서 아래로
		local cy = (ground(c.X, c.Z) or 0) + 50
		local sky = P(m, Vector3.new(f.r * 1.8, 1, f.r * 1.8), CFrame.new(c.X, cy, c.Z), rgb(255, 255, 255), Mat.SmoothPlastic, "SnowSky")
		sky.Transparency = 1
		sky.CanCollide, sky.CanQuery, sky.CanTouch = false, false, false
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(rgb(255, 255, 255))
		e.LightEmission = 0.2
		e.Size = NumberSequence.new(0.35)
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.85, 0.3), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(9, 12)
		e.Rate = 90
		e.Speed = NumberRange.new(4, 6)
		e.SpreadAngle = Vector2.new(12, 12)
		e.Acceleration = Vector3.new(1.2, 0, 0.6)
		e.EmissionDirection = Enum.NormalId.Bottom
		e.RotSpeed = NumberRange.new(-60, 60)
		e.Parent = sky
		table.insert(out, string.format("%s: snow cells %d, frosted %d, parts %d", f.id, cells, frosted, #m:GetDescendants()))
	end
	return table.concat(out, " | ")
end

return S
