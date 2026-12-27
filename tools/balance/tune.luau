-- 몬스터 공격(고정 피해)을 목표 '처치당 잃는 HP 비율'에 맞춘다 (리니지 명중·AC 모델, 장비 한 단계 늦은 중앙값 직업)
local JOBS = { "swordsman", "archer", "taoist", "master", "musician" }
local LV = { wild_dog = 2, bandit = 5, boar = 6, wolf = 9, monkey = 10, snake = 12, bandit_chief = 13, poison_toad = 15, scorpion = 16, mounted_bandit = 16,
	bear = 17, poison_spider = 18, jiangshi = 21, centipede = 21, tiger = 23, river_pirate = 23, sand_bandit = 23, blood_wolf = 25,
	night_wolf = 11, wraith = 20, hq_guard = 22,
	demon_cultist = 27, demon_hound = 27, demon_assassin = 27, demon_blade = 28, demon_sorcerer = 28, demon_jailer = 28, demon_guard = 29, demon_elder = 29 }
local function KPCT(L, id)
	local base = L <= 4 and 0.05 or (L <= 9 and 0.1 or (L <= 15 and 0.18 or (L <= 22 and 0.25 or (L <= 26 and 0.3 or 0.4))))
	local f = ({ demon_assassin = 1.25, demon_elder = 1.7, bandit_chief = 1.3, hq_guard = 1.5, mounted_bandit = 1.15, demon_guard = 1.2, demon_jailer = 1.15, wraith = 1.15 })[id] or 1
	return base * f
end
local function medPct(id, L, attack, gmode)
	local t = {}
	for _, j in ipairs(JOBS) do
		local p = LIB.player(j, L, gmode or "lag", "dmg")
		local dps = LIB.dpsVs(p, id)
		local ttk = LIB.MD[id].hp / dps
		table.insert(t, LIB.takenVs(p, id, attack) * ttk / p.maxHp)
	end
	table.sort(t)
	return t[3]
end
TUNED = {}
local rows = {}
for id, L in pairs(LV) do
	local d = LIB.MD[id]
	local a = d.attack
	local target = KPCT(L, id)
	local cur = medPct(id, L, a)
	local bestB, bestErr = a[3], math.huge
	for b = 0, 300 do
		local e = math.abs(medPct(id, L, { a[1], a[2], b }) - target)
		if e < bestErr then bestB, bestErr = b, e end
	end
	local na = { a[1], a[2], bestB }
	TUNED[id] = { attack = na }
	table.insert(rows, { L = L, s = string.format("%-15s L%2d %dd%d+%-3d -> +%-3d | %%HP/kill lag %4.0f%% -> %4.0f%%  keep %4.0f%%  (target %2.0f%%)", id, L, a[1], a[2], a[3], bestB,
		cur * 100, medPct(id, L, na) * 100, medPct(id, L, na, "keep") * 100, target * 100) })
end
table.sort(rows, function(x, y) return x.L < y.L end)
for _, r in ipairs(rows) do print(r.s) end
