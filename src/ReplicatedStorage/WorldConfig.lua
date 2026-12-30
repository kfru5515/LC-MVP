-- ModuleScript | 위치: ReplicatedStorage > WorldConfig
-- 월드 설정: 마을 위치/크기, 사망 페널티

local WorldConfig = {
	townCenter = Vector3.new(0, 0, 0), -- NPC offset 기준점 (시작 광장의 스폰 자리)
	-- 안전지대 = 낙양성 성벽 안 (공격·피격 불가). 성벽은 (-38, 2)를 가운데로 ±92에 있고, 안쪽 면까지 ±88.
	--   예전에는 (0,0) 반경 50 원이라 동쪽 연무장·서쪽 저잣거리가 "성 밖"으로 잡혔다.
	townBounds = { center = Vector3.new(-38, 0, 2), half = 88 },
	townRadius = 88, -- 지도에 그리는 성 크기 (반폭)
	deathExpLossRate = 0.05, -- 사망 시 현재 레벨 필요 경험치의 5% 손실 (레벨 다운 없음)
}

-- 마을 NPC (townCenter 기준 offset 위치에 생성됨). face가 있으면 그 지점을, 없으면 마을 중앙을 바라본다.
-- 서쪽 저잣거리(가게 건물 x≈-117, 노점 x≈-96) / 동쪽 연무장(울타리 x 6~50, z 18~88, 입구는 서쪽 z 31~62)
-- kind: "shop"(상점, shop = ItemData.shops의 키) / "healer"(치료·정화) / "trainer"(능력치 초기화) / "guide"(안내)
WorldConfig.npcs = {
	-- 위치: 낙양성 안 (서쪽 저잣거리 / 동쪽 연무장 / 광장 스폰 옆)
	{
		id = "merchant", name = "만물상 왕노인", kind = "shop", shop = "general",
		offset = Vector3.new(-89, 0, -16), face = Vector3.new(-60, 0, -16), color = Color3.fromRGB(205, 165, 70), icon = "🧪", -- 저잣거리 노점 앞
		greeting = "어서 오시게! 금창약이며 주문서며 없는 게 없다네. 쓰지 않는 물건은 값을 쳐 주지.",
	},
	{
		id = "smith", name = "대장장이 마철산", kind = "shop", shop = "smith",
		offset = Vector3.new(20, 0, 30), face = Vector3.new(6, 0, 46), color = Color3.fromRGB(120, 120, 130), icon = "⚒", -- 연무장 병기대 옆
		greeting = "병장기를 찾는가? 이 마철산이 두드린 쇠는 쉽게 부러지지 않네.",
	},
	{
		id = "healer", name = "의녀 백소소", kind = "healer",
		offset = Vector3.new(-101, 0, -23), face = Vector3.new(-60, 0, -23), color = Color3.fromRGB(235, 235, 245), icon = "💚", -- 약방 앞
		greeting = "어디 다친 데는 없으신지요? 상처도, 흐트러진 기운도 다스려 드릴게요.",
	},
	{
		id = "armorer", name = "갑주 장인 한철", kind = "shop", shop = "armor",
		offset = Vector3.new(36, 0, 30), face = Vector3.new(6, 0, 46), color = Color3.fromRGB(150, 110, 70), icon = "🛡", -- 연무장 병기대 옆
		greeting = "몸을 지켜야 칼도 휘두르는 법. 가죽부터 명광개까지, 레벨에 맞는 걸 골라 보게.",
	},
	{
		id = "innkeeper", name = "객잔 주인 소이랑", kind = "shop", shop = "inn",
		offset = Vector3.new(-101, 0, -64), face = Vector3.new(-60, 0, -64), color = Color3.fromRGB(200, 90, 70), icon = "🍶", -- 객잔 앞
		greeting = "어서 오세요, 객관! 따끈한 만두에 화주 한 잔이면 산적 열 놈도 거뜬하답니다.",
	},
	{
		id = "trainer", name = "무관 사범 곽정천", kind = "trainer",
		offset = Vector3.new(32, 0, 58), face = Vector3.new(6, 0, 46), color = Color3.fromRGB(60, 60, 70), icon = "🥋", -- 연무장 나무 인형 옆
		greeting = "기초가 흔들리면 무공도 흔들린다. 잘못 쌓은 내공이 있다면 처음부터 다시 다져 주마.",
	},
	{
		id = "guide", name = "안내인 장삼", kind = "guide",
		offset = Vector3.new(9, 0, 9), color = Color3.fromRGB(80, 150, 210), icon = "❓",
		greeting = "낙양성에 처음 오셨구려! 강호 생활에 필요한 걸 일러 드리리다.",
		-- 처음 하는 사람에게 중요한 순서대로. PC 키는 괄호에만 (모바일은 같은 이름의 버튼)
		tips = {
			"• 오른쪽 위 의뢰창을 따라가세요. 목적지 방향과 거리가 나오고, 지도(M)에는 ❗로 표시돼요.",
			"• 성벽 안은 안전지대라 싸울 수 없어요. 성문 밖으로 나가 사냥하세요.",
			"• 몬스터를 누르면 자동으로 공격해요. 모바일은 공격 버튼을 누르면 가장 가까운 몬스터를 노려요.",
			"• 금전과 아이템은 바닥에 떨어져요. 눌러서 주우세요.",
			"• 새 스킬은 레벨이 오르면 단축창 빈칸에 자동으로 들어가요. 바꾸려면 스킬(K) 창에서 스킬을 고른 뒤 단축창 칸을 누르세요.",
			"• 물약은 체력·마나 구슬 옆 작은 버튼으로 마셔요 (PC: R·T). 설정(⚙)에서 자동 물약도 켤 수 있어요.",
			"• 질주(Shift)로 빨리 달리고, 보법(Q)으로 순식간에 피하세요. 말(Z)을 타면 더 멀리 갈 수 있어요.",
			"• 서쪽 저잣거리: 만물상 왕노인·의녀 백소소·객잔 주인 소이랑. 동쪽 연무장: 대장장이 마철산·갑주 장인 한철·무관 사범 곽정천.",
			"• 가방에서 강화부적을 누르면 강화 창이 열려요.",
			"• 의뢰 사이에 할 일이 없으면 광장의 현상수배 게시판(尋賞急榜)에서 내 레벨에 맞는 사냥 수배를 받으세요. 다섯 번마다 강화부적을 덤으로 줘요.",
			"• 문파·세가 본거지 대전의 장문인(가주)에게 시련을 받아 마치면 그 문파의 비전(秘傳) 무공을 전수받아요. 비전은 2개(Lv.20부터 3개)까지 장착해 늘 효과를 받습니다.",
			"• Lv.20이 넘으면 서쪽 진마관 너머 새외로 가 보세요.",
			"• 협의(俠義)가 -100까지 떨어져 마두가 되면 죽을 때 아이템을 잃을 수 있어요. 의녀 백소소가 정화해 줍니다.",
		},
	},
}

