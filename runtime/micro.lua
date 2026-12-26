-- "Smaller Hands" runtime: the insides of cracks, and moving a player between their own body
-- and smaller remote ones. Entirely event-driven; nothing here runs per tick.

local compact = require("shared.compact")

local M = {}

-- One entry per scale. Level 1 is entered from Lumos, level 2 from inside level 1.
local LEVELS = {
  {
    crack = "lumos-crack", surface = "lumos-crackspace", body = "lumos-tiny-body", link_id = 1,
    size = {384, 320}, chunk_radius = 6, half_length = 150, center = "lumos_crack_center",
    ground = "lumos-crack-ground", hot = "lumos-crack-hot-ground", ore = "lumos-stibnite-grain",
    light = {r = 0.35, g = 0.55, b = 1},
    scenery = {
      -- Largest first, while there is still room. A dead settlement fills the west chamber, and
      -- pieces of the ship lie where it came down.
      {names = {"lumos-ruin-hall"},    count = 1, near = -110, within = 30},
      {names = {"lumos-ruin-domes"},   count = 1, near = -110, within = 34},
      {names = {"lumos-ruin-tower", "lumos-ruin-ring"}, count = 3, near = -110, within = 34},
      {names = {"lumos-ruin-house", "lumos-ruin-doorway", "lumos-ruin-arch"}, count = 6, near = -110, within = 34},
      {names = {"lumos-ruin-wall"},    count = 14, near = -105, within = 40},
      {names = {"lumos-ruin-doorway", "lumos-ruin-wall"}, count = 6, near = 110, within = 30},
      {names = {"lumos-giant-scrap-1", "lumos-giant-scrap-2", "lumos-giant-scrap-3",
                "lumos-giant-scrap-4", "lumos-giant-scrap-5", "lumos-giant-scrap-6"}, count = 9, within = 70},
      {names = {"lumos-giant-pebble"},  count = 38},
      {names = {"lumos-giant-crystal"}, count = 28, light = true},
    },
    -- What fits through: slot filters, in order. Everything for level 2 has to pass here too.
    filters = {
      "lumos-micro-drill", "lumos-micro-press", "lumos-micro-thermocouple", "lumos-micro-inserter",
      "lumos-micro-belt", "lumos-micro-belt", "lumos-micro-pole",
      "lumoplate", "lumoplate", "lumoplate", "lumoplate",
      "lumos-stibnite-grain", "lumos-fine-antimony",
      "lumos-precision-part", "lumos-precision-part", "lumos-precision-part", "lumos-precision-part",
      "lumos-nano-body", "lumos-nano-drill", "lumos-nano-press", "lumos-nano-thermocouple",
      "lumos-nano-inserter", "lumos-nano-belt", "lumos-nano-belt", "lumos-nano-pole",
      "lumos-antimony-crystal", "lumos-antimony-filament",
      "lumos-ultrafine-part", "lumos-ultrafine-part", "lumos-ultrafine-part",
    },
    inner_crack_near = 110,
  },
  {
    crack = "lumos-hairline-crack", surface = "lumos-hairline-space", body = "lumos-nano-body", link_id = 2,
    size = {288, 256}, chunk_radius = 5, half_length = 110, center = "lumos_hairline_center",
    ground = "lumos-hairline-ground", hot = "lumos-hairline-hot-ground", ore = "lumos-antimony-crystal",
    light = {r = 0.8, g = 0.4, b = 1},
    scenery = {
      -- They moved on to here. Someone left the lights on.
      {names = {"lumos-ruin-tower"},   count = 2, near = 70, within = 34, windows = true},
      {names = {"lumos-ruin-house", "lumos-ruin-doorway"}, count = 8, near = 58, within = 42, windows = true},
      {names = {"lumos-ruin-arch"},    count = 2, near = 58, within = 42, windows = true},
      {names = {"lumos-giant-shard"},   count = 22, light = true},
      {names = {"lumos-giant-pebble"},  count = 12},
      {names = {"lumos-giant-crystal"}, count = 16},
    },
    filters = {
      "lumos-nano-drill", "lumos-nano-press", "lumos-nano-thermocouple", "lumos-nano-inserter",
      "lumos-nano-belt", "lumos-nano-belt", "lumos-nano-pole",
      "lumos-precision-part", "lumos-precision-part", "lumos-precision-part", "lumos-precision-part",
      "lumos-antimony-crystal", "lumos-antimony-crystal", "lumos-antimony-filament", "lumos-antimony-filament",
      "lumos-ultrafine-part", "lumos-ultrafine-part", "lumos-ultrafine-part", "lumos-ultrafine-part",
    },
  },
}

