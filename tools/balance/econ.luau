-- 사냥으로 들어오는 금전·주문서·무기·물약 (레벨마다 가장 효율 좋은 사냥감, 혼자 한 마리씩)
local MD, CR = LIB.MD, LIB.CR
local function bandOf(id) local lo = 99 for _, b in ipairs(LIB.monLv[id] or {}) do lo = math.min(lo, b[1]) end return lo end
local job = ARG_JOB or "swordsman"
local tot = { gold = 0, sw = 0, sa = 0, sc = 0, wep = 0, pot = 0, hours = 0 }
print("L  target          kills/h  gold/h  무기주문서/h 방어구/h 장신구/h  무기/h  HP물약/h")
for L = 1, 29 do
	local bid, brate, bk
	for id in pairs(LIB.monLv) do
		if bandOf(id) <= L and not MD[id].boss then
			local k = KILLSTAT(job, L, id)
			if k.pct < 0.6 and k.exp / k.t > (brate or 0) then bid, brate, bk = id, k.exp / k.t, k end
		end
	end
	local kph = 3600 / bk.t
	local d = MD[bid]
	local r = { gold = (d.gold[1] + d.gold[2]) / 2 }
	for _, x in ipairs(d.drops) do if x.weaponTier then r.weapon = x.chance elseif x.sectMat then r.sectMat = (r.sectMat or 0) + x.chance else r[x.id] = (r[x.id] or 0) + x.chance end end
	MATH = MATH or {}
	for _, x in ipairs(d.drops) do if x.material and x.id then MATH[x.id] = (MATH[x.id] or 0) + x.chance * kph * CR.expToNext(L) / bk.exp / kph end end
	if L % 4 == 1 or L == 28 then
		local t = {}
		for _, x in ipairs(d.drops) do if x.material and x.id then table.insert(t, string.format("%s %.1f", x.id:sub(5), x.chance * kph)) end end
		print("   재료/h: " .. table.concat(t, ", "))
	end
	local hrs = CR.expToNext(L) / bk.exp / kph
	local sw, sa, sc = (r.scroll_enhance or 0) * kph, (r.scroll_armor or 0) * kph, (r.scroll_accessory or 0) * kph
	local pot = ((r.potion_hp or 0) + (r.potion_hp2 or 0)) * kph
	tot.gold += r.gold * kph * hrs tot.sw += sw * hrs tot.sa += sa * hrs tot.sc += sc * hrs tot.wep += (r.weapon or 0) * kph * hrs tot.pot += pot * hrs tot.hours += hrs
	if L % 4 == 1 or L == 28 then
		print(string.format("%2d %-15s %6.0f %7.0f %9.2f %8.2f %8.2f %7.2f %8.1f", L, bid, kph, r.gold * kph, sw, sa, sc, (r.weapon or 0) * kph, pot))
	end
end
print(string.format("Lv1->29 혼자 %.1f시간: 금전 %.0f · 무기주문서 %.1f · 방어구 %.1f · 장신구 %.1f · 무기 %.1f개 · HP물약 %.0f", tot.hours, tot.gold, tot.sw, tot.sa, tot.sc, tot.wep, tot.pot))

local t = {}
for id, n in pairs(MATH) do table.insert(t, string.format("%s %.0f", id:sub(5), n)) end
table.sort(t)
print("Lv1->29 동안 재료: " .. table.concat(t, ", "))