-- 낙양 밖 NPC: pos(절대 좌표)에 세운다 (offset 대신). face = 바라볼 절대 좌표
table.insert(WorldConfig.npcs, {
	id = "wanderer", name = "떠돌이 약장수 호노삼", kind = "shop", shop = "wanderer",
	pos = Vector3.new(-1929, 0, -85), face = Vector3.new(-1931, 0, -89), color = Color3.fromRGB(160, 130, 90), icon = "🧪",
	greeting = "쉿, 목소리 낮추시오. 대상 행렬이 마교 놈들한테 털렸는데 약 보따리는 무사하더군. 천마관 너머로 가려거든 넉넉히 사 가시오.",
})

-- 흑사곡 협곡 안 순간이동 도착 자리 옆: 개방 정찰 거지가 물약을 판다 (2026-12-29, 흑사곡 깊숙이 들어가기 전 보급)
table.insert(WorldConfig.npcs, {
	id = "heuksa_scout", name = "개방 정찰 소칠", kind = "shop", shop = "wanderer", style = "beggars", icon = "🧪",
	pos = Vector3.new(-1920, 0, 366), face = Vector3.new(-1910, 0, 377), color = Color3.fromRGB(150, 120, 80),
	greeting = "히히, 여기서부턴 흑사곡이야. 남쪽 요새가 흑사채, 동쪽 바위굴이 혈랑곡, 서쪽 무너진 절이 마불사. 약은 넉넉히 사 가라고.",
})

-- 무림맹 전초 야영지 (천마신교 총단 정문 밖, tools/_Saewoe S.camp): 천마전 결전을 앞두고 치료·보급
table.insert(WorldConfig.npcs, {
	id = "camp_healer", name = "무림맹 의원 진소하", kind = "healer", style = "healer", icon = "💚", roam = 1.5,
	pos = Vector3.new(-2113.3, 0, -294.7), face = Vector3.new(-2101.7, 0, -295.2), color = Color3.fromRGB(235, 235, 245),
	greeting = "천마전에 드시기 전에 상처부터 보여 주세요. 좌우호법을 쓰러뜨려도 천마가 깨어나면 그때부터가 진짜 싸움이에요.",
})
table.insert(WorldConfig.npcs, {
	id = "camp_sutler", name = "무림맹 군수 장보", kind = "shop", shop = "camp", style = "peddler", icon = "🎒", roam = 1.5,
	pos = Vector3.new(-2097.0, 0, -282.0), face = Vector3.new(-2101.7, 0, -295.2), color = Color3.fromRGB(96, 110, 130),
	greeting = "무림맹 보급소요. 혼자 들어갔다간 호법 손에 뼈도 못 추리니, 동료를 모으고 약을 넉넉히 챙기시오.",
})

