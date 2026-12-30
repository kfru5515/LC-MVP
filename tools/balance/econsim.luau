-- 게임 경제 가상 시뮬레이션 (실제 데이터 그대로)
--   1) 한 사람이 Lv1 → Lv32까지 키우면서 버는 금전·재료·강화부적과 쓰는 금전(물약·이동·상점 장비·제작비)
--   2) 제작 장비를 맞추느라 더 사냥해야 하는 시간 (재료가 모자라면 그 레벨에서 계속 사냥)
--   3) 만렙 뒤 시간당 수입, 천마 일습·문파 신물까지 걸리는 시간
--   4) 강화부적이 모이는 속도와 강화 결과 분포 (몬테카를로)
--   5) 보따리 1개의 기댓값과 사냥 시간으로 따진 값어치
-- 실행: python3 build.py econsim.luau /tmp/np.luau prog.luau && luau bundle.luau   (/tmp/np.luau 는 NOPROG=true 한 줄)
local MD, CR, QD, ID, J = LIB.MD, LIB.CR, LIB.QD, LIB.ID, LIB.J
local I = ID.items
local C = load("CraftData")
local RS = load("RobuxShop")
local JOBS = { "swordsman", "archer", "taoist", "master", "musician" }
local JI = { swordsman = 1, archer = 2, taoist = 3, master = 4, musician = 5 }
local MAXL = 32
local function bandOf(id) local lo = 99 for _, b in ipairs(LIB.monLv[id] or {}) do lo = math.min(lo, b[1]) end return lo end
local function sellPrice(id) local d = I[id] return math.max(1, math.floor((d.price or 5) * (d.type == "scroll" and 0.1 or 0.4))) end

-- 가정 (플레이 방식)
local POTION_SHARE = 0.45 -- 잃은 HP 가운데 물약으로 채우는 몫 (나머지는 자연 회복)
local MP_POTION_RATIO = 0.35 -- MP 물약 지출 = HP 물약 지출 x 이 값
local TELEPORT_PER_H = 1.5 -- 순간이동 주문서 / 시간
local RETURN_PER_H = 0.5
local SELL_WEAPON_DROPS = true -- 주운 무기는 판다
local HOURS_PER_DAY = 2 -- 출석 보상 계산용
local ATTEND_GOLD = 100

-- 직업별 레벨대 장비 구입·제작 계획
local function shopSet(tier, job)
	-- tier 1: Lv1 상점, tier 2: Lv10 상점
	local s = tier == 1 and { "leather_helm", "leather_armor", "old_cloak", "leather_belt", "leather_boots", "copper_necklace", "copper_ring", "copper_ring", "leather_bracelet", "leather_bracelet" }
		or { "iron_helm", "iron_armor", "padded_cloak", "silk_belt", "war_boots", "silver_necklace", "silver_ring", "silver_ring", "silver_bracelet", "silver_bracelet" }
	local off = ({ swordsman = { "wooden_shield", "iron_shield" }, master = { "wooden_shield", "iron_shield" }, archer = { "leather_quiver", "iron_quiver" }, taoist = { "gourd", "bagua_mirror" }, musician = { "bamboo_flute", "jade_xiao" } })[job][tier]
	table.insert(s, off)
	return s
end
local function craftSet(tier, job, part)
	-- part: "armor" (무기 제외) / "weapon"
	local list = {}
	local wi, oi = 0, 0
	for _, r in ipairs(C.recipes) do
		if r.tier == tier then
			local d = I[r.id]
			local kind = d.type == "weapon" and "weapon" or d.slot
			if kind == "weapon" then
				wi += 1
				if part == "weapon" and wi == JI[job] then table.insert(list, r) end
			elseif part == "armor" then
				if kind == "shield" then
					if job == "swordsman" or job == "master" then table.insert(list, r) end
				elseif d.slot == "shield" or kind == "offhand" then
					oi += 1
				elseif kind == "ring" or kind == "bracelet" then
					table.insert(list, r) table.insert(list, r)
				else
					table.insert(list, r)
				end
			end
		end
	end
	-- 보조(화살통·법기·방울)는 slot이 shield라 위에서 걸러졌다: 다시 찾는다
	if part == "armor" and job ~= "swordsman" and job ~= "master" then
		local want = ({ archer = 1, taoist = 2, musician = 3 })[job]
		local n = 0
		for _, r in ipairs(C.recipes) do
			local d = I[r.id]
			if r.tier == tier and d.type ~= "weapon" and d.slot == "shield" and not (d.name or ""):find("방패") then
				n += 1
				if n == want then table.insert(list, r) end
			end
		end
	end
	return list
