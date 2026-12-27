local JOBS = { "swordsman", "archer", "taoist", "master", "musician" }
local function med(t) table.sort(t) return t[3] end
local function P(L) -- 중앙값 직업, 레벨 L의 대표 수치 (장비 한 단계 늦게: 보수적으로)
	local dps, hp, red = {}, {}, {}
	for _, j in ipairs(JOBS) do local p = LIB.player(j, L, GEARMODE or "lag", "dmg") table.insert(dps, p.dps) table.insert(hp, p.maxHp) table.insert(red, p.red) end
	return med(dps), med(hp), med(red)
end
local function bandOf(id)
	local lo, hi = 99, 0
	for _, b in ipairs(LIB.monLv[id] or {}) do lo = math.min(lo, b[1]) hi = math.max(hi, b[2]) end
	return lo, hi
end
-- 대표 레벨 (사냥터 레벨대 가운데, 넓은 띠는 아래쪽으로)
local LV = { wild_dog = 2, bandit = 5, boar = 6, wolf = 9, monkey = 10, snake = 12, bandit_chief = 13, poison_toad = 15, scorpion = 16, mounted_bandit = 16,
	bear = 17, poison_spider = 18, jiangshi = 21, centipede = 21, tiger = 23, river_pirate = 23, sand_bandit = 23, blood_wolf = 25,
	night_wolf = 11, wraith = 20, hq_guard = 22,
	demon_cultist = 27, demon_hound = 27, demon_assassin = 27, demon_blade = 28, demon_sorcerer = 28, demon_jailer = 28, demon_guard = 29, demon_elder = 29 }
-- 목표 처치 시간(중앙 직업) 배율: 몬스터 성격
local TTKF = { wild_dog = 0.8, bandit = 0.7, snake = 0.8, demon_hound = 0.85, demon_assassin = 0.85, bandit_chief = 1.4, bear = 1.3, mounted_bandit = 1.2,
	demon_jailer = 1.6, demon_guard = 1.8, demon_elder = 3.2, demon_sorcerer = 1.2, demon_blade = 1.15, hq_guard = 1.8, wraith = 1.2, jiangshi = 1.1, tiger = 1.1 }
-- 처치당 잃는 HP 비율 목표
local function PCT(L, id)
	local base = L <= 4 and 0.07 or (L <= 9 and 0.12 or (L <= 15 and 0.16 or (L <= 22 and 0.2 or 0.22)))
	local f = ({ wild_dog = 0.8, bandit = 0.9, demon_assassin = 1.25, demon_blade = 1.15, demon_elder = 1.8, bandit_chief = 1.2, hq_guard = 1.3, blood_wolf = 1.1 })[id] or 1
	return base * f
end
local function KPCT(L, id)
	local base = L <= 4 and 0.07 or (L <= 9 and 0.12 or (L <= 15 and 0.18 or (L <= 22 and 0.25 or (L <= 26 and 0.3 or 0.4))))
	local f = ({ wild_dog = 0.8, demon_assassin = 1.25, demon_elder = 1.7, bandit_chief = 1.3, hq_guard = 1.5, mounted_bandit = 1.15, demon_guard = 1.2, demon_jailer = 1.15, wraith = 1.15 })[id] or 1
	return base * f
end
local function PK(L)
	local dps, hp, red = {}, {}, {}
	for _, j in ipairs(JOBS) do local p = LIB.player(j, L, "keep", "dmg") table.insert(dps, p.dps) table.insert(hp, p.maxHp) table.insert(red, p.red) end
	return med(dps), med(hp), med(red)
end
local function HTD(L, id)
	local base = L <= 4 and 25 or (L <= 9 and 20 or (L <= 15 and 18 or (L <= 22 and 16 or 15)))
	local f = ({ wild_dog = 1.3, bandit = 1.1, demon_assassin = 0.8, demon_blade = 0.9, demon_elder = 0.7, bandit_chief = 0.85, hq_guard = 0.8, blood_wolf = 0.9, demon_hound = 1.1, demon_guard = 0.85, demon_jailer = 0.85 })[id] or 1
	return base * f
end
local function ttkT(L, id) return (2.4 + 0.2 * L) * (TTKF[id] or 1) end
-- 레벨당 목표 분 (중앙 직업, 혼자 한 마리씩)
local function MT(L)
	local t = { 1.5, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 21, 23, 25, 27, 29, 31, 33, 35, 37, 39, 41 }
	return t[L] * 1.15
end
local REG, DELAY, DOWN = 0.03, 3, 6
local out = {}
for id, L in pairs(LV) do
	local d = LIB.MD[id]
	local dps, hp, red = P(L)
	local cur = d.hp / dps
	local tt = ttkT(L, id)
	local newHp = d.hp
	if cur > tt * 1.2 then newHp = math.max(math.floor(d.hp * 0.6 / 10) * 10, math.floor(dps * tt / 10 + 0.5) * 10) end
	local ttk = newHp / dps
	local hits = math.max(1, ttk / d.attackCooldown)
	local curAvg = d.attack[1] * (d.attack[2] + 1) / 2 + d.attack[3]
	local hmin = L <= 5 and 20 or (L <= 12 and 16 or 12)
	local raw = math.min(KPCT(L, id) * hp / hits, hp / hmin) / (1 - red)
	raw = math.max(raw, curAvg)
	local n = d.attack[1]
	local sides = d.attack[2]
	for _, sd in ipairs({ 4, 6, 8, 10, 12 }) do if sd >= sides and n * (sd + 1) / 2 <= raw * 0.6 then sides = sd end end
	local bonus = math.max(0, math.floor(raw - n * (sides + 1) / 2 + 0.5))
	local avgNew = n * (sides + 1) / 2 + bonus
	local pctKill = hits * avgNew * (1 - red) / hp
	-- 장비를 갖춘 경우
	local _, hpK, redK = PK(L)
	local dpsK = PK(L)
	local pctKeep = (newHp / dpsK) / d.attackCooldown * avgNew * (1 - redK) / hpK
	local rest = math.max(0, pctKill - REG * (DOWN - DELAY)) / REG
	local effort = ttk + DOWN + rest
	local rate = LIB.CR.expToNext(L) / (MT(L) * 60)
	local exp = math.floor(math.clamp(rate * effort, d.exp * 0.8, d.exp * 1.6) / 5 + 0.5) * 5
	FINAL = FINAL or {}
	FINAL[id] = string.format("%s %d %d %d %d %d", id, newHp, n, sides, bonus, exp)
	table.insert(out, { L = L, s = string.format("%-15s L%2d | hp %5d -> %5d (ttk %.1f->%.1f) | atk %dd%d+%d -> %dd%d+%d (raw %.1f) | exp %4d -> %4d (x%.2f) | %%HP/kill lag %.0f keep %.0f",
		id, L, d.hp, newHp, cur, ttk, d.attack[1], d.attack[2], d.attack[3], n, sides, bonus, raw, d.exp, exp, exp / d.exp, pctKill * 100, pctKeep * 100) })
	TUNED = TUNED or {}
	TUNED[id] = { hp = newHp, attack = { n, sides, bonus }, exp = exp }
end
table.sort(out, function(a, b) return a.L < b.L end)
for _, o in ipairs(out) do print(o.s) end
-- 보스: 평타가 대표 레벨 HP의 5% (방어 후)
OVERRIDE = TUNED
