EngineHelper = EngineHelper or {}

local EH = EngineHelper
local ids_contour_color = Idstring and Idstring("contour_color")
local ids_contour_opacity = Idstring and Idstring("contour_opacity")

EH.LEVEL_ID = "welcome_to_the_jungle_2"
EH.WAYPOINT_ID = "engine_helper_correct_engine"
EH.PROBE_WAYPOINT_ID = "engine_helper_hud_color_probe"
EH.HUD_PANEL_NAME = "engine_helper_marker_panel"
EH.MARKER_ICON = "wp_vial"
EH.MARKER_ICON_SIZE = 56
EH.SCAN_INTERVAL = 0.05
EH.CARRIED_SCAN_INTERVAL = 0.25
EH.POSITION_TOLERANCE_SQ = 14400
EH.mod_path = EH.mod_path or ModPath
EH.save_path = EH.save_path or (SavePath .. "engine_helper.json")
EH.defaults = EH.defaults or {
    waypoint_color_mode = "hud",
    waypoint_color_red = 0,
    waypoint_color_green = 255,
    waypoint_color_blue = 0
}

dofile(EH.mod_path .. "lua/crash_handler.lua")
ModCrashHandler_v1(EH, {
    name = "Engine Helper",
    loc_prefix = "engine_helper",
    menu_file = "menu/options.json"
})

function EH:LoadSettings()
    local loaded
    local settings_file = io.open(self.save_path, "r")

    if settings_file then
        local contents = settings_file:read("*all")
        settings_file:close()

        local success, decoded = pcall(json.decode, contents)

        if success and type(decoded) == "table" then
            loaded = decoded
        end
    end

    self.settings = self.settings or {}

    for key, default_value in pairs(self.defaults) do
        local loaded_value = loaded and loaded[key]

        if type(loaded_value) == type(default_value) then
            self.settings[key] = loaded_value
        else
            self.settings[key] = default_value
        end
    end

    if self.settings.waypoint_color_mode ~= "hud" and self.settings.waypoint_color_mode ~= "custom" then
        self.settings.waypoint_color_mode = self.defaults.waypoint_color_mode
    end

    for _, key in ipairs({
        "waypoint_color_red",
        "waypoint_color_green",
        "waypoint_color_blue"
    }) do
        self.settings[key] = math.clamp(math.floor(self.settings[key] + 0.5), 0, 255)
    end
end

function EH:SaveSettings()
    io.save_as_json(self.settings, self.save_path)
end

if not EH.settings then
    EH:LoadSettings()
end

local function is_alive(unit)
    return unit and alive(unit)
end

local function copy_unit_position(unit)
    local position = Vector3()

    mvector3.set(position, unit:position())

    return position
end

local function copy_color(color)
    if not color then
        return
    end

    return Color(color.a, color.r, color.g, color.b)
end

local function color_object_preserving_alpha(object, color)
    if not object or not color then
        return
    end

    local current = object:color()
    local alpha = current and current.a or 1

    object:set_color(color:with_alpha(alpha))
end

function EH:CustomWaypointColor()
    return Color(
        1,
        self.settings.waypoint_color_red / 255,
        self.settings.waypoint_color_green / 255,
        self.settings.waypoint_color_blue / 255
    )
end

function EH:CaptureHUDWaypointColors()
    local hud = managers and managers.hud

    if not hud or not hud.add_waypoint or not hud.remove_waypoint then
        return
    end

    hud:add_waypoint(self.PROBE_WAYPOINT_ID, {
        icon = self.MARKER_ICON,
        position = Vector3(),
        distance = true,
        no_sync = true,
        present_timer = 0
    })

    local data = hud.get_waypoint_data and hud:get_waypoint_data(self.PROBE_WAYPOINT_ID)
        or hud._hud and hud._hud.waypoints and hud._hud.waypoints[self.PROBE_WAYPOINT_ID]

    if data then
        self._hud_theme_colors = {
            icon = data.bitmap and copy_color(data.bitmap:color()),
            arrow = data.arrow and copy_color(data.arrow:color()),
            distance = data.distance and copy_color(data.distance:color())
        }
    end

    hud:remove_waypoint(self.PROBE_WAYPOINT_ID)
end