end
local function sumCost(list)
	local gold, mats = 0, {}
	for _, r in ipairs(list) do
		gold += r.gold
		for _, c in ipairs(r.cost) do mats[c[1]] = (mats[c[1]] or 0) + c[2] end
	end
	return gold, mats
end

-- 레벨 L 에서 가장 경험치 효율 좋은 사냥감과 시간당 수입
local function huntAt(job, L)
	local bid, brate, bk
	for id in pairs(LIB.monLv) do
		if bandOf(id) <= L and not MD[id].boss then
			local k = KILLSTAT(job, L, id)
			if k.pct < 0.6 and k.exp / k.t > (brate or 0) then bid, brate, bk = id, k.exp / k.t, k end
		end
	end
	local d = MD[bid]
	local kph = 3600 / bk.t
	local inc = { gold = (d.gold[1] + d.gold[2]) / 2 * kph, mats = {}, scrolls = { w = 0, a = 0, c = 0, bw = 0 }, exp = bk.exp * kph }
	local bless = ID.enhance.blessDropChance or 0
	for _, x in ipairs(d.drops) do
		if x.weaponTier then
			if SELL_WEAPON_DROPS then
				local w = ID.jobWeapons.swordsman[math.min(4, x.weaponTier)]
				inc.gold += x.chance * kph * sellPrice(w)
			end
		elseif x.id == "scroll_enhance" then inc.scrolls.w += x.chance * kph * (1 - bless) inc.scrolls.bw += x.chance * kph * bless
		elseif x.id == "scroll_armor" then inc.scrolls.a += x.chance * kph
		elseif x.id == "scroll_accessory" then inc.scrolls.c += x.chance * kph
		elseif x.material and x.id and (not x.minLevel or L >= x.minLevel) then inc.mats[x.id] = (inc.mats[x.id] or 0) + x.chance * kph
		elseif x.id and I[x.id] and I[x.id].type == "consumable" then inc.gold += 0 -- 물약은 아래 지출에서 상계
		end
	end
	-- 지출: 잃은 HP의 일부를 물약으로
	local p = bk.p
	local hpLost = bk.pct * p.maxHp * kph
	local pot = L >= 13 and "potion_hp2" or "potion_hp"
	local potDrops = 0
	for _, x in ipairs(d.drops) do if x.id == "potion_hp" or x.id == "potion_hp2" then potDrops += x.chance * kph * I[x.id].use.hp end end
	local needHp = math.max(0, hpLost * POTION_SHARE - potDrops)
	local potCost = needHp / I[pot].use.hp * I[pot].price
	inc.spend = potCost * (1 + MP_POTION_RATIO) + TELEPORT_PER_H * I.scroll_teleport.price + RETURN_PER_H * I.scroll_return.price
	inc.target, inc.kph, inc.ttk = bid, kph, bk.ttk
	return inc
end

-- 특정 몬스터만 잡을 때 시간당 재료 (재료가 모자라면 그 재료가 가장 잘 나오는 곳에서 잡는다)
local MATRATE = {}
local function matHunt(job, L, mon)
	local key = job .. L .. mon
	if MATRATE[key] then return MATRATE[key] end
	local k = KILLSTAT(job, L, mon)
	local kph = 3600 / k.t
	local d = MD[mon]
	local r = { mats = {}, gold = (d.gold[1] + d.gold[2]) / 2 * kph, kph = kph, pct = k.pct, scrolls = { w = 0, a = 0, c = 0, bw = 0 }, exp = k.exp * kph }
	local bless = ID.enhance.blessDropChance or 0
	for _, x in ipairs(d.drops) do
		if x.material and x.id and (not x.minLevel or L >= x.minLevel) then r.mats[x.id] = (r.mats[x.id] or 0) + x.chance * kph end
		if x.id == "scroll_enhance" then r.scrolls.w += x.chance * kph * (1 - bless) r.scrolls.bw += x.chance * kph * bless
		elseif x.id == "scroll_armor" then r.scrolls.a += x.chance * kph
		elseif x.id == "scroll_accessory" then r.scrolls.c += x.chance * kph end
	end
	MATRATE[key] = r
	return r
