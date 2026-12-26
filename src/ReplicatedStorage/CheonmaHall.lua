-- ModuleScript | 위치: ReplicatedStorage > CheonmaHall
-- 천마전(天魔殿) 안: 천마신교 총단 맨 안쪽 본전에 들어가면 맵 밖 먼 곳(origin)에 따로 지은 대전으로 옮겨진다 (던전과 같은 방식).
--   지형·장식: tools/_Saewoe.lua S.hall() → workspace.World.Dungeons.cheonma (던전 폴더라 등불이 낮밤에 줄지 않는다)
--   바깥 정문: S.mogyo()의 "HallDoor" (천마전 문) / 정문 밖 무림맹 야영지: S.camp() (총단 정문 밖, 안전지대)
--   진행: ServerScriptService.CheonmaHall
--     1) 호법전: 좌호법·우호법이 옥좌 앞을 지킨다. 천마는 옥좌 위 봉인 속에 잠들어 있다.
--     2) 둘 다 쓰러지면 강림 연출(6초) 뒤 천마가 나온다.
--     3) 천마가 쓰러지면 재정비(REST초) 동안 결전장 문이 봉인되고, 끝나면 두 호법이 다시 선다.
--     안에 아무도 없이 RESET초가 지나면 처음(호법전)으로 돌아간다.
-- 좌표는 모두 origin 기준 (x = 안쪽, z = 옆). 바닥 높이 = origin.Y

local H = {}

H.id = "cheonma"
H.name = "천마전"
H.origin = Vector3.new(6600, 248, 5200)

-- 전실 (들어오면 서는 곳): x 0~44
H.spawn = Vector3.new(10, 0, 0)
H.exit = Vector3.new(3, 0, 0) -- 밖으로 나가는 문
-- 결전장 문 (전실 → 대전). 재정비 중에는 봉인된다
H.sealDoor = Vector3.new(44, 0, 0)
-- 대전: x 46~276, z -66~66, 천장 92
H.hall = { x0 = 46, x1 = 276, z = 66, h = 92 }
H.throne = Vector3.new(254, 0, 0) -- 옥좌 (단 위)
H.descend = Vector3.new(226, 0, 0) -- 천마가 내려서는 자리 (단 앞)
H.guards = {
	boss_demon_left = Vector3.new(208, 0, 24), -- 좌호법 (옥좌에서 보아 왼쪽)
	boss_demon_right = Vector3.new(208, 0, -24), -- 우호법
}

H.REST = 8 * 60 -- 천마를 쓰러뜨린 뒤 다시 열릴 때까지
H.RESET = 45 -- 안이 비어 있으면 이만큼 뒤 처음 상태로
H.DESCEND_TIME = 6 -- 강림 연출 길이 (끝나는 순간 천마가 나온다)

-- 무림맹 전초 야영지 (총단 정문 밖 왼쪽, tools/_Saewoe S.camp): 안전지대 · 총단·천마전에서 쓰러지면 여기서 일어난다
--   정문 자리(-2170, -250)에서 바깥으로 60, 옆으로 -50 (S.mogyo 기준틀). 실제 바닥 높이는 서버가 찾는다
-- 총단 천마전 문 앞 (바깥, 지도·의뢰 표시용. 서버가 실제 문 자리로 ReplicatedStorage 속성 DG_cheonma_Gate를 적는다)
H.door = Vector3.new(-2359, 0, -272)
H.camp = { pos = Vector3.new(-2105, 0, -293), half = 32 }
-- 쓰러진 곳이 이 상자 안이면 야영지에서 부활 (총단 담장 안팎·천마전 안)
H.reviveArea = { center = Vector3.new(-2250, 0, -262), half = Vector3.new(220, 0, 230) }

function H.inCamp(pos)
	local c = H.camp
	return math.abs(pos.X - c.pos.X) <= c.half and math.abs(pos.Z - c.pos.Z) <= c.half
end

function H.world(v)
	return H.origin + v
end

-- 대전 안 (결전장 몬스터가 끝까지 쫓는 상자)
H.arena = {
	center = H.origin + Vector3.new((H.hall.x0 + H.hall.x1) / 2, 0, 0),
	half = Vector3.new((H.hall.x1 - H.hall.x0) / 2 + 2, 0, H.hall.z + 2),
}

-- 천마전 안 어디든 (전실 포함)
function H.at(pos)
	local o = H.origin
	return pos.X > o.X - 20 and pos.X < o.X + H.hall.x1 + 30 and math.abs(pos.Z - o.Z) < H.hall.z + 30 and pos.Y > o.Y - 40 and pos.Y < o.Y + 120
end

-- 대전(결전장) 안
function H.inHall(pos)
	local a = H.arena
	return math.abs(pos.X - a.center.X) <= a.half.X and math.abs(pos.Z - a.center.Z) <= a.half.Z and pos.Y > H.origin.Y - 30 and pos.Y < H.origin.Y + 110
end

return H