function EH:GetWaypointColors(refresh_hud)
    if self.settings.waypoint_color_mode == "custom" then
        local color = self:CustomWaypointColor()

        return {
            icon = color,
            arrow = color,
            distance = color
        }
    end

    if refresh_hud or not self._hud_theme_colors then
        self:CaptureHUDWaypointColors()
    end

    if self._hud_theme_colors then
        return self._hud_theme_colors
    end

    local screen_colors = tweak_data and tweak_data.screen_colors
    local fallback = screen_colors and screen_colors.text or Color.white

    return {
        icon = fallback,
        arrow = fallback,
        distance = fallback
    }
end

function EH:ApplyHUDMarkerColors(refresh_hud)
    local panel = self._hud_marker_panel

    if not panel or not alive(panel) then
        return
    end

    local colors = self:GetWaypointColors(refresh_hud)

    color_object_preserving_alpha(panel:child("icon"), colors.icon)
    color_object_preserving_alpha(panel:child("arrow"), colors.arrow)
    color_object_preserving_alpha(panel:child("distance"), colors.distance)
end

function EH:IsCorrectLevel()
    local game_settings = Global and Global.game_settings
    local level_data = Global and Global.level_data
    local level_id = game_settings and game_settings.level_id
        or level_data and level_data.level_id

    return level_id == self.LEVEL_ID
end

function EH:IsEngineCarry(carry_id)
    return type(carry_id) == "string" and carry_id:match("^engine_%d%d$") ~= nil
end

function EH:GetCarryId(unit)
    if not is_alive(unit) or not unit.carry_data then
        return nil
    end

    local carry_data = unit:carry_data()

    return carry_data and carry_data:carry_id()
end

function EH:HasContour(unit)
    if not is_alive(unit) then
        return false
    end

    local contour = unit.contour and unit:contour()

    if contour and contour.contour_list then
        for _, setup in ipairs(contour:contour_list() or {}) do
            if setup.type == "highlight" then
                return true
            end
        end

        return false
    end

    local interaction = unit.interaction and unit:interaction()

    return interaction and interaction._engine_helper_contour == true
end

function EH:AddContour(unit)
    if not is_alive(unit) then
        return
    end

    local contour = unit.contour and unit:contour()

    if contour then
        if not self:HasContour(unit) then
            contour:add("highlight", false, nil, Color.green)
            self._contour_added_by_helper = true
        elseif self._contour_unit ~= unit then
            self._contour_added_by_helper = false
        end

        self._contour_mode = "extension"
    else
        local interaction = unit.interaction and unit:interaction()

        if interaction and interaction.set_contour_override and ids_contour_color and ids_contour_opacity then
            interaction:set_contour_override(true)

            for _, material in ipairs(interaction._materials or {}) do
                material:set_variable(ids_contour_color, Color.green)
                material:set_variable(ids_contour_opacity, 1)
            end

            interaction._engine_helper_contour = true
            self._contour_mode = "interaction"
        end
    end

    self._contour_unit = unit
end

function EH:RemoveContour()
    local unit = self._contour_unit

    if is_alive(unit) and self._contour_mode == "extension" and self._contour_added_by_helper
        and unit.contour then
        local contour = unit:contour()

        if contour then
            contour:remove("highlight", false)
        end
    elseif is_alive(unit) and self._contour_mode == "interaction" and unit.interaction then
        local interaction = unit:interaction()

        if interaction then
            interaction._engine_helper_contour = nil
            interaction:set_contour_override(false)
            interaction:set_contour("standard_color")
        end
    end

    self._contour_unit = nil
    self._contour_added_by_helper = false
    self._contour_mode = nil
end

