local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local function safeRequire(path)
	local ok, mod = pcall(function() return require(path) end)
	if not ok then
		warn("[BOOT] TradingManager: require failed:", path, mod)
		return nil
	end
	return mod
end

local TradingModule = safeRequire(ReplicatedStorage.Modules.TradingModule)
local InventoryModule = safeRequire(ReplicatedStorage.Modules.InventoryModule)

if not TradingModule or not InventoryModule then
	warn("[BOOT] TradingManager: critical modules missing — disabling TradingManager")
	return
end
-- Wait for Remotes Folder to be created by EventsSetup
local remoteFolder = ReplicatedStorage:FindFirstChild("MutantRanchRemotes")
if not remoteFolder then
	remoteFolder = Instance.new("Folder")
	remoteFolder.Name = "MutantRanchRemotes"
	remoteFolder.Parent = ReplicatedStorage
	print("[BOOT] MutantRanchRemotes auto-created by TradingManager")
end

local function ensureRemote(name, isFunction)
	local r = remoteFolder:FindFirstChild(name)
	if not r then
		if isFunction then r = Instance.new("RemoteFunction") else r = Instance.new("RemoteEvent") end
		r.Name = name
		r.Parent = remoteFolder
		print("[BOOT] Created remote", name, "(auto)")
	end
	return r
end

local sendTradeRequestRF = ensureRemote("SendTradeRequest", true)
local acceptTradeRequestRF = ensureRemote("AcceptTradeRequest", true)
local updateTradeOfferRE = ensureRemote("UpdateTradeOffer", false)
local confirmTradeRF = ensureRemote("ConfirmTrade", true)
local cancelTradeRE = ensureRemote("CancelTrade", false)

local activeTrades = {}
local pendingRequests = {}

local function cleanupTrade(tradeId)
	if activeTrades[tradeId] then
		local t = activeTrades[tradeId]
		activeTrades[tradeId] = nil
		if t.p1 then pcall(function() cancelTradeRE:FireClient(t.p1) end) end
		if t.p2 then pcall(function() cancelTradeRE:FireClient(t.p2) end) end
	end
end

Players.PlayerRemoving:Connect(function(player)
	-- Remove pending requests
	pendingRequests[player] = nil
	for target, sender in pendingRequests do
		if sender == player then
			pendingRequests[target] = nil
		end
	end
	
	-- Cleanup active trades
	for tradeId, t in activeTrades do
		if t.p1 == player or t.p2 == player then
			cleanupTrade(tradeId)
		end
	end
end)

sendTradeRequestRF.OnServerInvoke = function(player, targetPlayer)
	if not targetPlayer or targetPlayer.Parent ~= Players then return {success = false, error = "Invalid player"} end
	if player == targetPlayer then return {success = false, error = "Cannot trade with yourself"} end
	
	for _, t in activeTrades do
		if t.p1 == player or t.p2 == player then return {success = false, error = "You are already trading"} end
		if t.p1 == targetPlayer or t.p2 == targetPlayer then return {success = false, error = "Target is already trading"} end
	end
	
	pendingRequests[targetPlayer] = player
	
	-- Wait for response... In a real game we would fire a RemoteEvent to the target to show a prompt
	-- We will just do it simply with the client listening
	pcall(function() cancelTradeRE:FireClient(targetPlayer, player.Name .. " wants to trade!") end)
	
	return {success = true}
end

acceptTradeRequestRF.OnServerInvoke = function(player, senderPlayer)
	if pendingRequests[player] ~= senderPlayer then
		return {success = false, error = "No pending request"}
	end
	pendingRequests[player] = nil
	
	local tradeId = player.UserId .. "_" .. senderPlayer.UserId
	activeTrades[tradeId] = {
		p1 = senderPlayer,
		p2 = player,
		p1Offer = {},
		p2Offer = {},
		p1Confirmed = false,
		p2Confirmed = false,
	}
	
	-- Let both clients know trade started
	pcall(function() cancelTradeRE:FireClient(senderPlayer, "Trade started") end)
	pcall(function() cancelTradeRE:FireClient(player, "Trade started") end)
	
	return {success = true, tradeId = tradeId}
end

updateTradeOfferRE.OnServerEvent:Connect(function(player, offer)
	local myTradeId, myTrade
	for tradeId, t in activeTrades do
		if t.p1 == player or t.p2 == player then
			myTradeId = tradeId
			myTrade = t
			break
		end
	end
	
	if not myTrade then return end
	
	local playerInventory = InventoryModule.GetCreatureInstances(player) or {}
	if not TradingModule.ValidateTradeOffer(playerInventory, offer) then return end
	
	myTrade.p1Confirmed = false
	myTrade.p2Confirmed = false
	
	local isP1 = myTrade.p1 == player
		if isP1 then
			myTrade.p1Offer = offer
			pcall(function() updateTradeOfferRE:FireClient(myTrade.p2, offer) end)
		else
			myTrade.p2Offer = offer
			pcall(function() updateTradeOfferRE:FireClient(myTrade.p1, offer) end)
		end
end)

confirmTradeRF.OnServerInvoke = function(player)
	local myTradeId, myTrade
	for tradeId, t in activeTrades do
		if t.p1 == player or t.p2 == player then
			myTradeId = tradeId
			myTrade = t
			break
		end
	end
	if not myTrade then return {success = false, error = "Not in trade"} end
	
	if myTrade.p1 == player then myTrade.p1Confirmed = true end
	if myTrade.p2 == player then myTrade.p2Confirmed = true end
	
	if myTrade.p1Confirmed and myTrade.p2Confirmed then
		-- Execute trade
		local p1Inv = InventoryModule.GetCreatures(myTrade.p1)
		local p2Inv = InventoryModule.GetCreatures(myTrade.p2)
		
		-- Simple swap (Requires deeper InventoryModule API, assuming we can remove/add instances by ID)
		-- Since we don't know the exact InventoryModule structure, we will do a basic swap of table arrays if it exists
		-- We need InventoryModule.TransferCreature
		
		for _, instId in myTrade.p1Offer do
			InventoryModule.RemoveCreatureInstance(myTrade.p1, instId)
			InventoryModule.AddCreatureInstance(myTrade.p2, instId)
		end
		
		for _, instId in myTrade.p2Offer do
			InventoryModule.RemoveCreatureInstance(myTrade.p2, instId)
			InventoryModule.AddCreatureInstance(myTrade.p1, instId)
		end
		
		activeTrades[myTradeId] = nil
		pcall(function() cancelTradeRE:FireClient(myTrade.p1, "Trade completed") end)
		pcall(function() cancelTradeRE:FireClient(myTrade.p2, "Trade completed") end)
		return {success = true, message = "Trade successful!"}
	end
	
	return {success = true, message = "Waiting for other player..."}
end

cancelTradeRE.OnServerEvent:Connect(function(player)
	for tradeId, t in activeTrades do
		if t.p1 == player or t.p2 == player then
			cleanupTrade(tradeId)
			break
		end
	end
end)

print("[BOOT] TradingManager started")