local CRACK_LEVEL, BODY_LEVEL = {}, {}
for i, level in ipairs(LEVELS) do
  CRACK_LEVEL[level.crack]        = i
  BODY_LEVEL[level.body]          = i
end

local PANEL     = "lumos_crack_panel"
local BTN_ENTER = "lumos_crack_enter"
local BTN_LEAVE = "lumos_crack_leave"
local BTN_TEARDOWN = "lumos_teardown_"
local SPEED_TECHS      = {"tiny-exoskeleton-1", "tiny-exoskeleton-2"}
local SPEED_PER_TECH   = 0.6
local SCATTER_CLEAR    = 16   -- tiles kept free around an entrance
local PATH_CLEAR       = 2.5  -- tiles kept free on each side of a passage's centerline

-- Where light comes out of a building, relative to it, and the color used only for theirs.
local WINDOWS = {
  ["lumos-ruin-tower"]   = {-1.9, 1.5},
  ["lumos-ruin-house"]   = {-0.2, -2},
  ["lumos-ruin-doorway"] = {-0.5, 0.6},
  ["lumos-ruin-arch"]    = {-0.2, 0.5},
}
local WINDOW_LIGHT = {r = 1, g = 0.89, b = 0.63}

-- storage.cracks[level]  = {outside = entity, inside = entity}
-- storage.pilots[player] = {stack = {body ref, ...}, bodies = {[level] = body ref}}
--   stack holds the bodies left behind, own body first; its size is the current level.
--   A body ref is {entity = LuaEntity, unit_number = n}; see resolve_body.
local function cracks() storage.cracks = storage.cracks or {} return storage.cracks end
local function pilots() storage.pilots = storage.pilots or {} return storage.pilots end

-- ── Cracks ───────────────────────────────────────────────────────────────────

local function apply_filters(crack, level)
  local inv = crack.get_inventory(defines.inventory.chest)
  for i = 1, #inv do inv.set_filter(i, level.filters[i]) end
end

local function create_crack(level_index, surface, near)
  local level = LEVELS[level_index]
  local existing = surface.find_entities_filtered({name = level.crack, limit = 1})[1]
  if existing then return existing end
  local pos = surface.find_non_colliding_position(level.crack, near, 40, 1, true)
  if not pos then return nil end
  local crack = surface.create_entity({name = level.crack, position = pos, force = "player"})
  crack.link_id      = level.link_id
  crack.destructible = false
  crack.minable_flag = false
  apply_filters(crack, level)
  rendering.draw_light({
    sprite = "utility/light_medium", target = crack, surface = surface,
    color = level.light, scale = 2, intensity = 0.8,
  })
  return crack
end

-- ── Building the inside of a crack ───────────────────────────────────────────

