local TradingModule = {}

TradingModule.MaxCreaturesPerTrade = 4

function TradingModule.ValidateTradeOffer(playerInventory, offer)
	if not offer or typeof(offer) ~= "table" then return false end
	if #offer > TradingModule.MaxCreaturesPerTrade then return false end
	
	local inventoryCounts = {}
	for _, instId in playerInventory do
		inventoryCounts[instId] = (inventoryCounts[instId] or 0) + 1
	end
	
	local offerCounts = {}
	for _, instId in offer do
		offerCounts[instId] = (offerCounts[instId] or 0) + 1
	end
	
	for instId, count in offerCounts do
		if (inventoryCounts[instId] or 0) < count then
			return false
		end
	end
	
	return true
end

return TradingModule
