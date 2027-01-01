-- ModuleScript | 위치: ServerScriptService > ArmorLooks
-- 장착한 방어구·장신구의 외형을 캐릭터에 붙인다 (GameServer.applyVisuals가 부른다).
-- 아이템마다 look 값(ItemData)으로 모양이 정해진다. look이 없으면 칸별 기본 모양.
--   투구  : cap(가죽 두건모) / iron(철 투구: 챙·코가리개·목가리개) / crest(명광 투구: 금 날개 + 붉은 술) / xuan(현철 투구: 두 뿔 + 붉은 갈기)
--   갑옷  : vest(가죽 조끼 + 어깨끈) / lamellar(찰갑: 비늘 판 네 줄 + 겹 견갑) / mingguang(명광개: 가슴 거울 둘 + 큰 견갑 + 허리 갑편) / xuan(현철 명광개: 붉은 끈 비늘 + 용 문양)
--   망토  : short(짧은 망토) / long(긴 피풍의 + 목깃) / crane(학창의: 흰 바탕 검은 테 + 양옆 날개 자락) / silkworm(천잠사: 금실 단 + 비단 끈)
--   방패  : round(나무 원방패) / kite(철 방패) / turtle(귀갑 방패: 육각 등딱지 무늬) / xuan(현철 귀갑순: 금테 + 붉은 마안)  ← 검사·문주
--   보조  : quiver(궁수 화살통, 등) / gourd·mirror·seal(도사 호리병·팔괘경·태극 법인, 허리) / flute·bells(악사 피리·금방울, 허리)
--   벨트  : leather(버클) / silk(매듭 + 늘어진 끈) / gold(금 띠판 + 옥 패물)
--   신발  : low(가죽 신) / war(전투화: 정강이 철판) / cloud(운리화: 들린 코 + 구름 테)
--   목걸이: bead(구리 구슬) / chain(은 사슬 + 펜던트) / bi(옥 벽)
-- 강화 수치가 높으면 빛이 난다: +5 은은한 불티, +8 이상 금빛 불티.

local ArmorLooks = {}

-- AI로 만든 3D 메시 (ReplicatedStorage.GearMeshes, 2026-12-27): 투구·견갑·방패는 메시로, 몸판·망토·벨트·신발은 파트로.
--   메시가 없으면(폴더가 빠졌을 때) 예전처럼 파트로만 만든다
local GearMeshes = game:GetService("ReplicatedStorage"):FindFirstChild("GearMeshes")
-- look → 메시 이름 · 맞춤 (w = 몸 부위 폭에 대한 메시 폭 배율, y = 부위 높이에 대한 세로 위치)
-- z: 메시 깊이(앞뒤)가 머리 깊이의 몇 배는 되게 (폭만 맞추면 깃털·뿔까지 든 테두리 상자 탓에 투구 몸통이 작아져
--    뒤통수가 투구 밖으로 튀어나왔다, 2026-12-31). 폭·깊이 가운데 큰 배율로 키운다
local HELM_MESH = {
	cap = { "helm_cap", w = 1.42, y = -0.26, z = 1.32 },
	iron = { "helm_iron", w = 1.34, y = -0.47, z = 1.78, dz = 0.06 },
	crest = { "helm_crest", w = 1.3, y = -0.3, z = 1.62 },
	xuan = { "helm_xuan", w = 1.5, y = -0.45, z = 2.15 },
	demon = { "helm_demon", w = 1.6, y = -0.35, z = 1.72 },
}
-- 몸판(흉갑): 메시 하나가 몸통을 감싼다 (명광개·천마 혈갑은 허리 아래 갑편까지)
local CHEST_MESH = { vest = "chest_vest", lamellar = "chest_lamellar", mingguang = "chest_ming", xuan = "chest_xuan", demon = "chest_demon" }
-- 흉갑 맞춤 배율 (폭, 세로, 두께): 메시마다 실제 몸판이 상자보다 좁아 Studio에서 입혀 보며 맞췄다
local CHEST_FIT = {
	chest_vest = Vector3.new(1.35, 1.15, 1.2),
	chest_lamellar = Vector3.new(1.5, 1.15, 1.2),
	chest_ming = Vector3.new(1.6, 1.25, 1.35),
	chest_xuan = Vector3.new(1.6, 1.0, 1.4),
	chest_demon = Vector3.new(1.85, 1.3, 1.45),
}
local PAD_MESH = { vest = "pad_leather", lamellar = "pad_iron", mingguang = "pad_ming", xuan = "pad_xuan", demon = "pad_demon" }
local PAD_W = { vest = 1.2, lamellar = 1.35, mingguang = 1.5, xuan = 1.5, demon = 1.6 } -- 팔 폭 배율
local SHIELD_MESH = { round = { "shield_round", 2.0 }, kite = { "shield_kite", 2.4 }, turtle = { "shield_turtle", 2.3 }, xuan = { "shield_xuan", 2.5 }, demon = { "shield_demon", 2.7 } } -- (이름, 높이)
-- 메시로 대신하는 파트 이름 (갑옷의 어깨 부분)
local PAD_PARTS = { Pauldron = true, ShoulderPad = true }
-- 문파 신물 갑옷·투구 (look = "sect_<문파>"): 메시 이름은 chest_sect_<문파> / helm_sect_<문파>, 견갑은 문파 색에 맞는 것을 빌려 쓴다
local SECT_PAD = {
	sect_shaolin = "pad_ming", sect_wudang = "pad_iron", sect_huashan = "pad_iron", sect_emei = "pad_ming", sect_kunlun = "pad_iron",
	sect_kongtong = "pad_leather", sect_qingcheng = "pad_leather", sect_diancang = "pad_ming", sect_zhongnan = "pad_xuan",
	sect_tang = "pad_xuan", sect_namgung = "pad_iron", sect_murong = "pad_iron", sect_peng = "pad_demon", sect_zhuge = "pad_leather",
}
for look, pad in pairs(SECT_PAD) do
	PAD_MESH[look] = pad
	PAD_W[look] = 1.45
end
for _, sect in ipairs({ "shaolin", "wudang", "huashan", "emei", "kunlun", "kongtong", "qingcheng", "diancang", "zhongnan", "beggars", "tang", "namgung", "murong", "peng", "zhuge" }) do
	-- 투구: 새로 뽑은 고품질 메시(helm_sect_*, 2026-12-31)를 SECT_HELM_FIT로 머리에 맞춘다 (없으면 파트 관 SECT_HELM)
	CHEST_MESH["sect_" .. sect] = "chest_sect_" .. sect
	CHEST_FIT["chest_sect_" .. sect] = Vector3.new(2.15, 1.24, 1.65)
end
-- 문파 투구 메시 맞춤 (2026-12-31): { 폭 배율(머리 폭 대비), 중심 위치(머리 크기 배율 X·Y·Z), 앞뒤 기울기(라디안) }
--   기본 머리에 씌워 앞·뒤·옆에서 머리가 비치지 않는지 하나씩 확인한 값 (+Z는 뒤통수 쪽)
local SECT_HELM_FIT = {
	shaolin = { 0.8257, Vector3.new(0, 0.572, 0) },
	wudang = { 0.9123, Vector3.new(0, 0.673, 0.155) },
	huashan = { 0.9012, Vector3.new(0, 0.62, 0.1) },
	emei = { 0.9164, Vector3.new(0, 0.678, 0) },
	kunlun = { 0.9306, Vector3.new(0, 0.695, 0.241) },
	kongtong = { 0.7465, Vector3.new(0, 0.478, 0) },
	qingcheng = { 0.8185, Vector3.new(0, 0.563, 0) },
	diancang = { 0.7757, Vector3.new(0, 0.62, 0.1) },
	zhongnan = { 0.8226, Vector3.new(0, 0.568, 0) },
	beggars = { 0.8648, Vector3.new(0, 0.618, 0) },
	tang = { 1.3515, Vector3.new(0, 0.609, 0.103), -0.08 },
	namgung = { 0.8649, Vector3.new(0, 0.596, 0.138) },
	murong = { 0.9036, Vector3.new(0, 0.62, 0.1) },
	peng = { 0.9563, Vector3.new(0, 0.74, 0.12) },
	zhuge = { 1.0285, Vector3.new(0, 0.68, 0.16), -0.22 },
}
-- 문파 갑옷 견갑 메시 (pad_sect_*, 2026-12-31): 옷 이미지 위 양어깨에 얹는다. { 폭(팔 폭 배율), 가로 위치(몸통 끝에서 팔 폭 배율), 높이(어깨선에서 팔 폭 배율) }
--   메시 꼭짓점을 읽어 어깨 위에 놓인 부분의 아래쪽 40%가 어깨선에 닿게 높이를 정했고(떠 보이지 않게), 머리와 닿지 않게 안쪽을 띄웠다.
--   견갑 모양이 문파마다 제각각이라 뜨거나 엉뚱하게 서던 8개 문파는 무당 견갑 모양에 문파 색만 새로 입혔다.
local SECT_PAD_FIT = {
	shaolin = { 1.6, 0.447, -0.032 },
	wudang = { 1.6, 0.448, -0.225 },
	huashan = { 1.6, 0.448, -0.239 },
	emei = { 1.6, 0.42, -0.017 },
	kunlun = { 1.6, 0.441, -0.098 },
	kongtong = { 1.6, 0.448, -0.239 },
	qingcheng = { 1.6, 0.448, -0.239 },
	diancang = { 1.6, 0.448, -0.239 },
	zhongnan = { 1.6, 0.448, -0.239 },
	beggars = { 1.6, 0.448, -0.239 },
	tang = { 1.6, 0.448, -0.198 },
	namgung = { 1.6, 0.448, -0.239 },
	murong = { 1.6, 0.448, -0.239 },
	peng = { 1.6, 0.448, -0.239 },
	zhuge = { 1.6, 0.42, 0.012 },
}
-- 갑옷 옷 이미지 (2026-12-27): 갑옷을 입으면 로블록스 셔츠·바지 템플릿으로 몸에 그린다 (tools/clothing/gen.py로 그려 올린 이미지)
--   몸을 부풀리던 흉갑 메시·직업 도포 파트 대신 쓴다. 투구·견갑·방패는 작은 3D 장식으로 남긴다
local CLOTH = {
	vest = { 71672183661633, 71723668278003 },
	lamellar = { 99344182384962, 104037793484409 },
	mingguang = { 108328256268217, 111295976824242 },
	xuan = { 132875920609479, 76091451238897 },
	demon = { 123755601703228, 75624709843018 },
	sect_shaolin = { 90089080804394, 123345553032647 },
	sect_wudang = { 126245683389943, 123680631271853 },
	sect_huashan = { 111548588309877, 77030076114646 },
	sect_emei = { 77339705624857, 74261194639679 },
	sect_kunlun = { 91213702164630, 137485154406789 },
	sect_kongtong = { 111260684158499, 94869532943675 },
	sect_qingcheng = { 89713084977782, 76376771389363 },
	sect_diancang = { 114312253108671, 103170560446004 },
	sect_zhongnan = { 110654764541932, 75997803665589 },
	sect_beggars = { 98686560749533, 83173749007888 },
	sect_tang = { 78616336958373, 80276632113873 },
	sect_namgung = { 104677346248631, 97064155644424 },
	sect_murong = { 139364438660623, 91335205982738 },
	sect_peng = { 75770551463045, 90401728384080 },
	sect_zhuge = { 101989234342564, 92084370011780 },
}
-- 갑옷을 입으면 치우는 직업 복식(Costumes)의 몸 파트 (머리 장식은 투구가 따로 치운다)
local BODY_COSTUME = { Robe = true, Pants = true, Sleeve = true, Collar = true, InnerCollar = true, Sash = true, SashTail = true, RobeSkirt = true, RobeHem = true, Legging = true, Cuff = true, Bracer = true }
-- 몸에 덧그리는 무늬(Decal) (tools/clothing/overlays.py): *_tint는 아이템 색으로 물들이고 *_fix는 제 색 그대로
--   벨트·신발·목걸이는 3D 파트 대신 몸 부위 면에 그린다 (R15). 망토는 얇은 천 한 장 + 뒷면 무늬
local OV = {
	belt_band_tint = 86950967717144,
	belt_gold_fix = 123332969629212,
	belt_leather_fix = 86397328648290,
	belt_silk_fix = 73941739379315,
	boot_cloud_fix = 134744960171367,
	boot_cloudtoe_fix = 81300988879766,
	boot_foot_tint = 93262587846359,
	boot_low_fix = 75549621950294,
	boot_shaft_tint = 131251168540135,
	boot_war_fix = 121377448994899,
	cape_crane = 75224267875493,
	cape_long = 83002392394798,
	cape_short = 72108955599495,
	cape_silkworm = 136254946222224,
	neck_bead_fix = 129505513689829,
	neck_bead_tint = 93518519620411,
	neck_bi_fix = 124038333447264,
	neck_bi_tint = 86559858268472,
	neck_chain_fix = 88652410459850,
	neck_chain_tint = 130476640321488,
}
-- 직업 복식(Costumes)의 머리 장식 이름 (투구를 쓰면 치운다)
local HEAD_COSTUME = { HeadBand = true, BandTail = true, TaoistCap = true, TaoistCapTop = true, Douli = true, DouliTip = true, Crown = true, CrownGem = true, HairPin = true, Topknot = true }

local Mat = Enum.Material
local METAL, FAB, LEATHER, WOOD, SM, NEON = Mat.Metal, Mat.Fabric, Mat.Leather, Mat.Wood, Mat.SmoothPlastic, Mat.Neon
local CYL = Enum.PartType.Cylinder
local BALL = Enum.PartType.Ball

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local function shade(c, k)
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end
local GOLD = rgb(222, 178, 72)
local RED = rgb(176, 36, 32)
local JADE = rgb(96, 196, 140)
local IRON = rgb(118, 122, 132)
local BLACK = rgb(28, 24, 22)

