-- ModuleScript | 위치: ReplicatedStorage > Wanderers
-- 강호인(江湖人): 구파일방·오대세가에 속한 무인들이 본거지 근처 들판에 서 있다. (서버: ServerScriptService.Wanderers)
-- 말을 걸면 대답을 고른다:
--   「비무를 청한다」 : 예를 갖춘 대련. 그 자리에서 무인이 상대(몬스터 duel_<문파>)로 바뀌어 싸운다. 이기면 보상 + 그 문파 비전 시련 +5
--   「시비를 건다」   : 무례하게 굴면 화를 내며 덤빈다 (싸움은 같지만, 이기면 협의 -10)
--   「도울 일이 있소?」: 그 무인의 부탁 (근처 몬스터 처치). 마치고 돌아오면 보상. 끝낸 부탁은 COOLDOWN초 뒤 다시 받을 수 있다
-- level: 비무 상대의 강도 기준 (MonsterData가 duel_<문파> 능력치를 여기서 만든다)
-- quest.story: 부탁을 받을 때 무인이 털어놓는 사연 / quest.after: 마치고 나서 드러나는 단서 (주 줄거리와 이어진다)
-- look: 비무 때 무기 (weapon). 차림·얼굴은 들판의 NPC 차림(NpcLooks disciple_<문파>_2)을 그대로 따른다 (MonsterLooks "duelist")

local Wanderers = {}

Wanderers.COOLDOWN = 15 * 60 -- 끝낸 부탁을 다시 받기까지
Wanderers.DUEL_COOLDOWN = 3 * 60 -- 같은 무인에게 다시 비무를 청하기까지
Wanderers.DUEL_TIME = 90 -- 이 시간 안에 승부가 안 나면 무인이 물러난다

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

