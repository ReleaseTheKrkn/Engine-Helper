if not EngineHelper then
    dofile(ModPath .. "lua/core.lua")
end

local EH = EngineHelper

Hooks:PostHook(PlayerManager, "sync_carry_data", "EngineHelper_CorrectEngineBagSpawned", function(
    self,
    unit,
    carry_id
)
    EH:Protect("engine marker", EH.OnCarrySpawned, EH, unit, carry_id)
end)