function EH:CreateHUDMarker()
    if not managers or not managers.hud or not PlayerBase
        or not PlayerBase.PLAYER_INFO_HUD_PD2 then
        return
    end

    local hud_script = managers.hud:script(PlayerBase.PLAYER_INFO_HUD_PD2)
    local root_panel = hud_script and hud_script.panel

    if not root_panel then
        return
    end

    local old_panel = root_panel:child(self.HUD_PANEL_NAME)

    if old_panel then
        root_panel:remove(old_panel)
    end

    local panel = root_panel:panel({
        name = self.HUD_PANEL_NAME,
        x = 0,
        y = 0,
        w = root_panel:w(),
        h = root_panel:h(),
        layer = 1000,
        visible = false
    })
    local icon_texture, icon_rect = tweak_data.hud_icons:get_icon_data(self.MARKER_ICON, {0, 0, 32, 32})
    local arrow_texture, arrow_rect = tweak_data.hud_icons:get_icon_data("wp_arrow", {0, 0, 32, 32})

    panel:bitmap({
        name = "icon",
        texture = icon_texture,
        texture_rect = icon_rect,
        w = self.MARKER_ICON_SIZE,
        h = self.MARKER_ICON_SIZE,
        color = Color.white,
        blend_mode = "add",
        layer = 2
    })
    panel:bitmap({
        name = "arrow",
        texture = arrow_texture,
        texture_rect = arrow_rect,
        w = arrow_rect[3],
        h = arrow_rect[4],
        color = Color.white:with_alpha(0.85),
        blend_mode = "add",
        layer = 2,
        visible = false
    })
    panel:text({
        name = "distance",
        text = "",
        w = 96,
        h = 24,
        font = tweak_data.hud.medium_font_noshadow,
        font_size = tweak_data.hud.default_font_size,
        color = Color.white,
        align = "center",
        vertical = "center",
        blend_mode = "add",
        layer = 2
    })

    self._hud_marker_panel = panel
    self:ApplyHUDMarkerColors(true)
end

function EH:HideHUDMarker()
    local panel = self._hud_marker_panel

    if panel and alive(panel) then
        panel:set_visible(false)
    end
end

function EH:UpdateHUDMarker(unit)
    if not is_alive(unit) then
        self:HideHUDMarker()

        return
    end

    local panel = self._hud_marker_panel

    if not panel or not alive(panel) then
        self:CreateHUDMarker()
        panel = self._hud_marker_panel
    end

    local viewport = managers and managers.viewport
    local workspace = managers and managers.hud and managers.hud._saferect
    local camera = viewport and viewport:get_current_camera()

    if not panel or not alive(panel) or not workspace or not camera then
        return
    end

    local target_position = copy_unit_position(unit)
    local camera_position = viewport:get_current_camera_position()
    local camera_rotation = viewport:get_current_camera_rotation()
    local screen_position = workspace:world_to_screen(camera, target_position)
    local camera_forward = Vector3()
    local target_direction = Vector3()

    mrotation.y(camera_rotation, camera_forward)
    mvector3.set(target_direction, target_position)
    mvector3.subtract(target_direction, camera_position)

    local distance = mvector3.length(target_direction)

    mvector3.normalize(target_direction)

    local facing_dot = mvector3.dot(camera_forward, target_direction)
    local center_x = panel:w() / 2
    local center_y = panel:h() / 2
    local x = screen_position.x
    local y = screen_position.y
    local offscreen = facing_dot < 0 or panel:outside(x, y)
    local direction = Vector3(x - center_x, y - center_y, 0)

    if facing_dot < 0 then
        mvector3.multiply(direction, -1)
    end

    if mvector3.length_sq(direction) < 0.001 then
        mvector3.set_static(direction, 0, -1, 0)
    else
        mvector3.normalize(direction)
    end

    if offscreen then
        local margin = 64
        local horizontal_scale = (center_x - margin) / math.max(math.abs(direction.x), 0.001)
        local vertical_scale = (center_y - margin) / math.max(math.abs(direction.y), 0.001)
        local edge_scale = math.min(horizontal_scale, vertical_scale)

        x = center_x + direction.x * edge_scale
        y = center_y + direction.y * edge_scale
    end

    local icon = panel:child("icon")
    local arrow = panel:child("arrow")
    local distance_text = panel:child("distance")

    if icon then
        icon:set_center(x, y)
    end

    if arrow then
        arrow:set_visible(offscreen)

        if offscreen then
            arrow:set_center(x + direction.x * 42, y + direction.y * 42)
            arrow:set_rotation(math.X:angle(direction) * math.sign(direction.y))
        end
    end

    if distance_text then
        distance_text:set_text(string.format("%.0fm", distance / 100))
        distance_text:set_center_x(x)
        distance_text:set_top(y + self.MARKER_ICON_SIZE / 2 + 3)
    end

    panel:set_visible(true)
end

function EH:RemoveMarker()
    if managers and managers.hud then
        managers.hud:remove_waypoint(self.WAYPOINT_ID)
        managers.hud:remove_waypoint(self.PROBE_WAYPOINT_ID)
    end

    self:HideHUDMarker()
    self:RemoveContour()
    self._target_unit = nil
end

