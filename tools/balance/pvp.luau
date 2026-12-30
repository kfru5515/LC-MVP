-- PK(플레이어끼리) 결투 시뮬레이션: 같은 레벨·레벨대 장비, 서로 마주 서서 싸운다 (사거리·도망·물약은 빼고)
--   서버 규칙 그대로: 평타는 d20 명중(pcHitsPc, 상대 AC), 무공·술법은 명중 판정 없이 들어간다.
--   PvP 피해에는 AC 방어(맞을 때마다 깎는 값)가 없고 버프 피해 감소만 있다. 기절·감속은 플레이어에게 안 걸린다.
-- 실행: python3 build.py pvp.luau /tmp/np.luau prog.luau && luau bundle.luau
local CR, J = LIB.CR, LIB.J
local JOBS = { "swordsman", "archer", "taoist", "master", "musician" }
local KO = { swordsman = "검사", archer = "궁사", taoist = "도사", master = "문주", musician = "악사" }
local ATTACK_CD, GCD, DT = 0.8, 1.0, 0.05
local AC_IN_PVP = AC_IN_PVP or false -- true면 몬스터에게 맞을 때처럼 AC 방어를 PvP에도 적용
local PVP_MULT = PVP_MULT or 1

local function pcHitP(H, ac)
	local n = 0
	for d = 1, 20 do
		local hit
		if d == 1 then hit = 0 elseif d == 20 then hit = 1
		else
			if ac >= 0 then hit = (d + H - 10 > 10 - ac) and 1 or 0
			else
				local m = math.max(1, math.floor(-ac * 1.5))
				local c = 0
				for k = 1, m do if d + H - 10 > 10 + k then c += 1 end end
				hit = c / m
			end
		end
		n += hit
	end
	return n / 20
end

local function fighter(job, L, gmode)
	local p = LIB.player(job, L, gmode or "keep", "dmg")
	local jd = J.jobs[job]
	local f = { job = job, p = p, hp = p.maxHp, maxHp = p.maxHp, mp = p.maxMp, maxMp = p.maxMp, cd = {}, next = 0, red = 0, dmgBuff = 0, buffs = {} }
	f.attacks, f.heals, f.buffsList = {}, {}, {}
	for _, x in ipairs(jd.skills) do
		if x.level <= L then
			if x.kind == "attack" and ((x.mult or 0) > 0 or x.power) then
				local w = LIB.ID.items[LIB.ID.jobWeapons[job][p.wt]]
				local d
				if x.power then d = (x.power[1] * (x.power[2] + 1) / 2 + x.power[3] + p.statDmg + p.enh) * jd.dmgMult
				else d = ((w.small + 1) / 2 + p.flat) * (x.mult or 1) * jd.dmgMult end
				d *= (x.hits or 1)
				local dot = x.dot and x.dot[1] * x.dot[2] or 0
				table.insert(f.attacks, { id = x.id, dmg = d, dot = dot, cd = x.cooldown, mp = x.mp })
			elseif x.kind == "heal" then
				table.insert(f.heals, { id = x.id, amt = x.heal[1] * (x.heal[2] + 1) / 2 + x.heal[3] + math.floor(p.s.wis * 0.5), cd = x.cooldown, mp = x.mp })
			elseif x.kind == "buff" and x.buff and (x.buff.reduction or x.buff.dmg) then
				table.insert(f.buffsList, { id = x.id, b = x.buff, cd = x.cooldown, mp = x.mp })
			end
		end
	end
	table.sort(f.attacks, function(a, b) return a.dmg + a.dot > b.dmg + b.dot end)
	f.mpRate = CR.mpRegen(p.s.wis) / 3
	return f
end

local function hit(att, def, amount)
	local red = 0
	for _, b in pairs(def.buffs) do red += b.reduction or 0 end
	red = math.min(0.8, red)
	local d = amount * (1 - red) * PVP_MULT
	if AC_IN_PVP then d -= math.floor(math.max(0, 10 - def.p.ac) / def.p.div) / 2 end
	def.hp -= math.max(1, d)
end

local function act(a, b, t)
	-- 버프 만료
	for id, bf in pairs(a.buffs) do if bf.untilT <= t then a.buffs[id] = nil end end
	if t < a.next then return end
	local dmgBuff = 0
	for _, bf in pairs(a.buffs) do dmgBuff += bf.dmg or 0 end
	-- 1) 체력이 반 아래면 회복
	if a.hp < a.maxHp * 0.5 then
		for _, h in ipairs(a.heals) do
			if (a.cd[h.id] or 0) <= t and a.mp >= h.mp then
				a.mp -= h.mp a.cd[h.id] = t + h.cd a.next = t + GCD
				a.hp = math.min(a.maxHp, a.hp + h.amt)
				return
			end
		end
	end
	-- 2) 버프 (방어·공격)
	for _, bf in ipairs(a.buffsList) do
		if (a.cd[bf.id] or 0) <= t and a.mp >= bf.mp and not a.buffs[bf.id] then
			a.mp -= bf.mp a.cd[bf.id] = t + bf.cd a.next = t + GCD
			a.buffs[bf.id] = { untilT = t + bf.b.duration, reduction = bf.b.reduction, dmg = bf.b.dmg }
			return
		end
	end
	-- 3) 공격 무공
	for _, s in ipairs(a.attacks) do
		if (a.cd[s.id] or 0) <= t and a.mp >= s.mp then
			a.mp -= s.mp a.cd[s.id] = t + s.cd a.next = t + GCD
			hit(a, b, s.dmg + dmgBuff * (s.dmg > 0 and 1 or 0) + s.dot)
			return
		end
	end
	-- 4) 평타
	local hp = pcHitP(a.p.H, b.p.ac)
	local w = LIB.ID.items[LIB.ID.jobWeapons[a.job][a.p.wt]]
	hit(a, b, ((w.small + 1) / 2 + a.p.flat + dmgBuff) * a.p.mult * hp)
	a.next = t + ATTACK_CD
