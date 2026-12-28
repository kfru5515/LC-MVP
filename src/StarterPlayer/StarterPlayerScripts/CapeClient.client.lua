-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > CapeClient
-- 망토가 천처럼 움직인다 (2026-12-28).
--   서버(ArmorLooks)가 망토 판을 용접 대신 어깨선 Motor6D "CapeHinge"(태그 LCCape)로 매단다.
--   이 스크립트가 모든 캐릭터의 망토 경첩 Transform을 매 프레임 바꾼다 (내 캐릭터뿐 아니라 남의 캐릭터도, 화면에만):
--     · 앞으로 달릴수록 뒤로 들린다 (최대 약 70도), 떨어질 때도 위로 펄럭인다
--     · 빠를수록 빠르고 크게 펄럭이고, 서 있을 때는 바람에 살랑인다
--     · 옆으로 움직이거나 돌면 반대쪽으로 휘고, 옆자락(Side ±1)은 가운데 판과 엇박자로 바깥으로 벌어진다
--   급하게 바뀌지 않게 지수 평활(부드럽게 따라감). 멀리 있는 캐릭터는 건너뛴다.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local TAG = "LCCape"
local FAR = 160 -- 이보다 먼 망토는 움직이지 않는다 (성능)

local state = setmetatable({}, { __mode = "k" }) -- [Motor6D] = { x, z, ph }
local rad = math.rad
local clamp = math.clamp

RunService.PreSimulation:Connect(function(dt)
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position
	local t = os.clock()
	local a = 1 - math.exp(-math.min(dt, 0.1) * 7)
	for _, m in ipairs(CollectionService:GetTagged(TAG)) do
		local torso = m.Part0
		if torso and m.Part1 and m:IsA("Motor6D") and torso:IsDescendantOf(workspace) then
			local char = torso.Parent
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root and (not camPos or (root.Position - camPos).Magnitude < FAR) then
				local st = state[m]
				if not st then
					st = { x = 0, z = 0, ph = math.random() * 10 }
					state[m] = st
				end
				local v = root.AssemblyLinearVelocity
				local lv = torso.CFrame:VectorToObjectSpace(v)
				local speed = math.sqrt(v.X * v.X + v.Z * v.Z)
				local fwd = math.max(0, -lv.Z) -- 앞으로 가는 빠르기 (앞 = -Z)
				local backward = math.max(0, lv.Z)
				local fall = math.max(0, -v.Y)
				local rise = math.max(0, v.Y)
				local side = m:GetAttribute("Side") or 0
				local ph = st.ph + side * 1.3

				-- 뒤로 들림 (+ 펄럭임 + 바람)
				local lift = fwd * 2.4 + fall * 2.0 - rise * 0.6 - backward * 1.2
				local flutter = math.sin(t * (5 + speed * 0.35) + ph) * (1.5 + speed * 0.35)
				local breeze = math.sin(t * 1.1 + ph) * 2.5 + math.sin(t * 2.3 + ph * 0.7) * 1.2
				local tx = clamp(lift * (side ~= 0 and 0.9 or 1) + flutter + breeze, -12, 78)
				-- 옆으로 휨: 옆 움직임과 회전의 반대쪽 + 옆자락은 바깥으로 벌어진다
				local spin = root.AssemblyAngularVelocity.Y
				local tz = clamp(-lv.X * 1.6 + spin * 5, -25, 25)
				if side ~= 0 then
					tz += side * (3 + speed * 0.3 + math.sin(t * 4 + ph) * 2)
				end

				st.x += (tx - st.x) * a
				st.z += (tz - st.z) * a
				m.Transform = CFrame.Angles(-rad(st.x), 0, rad(st.z))
			end
		end
	end
end)