-- 길가 객잔 (tools/_Landscape L.roads가 지은 다섯 곳): 문 앞 주인(객잔 음식·물약)과 수레 옆 잡화 상인.
-- style = NpcLooks.STYLES 이름 (Npcs 스크립트가 id에 맞는 차림이 없으면 이것을 쓴다)
for _, npc in ipairs({
	{ id = "roadinn1_host", name = "사해객잔 주인 마대수", kind = "shop", shop = "inn", style = "inn_host", icon = "🍶",
		pos = Vector3.new(348.0, 0, -343.3), face = Vector3.new(349.8, 0, -313.3), color = Color3.fromRGB(170, 110, 70),
		greeting = "어서 오시오! 사해객잔이오. 북쪽 길 떠나는 손님들은 다 여기서 만두 한 접시씩 하고 가지." },
	{ id = "roadinn1_peddler", name = "봇짐장수 주이랑", kind = "shop", shop = "general", style = "peddler", icon = "🎒",
		pos = Vector3.new(355.8, 0, -339.6), face = Vector3.new(357.6, 0, -309.6), color = Color3.fromRGB(170, 110, 70),
		greeting = "봇짐 하나에 강호가 다 들었지요. 물약, 주문서, 말까지! 없는 것 빼고 다 있소." },
	{ id = "roadinn2_host", name = "운래객잔 안주인 하씨", kind = "shop", shop = "inn", style = "inn_hostess", icon = "🍶",
		pos = Vector3.new(-337.0, 0, 852.1), face = Vector3.new(-345.1, 0, 880.9), color = Color3.fromRGB(170, 110, 70),
		greeting = "운래객잔에 잘 오셨어요. 촉 땅 가는 길이 험하니 뜨끈한 국수부터 드시고 가세요." },
	{ id = "roadinn2_peddler", name = "방물장수 소칠", kind = "shop", shop = "general", style = "peddler", icon = "🎒",
		pos = Vector3.new(-330.9, 0, 858.2), face = Vector3.new(-339.0, 0, 887.0), color = Color3.fromRGB(170, 110, 70),
		greeting = "사천 길 독충 조심하시오! 해독엔 물약이 최고지. 귀환 주문서도 넉넉히 챙기시고." },
	{ id = "roadinn3_host", name = "장안대로 객잔 주인 곽노인", kind = "shop", shop = "inn", style = "inn_host", icon = "🍶",
		pos = Vector3.new(-487.1, 0, 268.6), face = Vector3.new(-514.4, 0, 256.0), color = Color3.fromRGB(170, 110, 70),
		greeting = "장안 가는 큰길이라 손님이 끊이질 않소. 술 한 잔 하겠소? 기운이 펄펄 날 거요." },
	{ id = "roadinn3_peddler", name = "떠돌이 상인 엽진", kind = "shop", shop = "general", style = "peddler", icon = "🎒",
		pos = Vector3.new(-494.0, 0, 273.6), face = Vector3.new(-521.3, 0, 261.0), color = Color3.fromRGB(170, 110, 70),
		greeting = "장안 저잣거리보다 싸게 드리리다. 말이 필요하면 말도 있소이다." },
	{ id = "roadinn4_host", name = "청풍객잔 주인 유씨", kind = "shop", shop = "inn", style = "inn_host", icon = "🍶",
		pos = Vector3.new(641.5, 0, 325.1), face = Vector3.new(634.3, 0, 296.0), color = Color3.fromRGB(170, 110, 70),
		greeting = "청풍객잔이오. 제갈세가 사람들도 가끔 들러 차 한 잔 하고 가지요." },
	{ id = "roadinn4_peddler", name = "잡화상 단오", kind = "shop", shop = "general", style = "peddler", icon = "🎒",
		pos = Vector3.new(633.2, 0, 322.8), face = Vector3.new(626.0, 0, 293.7), color = Color3.fromRGB(170, 110, 70),
		greeting = "강화부적 찾으시오? 귀한 물건이라 비싸긴 해도 진짜배기만 들여놨소." },
	{ id = "roadinn5_host", name = "귀래객잔 주인 장노삼", kind = "shop", shop = "inn", style = "inn_host", icon = "🍶",
		pos = Vector3.new(-305.0, 0, 381.8), face = Vector3.new(-310.4, 0, 352.4), color = Color3.fromRGB(170, 110, 70),
		greeting = "돌아올 귀(歸)에 올 래(來), 한 번 온 손님은 꼭 다시 온다는 귀래객잔이오!" },
	{ id = "roadinn5_peddler", name = "약초꾼 겸 잡상인 백선", kind = "shop", shop = "general", style = "peddler", icon = "🎒",
		pos = Vector3.new(-313.1, 0, 379.1), face = Vector3.new(-318.5, 0, 349.7), color = Color3.fromRGB(170, 110, 70),
		greeting = "산에서 캔 약초로 달인 물약이오. 길 잃으면 이동 주문서 한 장이면 되지요." },
}) do
	table.insert(WorldConfig.npcs, npc)
end

-- 강호인: 본거지 근처 들판의 구파일방·오대세가 무인 (ReplicatedStorage.Wanderers). 대화창에서 비무·시비·부탁을 고른다
for _, w in ipairs(require(game:GetService("ReplicatedStorage"):WaitForChild("Wanderers")).list) do
	table.insert(WorldConfig.npcs, {
		id = w.id, name = w.name, title = w.title, kind = "martial", style = "disciple_" .. w.sect .. "_2", icon = "⚔",
		pos = w.pos, face = w.face, color = w.look.robe, greeting = w.greet,
	})
end

