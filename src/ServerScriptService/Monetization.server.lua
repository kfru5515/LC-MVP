-- Script | 위치: ServerScriptService > Monetization
-- 로벅스 상점 (목록: ReplicatedStorage.RobuxShop, 화면: ShopUI)
--   게임패스: 접속할 때와 산 직후에 플레이어 속성(PassExp·PassGold)을 켠다. 효과는 GameServer가 그 속성을 보고 준다.
--   개발자 상품: ProcessReceipt에서 지금 플레이 중인 캐릭터에게 지급한다.
--     - 같은 구매(PurchaseId)는 계정 데이터 receipts에 적어 두어 두 번 주지 않는다.
--     - 지급한 뒤 바로 저장하고, 저장에 성공했을 때만 PurchaseGranted를 돌려준다.
--       저장이 실패하면 NotProcessedYet → Roblox가 나중에 다시 부르면 이미 적힌 구매라 다시 저장만 시도한다.
--     - 캐릭터를 고르기 전(선택 화면)이면 NotProcessedYet → 캐릭터를 고른 뒤 다시 불릴 때 지급된다.
--   보따리 (확률 상품, RobuxShop.bundles): 사면 가방에 들어오고, 누르면 한 번씩 연다 (Api.bundleOpen).
--     - 보따리 하나마다 남은 횟수(uses)와 다음에 열 수 있는 시각(nextOpen, os.time)을 기억한다
--     - 계정당 주 10개 (account.bundleWeek = { week, n }), 유료 확률 상품이 막힌 지역이면 팔지 않는다 (PolicyService)

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PolicyService = game:GetService("PolicyService")

