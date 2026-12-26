-- ModuleScript | 위치: ServerScriptService > DuelArts
-- 강호인 비무·시비 상대(MonsterData duel = true, duel_<문파>)가 쓰는 문파 무공.
-- MonsterSpawner AI 루프가 대상이 있을 때 틱마다 DuelArts.tick을 부른다.
-- 문파마다 무공 세 가지(문파의 대표 절기)를 번갈아 쓴다. 본거지 호법 무사는 역할마다 그 가운데 일부만 (MonsterData artPick). 바닥에 경고(원·띠)가 warn초 동안 차오른 뒤 터지므로 보법으로 피할 수 있다.
--   ring  : 자기 둘레 원                       { r }
--   line  : 상대 쪽으로 곧은 띠                 { len, w, dash = 끝까지 돌진 }
--   fan   : 상대 쪽으로 부채꼴 여러 줄기          { n, spread(도), len, w }
--   spot  : 상대 발밑 원 (leap = 그 자리로 뛰어든다) { r, leap }
--   rain  : 상대 주변 작은 원 여러 개            { n, r, spread }
--   heal  : 최대 체력 pct 회복 + 둘레 원        { pct, r }
--   donut : 자기 둘레 고리 (r1 안쪽은 안전)        { r1, r2 }
-- 공통: warn(경고 초) · waves(같은 초식을 몇 번 잇달아, 매번 상대 자리를 새로 노린다) · skill(클라이언트 동작·효과음 이름, 없으면 anim)
--       poison(맞으면 3초 중독) · reach(이 거리 안일 때만 쓴다)
-- 지역 보스도 같은 틀을 쓴다: ARTS[몬스터 id]에 초식 셋 (MonsterSpawner가 내려찍기 대신 이것을 부른다)
-- 피해 = 그 무인의 평타 피해 × dmg (방어구 감소 적용). anim = 클라이언트 MonsterAnim 스킬 동작 이름.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatRules = require(ReplicatedStorage:WaitForChild("CombatRules"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local CombatFx = require(script.Parent:WaitForChild("CombatFx"))

local D = {}

-- 초식 이름을 말풍선으로 외치는 사람 보스 (나머지 보스는 짐승·강시라 글씨만 떠오른다). 비무 상대·호법 무사도 외친다
local SPEAKERS = { boss_bandit = true, boss_pirate = true, boss_bloodtao = true, boss_demon_left = true, boss_demon_right = true, heavenly_demon = true }

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

D.ARTS = {
	beggars = {
		{ name = "타구봉법", kind = "ring", r = 10, dmg = 1.5, color = rgb(150, 200, 90), anim = "pacheon" },
		{ name = "항룡십팔장", kind = "line", len = 26, w = 8, dmg = 1.9, color = rgb(255, 200, 80), anim = "geomgang" },
		{ name = "봉타쌍견", kind = "fan", n = 2, spread = 50, len = 18, w = 5, dmg = 1.5, color = rgb(130, 220, 110), anim = "pacheon", waves = 2 }, -- 타구봉법: 좌우로 개를 쫓듯 휘두른다
	},
	shaolin = {
		{ name = "나한권", kind = "line", len = 16, w = 6, dash = true, dmg = 1.6, color = rgb(255, 170, 60), anim = "geomgang" },
		{ name = "사자후", kind = "ring", r = 13, dmg = 1.4, color = rgb(255, 215, 110), anim = "gunrim" },
		{ name = "대력금강장", kind = "line", len = 14, w = 11, dmg = 2.1, color = rgb(255, 190, 80), anim = "geomgang", warn = 1.1 }, -- 넓고 짧게 밀어내는 금강의 손바닥
	},
	wudang = {
		{ name = "태극검", kind = "ring", r = 11, dmg = 1.5, color = rgb(200, 220, 255), anim = "pacheon" },
		{ name = "양의검법", kind = "fan", n = 2, spread = 26, len = 22, w = 4, dmg = 1.5, color = rgb(160, 190, 255), anim = "geomgang" },
		{ name = "태극권 사량발천근", kind = "donut", r1 = 4, r2 = 12, dmg = 1.5, color = rgb(230, 240, 255), anim = "pacheon" }, -- 가까이 붙은 힘을 흘려 둘레로 되돌린다
	},
	huashan = {
		{ name = "이십사수매화검법", kind = "rain", n = 6, r = 5, spread = 9, dmg = 1.3, color = rgb(255, 130, 190), anim = "hyeolu" },
		{ name = "암향표", kind = "line", len = 20, w = 5, dash = true, dmg = 1.6, color = rgb(255, 170, 210), anim = "geomgang" },
		{ name = "자하신공", kind = "heal", pct = 0.08, r = 8, dmg = 1.2, color = rgb(210, 120, 255), anim = "sohwan" }, -- 보랏빛 자하기로 내상을 다스린다
	},
	zhongnan = {
		{ name = "천하삼십육검", kind = "fan", n = 3, spread = 22, len = 22, w = 4, dmg = 1.5, color = rgb(150, 170, 230), anim = "geomgang" },
		{ name = "비석낙검", kind = "spot", r = 8, dmg = 1.8, color = rgb(200, 200, 210), anim = "hyeolu" },
		{ name = "선천공", kind = "ring", r = 12, dmg = 1.5, color = rgb(170, 190, 255), anim = "gunrim" }, -- 왕중양의 선천 진기를 둘레로 터뜨린다
	},
	zhuge = {
		{ name = "팔괘진", kind = "rain", n = 8, r = 4.5, spread = 10, dmg = 1.3, color = rgb(230, 230, 160), anim = "hyeolu" },
		{ name = "제갈신노", kind = "line", len = 34, w = 4, dmg = 1.8, color = rgb(240, 240, 220), anim = "geomgang" },
		{ name = "원융연노", kind = "fan", n = 5, spread = 40, len = 30, w = 2.4, dmg = 1.2, color = rgb(250, 240, 180), anim = "geomgang", waves = 2 }, -- 제갈연노: 화살 다섯 대를 잇달아
	},
	emei = {
		{ name = "금정불광", kind = "heal", pct = 0.12, r = 9, dmg = 1.1, color = rgb(255, 230, 150), anim = "sohwan" },
		{ name = "멸절검", kind = "line", len = 22, w = 5, dmg = 1.8, color = rgb(200, 200, 230), anim = "geomgang" },
		{ name = "금정면장", kind = "ring", r = 10, dmg = 1.5, color = rgb(255, 240, 200), anim = "pacheon" }, -- 부드럽게 감싸 치는 아미의 장법
	},
	peng = {
		{ name = "오호단문도", kind = "line", len = 20, w = 9, dmg = 2.1, color = rgb(255, 90, 60), anim = "gunrim" },
		{ name = "혼원벽력도", kind = "ring", r = 12, dmg = 1.7, color = rgb(255, 150, 60), anim = "pacheon" },
		{ name = "맹호하산", kind = "spot", r = 9, leap = true, dmg = 2.0, color = rgb(255, 110, 50), anim = "gunrim" }, -- 오호단문도: 범처럼 뛰어내려 내리찍는다
	},
	qingcheng = {
		{ name = "송풍검법", kind = "line", len = 22, w = 5, dash = true, dmg = 1.6, color = rgb(150, 230, 160), anim = "geomgang" },
		{ name = "최심장", kind = "spot", r = 7, dmg = 2.0, color = rgb(90, 200, 120), anim = "hyeolu" },
		{ name = "회봉탈명검", kind = "fan", n = 3, spread = 36, len = 20, w = 4, dmg = 1.5, color = rgb(170, 240, 180), anim = "geomgang" }, -- 바람을 되감아 세 갈래로 찌른다
	},
	kongtong = {
		{ name = "칠상권", kind = "ring", r = 10, dmg = 2.0, self = 0.04, color = rgb(230, 120, 60), anim = "gunrim" },
		{ name = "붕산권", kind = "line", len = 18, w = 8, dmg = 1.8, color = rgb(210, 150, 90), anim = "geomgang" },
		{ name = "번천인", kind = "spot", r = 9, leap = true, dmg = 1.9, color = rgb(240, 140, 70), anim = "gunrim" }, -- 하늘을 뒤집듯 내리찍는 인장
	},
	namgung = {
		{ name = "창궁무애검법", kind = "fan", n = 3, spread = 30, len = 26, w = 5, dmg = 1.6, color = rgb(120, 170, 255), anim = "geomgang" },
		{ name = "제왕검형", kind = "spot", r = 10, dmg = 1.9, color = rgb(255, 215, 100), anim = "gunrim" },
		{ name = "창궁검강", kind = "line", len = 34, w = 5, dmg = 1.8, color = rgb(150, 190, 255), anim = "geomgang", warn = 1.0 }, -- 하늘빛 검강을 길게 뻗는다
	},
	tang = {
		{ name = "만천화우", kind = "fan", n = 7, spread = 70, len = 26, w = 2.4, dmg = 1.2, color = rgb(120, 255, 140), anim = "geomgang" },
		{ name = "독무진", kind = "rain", n = 5, r = 6, spread = 10, dmg = 1.3, poison = true, color = rgb(90, 220, 90), anim = "hyeolu" },
		{ name = "탈명표", kind = "line", len = 32, w = 2.6, dmg = 1.6, poison = true, color = rgb(160, 255, 120), anim = "geomgang", warn = 0.8 }, -- 소리 없이 날아드는 독 비수
	},
	diancang = {
		{ name = "회풍낙엽검", kind = "line", len = 26, w = 4, dash = true, warn = 0.75, dmg = 1.8, color = rgb(170, 220, 255), anim = "geomgang" },
		{ name = "사일검법", kind = "fan", n = 3, spread = 18, len = 24, w = 3.5, dmg = 1.5, color = rgb(255, 230, 140), anim = "geomgang" },
		{ name = "낙영분광", kind = "rain", n = 6, r = 4, spread = 9, dmg = 1.3, color = rgb(200, 230, 255), anim = "hyeolu" }, -- 흩어지는 빛 그림자 같은 검영
	},
	murong = {
		{ name = "두전성이", kind = "fan", n = 2, spread = 160, len = 22, w = 5, dmg = 1.6, color = rgb(200, 170, 255), anim = "pacheon" },
		{ name = "참합검", kind = "ring", r = 11, dmg = 1.6, color = rgb(170, 140, 230), anim = "pacheon" },
		{ name = "이피지도 환시피신", kind = "line", len = 24, w = 6, dmg = 1.8, color = rgb(220, 190, 255), anim = "geomgang" }, -- 그 사람의 수법을 그 사람에게 되돌려 준다
	},
	kunlun = {
		{ name = "운룡대팔식", kind = "spot", r = 9, leap = true, dmg = 1.9, color = rgb(190, 220, 255), anim = "gunrim" },
		{ name = "곤륜설검", kind = "fan", n = 3, spread = 24, len = 24, w = 4, dmg = 1.6, color = rgb(220, 240, 255), anim = "geomgang" },
		{ name = "설산비룡", kind = "line", len = 26, w = 5, dash = true, dmg = 1.7, color = rgb(200, 230, 255), anim = "geomgang" }, -- 눈보라를 타고 날아드는 돌진
	},
}

---------------------------------------------------------------- 지역 보스 초식 (보스마다 생김새·성격에 맞게, 효과음도 저마다)
D.ARTS.boss_bandit = { -- 산적왕 흑호: 힘으로 밀어붙이는 산적 두목
	{ name = "흑호도약", kind = "spot", r = 10, leap = true, dmg = 1.7, color = rgb(255, 120, 60), skill = "bandit_leap", warn = 1.4 },
	{ name = "대부회전", kind = "ring", r = 12, dmg = 1.4, color = rgb(230, 170, 90), skill = "bandit_spin", warn = 1.3 },
	{ name = "산적돌격", kind = "line", len = 28, w = 8, dash = true, dmg = 1.6, color = rgb(200, 90, 50), skill = "bandit_charge", warn = 1.2 },
}
D.ARTS.boss_tiger = { -- 백호왕: 포효·덮치기·할퀴기
	{ name = "백호포효", kind = "ring", r = 17, dmg = 1.3, color = rgb(230, 240, 255), skill = "tiger_roar", warn = 1.5 },
	{ name = "맹호출림", kind = "spot", r = 9, leap = true, dmg = 1.9, color = rgb(255, 210, 120), skill = "tiger_pounce", warn = 1.1 },
	{ name = "호조난격", kind = "fan", n = 3, spread = 70, len = 20, w = 6, dmg = 1.6, color = rgb(255, 240, 200), skill = "tiger_claw", warn = 0.95, waves = 2 },
}
D.ARTS.boss_pirate = { -- 장강수로채주 철갑룡: 화포·철닻·물결
	{ name = "화포 일제사격", kind = "rain", n = 7, r = 5, spread = 16, dmg = 1.4, color = rgb(255, 150, 60), skill = "pirate_cannon", warn = 1.4, waves = 2, reach = 40 },
	{ name = "철닻 투척", kind = "line", len = 34, w = 5, dmg = 1.9, color = rgb(160, 190, 220), skill = "pirate_anchor", warn = 1.2 },
	{ name = "노도참", kind = "donut", r1 = 6, r2 = 16, dmg = 1.6, color = rgb(90, 170, 255), skill = "pirate_wave", warn = 1.4 },
}
D.ARTS.boss_serpent = { -- 만독사왕: 독액·꼬리·독늪
	{ name = "만독분사", kind = "fan", n = 5, spread = 64, len = 28, w = 4, dmg = 1.3, poison = true, color = rgb(130, 255, 90), skill = "serpent_spit", warn = 1.2 },
	{ name = "독사미", kind = "donut", r1 = 7, r2 = 18, dmg = 1.7, color = rgb(90, 200, 80), skill = "serpent_tail", warn = 1.3 },
	{ name = "독룡늪", kind = "rain", n = 5, r = 7, spread = 14, dmg = 1.2, poison = true, color = rgb(160, 90, 220), skill = "serpent_bog", warn = 1.5, reach = 40 },
}
D.ARTS.boss_bloodtao = { -- 혈운도인: 비검·혈우·팔괘혈진
	{ name = "혈운비검", kind = "fan", n = 5, spread = 44, len = 32, w = 3.4, dmg = 1.5, color = rgb(255, 60, 70), skill = "blood_swords", warn = 1.15 },
	{ name = "혈우", kind = "rain", n = 6, r = 4.5, spread = 13, dmg = 1.2, color = rgb(200, 20, 40), skill = "blood_rain", warn = 1.0, waves = 3, reach = 40 },
	{ name = "팔괘혈진", kind = "ring", r = 15, dmg = 1.8, color = rgb(150, 10, 30), skill = "blood_bagua", warn = 1.6 },
}
D.ARTS.boss_jiangshi = { -- 천년 강시: 도약·시독·원혼
	{ name = "강시도약", kind = "spot", r = 10, leap = true, dmg = 1.8, color = rgb(120, 220, 255), skill = "jiang_leap", warn = 1.3, waves = 2 },
	{ name = "시독무", kind = "ring", r = 13, dmg = 1.2, poison = true, color = rgb(120, 200, 150), skill = "jiang_miasma", warn = 1.4 },
	{ name = "원혼곡", kind = "rain", n = 8, r = 4, spread = 15, dmg = 1.3, color = rgb(170, 220, 255), skill = "jiang_wail", warn = 1.3, reach = 40 },
}
-- 천마의 좌우 호법 (천마신교 총단 결전장)
D.ARTS.boss_demon_left = { -- 좌호법 파천권마: 마공 권법 — 돌진 일권, 권풍, 진각, 뛰어들어 난타
	{ name = "파천일권", kind = "line", len = 30, w = 7, dash = true, dmg = 1.8, color = rgb(255, 70, 50), skill = "fist_dash", warn = 1.05 },
	{ name = "백보마권", kind = "fan", n = 5, spread = 50, len = 26, w = 4, dmg = 1.4, color = rgb(255, 120, 70), skill = "fist_wave", warn = 1.0, waves = 2 },
	{ name = "천마붕산각", kind = "ring", r = 14, dmg = 1.7, color = rgb(200, 40, 40), skill = "fist_quake", warn = 1.4 },
	{ name = "혈수난타", kind = "spot", r = 8, leap = true, dmg = 1.9, color = rgb(255, 40, 60), skill = "fist_leap", warn = 1.2 },
}
D.ARTS.boss_demon_right = { -- 우호법 혈영창마: 창술 — 길게 꿰뚫는 일창, 회전 창막, 창비, 찌르며 돌진
	{ name = "혈영관일창", kind = "line", len = 40, w = 4, dmg = 1.9, color = rgb(255, 50, 80), skill = "spear_thrust", warn = 1.1 },
	{ name = "이화접목창", kind = "donut", r1 = 5, r2 = 15, dmg = 1.6, color = rgb(200, 40, 90), skill = "spear_spin", warn = 1.3 },
	{ name = "만창낙혈", kind = "rain", n = 7, r = 4.5, spread = 14, dmg = 1.3, color = rgb(230, 60, 110), skill = "spear_rain", warn = 1.2, waves = 2, reach = 40 },
	{ name = "돌창섬", kind = "line", len = 26, w = 5, dash = true, dmg = 1.6, color = rgb(255, 110, 140), skill = "spear_charge", warn = 0.9 },
}

function D.has(id)
	return D.ARTS[id] ~= nil and id:sub(1, 5) == "boss_"
end

local RANGE = 60

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
local function groundAt(pos)
	groundParams.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("World") }
	local r = workspace:Raycast(pos + Vector3.new(0, 30, 0), Vector3.new(0, -90, 0), groundParams)
	return r and r.Position.Y or pos.Y
end

local function part(size, cf, color, t)
	local p = Instance.new("Part")
	p.Name = "DuelTelegraph"
	p.Size = size
	p.CFrame = cf
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = t
	p.Parent = workspace
	return p
end

local function disc(center, r, color, t, y)
	local p = part(Vector3.new(0.2, r * 2, r * 2), CFrame.new(center + Vector3.new(0, y or 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, t)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function fillDisc(center, r, color, warn, list)
	table.insert(list, disc(center, r, color, 0.78))
	local inner = disc(center, 0.25, color, 0.5, 0.2)
	table.insert(list, inner)
	TweenService:Create(inner, TweenInfo.new(warn, Enum.EasingStyle.Linear), { Size = Vector3.new(0.25, r * 2, r * 2) }):Play()
end

local function fillRect(origin, dir, len, w, color, warn, list)
	local cf = CFrame.lookAt(origin, origin + dir)
	table.insert(list, part(Vector3.new(w, 0.2, len), cf * CFrame.new(0, 0.15, -len / 2), color, 0.78))
	local inner = part(Vector3.new(w, 0.2, 0.5), cf * CFrame.new(0, 0.2, -0.25), color, 0.5)
	table.insert(list, inner)
	TweenService:Create(inner, TweenInfo.new(warn, Enum.EasingStyle.Linear), {
		Size = Vector3.new(w, 0.2, len),
		CFrame = cf * CFrame.new(0, 0.2, -len / 2),
	}):Play()
end

local function flashDisc(center, r, color, noMob)
	if not noMob then
		CombatFx.mob("disc", { pos = center, r = r, color = color })
	end
	local w = disc(center, 1, color, 0.15, 0.3)
	TweenService:Create(w, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.4, r * 2.2, r * 2.2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(w, 0.5)
end

local function flashRect(origin, dir, len, w, color)
	CombatFx.mob("rect", { pos = origin, dir = dir, len = len, w = w, color = color })
	local cf = CFrame.lookAt(origin, origin + dir)
	local b = part(Vector3.new(w * 0.6, 1.2, len), cf * CFrame.new(0, 1.2, -len / 2), color, 0.1)
	TweenService:Create(b, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(w * 1.1, 0.2, len),
		Transparency = 1,
	}):Play()
	Debris:AddItem(b, 0.4)
end

local function victims(root)
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hum and hrp and hum.Health > 0 and not WorldConfig.isInSafeZone(hrp.Position)
			and (hrp.Position - root.Position).Magnitude <= RANGE then
			table.insert(list, { char = char, hum = hum, root = hrp })
		end
	end
	return list
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- 점 p가 origin에서 dir 쪽으로 len, 폭 w인 띠 안에 있나
local function inRect(p, origin, dir, len, w)
	local off = flat(p - origin)
	local along = off:Dot(dir)
	if along < -1 or along > len + 1 then
		return false
	end
	return (off - dir * along).Magnitude <= w / 2 + 1
end

local function hurt(model, def, art, v, center)
	local dmg = CombatRules.roll(def.attack[1], def.attack[2], def.attack[3]) * art.dmg
	dmg *= (model:GetAttribute("DamageMult") or 1) * (def.dmgMult or 1) -- 약화 스킬 · 정예·레벨 편차
	dmg *= 1 - (v.char:GetAttribute("DamageReduction") or 0)
	dmg = math.max(1, math.floor(dmg))
	v.hum:TakeDamage(dmg)
	CombatRules.showDamage(v.root, tostring(dmg), Color3.fromRGB(255, 90, 90))
	CombatFx.hit({ kind = "player", model = v.char, root = v.root }, center, art.color)
	if art.poison then
		-- 당가 독: 3초 동안 1초마다 조금씩
		task.spawn(function()
			for _ = 1, 3 do
				task.wait(1)
				if v.hum.Health <= 0 or not v.root.Parent then
					return
				end
				local p = math.max(1, math.floor(dmg * 0.15))
				v.hum:TakeDamage(p)
				CombatRules.showDamage(v.root, tostring(p), Color3.fromRGB(120, 230, 110))
			end
		end)
	end
end

local function alive(model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	return model.Parent ~= nil and hum ~= nil and hum.Health > 0 and not model:GetAttribute("Stunned")
end

-- 무공 하나 펼치기 (경고 → warn초 뒤 판정)
local function cast(model, m, root, def, art, target)
	local warn = art.warn or (def.artLevel and def.artLevel >= 18 and 0.95 or 1.15)
	warn *= model:GetAttribute("ArtHaste") or 1 -- 보스가 몰리면(체력 낮을 때) 빨라진다
	local pos = root.Position
	local base = Vector3.new(pos.X, groundAt(pos), pos.Z)
	local tpos = target.pos
	local dir = flat(tpos - pos)
	dir = dir.Magnitude > 0.1 and dir.Unit or flat(root.CFrame.LookVector).Unit
	local tg = Vector3.new(tpos.X, groundAt(tpos), tpos.Z)
	local list = {}
	local spots -- rain
	if art.kind == "ring" or art.kind == "heal" then
		fillDisc(base, art.r, art.color, warn, list)
	elseif art.kind == "donut" then
		fillDisc(base, art.r2, art.color, warn, list)
		-- 안쪽 안전한 곳: 어두운 원 (보스 품으로 파고들면 산다)
		table.insert(list, disc(base, art.r1, Color3.fromRGB(10, 10, 14), 0.25, 0.3))
	elseif art.kind == "line" then
		fillRect(base, dir, art.len, art.w, art.color, warn, list)
	elseif art.kind == "fan" then
		for i = 1, art.n do
			local a = art.n == 1 and 0 or math.rad(-art.spread / 2 + art.spread * (i - 1) / (art.n - 1))
			local d = CFrame.Angles(0, a, 0):VectorToWorldSpace(dir)
			fillRect(base, d, art.len, art.w, art.color, warn, list)
		end
	elseif art.kind == "spot" then
		fillDisc(tg, art.r, art.color, warn, list)
	elseif art.kind == "rain" then
		spots = {}
		for i = 1, art.n do
			local a = (i / art.n) * math.pi * 2 + math.random() * 0.5
			local r = i == 1 and 0 or art.spread * (0.45 + math.random() * 0.55)
			local p = tg + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			p = Vector3.new(p.X, groundAt(p), p.Z)
			spots[i] = p
			fillDisc(p, art.r, art.color, warn, list)
		end
	end

	-- 기합: 무공 이름 + 동작·효과음 신호 (MonsterAnim). 사람 무인은 머리 위 말풍선으로 외치고, 짐승 보스는 떠오르는 글씨
	if def.duel or def.hqGuard or SPEAKERS[model:GetAttribute("MonsterId")] then
		CombatFx.say(model, art.name .. "!", art.color)
	else
		CombatRules.showDamage(root, art.name .. "!", art.color, true)
	end
	model:SetAttribute("WindupTime", warn)
	model:SetAttribute("Windup", (model:GetAttribute("Windup") or 0) + 1)
	model:SetAttribute("SkillName", art.skill or art.anim)
	model:SetAttribute("SkillTime", warn)
	model:SetAttribute("Skill", (model:GetAttribute("Skill") or 0) + 1)
	root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
	CombatFx.mob("charge", { pos = base, color = art.color, t = warn })

	task.delay(warn, function()
		for _, p in ipairs(list) do
			p:Destroy()
		end
		if not alive(model) or not root.Parent then
			return
		end
		model:SetAttribute("Attack", (model:GetAttribute("Attack") or 0) + 1)
		local vs = victims(root)
		local hit = {}
		local function tryHit(v, cond, center)
			if not hit[v] and cond then
				hit[v] = true
				hurt(model, def, art, v, center)
			end
		end
		if art.kind == "donut" then
			flashDisc(base, art.r2, art.color, true)
			CombatFx.mob("donut", { pos = base, r1 = art.r1, r2 = art.r2, color = art.color })
			for _, v in ipairs(vs) do
				local dd = flat(v.root.Position - base).Magnitude
				tryHit(v, dd > art.r1 - 0.5 and dd <= art.r2 + 1, base)
			end
		elseif art.kind == "ring" or art.kind == "heal" then
			flashDisc(base, art.r, art.color)
			for _, v in ipairs(vs) do
				tryHit(v, flat(v.root.Position - base).Magnitude <= art.r + 1, base)
			end
			if art.kind == "heal" then
				local hum = model:FindFirstChildOfClass("Humanoid")
				local add = math.floor(hum.MaxHealth * art.pct)
				hum.Health = math.min(hum.MaxHealth, hum.Health + add)
				CombatFx.mob("heal", { pos = base, r = art.r, color = art.color })
				CombatRules.showDamage(root, "+" .. add, Color3.fromRGB(140, 255, 150))
			end
			if art.self then
				local hum = model:FindFirstChildOfClass("Humanoid")
				hum.Health = math.max(1, hum.Health - hum.MaxHealth * art.self) -- 칠상권: 나를 먼저 다치게 한다
			end
		elseif art.kind == "line" then
			flashRect(base, dir, art.len, art.w, art.color)
			for _, v in ipairs(vs) do
				tryHit(v, inRect(v.root.Position, base, dir, art.len, art.w), base)
			end
			if art.dash then
				local e = base + dir * (art.len - 2)
				local y = groundAt(e) + root.Size.Y / 2
				root.CFrame = CFrame.lookAt(Vector3.new(e.X, y, e.Z), Vector3.new(e.X, y, e.Z) + dir)
				m.goal = nil
			end
		elseif art.kind == "fan" then
			for i = 1, art.n do
				local a = art.n == 1 and 0 or math.rad(-art.spread / 2 + art.spread * (i - 1) / (art.n - 1))
				local d = CFrame.Angles(0, a, 0):VectorToWorldSpace(dir)
				flashRect(base, d, art.len, art.w, art.color)
				for _, v in ipairs(vs) do
					tryHit(v, inRect(v.root.Position, base, d, art.len, art.w), base)
				end
			end
		elseif art.kind == "spot" then
			if art.leap then
				local y = tg.Y + root.Size.Y / 2
				local from = flat(tg - base)
				local back = from.Magnitude > 3 and from.Unit * 3 or Vector3.zero
				local e = tg - back
				root.CFrame = CFrame.lookAt(Vector3.new(e.X, y, e.Z), Vector3.new(tg.X, y, tg.Z) + dir * 0.01)
				m.goal = nil
			end
			flashDisc(tg, art.r, art.color)
			for _, v in ipairs(vs) do
				tryHit(v, flat(v.root.Position - tg).Magnitude <= art.r + 1, tg)
			end
		elseif art.kind == "rain" then
			for i, p in ipairs(spots) do
				task.delay((i - 1) * 0.06, flashDisc, p, art.r, art.color)
				for _, v in ipairs(vs) do
					tryHit(v, flat(v.root.Position - p).Magnitude <= art.r + 0.8, p)
				end
			end
		end
	end)
	return warn
end

-- 지금 노리는 대상의 새 위치 (잇단 초식 waves가 매번 다시 노린다)
local function retarget(root, target)
	local char = target.char
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then
		return { pos = hrp.Position, char = char, player = target.player }
	end
	return target
end

function D.tick(model, m, root, def, target, now)
	if not target then
		return
	end
	local arts = def.sect and D.ARTS[def.sect] or D.ARTS[model:GetAttribute("MonsterId")]
	if not arts then
		return
	end
	-- 대전 호법 무사: 역할마다 문파 초식 가운데 정해진 것만 (artPick)
	if def.artPick then
		def._arts = def._arts or (function()
			local t = {}
			for _, i in ipairs(def.artPick) do
				table.insert(t, arts[i])
			end
			return t
		end)()
		arts = def._arts
	end
	if not m.nextArt then
		m.nextArt = now + (def.boss and 3.5 or 2.5) + math.random() * 1.5
		return
	end
	if now < m.nextArt or (m.windupUntil and now < m.windupUntil) then
		return
	end
	local dist = flat(target.pos - root.Position).Magnitude
	-- 보스는 셋 중 무작위 (같은 초식 두 번 연달아는 안 쓴다), 비무 상대는 번갈아
	local idx
	if def.boss then
		idx = math.random(1, #arts)
		if idx == m.artIndex then
			idx = idx % #arts + 1
		end
	else
		idx = (m.artIndex or math.random(0, 1)) % #arts + 1
	end
	local art = arts[idx]
	if dist > (art.reach or 30) then
		return
	end
	m.artIndex = idx
	local warn = cast(model, m, root, def, art, target)
	local total = warn
	for w = 2, art.waves or 1 do
		local delay = (w - 1) * (warn + 0.35)
		total = delay + warn
		task.delay(delay, function()
			if model.Parent and alive(model) then
				cast(model, m, root, def, art, retarget(root, target))
			end
		end)
	end
	m.windupUntil = now + total + 0.35
	m.nextArt = now + total + (def.boss and 3.5 or 4.5) + math.random() * 2
end

return D