-- 문파·세가 본거지 대전의 장문인(가주). Npcs 스크립트가 아니라 Hq 스크립트가 각 본거지 안에 세운다.
-- kind = "master": 대화창에 문파 소개 + 점령 현황 + 가호(버프) 받기
local MASTERS = {
	{ "shaolin", "소림 방장 혜공대사", "아미타불. 소림의 문은 누구에게나 열려 있으나, 마음이 어지러운 자는 계단을 오르지 못하는 법이오.", "선종의 본산. 칠십이절예와 역근경으로 천하 무학의 근원이라 불린다." },
	{ "wudang", "무당 장문 청허진인", "무량수불. 부드러움이 단단함을 이기는 법, 태극의 이치를 아는가?", "도가 내가권의 종가. 태극권과 태극검으로 이유제강을 추구한다." },
	{ "huashan", "화산 장문 운학검선", "매화가 피는 곳에 화산의 검이 있다. 그대의 검은 꽃을 피울 수 있겠는가?", "검으로 이름난 도문. 매화검법의 스물네 송이 검화가 절벽 위에 핀다." },
	{ "emei", "아미 장문 정혜사태", "아미의 금정은 구름 위에 있지요. 불자의 자비와 검의 날카로움은 함께 갈 수 있습니다.", "불가 여승들의 문파. 금정의 일출과 보현보살을 모신다." },
	{ "kunlun", "곤륜 장문 백운검객", "설산의 바람은 차갑지. 이곳까지 올라온 그대의 기백을 인정하마.", "서역 설산의 신비한 도문. 운룡대팔식의 신법이 구름을 탄다." },
	{ "kongtong", "공동 장문 철산도인", "칠상권은 상대보다 자신을 먼저 다치게 하는 권이다. 각오가 되었는가?", "황토 고원의 도문. 칠상권의 패도와 비석에 새긴 구결로 유명하다." },
	{ "diancang", "점창 장문 낙일검 단천", "창산의 눈과 이해의 바람을 아는가. 점창의 검은 빠르고, 한 번이면 족하다.", "운남 창산의 검문. 쾌검과 흰 탑이 늘어선 호숫가의 문파." },
	{ "qingcheng", "청성 장문 송학도인", "청성은 천하에서 가장 그윽한 산이라 하지. 대나무 숲의 바람 소리를 들어 보게.", "천하제일유의 도교 성지. 송풍검법이 대숲을 가른다." },
	{ "zhongnan", "종남 장문 현무진인", "종남의 비석 숲에는 선대 고수들의 깨달음이 새겨져 있네. 천천히 읽어 보게.", "도교 전진의 본산. 비석에 새긴 구결로 수련하는 수행 문파." },
	{ "beggars", "개방 방주 취선개", "허허, 거지라고 얕보지 말게. 천하의 소문은 모두 개방의 귀로 들어오니.", "천하 걸개들의 방회. 타구봉법과 항룡의 장법을 전한다." },
	{ "namgung", "남궁세가 가주 남궁천", "창궁무애검법은 하늘처럼 끝이 없다. 남궁의 이름에 부끄럽지 않게 하라.", "검으로 일어선 명문세가. 위엄 있는 연무장과 푸른 깃발이 상징." },
	{ "zhuge", "제갈세가 가주 제갈명", "진법은 보이지 않는 성벽이오. 이 집에 들어온 것만으로도 그대는 이미 진 안에 있소.", "지략과 진법의 세가. 팔괘진과 기관 장치로 가문을 지킨다." },
	{ "peng", "하북팽가 가주 팽대산", "하하! 팽가의 도는 무겁다! 한 칼에 쪼갤 각오가 아니면 들지 마라!", "하북의 도법 세가. 오호단문도의 묵직한 도가 자랑이다." },
	{ "tang", "사천당가 가주 당무영", "당가의 정원에서는 아무것도 함부로 만지지 마시오. 꽃 하나에도 독이 있으니.", "독과 암기의 세가. 만천화우의 암기와 독초 정원을 지닌다." },
	{ "murong", "모용세가 가주 모용진", "이피지도 환시피신. 상대의 수로 상대를 꺾는 것이 모용의 도리요.", "강남 연못가의 우아한 세가. 두전성이의 묘리로 이름 높다." },
}
for _, m in ipairs(MASTERS) do
	table.insert(WorldConfig.npcs, {
		id = "master_" .. m[1],
		hq = m[1],
		name = m[2],
		kind = "master",
		icon = "👑",
		color = Color3.fromRGB(150, 40, 34),
		greeting = m[3],
		lore = m[4],
	})
end