local RobuxShop = require(ReplicatedStorage:WaitForChild("RobuxShop"))
local ItemData = require(ReplicatedStorage:WaitForChild("ItemData"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local Api = require(script.Parent:WaitForChild("ServerApi")).waitReady()

local MAX_RECEIPTS = 60 -- 계정에 기억해 둘 최근 구매 수
-- Studio 시험 구매: Studio는 저장소에 못 쓸 수 있어(API 액세스 꺼짐) 저장 결과와 무관하게 지급 완료로 본다
local IS_STUDIO = RunService:IsStudio()
local giveBundle, countWeekly -- 보따리 (아래에서 정의)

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
				-- 이번 주 보따리 구매 수 (상점 창에 「이번 주 n/10」)
				local bw = account.bundleWeek
				local n = (type(bw) == "table" and bw.week == RobuxShop.weekId()) and bw.n or 0
				if player:GetAttribute("BundleWeek") ~= n then
					player:SetAttribute("BundleWeek", n)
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
---------------------------------------------------------------------
-- 보따리
---------------------------------------------------------------------
local USES, COOLDOWN = RobuxShop.BUNDLE_USES, RobuxShop.BUNDLE_COOLDOWN

-- 이번 주 구매 수 (주가 바뀌면 0부터)
local function weekly(account)
	local week = RobuxShop.weekId()
	if type(account.bundleWeek) ~= "table" or account.bundleWeek.week ~= week then
		account.bundleWeek = { week = week, n = 0 }
	end
	return account.bundleWeek
end
countWeekly = function(account, n)
	weekly(account).n += n
end

-- 보따리 n개를 가방에 (하나씩 따로: 남은 횟수·대기 시간을 각자 가진다)
giveBundle = function(data, key, n)
	local B = RobuxShop.bundles[key]
	for _ = 1, n do
		local it = Api.addItem(data, B.item, 1)
		it.uses = USES
		it.nextOpen = 0
	end
end

-- 표의 한 줄을 지급하고 보이는 글을 돌려준다
local function applyEntry(player, data, e)
	if e.gold then
		data.gold += e.gold
	end
	if e.expBoost then
		local account = PlayerData.Account(player)
		if account then
			account.expBoostUntil = math.max(account.expBoostUntil or 0, os.time()) + e.expBoost
			player:SetAttribute("ExpBoostUntil", account.expBoostUntil)
		end
	end
	for _, pair in ipairs(e.items or {}) do
		Api.addItem(data, pair[1], pair[2])
	end
	if e.sectMat then
		-- 전수받은 문파 가운데 하나 (없으면 아무 문파)
		local pool = {}
		local learned = type(data.arts) == "table" and data.arts.learned
		if type(learned) == "table" then
			for sect, on in pairs(learned) do
				if on and ItemData.items["mat_sect_" .. sect] then
					table.insert(pool, sect)
				end
			end
		end
		if #pool == 0 then
			for _, e2 in ipairs(ItemData.sects or {}) do
				table.insert(pool, e2[1]) -- ItemData.sects는 { 문파 id, ... } 배열
			end
		end
		table.sort(pool)
		if #pool > 0 then
			local id = "mat_sect_" .. pool[math.random(#pool)]
			Api.addItem(data, id, e.sectMat)
			return ItemData.items[id].name .. " " .. e.sectMat .. "개"
		end
	end
	return e.label
end

local function announce(player, bundleName, text)
	for _, p in ipairs(Players:GetPlayers()) do
		Api.notify(p, string.format("袋 %s님이 %s에서 「%s」을(를) 얻었습니다!", player.DisplayName, bundleName, text))
	end
end

-- 보따리 한 번 열기 (가방에서 누르면 GameServer가 부른다)
Api.bundleOpen = function(player, data, item)
	local def = ItemData.items[item.id]
	local B = def and def.bundle and RobuxShop.bundles[def.bundle]
	if not B then
		return false
	end
	local now = os.time()
	item.uses = item.uses or USES
	if (item.nextOpen or 0) > now then
		local left = item.nextOpen - now
		Api.notify(player, string.format("%s는 %d분 %d초 뒤에 다시 열 수 있습니다. (남은 %d번)", B.name, left // 60, left % 60, item.uses))
		return false
	end
	local e = RobuxShop.roll(B.draws)
	local got = applyEntry(player, data, e)
	item.uses -= 1
	item.nextOpen = now + COOLDOWN
	local msg = string.format("%s (%d/%d): %s%s", B.name, USES - item.uses, USES, e.rare and "★" or "", got)
	if e.rare then
		announce(player, B.name, got)
	end
	if item.uses <= 0 then
		-- 10번째: 행운 주머니 확정 + 상위 보따리 확률
		Api.removeItem(data, item.uid)
		if B.lucky then
			local l = RobuxShop.roll(B.lucky)
			local lg = applyEntry(player, data, l)
			msg ..= string.format(" · %s: %s%s", B.lucky.name, l.rare and "★" or "", lg)
			if l.rare then
				announce(player, B.lucky.name, lg)
			end
		end
		local up = B.upgrade
		if up and math.random() < up.chance then
			giveBundle(data, up.to, up.count)
			local name = RobuxShop.bundles[up.to].name
			msg ..= string.format(" · ★%s %d개!", name, up.count)
			announce(player, B.name, name .. " " .. up.count .. "개")
		end
	end
	Api.notify(player, msg)
	Api.pushState(player)
	return true
end

-- 유료 확률 상품이 막힌 지역인지 (모르면 막는다)
local function checkPolicy(player)
	local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
	local blocked = not ok or type(info) ~= "table" or info.ArePaidRandomItemsRestricted == true
	if player.Parent then
		player:SetAttribute("NoPaidRandom", blocked)
	end
end
Players.PlayerAdded:Connect(checkPolicy)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(checkPolicy, p)
end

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
	if g.bundle then
		giveBundle(data, g.bundle, 1)
		if product.weekly then
			countWeekly(account, 1)
			player:SetAttribute("BundleWeek", account.bundleWeek.n)
		end
		Api.notify(player, "가방에 " .. RobuxShop.bundles[g.bundle].name .. "가 들어왔습니다. 눌러서 여세요 (6분마다 1번, 10번).")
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
			elseif entry.retired then
				Api.notify(player, "판매가 끝난 상품입니다.")
			elseif kind == "pass" then
				if player:GetAttribute(entry.attr) then
					Api.notify(player, "이미 가지고 있습니다: " .. entry.name)
				else
					MarketplaceService:PromptGamePassPurchase(player, entry.id)
				end
			else
				local account = PlayerData.Account(player)
				if not PlayerData.Get(player) then
					Api.notify(player, "캐릭터를 고른 뒤에 살 수 있습니다.")
				elseif entry.random and player:GetAttribute("NoPaidRandom") ~= false then
					Api.notify(player, "이 지역에서는 확률형 상품을 살 수 없습니다.")
				elseif entry.weekly and account and weekly(account).n >= entry.weekly then
					Api.notify(player, string.format("%s는 계정당 주 %d개까지 살 수 있습니다. (수요일 0시에 초기화)", entry.name, entry.weekly))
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