-- ctx: { folder, r15, F = function(part) → 몸 기준 CFrame, head, torso, waist, lHand, feet = {}, legs = {}, ts, ws, hs, ls, handY }
-- items[slot] = { def = ItemData 정의, enhance = 강화 수치 }
function ArmorLooks.apply(ctx, items)
	local folder = ctx.folder
	local made = {} -- [slot] = { 파트들 } (강화 빛을 붙일 때 쓴다)

	local skip = {} -- [slot] = { 이름 = true }: 메시가 대신하는 파트는 만들지 않는다
	-- 지난번에 몸 부위에 그린 무늬를 지운다 (EquipVisuals 폴더 밖이라 따로 치운다)
	local charModel = ctx.torso and ctx.torso.Parent
	if charModel then
		for _, d in ipairs(charModel:GetDescendants()) do
			if d:IsA("Decal") and d.Name == "LCGearDecal" then
				d:Destroy()
			end
		end
	end
	-- 몸 부위 면에 무늬 붙이기 (faces: Enum.NormalId 목록)
	local function decal(body, faces, key, color, z)
		if not body or not OV[key] then
			return
		end
		for _, face in ipairs(faces) do
			local d = Instance.new("Decal")
			d.Name = "LCGearDecal"
			d.Texture = "rbxassetid://" .. OV[key]
			d.Face = face
			d.ZIndex = z or 1
			if color then
				d.Color3 = color
			end
			d.Parent = body
		end
	end
	local N = Enum.NormalId
	local SIDES = { N.Front, N.Back, N.Left, N.Right }
	local function add(slot, body, name, size, cf, color, mat, shape)
		if not body or (skip[slot] and skip[slot][name]) then
			return nil
		end
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = mat or SM
		if shape then
			p.Shape = shape
		end
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Massless = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.CFrame = ctx.F(body) * cf
		p.Parent = folder
		local w = Instance.new("WeldConstraint")
		w.Part0 = body
		w.Part1 = p
		w.Parent = p
		made[slot] = made[slot] or {}
		table.insert(made[slot], p)
		return p
	end

	-- 메시 붙이기: GearMeshes[key]의 파트들을 한 덩어리로 키워(fitAxis 방향 길이 = fitLen) cf 위치(몸 부위 기준)에 둔다
	--   rot: 메시 회전 (메시 앞면은 -Z). 반환: 붙인 높이(세로 길이)
	local function addMesh(slot, body, key, fitAxis, fitLen, cf, rot)
		local src = GearMeshes and GearMeshes:FindFirstChild(key)
		if not body or not src then
			return nil
		end
		local bcf, bsz = src:GetBoundingBox()
		-- fitAxis == "V": fitLen은 축마다 배율 (Vector3, 몸통에 맞춰 늘이고 줄인다)
		local k = fitAxis == "V" and fitLen or fitLen / math.max(0.05, fitAxis == "Y" and bsz.Y or fitAxis == "Z" and bsz.Z or bsz.X)
		local place = ctx.F(body) * cf * (rot or CFrame.identity)
		for _, sp in ipairs(src:GetChildren()) do
			if sp:IsA("BasePart") then
				local p = sp:Clone()
				p.Anchored = false
				p.Massless = true
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.CastShadow = false
				p.Size = sp.Size * k
				local rel = bcf:ToObjectSpace(sp.CFrame)
				p.CFrame = place * CFrame.new(rel.Position * k) * (rel - rel.Position)
				if fitAxis == "V" then
					p.Size = sp.Size * k -- (메시 파트는 모두 축이 맞춰져 있다: GearMeshes는 회전 없이 저장)
				end
				p.Parent = folder
				local w = Instance.new("WeldConstraint")
				w.Part0 = body
				w.Part1 = p
				w.Parent = p
				made[slot] = made[slot] or {}
				table.insert(made[slot], p)
			end
		end
		return bsz * k
	end

	local ts, ws, hs = ctx.ts, ctx.ws, ctx.hs
	local torso, waist, head = ctx.torso, ctx.waist, ctx.head
	-- 몸 겉면 (도포는 옷 이미지라 몸에 바로 붙는다; R6은 도포 파트 두께만큼 띄운다)
	local front = -(ts.Z / 2 + (ctx.r15 and 0.06 or 0.14))
	local back = ts.Z / 2 + (ctx.r15 and 0.06 or 0.14)
	-- 서로 뚫고 지나가지 않게: 망토를 두르면 등에는 아무것도 달지 않는다(망토가 펄럭이며 지나간다).
	--   허리 양옆은 한 자리에 하나씩 (보조 칸 물건이 먼저, 문파 장식은 빈 쪽으로)
	local hasCape = items.cloak ~= nil and ctx.r15 == true
	local hipTaken = { [1] = false, [-1] = false }
	do
		local off = items.shield and items.shield.def.look
		if off == "gourd" or off == "bells" or (off == "quiver" and hasCape) then
			hipTaken[1] = true
		end
		if off == "mirror" or off == "seal" or (off == "flute" and hasCape) then
			hipTaken[-1] = true
		end
	end
	-- 허리 한쪽 자리 받기: 원하는 쪽이 찼으면 반대쪽, 둘 다 찼으면 nil. (자리 CFrame, 방향 ±1)
	local function hip(pref)
		local s = pref
		if hipTaken[s] then
			s = -s
			if hipTaken[s] then
				return nil, 0
			end
		end
		hipTaken[s] = true
		return CFrame.new(s * (ws.X / 2 + 0.08), -0.05, -0.05), s
	end

	---------------------------------------------------------------- 문파 신물 의상 장식
	-- 옷 이미지(문파 갑옷) 위에 문파마다 다른 상징물을 하나둘 단다 (개성: 염주·불진·쌍검·호리병·범가죽 …)
	local function buildSectOutfit(sect, c)
		local R = math.rad
		local char = torso and torso.Parent
		local function O(name, body, size, cf, color, mat, shape)
			if hasCape and (body == torso or body == waist) and cf.Position.Z > (body == torso and ts.Z or ws.Z) * 0.3 then
				return nil -- 망토 안쪽(등)에 묻히거나 뚫고 나오므로 달지 않는다
			end
			return add("armor", body, name, size, cf, color, mat or FAB, shape)
		end
		-- 어깨에서 반대쪽 허리로 가로지르는 줄 위의 점 (t: 0 = 왼 어깨, 1 = 오른 옆구리), z = 앞/뒤
		local function diag(t, z)
			return CFrame.new(-ts.X * 0.38 + t * ts.X * 0.76, ts.Y * 0.42 - t * ts.Y * 0.88, z)
		end
		local function sash(col, z, w)
			O("Sash", torso, Vector3.new(w or 0.24, ts.Y * 1.25, 0.05), CFrame.new(0, -ts.Y * 0.02, z) * CFrame.Angles(0, 0, R(41)), col)
		end
		if sect == "shaolin" then
			-- 큰 나무 염주를 어깨에 걸쳐 가슴을 가로지른다 + 붉은 술 달린 큰 알
			for k = 0, 10 do
				O("Bead", torso, Vector3.new(0.22, 0.22, 0.22), diag(k / 10, front - 0.06), rgb(120, 72, 40), WOOD, BALL)
			end
			for k = 0, 10 do
				O("Bead", torso, Vector3.new(0.2, 0.2, 0.2), diag(k / 10, back + 0.06), rgb(120, 72, 40), WOOD, BALL)
			end
			O("BigBead", torso, Vector3.new(0.32, 0.32, 0.32), diag(0.55, front - 0.1), rgb(170, 40, 30), WOOD, BALL)
			O("Tassel", torso, Vector3.new(0.1, 0.42, 0.06), diag(0.55, front - 0.1) * CFrame.new(0, -0.32, 0), RED)
		elseif sect == "wudang" then
			-- 등에 비스듬히 멘 불진(拂塵: 나무 자루 + 흰 말총) + 허리 앞 태극 옥패
			O("WhiskHandle", torso, Vector3.new(0.09, 1.3, 0.09), CFrame.new(0.15, 0.1, back + 0.06) * CFrame.Angles(0, 0, R(-28)), rgb(110, 70, 40), WOOD)
			O("WhiskTop", torso, Vector3.new(0.14, 0.14, 0.14), CFrame.new(0.15, 0.1, back + 0.06) * CFrame.Angles(0, 0, R(-28)) * CFrame.new(0, 0.66, 0), GOLD, METAL, BALL)
			O("WhiskHair", torso, Vector3.new(0.3, 0.8, 0.24), CFrame.new(0.15, 0.1, back + 0.08) * CFrame.Angles(0, 0, R(-28)) * CFrame.new(0, 1.05, 0), rgb(245, 245, 240))
			local disc = CFrame.new(-0.25, -0.35, -(ws.Z / 2 + 0.08)) * CFrame.Angles(0, R(90), 0)
			O("TaijiCord", waist, Vector3.new(0.05, 0.36, 0.04), CFrame.new(-0.25, -0.05, -(ws.Z / 2 + 0.06)), RED)
			O("TaijiPlate", waist, Vector3.new(0.05, 0.36, 0.36), disc, rgb(240, 240, 232), Mat.Glass, CYL)
			O("TaijiJade", waist, Vector3.new(0.06, 0.16, 0.16), disc * CFrame.new(-0.01, 0, 0), JADE, NEON, CYL)
		elseif sect == "huashan" then
			-- 분홍 비단 띠를 어깨에 두르고 매화 세 송이 + 허리 뒤로 늘어진 띠 자락
			sash(rgb(236, 150, 180), front - 0.04)
			for _, t in ipairs({ 0.2, 0.5, 0.8 }) do
				local at = diag(t, front - 0.09)
				for k = 0, 4 do
					local a = k / 5 * math.pi * 2
					O("Petal", torso, Vector3.new(0.12, 0.12, 0.06), at * CFrame.new(math.cos(a) * 0.1, math.sin(a) * 0.1, 0), rgb(255, 190, 215), SM, BALL)
				end
				O("FlowerHeart", torso, Vector3.new(0.08, 0.08, 0.06), at * CFrame.new(0, 0, -0.03), rgb(255, 220, 100), NEON, BALL)
			end
			for _, sx in ipairs({ -1, 1 }) do
				O("SashTail", waist, Vector3.new(0.16, 1.0, 0.04), CFrame.new(sx * 0.15, -0.5, ws.Z / 2 + 0.08) * CFrame.Angles(R(8), 0, R(sx * 5)), rgb(236, 150, 180))
			end
		elseif sect == "emei" then
			-- 흰 어깨걸이(숄) + 목에 건 흰 옥 염주 (U자)
			for _, sx in ipairs({ -1, 1 }) do
				O("Shawl", torso, Vector3.new(ts.X * 0.42, 0.14, ts.Z + 0.24), CFrame.new(sx * ts.X * 0.3, ts.Y / 2 + 0.02, 0) * CFrame.Angles(0, 0, R(sx * -14)), rgb(246, 242, 232))
				O("ShawlDrape", torso, Vector3.new(ts.X * 0.3, ts.Y * 0.55, 0.06), CFrame.new(sx * ts.X * 0.24, ts.Y * 0.2, front - 0.02), rgb(246, 242, 232))
			end
			for k = 0, 8 do
				local a = R(-70 + k * 17.5)
				O("JadeBead", torso, Vector3.new(0.13, 0.13, 0.13), CFrame.new(math.sin(a) * ts.X * 0.24, ts.Y * 0.32 - math.cos(a) * ts.Y * 0.3, front - 0.1), rgb(220, 250, 235), Mat.Glass, BALL)
			end
			O("LotusBead", torso, Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, ts.Y * 0.0, front - 0.12), rgb(255, 180, 205), NEON, BALL)
		elseif sect == "kunlun" then
			-- 흰 털 어깨 망토(목둘레 털) + 등에 짧은 흰 털 자락 + 얼음빛 걸쇠
			O("FurCollar", torso, Vector3.new(ts.X * 0.95, 0.36, ts.Z + 0.36), CFrame.new(0, ts.Y / 2 + 0.06, 0.02), rgb(246, 248, 252))
			for _, sx in ipairs({ -1, 1 }) do
				O("FurShoulder", torso, Vector3.new(ts.X * 0.36, 0.3, ts.Z + 0.3), CFrame.new(sx * ts.X * 0.42, ts.Y / 2 - 0.04, 0.02) * CFrame.Angles(0, 0, R(sx * -18)), rgb(240, 244, 250))
			end
			O("FurBack", torso, Vector3.new(ts.X * 0.8, ts.Y * 0.6, 0.12), CFrame.new(0, ts.Y * 0.15, back + 0.04), rgb(240, 244, 250))
			O("IceClasp", torso, Vector3.new(0.22, 0.22, 0.08), CFrame.new(0, ts.Y * 0.38, front - 0.12) * CFrame.Angles(0, 0, R(45)), rgb(150, 225, 255), NEON)
		elseif sect == "kongtong" then
			-- 주먹 쓰는 권사: 팔뚝에 감은 붕대 + 허리 매듭과 늘어진 끈
			for _, nm in ipairs({ "LeftLowerArm", "RightLowerArm" }) do
				local arm = char and char:FindFirstChild(nm)
				if arm then
					local as = arm.Size
					for k = 0, 3 do
						-- 손목은 팔찌 자리라 그 위 팔뚝에만 감는다
						O("Wrap", arm, Vector3.new(as.X + 0.06, 0.1, as.Z + 0.06), CFrame.new(0, -as.Y * 0.12 + k * as.Y * 0.16, 0) * CFrame.Angles(0, 0, R((k % 2 == 0 and 6 or -6))), rgb(236, 226, 206))
					end
				end
			end
			O("Knot", waist, Vector3.new(0.3, 0.26, 0.16), CFrame.new(0.35, 0, -(ws.Z / 2 + 0.07)), c)
			for _, dx in ipairs({ 0.28, 0.42 }) do
				O("KnotTail", waist, Vector3.new(0.13, 0.9, 0.04), CFrame.new(dx, -0.55, -(ws.Z / 2 + 0.08)) * CFrame.Angles(0, 0, R(dx * 18)), c)
			end
		elseif sect == "qingcheng" then
			-- 솔잎빛 허리끈 + 옆구리에 찬 죽간(대나무 두루마리)과 대나무 피리
			local hr = hip(1)
			if hr then
				O("Scroll", waist, Vector3.new(0.5, 0.18, 0.18), hr * CFrame.new(0, -0.25, 0) * CFrame.Angles(0, R(90), R(80)), rgb(196, 176, 110), WOOD, CYL)
				for k = -1, 1 do
					O("ScrollTie", waist, Vector3.new(0.05, 0.2, 0.2), hr * CFrame.new(0, -0.25 + k * 0.16, 0), rgb(60, 120, 70), FAB, CYL)
				end
			end
			O("Flute", torso, Vector3.new(1.2, 0.1, 0.1), CFrame.new(0, 0, back + 0.08) * CFrame.Angles(0, 0, R(30)), rgb(140, 170, 90), WOOD, CYL)
			local hl = hip(-1)
			if hl then
				O("PineTassel", waist, Vector3.new(0.1, 0.5, 0.05), hl * CFrame.new(0, -0.3, 0), rgb(60, 120, 70))
			end
		elseif sect == "diancang" then
			-- 양 어깨의 금빛 태양 견장(빛나는 해) + 햇살 테
			for _, sx in ipairs({ -1, 1 }) do
				local at = CFrame.new(sx * (ts.X / 2 + 0.05), ts.Y / 2 - 0.15, 0) * CFrame.Angles(0, 0, R(sx * -60))
				O("SunPlate", torso, Vector3.new(0.08, 0.6, 0.6), at * CFrame.Angles(0, 0, R(90)) * CFrame.Angles(0, 0, 0), GOLD, METAL, CYL)
				O("SunCore", torso, Vector3.new(0.1, 0.3, 0.3), at * CFrame.new(0, 0.02, 0) * CFrame.Angles(0, 0, R(90)), rgb(255, 150, 40), NEON, CYL)
			end
			sash(GOLD, front - 0.04, 0.14)
		elseif sect == "zhongnan" then
			-- 등에 엇갈려 멘 검집 둘 (검은 칼집, 은 손잡이)
			for _, sx in ipairs({ -1, 1 }) do
				local cf = CFrame.new(0, 0, back + 0.12) * CFrame.Angles(0, 0, R(sx * 32))
				O("Scabbard", torso, Vector3.new(0.16, 2.0, 0.1), cf * CFrame.new(0, -0.15, 0), rgb(30, 30, 38), METAL)
				O("ScabbardTip", torso, Vector3.new(0.18, 0.14, 0.12), cf * CFrame.new(0, -1.15, 0), rgb(200, 205, 215), METAL)
				O("Hilt", torso, Vector3.new(0.08, 0.5, 0.08), cf * CFrame.new(0, 1.1, 0), rgb(200, 205, 215), METAL)
				O("Guard", torso, Vector3.new(0.34, 0.06, 0.12), cf * CFrame.new(0, 0.85, 0), rgb(200, 205, 215), METAL)
			end
		elseif sect == "beggars" then
			-- 허리에 찬 호리병(붉은 끈) + 옷에 덧댄 기운 천 조각들
			local hg, s = hip(1)
			if hg then
				local g = hg * CFrame.new(s * 0.05, -0.35, 0)
				O("GourdBottom", waist, Vector3.new(0.46, 0.46, 0.46), g, rgb(196, 150, 70), WOOD, BALL)
				O("GourdTop", waist, Vector3.new(0.3, 0.3, 0.3), g * CFrame.new(0, 0.34, 0), rgb(196, 150, 70), WOOD, BALL)
				O("GourdCord", waist, Vector3.new(0.34, 0.06, 0.34), g * CFrame.new(0, 0.22, 0), RED)
			end
			O("Patch", torso, Vector3.new(0.4, 0.36, 0.04), CFrame.new(-ts.X * 0.22, ts.Y * 0.1, front - 0.02) * CFrame.Angles(0, 0, R(8)), rgb(150, 120, 70))
			O("Patch", torso, Vector3.new(0.3, 0.3, 0.04), CFrame.new(ts.X * 0.26, -ts.Y * 0.22, front - 0.02) * CFrame.Angles(0, 0, R(-12)), rgb(90, 120, 80))
			O("Patch", torso, Vector3.new(0.34, 0.3, 0.04), CFrame.new(ts.X * 0.15, ts.Y * 0.2, back + 0.02), rgb(130, 100, 60))
		elseif sect == "tang" then
			-- 가슴을 가로지르는 암기 띠(은 비수 여럿) + 허리 독주머니(녹색 빛)
			sash(rgb(50, 30, 60), front - 0.04, 0.2)
			for k = 1, 5 do
				local at = diag(k / 6, front - 0.1)
				O("Dart", torso, Vector3.new(0.06, 0.34, 0.04), at * CFrame.Angles(0, 0, R(41)), rgb(210, 215, 225), METAL)
				O("DartTip", torso, Vector3.new(0.05, 0.08, 0.05), at * CFrame.Angles(0, 0, R(41)) * CFrame.new(0, 0.2, 0), rgb(90, 255, 120), NEON)
			end
			local hl = hip(-1)
			if hl then
				O("PoisonPouch", waist, Vector3.new(0.34, 0.4, 0.24), hl * CFrame.new(0, -0.3, 0), shade(c, 0.8), LEATHER)
				O("PoisonVial", waist, Vector3.new(0.12, 0.2, 0.12), hl * CFrame.new(0, -0.05, -0.05), rgb(90, 255, 120), NEON)
			end
		elseif sect == "namgung" then
			-- 푸른 비단 띠 + 왼가슴의 금빛 검 문장 + 등의 푸른 휘장
			sash(rgb(60, 110, 190), front - 0.04)
			local em = CFrame.new(-ts.X * 0.22, ts.Y * 0.18, front - 0.1)
			O("CrestBlade", torso, Vector3.new(0.07, 0.5, 0.04), em, GOLD, METAL)
			O("CrestGuard", torso, Vector3.new(0.24, 0.05, 0.04), em * CFrame.new(0, -0.12, 0), GOLD, METAL)
			O("Banner", torso, Vector3.new(ts.X * 0.5, ts.Y * 0.9, 0.05), CFrame.new(0, -ts.Y * 0.1, back + 0.04), rgb(60, 110, 190))
			O("BannerTrim", torso, Vector3.new(ts.X * 0.52, 0.08, 0.06), CFrame.new(0, -ts.Y * 0.55, back + 0.05), GOLD)
		elseif sect == "murong" then
			-- 허리 옆의 작은 물거울(빛 테) + 옥빛 술 + 어깨의 별 장식
			local hm, s = hip(-1)
			if hm then
				local m = O("HipMirror", waist, Vector3.new(0.05, 0.42, 0.42), CFrame.new(s * (ws.X / 2 + 0.1), -0.25, -0.05), rgb(220, 235, 240), METAL, CYL)
				if m then
					m.Reflectance = 0.5
				end
				O("HipMirrorRim", waist, Vector3.new(0.04, 0.48, 0.48), CFrame.new(s * (ws.X / 2 + 0.08), -0.25, -0.05), rgb(80, 220, 210), NEON, CYL)
				O("MirrorTassel", waist, Vector3.new(0.08, 0.45, 0.06), CFrame.new(s * (ws.X / 2 + 0.1), -0.72, -0.05), rgb(80, 200, 180))
			end
			for _, sx in ipairs({ -1, 1 }) do
				O("ShoulderStar", torso, Vector3.new(0.16, 0.16, 0.16), CFrame.new(sx * ts.X * 0.4, ts.Y / 2 + 0.1, 0), rgb(180, 255, 250), NEON, BALL)
			end
		elseif sect == "peng" then
			-- 한쪽 어깨에 걸친 범가죽(줄무늬) + 범 얼굴 금 버클
			local pelt = CFrame.new(-ts.X * 0.12, ts.Y * 0.12, 0) * CFrame.Angles(0, 0, R(30))
			O("Pelt", torso, Vector3.new(0.6, ts.Y * 1.25, ts.Z + 0.14), pelt, rgb(220, 140, 50))
			for k = -2, 2 do
				O("PeltStripe", torso, Vector3.new(0.62, 0.08, ts.Z + 0.16), pelt * CFrame.new(0, k * 0.26, 0) * CFrame.Angles(0, 0, R(k * 8)), rgb(30, 22, 18))
			end
			O("TigerBuckle", waist, Vector3.new(0.5, 0.36, 0.06), CFrame.new(0, 0, -(ws.Z / 2 + 0.06)), GOLD, METAL)
			for _, sx in ipairs({ -1, 1 }) do
				O("BuckleEye", waist, Vector3.new(0.1, 0.06, 0.04), CFrame.new(sx * 0.1, 0.05, -(ws.Z / 2 + 0.1)), rgb(255, 80, 40), NEON)
			end
		else -- zhuge
			-- 허리 옆에 꽂은 학우선(흰 깃털 부채) + 등의 팔괘 문양
			local hf, s = hip(1)
			if hf then
				local fan = hf * CFrame.new(s * 0.05, 0.1, 0) * CFrame.Angles(0, R(90), 0)
				O("FanHandle", waist, Vector3.new(0.08, 0.5, 0.08), fan * CFrame.new(0, -0.1, 0), rgb(110, 70, 40), WOOD)
				for k = -3, 3 do
					O("Feather", waist, Vector3.new(0.05, 0.7, 0.14), fan * CFrame.Angles(R(k * 12), 0, 0) * CFrame.new(0, 0.45, 0), rgb(250, 250, 246))
				end
			end
			local bg = CFrame.new(0, ts.Y * 0.05, back + 0.04)
			O("Bagua", torso, Vector3.new(0.6, 0.6, 0.04), bg * CFrame.Angles(0, 0, R(22.5)), GOLD, METAL)
			O("Bagua", torso, Vector3.new(0.6, 0.6, 0.04), bg * CFrame.Angles(0, 0, R(67.5)), GOLD, METAL)
			O("BaguaCore", torso, Vector3.new(0.3, 0.3, 0.06), bg * CFrame.new(0, 0, 0.02), rgb(40, 40, 50), METAL, BALL)
		end
	end

	---------------------------------------------------------------- 갑옷
	local it = items.armor
	if it then
		local c = it.def.color
		local look = it.def.look or "vest"
		local padKey = PAD_MESH[look]
		if look == "demon" then
			look = "xuan" -- 몸판은 현철 명광개 모양에 천마 색
		end
		-- 어깨는 메시 견갑 (양쪽: 오른쪽은 180도 돌려 붙인다)
		if padKey and GearMeshes and GearMeshes:FindFirstChild(padKey) and ctx.r15 ~= nil and not CLOTH[it.def.look or "vest"] then
			skip.armor = PAD_PARTS
			local aw = (ctx.armW or 1) * (PAD_W[it.def.look] or 1.3) * (CLOTH[it.def.look or "vest"] and 0.72 or 1) -- 옷 이미지일 때는 작은 장식으로
			for _, sx in ipairs({ -1, 1 }) do
				addMesh("armor", torso, padKey, "X", aw, CFrame.new(sx * (ts.X / 2 + (ctx.armW or 1) * 0.42), ts.Y / 2 - 0.02, 0),
					CFrame.Angles(0, sx > 0 and math.pi or 0, math.rad(sx * -12)))
			end
		end
		local chestKey = CHEST_MESH[it.def.look or "vest"]
		local chestSrc = chestKey and GearMeshes and GearMeshes:FindFirstChild(chestKey)
		local cloth = CLOTH[it.def.look or "vest"]
		local char = torso and torso.Parent
		if cloth and char and char:FindFirstChildOfClass("Humanoid") then
			-- 옷 이미지: 도포 몸 파트를 치우고 셔츠·바지를 입힌다 (Costumes가 매번 아바타 옷을 지우므로 새로 만든다)
			for _, d in ipairs(folder:GetChildren()) do
				if BODY_COSTUME[d.Name] then
					d:Destroy()
				end
			end
			for _, d in ipairs(char:GetChildren()) do
				if d:IsA("Shirt") or d:IsA("Pants") then
					d:Destroy()
				end
			end
			local sh = Instance.new("Shirt")
			sh.Name = "LCArmorShirt"
			sh.ShirtTemplate = "rbxassetid://" .. cloth[1]
			sh.Parent = char
			local pa = Instance.new("Pants")
			pa.Name = "LCArmorPants"
			pa.PantsTemplate = "rbxassetid://" .. cloth[2]
			pa.Parent = char
			-- 강화 빛을 붙일 보이지 않는 점
			local g = add("armor", torso, "GlowAnchor", Vector3.new(0.2, 0.2, 0.2), CFrame.new(), c)
			if g then
				g.Transparency = 1
			end
			-- 문파 신물 갑옷이면 그 문파 상징물
			local sl = type(it.def.look) == "string" and it.def.look:match("^sect_(.+)$")
			if sl and ctx.r15 then
				buildSectOutfit(sl, c)
				-- 견갑 메시: 팔 폭에 맞춰 키워 어깨 위에 얹는다 (오른쪽은 180도 돌려 붙인다)
				local padSect = GearMeshes and GearMeshes:FindFirstChild("pad_sect_" .. sl)
				local pf = SECT_PAD_FIT[sl]
				if padSect and pf then
					local _, psz = padSect:GetBoundingBox()
					local aw = ctx.armW or 1
					local pk = aw * pf[1] / math.max(psz.X, psz.Z)
					for _, sx in ipairs({ -1, 1 }) do
						addMesh("armor", torso, padSect.Name, "V", Vector3.one * pk, CFrame.new(sx * (ts.X / 2 + aw * pf[2]), ts.Y / 2 + aw * pf[3], 0),
							CFrame.Angles(0, sx > 0 and math.pi or 0, 0))
					end
				end
			end
		elseif chestSrc then
			-- 메시 흉갑: 폭·두께를 몸통에 맞추고(세로는 폭 배율 그대로), 위 끝을 어깨선에 맞춘다
			local _, bsz = chestSrc:GetBoundingBox()
			local kx = ts.X * 1.14 / bsz.X
			local kz = ts.Z * 1.5 / bsz.Z
			local kv = Vector3.new(kx, kx, kz) * (CHEST_FIT[chestKey] or Vector3.one)
			addMesh("armor", torso, chestKey, "V", kv, CFrame.new(0, ts.Y / 2 + 0.14 - bsz.Y * kv.Y / 2, 0))
		elseif look == "vest" then
			-- 가죽 조끼: 앞뒤 판 + 어깨끈 + 박음질 줄
			add("armor", torso, "ArmorFront", Vector3.new(ts.X * 0.84, ts.Y * 0.72, 0.12), CFrame.new(0, -ts.Y * 0.06, front), c, LEATHER)
			add("armor", torso, "ArmorBack", Vector3.new(ts.X * 0.84, ts.Y * 0.72, 0.12), CFrame.new(0, -ts.Y * 0.06, back), c, LEATHER)
			for _, sx in ipairs({ -1, 1 }) do
				add("armor", torso, "Strap", Vector3.new(0.32, 0.12, ts.Z + 0.42), CFrame.new(sx * ts.X * 0.26, ts.Y / 2 + 0.06, 0), shade(c, 0.75), LEATHER)
			end
			for r = 0, 1 do
				add("armor", torso, "Stitch", Vector3.new(ts.X * 0.84, 0.05, 0.02), CFrame.new(0, ts.Y * (0.12 - r * 0.3), front - 0.07), shade(c, 0.55), LEATHER)
			end
			-- 앞섶 여밈 끈 셋 + 어깨 덧댐 가죽 + 쇠 고리
			for r = 0, 2 do
				add("armor", torso, "Toggle", Vector3.new(0.3, 0.08, 0.06), CFrame.new(0, ts.Y * (0.26 - r * 0.2), front - 0.09), rgb(214, 196, 160), WOOD)
			end
			for _, sx in ipairs({ -1, 1 }) do
				add("armor", torso, "ShoulderPad", Vector3.new(ts.X * 0.3, 0.14, ts.Z + 0.36), CFrame.new(sx * ts.X * 0.5, ts.Y / 2 - 0.02, 0) * CFrame.Angles(0, 0, math.rad(sx * -18)), shade(c, 0.85), LEATHER)
				add("armor", torso, "Ring", Vector3.new(0.14, 0.14, 0.06), CFrame.new(sx * ts.X * 0.3, ts.Y * 0.36, front - 0.08), IRON, METAL, BALL)
			end
		elseif look == "lamellar" then
			-- 찰갑: 비늘 판 네 줄 (번갈아 밝기) + 등판 + 겹 견갑
			for r = 0, 3 do
				local y = ts.Y * (0.26 - r * 0.19)
				local col = r % 2 == 0 and c or shade(c, 0.82)
				add("armor", torso, "Lamella", Vector3.new(ts.X * 0.9, ts.Y * 0.2, 0.12), CFrame.new(0, y, front - r * 0.012) * CFrame.Angles(math.rad(-4), 0, 0), col, METAL)
			end
			add("armor", torso, "ArmorBack", Vector3.new(ts.X * 0.9, ts.Y * 0.78, 0.12), CFrame.new(0, -ts.Y * 0.03, back), shade(c, 0.9), METAL)
			for _, sx in ipairs({ -1, 1 }) do
				for k = 0, 1 do
					add("armor", torso, "Pauldron", Vector3.new(ts.X * 0.36, 0.16, ts.Z + 0.46 - k * 0.08), CFrame.new(sx * (ts.X * 0.5 + k * 0.12), ts.Y / 2 + 0.04 - k * 0.26, 0) * CFrame.Angles(0, 0, math.rad(sx * -(22 + k * 14))), k == 0 and c or shade(c, 0.8), METAL)
				end
			end
			add("armor", torso, "Rivet", Vector3.new(0.18, 0.18, 0.08), CFrame.new(0, ts.Y * 0.33, front - 0.08), GOLD, METAL)
			-- 비늘 사이 붉은 끈 + 쇠 목가리개 + 허리 갑편
			for r = 0, 2 do
				add("armor", torso, "Lacing", Vector3.new(ts.X * 0.9, 0.04, 0.03), CFrame.new(0, ts.Y * (0.17 - r * 0.19), front - 0.09), RED, FAB)
			end
			add("armor", torso, "Gorget", Vector3.new(ts.X * 0.62, 0.24, ts.Z + 0.24), CFrame.new(0, ts.Y / 2 + 0.06, 0), shade(c, 0.9), METAL)
			for _, z in ipairs({ -1, 1 }) do
				add("armor", waist, "Tasset", Vector3.new(ws.X + 0.16, 0.6, 0.1), CFrame.new(0, -ws.Y / 2 - 0.24, z * (ws.Z / 2 + 0.2)) * CFrame.Angles(math.rad(z * -8), 0, 0), shade(c, 0.85), METAL)
			end
		elseif look == "mingguang" then
			-- 명광개: 붉은 옻칠 몸판 + 가슴 거울 둘 + 큰 금 견갑 + 허리 갑편
			add("armor", torso, "ArmorFront", Vector3.new(ts.X * 0.9, ts.Y * 0.78, 0.12), CFrame.new(0, -ts.Y * 0.04, front), shade(RED, 0.85), METAL)
			add("armor", torso, "ArmorBack", Vector3.new(ts.X * 0.9, ts.Y * 0.78, 0.12), CFrame.new(0, -ts.Y * 0.04, back), shade(RED, 0.85), METAL)
			for _, sx in ipairs({ -1, 1 }) do
				-- 명광(가슴 거울): 앞을 보는 둥근 판 + 금테
				local disc = CFrame.new(sx * ts.X * 0.2, ts.Y * 0.16, front - 0.08) * CFrame.Angles(0, math.rad(90), 0)
				add("armor", torso, "Mirror", Vector3.new(0.08, ts.X * 0.3, ts.X * 0.3), disc, c, METAL, CYL).Reflectance = 0.25
				add("armor", torso, "MirrorRim", Vector3.new(0.06, ts.X * 0.35, ts.X * 0.35), disc * CFrame.new(0.02, 0, 0), shade(c, 0.7), METAL, CYL)
				for k = 0, 2 do
					add("armor", torso, "Pauldron", Vector3.new(ts.X * 0.42 - k * 0.06, 0.18, ts.Z + 0.56 - k * 0.1), CFrame.new(sx * (ts.X * 0.52 + k * 0.14), ts.Y / 2 + 0.08 - k * 0.24, 0) * CFrame.Angles(0, 0, math.rad(sx * -(20 + k * 14))), k == 1 and RED or c, METAL)
				end
			end
			add("armor", torso, "Trim", Vector3.new(ts.X * 0.92, 0.1, 0.14), CFrame.new(0, ts.Y * 0.36, front - 0.01), c, METAL)
			-- 허리 갑편: 앞뒤로 늘어진 금 판
			for _, z in ipairs({ -1, 1 }) do
				add("armor", waist, "Tasset", Vector3.new(ws.X + 0.2, 0.75, 0.1), CFrame.new(0, -ws.Y / 2 - 0.3, z * (ws.Z / 2 + 0.22)) * CFrame.Angles(math.rad(z * -8), 0, 0), c, METAL)
			end
		elseif look == "xuan" then
			-- 현철 명광개: 검푸른 쇠 비늘 다섯 줄 + 붉은 끈 + 가슴 금빛 용 문양 + 세 겹 견갑 + 붉은 술 달린 허리 갑편
			for r = 0, 4 do
				local y = ts.Y * (0.3 - r * 0.155)
				add("armor", torso, "Lamella", Vector3.new(ts.X * 0.92, ts.Y * 0.16, 0.13), CFrame.new(0, y, front - r * 0.01) * CFrame.Angles(math.rad(-4), 0, 0), r % 2 == 0 and c or shade(c, 0.78), METAL)
				add("armor", torso, "Lacing", Vector3.new(ts.X * 0.92, 0.04, 0.03), CFrame.new(0, y - ts.Y * 0.075, front - 0.08 - r * 0.01), RED, FAB)
			end
			add("armor", torso, "ArmorBack", Vector3.new(ts.X * 0.92, ts.Y * 0.8, 0.12), CFrame.new(0, -ts.Y * 0.03, back), shade(c, 0.85), METAL)
			local disc = CFrame.new(0, ts.Y * 0.14, front - 0.12) * CFrame.Angles(0, math.rad(90), 0)
			add("armor", torso, "DragonPlate", Vector3.new(0.08, ts.X * 0.42, ts.X * 0.42), disc, GOLD, METAL, CYL).Reflectance = 0.2
			add("armor", torso, "DragonGem", Vector3.new(0.1, ts.X * 0.16, ts.X * 0.16), disc * CFrame.new(-0.03, 0, 0), RED, NEON, CYL)
			for _, sx in ipairs({ -1, 1 }) do
				for k = 0, 2 do
					local pd = add("armor", torso, "Pauldron", Vector3.new(ts.X * 0.46 - k * 0.07, 0.2, ts.Z + 0.6 - k * 0.1), CFrame.new(sx * (ts.X * 0.53 + k * 0.15), ts.Y / 2 + 0.1 - k * 0.25, 0) * CFrame.Angles(0, 0, math.rad(sx * -(20 + k * 15))), k == 0 and shade(c, 1.1) or c, METAL)
					if pd and k == 0 then
						add("armor", torso, "PauldronTrim", Vector3.new(ts.X * 0.47, 0.06, ts.Z + 0.62), CFrame.new(sx * ts.X * 0.53, ts.Y / 2 + 0.2, 0) * CFrame.Angles(0, 0, math.rad(sx * -20)), GOLD, METAL)
					end
				end
			end
			for _, z in ipairs({ -1, 1 }) do
				add("armor", waist, "Tasset", Vector3.new(ws.X + 0.24, 0.85, 0.1), CFrame.new(0, -ws.Y / 2 - 0.34, z * (ws.Z / 2 + 0.22)) * CFrame.Angles(math.rad(z * -8), 0, 0), c, METAL)
				add("armor", waist, "TassetFringe", Vector3.new(ws.X + 0.24, 0.14, 0.12), CFrame.new(0, -ws.Y / 2 - 0.8, z * (ws.Z / 2 + 0.28)) * CFrame.Angles(math.rad(z * -8), 0, 0), RED, FAB)
			end
		end
	end

	---------------------------------------------------------------- 문파 신물 관(冠)
	-- 머리 앞 = -Z, 위 = +Y. 머리카락은 투구를 쓰면 숨기므로(아래) 정수리를 덮는 머리 모양(HairCap)을 함께 붙인다
	local function buildSectHelm(sect, c)
		local top = hs.Y / 2
		local fz = -(hs.Z / 2)
		local R = math.rad
		local function H(name, size, cf, color, mat, shape)
			return add("helmet", head, name, size, cf, color, mat or METAL, shape)
		end
		local function hairCap(col)
			H("HairCap", Vector3.new(hs.X + 0.06, hs.Y * 0.34, hs.Z + 0.06), CFrame.new(0, top * 0.7, 0.02), col or BLACK, SM)
			H("HairBack", Vector3.new(hs.X + 0.06, hs.Y * 0.55, 0.12), CFrame.new(0, top * 0.3, hs.Z / 2 - 0.02), col or BLACK, SM)
		end
		local function band(col, y, mat)
			H("Band", Vector3.new(hs.X + 0.1, 0.16, hs.Z + 0.1), CFrame.new(0, y or top * 0.42, 0), col, mat)
		end
		local function ribbons(col, len)
			-- 목 뒤로 짧게 (길면 망토·등 장식을 뚫는다)
			len = math.min(len, 0.55)
			for _, sx in ipairs({ -1, 1 }) do
				H("Ribbon", Vector3.new(0.12, len, 0.04), CFrame.new(sx * hs.X * 0.2, top * 0.3 - len / 2 + 0.05, hs.Z / 2 + 0.14) * CFrame.Angles(R(24), 0, R(sx * 8)), col, FAB)
			end
		end
		local function hood(col)
			H("Hood", Vector3.new(hs.X + 0.14, hs.Y * 0.42, hs.Z + 0.14), CFrame.new(0, top * 0.66, 0.02), col, FAB)
			H("HoodBack", Vector3.new(hs.X + 0.14, hs.Y * 1.0, 0.12), CFrame.new(0, -top * 0.05, hs.Z / 2 + 0.07), col, FAB)
			for _, sx in ipairs({ -1, 1 }) do
				H("HoodSide", Vector3.new(0.1, hs.Y * 0.85, hs.Z * 0.72), CFrame.new(sx * (hs.X / 2 + 0.06), -top * 0.02, hs.Z * 0.12), col, FAB)
			end
		end
		local function ring(name, center, rad, n, col, thick)
			for k = 1, n do
				local a = k / n * math.pi * 2
				H(name, Vector3.new(2 * math.pi * rad / n + 0.04, thick, thick), center * CFrame.Angles(0, 0, a) * CFrame.new(0, rad, 0), col, NEON)
			end
		end
		local function hat(col, bandCol, d)
			-- 넓은 삿갓·죽립: 납작한 원판 챙 + 위로 좁아지는 층 + 띠
			d = d or hs.X * 2.1
			local flat = CFrame.Angles(0, 0, R(90))
			H("HatBrim", Vector3.new(0.08, d, d), CFrame.new(0, top + 0.02, 0) * flat, col, FAB, CYL)
			for k = 1, 3 do
				local w = d * (0.74 - k * 0.19)
				H("HatCone", Vector3.new(0.16, w, w), CFrame.new(0, top + 0.02 + k * 0.14, 0) * flat, shade(col, 1 - k * 0.06), FAB, CYL)
			end
			H("HatBand", Vector3.new(0.1, d * 0.6, d * 0.6), CFrame.new(0, top + 0.12, 0) * flat, bandCol, FAB, CYL)
			for _, sx in ipairs({ -1, 1 }) do
				H("HatStrap", Vector3.new(0.04, hs.Y * 0.9, 0.04), CFrame.new(sx * (hs.X / 2 + 0.03), -top * 0.1, -0.05), shade(col, 0.5), FAB)
			end
		end

		if sect == "shaolin" then
			-- 비로관(毘盧冠): 맨머리 + 금 띠 위로 솟은 다섯 꽃잎 판, 판마다 붉은 보석, 뒤로 늘어진 붉은 끈
			band(GOLD, top * 0.36)
			for i = -2, 2 do
				local h = 0.66 - math.abs(i) * 0.12
				local cf = CFrame.new(i * 0.25, top * 0.36 + h / 2 + 0.04, fz - 0.04 + math.abs(i) * 0.08) * CFrame.Angles(R(-10), R(i * 18), R(-i * 6))
				H("CrownPetal", Vector3.new(0.2, h, 0.06), cf, GOLD)
				H("CrownTip", Vector3.new(0.12, 0.12, 0.06), cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, R(45)), GOLD)
				H("CrownGem", Vector3.new(0.11, 0.11, 0.04), cf * CFrame.new(0, 0.04, -0.04) * CFrame.Angles(0, 0, R(45)), RED, NEON)
			end
			ribbons(rgb(200, 70, 40), 1.0)
		elseif sect == "wudang" then
			-- 도관(道冠): 상투 위 푸른 관 + 흰 옥비녀 + 앞면 태극 + 흰 끈
			hairCap(BLACK)
			H("Bun", Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, top + 0.14, 0.05), BLACK, SM, BALL)
			H("Guan", Vector3.new(0.34, 0.36, 0.56), CFrame.new(0, top + 0.32, 0.05), c)
			H("GuanTrim", Vector3.new(0.38, 0.06, 0.6), CFrame.new(0, top + 0.15, 0.05), rgb(236, 236, 230))
			H("HairPin", Vector3.new(1.1, 0.07, 0.07), CFrame.new(0, top + 0.3, 0.05), rgb(240, 240, 232), Mat.Glass, CYL)
			local disc = CFrame.new(0, top + 0.32, 0.05 - 0.3) * CFrame.Angles(0, R(90), 0)
			H("JadeDisc", Vector3.new(0.04, 0.26, 0.26), disc, GOLD, METAL, CYL)
			H("Jade", Vector3.new(0.05, 0.18, 0.18), disc * CFrame.new(0.01, 0, 0), JADE, NEON, CYL)
			ribbons(rgb(235, 235, 228), 1.1)
		elseif sect == "huashan" then
			-- 매화관: 은 머리띠 + 이마의 매화 한 송이(빛나는 꽃술) + 양옆 매화 가지 + 분홍 끈
			hairCap(BLACK)
			H("Bun", Vector3.new(0.42, 0.42, 0.42), CFrame.new(0, top + 0.1, 0.12), BLACK, SM, BALL)
			band(rgb(214, 214, 224), top * 0.4)
			local flower = CFrame.new(0, top * 0.55, fz - 0.1)
			for k = 0, 4 do
				local a = k / 5 * math.pi * 2 + math.pi / 2
				H("Petal", Vector3.new(0.17, 0.17, 0.1), flower * CFrame.new(math.cos(a) * 0.15, math.sin(a) * 0.15, 0), rgb(255, 160, 196), SM, BALL)
			end
			H("FlowerHeart", Vector3.new(0.1, 0.1, 0.1), flower * CFrame.new(0, 0, -0.04), rgb(255, 220, 100), NEON, BALL)
			for _, sx in ipairs({ -1, 1 }) do
				local br = CFrame.new(sx * (hs.X / 2 + 0.05), top * 0.55, 0.05) * CFrame.Angles(R(-20), 0, R(sx * -35))
				H("Branch", Vector3.new(0.06, 0.62, 0.06), br * CFrame.new(0, 0.28, 0), rgb(90, 50, 40), WOOD)
				for k = 1, 3 do
					H("Blossom", Vector3.new(0.13, 0.13, 0.13), br * CFrame.new(sx * 0.06 * (k % 2 == 0 and -1 or 1), 0.12 + k * 0.15, 0), k == 3 and rgb(255, 120, 170) or rgb(255, 180, 210), k == 3 and NEON or SM, BALL)
				end
			end
			ribbons(rgb(230, 140, 170), 0.9)
		elseif sect == "emei" then
			-- 금정 연화관: 흰 두건 + 정수리 금빛 연꽃 일곱 잎 + 분홍 보주 + 머리 뒤 빛 고리(불광)
			hood(rgb(240, 236, 226))
			local base = CFrame.new(0, top + 0.06, -hs.Z * 0.1)
			for k = -3, 3 do
				H("Lotus", Vector3.new(0.18, 0.34, 0.06), base * CFrame.Angles(0, R(k * 25), 0) * CFrame.new(0, 0.12, -0.28) * CFrame.Angles(R(-15), 0, 0), GOLD)
			end
			H("LotusGem", Vector3.new(0.16, 0.16, 0.16), base * CFrame.new(0, 0.14, -0.3), rgb(255, 170, 200), NEON, BALL)
			ring("Halo", CFrame.new(0, top * 0.55, hs.Z / 2 + 0.38), 0.72, 16, rgb(255, 226, 150), 0.07) -- 두건·망토 깃에 걸리지 않게 머리 뒤 위쪽
		elseif sect == "kunlun" then
			-- 옥허관: 은빛 머리 + 얼음 수정 다섯 가닥(가운데가 가장 길다) + 이마 빙옥 + 양옆 구름
			hairCap(rgb(214, 220, 230))
			band(rgb(200, 215, 230), top * 0.4)
			for i = -2, 2 do
				local h = 0.78 - math.abs(i) * 0.18
				local sp = H("IceSpike", Vector3.new(0.14, h, 0.14), CFrame.new(i * 0.22, top * 0.4 + h / 2 + 0.06, fz + 0.06) * CFrame.Angles(0, R(45), R(-i * 8)), rgb(170, 225, 255), Mat.Glass)
				if sp then
					sp.Transparency = 0.15
				end
				H("IceCore", Vector3.new(0.04, h * 0.8, 0.04), CFrame.new(i * 0.22, top * 0.4 + h / 2 + 0.06, fz + 0.06) * CFrame.Angles(0, 0, R(-i * 8)), rgb(200, 240, 255), NEON)
			end
			H("IceGem", Vector3.new(0.18, 0.18, 0.06), CFrame.new(0, top * 0.42, fz - 0.1) * CFrame.Angles(0, 0, R(45)), rgb(140, 230, 255), NEON)
			for _, sx in ipairs({ -1, 1 }) do
				H("Cloud", Vector3.new(0.34, 0.26, 0.3), CFrame.new(sx * (hs.X / 2 + 0.1), top * 0.45, 0.05), rgb(245, 248, 255), SM, BALL)
				H("Cloud", Vector3.new(0.24, 0.2, 0.22), CFrame.new(sx * (hs.X / 2 + 0.16), top * 0.62, 0.22), rgb(245, 248, 255), SM, BALL)
			end
		elseif sect == "kongtong" then
			-- 권사 머리띠: 갈색 띠 + 쇠 이마판(징 셋) + 뒤 매듭과 길게 휘날리는 두 꼬리 + 작은 상투
			hairCap(rgb(40, 30, 24))
			H("Topknot", Vector3.new(0.34, 0.34, 0.34), CFrame.new(0, top + 0.1, 0.1), rgb(40, 30, 24), SM, BALL)
			H("Headband", Vector3.new(hs.X + 0.1, 0.22, hs.Z + 0.1), CFrame.new(0, top * 0.38, 0), c, FAB)
			H("BrowPlate", Vector3.new(hs.X * 0.55, 0.26, 0.06), CFrame.new(0, top * 0.38, fz - 0.08), IRON)
			for k = -1, 1 do
				H("Stud", Vector3.new(0.08, 0.08, 0.08), CFrame.new(k * 0.18, top * 0.38, fz - 0.12), GOLD, METAL, BALL)
			end
			H("Knot", Vector3.new(0.22, 0.22, 0.22), CFrame.new(0, top * 0.38, hs.Z / 2 + 0.1), shade(c, 0.8), FAB, BALL)
			for _, sx in ipairs({ -1, 1 }) do
				H("BandTail", Vector3.new(0.14, 0.62, 0.04), CFrame.new(sx * 0.12, top * 0.38 - 0.26, hs.Z / 2 + 0.2) * CFrame.Angles(R(28), 0, R(sx * 14)), c, FAB)
			end
		elseif sect == "qingcheng" then
			-- 송풍 죽립: 대나무 삿갓 + 솔잎빛 띠 + 꼭지 + 솔가지
			hairCap(BLACK)
			hat(rgb(196, 170, 110), c)
			H("HatTip", Vector3.new(0.16, 0.16, 0.16), CFrame.new(0, top + 0.56, 0), c, METAL, BALL)
			H("Pine", Vector3.new(0.04, 0.55, 0.26), CFrame.new(hs.X * 0.45, top + 0.28, 0) * CFrame.Angles(0, 0, R(-30)), rgb(60, 120, 70), FAB)
		elseif sect == "diancang" then
			-- 사일 금관: 금 띠 + 이마 위 태양 원판(빛나는 해) + 위로 퍼지는 아홉 햇살
			hairCap(BLACK)
			band(GOLD, top * 0.4)
			local sun = CFrame.new(0, top * 0.66, fz - 0.08)
			H("SunDisc", Vector3.new(0.06, 0.38, 0.38), sun * CFrame.Angles(0, R(90), 0), GOLD, METAL, CYL)
			H("SunCore", Vector3.new(0.07, 0.22, 0.22), sun * CFrame.new(0, 0, -0.02) * CFrame.Angles(0, R(90), 0), rgb(255, 150, 40), NEON, CYL)
			for k = 0, 8 do
				local a = R(-80 + k * 20)
				H("SunRay", Vector3.new(0.06, 0.4, 0.04), sun * CFrame.new(0, 0, 0.02) * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.36, 0), k % 2 == 0 and GOLD or rgb(255, 200, 80), k % 2 == 0 and METAL or NEON)
			end
		elseif sect == "zhongnan" then
			-- 중양 도관: 검은 관 + 은빛 초승달 + 은비녀 + 검은 끈
			hairCap(BLACK)
			H("Bun", Vector3.new(0.46, 0.46, 0.46), CFrame.new(0, top + 0.12, 0.05), BLACK, SM, BALL)
			H("Guan", Vector3.new(0.4, 0.5, 0.62), CFrame.new(0, top + 0.32, 0.05), rgb(34, 34, 42))
			local moon = CFrame.new(0, top + 0.36, 0.05 - 0.33)
			for k = -2, 2 do
				H("Moon", Vector3.new(0.06, 0.12, 0.05), moon * CFrame.Angles(0, 0, R(k * 32)) * CFrame.new(0.12, 0, 0) * CFrame.Angles(0, 0, R(0)), rgb(220, 228, 240), NEON)
			end
			H("HairPin", Vector3.new(1.1, 0.06, 0.06), CFrame.new(0, top + 0.26, 0.05), rgb(200, 205, 215), METAL, CYL)
			ribbons(rgb(50, 50, 62), 1.1)
		elseif sect == "beggars" then
			-- 개방 삿갓: 낡은 밀짚 삿갓(조금 기울고 기운 자국) + 녹색 띠 + 헝클어진 머리
			hairCap(rgb(54, 42, 30))
			hat(rgb(186, 160, 100), c, hs.X * 2.0)
			H("Patch", Vector3.new(0.3, 0.05, 0.3), CFrame.new(hs.X * 0.6, top + 0.08, -hs.Z * 0.3), rgb(140, 110, 70), FAB)
			H("Patch", Vector3.new(0.22, 0.05, 0.22), CFrame.new(-hs.X * 0.5, top + 0.08, hs.Z * 0.45), rgb(120, 96, 60), FAB)
			for _, sx in ipairs({ -1, 1 }) do
				H("Straw", Vector3.new(0.05, 0.3, 0.05), CFrame.new(sx * hs.X * 1.0, top - 0.05, 0.2) * CFrame.Angles(0, 0, R(sx * 60)), rgb(196, 170, 110), FAB)
			end
		elseif sect == "tang" then
			-- 당문 복면: 보라 두건과 복면 + 이마의 독옥(녹색 빛) + 옆머리에 꽂은 독침 둘 + 두 꼬리
			hood(c)
			H("Mask", Vector3.new(hs.X + 0.1, hs.Y * 0.34, 0.08), CFrame.new(0, -top * 0.5, fz - 0.04), shade(c, 0.6), FAB)
			H("PoisonGem", Vector3.new(0.18, 0.18, 0.06), CFrame.new(0, top * 0.42, fz - 0.1) * CFrame.Angles(0, 0, R(45)), rgb(90, 255, 120), NEON)
			for _, a in ipairs({ -35, 35 }) do
				H("Needle", Vector3.new(0.04, 0.6, 0.04), CFrame.new(hs.X / 2 + 0.09, top * 0.5, 0.05) * CFrame.Angles(0, 0, R(a)), rgb(210, 215, 225))
				H("NeedleTip", Vector3.new(0.05, 0.1, 0.05), CFrame.new(hs.X / 2 + 0.09, top * 0.5, 0.05) * CFrame.Angles(0, 0, R(a)) * CFrame.new(0, 0.32, 0), rgb(90, 255, 120), NEON)
			end
			ribbons(c, 1.2)
		elseif sect == "namgung" then
			-- 창궁 장군 투구: 푸른 쇠 투구 + 은 챙·볼가리개 + 정수리에 세운 검(빛나는 날) + 뒤로 흩날리는 푸른 술
			H("Dome", Vector3.new(hs.X + 0.16, hs.Y * 0.46, hs.Z + 0.16), CFrame.new(0, top * 0.64, 0), c)
			H("Brim", Vector3.new(hs.X + 0.3, 0.1, hs.Z + 0.3), CFrame.new(0, top * 0.36, 0), rgb(210, 215, 225))
			H("DomeTrim", Vector3.new(hs.X + 0.2, 0.08, hs.Z + 0.2), CFrame.new(0, top * 0.5, 0), GOLD)
			H("Ridge", Vector3.new(0.1, 0.12, hs.Z + 0.2), CFrame.new(0, top * 0.64 + hs.Y * 0.23 + 0.04, 0), GOLD)
			H("BrowPlate", Vector3.new(hs.X * 0.5, 0.24, 0.06), CFrame.new(0, top * 0.52, fz - 0.1), rgb(210, 215, 225))
			H("BrowGem", Vector3.new(0.12, 0.12, 0.04), CFrame.new(0, top * 0.52, fz - 0.14) * CFrame.Angles(0, 0, R(45)), rgb(150, 210, 255), NEON)
			for _, sx in ipairs({ -1, 1 }) do
				H("Cheek", Vector3.new(0.08, hs.Y * 0.5, hs.Z * 0.55), CFrame.new(sx * (hs.X / 2 + 0.09), -top * 0.05, -hs.Z * 0.05), shade(c, 0.85))
				H("CheekTrim", Vector3.new(0.09, 0.06, hs.Z * 0.56), CFrame.new(sx * (hs.X / 2 + 0.1), -top * 0.05 - hs.Y * 0.25, -hs.Z * 0.05), GOLD)
			end
			H("SwordBlade", Vector3.new(0.06, 0.85, 0.14), CFrame.new(0, top + 0.62, -0.05), rgb(225, 232, 240))
			H("SwordEdge", Vector3.new(0.02, 0.8, 0.16), CFrame.new(0, top + 0.62, -0.05), rgb(150, 210, 255), NEON)
			H("SwordGuard", Vector3.new(0.42, 0.08, 0.12), CFrame.new(0, top + 0.2, -0.05), GOLD)
			H("Plume", Vector3.new(0.22, 0.72, 0.4), CFrame.new(0, top * 0.7, hs.Z / 2 + 0.2) * CFrame.Angles(R(35), 0, 0), rgb(60, 120, 200), FAB)
		elseif sect == "murong" then
			-- 수경관(水鏡冠): 옥빛 띠 + 이마의 물거울(빛나는 테) + 양옆에 떠 있는 별 + 옥 패물
			hairCap(BLACK)
			H("Bun", Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, top + 0.1, 0.12), BLACK, SM, BALL)
			band(rgb(70, 170, 170), top * 0.42)
			local mirror = CFrame.new(0, top * 0.52, fz - 0.08)
			local m = H("Mirror", Vector3.new(0.05, 0.36, 0.36), mirror * CFrame.Angles(0, R(90), 0), rgb(220, 235, 240), METAL, CYL)
			if m then
				m.Reflectance = 0.5
			end
			H("MirrorRim", Vector3.new(0.04, 0.44, 0.44), mirror * CFrame.new(0, 0, 0.02) * CFrame.Angles(0, R(90), 0), rgb(80, 220, 210), NEON, CYL)
			for _, sx in ipairs({ -1, 1 }) do
				H("Star", Vector3.new(0.14, 0.14, 0.14), CFrame.new(sx * (hs.X / 2 + 0.26), top * 0.75, 0), rgb(180, 255, 250), NEON, BALL)
				H("Pendant", Vector3.new(0.06, 0.42, 0.06), CFrame.new(sx * (hs.X / 2 + 0.06), top * 0.12, -0.1), rgb(80, 200, 180), Mat.Glass)
			end
		elseif sect == "peng" then
			-- 오호 호두(虎頭) 투구: 검붉은 쇠 투구 + 검은 줄무늬 + 범 귀 + 금 이마판의 빛나는 범 눈 + 송곳니
			H("Dome", Vector3.new(hs.X + 0.18, hs.Y * 0.5, hs.Z + 0.18), CFrame.new(0, top * 0.62, 0), c)
			for k = -1, 1 do
				H("Stripe", Vector3.new(0.08, 0.06, hs.Z * 0.72), CFrame.new(k * 0.28, top * 0.62 + hs.Y * 0.25 + 0.01, 0.02), BLACK)
			end
			for _, sx in ipairs({ -1, 1 }) do
				H("Ear", Vector3.new(0.28, 0.28, 0.1), CFrame.new(sx * hs.X * 0.34, top + 0.2, 0.05), c)
				H("EarIn", Vector3.new(0.14, 0.14, 0.04), CFrame.new(sx * hs.X * 0.34, top + 0.18, -0.01), GOLD)
				H("TigerEye", Vector3.new(0.13, 0.08, 0.04), CFrame.new(sx * 0.18, top * 0.46, fz - 0.17), rgb(255, 200, 40), NEON)
				H("Fang", Vector3.new(0.08, 0.2, 0.06), CFrame.new(sx * 0.22, top * 0.22, fz - 0.14), rgb(250, 245, 235), SM)
			end
			H("TigerBrow", Vector3.new(hs.X * 0.72, 0.3, 0.08), CFrame.new(0, top * 0.42, fz - 0.12), GOLD)
			for _, sx in ipairs({ -1, 1 }) do
				H("Cheek", Vector3.new(0.08, hs.Y * 0.46, hs.Z * 0.5), CFrame.new(sx * (hs.X / 2 + 0.1), -top * 0.05, -hs.Z * 0.08), shade(c, 0.8))
			end
		else -- zhuge
			-- 윤건(綸巾): 뒤로 기운 부드러운 비단 관 + 검은 띠 + 앞면 팔괘판(빛나는 옥) + 검은 끈
			H("Lunjin", Vector3.new(hs.X + 0.06, hs.Y * 0.6, hs.Z * 0.85), CFrame.new(0, top * 0.8, 0.12) * CFrame.Angles(R(-12), 0, 0), c, FAB)
			H("LunjinBand", Vector3.new(hs.X + 0.1, 0.14, hs.Z + 0.1), CFrame.new(0, top * 0.4, 0), rgb(40, 40, 50), FAB)
			local bagua = CFrame.new(0, top * 0.66, fz - 0.04)
			H("Bagua", Vector3.new(0.3, 0.3, 0.05), bagua * CFrame.Angles(0, 0, R(22.5)), GOLD)
			H("Bagua", Vector3.new(0.3, 0.3, 0.05), bagua * CFrame.Angles(0, 0, R(67.5)), GOLD)
			H("BaguaCore", Vector3.new(0.12, 0.12, 0.06), bagua * CFrame.new(0, 0, -0.02), JADE, NEON, BALL)
			ribbons(rgb(40, 40, 50), 1.0)
		end
	end

	---------------------------------------------------------------- 투구
	it = items.helmet
	local helmMesh = it and HELM_MESH[it.def.look or "cap"]
	local sectLook = it and type(it.def.look) == "string" and it.def.look:match("^sect_(.+)$")
	local sectFit = sectLook and SECT_HELM_FIT[sectLook]
	local sectKey = sectFit and GearMeshes and GearMeshes:FindFirstChild("helm_sect_" .. sectLook) and "helm_sect_" .. sectLook
	if it and sectKey and head then
		-- 문파 투구 메시: 폭은 머리 폭 배율로, 위치는 머리 크기 배율로 (확인한 맞춤값 SECT_HELM_FIT)
		local _, bsz = GearMeshes[sectKey]:GetBoundingBox()
		local p = sectFit[2]
		addMesh("helmet", head, sectKey, "X", bsz.X * sectFit[1] * hs.X, CFrame.new(p.X * hs.X, p.Y * hs.Y, p.Z * hs.Z) * CFrame.Angles(sectFit[3] or 0, 0, 0))
	elseif it and sectLook and head then
		-- 문파 신물 관(冠): 머리 크기(hs)에 맞춰 파트로 짓는다. 문파마다 그 문파 옷(옷 이미지)과 같은 색·상징
		buildSectHelm(sectLook, it.def.color)
	elseif it and helmMesh and head and GearMeshes and GearMeshes:FindFirstChild(helmMesh[1]) then
		-- 메시 투구: 폭을 머리에 맞추고, 아래 끝이 이마·귀 높이에 오게
		local src = GearMeshes[helmMesh[1]]
		local _, bsz = src:GetBoundingBox()
		local w = 1 + (helmMesh.w - 1) * 0.55 -- 머리에 붙게: 머리보다 조금만 넓게 (예전 배율의 군더더기를 줄인다)
		local k = math.max(hs.X * w / bsz.X, hs.Z * (helmMesh.z or 1) / bsz.Z)
		addMesh("helmet", head, helmMesh[1], "X", bsz.X * k, CFrame.new(0, bsz.Y * k / 2 + hs.Y * (helmMesh.y - 0.06), helmMesh.dz or 0))
	elseif it then
		local c = it.def.color
		local look = it.def.look or "cap"
		if look == "demon" then
			look = "xuan"
		end
		local top = hs.Y / 2
		if look == "cap" then
			add("helmet", head, "Cap", Vector3.new(hs.X + 0.14, hs.Y * 0.42, hs.Z + 0.14), CFrame.new(0, top * 0.62, 0), c, LEATHER)
			add("helmet", head, "CapBand", Vector3.new(hs.X + 0.18, 0.12, hs.Z + 0.18), CFrame.new(0, top * 0.3, 0), shade(c, 0.7), LEATHER)
			for _, sx in ipairs({ -1, 1 }) do
				add("helmet", head, "EarFlap", Vector3.new(0.1, hs.Y * 0.5, hs.Z * 0.55), CFrame.new(sx * (hs.X / 2 + 0.07), -top * 0.05, 0.05), c, LEATHER)
			end
			-- 정수리 꼭지 + 이마 쇠 장식
			add("helmet", head, "TopKnot", Vector3.new(0.24, 0.24, 0.24), CFrame.new(0, top * 0.9, 0), shade(c, 0.7), LEATHER, BALL)
			add("helmet", head, "BrowStud", Vector3.new(0.2, 0.2, 0.06), CFrame.new(0, top * 0.3, -(hs.Z / 2 + 0.1)), IRON, METAL)
		elseif look == "iron" then
			add("helmet", head, "Dome", Vector3.new(hs.X + 0.18, hs.Y * 0.45, hs.Z + 0.18), CFrame.new(0, top * 0.62, 0), c, METAL)
			add("helmet", head, "Brim", Vector3.new(hs.X + 0.36, 0.1, hs.Z + 0.36), CFrame.new(0, top * 0.24, 0), shade(c, 0.8), METAL)
			add("helmet", head, "NoseGuard", Vector3.new(0.12, hs.Y * 0.4, 0.08), CFrame.new(0, 0, -(hs.Z / 2 + 0.12)), c, METAL)
			add("helmet", head, "NeckGuard", Vector3.new(hs.X + 0.14, hs.Y * 0.5, 0.1), CFrame.new(0, -top * 0.15, hs.Z / 2 + 0.12) * CFrame.Angles(math.rad(10), 0, 0), shade(c, 0.85), METAL)
			add("helmet", head, "Spike", Vector3.new(0.16, 0.4, 0.16), CFrame.new(0, top + 0.35, 0), shade(c, 1.1), METAL)
			-- 챙 둘레 징 여섯 + 꼭대기 붉은 술
			for k = 0, 5 do
				local a = k / 6 * math.pi * 2
				add("helmet", head, "Rivet", Vector3.new(0.1, 0.1, 0.1), CFrame.new(math.sin(a) * (hs.X / 2 + 0.1), top * 0.45, math.cos(a) * (hs.Z / 2 + 0.1)), GOLD, METAL, BALL)
			end
			add("helmet", head, "Tuft", Vector3.new(0.22, 0.4, 0.22), CFrame.new(0, top + 0.6, 0.06) * CFrame.Angles(math.rad(-20), 0, 0), RED, FAB)
		elseif look == "xuan" then
			-- 현철 투구: 검푸른 쇠 투구 + 위로 휜 두 뿔 + 이마 금빛 용판 + 볼가리개 + 뒤로 흩날리는 붉은 갈기
			add("helmet", head, "Dome", Vector3.new(hs.X + 0.22, hs.Y * 0.48, hs.Z + 0.22), CFrame.new(0, top * 0.62, 0), c, METAL)
			add("helmet", head, "Brim", Vector3.new(hs.X + 0.42, 0.12, hs.Z + 0.42), CFrame.new(0, top * 0.24, 0), shade(c, 0.7), METAL)
			add("helmet", head, "BrowPlate", Vector3.new(hs.X * 0.56, 0.34, 0.08), CFrame.new(0, top * 0.52, -(hs.Z / 2 + 0.15)), GOLD, METAL)
			add("helmet", head, "BrowGem", Vector3.new(0.14, 0.14, 0.06), CFrame.new(0, top * 0.52, -(hs.Z / 2 + 0.2)), RED, NEON)
			for _, sx in ipairs({ -1, 1 }) do
				add("helmet", head, "Cheek", Vector3.new(0.08, hs.Y * 0.5, hs.Z * 0.5), CFrame.new(sx * (hs.X / 2 + 0.1), -top * 0.05, -hs.Z * 0.1), shade(c, 0.85), METAL)
				local base = CFrame.new(sx * hs.X * 0.32, top * 0.9, -hs.Z * 0.12)
				add("helmet", head, "Horn", Vector3.new(0.14, 0.55, 0.14), base * CFrame.Angles(0, 0, math.rad(sx * -32)) * CFrame.new(0, 0.25, 0), GOLD, METAL)
				add("helmet", head, "HornTip", Vector3.new(0.1, 0.4, 0.1), base * CFrame.Angles(0, 0, math.rad(sx * -32)) * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(sx * 40)) * CFrame.new(0, 0.18, 0), GOLD, METAL)
			end
			add("helmet", head, "Mane", Vector3.new(0.3, 0.9, 0.7), CFrame.new(0, top * 0.8, hs.Z / 2 + 0.2) * CFrame.Angles(math.rad(35), 0, 0), RED, FAB)
		else -- crest
			add("helmet", head, "Dome", Vector3.new(hs.X + 0.2, hs.Y * 0.46, hs.Z + 0.2), CFrame.new(0, top * 0.62, 0), c, METAL)
			add("helmet", head, "Brim", Vector3.new(hs.X + 0.4, 0.12, hs.Z + 0.4), CFrame.new(0, top * 0.24, 0), RED, METAL)
			add("helmet", head, "BrowPlate", Vector3.new(hs.X * 0.5, 0.3, 0.08), CFrame.new(0, top * 0.5, -(hs.Z / 2 + 0.14)), c, METAL)
			for _, sx in ipairs({ -1, 1 }) do
				add("helmet", head, "Wing", Vector3.new(0.06, 0.7, 0.42), CFrame.new(sx * (hs.X / 2 + 0.14), top * 0.8, 0.05) * CFrame.Angles(0, 0, math.rad(sx * -24)), c, METAL)
			end
			add("helmet", head, "PlumeBase", Vector3.new(0.3, 0.2, 0.3), CFrame.new(0, top + 0.28, 0), c, METAL)
			add("helmet", head, "Plume", Vector3.new(0.28, 0.9, 0.5), CFrame.new(0, top + 0.72, 0.18) * CFrame.Angles(math.rad(-25), 0, 0), RED, FAB)
		end
	end

	-- 투구를 쓰면 직업 복식의 머리 장식(Costumes: 머리띠·도관·삿갓·관)도 치운다
	if items.helmet then
		for _, d in ipairs(folder:GetChildren()) do
			if HEAD_COSTUME[d.Name] then
				d:Destroy()
			end
		end
	end
	-- 투구를 쓰면 아바타의 머리카락·모자 액세서리를 숨긴다 (투구를 뚫고 나오지 않게). 벗으면 되돌린다
	local char = head and head.Parent
	if char then
		for _, acc in ipairs(char:GetChildren()) do
			local h = acc:IsA("Accessory") and acc:FindFirstChild("Handle")
			if h and (acc.AccessoryType == Enum.AccessoryType.Hair or acc.AccessoryType == Enum.AccessoryType.Hat
				or h:FindFirstChild("HairAttachment") or h:FindFirstChild("HatAttachment")
				or h:FindFirstChild("FaceFrontAttachment") or h:FindFirstChild("FaceCenterAttachment")) then
				if h:GetAttribute("LCBaseT") == nil then
					h:SetAttribute("LCBaseT", h.Transparency)
				end
				h.Transparency = items.helmet and 1 or h:GetAttribute("LCBaseT")
			end
		end
	end

	---------------------------------------------------------------- 목걸이
	it = items.necklace
	if it and ctx.r15 then
		-- 3D 목걸이 (2026-12-28, 예전엔 가슴에 그린 무늬): 어깨 위에서 가슴 가운데로 내려오는 V자 줄 + 펜던트
		--   bead 구리 구슬 꿰미 · chain 은 사슬 + 둥근 메달(혈룡: 용 이빨 둘 + 붉은 보주) · bi 붉은 끈 + 옥 벽(천마: 검붉은 옥 + 금 테)
		local c = it.def.color
		local look = it.def.look or "bead"
		local lv = it.def.level or 1
		local fz = front - 0.035
		local top = Vector3.new(ts.X * 0.2, ts.Y / 2 - 0.02, fz + 0.02)
		local tip = Vector3.new(0, ts.Y * 0.16, fz)
		local function along(t, sx)
			local a = Vector3.new(sx * top.X, top.Y, top.Z)
			return a:Lerp(tip, t)
		end
		local function cord(col, mat, w)
			for _, sx in ipairs({ -1, 1 }) do
				local a, b = along(0, sx), along(0.86, sx)
				add("necklace", torso, "NeckCord", Vector3.new(w or 0.05, w or 0.05, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), col, mat or FAB)
			end
		end
		local pend = CFrame.new(tip)
		if look == "bead" then
			-- 나무·구리 구슬을 줄줄이 꿴 꿰미 + 가운데 큰 구리 구슬
			for _, sx in ipairs({ -1, 1 }) do
				for k = 0, 5 do
					local t = k / 6
					add("necklace", torso, "Bead", Vector3.new(0.12, 0.12, 0.12), CFrame.new(along(t, sx)), k % 2 == 0 and c or rgb(120, 80, 50), k % 2 == 0 and METAL or WOOD, BALL)
				end
			end
			add("necklace", torso, "BigBead", Vector3.new(0.22, 0.22, 0.22), pend * CFrame.new(0, -0.04, -0.03), c, METAL, BALL)
			add("necklace", torso, "Tassel", Vector3.new(0.06, 0.28, 0.04), pend * CFrame.new(0, -0.27, -0.02), RED, FAB)
		elseif look == "chain" then
			-- 사슬: 고리를 엇갈려 이은 은빛 줄
			for _, sx in ipairs({ -1, 1 }) do
				for k = 0, 6 do
					local t = (k + 0.5) / 7 * 0.88
					local a, b = along(t - 0.05, sx), along(t + 0.05, sx)
					add("necklace", torso, "Link", Vector3.new(0.07, k % 2 == 0 and 0.04 or 0.09, (b - a).Magnitude + 0.02), CFrame.lookAt((a + b) / 2, b), lv >= 30 and GOLD or rgb(214, 218, 228), METAL)
				end
			end
			if lv >= 30 then
				-- 혈룡: 금 고리에 매단 용 이빨 둘 + 붉은 보주
				for _, sx in ipairs({ -1, 1 }) do
					add("necklace", torso, "Fang", Vector3.new(0.08, 0.3, 0.07), pend * CFrame.new(sx * 0.1, -0.16, -0.03) * CFrame.Angles(0, 0, math.rad(sx * 14)), rgb(244, 236, 214), SM)
				end
				add("necklace", torso, "Orb", Vector3.new(0.2, 0.2, 0.2), pend * CFrame.new(0, -0.08, -0.06), c, NEON, BALL)
				add("necklace", torso, "OrbCap", Vector3.new(0.14, 0.06, 0.14), pend * CFrame.new(0, 0.04, -0.06), GOLD, METAL)
			else
				-- 은: 둥근 메달 + 푸른 돌
				local disc = pend * CFrame.new(0, -0.1, -0.02) * CFrame.Angles(0, math.rad(90), 0)
				add("necklace", torso, "Medal", Vector3.new(0.04, 0.3, 0.3), disc, rgb(214, 218, 228), METAL, CYL)
				add("necklace", torso, "MedalRim", Vector3.new(0.03, 0.34, 0.34), disc * CFrame.new(0.01, 0, 0), rgb(160, 166, 180), METAL, CYL)
				add("necklace", torso, "MedalGem", Vector3.new(0.05, 0.12, 0.12), disc * CFrame.new(-0.02, 0, 0), rgb(90, 160, 240), Mat.Glass, CYL)
			end
		else -- bi: 옥 벽 (가운데 구멍 난 둥근 옥판)
			local demon = lv >= 28
			cord(demon and rgb(40, 20, 22) or RED, FAB, 0.06)
			local disc = pend * CFrame.new(0, -0.14, -0.02) * CFrame.Angles(0, math.rad(90), 0)
			local jade = add("necklace", torso, "Bi", Vector3.new(0.05, 0.4, 0.4), disc, c, Mat.Glass, CYL)
			if jade then
				jade.Transparency = 0.1
			end
			add("necklace", torso, "BiHole", Vector3.new(0.06, 0.13, 0.13), disc * CFrame.new(-0.005, 0, 0), shade(c, 0.45), Mat.Glass, CYL)
			if demon or lv >= 26 then
				add("necklace", torso, "BiRim", Vector3.new(0.04, 0.45, 0.45), disc * CFrame.new(0.012, 0, 0), demon and rgb(40, 20, 22) or GOLD, METAL, CYL)
			end
			if demon then
				add("necklace", torso, "BiGlow", Vector3.new(0.065, 0.08, 0.08), disc * CFrame.new(-0.01, 0, 0), rgb(255, 60, 60), NEON, CYL)
			end
			add("necklace", torso, "Knot", Vector3.new(0.12, 0.1, 0.06), pend * CFrame.new(0, 0.08, -0.02), demon and GOLD or RED, FAB)
			add("necklace", torso, "Tassel", Vector3.new(0.07, 0.3, 0.05), pend * CFrame.new(0, -0.52, -0.02), demon and rgb(150, 20, 30) or RED, FAB)
		end
	elseif it then
		local c = it.def.color
		local look = it.def.look or "bead"
		local y = ts.Y / 2 - 0.4
		if look == "bead" then
			add("necklace", torso, "Bead", Vector3.new(0.32, 0.32, 0.32), CFrame.new(0, y, front - 0.06), c, METAL, BALL)
			for k = 1, 3 do
				for _, sx in ipairs({ -1, 1 }) do
					add("necklace", torso, "Bead", Vector3.new(0.16, 0.16, 0.16), CFrame.new(sx * k * 0.15, y + k * 0.11, front - 0.05), k % 2 == 0 and c or rgb(120, 80, 50), WOOD, BALL)
				end
			end
		elseif look == "chain" then
			for _, sx in ipairs({ -1, 1 }) do
				add("necklace", torso, "Chain", Vector3.new(0.06, 0.5, 0.04), CFrame.new(sx * 0.18, y + 0.2, front - 0.04) * CFrame.Angles(0, 0, math.rad(sx * 35)), c, METAL)
			end
			add("necklace", torso, "Pendant", Vector3.new(0.24, 0.32, 0.08), CFrame.new(0, y - 0.04, front - 0.06) * CFrame.Angles(0, 0, math.rad(45)), c, METAL)
		else -- bi: 옥 벽 (가운데 구멍 난 둥근 옥판)
			local disc = CFrame.new(0, y - 0.05, front - 0.06) * CFrame.Angles(0, math.rad(90), 0)
			add("necklace", torso, "Bi", Vector3.new(0.07, 0.46, 0.46), disc, c, Mat.Glass, CYL)
			add("necklace", torso, "BiHole", Vector3.new(0.08, 0.16, 0.16), disc, shade(c, 0.5), Mat.Glass, CYL)
			add("necklace", torso, "Cord", Vector3.new(0.05, 0.4, 0.04), CFrame.new(0, y + 0.3, front - 0.04), RED, FAB)
		end
	end

	---------------------------------------------------------------- 망토
	it = items.cloak
	if it and ctx.r15 then
		-- 얇은 천 한 장: 어깨 폭만큼, 어깨선에서 늘어뜨리고 등에 살짝 떠 있다. 무늬(단·깃·주름)는 뒷면 그림
		local c = it.def.color
		local look = it.def.look or "short"
		local len = (look == "short") and ts.Y * 1.45 or ts.Y * 2.0
		local cw = ts.X * 0.8
		local hinge = CFrame.new(0, ts.Y / 2 - 0.04, back + 0.02) * CFrame.Angles(math.rad(-6), 0, 0)
		-- 가운데 판은 위아래 세 마디: 마디마다 경첩이 있어 아래로 갈수록 물결치며 펄럭인다 (무늬는 Texture로 이어 붙인다)
		local SEG = 3
		local segLen = len / SEG
		local cape = add("cloak", torso, "Cape", Vector3.new(cw, segLen, 0.05), hinge * CFrame.new(0, -segLen / 2, 0), c, FAB)
		-- 경첩: 용접 대신 어깨선 Motor6D (CapeClient가 걷기·달리기·떨어짐·바람에 따라 Transform을 바꾼다).
		--   옆자락은 따로 경첩을 달아 가운데 판과 조금 다르게 흔들린다 (천처럼)
		local function hingeJoint(part, at, side, seg, parent)
			local wc = part:FindFirstChildOfClass("WeldConstraint")
			if wc then
				wc:Destroy()
			end
			local p0 = parent or torso
			local m = Instance.new("Motor6D")
			m.Name = "CapeHinge"
			m.Part0 = p0
			m.Part1 = part
			local world = ctx.F(torso) * at
			m.C0 = p0.CFrame:Inverse() * world
			m.C1 = part.CFrame:Inverse() * world
			m:SetAttribute("Side", side)
			m:SetAttribute("Seg", seg or 1)
			m:SetAttribute("Len", len)
			m.Parent = part
			game:GetService("CollectionService"):AddTag(m, "LCCape")
		end
		-- 망토 무늬: 마디마다 전체 그림의 제 몫(위·가운데·아래)만 보이게 Texture를 밀어 붙인다
		local function capeTex(part, i)
			local id = OV["cape_" .. look]
			if not id then
				return
			end
			local t = Instance.new("Texture")
			t.Name = "LCCapeTex"
			t.Texture = "rbxassetid://" .. id
			t.Face = N.Back
			t.StudsPerTileU = cw
			t.StudsPerTileV = len
			t.OffsetStudsV = (i - 1) * segLen
			t.Parent = part
		end
		if cape then
			hingeJoint(cape, hinge, 0, 1)
			capeTex(cape, 1)
			local prev = cape
			local segs = { cape }
			for i = 2, SEG do
				local seg = add("cloak", torso, "CapeSeg", Vector3.new(cw, segLen + 0.02, 0.05), hinge * CFrame.new(0, -segLen * (i - 0.5), 0), c, FAB)
				if seg then
					hingeJoint(seg, hinge * CFrame.new(0, -segLen * (i - 1), 0), 0, i, prev)
					capeTex(seg, i)
					prev = seg
					segs[i] = seg
				end
			end
			-- 양옆 자락: 어깨 끝에서 아래로 갈수록 바깥으로 퍼지고 몸 옆을 살짝 감싼다 (위는 가운데 판 밑에 겹쳐 숨는다)
			--   → 뒤에서 보면 어깨는 좁고 밑단은 넓은 망토 모양 (단 색 띠까지)
			local HEM = { short = rgb(76, 56, 36), long = rgb(90, 72, 50), silkworm = GOLD, crane = BLACK }
			local sw = ts.X * 0.3
			-- 옆자락도 가운데 판과 같은 세 마디로 나눠 마디마다 같은 높이의 가운데 마디에 붙인다 (한 장의 천처럼 같이 펄럭인다)
			local sideLen = len * 0.96 / SEG
			local function stick(part, to)
				local wc = part and part:FindFirstChildOfClass("WeldConstraint")
				if wc and to then
					wc.Part0 = to
				end
			end
			for _, sx in ipairs({ -1, 1 }) do
				local base = hinge * CFrame.new(sx * (cw / 2 - 0.22), 0, -0.03) * CFrame.Angles(0, math.rad(sx * 14), math.rad(sx * 7))
				local last
				for i = 1, SEG do
					local sp = add("cloak", torso, "CapeSide", Vector3.new(sw, sideLen + 0.02, 0.05), base * CFrame.new(sx * sw / 2, -sideLen * (i - 0.5), 0), shade(c, 0.92), FAB)
					stick(sp, segs[i])
					last = sp
				end
				local hem = add("cloak", torso, "CapeSideHem", Vector3.new(sw, len * 0.06, 0.06), base * CFrame.new(sx * sw / 2, -len * 0.93, 0), HEM[look] or shade(c, 0.6), FAB)
				stick(hem, last)
			end
			-- 어깨에 걸치는 깃 (앞에서 보이는 얇은 띠)
			add("cloak", torso, "CapeCollar", Vector3.new(ts.X * 0.7, 0.1, ts.Z * 0.55), CFrame.new(0, ts.Y / 2 + 0.03, ts.Z * 0.2), shade(c, 0.75), FAB)
		end
	elseif it then
		local c = it.def.color
		local look = it.def.look or "short"
		if look == "short" then
			add("cloak", torso, "Cape", Vector3.new(ts.X * 0.95, ts.Y * 1.25, 0.1), CFrame.new(0, -ts.Y * 0.1, back + 0.08) * CFrame.Angles(math.rad(6), 0, 0), c, FAB)
			add("cloak", torso, "CapeClasp", Vector3.new(ts.X * 0.8, 0.18, 0.22), CFrame.new(0, ts.Y / 2 - 0.02, back - 0.02), shade(c, 0.7), FAB)
			add("cloak", torso, "Hem", Vector3.new(ts.X * 0.97, 0.1, 0.12), CFrame.new(0, -ts.Y * 0.72, back + 0.16) * CFrame.Angles(math.rad(6), 0, 0), shade(c, 0.6), FAB)
			for _, sx in ipairs({ -1, 1 }) do
				add("cloak", torso, "ClaspPin", Vector3.new(0.16, 0.16, 0.16), CFrame.new(sx * ts.X * 0.36, ts.Y / 2 - 0.02, front + 0.02), IRON, METAL, BALL)
			end
		elseif look == "long" then
			add("cloak", torso, "Cape", Vector3.new(ts.X * 1.05, ts.Y * 2.1, 0.1), CFrame.new(0, -ts.Y * 0.52, back + 0.14) * CFrame.Angles(math.rad(7), 0, 0), c, FAB)
			add("cloak", torso, "Collar", Vector3.new(ts.X * 0.86, 0.36, 0.5), CFrame.new(0, ts.Y / 2 + 0.05, back - 0.12), shade(c, 0.8), FAB)
			add("cloak", torso, "Hem", Vector3.new(ts.X * 1.07, 0.14, 0.12), CFrame.new(0, -ts.Y * 1.55, back + 0.26) * CFrame.Angles(math.rad(7), 0, 0), shade(c, 0.6), FAB)
			-- 목 앞 매듭 + 늘어진 끈 두 가닥
			add("cloak", torso, "TieKnot", Vector3.new(0.26, 0.26, 0.26), CFrame.new(0, ts.Y / 2 - 0.12, front - 0.06), shade(c, 0.7), FAB, BALL)
			for _, sx in ipairs({ -1, 1 }) do
				add("cloak", torso, "Tie", Vector3.new(0.1, 0.6, 0.04), CFrame.new(sx * 0.1, ts.Y / 2 - 0.5, front - 0.07) * CFrame.Angles(0, 0, math.rad(sx * 8)), shade(c, 0.7), FAB)
			end
		elseif look == "silkworm" then
			-- 천잠사 피풍의: 은은한 비단 긴 망토 + 금실 단 + 등의 구름 무늬 띠 + 양옆에 늘어진 비단 끈
			add("cloak", torso, "Cape", Vector3.new(ts.X * 1.1, ts.Y * 2.2, 0.1), CFrame.new(0, -ts.Y * 0.56, back + 0.14) * CFrame.Angles(math.rad(7), 0, 0), c, Mat.Glass).Transparency = 0.08
			add("cloak", torso, "Collar", Vector3.new(ts.X * 0.9, 0.36, 0.5), CFrame.new(0, ts.Y / 2 + 0.05, back - 0.12), GOLD, FAB)
			add("cloak", torso, "CloudBand", Vector3.new(ts.X * 1.11, 0.22, 0.12), CFrame.new(0, -ts.Y * 0.3, back + 0.2) * CFrame.Angles(math.rad(7), 0, 0), rgb(120, 160, 220), FAB)
			add("cloak", torso, "Hem", Vector3.new(ts.X * 1.12, 0.16, 0.12), CFrame.new(0, -ts.Y * 1.64, back + 0.28) * CFrame.Angles(math.rad(7), 0, 0), GOLD, FAB)
			for _, sx in ipairs({ -1, 1 }) do
				add("cloak", torso, "Ribbon", Vector3.new(0.12, ts.Y * 1.6, 0.04), CFrame.new(sx * ts.X * 0.5, -ts.Y * 0.4, back + 0.06) * CFrame.Angles(math.rad(5), 0, math.rad(sx * 4)), rgb(200, 60, 80), FAB)
			end
		else -- crane: 학창의 (흰 바탕 + 검은 테 + 양옆으로 벌어진 자락)
			add("cloak", torso, "Cape", Vector3.new(ts.X * 1.0, ts.Y * 2.0, 0.1), CFrame.new(0, -ts.Y * 0.48, back + 0.14) * CFrame.Angles(math.rad(7), 0, 0), c, FAB)
			for _, sx in ipairs({ -1, 1 }) do
				add("cloak", torso, "Wing", Vector3.new(ts.X * 0.4, ts.Y * 1.7, 0.08), CFrame.new(sx * ts.X * 0.62, -ts.Y * 0.38, back + 0.05) * CFrame.Angles(math.rad(6), sx * math.rad(-25), sx * math.rad(-6)), c, FAB)
				add("cloak", torso, "WingTrim", Vector3.new(0.1, ts.Y * 1.7, 0.1), CFrame.new(sx * ts.X * 0.8, -ts.Y * 0.38, back + 0.0) * CFrame.Angles(math.rad(6), sx * math.rad(-25), sx * math.rad(-6)), BLACK, FAB)
			end
			add("cloak", torso, "Hem", Vector3.new(ts.X * 1.02, 0.18, 0.12), CFrame.new(0, -ts.Y * 1.45, back + 0.26) * CFrame.Angles(math.rad(7), 0, 0), BLACK, FAB)
			add("cloak", torso, "Collar", Vector3.new(ts.X * 0.8, 0.26, 0.44), CFrame.new(0, ts.Y / 2 + 0.02, back - 0.12), BLACK, FAB)
		end
	end

	---------------------------------------------------------------- 벨트
	it = items.belt
	if it and ctx.r15 then
		-- 허리(LowerTorso) 네 면에 띠(아이템 색) + 앞면 장식(버클·매듭·금 띠판)
		local look = it.def.look or "leather"
		decal(waist, SIDES, "belt_band_tint", it.def.color, 2)
		decal(waist, { N.Front }, "belt_" .. look .. "_fix", nil, 3)
		local g = add("belt", waist, "GlowAnchor", Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, 0, -ws.Z / 2), it.def.color)
		if g then
			g.Transparency = 1
		end
	elseif it then
		local c = it.def.color
		local look = it.def.look or "leather"
		local y = ctx.r15 and 0 or -ts.Y * 0.36
		local wz = (ctx.r15 and ws.Z or ts.Z) + 0.34
		local wx = (ctx.r15 and ws.X or ts.X) + 0.34
		add("belt", waist, "Belt", Vector3.new(wx, 0.3, wz), CFrame.new(0, y, 0), c, look == "silk" and FAB or LEATHER)
		if look == "leather" then
			add("belt", waist, "Buckle", Vector3.new(0.34, 0.3, 0.06), CFrame.new(0, y, -wz / 2 - 0.03), IRON, METAL)
			-- 옆구리 가죽 주머니
			add("belt", waist, "Pouch", Vector3.new(0.4, 0.42, 0.24), CFrame.new(wx / 2 - 0.1, y - 0.24, -0.1), shade(c, 0.85), LEATHER)
			add("belt", waist, "PouchFlap", Vector3.new(0.42, 0.14, 0.26), CFrame.new(wx / 2 - 0.1, y - 0.04, -0.1), shade(c, 0.65), LEATHER)
		elseif look == "silk" then
			add("belt", waist, "Knot", Vector3.new(0.34, 0.3, 0.14), CFrame.new(-0.3, y, -wz / 2 - 0.05), shade(c, 0.85), FAB)
			for _, dx in ipairs({ -0.4, -0.2 }) do
				add("belt", waist, "SashTail", Vector3.new(0.16, 1.0, 0.04), CFrame.new(dx, y - 0.6, -wz / 2 - 0.06) * CFrame.Angles(0, 0, math.rad(dx * 25)), c, FAB)
			end
		else -- gold: 금 띠판 + 옥 패물
			for k = -2, 2 do
				add("belt", waist, "BeltPlate", Vector3.new(0.3, 0.26, 0.06), CFrame.new(k * 0.4, y, -wz / 2 - 0.03), GOLD, METAL)
			end
			local disc = CFrame.new(0.5, y - 0.5, -wz / 2 - 0.05) * CFrame.Angles(0, math.rad(90), 0)
			add("belt", waist, "Pendant", Vector3.new(0.06, 0.4, 0.4), disc, JADE, Mat.Glass, CYL)
			add("belt", waist, "Tassel", Vector3.new(0.08, 0.5, 0.06), CFrame.new(0.5, y - 0.95, -wz / 2 - 0.05), RED, FAB)
		end
	end

	---------------------------------------------------------------- 신발
	it = items.boots
	if it and ctx.r15 then
		-- 정강이 아래쪽 장화목 + 발 전체를 아이템 색으로, 모양별 장식(끈·쇠 정강이판·구름 테)은 제 색
		local c = it.def.color
		local look = it.def.look or "low"
		for i, foot in ipairs(ctx.feet) do
			local leg = ctx.legs[i]
			decal(leg, SIDES, "boot_shaft_tint", c, 2)
			decal(foot, { N.Front, N.Back, N.Left, N.Right, N.Top }, "boot_foot_tint", c, 2)
			if look == "war" then
				decal(leg, { N.Front }, "boot_war_fix", nil, 3)
			elseif look == "cloud" then
				decal(leg, SIDES, "boot_cloud_fix", nil, 3)
				decal(foot, { N.Front }, "boot_cloudtoe_fix", nil, 3)
			else
				decal(leg, SIDES, "boot_low_fix", nil, 3)
			end
			local g = add("boots", foot, "GlowAnchor", Vector3.new(0.2, 0.2, 0.2), CFrame.new(), c)
			if g then
				g.Transparency = 1
			end
		end
	elseif it then
		local c = it.def.color
		local look = it.def.look or "low"
		for i, foot in ipairs(ctx.feet) do
			local fs = foot.Size
			local h = math.min(fs.Y, 0.9)
			add("boots", foot, "Boot", Vector3.new(fs.X + 0.1, h, fs.Z + 0.1), CFrame.new(0, -(fs.Y / 2 - h / 2), 0), c, LEATHER)
			if look == "low" then
				-- 발등 끈과 발목 덧댐
				add("boots", foot, "Strap", Vector3.new(fs.X + 0.14, 0.1, 0.14), CFrame.new(0, -(fs.Y / 2 - h * 0.7), -fs.Z * 0.15), shade(c, 0.6), LEATHER)
				add("boots", foot, "Cuff", Vector3.new(fs.X + 0.16, 0.14, fs.Z + 0.16), CFrame.new(0, -(fs.Y / 2 - h + 0.07), 0), shade(c, 0.75), LEATHER)
			elseif look == "war" then
				add("boots", foot, "ToeCap", Vector3.new(fs.X + 0.14, h * 0.6, 0.18), CFrame.new(0, -(fs.Y / 2 - h * 0.3), -(fs.Z / 2 + 0.06)), IRON, METAL)
				local leg = ctx.legs[i]
				if leg then
					add("boots", leg, "Greave", Vector3.new(leg.Size.X + 0.1, leg.Size.Y * 0.7, 0.12), CFrame.new(0, -leg.Size.Y * 0.1, -(leg.Size.Z / 2 + 0.2)), IRON, METAL)
					add("boots", leg, "Shaft", Vector3.new(leg.Size.X + 0.18, leg.Size.Y * 0.45, leg.Size.Z + 0.18), CFrame.new(0, -leg.Size.Y * 0.28, 0), c, LEATHER)
				end
			elseif look == "cloud" then
				-- 운리화: 위로 들린 코 + 구름무늬 테
				add("boots", foot, "UpToe", Vector3.new(fs.X * 0.6, 0.3, 0.34), CFrame.new(0, -(fs.Y / 2 - h * 0.55), -(fs.Z / 2 + 0.12)) * CFrame.Angles(math.rad(35), 0, 0), c, FAB)
				add("boots", foot, "CloudTrim", Vector3.new(fs.X + 0.16, 0.1, fs.Z + 0.16), CFrame.new(0, -(fs.Y / 2 - h + 0.05), 0), rgb(240, 240, 246), FAB)
			end
		end
	end

	---------------------------------------------------------------- 보조 칸: 직업 전용 물건 (방패 대신)
	it = items.shield
	local OFFHAND = { quiver = true, gourd = true, mirror = true, seal = true, flute = true, bells = true }
	if it and OFFHAND[it.def.look] and torso and waist then
		local c = it.def.color
		local look = it.def.look
		local wsz = ctx.ws
		local wback = wsz.Z / 2
		if look == "quiver" then
			-- 화살통: 등 오른쪽에 비스듬히 메고, 위로 화살 깃이 삐죽 나온다.
			--   망토를 두르면 망토가 화살통을 뚫고 펄럭이므로 오른쪽 허리에 찬다 (작게, 깃은 앞쪽 위로)
			local body, at, k = torso, CFrame.new(ts.X * 0.22, -ts.Y * 0.05, back + 0.34) * CFrame.Angles(0, 0, math.rad(-18)), 1
			if hasCape then
				body, at, k = waist, CFrame.new(wsz.X / 2 + 0.32, -0.55, 0.05) * CFrame.Angles(math.rad(-18), 0, math.rad(6)), 0.75
			end
			add("shield", body, "Quiver", Vector3.new(0.62, 2.1, 0.62) * k, at, c, LEATHER, nil)
			add("shield", body, "QuiverRim", Vector3.new(0.72, 0.16, 0.72) * k, at * CFrame.new(0, 1.04 * k, 0), shade(c, 0.55), METAL)
			add("shield", body, "QuiverBand", Vector3.new(0.68, 0.12, 0.68) * k, at * CFrame.new(0, -0.6 * k, 0), GOLD, METAL)
			add("shield", body, "QuiverBottom", Vector3.new(0.68, 0.14, 0.68) * k, at * CFrame.new(0, -1.04 * k, 0), shade(c, 0.55), METAL)
			if not hasCape then
				add("shield", torso, "QuiverStrap", Vector3.new(0.14, ts.Y * 1.15, 0.06), CFrame.new(0, 0, back + 0.04) * CFrame.Angles(0, 0, math.rad(38)), shade(c, 0.7), LEATHER)
			end
			for i, x in ipairs({ -0.16, 0.12, 0.0, 0.2 }) do
				local z = (i % 2 == 0) and 0.12 or -0.1
				add("shield", body, "Arrow", Vector3.new(0.05, 0.7, 0.05) * k, at * CFrame.new(x * k, 1.35 * k, z * k), rgb(120, 86, 50), WOOD)
				add("shield", body, "Fletch", Vector3.new(0.04, 0.34, 0.18) * k, at * CFrame.new(x * k, 1.55 * k, z * k), i % 2 == 0 and rgb(240, 236, 226) or RED, FAB)
			end
		elseif look == "gourd" then
			-- 호리병: 오른쪽 허리에 붉은 끈으로 매단다
			local at = CFrame.new(wsz.X / 2 + 0.22, -0.25, 0.05)
			add("shield", waist, "GourdBottom", Vector3.new(0.72, 0.72, 0.72), at * CFrame.new(0, -0.25, 0), c, WOOD, BALL)
			add("shield", waist, "GourdTop", Vector3.new(0.5, 0.5, 0.5), at * CFrame.new(0, 0.28, 0), c, WOOD, BALL)
			add("shield", waist, "GourdWaist", Vector3.new(0.3, 0.2, 0.3), at * CFrame.new(0, 0.05, 0), RED, FAB)
			add("shield", waist, "GourdNeck", Vector3.new(0.2, 0.18, 0.2), at * CFrame.new(0, 0.58, 0), shade(c, 0.8), WOOD)
			add("shield", waist, "GourdCord", Vector3.new(0.06, 0.4, 0.06), at * CFrame.new(-0.12, 0.75, 0), RED, FAB)
		elseif look == "mirror" then
			-- 팔괘경: 왼쪽 허리에 매단 둥근 거울, 둘레에 여덟 괘
			local at = CFrame.new(-(wsz.X / 2 + 0.1), -0.15, -0.1)
			add("shield", waist, "Mirror", Vector3.new(0.1, 0.95, 0.95), at, c, METAL, CYL)
			add("shield", waist, "MirrorFace", Vector3.new(0.04, 0.55, 0.55), at * CFrame.new(-0.05, 0, 0), rgb(220, 236, 240), Mat.Glass, CYL)
			for k = 0, 7 do
				local a = k / 8 * math.pi * 2
				add("shield", waist, "Trigram", Vector3.new(0.05, 0.1, 0.2), at * CFrame.new(-0.05, math.cos(a) * 0.38, math.sin(a) * 0.38) * CFrame.Angles(a, 0, 0), BLACK, SM)
			end
			add("shield", waist, "MirrorTassel", Vector3.new(0.06, 0.5, 0.06), at * CFrame.new(0, -0.7, 0), RED, FAB)
		elseif look == "seal" then
			-- 태극 법인: 왼쪽 허리에 옥 도장과 붉은 술, 은은한 빛
			local at = CFrame.new(-(wsz.X / 2 + 0.2), -0.25, 0)
			add("shield", waist, "Seal", Vector3.new(0.5, 0.5, 0.5), at, c, Mat.Glass)
			add("shield", waist, "SealKnob", Vector3.new(0.3, 0.3, 0.3), at * CFrame.new(0, 0.38, 0), GOLD, METAL, BALL)
			add("shield", waist, "SealCord", Vector3.new(0.06, 0.35, 0.06), at * CFrame.new(0, 0.62, 0), RED, FAB)
			add("shield", waist, "SealTassel", Vector3.new(0.14, 0.55, 0.14), at * CFrame.new(0, -0.55, 0), RED, FAB)
			local glow = add("shield", waist, "SealGlow", Vector3.new(0.52, 0.06, 0.52), at * CFrame.new(0, -0.26, 0), c, NEON)
			if glow then
				glow.Transparency = 0.3
			end
		elseif look == "flute" then
			-- 피리·옥소: 허리띠 뒤에 비스듬히 꽂고 끝에 술을 단다
			local at = CFrame.new(0, 0.05, wback + 0.12) * CFrame.Angles(0, 0, math.rad(62))
			if hasCape then
				-- 망토를 두르면 왼쪽 허리에 비스듬히 찬다 (등 뒤면 망토를 뚫는다)
				at = CFrame.new(-(wsz.X / 2 + 0.14), -0.35, 0) * CFrame.Angles(math.rad(24), 0, 0)
			end
			add("shield", waist, "Flute", Vector3.new(0.14, 1.9, 0.14), at, c, it.def.name == "옥소" and Mat.Glass or WOOD)
			for k = -1, 1 do
				add("shield", waist, "FluteNode", Vector3.new(0.17, 0.06, 0.17), at * CFrame.new(0, k * 0.5, 0), shade(c, 0.7), WOOD)
			end
			add("shield", waist, "FluteTassel", Vector3.new(0.12, 0.45, 0.12), at * CFrame.new(0, -1.15, 0), RED, FAB)
		elseif look == "bells" then
			-- 봉명 금령: 오른쪽 허리에 금방울 셋을 끈에 매단다
			for k, dz in ipairs({ -0.25, 0.05, 0.35 }) do
				local y = -0.35 - (k == 2 and 0.18 or 0)
				add("shield", waist, "BellCord", Vector3.new(0.05, 0.4 - y * 0.2, 0.05), CFrame.new(wsz.X / 2 + 0.12, y + 0.3, dz), RED, FAB)
				add("shield", waist, "Bell", Vector3.new(0.34, 0.34, 0.34), CFrame.new(wsz.X / 2 + 0.12, y, dz), c, METAL, BALL)
			end
		end
	elseif it and ctx.r15 and torso and torso.Parent and torso.Parent:FindFirstChild("LeftLowerArm") then
		-- 파트 방패 (2026-12-28, AI 메시 대신): 왼쪽 아래팔 바깥(-X)에 붙인다. 방패 면은 바깥을 본다 (원판 = Cylinder 축이 X)
		--   round 나무 원방패 · kite 철 연방패 · turtle 귀갑 방패 · xuan 현철 귀갑순 · demon 천마 귀순 (높을수록 크고 화려하게)
		local arm = torso.Parent:FindFirstChild("LeftLowerArm")
		local c = it.def.color
		local look = it.def.look or "round"
		local as = arm.Size
		local at = CFrame.new(-(as.X / 2 + 0.16), 0.08, 0)
		local function S(name, size, cf, col, mat, shape)
			return add("shield", arm, name, size, at * cf, col, mat, shape)
		end
		local o = CFrame.new(-0.09, 0, 0) -- 앞면 (바깥)
		if look == "round" then
			S("Shield", Vector3.new(0.16, 1.6, 1.6), CFrame.new(), c, WOOD, CYL)
			S("Rim", Vector3.new(0.12, 1.72, 1.72), CFrame.new(0.03, 0, 0), IRON, METAL, CYL)
			for _, dz in ipairs({ -0.38, 0, 0.38 }) do
				S("Plank", Vector3.new(0.03, 1.5 - math.abs(dz) * 0.8, 0.04), o * CFrame.new(0, 0, dz), shade(c, 0.6), WOOD)
			end
			S("BandH", Vector3.new(0.05, 0.1, 1.56), o, IRON, METAL)
			S("Boss", Vector3.new(0.18, 0.5, 0.5), o * CFrame.new(-0.04, 0, 0), IRON, METAL, CYL)
			S("BossCap", Vector3.new(0.26, 0.26, 0.26), o * CFrame.new(-0.12, 0, 0), shade(IRON, 1.2), METAL, BALL)
			for k = 0, 7 do
				local a = k / 8 * math.pi * 2
				S("Stud", Vector3.new(0.1, 0.1, 0.1), o * CFrame.new(0, math.cos(a) * 0.72, math.sin(a) * 0.72), IRON, METAL, BALL)
			end
		elseif look == "kite" then
			S("Shield", Vector3.new(0.14, 1.25, 1.15), CFrame.new(0, 0.25, 0), c, METAL)
			S("Point", Vector3.new(0.14, 0.82, 0.82), CFrame.new(0, -0.36, 0) * CFrame.Angles(math.rad(45), 0, 0), c, METAL)
			for _, dz in ipairs({ -1, 1 }) do
				S("RimSide", Vector3.new(0.17, 1.25, 0.07), CFrame.new(0, 0.25, dz * 0.575), GOLD, METAL)
				-- 뾰족한 아래 V자 두 변: (y -0.36, z ±0.58) → 끝 (y -0.94, z 0)
				S("RimPoint", Vector3.new(0.17, 0.84, 0.07), CFrame.new(0, -0.65, dz * 0.29) * CFrame.Angles(math.rad(dz * 45), 0, 0), GOLD, METAL)
			end
			S("RimTop", Vector3.new(0.17, 0.07, 1.2), CFrame.new(0, 0.88, 0), GOLD, METAL)
			S("Emblem", Vector3.new(0.05, 0.86, 0.5), o * CFrame.new(0, 0.2, 0), RED, METAL)
			-- 금빛 王 자 (범 이마 무늬)
			for _, b in ipairs({ { 0.48, 0.34 }, { 0.22, 0.26 }, { -0.06, 0.4 } }) do
				S("EmblemBar", Vector3.new(0.06, 0.08, b[2]), o * CFrame.new(-0.01, b[1], 0), GOLD, METAL)
			end
			S("EmblemStem", Vector3.new(0.06, 0.6, 0.08), o * CFrame.new(-0.01, 0.21, 0), GOLD, METAL)
			for _, p in ipairs({ { 0.75, -0.42 }, { 0.75, 0.42 }, { -0.1, -0.42 }, { -0.1, 0.42 } }) do
				S("Rivet", Vector3.new(0.1, 0.1, 0.1), o * CFrame.new(0, p[1], p[2]), GOLD, METAL, BALL)
			end
		elseif look == "turtle" then
			S("Shield", Vector3.new(0.2, 1.7, 1.7), CFrame.new(), c, WOOD, CYL)
			S("Rim", Vector3.new(0.14, 1.84, 1.84), CFrame.new(0.03, 0, 0), rgb(150, 110, 50), METAL, CYL)
			for k = 0, 5 do
				local a = k / 6 * math.pi * 2
				S("Scute", Vector3.new(0.07, 0.42, 0.42), o * CFrame.new(0, math.cos(a) * 0.5, math.sin(a) * 0.5) * CFrame.Angles(a + math.rad(45), 0, 0), shade(c, k % 2 == 0 and 0.78 or 0.9), WOOD)
			end
			S("Scute", Vector3.new(0.09, 0.5, 0.5), o * CFrame.new(-0.01, 0, 0) * CFrame.Angles(math.rad(45), 0, 0), shade(c, 1.15), WOOD)
			S("ScuteCore", Vector3.new(0.1, 0.18, 0.18), o * CFrame.new(-0.03, 0, 0) * CFrame.Angles(math.rad(45), 0, 0), rgb(150, 110, 50), METAL)
		elseif look == "xuan" then
			S("Shield", Vector3.new(0.2, 1.8, 1.8), CFrame.new(), c, METAL, CYL)
			S("Rim", Vector3.new(0.16, 1.96, 1.96), CFrame.new(0.03, 0, 0), GOLD, METAL, CYL)
			S("InnerRing", Vector3.new(0.05, 1.2, 1.2), o * CFrame.new(0.02, 0, 0), GOLD, METAL, CYL)
			S("InnerFace", Vector3.new(0.06, 1.1, 1.1), o * CFrame.new(0.01, 0, 0), shade(c, 1.2), METAL, CYL)
			for k = 0, 7 do
				local a = k / 8 * math.pi * 2
				S("Stud", Vector3.new(0.13, 0.13, 0.13), o * CFrame.new(0, math.cos(a) * 0.78, math.sin(a) * 0.78), GOLD, METAL, BALL)
			end
			S("Boss", Vector3.new(0.14, 0.5, 0.5), o * CFrame.new(-0.04, 0, 0), GOLD, METAL, CYL)
			S("DemonEye", Vector3.new(0.1, 0.24, 0.24), o * CFrame.new(-0.1, 0, 0), RED, NEON, CYL)
		else -- demon: 천마 귀순 (검붉은 방패, 작은 뿔과 마수 얼굴)
			S("Shield", Vector3.new(0.18, 1.3, 1.15), CFrame.new(0, 0.15, 0), c, METAL)
			S("Point", Vector3.new(0.18, 0.76, 0.76), CFrame.new(0, -0.42, 0) * CFrame.Angles(math.rad(45), 0, 0), c, METAL)
			S("Rim", Vector3.new(0.14, 1.4, 1.25), CFrame.new(0.03, 0.15, 0), rgb(28, 22, 24), METAL)
			S("RimPoint", Vector3.new(0.14, 0.84, 0.84), CFrame.new(0.03, -0.42, 0) * CFrame.Angles(math.rad(45), 0, 0), rgb(28, 22, 24), METAL)
			-- 마수 얼굴: 이마 금 판 + 치켜뜬 붉은 눈 + 송곳니
			S("Brow", Vector3.new(0.06, 0.14, 0.8), o * CFrame.new(0, 0.58, 0), GOLD, METAL)
			for _, dz in ipairs({ -1, 1 }) do
				S("Eye", Vector3.new(0.06, 0.08, 0.28), o * CFrame.new(-0.01, 0.36, dz * 0.22) * CFrame.Angles(math.rad(-dz * 20), 0, 0), rgb(255, 50, 40), NEON)
				S("Fang", Vector3.new(0.06, 0.28, 0.08), o * CFrame.new(-0.01, -0.12, dz * 0.14), rgb(240, 232, 214), SM)
				S("Horn", Vector3.new(0.1, 0.34, 0.1), CFrame.new(-0.02, 0.88, dz * 0.42) * CFrame.Angles(math.rad(dz * 25), 0, 0), rgb(40, 30, 30), METAL)
				S("HornTip", Vector3.new(0.07, 0.18, 0.07), CFrame.new(-0.02, 1.08, dz * 0.53) * CFrame.Angles(math.rad(dz * 40), 0, 0), rgb(200, 40, 40), METAL)
			end
			S("Gem", Vector3.new(0.07, 0.16, 0.16), o * CFrame.new(-0.02, 0.58, 0) * CFrame.Angles(math.rad(45), 0, 0), RED, NEON)
		end
	elseif it and ctx.lHand and SHIELD_MESH[it.def.look or "round"] and GearMeshes and GearMeshes:FindFirstChild(SHIELD_MESH[it.def.look or "round"][1]) then
		-- 메시 방패: 왼손 바깥(-X)을 보게 세운다 (메시 앞면 -Z → 손의 -X)
		local sm = SHIELD_MESH[it.def.look or "round"]
		local ls = ctx.ls
		-- 아래팔 바깥에 붙는 작은 방패 (예전의 0.6배, 손목보다 위)
		addMesh("shield", ctx.lHand, sm[1], "Y", sm[2] * 0.6, CFrame.new(-(ls.X / 2 + 0.14), ctx.handY + (ctx.r15 and 0.55 or 0.3), 0), CFrame.Angles(0, math.rad(90), 0))
	elseif it and ctx.lHand then
		local c = it.def.color
		local look = it.def.look or "round"
		if look == "demon" then
			look = "xuan"
		end
		local ls = ctx.ls
		local at = CFrame.new(-(ls.X / 2 + 0.2), ctx.handY, -0.2)
		if look == "round" then
			add("shield", ctx.lHand, "Shield", Vector3.new(0.2, 1.9, 1.9), at, c, WOOD, CYL)
			add("shield", ctx.lHand, "Rim", Vector3.new(0.14, 2.05, 2.05), at * CFrame.new(0.03, 0, 0), shade(c, 0.6), METAL, CYL)
			add("shield", ctx.lHand, "Boss", Vector3.new(0.5, 0.5, 0.5), at * CFrame.new(-0.12, 0, 0), IRON, METAL, BALL)
			-- 판자 이음선 + 테두리 징
			for _, dz in ipairs({ -0.45, 0, 0.45 }) do
				add("shield", ctx.lHand, "Plank", Vector3.new(0.04, 1.8, 0.04), at * CFrame.new(-0.11, 0, dz), shade(c, 0.6), WOOD)
			end
			for k = 0, 5 do
				local a = k / 6 * math.pi * 2
				add("shield", ctx.lHand, "Stud", Vector3.new(0.12, 0.12, 0.12), at * CFrame.new(-0.1, math.cos(a) * 0.86, math.sin(a) * 0.86), IRON, METAL, BALL)
			end
		elseif look == "kite" then
			add("shield", ctx.lHand, "Shield", Vector3.new(0.18, 2.2, 1.4), at, c, METAL)
			add("shield", ctx.lHand, "Point", Vector3.new(0.18, 0.7, 0.7), at * CFrame.new(0, -1.25, 0) * CFrame.Angles(math.rad(45), 0, 0), c, METAL)
			add("shield", ctx.lHand, "Rim", Vector3.new(0.12, 2.3, 1.5), at * CFrame.new(0.04, 0.02, 0), shade(c, 0.65), METAL)
			add("shield", ctx.lHand, "Emblem", Vector3.new(0.06, 0.8, 0.5), at * CFrame.new(-0.11, 0.25, 0), RED, METAL)
			-- 금 십자 띠 + 네 귀 징
			add("shield", ctx.lHand, "Cross", Vector3.new(0.05, 1.9, 0.12), at * CFrame.new(-0.13, -0.05, 0), GOLD, METAL)
			add("shield", ctx.lHand, "Cross", Vector3.new(0.05, 0.12, 1.2), at * CFrame.new(-0.13, 0.5, 0), GOLD, METAL)
			for _, sy in ipairs({ -1, 1 }) do
				for _, sz in ipairs({ -1, 1 }) do
					add("shield", ctx.lHand, "Stud", Vector3.new(0.12, 0.12, 0.12), at * CFrame.new(-0.1, sy * 0.85, sz * 0.56), GOLD, METAL, BALL)
				end
			end
		elseif look == "xuan" then
			-- 현철 귀갑순: 검은 쇠 원방패 + 금테 + 둘레 쇠못 + 가운데 붉은 마안(魔眼)
			add("shield", ctx.lHand, "Shield", Vector3.new(0.26, 2.4, 2.4), at, c, METAL, CYL)
			add("shield", ctx.lHand, "Rim", Vector3.new(0.18, 2.55, 2.55), at * CFrame.new(0.04, 0, 0), GOLD, METAL, CYL)
			for k = 0, 7 do
				local a = k / 8 * math.pi * 2
				add("shield", ctx.lHand, "Stud", Vector3.new(0.18, 0.18, 0.18), at * CFrame.new(-0.15, math.cos(a) * 0.95, math.sin(a) * 0.95), GOLD, METAL, BALL)
			end
			add("shield", ctx.lHand, "Boss", Vector3.new(0.12, 0.9, 0.9), at * CFrame.new(-0.16, 0, 0), shade(c, 1.25), METAL, CYL)
			add("shield", ctx.lHand, "DemonEye", Vector3.new(0.1, 0.36, 0.36), at * CFrame.new(-0.22, 0, 0), RED, NEON, CYL)
		else -- turtle: 귀갑 방패 (등딱지 무늬)
			add("shield", ctx.lHand, "Shield", Vector3.new(0.24, 2.2, 2.2), at, c, WOOD, CYL)
			add("shield", ctx.lHand, "Rim", Vector3.new(0.16, 2.35, 2.35), at * CFrame.new(0.04, 0, 0), shade(c, 0.55), METAL, CYL)
			for k = 0, 5 do
				local a = k / 6 * math.pi * 2
				add("shield", ctx.lHand, "Scute", Vector3.new(0.08, 0.5, 0.5), at * CFrame.new(-0.13, math.cos(a) * 0.62, math.sin(a) * 0.62) * CFrame.Angles(math.rad(45) + a, 0, 0), shade(c, 0.75), WOOD)
			end
			add("shield", ctx.lHand, "Scute", Vector3.new(0.1, 0.6, 0.6), at * CFrame.new(-0.14, 0, 0) * CFrame.Angles(math.rad(45), 0, 0), shade(c, 1.15), WOOD)
		end
	end

	---------------------------------------------------------------- 문파 신물 세트 기운
	-- ctx.sectSet = { sect, color }: 신물 셋을 다 입으면 몸 둘레에 문파 색 기운(반짝이·옅은 연기)이 피어오른다
	if ctx.sectSet and torso then
		local col = ctx.sectSet.color
		local g = add("set", torso, "SetAura", Vector3.new(ts.X + 0.4, ts.Y + 0.6, ts.Z + 0.4), CFrame.new(0, -ts.Y * 0.2, 0), col)
		if g then
			g.Transparency = 1
			local bright = Color3.new(math.min(1, col.R * 1.4 + 0.25), math.min(1, col.G * 1.4 + 0.25), math.min(1, col.B * 1.4 + 0.25))
			local e = Instance.new("ParticleEmitter")
			e.Name = "SetAura"
			e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			e.Color = ColorSequence.new(bright, col)
			e.LightEmission = 0.8
			e.Rate = 7
			e.Lifetime = NumberRange.new(1.0, 1.6)
			e.Speed = NumberRange.new(0.4, 1.0)
			e.Acceleration = Vector3.new(0, 1.5, 0)
			e.SpreadAngle = Vector2.new(30, 30)
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
			e.Parent = g
			local w = Instance.new("ParticleEmitter")
			w.Name = "SetWisp"
			w.Texture = "rbxasset://textures/particles/smoke_main.dds"
			w.Color = ColorSequence.new(col)
			w.LightEmission = 0.6
			w.Rate = 3
			w.Lifetime = NumberRange.new(1.2, 1.8)
			w.Speed = NumberRange.new(0.2, 0.5)
			w.Acceleration = Vector3.new(0, 1, 0)
			w.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1.6) })
			w.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(1, 1) })
			w.Parent = g
			-- (빛(PointLight)은 뺐다: 흰 옷이 하얗게 날아가서)
		end
	end

	---------------------------------------------------------------- 강화 빛
	for slot, entry in pairs(items) do
		local lv = entry.enhance or 0
		local parts = made[slot]
		if lv >= 5 and parts and parts[1] then
			local gold = lv >= 8
			local e = Instance.new("ParticleEmitter")
			e.Name = "EnhanceGlow"
			e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			e.Color = ColorSequence.new(gold and rgb(255, 214, 120) or rgb(160, 200, 255))
			e.LightEmission = 0.5
			e.Rate = gold and 3 or 1.5
			e.Lifetime = NumberRange.new(0.5, 0.9)
			e.Speed = NumberRange.new(0.3, 0.8)
			e.SpreadAngle = Vector2.new(180, 180)
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0) })
			e.Parent = parts[1]
		end
	end
end

return ArmorLooks
