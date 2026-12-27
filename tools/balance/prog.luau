-- 레벨마다 가장 효율 좋은 사냥감을 골라 레벨업 시간을 더한다 (리니지 명중·AC 모델)
local JOBS = { "swordsman", "archer", "taoist", "master", "musician" }
local function bandOf(id) local lo, hi = 99, 0 for _, b in ipairs(LIB.monLv[id] or {}) do lo = math.min(lo, b[1]) hi = math.max(hi, b[2]) end return lo, hi end
local OVR = OVERRIDE or {}
local REGEN = REGEN_OOC or 0.03
local REGEN_DELAY = 5
local DOWN = 6
local expTo = EXPTO or LIB.CR.expToNext
local questAt = {}
for _, q in ipairs(LIB.QD.main) do
	local L = 1
	local g = q.goal
	if g.kind == "kill" then L = (bandOf(g.monster)) elseif g.kind == "level" then L = g.level end
	if L > 60 then L = 28 end
	questAt[L] = (questAt[L] or 0) + (q.reward and q.reward.exp or 0)
end
function KILLSTAT(job, L, id, gmode)
	local p = LIB.player(job, L, gmode or GEAR or "keep", "dmg")
	local d = LIB.MD[id]
	local o = OVR[id] or {}
	local hp = o.hp or d.hp
	local dps, hit = LIB.dpsVs(p, id)
	local ttk = hp / dps
	local tps = LIB.takenVs(p, id, o.attack)
	local taken = tps * ttk
	local rest = math.max(0, taken - p.maxHp * REGEN * math.max(0, DOWN - REGEN_DELAY)) / (p.maxHp * REGEN)
	return { ttk = ttk, pct = taken / p.maxHp, rest = rest, t = ttk + DOWN + rest, exp = o.exp or d.exp, hit = hit, p = p }
end
local function best(job, L)
	local bid, brate, binfo
	for id in pairs(LIB.monLv) do
		local lo = bandOf(id)
		if lo <= L and not LIB.MD[id].boss then
			local k = KILLSTAT(job, L, id)
			local rate = k.exp / k.t
			if k.pct < 0.6 and rate > (brate or 0) then bid, brate, binfo = id, rate, k end
		end
	end
	return bid, brate, binfo
end
if not NOPROG then
	for _, job in ipairs(JOBS) do
		local total, marks, line = 0, {}, {}
		for L = 1, (MAXL or 29) do
			local need = expTo(L) - (questAt[L] or 0)
			local id, rate, info = best(job, L)
			local sec = math.max(0, need) / rate
			total += sec
			if L == 10 or L == 15 or L == 20 or L == 25 or L == 28 or L == 30 or L == 32 then table.insert(marks, string.format("Lv%d %.1fh", L, total / 3600)) end
			if VERBOSE and (L % 3 == 0) then table.insert(line, string.format("L%d %s ttk%.1f hit%.0f%% hp%.0f%%", L, id, info.ttk, info.hit * 100, info.pct * 100)) end
		end
		print(job, table.concat(marks, "  "))
		if VERBOSE then print("   ", table.concat(line, " | ")) end
	end
end