-- 본거지 바깥 마당의 문파 제자 (각 본거지 2명). Npcs 스크립트가 정전 문(HqEntrance) 앞 양옆에 세운다.
--   첫째(지객) : 손님 맞이, 장문인·가호 안내 / 둘째(수련) : 저마다의 수련 이야기와 점령전 안내
--   name = 이름표 이름, title = 이름 위 작은 글씨(별호·맡은 일), female, greet = 인사, story = 그 사람만의 이야기 한 줄
--   차림새는 NpcLooks.STYLES["disciple_<문파>_<1|2>"] (같은 문파라도 맡은 일·성격에 따라 다르다)
local DISCIPLES = {
	shaolin = {
		{ name = "혜명", title = "소림 지객당 · 웃는 지객승", greet = "아미타불, 먼 길 오셨습니다. 방장께서는 대웅보전 안에 계십니다. 신발은... 벗지 않으셔도 됩니다.", story = "소승은 이 계단을 하루에 백 번 오르내립니다. 손님 맞는 것도 수행이라더군요." },
		{ name = "혜각", title = "십팔나한진 막내 나한", greet = "흡! 하! ...아, 손님이시군요. 나한권 천 번 치는 중이었습니다.", story = "어제 산적 셋을 봉 한 자루로 물리쳤습니다. 사형들은 '겨우 셋?'이라 하더군요." },
	},
	wudang = {
		{ name = "청운", title = "자소궁 지객 도동", greet = "무량수불. 무당산에 오신 것을 환영합니다. 장문인께서는 자소전 안에 계십니다.", story = "이 불진은 파리 쫓는 물건이 아닙니다. ...가끔은 그렇게 쓰긴 하지만요." },
		{ name = "청풍", title = "태극검을 익히는 삼대제자", greet = "힘을 빼라, 힘을 빼라... 아, 실례했습니다. 스스로에게 하던 말입니다.", story = "태극은 힘을 빼는 데서 시작한다는데, 아직도 어깨에 힘이 들어가 사부님께 혼납니다." },
	},
	huashan = {
		{ name = "매운", title = "매화검수 · 화산 이대제자", greet = "화산에 온 걸 환영하오. 장문인께서는 정전 안에 계시오. 매화가 지기 전에 들르시오.", story = "화산의 검은 꽃처럼 피어야 한다지. 내 검은 아직 봉오리라오." },
		{ name = "매설", title = "검화 일곱 송이의 여검수", female = true, greet = "어서 오세요! 매화 향 맡으셨어요? 오늘 아침에 처음 피었답니다.", story = "매화검법의 검화는 스물네 송이. 저는 일곱 송이까지 피웠어요. 여덟 번째가 제일 어렵대요." },
	},
	emei = {
		{ name = "정연", title = "금정 지객 비구니", female = true, greet = "아미타불. 금정까지 오르시느라 고생하셨어요. 장문 사태께서는 전각 안에 계십니다.", story = "금정의 해돋이는 구름바다 위에서 떠오릅니다. 새벽에 오시면 꼭 보세요." },
		{ name = "정수", title = "아미 속가 여제자", female = true, greet = "아미의 검은 자비를 잃지 않아요. ...산적에게는 자비가 조금 줄어들지만요.", story = "속가 제자라 머리는 자르지 않았어요. 대신 검은 누구보다 날카롭게 갈아 두었지요." },
	},
	kunlun = {
		{ name = "설봉", title = "설산 수문 제자", greet = "설산까지 오다니 대단하군. 장문인께서는 대전 안에 계시네. 발 시리면 안에 들어가게.", story = "이 삿갓은 눈보라 막이라네. 곤륜의 바람은 얼굴 가죽을 벗겨 갈 만큼 차거든." },
		{ name = "운봉", title = "운룡대팔식 수련생", greet = "몸을 구름처럼... 가볍게... 어이쿠! 아, 보셨습니까? 못 보신 걸로 해 주시오.", story = "운룡대팔식을 익히면 구름을 밟듯 몸이 가벼워진다네. 아직은 눈밭에 자주 구르지만." },
	},
	kongtong = {
		{ name = "철우", title = "칠상권 수문 권사", greet = "공동산에 온 걸 환영한다! 장문인께서는 대전 안에 계신다. 내 주먹 구경은 공짜다!", story = "칠상권은 남보다 내 몸을 먼저 다치게 하는 권. 그래서 내 몸은 바위보다 단단하지." },
		{ name = "철석", title = "비석 구결을 외는 서생 제자", greet = "칠상권 총결 제삼 구... 아, 손님. 장문인은 안에 계십니다. 저는 외우던 걸 마저...", story = "권법 문파에 서생이 왜 있냐고요? 구결을 읽을 줄 알아야 주먹도 제대로 나가거든요." },
	},
	diancang = {
		{ name = "단풍", title = "창산 쾌검 이대제자", greet = "창산과 이해가 내려다보이는 점창에 잘 오셨소. 장문인께서는 대전에 계시오.", story = "점창의 쾌검은 한 번이면 족하다지만, 나는 아직 세 번은 휘둘러야 하오." },
		{ name = "단우", title = "이해 호숫가의 한량 제자", greet = "허허, 오셨소? 이 술은 수련에 쓰는... 아니, 사부님께는 비밀이오.", story = "검보다 낚싯대를 더 오래 잡는다고 혼나지만, 물고기 낚는 손놀림이 곧 쾌검이라오." },
	},
	qingcheng = {
		{ name = "송운", title = "청성 지객 도사", greet = "천하제일유 청성산이오. 장문인께서는 대전 안에서 기다리고 계시오.", story = "청성의 그윽함은 길을 잃어 봐야 안다오. 그래서 지객이 필요한 거지." },
		{ name = "송죽", title = "대숲의 송풍검 여검수", female = true, greet = "쉿, 들리세요? 대숲의 바람 소리. 송풍검법은 저 소리를 닮았어요.", story = "대나무를 베지 않고 잎만 떨어뜨리는 게 송풍검의 첫 관문이에요. 저는 아직 대나무를 자주 베어요." },
	},
	zhongnan = {
		{ name = "현청", title = "중양궁 지객 도사", greet = "종남산에 오신 것을 환영하오. 장문인께서는 중양궁 대전 안에 계시오.", story = "비석 숲 구결은 읽을 때마다 뜻이 다르게 보이오. 그게 종남 무학의 깊이라오." },
		{ name = "현송", title = "비석 숲에서 밤새는 수련생", greet = "하암... 밤새 비석 구결을 외웠소. 다 외우면 하산해도 된다는데, 아직 반도 못 외웠소.", story = "검은 등에 멨지만 요즘은 붓을 더 많이 잡소. 종남은 머리로 먼저 싸우는 문파라." },
	},
	beggars = {
		{ name = "왕대", title = "개방 오결 제자 · 소문 담당", greet = "어이쿠 손님! 방주님은 저 안 대청에서 술 드시고 계시우. 나도 한 모금만... 흐흐.", story = "천하의 소문은 다 개방 귀로 들어온다우. 저 건너 마을 대장장이가 요즘 칼을 싸게 판다던데?" },
		{ name = "소이", title = "타구봉 수련 중인 꼬마 거지", female = true, greet = "헤헤, 동전 한 닢만요! ...농담이에요. 방주님은 안에 계세요.", story = "타구봉법은 원래 개를 때리는 봉법인데, 요즘은 산적을 더 많이 때려요. 개는 귀엽잖아요." },
	},
	namgung = {
		{ name = "남궁호", title = "남궁세가 호위무사", greet = "남궁세가에 오신 것을 환영합니다. 가주님께서는 본채 대청에 계십니다. 무기는 칼집에 넣어 주시지요.", story = "창궁무애검법은 하늘처럼 끝이 없다지요. 호위무사는 그 하늘 아래 그늘이 되는 자리입니다." },
		{ name = "연화", title = "남궁세가 다도 시비", female = true, greet = "어서 오세요. 차 한 잔 드릴까요? 남궁의 차는 용정차랍니다.", story = "도련님들 수련 뒤에 차를 내는 게 제 일이에요. 검기에 찻잔이 깨지지 않게 조심하는 게 제 무공이죠." },
	},
	zhuge = {
		{ name = "제갈원", title = "제갈세가 진법 견습 서생", greet = "제갈세가에 잘 오셨소. 가주께서는 대청에 계시니 진법에 길을 잃지 마시오. ...저도 가끔 잃습니다.", story = "팔괘진은 생문으로 들어가 경문으로 나오는 법. 오늘 아침 저는 사문으로 들어가 이 자리에 섰지요." },
		{ name = "공수", title = "기관 장치 장인", greet = "그 돌 밟지 마시오! ...농담이오. 아니, 진짜 밟지 마시오.", story = "이 정원 돌 하나, 나무 하나가 다 기관의 일부요. 내가 망치를 들면 연못 물길도 바뀐다오." },
	},
	peng = {
		{ name = "팽호", title = "오호단문도 수문 무사", greet = "팽가에 온 걸 환영한다! 가주님은 대청에 계시다! 목소리가 크다고? 팽가는 원래 이렇다!", story = "오호단문도는 다섯 범을 한 칼에 끊는 도. 나는 아직 멧돼지 세 마리가 한계다!" },
		{ name = "팽웅", title = "팔뚝 자랑하는 도객", greet = "이 팔을 보라! 하루 천 번 도를 휘두르면 이렇게 된다!", story = "팽가의 도는 무겁다. 무거운 도를 가볍게 드는 게 팽가 사내의 자존심이지!" },
	},
	tang = {
		{ name = "당소", title = "복면의 암기 호위", greet = "...사천당가입니다. 가주님은 대청에. 정원의 꽃은 만지지 마시오.", story = "복면을 쓰는 이유요? 독안개 속에서 숨 쉬려면 필요하오. ...얼굴이 부끄러워서가 아니오." },
		{ name = "당매", title = "독초 정원 시녀", female = true, greet = "어머, 손님이시네요. 저 보라색 꽃은 향만 맡아도 어지러우니 조심하세요.", story = "독초와 약초는 한 끗 차이예요. 해독약은 제가 늘 가지고 다니니 너무 걱정 마세요." },
	},
	murong = {
		{ name = "모용추", title = "모용세가 호위무사", greet = "모용세가에 오신 걸 환영합니다. 가주님은 연못 너머 본채에 계십니다.", story = "이피지도 환시피신. 상대의 수로 상대를 꺾는 것이 모용의 도리지요. 먼저 상대의 수를 알아야 합니다." },
		{ name = "아벽", title = "연꽃 연못의 뱃사공 시녀", female = true, greet = "배 타고 오셨어요? 아니면 걸어서? 본채까지는 제가 노를 저어 드릴 수도 있어요.", story = "두전성이를 배우기 전에 먼저 많이 맞아 봐야 한대요. 그래서 저는 노 젓기부터 배웠어요." },
	},
}
local SECT_ORDER = { "shaolin", "wudang", "huashan", "emei", "kunlun", "kongtong", "diancang", "qingcheng", "zhongnan", "beggars", "namgung", "zhuge", "peng", "tang", "murong" }
local masterName = {}
local masterLore = {}
for _, m in ipairs(MASTERS) do
	masterName[m[1]] = m[2]
	masterLore[m[1]] = m[4]