Wanderers.list = {
	{
		sect = "beggars", name = "취팔개", title = "개방 오결제자 · 술 취한 거지", level = 4,
		pos = Vector3.new(334, 0, 372), face = Vector3.new(419, 0, 457),
		greet = "끄윽… 거기 젊은이, 술 한 모금 남았나? 없으면 주먹이라도 나눠 볼 텐가?",
		duelLine = "좋지! 개방의 타구봉, 술 취했다고 얕보지 말게!",
		provokeLine = "뭐라? 거지라고 업신여겨? 오늘 개방의 매운맛을 보여 주지!",
		winLine = "허허, 졌네 졌어! 술이 덜 깼나 보군. 자, 이건 수업료일세.",
		quest = { monster = "bandit", count = 8, line = "성 밖 산적놈들이 거지 동냥까지 뺏어 가네. 여덟 놈만 혼내 주게.", done = "고맙네! 이제 마음 놓고 동냥하겠군.", story = "실은 나도 한때 산적이었네. 개방 방주께서 주먹밥 한 덩이로 날 사람 만들어 주셨지. 그 놈들 중엔 옛 동료도 있을 걸세.", after = "두목 놈 품에서 이런 게 나왔네. 붉은 귀신 문양 패... 산적 따위가 지닐 물건이 아니야. 방주께 알려야겠군." },
		look = { robe = rgb(130, 110, 80), trim = rgb(90, 74, 54), hat = "band", hatColor = rgb(70, 110, 60), weapon = "club" },
	},
	{
		sect = "shaolin", name = "혜능", title = "소림 무승 · 하산 수행 중", level = 5,
		pos = Vector3.new(402, 0, 87), face = Vector3.new(384, 0, 144),
		greet = "아미타불. 소승은 하산하여 세상을 배우는 중입니다. 시주께서는 어떤 인연으로 오셨는지요?",
		duelLine = "비무라… 좋습니다. 나한권으로 예를 다하겠습니다.",
		provokeLine = "아미타불… 시주의 마음이 어지럽군요. 소승이 그 업을 받아 드리지요.",
		winLine = "아미타불, 소승의 수행이 아직 모자랍니다. 좋은 가르침이었습니다.",
		quest = { monster = "boar", count = 8, line = "산 아래 밭을 멧돼지들이 망치고 있습니다. 살생은 꺼려지나… 여덟 마리만 쫓아 주시겠습니까?", done = "농부들이 기뻐하겠군요. 아미타불.", story = "사부께서 '산문 밖의 고통을 보고 오라' 하셨습니다. 그런데 산짐승들 눈빛이 심상치 않습니다. 붉게 번들거려요.", after = "쓰러진 멧돼지 눈이... 정말 붉었지요? 소림 장경각에 이와 같은 기록이 있습니다. 십 년 전, 천마가 날뛰던 때라 하더군요." },
		look = { robe = rgb(226, 150, 50), trim = rgb(150, 40, 30), weapon = "club", bulk = 1.1 },
	},
	{
		sect = "wudang", name = "청송", title = "무당 태극검 삼대제자", level = 7,
		pos = Vector3.new(59, 0, 420), face = Vector3.new(118, 0, 410),
		greet = "무량수불. 산을 내려와 태극의 이치를 시험하는 중입니다.",
		duelLine = "부드러움이 단단함을 이기는 것을 보여 드리지요.",
		provokeLine = "무례하군요. 태극검은 화내지 않지만… 오늘은 예외입니다.",
		winLine = "제 검이 아직 둥글지 못했나 봅니다. 사부님께 혼나겠군요.",
		quest = { monster = "monkey", count = 8, line = "원숭이들이 자소궁 공양물을 훔쳐 갑니다. 여덟 마리만 혼내 주시겠어요?", done = "덕분에 공양물이 무사하겠습니다. 무량수불.", story = "공양물 중에 사부님께 올릴 약환이 있었는데, 원숭이들이 그것만 골라 훔쳐 갔습니다. 짐승이 약을 가려 먹다니 이상하지요.", after = "원숭이 굴에서 약환 껍질을 찾았습니다. 누군가 짐승들에게 일부러 먹이를 주고 있었던 것 같아요. 사부님께 여쭤 보겠습니다." },
		look = { robe = rgb(64, 84, 120), trim = rgb(240, 240, 240), hat = "qing", hatColor = rgb(40, 50, 70), weapon = "longsword" },
	},
	{
		sect = "huashan", name = "매검운", title = "화산 매화검수", level = 7,
		pos = Vector3.new(-413, 0, -88), face = Vector3.new(-396, 0, -146),
		greet = "화산의 매화가 피는 계절이오. 그대 검에도 꽃이 피었는지 궁금하군.",
		duelLine = "좋소! 매화검법 스물네 송이 중 몇 송이를 보게 될지.",
		provokeLine = "화산을 모욕하다니! 매화가 피를 머금을 것이오!",
		winLine = "내 검화가 아직 봉오리였군… 훌륭한 솜씨였소.",
		quest = { monster = "wolf", count = 8, line = "화산 기슭 늑대들이 참배객을 위협하오. 여덟 마리만 처리해 주시오.", done = "고맙소. 화산의 이름으로 사례하겠소.", story = "사저와 함께 참배객을 지키다 사저가 늑대에게 물렸소. 늑대가 사람을 두려워하지 않게 된 지 한 달째요.", after = "늑대 무리를 이끌던 놈 목에 쇠사슬 자국이 있었소. 누군가 길들였다는 뜻이지. 사저의 원수는 짐승이 아니라 사람이었군." },
		look = { robe = rgb(236, 232, 240), trim = rgb(170, 60, 110), weapon = "longsword" },
	},
	{
		sect = "zhongnan", name = "현청", title = "종남 비석을 지키는 검객", level = 10,
		pos = Vector3.new(-729, 0, 281), face = Vector3.new(-698, 0, 332),
		greet = "종남의 비석 숲에서 왔소. 선대의 구결을 몸으로 익히는 중이오.",
		duelLine = "비석에 새긴 검결을 그대에게 시험해 보겠소.",
		provokeLine = "선대 고수들의 뜻을 짓밟는 말이군. 검으로 답하겠소.",
		winLine = "구결을 머리로만 알았나 보오. 가르침 고맙소.",
		quest = { monster = "bandit_chief", count = 6, line = "산적 두목들이 비석을 깨 팔아먹으려 하오. 여섯 놈을 막아 주시오.", done = "비석이 무사하오. 이 은혜는 잊지 않겠소.", story = "이 비석엔 선대 장문인들이 천마를 막은 이야기가 새겨져 있소. 산적 두목들이 왜 하필 그걸 노리는지 모르겠소.", after = "두목들이 비석 탁본을 떠 가려 했소. 누군가 천마를 막은 진법을 알아내려는 거요. 종남 장문께 급히 알리겠소." },
		look = { robe = rgb(50, 60, 90), trim = rgb(240, 240, 240), hat = "qing", hatColor = rgb(30, 36, 60), weapon = "longsword" },
	},
	{
		sect = "zhuge", name = "제갈소", title = "제갈세가 진법 수재", level = 12,
		pos = Vector3.new(601, 0, 501), face = Vector3.new(682, 0, 442),
		greet = "그대가 선 자리도 이미 진(陣) 안이라오. 놀라지 마시오, 농담이오.",
		duelLine = "팔괘의 걸음으로 상대해 드리지요. 발밑을 조심하시오.",
		provokeLine = "지략 없는 무례함이란… 진법으로 가르쳐 드리겠소.",
		winLine = "계산이 틀렸군. 그대의 수는 진법 밖에 있었소.",
		quest = { monster = "bandit_chief", count = 6, line = "가문 장원 근처에 산적 두목들이 진을 쳤소. 여섯을 물리쳐 주시오.", done = "훌륭하오. 계산대로요.", story = "진법은 숫자로 풀리지만 사람 마음은 안 풀리오. 장원 사람들이 두목들에게 길을 일러 준 자가 있다고 수군대오.", after = "두목들이 친 진은 제갈 진법을 흉내 낸 것이었소. 가르쳐 준 자가 있소. 귀문 패를 지닌 자... 계산이 맞아떨어지는군." },
		look = { robe = rgb(240, 240, 236), trim = rgb(60, 60, 70), hat = "elder", hatColor = rgb(40, 40, 50), weapon = "longsword" },
	},
	{
		sect = "emei", name = "정혜", title = "아미 속가 여검수", level = 12,
		pos = Vector3.new(-514, 0, 679), face = Vector3.new(-468, 0, 718),
		greet = "아미타불. 금정에서 내려와 길손들을 지키고 있어요.",
		duelLine = "자비로운 검도 날카로울 수 있다는 걸 보여 드릴게요.",
		provokeLine = "불자에게 그런 말을… 오늘만큼은 자비를 거두겠어요.",
		winLine = "제가 졌어요. 그대의 검에도 자비가 있네요.",
		quest = { monster = "snake", count = 8, line = "산길에 독사가 많아 참배객이 다쳐요. 여덟 마리만 쫓아 주세요.", done = "덕분에 길이 안전해졌어요. 고마워요.", story = "속가 제자라 본산에서 늘 뒷전이었어요. 하지만 참배객 지키는 일만큼은 누구보다 잘할 수 있어요.", after = "독사에 물린 참배객 상처가 검게 번져요. 보통 독이 아니에요... 사부님이 말씀하시던 혈독 같아요." },
		look = { robe = rgb(150, 150, 162), trim = rgb(90, 90, 104), weapon = "longsword", bulk = 0.9, longHair = rgb(20, 16, 16) },
	},
	{
		sect = "peng", name = "팽호", title = "하북팽가 방계 도객", level = 14,
		pos = Vector3.new(701, 0, -501), face = Vector3.new(782, 0, -442),
		greet = "하하! 팽가의 도는 무겁다! 한번 받아 볼 텐가?",
		duelLine = "좋다! 오호단문도, 한 칼에 쪼개 주마!",
		provokeLine = "감히 팽가를 비웃어?! 뼈까지 쪼개 주겠다!",
		winLine = "크하하! 졌다 졌어! 팽가 놈이 칭찬하는 건 드문 일이야!",
		quest = { monster = "mounted_bandit", count = 6, line = "마적놈들이 우리 소금 수레를 털었다! 여섯 놈만 박살 내 다오!", done = "시원하다! 팽가는 은혜를 잊지 않는다!", story = "방계라고 본가에선 날 소금 수레나 지키게 한다. 그런데 그 수레마저 털렸으니 낯을 들 수가 없다!", after = "마적놈들 안장주머니에서 붉은 쇳덩이가 쏟아졌다. 소금이 아니라 이걸 실어 나르려고 수레를 턴 거였어!" },
		look = { robe = rgb(130, 34, 30), trim = rgb(40, 30, 26), hat = "band", hatColor = rgb(40, 30, 26), weapon = "dao", bulk = 1.25 },
	},
	{
		sect = "qingcheng", name = "송운", title = "청성 송풍검객", level = 14,
		pos = Vector3.new(-917, 0, 539), face = Vector3.new(-904, 0, 618),
		greet = "대숲 바람 소리 들리시오? 청성의 검은 그 바람을 닮았소.",
		duelLine = "송풍검법, 바람처럼 지나가겠소.",
		provokeLine = "바람도 성나면 나무를 꺾는 법이오.",
		winLine = "바람이 멎었군. 그대의 검이 더 빨랐소.",
		quest = { monster = "poison_toad", count = 8, line = "독두꺼비가 대숲 샘물을 더럽히오. 여덟 마리만 치워 주시오.", done = "샘물이 맑아지겠군. 고맙소.", story = "청성의 송풍검은 맑은 물소리를 들으며 익히오. 샘이 더러워지니 검에서도 탁한 소리가 나는구려.", after = "두꺼비 독이 샘에 일부러 풀린 흔적이 있소. 독을 다루는 솜씨가 보통이 아니오. 당가... 아니, 당가보다 더 오래된 수법이오." },
		look = { robe = rgb(70, 120, 80), trim = rgb(220, 230, 200), hat = "qing", hatColor = rgb(40, 70, 46), weapon = "longsword" },
	},
	{
		sect = "kongtong", name = "철권 위무", title = "공동파 칠상권 권사", level = 16,
		pos = Vector3.new(-501, 0, -493), face = Vector3.new(-442, 0, -506),
		greet = "칠상권은 남보다 나를 먼저 다치게 하지. 그래서 내 주먹은 아프다!",
		duelLine = "주먹과 주먹! 좋다, 덤벼라!",
		provokeLine = "말로 하는 놈은 주먹으로 대답해 주지!",
		winLine = "크윽… 내 몸이 먼저 다쳤군. 대단하다!",
		quest = { monster = "scorpion", count = 8, line = "황토 고원 전갈이 수련장까지 기어든다. 여덟 마리만 밟아 줘라.", done = "좋다! 이제 맨발로 수련할 수 있겠군.", story = "공동의 칠상권은 칠정(七情)을 다스려야 하는 권법이다. 전갈 독에 쏘인 사제들이 화를 못 참고 서로 주먹질을 한다.", after = "전갈 독이 사람의 마음을 어지럽힌다... 이건 독이 아니라 마공이다. 마교의 냄새가 난다." },
		look = { robe = rgb(140, 100, 60), trim = rgb(70, 50, 30), hat = "band", hatColor = rgb(70, 50, 30), bulk = 1.2 },
	},
	{
		sect = "namgung", name = "남궁휘", title = "남궁세가 창궁검수", level = 16,
		pos = Vector3.new(1038, 0, 463), face = Vector3.new(956, 0, 406),
		greet = "남궁의 검은 하늘처럼 끝이 없지요. 그대의 검은 어디까지 닿습니까?",
		duelLine = "창궁무애검법, 명문의 검을 보여 드리지요.",
		provokeLine = "남궁의 이름을 더럽히다니. 용서하지 않겠소.",
		winLine = "명문의 이름이 부끄럽군요. 실력으로 졌습니다.",
		quest = { monster = "bear", count = 6, line = "세가 영지에 곰이 내려와 소작농을 해칩니다. 여섯 마리를 부탁합니다.", done = "남궁세가가 감사를 표하오.", story = "가문 어른들은 소작농 일엔 관심이 없소. 하지만 창궁검은 약한 자를 지키라고 배운 검이오.", after = "곰들이 붉은 눈으로 마을만 노렸소. 가주께 아뢰니 다른 세가에서도 같은 일이 있다 하오. 세가끼리 밀서가 오가고 있소." },
		look = { robe = rgb(40, 80, 150), trim = rgb(220, 180, 70), hat = "elder", hatColor = rgb(20, 20, 30), weapon = "longsword" },
	},
	{
		sect = "tang", name = "당소", title = "사천당가 암기 고수", level = 18,
		pos = Vector3.new(-1117, 0, 858), face = Vector3.new(-1054, 0, 936),
		greet = "당가 정원 근처에선 아무것도 함부로 만지지 마시오. 그대 발밑의 풀도 말이오.",
		duelLine = "만천화우… 피할 수 있다면 피해 보시오.",
		provokeLine = "당가를 얕보는 자는 독이 무엇인지 몸으로 알게 되지.",
		winLine = "허… 내 암기를 다 받아 내다니. 해독제는 줄 테니 안심하시오.",
		quest = { monster = "poison_spider", count = 8, line = "독 재료가 모자라오. 바위밭의 독거미 여덟 마리를 잡아 오시오.", done = "좋은 독이 나오겠군. 사례는 넉넉히 하지.", story = "당가의 암기는 독이 생명이오. 그런데 요즘 누가 당가보다 먼저 독거미를 싹쓸이해 가고 있소.", after = "거미 굴 옆에서 마교 표식이 찍힌 독병을 주웠소. 누군가 당가의 독 재료로 혈독을 빚고 있었던 거요." },
		look = { robe = rgb(30, 50, 40), trim = rgb(120, 200, 120), hat = "bamboo", weapon = "scimitar" },
	},
	{
		sect = "diancang", name = "단검비", title = "점창 쾌검수", level = 22,
		pos = Vector3.new(-1004, 0, 1202), face = Vector3.new(-948, 0, 1224),
		greet = "점창의 쾌검은 한 번이면 족하오. 두 번 휘두르게 하지 마시오.",
		duelLine = "한 번이오. 눈 깜빡이지 마시오.",
		provokeLine = "한 번이면 족하다고 했소.",
		winLine = "…두 번을 휘둘렀는데도 졌군. 그대가 더 빨랐소.",
		quest = { monster = "centipede", count = 6, line = "밀림의 왕지네가 창산 길을 막았소. 여섯 마리면 되오.", done = "빠르군. 마음에 드오.", story = "점창의 쾌검은 빠르기로 천하제일이오. 그런데 지네 따위에 길이 막혀 사부님 서신이 한 달째 묶였소.", after = "길이 뚫리니 서신이 왔소. '서쪽으로 붉은 상자를 실은 배가 간다.' 사부님도 혈철을 쫓고 계셨군." },
		look = { robe = rgb(150, 196, 226), trim = rgb(240, 240, 240), hat = "straw", hatColor = rgb(200, 180, 130), weapon = "longsword", weapon2 = "longsword" },
	},
	{
		sect = "murong", name = "모용연", title = "모용세가 두전성이 전인", level = 22,
		pos = Vector3.new(989, 0, 1192), face = Vector3.new(898, 0, 1234),
		greet = "이피지도 환시피신. 그대의 수로 그대를 상대해 드리지요.",
		duelLine = "어디, 그대의 초식을 빌려 보겠습니다.",
		provokeLine = "무례도 하나의 초식이지요. 그대로 돌려 드리겠습니다.",
		winLine = "돌려 드릴 수가 없을 만큼 강하시군요. 졌습니다.",
		quest = { monster = "river_pirate", count = 8, line = "장강수로채 수적들이 세가의 배를 노립니다. 여덟 명만 물리쳐 주세요.", done = "강남 뱃길이 평온해지겠군요. 감사합니다.", story = "모용가는 남의 무공을 그대로 돌려주는 가문이에요. 그런데 수적들은 우리가 본 적 없는 마공을 써요.", after = "수적 배 밑바닥에 혈철 상자가 가득했어요. 행선지는 서역 진마관. 마교가 다시 칼을 벼리고 있어요." },
		look = { robe = rgb(196, 180, 220), trim = rgb(90, 70, 130), hat = "elder", hatColor = rgb(90, 70, 130), weapon = "longsword" },
	},
	{
		sect = "kunlun", name = "설운", title = "곤륜 운룡 수련생", level = 24,
		pos = Vector3.new(-1086, 0, -379), face = Vector3.new(-1042, 0, -338),
		greet = "설산을 내려온 것은 처음이오. 아래 세상 무인들은 얼마나 강하오?",
		duelLine = "운룡대팔식, 구름을 밟고 상대하겠소.",
		provokeLine = "설산의 바람보다 차가운 말이군. 얼려 주겠소.",
		winLine = "구름에서 떨어졌군… 아래 세상도 만만치 않소.",
		quest = { monster = "tiger", count = 5, line = "범들이 수련 동굴을 차지했소. 다섯을 쫓아내 주시오.", done = "동굴을 되찾았소. 곤륜이 감사하오.", story = "곤륜의 운룡대팔식은 그 동굴 벽화에서 나왔소. 범들이 붉은 눈으로 그곳을 지키는 게 이상하지 않소?", after = "동굴 안에 혈운도인의 흔적이 있었소. 곤륜에서 파문당한 배신자가 범들을 부려 비급을 찾고 있었던 거요." },
		look = { robe = rgb(240, 244, 250), trim = rgb(110, 150, 200), hat = "qing", hatColor = rgb(110, 150, 200), weapon = "longsword" },
	},
}

Wanderers.byId = {}
for _, w in ipairs(Wanderers.list) do
	w.id = "wanderer_" .. w.sect
	w.duelId = "duel_" .. w.sect
	Wanderers.byId[w.id] = w
end

return Wanderers
