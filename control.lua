-- Runtime control script for Planet Lumos

local micro = require("runtime.micro")
micro.register_commands()

local SHADOW_GEN_NAMES = {
  "shadow-generator",
  "shadow-generator-mini1",
  "shadow-generator-mini2",
}
local SHADOW_GEN_SET = {}
for _, n in ipairs(SHADOW_GEN_NAMES) do SHADOW_GEN_SET[n] = true end

-- Shadow dwellers: buildings with reverse light behavior — they run only in darkness and
-- are disabled (and marked) inside lamp light. Shadow generators plus these. All are kept
-- in storage.shadow_generators (key name kept for save compatibility).
local SHADOW_ONLY_NAMES = {"miniaturization-research-facility"}
local SHADOW_DWELLER_SET = {}
for _, n in ipairs(SHADOW_GEN_NAMES)  do SHADOW_DWELLER_SET[n] = true end
for _, n in ipairs(SHADOW_ONLY_NAMES) do SHADOW_DWELLER_SET[n] = true end

-- Base power in watts per variant; quality multiplier applied at runtime.
local SHADOW_GEN_BASE_POWER = {
  ["shadow-generator"]       = 160000,
  ["shadow-generator-mini1"] = 150000,
  ["shadow-generator-mini2"] = 140000,
}
local QUALITY_POWER_MULT = {
  normal    = 1.0,
  uncommon  = 1.3,
  rare      = 1.6,
  epic      = 1.9,
  legendary = 2.5,
}
local LAMP_NAMES      = {"big-lamp", "big-lamp-mini1", "big-lamp-mini2"}
local WELL_LIT_RADIUS = 10  -- normal quality baseline

-- Entity types that operate in darkness: never disabled or marked. Mostly entities that
-- need no electricity, plus some powered ones allowed by design (inserters, mining
-- drills — which includes pumpjacks). Fewer tracked buildings also means a cheaper scan.
local DARKNESS_EXEMPT_TYPES = {
  ["inserter"]           = true,
  ["mining-drill"]       = true,  -- includes pumpjacks
  ["transport-belt"]     = true,
  ["splitter"]           = true,
  ["underground-belt"]   = true,
  ["pipe"]               = true,
  ["pipe-to-ground"]     = true,
  ["straight-rail"]      = true,
  ["curved-rail"]        = true,
  ["half-diagonal-rail"] = true,
  ["rail-ramp"]          = true,
  ["rail-support"]       = true,
  ["wall"]               = true,
  ["gate"]               = true,
  ["electric-pole"]      = true,
  ["container"]          = true,
  ["logistic-container"] = true,
  ["accumulator"]        = true,
  ["solar-panel"]        = true,
  ["heat-pipe"]          = true,
  ["offshore-pump"]      = true,
  ["linked-container"]   = true,  -- the crack
}

-- Quality → well-lit scan radius (tiles). Must match companion lamp light sizes.
local LAMP_WELL_LIT_RADIUS = {
  normal    = 10,
  uncommon  = 12,
  rare      = 14,
  epic      = 16,
  legendary = 20,
}

-- Quality → invisible companion lamp entity spawned at the same position.
-- The companion's prototype light.size extends the visual radius beyond the base lamp.
local QUALITY_COMPANION = {
  uncommon  = "lumos-light-uncommon",
  rare      = "lumos-light-rare",
  epic      = "lumos-light-epic",
  legendary = "lumos-light-legendary",
}

-- ── Permadark helpers ─────────────────────────────────────────────────────────

-- Ambient light floor on Lumos. With brightness_visual_weights = 1, the screen's color
-- LUT is multiplied by this value, so 0 renders everything outside lamp light pure black
-- (including the landing sequence). Raise for a brighter ambient; vanilla default is 0.15.
-- It also affects game mechanics (solar, biter spawns), but Lumos has neither.
local LUMOS_MIN_BRIGHTNESS = 0.1