end
local function bestFor(job, L, mat)
	local bm, br
	for id in pairs(LIB.monLv) do
		if bandOf(id) <= L and not MD[id].boss then
			local r = matHunt(job, L, id)
			if r.pct < 0.6 and (r.mats[mat] or 0) > (br and br.mats[mat] or 0) then bm, br = id, r end
		end
	end
	return bm, br
end

-- 의뢰 보상 (그 레벨에 받는 금전·아이템)
local questGold = {}
for _, q in ipairs(QD.main) do
	local L = 1
	local g = q.goal
	if g.kind == "kill" then L = bandOf(g.monster) elseif g.kind == "level" then L = g.level end
	if L > 60 then L = 28 end
	questGold[L] = (questGold[L] or 0) + (q.reward and q.reward.gold or 0)
end
local questExp = {}
for _, q in ipairs(QD.main) do
	local L = 1
	local g = q.goal
	if g.kind == "kill" then L = bandOf(g.monster) elseif g.kind == "level" then L = g.level end
	if L > 60 then L = 28 end
	questExp[L] = (questExp[L] or 0) + (q.reward and q.reward.exp or 0)
end

local function priceOf(ids) local s = 0 for _, id in ipairs(ids) do s += I[id].price or 0 end return s end
local function matStr(m) local t = {} for k, v in pairs(m) do table.insert(t, string.format("%s %d", k:gsub("^mat_", ""), math.ceil(v))) end table.sort(t) return table.concat(t, ", ") end

