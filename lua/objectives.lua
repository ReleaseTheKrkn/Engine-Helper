if not EngineHelper then
    dofile(ModPath .. "lua/core.lua")
end

local EH = EngineHelper

local function watch_objective(objectives_manager, id)
    local objective = objectives_manager._objectives and objectives_manager._objectives[id]

    if EH:ObjectiveOpensLaboratory(id, objective) then
        EH:ActivateObjective()
    end
end

Hooks:PostHook(ObjectivesManager, "activate_objective", "EngineHelper_WatchLaboratoryObjective", function(self, id)
    EH:Protect("engine marker", watch_objective, self, id)
end)