local function lock_lumos_midnight(surface)
  surface.freeze_daytime = false
  surface.daytime = 0.5
  surface.freeze_daytime = true
  surface.show_clouds = false
  surface.brightness_visual_weights = {r = 1, g = 1, b = 1}
  surface.min_brightness = LUMOS_MIN_BRIGHTNESS
end

-- ── Shadow-generator quality scaling ─────────────────────────────────────────

local function shadow_gen_production(entity)
  local base = SHADOW_GEN_BASE_POWER[entity.name]
  if not base then return 0 end
  local quality = entity.quality and entity.quality.name or "normal"
  return base * (QUALITY_POWER_MULT[quality] or 1.0)
end

local function apply_shadow_gen_quality(entity)
  -- LuaEntity::power_production is in joules per tick; base values are in watts.
  entity.power_production = shadow_gen_production(entity) / 60
end

-- ── Quality companion helpers ─────────────────────────────────────────────────

local function spawn_quality_companion(entity)
  local quality = entity.quality and entity.quality.name or "normal"
  local companion_name = QUALITY_COMPANION[quality]
  if not companion_name then return end
  local companion = entity.surface.create_entity({
    name     = companion_name,
    position = entity.position,
    force    = "neutral",
  })
  if companion then
    storage.quality_companions[entity.unit_number] = companion
  end
end

local function remove_quality_companion(unit_number)
  local companion = storage.quality_companions[unit_number]
  if companion and companion.valid then companion.destroy() end
  storage.quality_companions[unit_number] = nil
end

-- ── Building well-lit tracking ────────────────────────────────────────────────
-- UPS strategy: lamp-centric scan, not building-centric.
-- Each tick-60 pass: for every registered lamp, find_entities_filtered within
-- WELL_LIT_RADIUS and mark those buildings "lit". Then sweep all buildings:
-- lit → hide marker, unlit → show marker. Scales with lamp count, not building count.

local function is_building_exempt(entity)
  -- Shadow dwellers: tracked separately with reverse light/marker behavior.
  if SHADOW_DWELLER_SET[entity.name] then return true end
  -- Big lamps: never disabled or marked.
  for _, n in ipairs(LAMP_NAMES) do
    if n == entity.name then return true end
  end
  -- Types that operate in darkness.
  if DARKNESS_EXEMPT_TYPES[entity.type] then return true end
  -- Option A (future): supplement the type list with a prototype energy check so that any
  -- entity without an electric energy source is automatically exempt. This would catch
  -- infinity-container, burner entities, and other non-electric buildings without naming
  -- them. Keep DARKNESS_EXEMPT_TYPES for powered types allowed in darkness by design.
  -- if entity.prototype.electric_energy_source_prototype == nil then return true end
  return false
end

local function show_unlit_marker(entity)
  local un = entity.unit_number
  if storage.building_markers[un] then return end
  storage.building_markers[un] = rendering.draw_sprite{
    sprite  = "item/small-lamp",
    tint    = {r = 1, g = 0.55, b = 0, a = 1},
    surface = entity.surface,
    target  = entity,
    x_scale = 0.6,
    y_scale = 0.6,
  }
end

local function hide_unlit_marker(unit_number)
  local obj = storage.building_markers[unit_number]
  if obj and obj.valid then obj.destroy() end
  storage.building_markers[unit_number] = nil
end

-- ── Shadow-generator registry ─────────────────────────────────────────────────

local function register_gen(entity)
  storage.shadow_generators[entity.unit_number] = entity
end

local function unregister_gen(entity)
  hide_unlit_marker(entity.unit_number)
  storage.shadow_generators[entity.unit_number] = nil
end

local function register_lumos_lamp(entity)
  storage.lumos_lamps[entity.unit_number] = entity
end

local function unregister_lumos_lamp(unit_number)
  storage.lumos_lamps[unit_number] = nil
end

