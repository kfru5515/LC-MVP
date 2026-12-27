-- Script | 위치: ServerScriptService > Monetization
-- 로벅스 상점 (목록: ReplicatedStorage.RobuxShop, 화면: ShopUI)
--   게임패스: 접속할 때와 산 직후에 플레이어 속성(PassExp·PassGold)을 켠다. 효과는 GameServer가 그 속성을 보고 준다.
--   개발자 상품: ProcessReceipt에서 지금 플레이 중인 캐릭터에게 지급한다.
--     - 같은 구매(PurchaseId)는 계정 데이터 receipts에 적어 두어 두 번 주지 않는다.
--     - 지급한 뒤 바로 저장하고, 저장에 성공했을 때만 PurchaseGranted를 돌려준다.
--       저장이 실패하면 NotProcessedYet → Roblox가 나중에 다시 부르면 이미 적힌 구매라 다시 저장만 시도한다.
--     - 캐릭터를 고르기 전(선택 화면)이면 NotProcessedYet → 캐릭터를 고른 뒤 다시 불릴 때 지급된다.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local RobuxShop = require(ReplicatedStorage:WaitForChild("RobuxShop"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local Api = require(script.Parent:WaitForChild("ServerApi")).waitReady()

local MAX_RECEIPTS = 60 -- 계정에 기억해 둘 최근 구매 수
-- Studio 시험 구매: Studio는 저장소에 못 쓸 수 있어(API 액세스 꺼짐) 저장 결과와 무관하게 지급 완료로 본다
local IS_STUDIO = RunService:IsStudio()

---------------------------------------------------------------------
-- 게임패스
---------------------------------------------------------------------
local function refreshPasses(player)
	for _, pass in ipairs(RobuxShop.passes) do
		if pass.id ~= 0 and not player:GetAttribute(pass.attr) then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.id)
			if ok and owns and player.Parent then
				player:SetAttribute(pass.attr, true)
			end
		end
	end
end

Players.PlayerAdded:Connect(refreshPasses)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(refreshPasses, p)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased then
		return
	end
	local pass = RobuxShop.passById(passId)
	if pass then
		player:SetAttribute(pass.attr, true)
		Api.notify(player, "구매 완료: " .. pass.name .. " — " .. pass.desc)
		if pass.key == "title" then
			Api.refreshNameTags()
		elseif pass.key == "glow" then
			Api.notify(player, "상점에서 강화 빛 색을 고르세요.")
		end
	end
end)

-- 계정에 저장된 시간제 효과·외형 선택을 플레이어 속성으로 옮긴다 (접속·캐릭터 선택 뒤 몇 초 안에)
task.spawn(function()
	while true do
		task.wait(2)
		for _, player in ipairs(Players:GetPlayers()) do
			local account = PlayerData.Account(player)
			if account then
				local untilT = account.expBoostUntil or 0
				if player:GetAttribute("ExpBoostUntil") ~= untilT then
					player:SetAttribute("ExpBoostUntil", untilT)
				end
				local glow = player:GetAttribute("PassGlow") and RobuxShop.glowColor(account.glowColor or "default")
				local want = glow and glow.color or nil
				if player:GetAttribute("GlowColor") ~= want then
					player:SetAttribute("GlowColor", want)
					Api.refreshVisuals(player)
				end
			end
		end
	end
end)

-- 협객 표식: 패스가 확인되면 이름표를 다시 그린다 (이 스크립트가 늦게 시작해도 이미 들어온 사람까지)
local function watchTitle(player)
	player:GetAttributeChangedSignal("PassTitle"):Connect(function()
		Api.refreshNameTags()
	end)
end
Players.PlayerAdded:Connect(watchTitle)
for _, p in ipairs(Players:GetPlayers()) do
	watchTitle(p)
end