print("==================== 1) Lv1 → Lv32 한 사람의 금전 흐름 (직업별) ====================")
print("가정: 경험치 효율 1등 사냥감만 혼자 사냥, 잃은 HP의 45%를 물약으로, 순간이동 1.5장·귀환 0.5장/시간, 주운 무기는 판매")
local RESULT = {}
for _, job in ipairs(JOBS) do
	local gold, hours, extra = 100, 0, 0
	local mats, sc = {}, { w = 0, a = 0, c = 0, bw = 0 }
	local earned, spentPot, spentGear, spentCraft, spentFee = 0, 0, 0, 0, 0
	local log = {}
	local walls = {}
	local plan = {
		[1] = { kind = "shop", ids = shopSet(1, job), label = "Lv1 상점 방어구" },
		[6] = { kind = "shop", ids = { ID.jobWeapons[job][2] }, label = "Lv6 2단계 무기" },
		[5] = { kind = "shop", ids = { "mount_horse" }, label = "준마" },
		[10] = { kind = "shop", ids = shopSet(2, job), label = "Lv10 상점 방어구" },
		[13] = { kind = "shop", ids = { ID.jobWeapons[job][3] }, label = "Lv13 3단계 무기" },
		[18] = { kind = "craft", list = craftSet(1, job, "armor"), label = "Lv18 제작 방어구(1단계)" },
		[20] = { kind = "craft", list = craftSet(1, job, "weapon"), label = "Lv20 제작 무기(1단계)" },
		[26] = { kind = "craft", list = (function() local a = craftSet(2, job, "armor") for _, r in ipairs(craftSet(2, job, "weapon")) do table.insert(a, r) end return a end)(), label = "Lv26 제작 한 벌(2단계)" },
		[30] = { kind = "craft", list = (function() local a = craftSet(3, job, "armor") for _, r in ipairs(craftSet(3, job, "weapon")) do table.insert(a, r) end return a end)(), label = "Lv30 천마 일습(3단계)" },
	}
	for L = 1, MAXL do
		local inc = huntAt(job, L)
		local need = math.max(0, CR.expToNext(L) - (questExp[L] or 0))
		local h = need / inc.exp
		local function run(hh)
			hours += hh
			local g = (inc.gold - inc.spend) * hh
			gold += g earned += inc.gold * hh spentPot += inc.spend * hh
			for k, v in pairs(inc.mats) do mats[k] = (mats[k] or 0) + v * hh end
			for k, v in pairs(inc.scrolls) do sc[k] += v * hh end
		end
		run(h)
		gold += (questGold[L] or 0) earned += (questGold[L] or 0)
		local p = plan[L]
		if p and p.kind == "shop" then
			local c = priceOf(p.ids)
			if gold < c then
				local net = inc.gold - inc.spend
				local wait = (c - gold) / net
				run(wait) extra += wait
				table.insert(walls, string.format("%s: 금전 모자라 %.1f시간 더", p.label, wait))
			end
			gold -= c spentGear += c
			-- 강화 수수료: 무기는 +6, 방어구·장신구는 +4까지 (부적은 모였다고 본다)
			local fee = 0
			for _, id in ipairs(p.ids) do local d = I[id] if d.type == "weapon" then for lv = 0, 5 do fee += ID.enhanceFee(d, lv) end elseif d.type == "equip" then for lv = 0, 3 do fee += ID.enhanceFee(d, lv) end end end
			gold -= fee spentFee += fee
			table.insert(log, string.format("L%-2d %-22s -%7d (+강화비 %d) 잔액 %8d", L, p.label, c, fee, math.floor(gold)))
		elseif p and p.kind == "craft" then
			local g, m = sumCost(p.list)
			table.insert(log, "     필요 재료: " .. matStr(m) .. " · 그때 가진 재료: " .. matStr((function() local t = {} for k in pairs(m) do t[k] = mats[k] or 0 end return t end)()))
			-- 모자란 재료: 가장 오래 걸리는 재료부터, 그 재료가 가장 잘 나오는 사냥감을 잡는다 (같이 나오는 재료도 쌓인다)
			local farm, where = 0, {}
			for _ = 1, 20 do
				local worst, wt, wm, wr = nil, 0, nil, nil
				for k, v in pairs(m) do
					local have = mats[k] or 0
					if have < v then
						local bm, br = bestFor(job, L, k)
						local tt = br and (v - have) / br.mats[k] or math.huge
						if tt > wt then worst, wt, wm, wr = k, tt, bm, br end
					end
				end
				if not worst then break end
				if wt == math.huge then table.insert(walls, string.format("%s: %s 를 Lv%d에 얻을 곳이 없음", p.label, worst, L)) break end
				hours += wt farm += wt
				gold += (wr.gold - inc.spend) * wt earned += wr.gold * wt spentPot += inc.spend * wt
				for k2, v2 in pairs(wr.mats) do mats[k2] = (mats[k2] or 0) + v2 * wt end
				for k2, v2 in pairs(wr.scrolls) do sc[k2] += v2 * wt end
				where[wm] = (where[wm] or 0) + wt
			end
			extra += farm
			if farm > 0 then
				local t = {} for mm, hh in pairs(where) do table.insert(t, string.format("%s %.1fh", mm, hh)) end
				table.insert(walls, string.format("%s: 재료 모으려고 %.1f시간 더 (%s)", p.label, farm, table.concat(t, ", ")))
			end
			if gold < g then
				local w = (g - gold) / (inc.gold - inc.spend)
				run(w) extra += w
				table.insert(walls, string.format("%s: 금전 모자라 %.1f시간 더", p.label, w))
			end
			for k, v in pairs(m) do mats[k] = (mats[k] or 0) - v end
			local fee = 0
			for _, r in ipairs(p.list) do local d = I[r.id] if d.type == "weapon" then for lv = 0, 5 do fee += ID.enhanceFee(d, lv) end else for lv = 0, 3 do fee += ID.enhanceFee(d, lv) end end end
			gold -= g + fee spentCraft += g spentFee += fee
			table.insert(log, string.format("L%-2d %-22s -%7d (+강화비 %d) 잔액 %8d", L, p.label, g, fee, math.floor(gold)))
		end
	end
	gold += math.floor(hours / HOURS_PER_DAY) * ATTEND_GOLD
	RESULT[job] = { gold = gold, hours = hours, extra = extra, sc = sc, mats = mats, earned = earned, pot = spentPot, gear = spentGear, craft = spentCraft }
	print(string.format("\n[%s] Lv32까지 %.1f시간 (그중 장비 때문에 더 사냥 %.1f시간)", job, hours, extra))
	for _, l in ipairs(log) do print("   " .. l) end
	for _, w in ipairs(walls) do print("   ! " .. w) end
	print(string.format("   번 돈 %d · 물약·이동 %d (%.0f%%) · 상점 장비 %d · 제작비 %d · 강화비 %d → 남은 금전 %d", math.floor(earned), math.floor(spentPot), spentPot / earned * 100, spentGear, spentCraft, spentFee, math.floor(gold)))
	print(string.format("   모은 강화부적: 무기 %.1f (+축복 %.2f) · 방어구 %.1f · 장신구 %.1f", sc.w, sc.bw, sc.a, sc.c))
