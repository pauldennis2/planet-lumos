-- "Smaller Hands" prototype runtime: the crack surface, and switching a player between their
-- own body and a tiny remote one. Entirely event-driven; nothing here runs per tick.

local M = {}

local CRACK      = "lumos-crack"
local BODY       = "lumos-tiny-body"
local SURFACE    = "lumos-crackspace"
local LINK_ID    = 1
local PANEL      = "lumos_crack_panel"
local BTN_ENTER  = "lumos_crack_enter"
local BTN_LEAVE  = "lumos_crack_leave"

-- What fits through the crack: slot filters, in order.
local CRACK_FILTERS = {
  "lumos-micro-drill", "lumos-micro-press", "lumos-micro-thermocouple", "lumos-micro-inserter",
  "lumos-micro-inserter", "lumos-micro-belt", "lumos-micro-belt", "lumos-micro-pole",
  "lumoplate", "lumoplate", "lumoplate", "lumoplate",
  "lumos-stibnite-grain", "lumos-stibnite-grain", "lumos-fine-antimony", "lumos-fine-antimony",
  "lumos-precision-part", "lumos-precision-part", "lumos-precision-part", "lumos-precision-part",
}

local function state()
  storage.micro = storage.micro or {players = {}}
  return storage.micro
end

local function apply_filters(crack)
  local inv = crack.get_inventory(defines.inventory.chest)
  for i, name in ipairs(CRACK_FILTERS) do inv.set_filter(i, name) end
end

local function create_crack(surface, near)
  local pos = surface.find_non_colliding_position(CRACK, near, 40, 1, true)
  if not pos then return nil end
  local crack = surface.create_entity({name = CRACK, position = pos, force = "player"})
  crack.link_id        = LINK_ID
  crack.destructible   = false
  crack.minable_flag   = false
  crack.rotatable      = false
  apply_filters(crack)
  rendering.draw_light({
    sprite = "utility/light_medium", target = crack, surface = surface,
    color = {r = 0.4, g = 0.85, b = 1}, scale = 1.5, intensity = 0.7,
  })
  return crack
end

-- ── Building the inside of the crack ─────────────────────────────────────────

local SCATTER_X, SCATTER_Y = 150, 130
local CLEAR_PATH = 2.5  -- tiles kept free on each side of the passage's centerline

