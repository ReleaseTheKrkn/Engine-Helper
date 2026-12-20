if not EngineHelper then
    dofile(ModPath .. "lua/core.lua")
end

local EH = EngineHelper
local correct_engine_positions = {
    [103703] = {-1830, -2182, -313.492},
    [103704] = {-1200, -2050, -313.492},
    [103705] = {-1849, -1869, -313.492},
    [103706] = {-1200, -1735, -313.492},
    [103707] = {-1849, -1429, -313.492},
    [103708] = {-1200, -1415, -313.492},
    [103709] = {-175, -2025, -313.492},
    [103711] = {24.9999, -1350, -313.492},
    [103714] = {-175, -1675, -313.492},
    [103715] = {35, -1733, -314},
    [103716] = {-175, -1350, -313.492},
    [103717] = {25, -2050, -313.492}
}

-- Core classes aren't globals yet when this runs, so check core's module list.
local function find_core_element_class()
    local module = rawget(_G, "CoreMissionScriptElement")

    if type(module) ~= "table" then
        local modules = type(core) == "table" and core.__modules

        module = type(modules) == "table" and modules.CoreMissionScriptElement
    end

    return type(module) == "table" and module.MissionScriptElement or nil
end

local MissionScriptElement = find_core_element_class()

if not EH._mission_hook_installed
    and EH:HasMethods(MissionScriptElement, "MissionScriptElement", {"on_executed"}, "engine marker") then
    EH._mission_hook_installed = true

    local function record_correct_engine(element)
        local coordinates = correct_engine_positions[element._id]

        if coordinates and EH:IsCorrectLevel() then
            EH:SetCorrectPosition(Vector3(coordinates[1], coordinates[2], coordinates[3]))
        end
    end

    -- Mission scripts only run on the host (or solo).
    Hooks:PostHook(MissionScriptElement, "on_executed", "EngineHelper_RecordCorrectEngine", function(self)
        EH:Protect("engine marker", record_correct_engine, self)
    end)
end
