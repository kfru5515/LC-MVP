-- ModuleScript | 위치: ServerStorage > _StationDeco  (Studio 편집 도구, 게임 중에는 쓰지 않음)
-- 역참(workspace.World.Stations) 꾸미기: 처마 앞 「驛站」 현판, 처마 양 끝 홍등, 옆에 말뚝과 건초 더미.
-- _WorldBuilder.stations()로 역참을 다시 지은 뒤 한 번 실행한다:
--   require(game.ServerStorage._StationDeco:Clone()).run()
-- 이미 꾸민 역참(Deco 폴더가 있는 것)은 지우고 다시 꾸민다.

local M = {}

local function P(parent, size, cf, color, mat, name, shape)
	local p = Instance.new("Part")
	p.Name = name or "Part"
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanTouch = false
	p.CastShadow = false
	if shape then
		p.Shape = shape
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

function M.run()
	local f = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("Stations")
	if not f then
		return "no stations"
	end
	local n = 0
	for _, m in ipairs(f:GetChildren()) do
		local post = m:FindFirstChild("StationPrompt")
		local base = m:FindFirstChild("Base")
		if post and base then
			local old = m:FindFirstChild("Deco")
			if old then
				old:Destroy()
			end
			local d = Instance.new("Folder")
			d.Name = "Deco"
			d.Parent = m
			-- 역참 바닥 한가운데 기준 프레임 (앞 -Z = 마을 쪽)
			local rot = post.CFrame - post.Position
			local floor = CFrame.new(base.Position.X, base.Position.Y + base.Size.Y / 2, base.Position.Z) * rot
			local function at(x, y, z)
				return floor * CFrame.new(x, y, z)
			end

			-- 처마 앞 현판 「驛站」
			local board = P(d, Vector3.new(4.6, 1.5, 0.3), at(0, 7.1, -4.6), Color3.fromRGB(150, 32, 26), Enum.Material.Wood, "Board")
			P(d, Vector3.new(5, 1.9, 0.2), at(0, 7.1, -4.45), Color3.fromRGB(196, 150, 70), Enum.Material.Wood, "BoardFrame")
			local sg = Instance.new("SurfaceGui")
			sg.Face = Enum.NormalId.Front
			sg.CanvasSize = Vector2.new(240, 80)
			sg.LightInfluence = 0.4
			sg.MaxDistance = 160
			sg.Parent = board
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(1, 1)
			t.BackgroundTransparency = 1
			t.Text = "驛 站"
			t.Font = Enum.Font.GothamBlack
			t.TextScaled = true
			t.TextColor3 = Color3.fromRGB(246, 206, 110)
			t.Parent = sg

			-- 처마 앞 양 끝 홍등
			for _, x in ipairs({ -4.6, 4.6 }) do
				P(d, Vector3.new(0.08, 1, 0.08), at(x, 7.1, -4.6), Color3.fromRGB(40, 30, 24), Enum.Material.SmoothPlastic, "Cord")
				P(d, Vector3.new(1.1, 1.3, 1.1), at(x, 6.1, -4.6), Color3.fromRGB(220, 40, 30), Enum.Material.Neon, "Lantern", Enum.PartType.Ball)
				P(d, Vector3.new(0.9, 0.15, 0.9), at(x, 6.85, -4.6), Color3.fromRGB(196, 150, 70), Enum.Material.Metal, "LanternCap", Enum.PartType.Cylinder).CFrame = at(x, 6.85, -4.6) * CFrame.Angles(0, 0, math.rad(90))
				P(d, Vector3.new(0.9, 0.15, 0.9), at(x, 5.4, -4.6), Color3.fromRGB(196, 150, 70), Enum.Material.Metal, "LanternCap", Enum.PartType.Cylinder).CFrame = at(x, 5.4, -4.6) * CFrame.Angles(0, 0, math.rad(90))
			end

			-- 오른쪽 옆: 말 매는 말뚝과 가로대, 건초 더미
			local wood = Color3.fromRGB(110, 74, 46)
			for _, z in ipairs({ -3, 3 }) do
				P(d, Vector3.new(0.5, 3.2, 0.5), at(7.6, 1.6, z), wood, Enum.Material.Wood, "HitchPost")
			end
			P(d, Vector3.new(0.4, 0.4, 6.6), at(7.6, 2.8, 0), wood, Enum.Material.Wood, "HitchRail")
			local hay = Color3.fromRGB(214, 180, 96)
			P(d, Vector3.new(2.6, 1.4, 1.6), at(-7.4, 0.7, 2), hay, Enum.Material.Grass, "Hay")
			P(d, Vector3.new(2.4, 1.3, 1.5), at(-7.2, 2.05, 2.1) * CFrame.Angles(0, math.rad(12), 0), hay, Enum.Material.Grass, "Hay")
			P(d, Vector3.new(2.6, 1.4, 1.6), at(-7.4, 0.7, 0.2), Color3.fromRGB(200, 166, 86), Enum.Material.Grass, "Hay")
			n += 1
		end
	end
	return "stations decorated " .. n
end

return M
