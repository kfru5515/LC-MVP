-- ModuleScript | 위치: ReplicatedStorage > Dungeons
-- 던전: 바깥 입구(gate)에서 들어가면 맵 밖 먼 곳(origin)에 따로 지은 지하 공간으로 옮겨진다 (본거지 대전과 같은 방식).
--   서버 Dungeons 스크립트: 입구·출구 ProximityPrompt, 플레이어 속성 InDungeon = 던전 id
--   지형·장식: tools/_Dungeons.lua (Studio 편집 모드에서 한 번 지어 둔다) → workspace.World.Dungeons.<id>
--   몬스터: workspace.SpawnPoints 의 Part (Attribute Dungeon = id, RayUp = 6, Wander = 어슬렁 반경)
--   보스: MonsterData lair = 보스 방 가운데 (안쪽 좌표), mapLair = 바깥 입구 (지도·의뢰 표시용)
-- nodes: 방 (origin 기준 x, z / r 반지름 / h 천장 높이). 바닥은 모두 origin.Y. 차례대로 굴(tunnel)로 잇는다.
-- spawns: { 방 이름, 몬스터 id, 수 } — 방 둘레에 고르게 놓는다. "t1"처럼 쓰면 n1→다음 방 사이 굴 가운데

local Dungeons = {}

Dungeons.list = {
	{
		id = "dokryong",
		name = "독룡동",
		han = "毒龍洞",
		band = { 18, 23 },
		boss = "boss_serpent",
		region = "tang", -- 사천당가 뒷산
		gate = Vector3.new(-1393, 2, 800), -- 바깥 동굴 입구 (산기슭, 동쪽을 본다)
		gateFace = Vector3.new(1, 0, 0),
		origin = Vector3.new(4400, 248, 5200),
		style = "poison",
		tunnelW = 18,
		tunnelH = 15,
		nodes = {
			{ name = "entry", x = 0, z = 0, r = 16, h = 16 },
			{ name = "web", x = 64, z = -22, r = 20, h = 18 }, -- 독거미 둥지 (거미줄)
			{ name = "pool", x = 132, z = 8, r = 28, h = 26 }, -- 독물 고인 동굴 (두꺼비·독사)
			{ name = "den", x = 196, z = -30, r = 20, h = 18 }, -- 왕지네 굴
			{ name = "boss", x = 278, z = 0, r = 44, h = 36 }, -- 독룡담: 지하 독물 호수
		},
		spawns = {
			{ "web", "poison_spider", 3 },
			{ "web", "snake", 1 },
			{ "t2", "poison_spider", 1 },
			{ "pool", "poison_toad", 3 },
			{ "pool", "snake", 2 },
			{ "t3", "centipede", 1 },
			{ "den", "centipede", 3 },
		},
	},
	{
		id = "hyeolun",
		name = "혈운동천",
		han = "血雲洞天",
		band = { 23, 28 },
		boss = "boss_bloodtao",
		region = "kunlun", -- 곤륜·공동 사이 깊은 협곡
		gate = Vector3.new(-1042, 2, -860), -- 협곡 서쪽 벼랑 아래 (동쪽을 본다). 지도·미니맵 남쪽 끝(z = -900) 안쪽이라 표시가 보인다
		gateFace = Vector3.new(1, 0, 0),
		origin = Vector3.new(5400, 248, 5200),
		style = "blood",
		tunnelW = 18,
		tunnelH = 16,
		nodes = {
			{ name = "entry", x = 0, z = 0, r = 16, h = 18 },
			{ name = "crypt", x = 64, z = 20, r = 22, h = 20 }, -- 강시 안치소 (관·부적)
			{ name = "pond", x = 132, z = -12, r = 26, h = 24 }, -- 혈지(血池): 핏물 못 (원귀·혈랑)
			{ name = "altar", x = 196, z = 24, r = 22, h = 22 }, -- 마교 제단 (교도)
			{ name = "boss", x = 276, z = 0, r = 42, h = 36 }, -- 혈운전(血雲殿)
		},
		spawns = {
			{ "crypt", "jiangshi", 3 },
			{ "t2", "wraith", 1 },
			{ "pond", "wraith", 2 },
			{ "pond", "blood_wolf", 2 },
			{ "t3", "jiangshi", 1 },
			{ "altar", "demon_cultist", 2 },
			{ "altar", "jiangshi", 1 },
		},
	},
}

Dungeons.byId = {}
for _, d in ipairs(Dungeons.list) do
	Dungeons.byId[d.id] = d
	d.nodeBy = {}
	for i, n in ipairs(d.nodes) do
		n.i = i
		d.nodeBy[n.name] = n
	end
end

-- 방 가운데 (월드 좌표, 바닥 높이)
function Dungeons.nodePos(d, name)
	local n = d.nodeBy[name]
	return d.origin + Vector3.new(n.x, 0, n.z)
end

-- 천마전 안 (맵 밖, ReplicatedStorage.CheonmaHall): 던전처럼 InDungeon = "cheonma" (실내 조명·지도 위치)
local CheonmaHall = require(script.Parent:WaitForChild("CheonmaHall"))
Dungeons.hall = { id = CheonmaHall.id, name = CheonmaHall.name }

-- 맵 밖 던전 안에 있는지 (좌표로). 천마전 안이면 Dungeons.hall
function Dungeons.at(pos)
	for _, d in ipairs(Dungeons.list) do
		local o = d.origin
		if pos.X > o.X - 80 and pos.X < o.X + 360 and pos.Z > o.Z - 120 and pos.Z < o.Z + 120 and pos.Y > o.Y - 40 and pos.Y < o.Y + 90 then
			return d
		end
	end
	if CheonmaHall.at(pos) then
		return Dungeons.hall
	end
	return nil
end

return Dungeons