local function register_building(entity)
  if entity.surface.name ~= "lumos" then return end
  if is_building_exempt(entity) then return end
  storage.lumos_buildings[entity.unit_number] = entity
end

local function unregister_building(unit_number)
  hide_unlit_marker(unit_number)
  storage.lumos_buildings[unit_number] = nil
end

local function is_big_lamp(name)
  for _, n in ipairs(LAMP_NAMES) do
    if n == name then return true end
  end
  return false
end

-- ── Night vision suppression ──────────────────────────────────────────────────
-- While a player's character is on Lumos, every night-vision equipment in their worn
-- armor is swapped for its inert copy "lumos-inert-<name>" (created in data-final-fixes),
-- at the same grid position with the same quality and stored energy. Off Lumos, inert
-- copies are swapped back. Name-based mapping means a modded Mk2 always returns as a Mk2.
-- Event-driven only (surface change, landing, armor change, equipment placed, respawn):
-- no per-tick cost.

local NV_INERT_PREFIX = "lumos-inert-"

local function nv_swap(grid, eq, new_name)
  local position, quality, energy, old_name = eq.position, eq.quality, eq.energy, eq.name
  grid.take({equipment = eq})
  local placed = grid.put({name = new_name, position = position, quality = quality})
  if not placed then
    -- Same shape, so this shouldn't happen; put the original back so nothing is lost.
    placed = grid.put({name = old_name, position = position, quality = quality})
  end
  if placed then placed.energy = math.min(energy, placed.max_energy) end
end

