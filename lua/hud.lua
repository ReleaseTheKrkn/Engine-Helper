if not EngineHelper then
    dofile(ModPath .. "lua/core.lua")
end

local EH = EngineHelper

local function setup_marker()
    EH._hud_marker_panel = nil
    EH:CreateHUDMarker()

    if EH._target_unit and alive(EH._target_unit) then
        EH:UpdateHUDMarker(EH._target_unit)
    end
end

Hooks:PostHook(HUDManager, "_setup_player_info_hud_pd2", "EngineHelper_SetupIndependentMarker", function()
    EH:Protect("engine marker", setup_marker)
end)
