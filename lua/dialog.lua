if not EngineHelper then
    dofile(ModPath .. "lua/core.lua")
end

local EH = EngineHelper

Hooks:PostHook(DialogManager, "queue_dialog", "EngineHelper_WatchBasementDialogue", function(self, dialog_id)
    if dialog_id == "pln_bo2_33" then
        EH:Protect("engine marker", EH.ActivateObjective, EH)
    end
end)
