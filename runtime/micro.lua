-- "Smaller Hands" runtime: the insides of cracks, and moving a player between their own body
-- and smaller remote ones. Entirely event-driven; nothing here runs per tick.

local scale = require("runtime.scale")
local exit  = require("runtime.exit")

local M = {}

-- One entry per scale. Level 1 is entered from Lumos, level 2 from inside level 1.
local LEVELS = {
  {
    crack = "lumos-crack", exit = "lumos-microverse-exit", surface = "lumos-crackspace", body = "lumos-tiny-body", link_id = 1,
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
                "lumos-giant-scrap-4", "lumos-giant-scrap-5", "lumos-giant-scrap-6"}, count = 12, within = 90},
      {names = {"lumos-giant-pebble"},  count = 38},
      {names = {"lumos-giant-crystal"}, count = 28, light = true},
    },
    -- What fits through: {item, slots}. Materials only. Everything for level 2 passes here too.
    filters = {
      {"iron-plate", 4}, {"copper-plate", 3}, {"steel-plate", 1}, {"antimony-plate", 2}, {"lumoplate", 4},
      {"lumos-nano-body", 1}, {"lumos-stibnite-grain", 1}, {"lumos-fine-antimony", 2},
      {"lumos-precision-part", 5}, {"lumos-antimony-crystal", 1}, {"lumos-antimony-filament", 1},
      {"lumos-ultrafine-part", 4}, {"lumos-catalyst", 1},
    },
    inner_crack_near = 110,
  },
  {
    crack = "lumos-hairline-crack", exit = "lumos-nanoverse-exit", surface = "lumos-hairline-space", body = "lumos-nano-body", link_id = 2,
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
      {"iron-plate", 4}, {"copper-plate", 3}, {"steel-plate", 1}, {"antimony-plate", 2}, {"lumoplate", 1},
      {"lumos-fine-antimony", 3}, {"lumos-precision-part", 7}, {"lumos-antimony-crystal", 1},
      {"lumos-antimony-filament", 2}, {"lumos-ultrafine-part", 6},
    },
  },
}

local ENTRANCE_LEVEL, EXIT_LEVEL, BODY_LEVEL = {}, {[exit.BROKEN] = 1}, {}
for i, level in ipairs(LEVELS) do
  ENTRANCE_LEVEL[level.crack] = i
  EXIT_LEVEL[level.exit]      = i
  BODY_LEVEL[level.body]      = i
end

local PANEL     = "lumos_crack_panel"
local BTN_ENTER = "lumos_crack_enter"
local BTN_LEAVE = "lumos_crack_leave"
local FLIGHT_TECH      = "tiny-mech-armor"
local FLIGHT_ARMOR     = "lumos-tiny-mech-armor"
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

-- storage.cracks[level]  = {outside = entrance, inside = exit, found = has the entrance been charted}
-- storage.pilots[player] = {stack = {body ref, ...}, bodies = {[level] = body ref}}
--   stack holds the bodies left behind, own body first; its size is the current level.
--   A body ref is {entity = LuaEntity, unit_number = n}; see resolve_body.
local function cracks() storage.cracks = storage.cracks or {} return storage.cracks end
local function pilots() storage.pilots = storage.pilots or {} return storage.pilots end

-- ── Cracks ───────────────────────────────────────────────────────────────────