end

print("\n==================== 2) 만렙(Lv32) 뒤 시간당 ====================")
for _, job in ipairs({ "swordsman", "taoist" }) do
	local inc = huntAt(job, 32)
	local rep = 0
	for _, q in ipairs(QD.repeatables) do rep += q.reward.gold or 0 end
	print(string.format("[%s] 사냥감 %s %.0f마리/h · 금전 +%d/h (물약·이동 -%d) · 부적 무기 %.2f 방어구 %.2f 장신구 %.2f /h", job, inc.target, inc.kph, math.floor(inc.gold), math.floor(inc.spend), inc.scrolls.w, inc.scrolls.a, inc.scrolls.c))
	print("     재료/h: " .. matStr((function() local t = {} for k, v in pairs(inc.mats) do t[k] = v * 10 end return t end)()) .. "  (10시간 기준)")
end
-- 문파 신물 재료 (mat_sect_*) 가 나오는 몬스터와 시간당
do
	local best = {}
	for id, d in pairs(MD) do
		if type(d) == "table" and d.drops then
			for _, x in ipairs(d.drops) do
				if x.id and x.id:find("^mat_sect_") then
					local k = KILLSTAT("swordsman", 32, id)
					local kph = 3600 / k.t
					local s = x.id:gsub("mat_sect_", "")
					if not best[s] or kph * x.chance > best[s].r then best[s] = { r = kph * x.chance, mon = id, kph = kph, ch = x.chance } end
				end
			end
		end
	end
	local need = 0
	for _, c in ipairs(C.SECT_COST.weapon) do if c[1] == "@sect" then need += c[2] end end
	for _, c in ipairs(C.SECT_COST.armor) do if c[1] == "@sect" then need += c[2] end end
	for _, c in ipairs(C.SECT_COST.helm) do if c[1] == "@sect" then need += c[2] end end
	print(string.format("\n문파 신물 세 부위(무기·갑옷·투구)에 그 문파 재료 %d개 필요:", need))
	local t = {}
	for s, b in pairs(best) do table.insert(t, { s = s, b = b }) end
	table.sort(t, function(a, b) return a.b.r > b.b.r end)
	for _, e in ipairs(t) do
		print(string.format("   %-10s %-18s %4.0f마리/h x %.4f = %.2f개/h → %5.0f시간", e.s, e.b.mon, e.b.kph, e.b.ch, e.b.r, need / e.b.r))
	end
	-- 천마핵·용린
	local core, scale = 0, 0
	for _, c in ipairs(C.SECT_COST.weapon) do if c[1] == "mat_cheonma_core" then core += c[2] elseif c[1] == "mat_dragon_scale" then scale += c[2] end end
	for _, c in ipairs(C.SECT_COST.armor) do if c[1] == "mat_cheonma_core" then core += c[2] elseif c[1] == "mat_dragon_scale" then scale += c[2] end end
	for _, c in ipairs(C.SECT_COST.helm) do if c[1] == "mat_dragon_scale" then scale += c[2] end end
	local inc = huntAt("swordsman", 32)
	print(string.format("   + 천마핵 %d개 (사냥 %.3f개/h → %.0f시간), 용린 %d개 (%.2f개/h → %.0f시간)", core, inc.mats.mat_cheonma_core or 0, core / math.max(1e-9, inc.mats.mat_cheonma_core or 0), scale, inc.mats.mat_dragon_scale or 0, scale / math.max(1e-9, inc.mats.mat_dragon_scale or 0)))
