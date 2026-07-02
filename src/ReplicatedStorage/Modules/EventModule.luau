local EventConfig = require(script.Parent.Parent.Config.EventConfig)

local EventModule = {}

function EventModule.GetIncomeMultiplier(eventId)
	if not eventId then return 1.0 end
	local tmpl = EventConfig.EventTemplates[eventId]
	if tmpl then return tmpl.incomeMultiplier end
	return 1.0
end

function EventModule.GetMutationMultiplier(eventId)
	if not eventId then return 1.0 end
	local tmpl = EventConfig.EventTemplates[eventId]
	if tmpl then return tmpl.mutationMultiplier end
	return 1.0
end

function EventModule.GetHatchSpeedMultiplier(eventId)
	if not eventId then return 1.0 end
	local tmpl = EventConfig.EventTemplates[eventId]
	if tmpl then return tmpl.hatchSpeedMultiplier end
	return 1.0
end

function EventModule.GetDisplayData(eventId)
	if not eventId then return nil end
	local tmpl = EventConfig.EventTemplates[eventId]
	if not tmpl then return nil end
	return {
		name = tmpl.name,
		description = tmpl.description,
		icon = tmpl.icon,
		color = tmpl.color,
	}
end

function EventModule.IsEventCreature(creatureId)
	return EventConfig.EventCreatures[creatureId] ~= nil
end

function EventModule.IsEventEgg(eggId)
	return EventConfig.EventEggs[eggId] ~= nil
end

return EventModule