---------------------------------------------------------------------
-- 개발자 상품
---------------------------------------------------------------------
local function grant(player, data, product, account)
	local g = product.grant
	if g.expBoost then
		local now = os.time()
		account.expBoostUntil = math.max(account.expBoostUntil or 0, now) + g.expBoost
		player:SetAttribute("ExpBoostUntil", account.expBoostUntil)
	end
	if g.gold then
		data.gold += g.gold
	end
	if g.items then
		for _, pair in ipairs(g.items) do
			Api.addItem(data, pair[1], pair[2])
		end
	end
	if g.box then
		-- 확률 상품: 상점 창에 보이는 표(RobuxShop.boxes) 그대로 굴린다
		local got = {}
		for _ = 1, g.times or 1 do
			local e = RobuxShop.rollBox(g.box)
			if e then
				if e.gold then
					data.gold += e.gold
				end
				if e.expBoost then
					local now = os.time()
					account.expBoostUntil = math.max(account.expBoostUntil or 0, now) + e.expBoost
					player:SetAttribute("ExpBoostUntil", account.expBoostUntil)
				end
				for _, pair in ipairs(e.items or {}) do
					Api.addItem(data, pair[1], pair[2])
				end
				table.insert(got, (e.rare and "★" or "") .. e.label)
				if e.rare then
					-- 귀한 것이 나오면 서버 모두에게 알린다
					for _, p in ipairs(Players:GetPlayers()) do
						Api.notify(p, string.format("寶 %s님이 보물 상자에서 「%s」을(를) 얻었습니다!", player.DisplayName, e.label))
					end
				end
			end
		end
		Api.notify(player, "보물 상자: " .. table.concat(got, ", "))
	end
	Api.notify(player, "구매 완료: " .. product.name .. " 지급되었습니다. 감사합니다!")
	Api.pushState(player)
end

MarketplaceService.ProcessReceipt = function(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local product = RobuxShop.productById(info.ProductId)
	if not player or not product then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local account = PlayerData.Account(player)
	local data = PlayerData.Get(player)
	if not account or not data or (PlayerData.LoadFailed(player) and not IS_STUDIO) then
		if account and not data then
			Api.notify(player, "캐릭터를 고르면 구매한 상품이 지급됩니다.")
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	account.receipts = type(account.receipts) == "table" and account.receipts or {}
	local receipts = account.receipts
	local already = false
	for _, id in ipairs(receipts) do
		if id == info.PurchaseId then
			already = true
			break
		end
	end
	if not already then
		grant(player, data, product, account)
		table.insert(receipts, info.PurchaseId)
		while #receipts > MAX_RECEIPTS do
			table.remove(receipts, 1)
		end
	end

	if PlayerData.Save(player) or IS_STUDIO then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

---------------------------------------------------------------------
-- 클라이언트가 상품을 고르면 서버가 구매 창을 띄운다 (목록에 있는 상품만)
---------------------------------------------------------------------
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local buyRemote = remotes:FindFirstChild("ShopBuy")
if not buyRemote then
	buyRemote = Instance.new("RemoteEvent")
	buyRemote.Name = "ShopBuy" -- C -> S ("pass"|"product", key)
	buyRemote.Parent = remotes
end

local lastBuy = {}
buyRemote.OnServerEvent:Connect(function(player, kind, key)
	if typeof(kind) ~= "string" or typeof(key) ~= "string" then
		return
	end
	local now = os.clock()
	if lastBuy[player] and now - lastBuy[player] < 1 then
		return
	end
	lastBuy[player] = now
	-- 강화 빛 색 고르기 (패스가 있어야)
	if kind == "glow" then
		local account = PlayerData.Account(player)
		if account and player:GetAttribute("PassGlow") and RobuxShop.glowColor(key) then
			account.glowColor = key
			Api.notify(player, "강화 빛 색: " .. RobuxShop.glowColor(key).name)
		end
		return
	end
	local list = kind == "pass" and RobuxShop.passes or kind == "product" and RobuxShop.products or nil
	if not list then
		return
	end
	for _, entry in ipairs(list) do
		if entry.key == key then
			if entry.id == 0 then
				Api.notify(player, "아직 준비 중인 상품입니다.")
			elseif kind == "pass" then
				if player:GetAttribute(entry.attr) then
					Api.notify(player, "이미 가지고 있습니다: " .. entry.name)
				else
					MarketplaceService:PromptGamePassPurchase(player, entry.id)
				end
			else
				if not PlayerData.Get(player) then
					Api.notify(player, "캐릭터를 고른 뒤에 살 수 있습니다.")
				else
					MarketplaceService:PromptProductPurchase(player, entry.id)
				end
			end
			return
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastBuy[player] = nil
end)
