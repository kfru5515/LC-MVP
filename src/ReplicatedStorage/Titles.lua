-- ModuleScript | 위치: ReplicatedStorage > Titles
-- 칭호: 사냥 기록(data.record = { kills, elites, bosses })과 레벨로 얻는다.
-- 얻은 칭호 가운데 rank가 가장 높은 것이 머리 위 이름표에 붙는다 (GameServer.refreshNameTag).
--   Titles.best(data)      → 지금 붙는 칭호 (없으면 nil)
--   Titles.next(data)      → 다음에 얻을 칭호와 남은 조건 문구 (캐릭터 창 표시용)

local Titles = {}

-- need: kills(몬스터 처치) / elites(정예 처치) / bosses(보스 토벌 참여) / arts(전수받은 문파 비전 수) / level
Titles.list = {
	{ id = "hyeopgaek", name = "협객", rank = 1, color = Color3.fromRGB(150, 230, 150), need = { kills = 100 } },
	{ id = "elite_hunter", name = "정예 사냥꾼", rank = 2, color = Color3.fromRGB(200, 150, 255), need = { elites = 10 } },
	{ id = "hogeol", name = "호걸", rank = 3, color = Color3.fromRGB(130, 190, 255), need = { kills = 500 } },
	{ id = "sect_pilgrim", name = "구파 순례자", rank = 3.5, color = Color3.fromRGB(150, 220, 210), need = { arts = 5 } },
	{ id = "boss_slayer", name = "토벌자", rank = 4, color = Color3.fromRGB(255, 170, 80), need = { bosses = 1 } },
	{ id = "daehyeop", name = "대협", rank = 5, color = Color3.fromRGB(255, 215, 90), need = { kills = 2000 } },
	{ id = "legend", name = "강호의 전설", rank = 6, color = Color3.fromRGB(255, 110, 80), need = { bosses = 10, level = 30 } },
	{ id = "grandmaster", name = "천하무학통달", rank = 7, color = Color3.fromRGB(255, 240, 160), need = { arts = 15 } },
}

local LABEL = { kills = "처치", elites = "정예 처치", bosses = "보스 토벌", arts = "문파 비전", level = "레벨" }

local function value(data, key)
	if key == "level" then
		return data.level or 1
	elseif key == "arts" then
		local n = 0
		if type(data.arts) == "table" and type(data.arts.learned) == "table" then
			for _ in pairs(data.arts.learned) do
				n += 1
			end
		end
		return n
	end
	local r = data.record or {}
	return r[key] or 0
end

function Titles.earned(data, t)
	for key, n in pairs(t.need) do
		if value(data, key) < n then
			return false
		end
	end
	return true
end

function Titles.best(data)
	local best = nil
	for _, t in ipairs(Titles.list) do
		if Titles.earned(data, t) and (not best or t.rank > best.rank) then
			best = t
		end
	end
	return best
end

-- 아직 못 얻은 칭호 중 rank가 가장 낮은 것과 그 조건 진행 문구
function Titles.next(data)
	for _, t in ipairs(Titles.list) do
		if not Titles.earned(data, t) then
			local parts = {}
			for _, key in ipairs({ "kills", "elites", "bosses", "arts", "level" }) do
				local n = t.need[key]
				if n then
					table.insert(parts, string.format("%s %d/%d", LABEL[key], math.min(value(data, key), n), n))
				end
			end
			return t, table.concat(parts, " · ")
		end
	end
	return nil, nil
end

return Titles
