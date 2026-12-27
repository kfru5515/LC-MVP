local JOBS = { "swordsman", "archer", "taoist", "master", "musician" }
local function bandOf(id)
	local lo, hi = 99, 0
	for _, b in ipairs(LIB.monLv[id] or {}) do lo = math.min(lo, b[1]) hi = math.max(hi, b[2]) end
	return lo, hi
end
local OVR = OVERRIDE or {} -- [id] = { hp=, attack=, exp= }
local function M(id)
	local m = LIB.mon(id)
	local o = OVR[id]
	if o then
		if o.hp then m.hp = o.hp end
		if o.exp then m.exp = o.exp end
		if o.attack then local a = o.attack m.hitAvg = a[1] * (a[2] + 1) / 2 + a[3] m.dps = m.hitAvg / LIB.MD[id].attackCooldown end
	end
	return m
end
local REGEN = REGEN_OOC or 0.02 -- 전투 밖 초당 회복 비율
local REGEN_DELAY = 4
local DOWN = 6
local expTo = EXPTO or LIB.CR.expToNext
-- 의뢰 경험치: 목표 몬스터 사냥터 하한 레벨에 받는다고 본다
local questAt = {}
for _, q in ipairs(LIB.QD.main) do
	local L = 1
	local g = q.goal
	if g.kind == "kill" then L = (bandOf(g.monster)) elseif g.kind == "level" then L = g.level end
	if L > 60 then L = 28 end
	questAt[L] = (questAt[L] or 0) + (q.reward and q.reward.exp or 0)
end
local function best(job, L)
	local p = LIB.player(job, L, GEAR or "keep", "dmg")
	local bestId, bestRate, info = nil, 0, nil
	for id in pairs(LIB.monLv) do
		local lo, hi = bandOf(id)
		if lo <= L and not LIB.MD[id].boss then
			local m = M(id)
			local ttk = m.hp / p.dps
			local taken = m.dps * (1 - p.red) * ttk
			local rest = math.max(0, taken - p.maxHp * REGEN * math.max(0, DOWN - REGEN_DELAY)) / (p.maxHp * REGEN)
			local lvGap = math.max(0, lo - L)
			local t = ttk + DOWN + rest
			local rate = m.exp / t
			if taken < p.maxHp * 0.6 and rate > bestRate then bestId, bestRate, info = id, rate, { ttk = ttk, pct = taken / p.maxHp, rest = rest } end
		end
	end
	return bestId, bestRate, info
end
for _, job in ipairs(JOBS) do
	local total = 0
	local marks = {}
	local line = {}
	for L = 1, 29 do
		local need = expTo(L) - (questAt[L] or 0)
		local id, rate, info = best(job, L)
		local sec = math.max(0, need) / rate
		total += sec
		if L == 10 or L == 15 or L == 20 or L == 25 or L == 28 then table.insert(marks, string.format("Lv%d %.1fh", L, total / 3600)) end
		if VERBOSE and (L % 3 == 0) then table.insert(line, string.format("L%d %s ttk%.1f hp%.0f%% %.0fm", L, id, info.ttk, info.pct * 100, sec / 60)) end
	end
	print(job, table.concat(marks, "  "))
	if VERBOSE then print("   ", table.concat(line, " | ")) end
end