-- Any quality fits. Until the hoist is repaired, nothing does.
local function apply_filters(crack, level)
  local inv  = crack.get_inventory(defines.inventory.chest)
  local open = crack.force.technologies[exit.DONE_TECH].researched
  local slot = 0
  for _, filter in ipairs(open and level.filters or {{"lumos-crack-closed", #inv}}) do
    for _ = 1, filter[2] do
      slot = slot + 1
      inv.set_filter(slot, {name = filter[1], quality = "normal", comparator = ">="})
    end
  end
end

local function apply_all_filters()
  for level_index, rec in pairs(cracks()) do
    if rec.outside and rec.outside.valid then apply_filters(rec.outside, LEVELS[level_index]) end
  end
end

local function create_entrance(level_index, surface, near)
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

-- The exit that belongs there now: broken or working.
local function update_exit(level_index)
  local rec = cracks()[level_index]
  local surface = game.surfaces[LEVELS[level_index].surface]
  if not (rec and surface) then return end
  exit.update(rec, surface, LEVELS[level_index].exit, level_index == 1)
  return rec.inside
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

-- A faint light on something worth finding. It goes when its target does.
local function glow(entity)
  rendering.draw_light({
    sprite = "utility/light_medium", target = entity, surface = entity.surface,
    color = WINDOW_LIGHT, scale = 0.6, intensity = 0.6,
  })
end

-- Ordinary poles and lamps, still running on the old thermocouples, lead from the entrance to
-- the west end and to the thermocouples themselves. Take those and the lamps go out.
local ROW_POLE, ROW_LAMP = "medium-electric-pole", "small-lamp"
local ROW_START, ROW_END = -4, -102  -- the first pole also reaches the exit
local ROW_OFFSET = -4    -- tiles from the middle of the passage
local ROW_REACH  = 8.5   -- just under the wire reach of a medium pole

local function place_light_row(surface, centers)
  local poles = {}
  local function distance(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
  local function put(name, pos)
    local e = surface.create_entity({name = name, position = pos, force = "player"})
    if e then e.destructible = false end
    return e
  end
  local function put_pole(pos)
    local pole = put(ROW_POLE, pos)
    poles[#poles + 1] = pole
    local lamp = scale.name_for(surface, ROW_LAMP)
    local spot = surface.find_non_colliding_position(lamp, {pos.x + 1, pos.y}, 2, 0.5, true)
    if spot then put(lamp, spot) end
    return pole
  end
  -- Follows closely spaced points with as few poles as the wires allow. Returns the last one.
  local function lay(points, last)
    local previous
    for _, point in ipairs(points) do
      local spot = surface.find_non_colliding_position(ROW_POLE, point, 3, 0.5, true)
      if spot then
        if not last then
          last = put_pole(spot)
        elseif distance(spot, last.position) > ROW_REACH then
          last = put_pole(previous or spot)
        end
        previous = spot
      end
    end
    if previous and last and distance(previous, last.position) > 1 then last = put_pole(previous) end
    return last
  end
  local function line(points, x1, y1, x2, y2)
    local steps = math.max(1, math.ceil(math.max(math.abs(x2 - x1), math.abs(y2 - y1))))
    for i = 0, steps do points[#points + 1] = {x1 + (x2 - x1) * i / steps, y1 + (y2 - y1) * i / steps} end
  end

  local row = {}
  for x = ROW_START, ROW_END, -1 do row[#row + 1] = {x, centers[x] + ROW_OFFSET} end
  lay(row)

  for _, source in pairs(surface.find_entities_filtered({name = "lumos-micro-thermocouple"})) do
    if not source.is_connected_to_electric_network() then
      local goal, nearest = source.position, nil
      for _, pole in ipairs(poles) do
        if not nearest or distance(pole.position, goal) < distance(nearest.position, goal) then nearest = pole end
      end
      if nearest then
        local branch = {}
        line(branch, nearest.position.x, nearest.position.y, goal.x, goal.y)
        lay(branch, nearest)
      end
    end
  end
end

-- Things left behind for the player to find. Each teaches something when it is taken.
local function place_finds(level_index, surface, centers)
  -- An empty spot near x and an offset from the middle of the passage.
  local function place(name, x, dy, options)
    options = options or {}
    local pos = surface.find_non_colliding_position(name, {x, centers[x] + dy}, 25, 0.5)
    if not pos then return nil end
    local e = surface.create_entity({name = name, position = pos, force = options.force or "player"})
    if e then
      e.destructible = false
      if options.glow then glow(e) end
    end
    return e
  end
  -- Thermocouples need hot ground, so look for some, nearest to x first.
  local function place_hot(name, x, count, lit)
    local tiles = surface.find_tiles_filtered({name = LEVELS[level_index].hot, position = {x, centers[x]}, radius = 45})
    local function distance(t) return (t.position.x - x) ^ 2 + (t.position.y - centers[x]) ^ 2 end
    table.sort(tiles, function(a, b)
      local da, db = distance(a), distance(b)
      if da ~= db then return da < db end
      if a.position.x ~= b.position.x then return a.position.x < b.position.x end
      return a.position.y < b.position.y
    end)
    for _, tile in ipairs(tiles) do
      if count == 0 then return end
      if surface.can_place_entity({name = name, position = tile.position, force = "player",
                                   build_check_type = defines.build_check_type.manual}) then
        local e = surface.create_entity({name = name, position = tile.position, force = "player"})
        e.destructible = false
        if lit then glow(e) end
        count = count - 1
      end
    end
  end

  if level_index == 1 then
    place_hot("lumos-micro-thermocouple", -98, 2)
    place("lumos-micro-press", -108, -8)
    local beacon = place("lumos-micro--beacon", -114, -8)
    if beacon then beacon.get_module_inventory().insert({name = "speed-module", count = 2}) end
    place("lumos-old-hoist", 100, -6, {force = "neutral", glow = true})
    place_light_row(surface, centers)
  else
    place_hot(scale.name_for(surface, "lumos-micro-thermocouple"), -8, 2, true)
    place(scale.name_for(surface, "lumos-micro-press"), 12, 8, {glow = true})
  end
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

-- Same planet, so the same magnetic field: recyclers can only be built where it is this strong.
local function set_properties(surface, level_index)
  surface.set_property("lumos-scale", level_index)
  surface.set_property("solar-power", 0)
  surface.set_property("magnetic-field", prototypes.space_location["lumos"].surface_properties["magnetic-field"])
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
    set_properties(surface, level_index)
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
      inner.outside = create_entrance(level_index + 1, surface, {x, centers[x] + 12})
    end
    update_exit(level_index)
    place_finds(level_index, surface, centers)
    rec.finds = true
    scatter_scenery(surface, level, centers)
  else
    update_exit(level_index)
  end
  return rec.inside
end

-- Puts the first entrance on Lumos, once: along the main tube, whose middle can always be walked,
-- but out of sight of the landing site. The far side of the tube is where the lava flows.
local ENTRANCE_NEAREST, ENTRANCE_SPREAD, ENTRANCE_OFFSET = 150, 40, -9

function M.ensure_crack(lumos)
  local rec = cracks()[1] or {}
  cracks()[1] = rec
  if not (rec.outside and rec.outside.valid) then
    local rng = game.create_random_generator(lumos.map_gen_settings.seed)
    local x = (ENTRANCE_NEAREST + rng(0, ENTRANCE_SPREAD)) * (rng(2) == 1 and 1 or -1)
    local center = lumos.calculate_tile_properties({"lumos_tube_center"}, {{x, 0}})["lumos_tube_center"][1]
    local near = {x, center + ENTRANCE_OFFSET}
    lumos.request_to_generate_chunks(near, 1)
    lumos.force_generate_chunk_requests()
    rec.outside, rec.found = create_entrance(1, lumos, near), false
    if rec.inside and rec.inside.valid then update_exit(1) end
  end
  return rec.outside
end

-- Tells the force when the entrance's chunk is first charted, by radar or on foot. Asks about one
-- chunk once per second, and only until then: cheaper than the event, which fires for every chunk
-- that any radar rescans.
function M.poll_entrance()
  local rec = storage.cracks and storage.cracks[1]
  if not rec or rec.found ~= false or not (rec.outside and rec.outside.valid) then return end
  local force, surface, position = rec.outside.force, rec.outside.surface, rec.outside.position
  if not force.is_chunk_charted(surface, {math.floor(position.x / 32), math.floor(position.y / 32)}) then return end
  rec.found = true
  force.add_chart_tag(surface, {position = position, text = "Unusual readings",
                                icon = {type = "virtual", name = "signal-question-mark"}})
  force.print({"lumos-micro.entrance-found",
    string.format("[gps=%.0f,%.0f,%s]", position.x, position.y, surface.name)}, {sound_path = "utility/new_objective"})
end

-- Caves from before there was anything to find.
function M.on_configuration_changed()
  -- The entrance used to be next to the landing site, where nobody could miss it.
  local first = cracks()[1]
  if first and first.found == nil and first.outside and first.outside.valid then first.found = true end
  for level_index, level in ipairs(LEVELS) do
    local rec, surface = cracks()[level_index], game.surfaces[level.surface]
    if surface then set_properties(surface, level_index) end  -- some were added later
    if rec and surface and not rec.finds then
      place_finds(level_index, surface, centerline(surface, level))
      rec.finds = true
    end
  end
  -- The first row of lamps was only drawn. Replace it if it is still burning.
  if storage.old_lights then
    for _, light in ipairs(storage.old_lights) do
      if light.valid then light.destroy() end
    end
    storage.old_lights = nil
    local surface = game.surfaces[LEVELS[1].surface]
    if surface then place_light_row(surface, centerline(surface, LEVELS[1])) end
  end
  for level_index in ipairs(LEVELS) do update_exit(level_index) end
  storage.teardowns = nil  -- replaced by the testing facility
  apply_all_filters()
end

-- ── Bodies ───────────────────────────────────────────────────────────────────

-- Gives a body what has been researched for it.
local function outfit(body)
  local techs, bonus = body.force.technologies, 0
  for _, name in ipairs(SPEED_TECHS) do
    if techs[name].researched then bonus = bonus + SPEED_PER_TECH end
  end
  body.character_running_speed_modifier = bonus
  if techs[FLIGHT_TECH].researched then
    local worn, carried = body.get_inventory(defines.inventory.character_armor), body.get_main_inventory()
    if worn.is_empty() and carried.get_item_count(FLIGHT_ARMOR) == 0 then worn.insert({name = FLIGHT_ARMOR}) end
  end
end

function M.on_research_finished(event)
  local research = event.research.name
  if research == exit.FIND_TECH or research == exit.DONE_TECH then
    apply_all_filters()
    update_exit(1)
  end
  for _, name in ipairs({SPEED_TECHS[1], SPEED_TECHS[2], FLIGHT_TECH}) do
    if research == name then
      for _, level in ipairs(LEVELS) do
        local surface = game.surfaces[level.surface]
        if surface then
          for _, body in pairs(surface.find_entities_filtered({name = level.body})) do outfit(body) end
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
  outfit(body)
  rec.stack[level_index]     = body_ref(current)
  rec.stack[level_index + 1] = nil
  switch_to(player, body)
  update_leave_button(player, level_index)
  if not rec.welcomed then
    rec.welcomed = true
    player.print({"lumos-micro.first-visit"})
  end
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

-- ── Events ───────────────────────────────────────────────────────────────────

local PANEL_GUI = {
  ["linked-container"]   = defines.relative_gui_type.linked_container_gui,
  ["proxy-container"]    = defines.relative_gui_type.proxy_container_gui,
  ["assembling-machine"] = defines.relative_gui_type.assembling_machine_gui,
}

local function show_panel(player, entity)
  local old = player.gui.relative[PANEL]
  if old then old.destroy() end
  local panel = player.gui.relative.add({
    type = "frame", name = PANEL, direction = "vertical", caption = {"entity-name." .. entity.name},
    anchor = {gui = PANEL_GUI[entity.type],
              position = defines.relative_gui_position.right, name = entity.name},
  })
  local level_index = ENTRANCE_LEVEL[entity.name]
  if not level_index then
    panel.add({type = "button", name = BTN_LEAVE .. "_panel",
               caption = {"lumos-micro.leave-" .. EXIT_LEVEL[entity.name]}})
  else
    panel.add({type = "button", name = BTN_ENTER .. "_" .. level_index, caption = {"lumos-micro.enter-" .. level_index}})
    local hint = panel.add({type = "label", caption = {
      player.force.technologies[exit.DONE_TECH].researched and "lumos-micro.enter-hint-" .. level_index
      or "lumos-micro.enter-hint-closed"}})
    hint.style.single_line   = false
    hint.style.maximal_width = 260
  end
end

function M.on_gui_opened(event)
  local entity = event.entity
  if entity and entity.valid and (ENTRANCE_LEVEL[entity.name] or EXIT_LEVEL[entity.name]) then
    show_panel(game.get_player(event.player_index), entity)
  end
end

-- Players can edit slot filters by hand, from both sides, which would let full-size goods through.
function M.on_gui_closed(event)
  local entity = event.entity
  local level_index = entity and entity.valid and (ENTRANCE_LEVEL[entity.name] or EXIT_LEVEL[entity.name])
  local outside = level_index and cracks()[level_index] and cracks()[level_index].outside
  if outside and outside.valid then apply_filters(outside, LEVELS[level_index]) end
end

function M.on_gui_click(event)
  local element = event.element
  if not (element and element.valid) then return end
  local name, player = element.name, game.get_player(event.player_index)
  if name == BTN_LEAVE or name == BTN_LEAVE .. "_panel" then
    M.leave(player)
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
  {"lumos-tiny-body", 1}, {"iron-plate", 400}, {"copper-plate", 300}, {"steel-plate", 100},
  {"antimony-plate", 100}, {"lumoplate", 200}, {"foundry", 4}, {"chemical-plant", 8}, {"oil-refinery", 1}, {"pipe", 100}, {"offshore-pump", 1}, {"electric-furnace", 6}, {"thermoelectric-generator", 5},
  {"medium-electric-pole", 20}, {"big-electric-pole", 10}, {"radar", 1},
}
-- Everything up to the first visit counts as done, so the rest can be played as intended.
local KIT_TECHS = {"planet-discovery-lumos", "lumite-processing", "stibnite-processing", "thermoelectrics",
                   "smaller-hands", "sulfur-processing"}

function M.prepare_playtest(force)
  local lumos = game.planets["lumos"].surface or game.planets["lumos"].create_surface()
  lumos.request_to_generate_chunks({0, 0}, 3)
  lumos.force_generate_chunk_requests()
  for _, name in ipairs(KIT_TECHS) do force.technologies[name].researched = true end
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
  player.teleport(crack.surface.find_non_colliding_position("character", {0, 3}, 40, 0.5) or {0, 0}, crack.surface)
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
    ensure_inside = function(level) return ensure_inside(level) end,
  })
end

return M