end
for _, sect in ipairs(SECT_ORDER) do
	local pair = DISCIPLES[sect]
	local a, b = pair[1], pair[2]
	table.insert(WorldConfig.npcs, {
		id = "disciple_" .. sect .. "_1",
		sect = sect,
		slot = 1,
		female = a.female or false,
		name = a.name,
		title = a.title,
		kind = "guide",
		icon = "🙏",
		greeting = a.greet,
		tips = {
			"• " .. a.story,
			"• " .. masterLore[sect],
			"• 정전 문으로 들어가면 대전 안에 " .. masterName[sect] .. "이(가) 계십니다. 가호를 받으면 한동안 피해·명중·이동 속도가 오릅니다. (점령 문파원은 무료)",
			"• 문파에 들어가 문파원과 함께 대전의 문파 신물을 차지하면 이곳이 그 문파의 본거지가 됩니다.",
		},
	})
	table.insert(WorldConfig.npcs, {
		id = "disciple_" .. sect .. "_2",
		sect = sect,
		slot = 2,
		female = b.female or false,
		name = b.name,
		title = b.title,
		kind = "guide",
		icon = "⚔",
		greeting = b.greet,
		tips = {
			"• " .. b.story,
			"• 점령전: 대전 안 문파 신물(소림 역근경·무당 진무검·화산 매화검…)을 지키는 호법 무사를 모두 쓰러뜨린 뒤, 신물을 눌러 8초를 버티면 점령합니다. 버티는 동안 맞으면 실패해요.",
			"• 점령한 뒤 15분 동안은 다시 빼앗기지 않습니다.",
			"• 점령하면 정문에 문파 깃발이 서고, 문파원은 10분마다 녹봉을 받고, 이 근처에서 경험치·금전을 10% 더 얻고, 이곳까지 주문서 없이 순간이동할 수 있습니다.",
		},
	})
end