-- suppress = true: real → inert. suppress = false: inert → real.
local function nv_set_grid(grid, suppress)
  for _, eq in pairs(grid.equipment) do
    if eq.type == "night-vision-equipment" then
      local is_inert = eq.name:sub(1, #NV_INERT_PREFIX) == NV_INERT_PREFIX
      if suppress and not is_inert then
        local target = NV_INERT_PREFIX .. eq.name
        if prototypes.equipment[target] then nv_swap(grid, eq, target) end
      elseif not suppress and is_inert then
        local target = eq.name:sub(#NV_INERT_PREFIX + 1)
        if prototypes.equipment[target] then nv_swap(grid, eq, target) end
      end
    end
  end
end

local function nv_sync_inventory(inv, suppress)
  if not inv then return end
  for i = 1, #inv do
    local stack = inv[i]
    if stack.valid_for_read and stack.grid then nv_set_grid(stack.grid, suppress) end
  end
end

local function nv_sync_player(player)
  local character = player.character
  if not (character and character.valid) then return end
  local on_lumos = character.surface.name == "lumos"
  nv_sync_inventory(player.get_inventory(defines.inventory.character_armor), on_lumos)
  -- Armor taken off while on Lumos still holds inert copies: restore any in the main
  -- inventory. (Armor stored in a chest restores as soon as it is worn off Lumos.)
  nv_sync_inventory(player.get_inventory(defines.inventory.character_main), false)
end

-- ── Init / config-changed ─────────────────────────────────────────────────────

script.on_init(function()
  storage.shadow_generators  = {}
  storage.quality_companions = {}
  storage.lumos_lamps        = {}
  storage.lumos_buildings    = {}
  storage.building_markers   = {}
  storage.lumos_gifts_spawned = false
end)

script.on_configuration_changed(function()
  storage.shadow_generators = storage.shadow_generators or {}

  -- Clean up old rendering.draw_light approach if migrating from an earlier version.
  if storage.lamp_quality_lights then
    for _, obj in pairs(storage.lamp_quality_lights) do
      if obj and obj.valid then obj.destroy() end
    end
    storage.lamp_quality_lights = nil
  end

  -- Flush and rebuild companion/lamp/building/marker state cleanly.
  if storage.quality_companions then
    for _, companion in pairs(storage.quality_companions) do
      if companion and companion.valid then companion.destroy() end
    end
  end
  storage.quality_companions = {}

  if storage.building_markers then
    for _, obj in pairs(storage.building_markers) do
      if obj and obj.valid then obj.destroy() end
    end
  end
  -- Re-enable everything tracked before the rebuild: a type that became darkness-exempt
  -- (e.g. mining drills) would otherwise stay disabled forever. The next scan (within a
  -- second) re-disables whatever is still tracked and in the wrong light.
  for _, tracked in ipairs({storage.lumos_buildings or {}, storage.shadow_generators}) do
    for _, entity in pairs(tracked) do
      if entity.valid then entity.disabled_by_script = false end
    end
  end
  storage.shadow_generators = {}
  storage.lumos_lamps      = {}
  storage.lumos_buildings  = {}
  storage.building_markers = {}

  -- If factorissimo integration tech was already researched (e.g. mod updated mid-save),
  -- ensure the surface property is in the correct state.
  -- Preserve gifts flag across config changes; default true if Lumos already exists
  -- (so updates on existing saves don't re-spawn gifts).
  if storage.lumos_gifts_spawned == nil then
    storage.lumos_gifts_spawned = (game.surfaces["lumos"] ~= nil)
  end

  if script.active_mods["factorissimo-2-notnotmelon"] then
    for _, force in pairs(game.forces) do
      local tech = force.technologies["factorissimo-lumos-integration"]
      if tech and tech.researched then
        for _, surface in pairs(game.surfaces) do
          if surface.name == "lumos" then
            surface.set_property("lumos-factory-allowed", 1)
          end
        end
        break
      end
    end
  end

  for _, surface in pairs(game.surfaces) do
    if surface.name == "lumos" then
      lock_lumos_midnight(surface)
    end

    for _, gen in ipairs(surface.find_entities_filtered({name = SHADOW_GEN_NAMES})) do
      storage.shadow_generators[gen.unit_number] = gen
      apply_shadow_gen_quality(gen)
    end

    if surface.name == "lumos" then
      for _, e in ipairs(surface.find_entities_filtered({name = SHADOW_ONLY_NAMES})) do
        storage.shadow_generators[e.unit_number] = e
      end
    end

    for _, lamp in ipairs(surface.find_entities_filtered({name = LAMP_NAMES})) do
      spawn_quality_companion(lamp)
      if surface.name == "lumos" then
        register_lumos_lamp(lamp)
      end
    end

    if surface.name == "lumos" then
      for _, entity in ipairs(surface.find_entities_filtered({force = "player"})) do
        if entity.unit_number
           and entity.type ~= "character"
           and not is_building_exempt(entity)
        then
          storage.lumos_buildings[entity.unit_number] = entity
        end
      end
    end
  end

  for _, player in pairs(game.players) do
    nv_sync_player(player)
  end

  if game.surfaces["lumos"] then micro.ensure_crack(game.surfaces["lumos"]) end
end)

-- ── Build / remove events ─────────────────────────────────────────────────────

local function on_built(event)
  local entity = event.entity
  if not (entity and entity.valid) then return end
  if SHADOW_GEN_SET[entity.name] then
    register_gen(entity)
    apply_shadow_gen_quality(entity)
  elseif SHADOW_DWELLER_SET[entity.name] and entity.surface.name == "lumos" then
    -- Shadow-only buildings follow the darkness rule on Lumos only.
    register_gen(entity)
  end
  if is_big_lamp(entity.name) then
    spawn_quality_companion(entity)
    register_lumos_lamp(entity)
  end
  register_building(entity)
end

local function on_removed(event)
  local entity = event.entity
  if not (entity and entity.valid) then return end
  if not entity.unit_number then return end
  if SHADOW_DWELLER_SET[entity.name] then
    unregister_gen(entity)
  end
  if is_big_lamp(entity.name) then
    remove_quality_companion(entity.unit_number)
    unregister_lumos_lamp(entity.unit_number)
  end
  unregister_building(entity.unit_number)
end

script.on_event(defines.events.on_built_entity,          on_built)
script.on_event(defines.events.on_robot_built_entity,    on_built)
script.on_event(defines.events.script_raised_built,      on_built)

script.on_event(defines.events.on_entity_died,           on_removed)
script.on_event(defines.events.on_pre_player_mined_item, on_removed)
script.on_event(defines.events.on_robot_pre_mined,       on_removed)
script.on_event(defines.events.script_raised_destroy,    on_removed)

-- ── Periodic: well-lit scan (60 ticks = 1 second) ────────────────────────────
-- Building-centric: for each building, check its corners and center against the lamps.
-- A building is "fully lit" when each of those points is inside some lamp radius.
-- Uses squared distances to avoid sqrt; up to O(buildings × lamps × 5) per second.

script.on_nth_tick(60, function()
  -- Snapshot lamp positions and squared radii for this tick.
  local lamp_list = {}
  for unit_number, lamp in pairs(storage.lumos_lamps or {}) do
    if not lamp.valid then
      storage.lumos_lamps[unit_number] = nil
    elseif lamp.status == defines.entity_status.working then
      local quality = lamp.quality and lamp.quality.name or "normal"
      local r = LAMP_WELL_LIT_RADIUS[quality] or WELL_LIT_RADIUS
      lamp_list[#lamp_list + 1] = {pos = lamp.position, r2 = r * r}
    end
  end

  local function point_lit(x, y)
    for _, lamp in ipairs(lamp_list) do
      local dx = x - lamp.pos.x
      local dy = y - lamp.pos.y
      if dx * dx + dy * dy <= lamp.r2 then return true end
    end
    return false
  end

  -- True if the entity's four collision-box corners and its center are each inside
  -- some lamp's circle. Different lamps may cover different points, so a building
  -- too large for any single lamp (e.g. the 12×12 testing facility) can be lit by
  -- several lamps around it. Unlit buildings exit at the first uncovered point.
  local function is_fully_lit(entity)
    local pos = entity.position
    local cb  = entity.prototype.collision_box
    local hw  = math.max(math.abs(cb.left_top.x),  math.abs(cb.right_bottom.x))
    local hh  = math.max(math.abs(cb.left_top.y),  math.abs(cb.right_bottom.y))
    return point_lit(pos.x, pos.y)
       and point_lit(pos.x - hw, pos.y - hh)
       and point_lit(pos.x + hw, pos.y - hh)
       and point_lit(pos.x - hw, pos.y + hh)
       and point_lit(pos.x + hw, pos.y + hh)
  end

  for unit_number, entity in pairs(storage.lumos_buildings or {}) do
    if not entity.valid then
      unregister_building(unit_number)
    elseif is_fully_lit(entity) then
      hide_unlit_marker(unit_number)
      entity.disabled_by_script = false
    else
      show_unlit_marker(entity)
      entity.disabled_by_script = true
    end
  end

  for unit_number, entity in pairs(storage.shadow_generators or {}) do
    if not entity.valid then
      hide_unlit_marker(unit_number)
      storage.shadow_generators[unit_number] = nil
    else
      local lit = is_fully_lit(entity)
      entity.disabled_by_script = lit
      -- Shadow dwellers are harmed by light: disabled and marked when inside a lamp radius.
      if lit then
        show_unlit_marker(entity)
      else
        hide_unlit_marker(unit_number)
      end
    end
  end
end)

-- ── Factorissimo integration ──────────────────────────────────────────────────

if script.active_mods["factorissimo-2-notnotmelon"] then
  local function unlock_factories_on_lumos()
    for _, surface in pairs(game.surfaces) do
      if surface.name == "lumos" then
        surface.set_property("lumos-factory-allowed", 1)
      end
    end
  end

  script.on_event(defines.events.on_research_finished, function(event)
    if event.research.name == "factorissimo-lumos-integration" then
      unlock_factories_on_lumos()
    end
  end)
end

-- ── Starting gifts ───────────────────────────────────────────────────────────
-- Spawned once when the first player arrives on Lumos.
-- Three clusters of 4 shadow generators + 1 medium pole, spaced 120° around
-- spawn at ~18-tile radius. Steel chest near spawn contains 4 big lamps,
-- 2 big electric poles, 1 pumpjack and 1 miniaturization research facility.

local function spawn_starting_gifts(surface)
  if storage.lumos_gifts_spawned then return end
  storage.lumos_gifts_spawned = true

  local spawn = game.forces["player"].get_spawn_position(surface)

  local radius = 18
  local sg_offsets = {{-5, -5}, {5, -5}, {-5, 5}, {5, 5}}

  for i = 0, 2 do
    local angle = i * (2 * math.pi / 3)
    local cx = spawn.x + radius * math.cos(angle)
    local cy = spawn.y + radius * math.sin(angle)

    for _, off in ipairs(sg_offsets) do
      local pos = surface.find_non_colliding_position(
        "shadow-generator", {cx + off[1], cy + off[2]}, 12, 1)
      if pos then
        local sg = surface.create_entity({
          name = "shadow-generator", position = pos, force = "player",
        })
        if sg then
          register_gen(sg)
          -- apply_shadow_gen_quality is skipped here: these are always normal
          -- quality and the prototype already has the correct wattage.
        end
      end
    end

    local pole_pos = surface.find_non_colliding_position(
      "medium-electric-pole", {cx, cy}, 12, 1)
    if pole_pos then
      surface.create_entity({
        name = "medium-electric-pole", position = pole_pos,
        force = "player", raise_built = true,
      })
    end
  end

  local chest_pos = surface.find_non_colliding_position(
    "steel-chest", {spawn.x, spawn.y + 3}, 8, 1)
  if chest_pos then
    local chest = surface.create_entity({
      name = "steel-chest", position = chest_pos,
      force = "player", raise_built = true,
    })
    if chest then
      chest.insert({name = "big-lamp",           count = 4})
      chest.insert({name = "big-electric-pole",  count = 2})
      chest.insert({name = "pumpjack",           count = 1})
      chest.insert({name = "miniaturization-research-facility", count = 1})
    end
  end
end

script.on_event(defines.events.on_player_changed_surface, function(event)
  local player = game.players[event.player_index]
  nv_sync_player(player)
  local surface = player.surface
  if not (surface and surface.name == "lumos") then return end
  spawn_starting_gifts(surface)
  micro.ensure_crack(surface)
end)

-- "Smaller Hands" prototype (runtime/micro.lua)
script.on_event(defines.events.on_gui_opened,  micro.on_gui_opened)
script.on_event(defines.events.on_gui_closed,  micro.on_gui_closed)
script.on_event(defines.events.on_gui_click,   micro.on_gui_click)
script.on_event(defines.events.on_player_died, micro.on_player_died)

-- Night vision re-sync triggers. Surface change alone can miss a cargo-pod landing if
-- the character is still inside the pod at that moment.
local function nv_sync_event(event)
  if not event.player_index then return end
  local player = game.get_player(event.player_index)
  if player then nv_sync_player(player) end
end

script.on_event(defines.events.on_cargo_pod_finished_descending, nv_sync_event)
script.on_event(defines.events.on_player_armor_inventory_changed, nv_sync_event)
script.on_event(defines.events.on_player_respawned,               nv_sync_event)
script.on_event(defines.events.on_player_placed_equipment, function(event)
  if event.equipment.valid and event.equipment.type == "night-vision-equipment" then
    nv_sync_event(event)
  end
end)

-- ── Lock midnight on initial surface creation ─────────────────────────────────

script.on_event(defines.events.on_surface_created, function(event)
  local surface = game.get_surface(event.surface_index)
  if surface and surface.name == "lumos" then
    lock_lumos_midnight(surface)
  end
end)
