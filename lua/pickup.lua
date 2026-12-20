if not EngineHelper then
    dofile(ModPath .. "lua/core.lua")
end

local EH = EngineHelper

Hooks:PreHook(CarryInteractionExt, "interact", "EngineHelper_CorrectEnginePickup", function(self)
    EH:Protect("engine marker", EH.OnPickup, EH, self._unit)
end)

Hooks:PreHook(CarryInteractionExt, "sync_interacted", "EngineHelper_CorrectEngineSyncPickup", function(self)
    EH:Protect("engine marker", EH.OnPickup, EH, self._unit)
end)