-- 진마관(鎭魔關): 옛 옥문관 바로 서쪽, 서역 사막을 가로막은 대관문 (tools/_GreatGate.lua가 짓는다)
-- 구파일방·오대세가가 차기 대제자를 한 명씩 보내 마교의 동진을 막는다. 자리는 관문 안 깃발 길 양옆 (World.GreatGate.Spots.<id>)
-- gate = true: Npcs 스크립트가 Spots의 같은 이름 표지에 세운다
local GATE_COMMON = "• 진마관은 구파일방과 오대세가가 함께 쌓은 관문입니다. 성문 밖 서역 사막을 지나면 천마신교 총단이 나옵니다."
local HEIRS = {
	{ "shaolin", "혜각", "소림 나한당 수좌", "아미타불. 이 관문이 무너지면 중원의 절 문도 닫히겠지요. 소승의 곤(棍)이 먼저 부러지기 전에는 한 놈도 들이지 않겠습니다.", "방장께서 소승을 보내시며 '살생을 줄이되 물러서지는 말라' 하셨습니다." },
	{ "wudang", "운허자", "무당 태극검 대제자", "무량수불. 태극은 밀려와도 흘려보내지요. 다만 마교의 물결은 흘려보내기엔 너무 탁합니다.", "장문께서는 무당산을 지키시고, 산 밖의 일은 제가 맡았습니다." },
	{ "huashan", "진청매", "화산 매화검수 대제자", "성벽 위에서 보는 노을이 화산 낙안봉 같군. 저 너머에서 마교가 오면 매화 스물네 송이로 맞이하겠소.", "화산은 늘 앞장섰소. 이번에도 그 자리는 우리 몫이오." },
	{ "emei", "정연", "아미 금정 대제자", "다친 관병들을 돌보고 있어요. 자비로 감쌀 수 있는 상처가 있고, 검으로만 막을 수 있는 칼날이 있지요.", "다치셨다면 낙양의 의녀 백소소에게 꼭 들르세요. 여기서는 약이 늘 모자라요." },
	{ "kunlun", "설무영", "곤륜 운룡검 대제자", "혈운 사숙이 마교로 넘어간 뒤, 곤륜은 고개를 들 수 없었소. 이 관문에서 그 빚을 갚을 것이오.", "혈운동천의 혈운도인… 그를 쓰러뜨린 이가 있다면 곤륜은 그 은혜를 잊지 않소." },
	{ "kongtong", "위강", "공동 칠상권 대제자", "칠상권은 내 몸부터 다치게 하지. 성문이 부서질 지경이면 이 몸을 성문 삼아 버틸 테다!", "공동은 서북에 가장 가까운 문파다. 마교가 오면 우리가 제일 먼저 피를 흘린다." },
	{ "diancang", "단유풍", "점창 쾌검 대제자", "말은 짧게 하지. 저 사막에서 오는 것은 한 번에 벤다.", "점창은 남쪽 끝에서 왔소. 그만큼 이곳이 급하다는 뜻이오." },
	{ "qingcheng", "송하연", "청성 송풍검 대제자", "사막 바람은 대숲 바람과 달라요. 모래가 섞여 검이 무거워지죠. 그래도 송풍검은 멈추지 않아요.", "만독사왕을 쓰러뜨린 협객이 있다던데… 독룡동의 독이 마교로 흘러가던 길이 그 덕에 끊겼대요." },
	{ "zhongnan", "현무진", "종남 비석검 대제자", "선대 고수들이 비석에 새긴 검결 가운데 '수관(守關)'이라는 글귀가 있소. 오늘 그 뜻을 배우는 중이오.", "종남은 장안을 등에 지고 있소. 이 관문이 뚫리면 장안까지는 열흘 길이오." },
	{ "beggars", "홍칠결", "개방 칠결 후개(後丐)", "히히, 거지는 어디든 가지! 사막 너머 마교 총단 소식도 우리 개방 정보망이 제일 빨라.", "총단 앞 대상 행렬이 털렸다는 소문, 그거 진짜야. 천마가 깨어날 날이 머지않았다고." },
	{ "namgung", "남궁준", "남궁세가 소가주", "남궁의 이름으로 이 관문을 지킵니다. 세가의 검이 하늘처럼 끝이 없다는 걸 마교에게 보여 주지요.", "오대세가가 한자리에 모인 건 백 년 만이라 들었습니다." },
	{ "zhuge", "제갈명", "제갈세가 소가주", "성벽 위 노포(弩砲)와 망루 배치는 제가 짰습니다. 팔괘의 이치로 사각(死角)을 없앴지요.", "적이 정면으로 오면 노포가, 옆으로 돌면 망루가 봅니다. 문제는… 마교가 정면으로만 오지 않는다는 거요." },
	{ "peng", "팽철우", "하북팽가 소가주", "하하! 팽가의 도는 성문보다 무겁다! 마교 놈들, 오기만 해 봐라!", "아버님께서 '팽가는 맨 앞, 맨 끝'이라 하셨다. 맨 먼저 싸우고 맨 나중에 물러난다는 뜻이지." },
	{ "tang", "당소영", "사천당가 소가주", "성문 앞 모래에 독을 조금 뿌려 두었어요. 걱정 마세요, 관병들 신발 밑창은 해독초로 문질러 놨으니까.", "독룡동의 독을 마교가 훔쳐 가고 있었다니… 당가의 수치예요. 이번엔 우리가 먼저 독을 쓰겠어요." },
	{ "murong", "모용현", "모용세가 소가주", "이피지도 환시피신. 마교가 쓰는 수는 그대로 돌려줄 생각입니다.", "강남에서 여기까지는 먼 길이었지만, 관문이 무너지면 강남도 무사하지 못하지요." },
}
for _, h in ipairs(HEIRS) do
	table.insert(WorldConfig.npcs, {
		id = "heir_" .. h[1],
		gate = true,
		style = "heir_" .. h[1],
		name = h[2],
		title = h[3],
		kind = "guide",
		icon = "🛡",
		greeting = h[4],
		tips = { "• " .. h[5], GATE_COMMON },
	})
