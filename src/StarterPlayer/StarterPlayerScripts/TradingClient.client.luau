local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local function waitForChildTimeout(parent, name, timeout)
	local child = parent:FindFirstChild(name)
	if child then return child end
	local start = os.clock()
	while os.clock() - start < (timeout or 10) do
		child = parent:FindFirstChild(name)
		if child then return child end
		task.wait(0.2)
	end
	return nil
end

local remoteFolder = waitForChildTimeout(ReplicatedStorage, "MutantRanchRemotes", 10)
local sendTradeRequestRF = remoteFolder and waitForChildTimeout(remoteFolder, "SendTradeRequest", 5)
local acceptTradeRequestRF = remoteFolder and waitForChildTimeout(remoteFolder, "AcceptTradeRequest", 5)
local updateTradeOfferRE = remoteFolder and waitForChildTimeout(remoteFolder, "UpdateTradeOffer", 5)
local confirmTradeRF = remoteFolder and waitForChildTimeout(remoteFolder, "ConfirmTrade", 5)
local cancelTradeRE = remoteFolder and waitForChildTimeout(remoteFolder, "CancelTrade", 5)

-- Simple client UI hookups. Ideally this connects to a TradingUI ScreenGui.
-- For now, we will print to output for debug and minimal alerts.

cancelTradeRE.OnClientEvent:Connect(function(msg)
	print("[Trade Alert] " .. tostring(msg))
	-- Fallback to chat/StarterGui alert
	pcall(function()
		StarterGui:SetCore("SendNotification", {
			Title = "Trading";
			Text = tostring(msg);
			Duration = 5;
		})
	end)
end)

updateTradeOfferRE.OnClientEvent:Connect(function(offer)
	print("[Trade Offer Update]", offer)
end)

-- Provide a global for quick debug usage
_G.SendTrade = function(targetPlayerName)
	for _, p in Players:GetPlayers() do
		if p.Name == targetPlayerName then
				    local ok, res = pcall(function() return sendTradeRequestRF and sendTradeRequestRF:InvokeServer(p) end)
				    print("Trade Request Sent:", ok and res or (res or "error"))
			print("Trade Request Sent:", res)
			return
		end
	end
	print("Player not found")
end

_G.AcceptTrade = function(senderPlayerName)
	for _, p in Players:GetPlayers() do
		if p.Name == senderPlayerName then
			local ok, res = pcall(function() return acceptTradeRequestRF and acceptTradeRequestRF:InvokeServer(p) end)
			print("Trade Accepted:", ok and res or (res or "error"))
			return
		end
	end
	print("Player not found")
end

_G.OfferTrade = function(creatureIdList)
	pcall(function() if updateTradeOfferRE then updateTradeOfferRE:FireServer(creatureIdList) end end)
end

_G.ConfirmTrade = function()
	local ok, res = pcall(function() return confirmTradeRF and confirmTradeRF:InvokeServer() end)
	print("Confirm Trade:", ok and res or (res or "error"))
end

print("[BOOT] TradingClient ready")
