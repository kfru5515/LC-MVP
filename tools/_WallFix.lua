-- 개발용: 문파·세가 담장 구멍 메우기 (Studio 편집 모드에서 실행)
--   require(game.ServerStorage._WallFix).run()  → 고친 내용을 글로 돌려준다
-- World.Villages의 담장(Wall)은 정문(GatePillar 사이)만 비어 있어야 한다. 예전 작업에서 담이 토막 나 뒷담·앞담에
-- 폭 14쯤 빈틈이 생긴 곳이 있다 (제갈세가·화산파·개방 총타). 담 줄마다 토막을 모아 빈 구간을 같은 담으로 채운다.
--   · 담 바깥 땅이 담 밑보다 2 넘게 낮아 밑이 뚫려 보이는 곳(아미파 뒷모서리)은 담 아래에 돌 기초(WallFooting)를 받친다.
--   · 개방 총타의 무너진 담(일부러 낮춘 담, 높이 7.8)은 그대로 둔다 — 높이만 보고 빈틈으로 치지 않는다.
-- 여러 번 실행해도 된다: 이미 메운 곳은 빈틈이 없고, 기초는 "WallFooting" 이름으로 지우고 다시 단다.

local F = {}

local rpT = RaycastParams.new()
rpT.FilterType = Enum.RaycastFilterType.Include
rpT.FilterDescendantsInstances = { workspace.Terrain }

local function sideOf(l, X, Z)
	if math.abs(math.abs(l.Z) - Z) < 1.5 then
		return l.Z > 0 and "back" or "front"
	elseif math.abs(math.abs(l.X) - X) < 1.5 then
		return l.X > 0 and "right" or "left"
	end
	return nil
end