end

local function duel(ja, jb, La, Lb, gmA, gmB)
	local wins, ttkSum, n = 0, 0, 0
	local a, b = fighter(ja, La, gmA), fighter(jb, Lb or La, gmB)
	local t = 0
	-- 누가 먼저 치는지는 번갈아 (선공 이점 없앰): 두 번 돌려 평균
	local res = {}
	for first = 1, 2 do
		a, b = fighter(ja, La, gmA), fighter(jb, Lb or La, gmB)
		t = 0
		if first == 2 then b.next = 0 a.next = 0.4 else a.next = 0 b.next = 0.4 end
		while a.hp > 0 and b.hp > 0 and t < 180 do
			a.mp = math.min(a.maxMp, a.mp + a.mpRate * DT)
			b.mp = math.min(b.maxMp, b.mp + b.mpRate * DT)
			act(a, b, t)
			if b.hp > 0 then act(b, a, t) end
			t += DT
		end
		table.insert(res, { t = t, aWin = b.hp <= 0 and a.hp > 0, aHp = a.hp / a.maxHp, bHp = b.hp / b.maxHp })
	end
	local w = 0 for _, r in ipairs(res) do if r.aWin then w += 1 end end
	return w / 2, (res[1].t + res[2].t) / 2, res, a, b
end

-- 한 사람이 가만히 서서 맞을 때 몇 초 만에 죽나 (기습 PK)
local function burst(ja, jb, La, Lb)
	local a, b = fighter(ja, La), fighter(jb, Lb)
	b.heals, b.buffsList = {}, {}
	local t = 0
	while b.hp > 0 and t < 120 do
		a.mp = math.min(a.maxMp, a.mp + a.mpRate * DT)
		act(a, b, t)
		t += DT
	end
	return t, b.maxHp
end

for _, L in ipairs({ 20, 32 }) do
	print(string.format("\n========== Lv%d 같은 레벨 결투 (행: 공격하는 쪽 승률 · 평균 결투 시간) ==========", L))
	local hdr = "        "
	for _, jb in ipairs(JOBS) do hdr ..= string.format("%-14s", KO[jb]) end
	print(hdr)
	for _, ja in ipairs(JOBS) do
		local line = string.format("%-6s ", KO[ja])
		for _, jb in ipairs(JOBS) do
			local w, tt = duel(ja, jb, L)
			line ..= string.format("%3.0f%% %5.1f초   ", w * 100, tt)
		end
		print(line)
	end
	local info = {}
	for _, j in ipairs(JOBS) do local f = fighter(j, L) table.insert(info, string.format("%s HP %d AC %d 명중 %d", KO[j], f.maxHp, f.p.ac, f.p.H)) end
	print("   " .. table.concat(info, " · "))
	print("   가만히 서서 맞으면 (회복·버프 없이) 죽기까지:")
	for _, ja in ipairs(JOBS) do
		local t = {}
		for _, jb in ipairs(JOBS) do local s = burst(ja, jb, L, L) table.insert(t, string.format("%s %.1f초", KO[jb], s)) end
		print(string.format("     %s가 치면: %s", KO[ja], table.concat(t, ", ")))
	end
end

print("\n========== 고레벨이 저레벨을 칠 때 (검사 기준, 가만히 맞으면 죽기까지) ==========")
for _, pair in ipairs({ { 32, 10 }, { 32, 15 }, { 32, 20 }, { 32, 26 }, { 26, 20 }, { 20, 12 } }) do
	local t = {}
	for _, jb in ipairs(JOBS) do local s = burst("swordsman", jb, pair[1], pair[2]) table.insert(t, string.format("%s %.1f초", KO[jb], s)) end
	local w = duel("swordsman", "swordsman", pair[1], pair[2])
	print(string.format("Lv%d → Lv%d: %s · (검사끼리 결투하면 고레벨 승률 %.0f%%)", pair[1], pair[2], table.concat(t, ", "), w * 100))
end

print("\n========== 장비 차이 (Lv32 검사끼리: 레벨대 장비 vs 한 단계 늦은 장비) ==========")
local w, tt = duel("swordsman", "swordsman", 32, 32, "keep", "lag")
print(string.format("좋은 장비 쪽 승률 %.0f%%, 평균 %.1f초", w * 100, tt))
