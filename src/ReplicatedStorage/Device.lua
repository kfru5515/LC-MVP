-- 기기 판별 (클라이언트 전용). 모든 UI 스크립트가 이 값 하나를 같이 쓴다.
-- isMobile: 터치 화면이고 키보드가 없는 기기 (폰·태블릿).
--   스튜디오의 기기 에뮬레이터는 키보드가 있다고 알려 주므로, 스튜디오에서 터치가 켜져 있으면 모바일로 본다
--   (그래야 에뮬레이터로 모바일 화면을 그대로 확인할 수 있다).
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Device = {}
Device.isTouch = UserInputService.TouchEnabled
Device.isMobile = UserInputService.TouchEnabled and (not UserInputService.KeyboardEnabled or RunService:IsStudio())

return Device