function EH:AttachMarker(unit)
    if not self._objective_active or not is_alive(unit) then
        return
    end

    if self._target_unit ~= unit then
        self:RemoveMarker()
        self._target_unit = unit
    end

    self:AddContour(unit)
    self:UpdateHUDMarker(unit)
end

function EH:IsAtCorrectPosition(unit)
    if not self._correct_position or not is_alive(unit) or not mvector3 then
        return false
    end

    return mvector3.distance_sq(unit:position(), self._correct_position) <= self.POSITION_TOLERANCE_SQ
end

function EH:IsCorrectUnit(unit, carry_id)
    carry_id = carry_id or self:GetCarryId(unit)

    if not self:IsEngineCarry(carry_id) then
        return false
    end

    if self._correct_carry_id then
        return carry_id == self._correct_carry_id
    end

    return self:IsAtCorrectPosition(unit)
end

function EH:FindWorldTarget()
    if not self:IsCorrectLevel() or not World or not World.find_units_quick then
        return nil
    end

    local nearest_unit
    local nearest_distance_sq

    for _, unit in ipairs(World:find_units_quick("all", 1, 14) or {}) do
        local carry_id = self:GetCarryId(unit)

        if self:IsEngineCarry(carry_id) then
            if self._correct_carry_id and carry_id == self._correct_carry_id then
                return unit
            elseif not self._correct_carry_id and self._correct_position then
                local distance_sq = mvector3.distance_sq(unit:position(), self._correct_position)

                if distance_sq <= self.POSITION_TOLERANCE_SQ
                    and (not nearest_distance_sq or distance_sq < nearest_distance_sq) then
                    nearest_unit = unit
                    nearest_distance_sq = distance_sq
                end
            end
        end
    end

    if nearest_unit then
        self._correct_carry_id = self:GetCarryId(nearest_unit)
    end

    return nearest_unit
end

function EH:RefreshTarget()
    if not self._objective_active or not self._correct_position then
        return
    end

    if is_alive(self._target_unit) and self:IsCorrectUnit(self._target_unit) then
        self:AttachMarker(self._target_unit)

        return
    end

    self:RemoveMarker()

    local unit = self:FindWorldTarget()

    if unit then
        self:AttachMarker(unit)
    end
end

function EH:SetCorrectPosition(position)
    if not self:IsCorrectLevel() then
        return
    end

    self._correct_position = position
    self._correct_carry_id = nil
    self:RefreshTarget()
end

function EH:ActivateObjective()
    if not self:IsCorrectLevel() then
        return
    end

    self._objective_active = true
    self:RefreshTarget()
end

function EH:ObjectiveOpensLaboratory(id, objective)
    if not self:IsCorrectLevel() or type(id) ~= "string" then
        return false
    end

    local fields = {
        objective and objective.text,
        objective and objective.title_message,
        objective and objective.description
    }

    for _, text_id in ipairs(fields) do
        if text_id and managers and managers.localization then
            local text = managers.localization:text(text_id):lower()

            if text:find("laboratory", 1, true) or text:find("basement", 1, true) then
                return true
            end
        end
    end

    return false
end

function EH:OnPickup(unit)
    local carry_id = self:GetCarryId(unit)

    if not self._objective_active or not self:IsCorrectUnit(unit, carry_id) then
        return
    end

    self._correct_carry_id = carry_id
    self._correct_is_carried = true
    self:RemoveMarker()
end

function EH:OnCarrySpawned(unit, carry_id)
    if not self._objective_active or not self._correct_carry_id
        or carry_id ~= self._correct_carry_id then
        return
    end

    self._correct_is_carried = false
    self:AttachMarker(unit)
end

function EH:Update(t)
    if not self:IsCorrectLevel() then
        return
    end

    if not self._objective_active or not self._correct_position then
        return
    end

    if is_alive(self._target_unit) then
        self:UpdateHUDMarker(self._target_unit)
    end

    if self._next_scan_t and t < self._next_scan_t then
        return
    end

    self._next_scan_t = t + (self._correct_is_carried and self.CARRIED_SCAN_INTERVAL or self.SCAN_INTERVAL)
    self:RefreshTarget()
end

function EH:Reset()
    self:RemoveMarker()
    self._correct_position = nil
    self._correct_carry_id = nil
    self._correct_is_carried = false
    self._objective_active = false
    self._next_scan_t = nil
end
