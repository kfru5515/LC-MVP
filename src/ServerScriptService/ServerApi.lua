-- ModuleScript | 위치: ServerScriptService > ServerApi
-- GameServer가 시작할 때 자기 기능(데이터 조회, 아이템 지급, 경험치 지급, 알림, 상태 전송)을 여기에 채운다.
-- 다른 서버 스크립트(Quests 등)는 Api.ready가 true가 될 때까지 기다렸다가 쓴다.
--   Api.getData(player)             지금 플레이 중인 캐릭터 데이터 (없으면 nil)
--   Api.addItem(data, itemId, count) 인벤토리에 아이템 추가
--   Api.grantExp(player, data, n)    경험치 지급 (레벨업 처리 포함)
--   Api.notify(player, text)         로그창 알림
--   Api.pushState(player)            클라이언트에 상태 다시 보내기
local Api = { ready = false }

function Api.waitReady()
	while not Api.ready do
		task.wait(0.1)
	end
	return Api
end

return Api
