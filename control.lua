-- Runtime control script for Planet Lumos

local micro = require("runtime.micro")
micro.register()
local power = require("runtime.power")
local build = require("runtime.build")
local glow  = require("runtime.glow")
local exit  = require("runtime.exit")

local WELCOME_RADIUS = 14  -- how far from the skylight the ship's fragments are strewn

-- ── Lumos surface setup ──────────────────────────────────────────────────────
-- Lumos is a network of lava tubes: always dark, whatever the time of day.

-- Ambient light floor: dark, but walls, ore and hot ground stay readable.
local LUMOS_MIN_BRIGHTNESS = 0.15

local function setup_lumos(surface)
  surface.freeze_daytime = false
  surface.daytime = 0.5
  surface.freeze_daytime = true
  surface.show_clouds = false
  surface.brightness_visual_weights = {r = 0, g = 0, b = 0}  -- was changed up to 0.0.6
  surface.min_brightness = LUMOS_MIN_BRIGHTNESS
end

-- Runs once per Lumos surface, when the first player arrives: daylight falling through the
-- skylight and the wreck of a Fulgoran ship with usable cargo.
local function setup_landing_site(surface)
  if storage.landing_site_done then return end
  storage.landing_site_done = true

  for _, light in ipairs({{scale = 14, intensity = 0.7}, {scale = 6, intensity = 0.6}}) do
    rendering.draw_light({
      sprite = "utility/light_medium", target = {0, 0}, surface = surface,
      color = {r = 0.8, g = 0.9, b = 1}, scale = light.scale, intensity = light.intensity,
    })
  end

  local rng = game.create_random_generator(surface.map_gen_settings.seed)
  local function place(name, x, y, options)
    local pos = surface.find_non_colliding_position(name, {x, y}, 20, 0.5)
    if not pos then return nil end
    options = options or {}
    options.name, options.position, options.force = name, pos, options.force or "player"
    return surface.create_entity(options)
  end
  place("lumos-ship-wreck", 4, -12, {force = "neutral"})
  for i = 1, 6 do  -- one of each picture
    local fragment = place("lumos-ship-fragment", 8 + rng(-WELCOME_RADIUS, WELCOME_RADIUS),
      -6 + rng(-WELCOME_RADIUS, WELCOME_RADIUS), {force = "neutral"})
    if fragment then fragment.graphics_variation = i end
  end

  local chest = place("steel-chest", 5, -5, {raise_built = true})
  if chest then
    chest.insert({name = "thermoelectric-generator", count = 4})
    chest.insert({name = "medium-electric-pole",     count = 20})
    chest.insert({name = "big-electric-pole",        count = 6})
    chest.insert({name = "electric-engine-unit",     count = 4})
    chest.insert({name = "pumpjack",                 count = 1})
    chest.insert({name = "small-lamp",               count = 20})
  end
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

local function unlock_factories_on_lumos()
  local surface = game.surfaces["lumos"]
  if surface then surface.set_property("lumos-factory-allowed", 1) end
end

-- Up to 0.0.6 buildings were switched off by script outside lamp light. Switch them back on
-- and drop everything that system stored.
local function remove_light_system()
  for _, tracked in ipairs({storage.lumos_buildings or {}, storage.shadow_generators or {}}) do
    for _, entity in pairs(tracked) do
      if entity.valid then entity.disabled_by_script = false end
    end
  end
  for _, objects in ipairs({storage.building_markers or {}, storage.lamp_quality_lights or {}}) do
    for _, object in pairs(objects) do
      if object and object.valid then object.destroy() end
    end
  end
  for _, key in ipairs({"shadow_generators", "quality_companions", "lumos_lamps", "lumos_buildings",
                        "building_markers", "lamp_quality_lights", "micro"}) do
    storage[key] = nil
  end
end

script.on_configuration_changed(function()
  -- Saves that already have a Lumos base don't get a second landing site.
  if storage.landing_site_done == nil then
    storage.landing_site_done = storage.lumos_gifts_spawned or game.surfaces["lumos"] ~= nil
  end
  storage.lumos_gifts_spawned = nil
  remove_light_system()

  local lumos = game.surfaces["lumos"]
  if lumos then
    setup_lumos(lumos)
    micro.ensure_crack(lumos)
  end
  micro.on_configuration_changed()
  power.update_all()
  glow.on_configuration_changed()

  if script.active_mods["factorissimo-2-notnotmelon"] then
    for _, force in pairs(game.forces) do
      local tech = force.technologies["factorissimo-lumos-integration"]
      if tech and tech.researched then unlock_factories_on_lumos() end
    end
  end

  for _, player in pairs(game.players) do
    nv_sync_player(player)
  end
end)

-- ── Events ───────────────────────────────────────────────────────────────────

script.on_event(defines.events.on_surface_created, function(event)
  local surface = game.get_surface(event.surface_index)
  if surface and surface.name == "lumos" then setup_lumos(surface) end
end)

script.on_event(defines.events.on_player_changed_surface, function(event)
  local player = game.get_player(event.player_index)
  nv_sync_player(player)
  if player.surface.name == "lumos" then
    micro.ensure_crack(player.surface)
    setup_landing_site(player.surface)
  end
end)

script.on_event(defines.events.on_research_finished, function(event)
  if event.research.name == "factorissimo-lumos-integration" then unlock_factories_on_lumos() end
  micro.on_research_finished(event)
end)

script.on_event(defines.events.on_gui_opened,  micro.on_gui_opened)
script.on_event(defines.events.on_gui_closed,  micro.on_gui_closed)
script.on_event(defines.events.on_gui_click,   micro.on_gui_click)
script.on_event(defines.events.on_player_died, micro.on_player_died)
build.register_events()

-- The only things that run on a timer. All do a small, fixed amount of work, and the last two only
-- until the exit is repaired and the entrance is found.
script.on_nth_tick(glow.INTERVAL, glow.poll)
script.on_nth_tick(exit.INTERVAL, function()
  exit.poll()
  micro.poll_entrance()
end)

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