end

print("\n==================== 3) 강화 (몬테카를로 2만 명) ====================")
print("방식: 무기 하나를 +6까지 올리고(안전), 남는 부적으로 +9가 될 때까지 도전. 부서지면 같은 무기를 다시 만들어 0부터 (재료·금전은 따로 셈)")
local function simEnh(nScroll, nBless, trials)
	local final, breaks = {}, 0
	for _ = 1, trials do
		local lv, s, b, br = 0, nScroll, nBless, 0
		while (s > 0 or b > 0) and lv < 9 do
			-- 축복받은 부적은 +6 아래에서 아끼지 않고 쓴다 (+1~3)
			local blessed = b > 0
			if blessed then b -= 1 else s -= 1 end
			local outs, lose = ID.enhanceOutcomes(lv, blessed)
			local r, acc, ok = math.random(), 0, false
			for _, o in ipairs(outs) do acc += o.p if r < acc then lv = math.min(o.to, 11) ok = true break end end
			if not ok and lose > 0 then lv = 0 br += 1 end
		end
		final[lv] = (final[lv] or 0) + 1
		breaks += br
	end
	return final, breaks / trials
end
math.randomseed(7)
for _, job in ipairs({ "swordsman", "taoist" }) do
	local sc = RESULT[job].sc
	local inc = huntAt(job, 32)
	for _, H in ipairs({ 0, 20, 50, 100, 200 }) do
		local ns = math.floor(sc.w + inc.scrolls.w * H + 0.5)
		local nb = math.floor(sc.bw + inc.scrolls.bw * H + 0.5)
		local f, br = simEnh(ns, nb, 20000)
		local t, at = {}, 0
		for lv = 11, 0, -1 do at += f[lv] or 0 if lv == 6 or lv == 7 or lv == 8 or lv == 9 then table.insert(t, 1, string.format("+%d↑ %4.1f%%", lv, at / 200)) end end
		print(string.format("[%s] 만렙 뒤 %3dh (부적 %3d장, 축복 %d): %s · 평균 %.1f번 부서짐", job, H, ns, nb, table.concat(t, "  "), br))
	end
end

do
	local w = I[ID.jobWeapons.swordsman[4]]
	local dw, dr
	for _, r in ipairs(C.recipes) do if r.tier == 3 and I[r.id].type == "weapon" then dw, dr = I[r.id], r break end end
	local t = {}
	for lv = 6, 10 do table.insert(t, string.format("+%d→%d %d", lv, lv + 1, ID.enhanceFee(dw, lv))) end
	print(string.format("천마검(값 %d) 강화 한 번 수수료: +0~5 %d · %s", dw.price, ID.enhanceFee(dw, 0), table.concat(t, " · ")))
	-- +6에서 +9까지 기대 비용 (실패하면 무기를 다시 만들어 +6까지 다시 올린다)
	local cost6 = 0 for lv = 0, 5 do cost6 += ID.enhanceFee(dw, lv) end
	local craft = dr.gold
	local p = ID.enhance.chance
	-- 한 번 시도 묶음(+6에서 +9 성공 또는 실패)의 기대 수수료와 성공 확률
	local e, alive, succ = 0, 1, 1
	for lv = 6, 8 do e += alive * ID.enhanceFee(dw, lv) alive *= p[lv] end
	succ = alive
	local tries = 1 / succ
	print(string.format("   천마검 +9 하나 만들기 기대 비용: 수수료 %.0f + 부서질 때마다 다시 제작 %.0f번 x (제작비 %d + +6 수수료 %d) = 금전 약 %.0f", tries * e, tries - 1, craft, cost6, tries * e + (tries - 1) * (craft + cost6)))
