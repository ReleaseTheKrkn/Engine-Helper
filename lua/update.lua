if not EngineHelper then
    dofile(ModPath .. "lua/core.lua")
end

local EH = EngineHelper

Hooks:PreHook(GameSetup, "init_game", "EngineHelper_ResetForGame", function()
    EH:Protect("marker cleanup", EH.Reset, EH)
end)

Hooks:PreHook(GameSetup, "update", "EngineHelper_MaintainCorrectEngineMarker", function(self, t)
    EH:Protect("engine marker", EH.Update, EH, t)
end)

Hooks:PreHook(GameSetup, "destroy", "EngineHelper_RemoveMarkerOnExit", function()
    EH:Protect("marker cleanup", EH.Reset, EH)
end)