local function centerline(surface, level)
  local reach = level.half_length + 6
  local positions = {}
  for x = -reach, reach do positions[#positions + 1] = {x, 0} end
  local values = surface.calculate_tile_properties({level.center}, positions)[level.center]
  local centers = {}
  for i, value in ipairs(values) do centers[i - reach - 1] = value end
  return centers
end

local function scatter_scenery(surface, level, centers)
  local rng = game.create_random_generator(surface.map_gen_settings.seed)

  -- True if something this size leaves the middle of the passage walkable.
  local function off_path(pos, box)
    local half_h = box.right_bottom.y + PATH_CLEAR
    local half_w = math.ceil(box.right_bottom.x) + 2
    for x = pos.x - half_w, pos.x + half_w do
      if centers[x] and math.abs(pos.y - centers[x]) < half_h then return false end
    end
    return true
  end

  for _, kind in ipairs(level.scenery) do
    local reach = kind.within or level.half_length
    local middle = kind.near or 0
    local placed, tries = 0, 0
    while placed < kind.count and tries < kind.count * 150 do
      tries = tries + 1
      local name = kind.names[rng(#kind.names)]
      local pos  = {x = middle + rng(-reach, reach), y = 0}
      pos.y = math.floor(centers[pos.x]) + rng(-34, 34)
      if pos.x * pos.x + pos.y * pos.y > SCATTER_CLEAR * SCATTER_CLEAR
         and off_path(pos, prototypes.entity[name].collision_box)
         and surface.can_place_entity({name = name, position = pos})
         and surface.count_entities_filtered({name = level.ore, position = pos, radius = 5, limit = 1}) == 0
         and surface.count_tiles_filtered({name = level.hot, position = pos, radius = 4, limit = 1}) == 0
      then
        local e = surface.create_entity({name = name, position = pos, force = "neutral"})
        e.destructible = false
        placed = placed + 1
        if kind.light then
          rendering.draw_light({
            sprite = "utility/light_medium", target = e, surface = surface,
            color = level.light, scale = 2.5, intensity = 0.6,
          })
        end
        if kind.windows then
          rendering.draw_light({
            sprite = "utility/light_medium", target = {entity = e, offset = WINDOWS[name]}, surface = surface,
            color = WINDOW_LIGHT, scale = 0.7, intensity = 0.9,
          })
        end
      end
    end
  end
end

-- Creates a level's surface the first time someone goes in. Bounded, so it is all generated
-- at once (about 100 chunks, once per save).
local function ensure_inside(level_index)
  local level = LEVELS[level_index]
  local rec = cracks()[level_index] or {}
  cracks()[level_index] = rec
  if rec.inside and rec.inside.valid then return rec.inside end

  local surface = game.surfaces[level.surface]
  if not surface then
    local function only(settings) return {treat_missing_as_default = false, settings = settings} end
    surface = game.create_surface(level.surface, {
      seed = game.surfaces[1].map_gen_settings.seed,
      width = level.size[1], height = level.size[2],
      autoplace_settings = {
        tile       = only({[level.ground] = {}, [level.hot] = {}, ["lumos-rock"] = {}}),
        entity     = only({[level.ore] = {}}),
        decorative = only({}),
      },
      cliff_settings = {cliff_elevation_interval = 0},
    })
    surface.localised_name = {"lumos-micro.surface-" .. level_index}
    surface.set_property("lumos-scale", level_index)
    surface.set_property("solar-power", 0)
    surface.daytime        = 0.5
    surface.freeze_daytime = true
    surface.show_clouds    = false
    surface.min_brightness = 0.15
    surface.request_to_generate_chunks({0, 0}, level.chunk_radius)
    surface.force_generate_chunk_requests()

    local centers = centerline(surface, level)
    -- The next crack goes in first, so scenery is placed around it.
    if level.inner_crack_near then
      local x = level.inner_crack_near
      local inner = cracks()[level_index + 1] or {}
      cracks()[level_index + 1] = inner
      inner.outside = create_crack(level_index + 1, surface, {x, centers[x] + 12})
    end
    rec.inside = create_crack(level_index, surface, {0, 0})
    scatter_scenery(surface, level, centers)
  else
    rec.inside = create_crack(level_index, surface, {0, 0})
  end
  return rec.inside
end

-- Puts the first crack near the Lumos landing site, once.
function M.ensure_crack(lumos)
  local rec = cracks()[1] or {}
  cracks()[1] = rec
  if not (rec.outside and rec.outside.valid) then
    rec.outside = create_crack(1, lumos, {12, -8})
  end
  return rec.outside
end

-- ── Bodies ───────────────────────────────────────────────────────────────────

local function apply_speed(body)
  local techs, bonus = body.force.technologies, 0
  for _, name in ipairs(SPEED_TECHS) do
    if techs[name].researched then bonus = bonus + SPEED_PER_TECH end
  end
  body.character_running_speed_modifier = bonus
end

function M.on_research_finished(event)
  for _, name in ipairs(SPEED_TECHS) do
    if event.research.name == name then
      for _, level in ipairs(LEVELS) do
        local surface = game.surfaces[level.surface]
        if surface then
          for _, body in pairs(surface.find_entities_filtered({name = level.body})) do apply_speed(body) end
        end
      end
    end
  end
end

-- LuaEntity references to characters can come back invalid after a save is loaded, even
-- though the characters are still there (seen in a heavily modded single-player save). The
-- unit number survives, so bodies are stored with it and looked up again when needed.
local function body_ref(entity)
  return {entity = entity, unit_number = entity.unit_number}
end

local function resolve_body(player, ref)
  if not ref then return nil end
  if ref.entity and ref.entity.valid then return ref.entity end
  local candidates = player.get_associated_characters()
  candidates[#candidates + 1] = player.character
  for _, character in pairs(candidates) do
    if character.unit_number == ref.unit_number then
      ref.entity = character
      return character
    end
  end
  local found = game.get_entity_by_unit_number(ref.unit_number)
  if found and found.valid and found.type == "character" then
    ref.entity = found
    return found
  end
  return nil
end

-- Last resort when a body cannot be found by number: any body of the right kind that is
-- parked under this player's name.
local function find_parked(player, level_index)
  for _, character in pairs(player.get_associated_characters()) do
    if (BODY_LEVEL[character.name] or 0) == level_index then return character end
  end
  return nil
end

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

local function update_leave_button(player, level_index)
  local button = player.gui.top[BTN_LEAVE]
  if button then button.destroy() end
  if level_index > 0 then
    player.gui.top.add({
      type = "button", name = BTN_LEAVE, caption = {"lumos-micro.leave-" .. level_index},
      tooltip = {"lumos-micro.leave-tooltip"},
    })
  end
end

function M.enter(player, level_index)
  if player.controller_type ~= defines.controllers.character or not player.character then
    return player.print({"lumos-micro.need-character"})
  end
  if player.vehicle then return player.print({"lumos-micro.leave-vehicle"}) end
  local current_level = BODY_LEVEL[player.character.name] or 0
  if current_level ~= level_index - 1 then return player.print({"lumos-micro.wrong-body"}) end

  local level  = LEVELS[level_index]
  local inside = ensure_inside(level_index)
  if not inside then return player.print({"lumos-micro.blocked"}) end

  local rec = pilots()[player.index] or {stack = {}, bodies = {}}
  pilots()[player.index] = rec

  local body = resolve_body(player, rec.bodies[level_index]) or find_parked(player, level_index)
  if not body then
    local inv = player.get_main_inventory()
    if inv.get_item_count(level.body) == 0 then
      return player.print({"lumos-micro.need-body", {"item-name." .. level.body}})
    end
    local pos = inside.surface.find_non_colliding_position(
      level.body, {inside.position.x, inside.position.y + 2}, 10, 0.5)
    body = pos and inside.surface.create_entity({name = level.body, position = pos, force = player.force})
    if not body then return player.print({"lumos-micro.blocked"}) end
    body.color = player.color
    inv.remove({name = level.body, count = 1})
  end
  rec.bodies[level_index] = body_ref(body)

  -- Simplification: no body can be hurt while its player is split between several.
  local current = player.character
  current.destructible = false
  body.destructible    = false
  apply_speed(body)
  rec.stack[level_index]     = body_ref(current)
  rec.stack[level_index + 1] = nil
  switch_to(player, body)
  update_leave_button(player, level_index)
end

-- Goes up one level.
function M.leave(player)
  if player.controller_type == defines.controllers.remote then player.exit_remote_view() end
  local rec = pilots()[player.index] or {stack = {}, bodies = {}}
  pilots()[player.index] = rec
  local level_index = player.character and (BODY_LEVEL[player.character.name] or 0) or #rec.stack
  if level_index == 0 then
    rec.stack = {}
    return update_leave_button(player, 0)
  end

  local target = resolve_body(player, rec.stack[level_index]) or find_parked(player, level_index - 1)
  if not target then
    -- The body left behind is truly gone (removed by an admin or another mod): start over
    -- with a plain character at the first crack.
    local outside = cracks()[1] and cracks()[1].outside
    if not (outside and outside.valid) then return player.print({"lumos-micro.blocked"}) end
    local pos = outside.surface.find_non_colliding_position("character", outside.position, 20, 0.5)
    target = outside.surface.create_entity({
      name = "character", position = pos or outside.position, force = player.force})
    level_index = 1
  end
  -- Own body becomes vulnerable again; remote ones stay protected.
  if not BODY_LEVEL[target.name] then target.destructible = true end
  for i = level_index, #LEVELS do rec.stack[i] = nil end
  switch_to(player, target)
  update_leave_button(player, level_index - 1)
end

-- ── Teardowns ────────────────────────────────────────────────────────────────
-- Before a machine can be made compact, a few normal-quality ones are taken apart at the
-- crack. Each has a technology with a scripted trigger; the count so far is kept per force.

-- storage.teardowns[force index][machine item] = number taken apart
local function teardown_counts(force)
  storage.teardowns = storage.teardowns or {}
  storage.teardowns[force.index] = storage.teardowns[force.index] or {}
  return storage.teardowns[force.index]
end

-- The technology of a teardown that can be worked on now, or nil.
local function open_teardown(force, machine)
  local tech = machine.teardown and force.technologies[compact.TEARDOWN_PREFIX .. machine.teardown]
  if not tech or tech.researched or not tech.enabled then return nil end
  for _, prerequisite in pairs(tech.prerequisites) do
    if not prerequisite.researched then return nil end
  end
  return tech
end

local function add_teardowns(player, panel)
  local list
  for _, machine in ipairs(compact.MACHINES) do
    if open_teardown(player.force, machine) then
      if not list then
        panel.add({type = "line"})
        panel.add({type = "label", caption = {"lumos-micro.teardown-title"}, style = "caption_label"})
        list = panel.add({type = "table", column_count = 2})
      end
      local name = machine.teardown
      list.add({type = "label", caption = {"lumos-micro.teardown-row", prototypes.item[name].localised_name,
        teardown_counts(player.force)[name] or 0, compact.TEARDOWN_COUNT}})
      list.add({type = "button", name = BTN_TEARDOWN .. name, caption = {"lumos-micro.teardown-button"},
        tooltip = {"lumos-micro.teardown-tooltip"}})
    end
  end
end

-- Uses up normal-quality machines from the player's inventory, as many as are still needed.
function M.teardown(player, item_name)
  for _, machine in ipairs(compact.MACHINES) do
    if machine.teardown == item_name and open_teardown(player.force, machine) then
      local counts = teardown_counts(player.force)
      local label  = prototypes.item[item_name].localised_name
      local needed = compact.TEARDOWN_COUNT - (counts[item_name] or 0)
      local inv    = player.get_main_inventory()
      local taken  = inv and inv.remove({name = item_name, count = needed, quality = "normal"}) or 0
      if taken == 0 then return player.print({"lumos-micro.teardown-none", label}) end
      counts[item_name] = (counts[item_name] or 0) + taken
      if counts[item_name] >= compact.TEARDOWN_COUNT then
        counts[item_name] = nil
        player.force.script_trigger_research(compact.TEARDOWN_PREFIX .. item_name)
        player.force.print({"lumos-micro.teardown-done", label})
      end
      return
    end
  end
end

-- ── Events ───────────────────────────────────────────────────────────────────

local function show_panel(player, entity, level_index)
  local old = player.gui.relative[PANEL]
  if old then old.destroy() end
  local panel = player.gui.relative.add({
    type = "frame", name = PANEL, direction = "vertical", caption = {"entity-name." .. entity.name},
    anchor = {gui = defines.relative_gui_type.linked_container_gui,
              position = defines.relative_gui_position.right, name = entity.name},
  })
  if entity.surface.name == LEVELS[level_index].surface then
    panel.add({type = "button", name = BTN_LEAVE .. "_panel", caption = {"lumos-micro.leave-" .. level_index}})
  else
    panel.add({type = "button", name = BTN_ENTER .. "_" .. level_index, caption = {"lumos-micro.enter-" .. level_index}})
    local hint = panel.add({type = "label", caption = {"lumos-micro.enter-hint-" .. level_index}})
    hint.style.single_line   = false
    hint.style.maximal_width = 260
    if level_index == 1 then add_teardowns(player, panel) end
  end
end

function M.on_gui_opened(event)
  local entity = event.entity
  local level_index = entity and entity.valid and CRACK_LEVEL[entity.name]
  if level_index then show_panel(game.get_player(event.player_index), entity, level_index) end
end

-- Players can edit slot filters by hand, which would let full-size goods through.
function M.on_gui_closed(event)
  local entity = event.entity
  local level_index = entity and entity.valid and CRACK_LEVEL[entity.name]
  if level_index then apply_filters(entity, LEVELS[level_index]) end
end

function M.on_gui_click(event)
  local element = event.element
  if not (element and element.valid) then return end
  local name, player = element.name, game.get_player(event.player_index)
  if name == BTN_LEAVE or name == BTN_LEAVE .. "_panel" then
    M.leave(player)
  elseif name:sub(1, #BTN_TEARDOWN) == BTN_TEARDOWN then
    M.teardown(player, name:sub(#BTN_TEARDOWN + 1))
    local entity = player.opened_gui_type == defines.gui_type.entity and player.opened
    if entity and CRACK_LEVEL[entity.name] then show_panel(player, entity, CRACK_LEVEL[entity.name]) end
  else
    for i = 1, #LEVELS do
      if name == BTN_ENTER .. "_" .. i then return M.enter(player, i) end
    end
  end
end

-- A remote body can still die to something that ignores destructible: go up a level.
function M.on_player_died(event)
  local rec = pilots()[event.player_index]
  if rec and #rec.stack > 0 then M.leave(game.get_player(event.player_index)) end
end

-- ── Playtest shortcut ────────────────────────────────────────────────────────

local KIT = {
  {"lumos-tiny-body", 1}, {"lumos-micro-drill", 6}, {"lumos-micro-press", 6},
  {"lumos-micro-thermocouple", 6}, {"lumos-micro-inserter", 40}, {"lumos-micro-belt", 200},
  {"lumos-micro-pole", 20}, {"lumoplate", 200},
  {"lumos-nano-body", 1}, {"lumos-nano-drill", 6}, {"lumos-nano-press", 6},
  {"lumos-nano-thermocouple", 6}, {"lumos-nano-inserter", 40}, {"lumos-nano-belt", 200},
  {"lumos-nano-pole", 20},
  {"foundry", 6}, {"thermoelectric-generator", 5},
  {"medium-electric-pole", 20}, {"big-electric-pole", 10},
}

function M.prepare_playtest(force)
  local lumos = game.planets["lumos"].surface or game.planets["lumos"].create_surface()
  lumos.request_to_generate_chunks({0, 0}, 3)
  lumos.force_generate_chunk_requests()
  for name, recipe in pairs(force.recipes) do
    if name:find("^lumos%-") or name:find("%-mini[12]$") or name == "thermoelectric-generator" then
      recipe.enabled = true
    end
  end
  return M.ensure_crack(lumos)
end

local function playtest_command(command)
  local player = command.player_index and game.get_player(command.player_index)
  if not player then return end
  if not player.admin then return player.print({"lumos-micro.admin-only"}) end
  if not player.character or BODY_LEVEL[player.character.name] then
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

function M.register()
  commands.add_command("lumos-prototype", {"lumos-micro.command-help"}, playtest_command)
  -- Lets other mods (and tests) move a player in and out.
  remote.add_interface("planet-lumos", {
    enter_crack = function(player_index, level) M.enter(game.get_player(player_index), level or 1) end,
    leave_crack = function(player_index) M.leave(game.get_player(player_index)) end,
    prepare_playtest = function() return M.prepare_playtest(game.forces["player"]) end,
    teardown = function(player_index, item_name) M.teardown(game.get_player(player_index), item_name) end,
    ensure_inside = function(level) return ensure_inside(level) end,
  })
end

return M