end

print("\n==================== 4) 보따리 1개 기댓값 ====================")
-- 보따리 하나 = 10번 뽑기 + 행운 주머니 1번 + 5% 확률로 상위 보따리 3개 (재귀)
local function addTo(t, k, v) t[k] = (t[k] or 0) + v end
local EV = {}
local function ev(key, depth)
	if EV[key] then return EV[key] end
	local b = RS.bundles[key]
	local out = { gold = 0, items = {} }
	local function addDraws(list, times)
		for _, d in ipairs(list) do
			local p = d.chance * times
			out.gold += (d.gold or 0) * p
			for _, it in ipairs(d.items or {}) do addTo(out.items, it[1], it[2] * p) end
		end
	end
	addDraws(b.draws, RS.BUNDLE_USES - 1)
	addDraws(b.lucky, 1)
	addDraws(b.draws, 1) -- 10번째도 한 번 뽑고 행운 주머니를 더 준다
	if b.upgrade and depth < 5 then
		local sub = ev(b.upgrade.to, depth + 1)
		local p = b.upgrade.chance * b.upgrade.count
		out.gold += sub.gold * p
		for k, v in pairs(sub.items) do addTo(out.items, k, v * p) end
	end
	EV[key] = out
	return out
end
local inc28 = huntAt("swordsman", 28)
local inc32 = huntAt("swordsman", 32)
for _, key in ipairs(RS.bundleOrder) do
	local e = ev(key, 0)
	local sellValue, matHours = e.gold, 0
	local t = {}
	for id, n in pairs(e.items) do
		if I[id] then
			table.insert(t, string.format("%s %.2f", I[id].name, n))
			if I[id].type ~= "mountskin" then sellValue += n * sellPrice(id) end
			local r = inc32.mats[id]
			if r and r > 0 then matHours = math.max(matHours, n / r) end
		end
	end
	table.sort(t)
	print(string.format("[%s] 금전 %.0f + 아이템: %s", RS.bundles[key].name, e.gold, table.concat(t, ", ")))
	print(string.format("   상점에 팔면 약 %.0f 금전 (만렙 사냥 %.1f시간어치 금전) · 가장 귀한 재료 기준 만렙 사냥 %.1f시간어치", sellValue, sellValue / inc32.gold, matHours))
	local scrollsW = (e.items.scroll_enhance or 0)
	if scrollsW > 0 then print(string.format("   무기 강화부적 %.3f장 = 만렙 사냥 %.1f시간어치", scrollsW, scrollsW / inc32.scrolls.w)) end
end
do
	local e = ev("gangho", 0)
	local wk = 10
	print(string.format("\n주 10개(R$1,990) 다 사면 1주일에: 금전 %.0f, 무기부적 %.2f, 방어구부적 %.2f, 장신구부적 %.2f, 천마급 재료(천잠사) %.1f",
		e.gold * wk, (e.items.scroll_enhance or 0) * wk, (e.items.scroll_armor or 0) * wk, (e.items.scroll_accessory or 0) * wk, (e.items.mat_heaven_silk or 0) * wk))
	print(string.format("   비교: 만렙 10시간 사냥 = 금전 %.0f, 무기부적 %.2f, 방어구부적 %.2f, 천잠사 %.1f", inc32.gold * 10, inc32.scrolls.w * 10, inc32.scrolls.a * 10, (inc32.mats.mat_heaven_silk or 0) * 10))
end

print("\n==================== 5) 로벅스 금전 상품의 무게 ====================")
for _, p in ipairs(RS.products) do
	if p.grant and p.grant.gold then
		print(string.format("%-12s R$%-3d → Lv20 사냥 %.1f시간 · Lv32 사냥 %.1f시간어치 (Lv20 제작 무기 %d · Lv26 한 벌 %d 금전과 비교)", p.name, p.price, p.grant.gold / (huntAt("swordsman", 20).gold), p.grant.gold / inc32.gold, select(1, sumCost(craftSet(1, "swordsman", "weapon"))), select(1, sumCost(craftSet(2, "swordsman", "armor")))))
	end
end