local function scatter_scenery(surface)
  local rng = game.create_random_generator(surface.map_gen_settings.seed)

  local centers = {}
  do
    local positions = {}
    for x = -SCATTER_X - 5, SCATTER_X + 5 do positions[#positions + 1] = {x, 0} end
    local values = surface.calculate_tile_properties({"lumos_crack_center"}, positions).lumos_crack_center
    for i, value in ipairs(values) do centers[i - SCATTER_X - 6] = value end
  end
  -- True if something this size would leave the middle of the passage walkable.
  local function off_path(pos, box)
    local half_h = box.right_bottom.y + CLEAR_PATH
    for x = pos.x - 5, pos.x + 5 do
      if math.abs(pos.y - centers[x]) < half_h then return false end
    end
    return true
  end

  -- Largest first, while there is still room.
  local kinds = {
    {name = "lumos-giant-gear",    count = 4},
    {name = "lumos-giant-cable",   count = 4},
    {name = "lumos-giant-pebble",  count = 40},
    {name = "lumos-giant-crystal", count = 28, light = true},
  }
  for _, kind in ipairs(kinds) do
    local box = prototypes.entity[kind.name].collision_box
    local placed, tries = 0, 0
    while placed < kind.count and tries < kind.count * 150 do
      tries = tries + 1
      local pos = {x = rng(-SCATTER_X, SCATTER_X), y = rng(-SCATTER_Y, SCATTER_Y)}
      -- Keep the entrance clear, and leave the ore reachable.
      if pos.x * pos.x + pos.y * pos.y > 14 * 14
         and off_path(pos, box)
         and surface.can_place_entity({name = kind.name, position = pos})
         and surface.count_entities_filtered({type = "resource", position = pos, radius = 5, limit = 1}) == 0
      then
        local e = surface.create_entity({name = kind.name, position = pos, force = "neutral"})
        e.destructible = false
        placed = placed + 1
        if kind.light then
          rendering.draw_light({
            sprite = "utility/light_medium", target = e, surface = surface,
            color = {r = 0.35, g = 0.55, b = 1}, scale = 2.5, intensity = 0.6,
          })
        end
      end
    end
  end
end

local function ensure_inside()
  local s = state()
  if s.inside and s.inside.valid then return s.inside end

  local autoplace = function(settings) return {treat_missing_as_default = false, settings = settings} end
  local surface = game.create_surface(SURFACE, {
    seed = game.surfaces[1].map_gen_settings.seed,
    width = 384, height = 320,
    autoplace_settings = {
      tile       = autoplace({["lumos-crack-ground"] = {}, ["lumos-crack-wall"] = {}}),
      entity     = autoplace({["lumos-stibnite-grain"] = {}}),
      decorative = autoplace({}),
    },
    cliff_settings = {cliff_elevation_interval = 0},
  })
  surface.localised_name = {"lumos-micro.surface-name"}
  surface.set_property("lumos-micro", 1)
  surface.set_property("solar-power", 0)
  surface.daytime        = 0.5
  surface.freeze_daytime = true
  surface.show_clouds    = false
  surface.min_brightness = 0.15
  -- Bounded surface: generate all of it now (about 120 chunks, once per save).
  surface.request_to_generate_chunks({0, 0}, 6)
  surface.force_generate_chunk_requests()

  s.inside = create_crack(surface, {0, 0})
  scatter_scenery(surface)
  return s.inside
end

-- Puts a crack near the Lumos landing site, once.
function M.ensure_crack(lumos)
  local s = state()
  if s.outside and s.outside.valid then return s.outside end
  local spawn = game.forces["player"].get_spawn_position(lumos)
  s.outside = create_crack(lumos, {spawn.x + 8, spawn.y - 8})
  return s.outside
end

-- ── Switching bodies ─────────────────────────────────────────────────────────

-- The character being left behind stays associated with the player, so in multiplayer it logs
-- off with them. Going through the god controller allows a target on another surface.
local function switch_to(player, target)
  local old = player.character
  player.clear_cursor()
  player.opened = nil
  if old then
    old.walking_state = {walking = false, direction = defines.direction.south}
    old.mining_state  = {mining = false}
  end
  player.set_controller({type = defines.controllers.god})
  player.teleport(target.position, target.surface)
  player.set_controller({type = defines.controllers.character, character = target})
  if old and old.valid then player.associate_character(old) end
end

local function show_leave_button(player, visible)
  local button = player.gui.top[BTN_LEAVE]
  if button then button.destroy() end
  if visible then
    player.gui.top.add({
      type = "button", name = BTN_LEAVE, caption = {"lumos-micro.leave"},
      tooltip = {"lumos-micro.leave-tooltip"},
    })
  end
end

local function enter(player)
  local s = state()
  local rec = s.players[player.index] or {}
  if rec.piloting then return end
  if player.controller_type ~= defines.controllers.character or not player.character then
    return player.print({"lumos-micro.need-character"})
  end
  if player.vehicle then return player.print({"lumos-micro.leave-vehicle"}) end

  local inside = ensure_inside()
  if not inside then return player.print({"lumos-micro.blocked"}) end

  if not (rec.body and rec.body.valid) then
    local inv = player.get_main_inventory()
    if inv.get_item_count(BODY) == 0 then return player.print({"lumos-micro.need-body"}) end
    local pos = inside.surface.find_non_colliding_position(
      BODY, {inside.position.x, inside.position.y + 2}, 10, 0.5)
    local body = pos and inside.surface.create_entity({name = BODY, position = pos, force = player.force})
    if not body then return player.print({"lumos-micro.blocked"}) end
    body.color = player.color
    inv.remove({name = BODY, count = 1})
    rec.body = body
  end

  -- Prototype simplification: neither body can be hurt while the player is split in two.
  rec.main = player.character
  rec.main.destructible = false
  rec.body.destructible = false
  rec.piloting = true
  s.players[player.index] = rec
  switch_to(player, rec.body)
  show_leave_button(player, true)
end

local function leave(player)
  local rec = state().players[player.index]
  if not (rec and rec.piloting) then return end
  if player.controller_type == defines.controllers.remote then player.exit_remote_view() end
  if not (rec.main and rec.main.valid) then
    -- Own body is gone (removed by an admin or another mod): make a new one at the crack.
    local outside = state().outside
    if not (outside and outside.valid) then return player.print({"lumos-micro.blocked"}) end
    local pos = outside.surface.find_non_colliding_position("character", outside.position, 20, 0.5)
    rec.main = outside.surface.create_entity({
      name = "character", position = pos or outside.position, force = player.force})
  end
  rec.main.destructible = true
  rec.piloting = false
  switch_to(player, rec.main)
  rec.main = nil
  show_leave_button(player, false)
end

-- ── Events ───────────────────────────────────────────────────────────────────

local function is_crack(entity)
  return entity and entity.valid and entity.name == CRACK
end

function M.on_gui_opened(event)
  if not is_crack(event.entity) then return end
  local player = game.get_player(event.player_index)
  local old = player.gui.relative[PANEL]
  if old then old.destroy() end
  local panel = player.gui.relative.add({
    type = "frame", name = PANEL, direction = "vertical", caption = {"entity-name.lumos-crack"},
    anchor = {gui = defines.relative_gui_type.linked_container_gui,
              position = defines.relative_gui_position.right, name = CRACK},
  })
  local outside = event.entity.surface.name ~= SURFACE
  panel.add({
    type = "button", caption = outside and {"lumos-micro.enter"} or {"lumos-micro.leave"},
    name = outside and BTN_ENTER or (BTN_LEAVE .. "_panel"),
  })
end

-- Players can edit slot filters by hand, which would let full-size goods through.
function M.on_gui_closed(event)
  if is_crack(event.entity) then apply_filters(event.entity) end
end

function M.on_gui_click(event)
  local element = event.element
  if not (element and element.valid) then return end
  local player = game.get_player(event.player_index)
  if element.name == BTN_ENTER then
    enter(player)
  elseif element.name == BTN_LEAVE or element.name == BTN_LEAVE .. "_panel" then
    leave(player)
  end
end

-- The tiny body can still die to something that ignores destructible: go home, no respawn.
function M.on_player_died(event)
  local rec = state().players[event.player_index]
  if rec and rec.piloting then
    leave(game.get_player(event.player_index))
  end
end

-- ── Playtest shortcut ────────────────────────────────────────────────────────

local KIT = {
  {"lumos-tiny-body", 1}, {"lumos-micro-drill", 6}, {"lumos-micro-press", 6},
  {"lumos-micro-thermocouple", 4}, {"lumos-micro-inserter", 40}, {"lumos-micro-belt", 200},
  {"lumos-micro-pole", 20}, {"lumoplate", 100}, {"foundry", 1},
  {"miniaturization-testing-facility-mini2", 1}, {"shadow-generator-mini2", 6},
  {"big-lamp-mini2", 2}, {"medium-electric-pole", 10},
}

-- Exposed separately from the command so a headless test can call it.
function M.prepare_playtest(force)
  local lumos = game.planets["lumos"].surface or game.planets["lumos"].create_surface()
  lumos.request_to_generate_chunks({0, 0}, 3)
  lumos.force_generate_chunk_requests()
  for name, recipe in pairs(force.recipes) do
    if name:find("^lumos%-") or name == "foundry-mini1" then recipe.enabled = true end
  end
  return M.ensure_crack(lumos), ensure_inside()
end

local function playtest_command(command)
  local player = command.player_index and game.get_player(command.player_index)
  if not player then return end
  if not player.admin then return player.print({"lumos-micro.admin-only"}) end
  if not player.character or player.surface.name == SURFACE then
    return player.print({"lumos-micro.need-character"})
  end
  local crack = M.prepare_playtest(player.force)
  if not crack then return player.print({"lumos-micro.blocked"}) end
  local pos = crack.surface.find_non_colliding_position(
    "character", {crack.position.x, crack.position.y + 3}, 20, 0.5)
  player.teleport(pos or crack.position, crack.surface)
  for _, stack in ipairs(KIT) do player.insert({name = stack[1], count = stack[2]}) end
  player.print({"lumos-micro.playtest-ready"})
end

function M.register_commands()
  commands.add_command("lumos-prototype", {"lumos-micro.command-help"}, playtest_command)
end

return M