end
-- 관병: 성문·성벽·망루를 지킨다
local GUARDS = {
	{ "gate_captain", "수비대장 곽철벽", "진마관 수비대장", "gate_captain", "여기는 진마관이다! 서쪽은 마교의 땅, 성문을 나서면 등 뒤를 지켜 줄 사람은 없다. 준비가 됐는가?", { "• 서역 사막은 Lv.20 이상에게 권하오. 총단에는 천마가 잠들어 있소.", "• 성벽 위로는 성문 양옆 계단으로 오를 수 있소. 망루에서 사막이 한눈에 보이지." } },
	{ "gate_guard_1", "관병 조삼", "서문 파수", "gate_guard", "성문 밖은 모래바람이 셉니다. 길을 잃으면 오아시스 쪽 야영지를 찾으시오.", { "• 해가 지면 사막에 흑풍랑이 나옵니다. 혼자라면 해 있을 때 다니시오." } },
	{ "gate_guard_2", "관병 왕륙", "서문 파수", "gate_guard", "지나가시오. 마교 첩자가 섞여 들지 몰라 얼굴은 다 봐 두는 중이오.", { "• 수상한 자를 보면 수비대장님께 알리시오." } },
	{ "gate_guard_3", "관병 이칠", "동문 파수", "gate_guard", "어서 오시오, 협객. 안쪽 막사에 각 문파 대제자들이 모여 계시오.", { "• 깃발 길 양옆에 선 분들이 구파일방·오대세가의 차기 대제자들이오." } },
	{ "gate_guard_4", "관병 장팔", "동문 파수", "gate_guard", "관문 안에서는 싸움 금지요. 힘이 남으면 성문 밖 사막에서 쓰시오.", { "• 성문 밖 사막에서 사냥하다 지치면 이리 돌아와 쉬시오." } },
	{ "gate_archer_1", "궁수 진목", "북쪽 망루", "gate_archer", "망루에서 사막 끝까지 보이오. 오늘은 아직 조용하군.", { "• 북쪽 산줄기를 따라 성벽이 이어지오. 마교가 넘어올 틈은 없소." } },
	{ "gate_archer_2", "궁수 한결", "남쪽 망루", "gate_archer", "어젯밤 모래 언덕 너머로 붉은 불빛이 보였소. 마교의 횃불이 분명하오.", { "• 남쪽 성벽 끝은 산에 닿아 있소. 지름길은 없으니 성문으로 다니시오." } },
	{ "gate_guard_5", "관병 마구", "성벽 순찰", "gate_guard", "성가퀴 사이로 고개 내밀지 마시오. 화살이 날아올지 모르니.", {} },
	{ "gate_guard_6", "관병 노석", "성벽 순찰", "gate_guard", "노포 줄이 또 늘어났군… 제갈 소가주님께 말씀드려야겠소.", {} },
	{ "gate_guard_7", "관병 도칠", "성벽 순찰", "gate_guard", "고향이 낙양이오. 이 성벽이 서 있는 한 낙양은 무사하겠지.", {} },
	{ "gate_guard_8", "관병 길삼", "성벽 순찰", "gate_guard", "모래 먼지 때문에 눈이 따갑소. 그래도 한눈팔 수는 없지.", {} },
}
for _, g in ipairs(GUARDS) do
	table.insert(WorldConfig.npcs, {
		id = g[1],
		gate = true,
		style = g[4],
		name = g[2],
		title = g[3],
		titleColor = Color3.fromRGB(230, 160, 140),
		kind = "guide",
		icon = "⚔",
		greeting = g[5],
		tips = (#g[6] > 0) and g[6] or { GATE_COMMON },
	})
end

-- 본거지 점령전
WorldConfig.hq = {
	captureHold = 8, -- 문파 신물을 누르고 버텨야 하는 시간 (초) — 그 사이 피해를 받으면 실패
	protectSeconds = 15 * 60, -- 점령 직후 다시 빼앗을 수 없는 보호 시간
	blessCost = 300, -- 가호 비용 (점령 문파원은 무료)
	blessDuration = 10 * 60,
	blessBuff = { dmg = 3, hit = 0.05, speed = 2 }, -- 가호 효과 (피해 +3, 명중률 +5%, 이동 +2)
	-- 호법 무사 자리 (신물 기준, -Z가 대전 입구 쪽). 모두 쓰러뜨려야 신물을 차지할 수 있다.
	guardSpots = { Vector3.new(-16, 0, -16), Vector3.new(16, 0, -16), Vector3.new(0, 0, -34) },
	huntBonus = 0.1, -- 점령한 본거지 근처 사냥터에서 문파원이 받는 경험치·금전 추가 비율
	huntBonusRange = 260, -- 본거지·사냥터에서 이 거리 안이면 그 본거지 땅
	incomeInterval = 10 * 60, -- 문파 녹봉 주기 (초)
	incomeGold = 100, -- 본거지 하나당, 접속한 문파원 한 명이 받는 녹봉
	-- 점령 자리의 문파 신물 (대전 단상 앞 받침 위. 모형은 tools/_HqRelics). 이것을 차지하면 본거지를 점령한다
	relics = {
		shaolin = { name = "역근경", han = "易筋經" }, -- 달마가 남긴 내공 경전
		wudang = { name = "진무검", han = "眞武劍" }, -- 진무대제의 검, 태극
		huashan = { name = "매화검", han = "梅花劍" }, -- 이십사수매화검법의 검
		emei = { name = "불광사리", han = "佛光舍利" }, -- 금정의 사리탑
		kunlun = { name = "옥허현주", han = "玉虛玄珠" }, -- 곤륜 설산의 옥구슬
		kongtong = { name = "칠상권비", han = "七傷拳碑" }, -- 칠상권 주먹 자국이 남은 비석
		qingcheng = { name = "청성보정", han = "靑城寶鼎" }, -- 도관의 청동 향로
		diancang = { name = "사일검", han = "射日劍" }, -- 해를 쏜다는 점창의 검
		zhongnan = { name = "중양비급", han = "重陽秘笈" }, -- 왕중양 조사의 비급
		beggars = { name = "타구봉", han = "打狗棒" }, -- 방주의 신표
		tang = { name = "만천화우함", han = "滿天花雨匣" }, -- 당가 암기함
		namgung = { name = "창궁신검", han = "蒼穹神劍" }, -- 남궁세가 가주의 검
		murong = { name = "환시수경", han = "還施水鏡" }, -- 남의 무공을 되돌려 주는 거울
		peng = { name = "오호단문도", han = "五虎斷門刀" }, -- 팽가의 큰 칼
		zhuge = { name = "팔진도", han = "八陣圖" }, -- 제갈무후의 진법도
	},
}

-- 낙양성 성벽 안 (지역 이름·마을 음악용)
function WorldConfig.isInTown(position)
	local b = WorldConfig.townBounds
	return math.abs(position.X - b.center.X) <= b.half and math.abs(position.Z - b.center.Z) <= b.half
end

-- 안전지대: 낙양성 안 + 천마신교 총단 정문 밖 무림맹 야영지 (공격·피격 없음, 몬스터가 쫓아오지 않는다)
local CheonmaHall = require(game:GetService("ReplicatedStorage"):WaitForChild("CheonmaHall"))
function WorldConfig.isInSafeZone(position)
	return WorldConfig.isInTown(position) or CheonmaHall.inCamp(position)
end

return WorldConfig
