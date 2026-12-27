local MD = load("MonsterData") local ID = load("ItemData") local J = load("JobData") local WM = load("WorldMap") local CR = load("CombatRules") local QD = load("QuestData")
local I = ID.items
-- 지역 레벨대 → 몬스터의 의도 레벨
local monLv = {}
for _, r in ipairs(WM.regions) do
	local a, b = tostring(r.level or ""):match("Lv%.(%d+)~(%d+)")
	if a and r.hunt then
		for _, h in ipairs(r.hunt) do
			for _, mid in ipairs(h.monsters or {}) do
				monLv[mid] = monLv[mid] or {}
				table.insert(monLv[mid], { tonumber(a), tonumber(b), r.id })
			end
		end
	end
end
monLv.wild_dog = { { 1, 4, "luoyang" } }
-- 장비 세트 (레벨대별, 상점 방어구)
local SETS = {
	{ lv = 1, ids = { "leather_helm", "leather_armor", "old_cloak", "leather_belt", "leather_boots", "copper_necklace", "copper_ring", "copper_ring", "leather_bracelet", "leather_bracelet" } },
	{ lv = 10, ids = { "iron_helm", "iron_armor", "padded_cloak", "silk_belt", "war_boots", "silver_necklace", "silver_ring", "silver_ring", "silver_bracelet", "silver_bracelet" } },
	{ lv = 18, ids = { "bright_helm", "bright_armor", "crane_cloak", "gold_belt", "cloud_boots", "jade_necklace", "gold_ring", "gold_ring", "jade_bracelet", "jade_bracelet" } },
	{ lv = 26, ids = { "xuan_helm", "xuan_armor", "silkworm_cloak", "silkworm_belt", "feiyun_boots", "bloodjade_necklace", "dragon_ring", "dragon_ring", "bloodjade_bracelet", "bloodjade_bracelet" } },
}
local OFF = {
	swordsman = { "wooden_shield", "iron_shield", "turtle_shield", "xuan_shield" },
	master = { "wooden_shield", "iron_shield", "turtle_shield", "xuan_shield" },
	archer = { "leather_quiver", "iron_quiver", "phoenix_quiver", "dragon_quiver" },
	taoist = { "gourd", "bagua_mirror", "taiji_seal", "heaven_seal" },
	musician = { "bamboo_flute", "jade_xiao", "gold_bells", "jade_bells" },
}
-- GEAR: "keep" = 레벨대 세트를 바로 갖춤, "lag" = 한 단계 늦게
local function gear(job, L, mode)
	local si = 1
	for i, s in ipairs(SETS) do if L >= s.lv then si = i end end
	if mode == "lag" then si = math.max(1, si - 1) end
	local def, hp, dmg = 0, 0, 0
	local ids = table.clone(SETS[si].ids)
	table.insert(ids, OFF[job][si])
	local enhA = math.min(6, math.floor(L / 6)) -- 방어구 강화 대략
	for _, id in ipairs(ids) do
		local d = I[id]
		def += d.def or 0
		hp += d.bonus and d.bonus.hp or 0
		dmg += d.bonus and d.bonus.dmg or 0
		local a, b, c = ID.enhanceBonus(d, (d.def and enhA > 0) and math.floor(enhA / 2) or 0)
		def += a hp += b dmg += c
	end
	-- 무기 단계
	local wt = L >= 20 and 4 or (L >= 13 and 3 or (L >= 6 and 2 or 1))
	if mode == "lag" then wt = math.max(1, wt - 1) end
	local w = I[ID.jobWeapons[job][wt]]
	local enh = math.min(6, 3 + math.floor(L / 8))
	return { def = def, hp = hp, dmg = dmg, dice = w.dice, enh = enh, wt = wt }
end
local function stats(job, L, policy)
	local s = table.clone(J.jobs[job].baseStats)
	local pts = 5 + (L - 1)
	local ds = J.jobs[job].damageStat
	for i = 1, pts do
		local k = ds
		if policy == "bal" and i % 3 == 0 then k = "con" end
		if s[k] >= CR.maxStat then k = (k == ds) and "con" or ds end
		s[k] += 1
	end
	return s
end
local function player(job, L, gmode, policy)
	local jd = J.jobs[job]
	local s = stats(job, L, policy)
	local g = gear(job, L, gmode)
	local maxHp = math.floor(math.floor(CR.maxHp(L, s.con) * jd.hpMult) + g.hp)
	local maxMp = math.floor(CR.maxMp(L, s.int, s.wis) * jd.mpMult)
	local flat = CR.damageBonus(s[jd.damageStat]) + g.dmg + g.enh
	local avg = (g.dice[1] * (g.dice[2] + 1) / 2 + flat) * jd.dmgMult
	local hit = CR.hitChance(s.dex)
	local crit = CR.critChance(s.dex)
	local critF = 1 + crit * (CR.CRIT_MULT - 1)
	local basicDps = math.max(1, avg) * hit * critF / 0.8
	-- 스킬: 단일 대상 기준 (광역은 1명만 친다고 봄)
	local mpRate = CR.mpRegen(s.wis) / 3
	local sk = {}
	for _, x in ipairs(jd.skills) do
		if x.kind == "attack" and x.level <= L and ((x.mult or 0) > 0 or x.power) then
			local d
			if x.power then d = (x.power[1] * (x.power[2] + 1) / 2 + x.power[3] + CR.damageBonus(s[jd.damageStat]) + g.enh) * jd.dmgMult
			else d = (g.dice[1] * (g.dice[2] + 1) / 2 + flat) * (x.mult or 1) * jd.dmgMult end
			d *= (x.hits or 1) * critF
			if x.dot then d += x.dot[1] * x.dot[2] end
			table.insert(sk, { id = x.id, dmg = d, cd = x.cooldown, mp = x.mp })
		end
	end
	-- 지속: 스킬 dps = 쿨마다 쓰되 MP가 모자라면 MP당 효율 좋은 것부터
	table.sort(sk, function(a, b) return a.dmg / a.mp > b.dmg / b.mp end)
	local mpLeft, skillDps, castRate = mpRate, 0, 0
	for _, x in ipairs(sk) do
		local rate = 1 / x.cd
		local use = math.min(rate, mpLeft / x.mp)
		if use > 0 then skillDps += use * x.dmg castRate += use mpLeft -= use * x.mp end
	end
	local dps = basicDps * math.max(0, 1 - castRate * 1.0) + skillDps
	local red = math.min(0.8, ID.armorReduction(g.def))
	return { maxHp = maxHp, maxMp = maxMp, avg = avg, dps = dps, basicDps = basicDps, red = red, def = g.def, wt = g.wt, s = s }
end
local function mon(id)
	local d = MD[id]
	local a = d.attack
	local hitAvg = a[1] * (a[2] + 1) / 2 + a[3]
	return { hp = d.hp, hitAvg = hitAvg, dps = hitAvg / d.attackCooldown, exp = d.exp, gold = (d.gold[1] + d.gold[2]) / 2, name = d.name }
end

local LIB = { player = player, mon = mon, monLv = monLv, MD = MD, CR = CR, QD = QD, J = J }
