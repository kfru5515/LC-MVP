-- ModuleScript | 위치: ServerStorage > _MapBake  (개발 도구, 게임 중에는 쓰지 않는다)
-- 강호 지도 바탕(ReplicatedStorage.MapRaster)을 실제 지형에서 다시 굽는다.
--   require(game.ServerStorage._MapBake).run()  → MapRaster.data 를 새로 만들어 넣는다 (Studio 편집 모드에서)
-- 16스터드 칸마다 위에서 레이를 쏴 지면 재질·높이를 읽고, 높이대(<40 / <110 / 그 위)와 북서쪽 빛 음영(±25)으로
-- (지형이 없는 칸은 X = 아직 없는 땅) 칸 종류를 정한 뒤, 3x3 다수결로 3번 다듬고, 같은 줄의 같은 칸을 이어 붙이고 위아래로 같은 띠를 합쳐 직사각형으로 만든다.
local M = {}

local DIGITS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_-"
local function e1(n)
	return DIGITS:sub(n + 1, n + 1)
end
local function e2(n)
	return e1(n // 64) .. e1(n % 64)
end

local function cls(m)
	if m == "None" then
		return "X"
	elseif m == "Water" then
		return "W"
	elseif m == "Snow" or m == "Glacier" then
		return "S"
	elseif m == "Sand" or m == "Sandstone" then
		return "D"
	elseif m == "Rock" or m == "Slate" or m == "Basalt" then
		return "R"
	elseif m == "Pavement" or m == "Cobblestone" or m == "Brick" then
		return "C"
	end
	return "G"
end

function M.run()
	local MR = require(game.ReplicatedStorage.MapRaster)
	local CELL, minX, minZ, NX, NZ = MR.cell, MR.minX, MR.minZ, MR.nx, MR.nz
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain }
	local H, Mt = {}, {}
	for j = 0, NZ - 1 do
		H[j], Mt[j] = {}, {}
		for i = 0, NX - 1 do
			local hit = workspace:Raycast(Vector3.new(minX + (i + 0.5) * CELL, 1500, minZ + (j + 0.5) * CELL), Vector3.new(0, -2000, 0), rp)
			H[j][i] = hit and hit.Position.Y or -10
			Mt[j][i] = hit and hit.Material.Name or "None" -- 지형이 없는 곳 = 아직 없는 땅 (X)
		end
		if j % 10 == 0 then
			task.wait()
		end
	end
	local K = {}
	for j = 0, NZ - 1 do
		K[j] = {}
		for i = 0, NX - 1 do
			local h, c = H[j][i], cls(Mt[j][i])
			local band = h < 40 and 1 or (h < 110 and 2 or 3)
			local dh = h - H[math.max(0, j - 2)][math.max(0, i - 2)]
			local shade = dh > 25 and 3 or (dh < -25 and 1 or 2)
			if c == "W" or c == "C" or c == "X" then
				shade, band = 2, 1
			end
			if c == "S" then
				band = h < 330 and 1 or 2 -- 눈 덮인 고원: 더 높은 곳은 조금 어둡게
			end
			K[j][i] = c .. band .. shade
		end
	end
	for _ = 1, 3 do
		local N = {}
		for j = 0, NZ - 1 do
			N[j] = {}
			for i = 0, NX - 1 do
				local cnt, best, bc = {}, K[j][i], 0
				for dj = -1, 1 do
					for di = -1, 1 do
						local row = K[j + dj]
						local k = row and row[i + di]
						if k then
							cnt[k] = (cnt[k] or 0) + 1
							if cnt[k] > bc then
								best, bc = k, cnt[k]
							end
						end
					end
				end
				N[j][i] = cnt[K[j][i]] >= bc and K[j][i] or best
			end
		end
		K = N
	end
	local keys, idx = {}, {}
	for j = 0, NZ - 1 do
		for i = 0, NX - 1 do
			if not idx[K[j][i]] then
				idx[K[j][i]] = true
				table.insert(keys, K[j][i])
			end
		end
	end
	table.sort(keys)
	for n, k in ipairs(keys) do
		idx[k] = n
	end
	local out, open = {}, {}
	for j = 0, NZ - 1 do
		local cur, i = {}, 0
		while i < NX do
			local k, i1 = K[j][i], i
			while i1 + 1 < NX and K[j][i1 + 1] == k do
				i1 += 1
			end
			local key = i .. "," .. i1 .. "," .. k
			if open[key] and open[key][4] < 63 then
				open[key][4] += 1
				cur[key] = open[key]
			else
				if open[key] then
					table.insert(out, open[key])
				end
				cur[key] = { i, j, i1 - i + 1, 1, idx[k] }
			end
			i = i1 + 1
		end
		for key, r in pairs(open) do
			if cur[key] ~= r then
				table.insert(out, r)
			end
		end
		open = cur
	end
	for _, r in pairs(open) do
		table.insert(out, r)
	end
	table.sort(out, function(a, c)
		return a[2] < c[2] or (a[2] == c[2] and a[1] < c[1])
	end)
	local parts = {}
	for _, r in ipairs(out) do
		table.insert(parts, e2(r[1]) .. e2(r[2]) .. e2(r[3]) .. e1(r[4]) .. e1(r[5]))
	end
	local data = table.concat(parts)
	local lines = {}
	for p = 1, #data, 128 do
		table.insert(lines, data:sub(p, p + 127))
	end
	local quoted = {}
	for _, k in ipairs(keys) do
		table.insert(quoted, '"' .. k .. '"')
	end
	local src = game.ReplicatedStorage.MapRaster.Source
	src = src:gsub("keys = {[^}]*}", "keys = { " .. table.concat(quoted, ", ") .. " }", 1)
	local a = src:find("data = %[%[\n")
	local b = src:find("\n%]%],", a)
	src = src:sub(1, a + 9) .. table.concat(lines, "\n") .. src:sub(b)
	game.ReplicatedStorage.MapRaster.Source = src
	return #out .. " rects"
end

return M
