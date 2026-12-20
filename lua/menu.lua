if not EngineHelper then
    dofile(ModPath .. "lua/core.lua")
end

local EH = EngineHelper

Hooks:Add("LocalizationManagerPostInit", "EngineHelper_Localization", function(localization_manager)
    localization_manager:load_localization_file(EH.mod_path .. "loc/english.txt")
end)

Hooks:Add("MenuManagerInitialize", "EngineHelper_Menu", function()
    local function save_and_refresh(refresh_hud)
        EH:SaveSettings()
        EH:Protect("marker colors", EH.ApplyHUDMarkerColors, EH, refresh_hud)
    end

    MenuCallbackHandler.EngineHelperSetColorMode = function(_, item)
        local mode = item:value()

        EH.settings.waypoint_color_mode = mode == "custom" and "custom" or "hud"
        save_and_refresh(EH.settings.waypoint_color_mode == "hud")
    end

    MenuCallbackHandler.EngineHelperSetRed = function(_, item)
        EH.settings.waypoint_color_red = math.clamp(math.floor(tonumber(item:value()) + 0.5), 0, 255)
        save_and_refresh(false)
    end

    MenuCallbackHandler.EngineHelperSetGreen = function(_, item)
        EH.settings.waypoint_color_green = math.clamp(math.floor(tonumber(item:value()) + 0.5), 0, 255)
        save_and_refresh(false)
    end

    MenuCallbackHandler.EngineHelperSetBlue = function(_, item)
        EH.settings.waypoint_color_blue = math.clamp(math.floor(tonumber(item:value()) + 0.5), 0, 255)
        save_and_refresh(false)
    end

    MenuCallbackHandler.EngineHelperResetSettings = function(_, item)
        EH:ConfirmResetSettings(item)
    end

    MenuHelper:LoadFromJsonFile(EH.mod_path .. "menu/options.json", EH, EH.settings)
end)