function F.village(v)
	local floor = v:FindFirstChild("Floor", true)
	if not floor then
		return nil
	end
	local fr = floor.CFrame
	local walls = {}
	local X, Z = 0, 0
	for _, d in ipairs(v:GetDescendants()) do
		if d:IsA("BasePart") and d.Name == "Wall" then
			table.insert(walls, d)
			local l = fr:PointToObjectSpace(d.Position)
			X = math.max(X, math.abs(l.X))
			Z = math.max(Z, math.abs(l.Z))
		end
	end
	if #walls == 0 then
		return nil
	end
	local gx = 0
	for _, d in ipairs(v:GetDescendants()) do
		if d:IsA("BasePart") and d.Name == "GatePillar" then
			gx = math.max(gx, math.abs(fr:PointToObjectSpace(d.Position).X))
		end
	end
	local notes = {}
	-- 담 줄마다 [시작, 끝] 구간 모으기 (줄을 따라가는 좌표: 앞·뒤 = x, 좌·우 = z)
	local lines = { front = {}, back = {}, left = {}, right = {} }
	local proto = {}
	for _, w in ipairs(walls) do
		local l = fr:ToObjectSpace(w.CFrame)
		local side = sideOf(l.Position, X, Z)
		if side then
			local along = (side == "front" or side == "back") and l.X or l.Z
			-- 담의 긴 쪽 길이 (돌려 놓였을 수도 있어 큰 값)
			local len = math.max(w.Size.X, w.Size.Z)
			table.insert(lines[side], { along - len / 2, along + len / 2, w })
			if not proto[side] or len > math.max(proto[side].Size.X, proto[side].Size.Z) then
				proto[side] = w
			end
		end
	end
	local half = { front = X, back = X, left = Z, right = Z }
	for side, segs in pairs(lines) do
		local p = proto[side]
		if p and #segs > 0 then
			table.sort(segs, function(a, b)
				return a[1] < b[1]
			end)
			-- 줄 전체 범위 (모서리는 옆 담이 덮는다)
			local lo, hi = -half[side] + 0.5, half[side] - 0.5
			local holes = {}
			local cur = lo
			for _, s in ipairs(segs) do
				if s[1] > cur + 1 then
					table.insert(holes, { cur, s[1] })
				end
				cur = math.max(cur, s[2])
			end
			if hi > cur + 1 then
				table.insert(holes, { cur, hi })
			end
			for _, h in ipairs(holes) do
				local a, b = h[1], h[2]
				-- 정문 자리는 비워 둔다
				local skip = side == "front" and a >= -gx - 3 and b <= gx + 3
				-- 정문 기둥과 겹치는 부분은 잘라 낸다
				if side == "front" and not skip then
					if a < gx + 2 and b > gx + 2 and a > -gx then
						a = gx + 2
					end
					if b > -gx - 2 and a < -gx - 2 and b < gx then
						b = -gx - 2
					end
				end
				if not skip and b - a > 1 then
					local mid = (a + b) / 2
					local l0 = fr:ToObjectSpace(p.CFrame)
					local fill = p:Clone()
					for _, c in ipairs(fill:GetChildren()) do
						c:Destroy()
					end
					fill.Name = "Wall"
					local len = b - a + 1.2 -- 양끝을 조금 겹쳐 틈이 안 보이게
					local horizX = p.Size.X >= p.Size.Z
					fill.Size = horizX and Vector3.new(len, p.Size.Y, p.Size.Z) or Vector3.new(p.Size.X, p.Size.Y, len)
					local pos
					if side == "front" or side == "back" then
						pos = Vector3.new(mid, l0.Y, l0.Z)
					else
						pos = Vector3.new(l0.X, l0.Y, mid)
					end
					fill.CFrame = fr * (CFrame.new(pos) * l0.Rotation)
					fill:SetAttribute("WallFill", true)
					fill.Parent = p.Parent
					-- 위 갓(WallCap)은 줄 전체를 덮는 하나짜리라 대개 그대로 이어진다
					table.insert(notes, string.format("%s %s 빈틈 %.0f~%.0f (폭 %.0f) 메움", v.Name, side, a, b, b - a))
				end
			end
		end
	end
	-- 담 밑이 떠 보이는 곳: 바깥 4 지점 땅이 담 밑보다 2 넘게 낮으면 돌 기초
	for _, d in ipairs(v:GetDescendants()) do
		if d.Name == "WallFooting" then
			d:Destroy()
		end
	end
	local nFoot = 0
	local stone = Color3.fromRGB(120, 116, 108)
	for side, segs in pairs(lines) do
		local p = proto[side]
		if p then
			local l0 = fr:ToObjectSpace(p.CFrame)
			local bot = l0.Y - p.Size.Y / 2
			local thick = math.min(p.Size.X, p.Size.Z) + 1.6
			for t = -half[side], half[side], 6 do
				local x, z, nx, nz
				if side == "front" or side == "back" then
					x, z = t, l0.Z
					nx, nz = 0, (side == "back") and 1 or -1
				else
					x, z = l0.X, t
					nx, nz = (side == "right") and 1 or -1, 0
				end
				local skipGate = side == "front" and math.abs(t) < gx + 2
				if not skipGate then
					local lowest = 0
					for _, o in ipairs({ 0, 3, 5 }) do
						local q = fr * CFrame.new(x + nx * o, 0, z + nz * o)
						local hit = workspace:Raycast(q.Position + Vector3.new(0, 80, 0), Vector3.new(0, -220, 0), rpT)
						if hit then
							local ly = fr:PointToObjectSpace(hit.Position).Y
							lowest = math.min(lowest, ly - bot)
						end
					end
					if lowest < -2 then
						local h = -lowest + 3
						local seg = 6.4
						local size = (side == "front" or side == "back") and Vector3.new(seg, h, thick) or Vector3.new(thick, h, seg)
						local f = Instance.new("Part")
						f.Name = "WallFooting"
						f.Anchored = true
						f.Size = size
						f.CFrame = fr * CFrame.new(x, bot - h / 2 + 1, z)
						f.Color = stone
						f.Material = Enum.Material.Cobblestone
						f.TopSurface, f.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
						f.Parent = p.Parent
						nFoot += 1
					end
				end
			end
		end
	end
	if nFoot > 0 then
		table.insert(notes, string.format("%s 담 아래 돌 기초 %d칸", v.Name, nFoot))
	end
	return notes
end

function F.run()
	local all = {}
	for _, v in ipairs(workspace.World.Villages:GetChildren()) do
		local n = F.village(v)
		for _, s in ipairs(n or {}) do
			table.insert(all, s)
		end
	end
	return #all > 0 and table.concat(all, "\n") or "고칠 곳 없음"
end

return F
