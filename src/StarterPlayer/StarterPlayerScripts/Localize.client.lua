-- 해외 유저 번역: 우리 게임 화면의 숫자 섞인 한글 글자를 번역 가능한 틀로 처리한다 (자세한 방식은 ReplicatedStorage.Tr)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tr = require(ReplicatedStorage:WaitForChild("Tr"))
Tr.watchPlayerGui()
