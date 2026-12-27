-- "Smaller Hands": the insides of cracks, seen at the scale of a tiny remote body.
--
-- You go down with nothing. What works there is found there or built there: ordinary machines,
-- which switch to low power (shared/scale.lua), and two special ones, the press and the
-- thermocouple. Materials fit through a crack, finished goods don't.
--
-- Level 1, micro: entered from Lumos, makes precision parts → first compact size.
-- Level 2, nano:  a hairline crack inside the first one, makes ultrafine parts → second size.

local ICONS       = "__base__/graphics/icons/"
local SPACE_ICONS = "__space-age__/graphics/icons/"

data:extend({
  {type = "surface-property", name = "lumos-scale", default_value = 0},
  {type = "recipe-category", name = "lumos-micro-press"},
  {type = "recipe-category", name = "lumos-nano-press"},
  {type = "recipe-category", name = "lumos-micro-casting"},
  {type = "recipe-category", name = "lumos-nano-casting"},
  {type = "recipe-category", name = "lumos-hoist"},
})

-- ── Helpers ──────────────────────────────────────────────────────────────────

-- Calls fn on every sprite in a graphics table (any table with an image file).
local function each_sprite(t, fn)
  if t.filename or t.filenames or t.stripes then fn(t) end
  for _, v in pairs(t) do
    if type(v) == "table" then each_sprite(v, fn) end
  end
end

local function tint_sprites(t, tint)
  each_sprite(t, function(s)
    if not (s.draw_as_shadow or s.draw_as_light or s.draw_as_glow) then s.tint = tint end
  end)
end

local function scale_sprites(t, factor)
  each_sprite(t, function(s)
    s.scale = (s.scale or 1) * factor
    if s.shift then
      s.shift = {(s.shift.x or s.shift[1]) * factor, (s.shift.y or s.shift[2]) * factor}
    end
  end)
end

local function item(name, subgroup, order, icon, tint, stack_size, place_result)
  return {
    type = "item", name = name, subgroup = subgroup, order = order, stack_size = stack_size,
    icons = {{icon = icon, icon_size = 64, tint = tint}},
    place_result = place_result,
  }
end

local function stack(name, amount) return {type = "item", name = name, amount = amount} end

local function recipe(name, category, time, ingredients, count, allow_productivity)
  return {
    type = "recipe", name = name, enabled = false, energy_required = time,
    categories = {category}, ingredients = ingredients, results = {stack(name, count or 1)},
    allow_productivity = allow_productivity,
  }
end

-- Scales an energy string such as "150kW" or "5kJ". Tiny machines use tiny amounts of power;
-- generators shrink by the same factor, so this is flavor and not balance.
local SI = {[""] = 1, k = 1e3, K = 1e3, M = 1e6, G = 1e9}
local function scale_energy(value, factor)
  local number, prefix, unit = value:match("^([%d%.]+)([kKMG]?)([JW])$")
  assert(number, "cannot scale energy value " .. value)
  return string.format("%.9f", tonumber(number) * SI[prefix] * factor) .. unit
end

-- Generators run on the heat of the rock, so all of their footprint must be on hot ground.
local function on_hot_ground(half)
  return {{area = {{-half, -half}, {half, half}}, required_tiles = {layers = {lumos_hot_ground = true}},
           remove_on_collision = true}}
end

-- ── Micro and nano machines ──────────────────────────────────────────────────

local TINT = {{r = 0.55, g = 0.85, b = 1.0}, {r = 0.85, g = 0.65, b = 1.0}}
local MICRO_ENERGY = require("shared.scale").ENERGY[1]

-- Work at either level. runtime/scale.lua swaps in the version for the second level.
local INSIDE_ONLY = {{property = "lumos-scale", min = 1}}

local function special_machine(key, kind, base, icon, parts, change)
  local name = "lumos-micro-" .. key
  local e = table.deepcopy(data.raw[kind][base])
  e.name                   = name
  e.icon                   = nil
  e.icons                  = {{icon = icon, icon_size = 64, tint = TINT[1]}}
  e.hidden                 = nil
  e.localised_name         = nil
  e.localised_description  = nil
  e.minable                = {mining_time = 0.5, result = name}
  e.next_upgrade           = nil
  e.fast_replaceable_group = nil
  e.surface_conditions     = INSIDE_ONLY
  change(e)
  for _, graphics in ipairs({"graphics_set", "picture", "pictures"}) do
    if e[graphics] then tint_sprites(e[graphics], TINT[1]) end
  end
  local r = recipe(name, "crafting", 3, parts)
  r.surface_conditions = INSIDE_ONLY
  data:extend({e, item(name, "lumos-micro", key, icon, TINT[1], 20, name), r})
end

-- Both can be made from what is found in a crack.
special_machine("press", "assembling-machine", "assembling-machine-2", ICONS .. "assembling-machine-2.png",
  {stack("iron-plate", 10), stack("iron-gear-wheel", 5), stack("electronic-circuit", 3), stack("lumos-fine-antimony", 5)},
  function(e)
    e.crafting_categories = {"lumos-micro-press"}
    e.crafting_speed      = 1
    e.fluid_boxes         = nil
    e.fluid_boxes_off_when_no_fluid_recipe = nil
    e.energy_usage        = scale_energy(e.energy_usage, MICRO_ENERGY)
    if e.energy_source.drain then e.energy_source.drain = scale_energy(e.energy_source.drain, MICRO_ENERGY) end
  end)
special_machine("thermocouple", "electric-energy-interface", "electric-energy-interface", ICONS .. "accumulator.png",
  {stack("copper-plate", 10), stack("lumos-fine-antimony", 5)},
  function(e)
    e.gui_mode          = "none"
    e.energy_production = scale_energy("200kW", MICRO_ENERGY)
    e.energy_source     = {type = "electric", buffer_capacity = scale_energy("50kJ", MICRO_ENERGY),
                           usage_priority = "primary-output", input_flow_limit = "0W",
                           render_no_power_icon = false}
    e.tile_buildability_rules = on_hot_ground(0.9)
  end)

-- Turns plates from the big world into fine parts, which also carries their quality down here.
special_machine("foundry", "assembling-machine", "foundry", SPACE_ICONS .. "foundry.png",
  {stack("steel-plate", 20), stack("lumoplate", 20), stack("electronic-circuit", 10), stack("lumos-precision-part", 20)},
  function(e)
    e.crafting_categories = {"lumos-micro-casting"}
    e.fluid_boxes         = nil
    e.fluid_boxes_off_when_no_fluid_recipe = nil
    e.energy_usage        = "600W"  -- three thermocouples
    e.energy_source       = {type = "electric", usage_priority = "secondary-input", drain = "20W"}
  end)

-- Stands in every slot of a crack until there is a way to lower things.
do
  local closed = item("lumos-crack-closed", "lumos-parts", "z", ICONS .. "signal/signal-lock.png", nil, 1)
  closed.hidden = true
  data:extend({closed})
end

local function unlock(tech, recipe_name)
  table.insert(data.raw["technology"][tech].effects, {type = "unlock-recipe", recipe = recipe_name})
end

-- A second way to make a part. The first one stays the recipe it is recycled by.
local function casting(name, category, time, from, to, count)
  local r = recipe(name, category, time, {stack(from, 1)}, 1, true)
  r.results = {stack(to, count)}
  r.auto_recycle = false
  return r
end

-- ── Fine parts ───────────────────────────────────────────────────────────────

data:extend({
  item("lumos-stibnite-grain",     "lumos-parts", "a", SPACE_ICONS .. "tungsten-ore.png", TINT[1], 50),
  item("lumos-fine-antimony",      "lumos-parts", "b", ICONS .. "iron-stick.png",         TINT[1], 100),
  item("lumos-precision-part",     "lumos-parts", "c", ICONS .. "iron-gear-wheel.png",    TINT[1], 50),
  item("lumos-antimony-crystal",   "lumos-parts", "d", SPACE_ICONS .. "calcite.png",      TINT[2], 50),
  item("lumos-antimony-filament",  "lumos-parts", "e", ICONS .. "copper-cable.png",       TINT[2], 100),
  item("lumos-ultrafine-part",     "lumos-parts", "f", ICONS .. "processing-unit.png",    TINT[2], 50),
  item("lumos-tiny-body", "lumos-micro", "0", "__core__/graphics/icons/entity/character.png", TINT[1], 1),
  item("lumos-nano-body", "lumos-nano",  "0", "__core__/graphics/icons/entity/character.png", TINT[2], 1),

  recipe("lumos-fine-antimony", "lumos-micro-press", 2, {stack("lumos-stibnite-grain", 2)}, 1, true),
  -- Lumoplate comes from the big world, so a crack needs supplies as well as sending goods out.
  recipe("lumos-precision-part", "lumos-micro-press", 5, {stack("lumos-fine-antimony", 2), stack("lumoplate", 1)}, 1, true),
  recipe("lumos-antimony-filament", "lumos-nano-press", 3, {stack("lumos-antimony-crystal", 2)}, 1, true),
  -- Needs the first crack's product, so both levels have to run together.
  recipe("lumos-ultrafine-part", "lumos-nano-press", 8,
    {stack("lumos-antimony-filament", 3), stack("lumos-precision-part", 1)}, 1, true),
  -- The way to better quality: send down better plates. At this scale one goes a long way.
  casting("lumos-fine-antimony-casting", "lumos-micro-casting", 10, "antimony-plate", "lumos-fine-antimony", 10),
  casting("lumos-antimony-filament-casting", "lumos-nano-casting", 10, "lumos-fine-antimony", "lumos-antimony-filament", 4),
  recipe("lumos-tiny-body", "crafting", 5,
    {stack("lumoplate", 20), stack("antimony-plate", 10), stack("processing-unit", 5), stack("electric-engine-unit", 2)}),
  recipe("lumos-nano-body", "crafting", 5,
    {stack("lumos-tiny-body", 1), stack("lumos-precision-part", 20)}),
})
-- One or two new things at a time.
for _, u in ipairs({
  {"smaller-hands",         "lumos-tiny-body"},
  {"lumos-old-press",       "lumos-micro-press"},
  {"lumos-old-press",       "lumos-fine-antimony"},
  {"lumos-old-heat",        "lumos-micro-thermocouple"},
  {"lumos-precision-parts", "lumos-precision-part"},
  {"miniaturization-2",     "lumos-nano-body"},
  {"lumos-filament",        "lumos-antimony-filament"},
  {"lumos-ultrafine-parts", "lumos-ultrafine-part"},
  {"lumos-micro-casting",   "lumos-micro-foundry"},
  {"lumos-micro-casting",   "lumos-fine-antimony-casting"},
  {"lumos-ultrafine-parts", "lumos-antimony-filament-casting"},
}) do unlock(u[1], u[2]) end

-- ── Thermoelectric generator (full size, on Lumos) ───────────────────────────

do
  local tint = {r = 1.0, g = 0.75, b = 0.6}
  local furnace = data.raw["furnace"]["electric-furnace"]
  local animation = table.deepcopy(furnace.graphics_set.animation)
  tint_sprites(animation, tint)
  data:extend({
    {
      type = "electric-energy-interface",
      name = "thermoelectric-generator",
      icons = {{icon = ICONS .. "electric-furnace.png", icon_size = 64, tint = tint}},
      flags = {"placeable-neutral", "placeable-player", "player-creation"},
      minable = {mining_time = 0.3, result = "thermoelectric-generator"},
      max_health = 300,
      corpse = furnace.corpse,
      dying_explosion = furnace.dying_explosion,
      collision_box = {{-1.2, -1.2}, {1.2, 1.2}},
      selection_box = {{-1.5, -1.5}, {1.5, 1.5}},
      tile_buildability_rules = on_hot_ground(1.4),
      energy_source = {type = "electric", usage_priority = "primary-output",
                       buffer_capacity = "200kJ", input_flow_limit = "0W",
                       -- An overloaded grid empties the buffer; that is not a fault of the generator.
                       render_no_power_icon = false},
      energy_production = "1MW",
      energy_usage = "0W",
      gui_mode = "none",
      animation = animation,
    },
    item("thermoelectric-generator", "energy", "f[thermoelectric-generator]",
      ICONS .. "electric-furnace.png", tint, 20, "thermoelectric-generator"),
    recipe("thermoelectric-generator", "crafting", 5,
      {stack("antimony-plate", 10), stack("copper-plate", 20), stack("advanced-circuit", 5)}),
  })
end

-- ── Remote bodies ────────────────────────────────────────────────────────────

-- Lets them fly, and looks the part. Only that: no equipment, no protection. The runtime puts it
-- on when it is researched.
do
  local armor = table.deepcopy(data.raw["armor"]["mech-armor"])
  armor.name                     = "lumos-tiny-mech-armor"
  armor.icon                     = nil
  armor.icons                    = {{icon = SPACE_ICONS .. "mech-armor.png", icon_size = 64, tint = TINT[1]}}
  armor.localised_name           = nil
  armor.localised_description    = nil
  armor.equipment_grid           = nil
  armor.resistances              = {}  -- not nil: Maraxsis adds to it
  armor.inventory_size_bonus     = nil
  armor.factoriopedia_simulation = nil
  armor.hidden                   = true
  armor.auto_recycle             = false
  data:extend({armor})
  local corpse = data.raw["character-corpse"]["character-corpse"]
  corpse.armor_picture_mapping[armor.name] = corpse.armor_picture_mapping["mech-armor"]
end

for i, name in ipairs({"lumos-tiny-body", "lumos-nano-body"}) do
  local body = table.deepcopy(data.raw["character"]["character"])
  body.name                = name
  body.localised_name      = nil
  body.inventory_size      = 40
  body.running_speed       = body.running_speed * 1.4
  tint_sprites(body.animations, TINT[i])
  for _, animation in ipairs(body.animations) do
    for _, armor in ipairs(animation.armors or {}) do
      if armor == "mech-armor" then
        table.insert(animation.armors, "lumos-tiny-mech-armor")
        break
      end
    end
  end
  data:extend({body})
end

-- ── Entrances and exits ──────────────────────────────────────────────────────
-- The entrance holds the goods; the exit on the other side is a window onto the same slots. The
-- engine does the transfer, so goods passing through cost no script time. Script sets filters so
-- only small things fit (runtime/micro.lua) and swaps the broken exit for the working one
-- (runtime/exit.lua).

local ENTITY_ART = "__planet-lumos__/graphics/entity/"
-- Every pixel of the original pictures, and smooth when zoomed in or out.
local FINE = {"mipmap", "linear-minification", "linear-magnification", "not-compressed"}

local function warm_light(scale, shift)
  return {filename = "__core__/graphics/light-medium.png", width = 300, height = 300, scale = scale, shift = shift,
          tint = {r = 1, g = 0.89, b = 0.63, a = 0.8}, draw_as_light = true}
end

for _, crack in ipairs({
  {name = "lumos-crack",          art = "microverse-entrance"},
  {name = "lumos-hairline-crack", art = "nanoverse-entrance"},
}) do
  local function layer(file, glow)
    return {filename = ENTITY_ART .. file .. ".png", width = 896, height = 560, scale = 160 / 896, flags = FINE,
            draw_as_glow = glow}
  end
  data:extend({{
    type = "linked-container",
    name = crack.name,
    icon = "__planet-lumos__/graphics/icons/" .. crack.art .. ".png",
    flags = {"placeable-neutral", "not-rotatable", "not-blueprintable", "not-deconstructable"},
    hidden = true,
    max_health = 1000,
    -- Four by two tiles. The picture is five wide and its corners are flat, so they overhang.
    collision_box = {{-1.8, -0.8}, {1.8, 0.8}},
    selection_box = {{-2.2, -1.2}, {2.2, 1.2}},
    inventory_size = 30,
    inventory_type = "with_filters_and_bar",
    gui_mode = "none",
    map_color = {r = 0.3, g = 0.9, b = 1.0},
    -- The windows and crystals stay bright in the dark, and the windows light the rock.
    picture = {layers = {layer(crack.art), layer(crack.art .. "-glow", true), warm_light(0.9)}},
  }})
end

-- An exit: a wall of rock with a door in it, seen from the inside.
local function exit(name, art, change)
  local function layer(file, glow)
    return {filename = ENTITY_ART .. file .. ".png", width = 640, height = 640, scale = 0.25, shift = {0, -1.4},
            flags = FINE, draw_as_glow = glow, tint = not glow and {0.68, 0.66, 0.66} or nil}  -- as dark as the cave
  end
  local e = {
    name = name,
    icon = "__planet-lumos__/graphics/icons/" .. art .. ".png",
    flags = {"placeable-neutral", "not-rotatable", "not-blueprintable", "not-deconstructable", "not-in-made-in"},
    hidden = true,
    max_health = 1000,
    collision_box = {{-1.8, -0.8}, {1.8, 0.8}},
    selection_box = {{-2.2, -3.6}, {2.2, 1}},
    map_color = {r = 0.3, g = 0.9, b = 1.0},
  }
  change(e, layer)
  data:extend({e})
end

for name, art in pairs({["lumos-microverse-exit"] = "microverse", ["lumos-nanoverse-exit"] = "nanoverse"}) do
  exit(name, art .. "-exit", function(e, layer)
    e.type    = "proxy-container"
    e.icon    = "__planet-lumos__/graphics/icons/" .. art .. "-entrance.png"
    e.picture = {layers = {layer(art .. "-exit"), layer(art .. "-exit-glow", true), warm_light(0.9, {0, 0.6})}}
  end)
end

-- Out of order until it is repaired. The site is an assembling machine that turns materials into
-- progress; runtime/exit.lua counts how often it has run.
exit("lumos-microverse-exit-broken", "microverse-exit-broken", function(e, layer)
  e.type                = "assembling-machine"
  e.crafting_categories = {"lumos-hoist"}
  e.fixed_recipe        = "lumos-hoist-repair"
  e.crafting_speed      = 3
  e.allowed_effects     = {"speed", "consumption", "pollution"}  -- beacons help
  e.energy_usage        = "100W"
  e.energy_source       = {type = "electric", usage_priority = "secondary-input"}
  e.graphics_set        = {animation = layer("microverse-exit-broken")}
end)
data:extend({{
  type = "recipe", name = "lumos-hoist-repair", enabled = true, hidden = true, hide_from_player_crafting = true,
  icon = SPACE_ICONS .. "fulgoran-ruin-medium.png", icon_size = 64, subgroup = "lumos-parts",
  categories = {"lumos-hoist"}, energy_required = 6, auto_recycle = false,
  -- Everything here can be found or made before anything can be sent down.
  ingredients = {stack("iron-gear-wheel", 4), stack("copper-cable", 6), stack("lumos-fine-antimony", 3)},
  results = {},
}})

-- ── Giant scenery ────────────────────────────────────────────────────────────
-- Ordinary things, enlarged. Too heavy for a tiny body to move, so factories go around them.

-- text: locale key for name and description, for things that share one.
local function giant(name, icon, graphics, half_w, half_h, text)
  local e = {
    type = "simple-entity",
    name = name,
    icon = icon,
    flags = {"placeable-neutral", "placeable-off-grid", "not-on-map"},
    hidden = true,
    max_health = 10000,
    collision_box = {{-half_w, -half_h}, {half_w, half_h}},
    selection_box = {{-half_w, -half_h}, {half_w, half_h}},
    render_layer = "object",
    localised_name = text and {"entity-name." .. text},
    localised_description = text and {"entity-description." .. text},
  }
  for k, v in pairs(graphics) do e[k] = v end
  data:extend({e})
end

local function scaled(source, factor, tint)
  local copy = table.deepcopy(source)
  scale_sprites(copy, factor)
  if tint then tint_sprites(copy, tint) end
  return copy
end

local rocks = data.raw["simple-entity"]
giant("lumos-giant-pebble", SPACE_ICONS .. "huge-volcanic-rock.png",
  {pictures = scaled(rocks["huge-volcanic-rock"].pictures, 2.5)}, 3.6, 2.6)
giant("lumos-giant-crystal", SPACE_ICONS .. "lithium-iceberg-big.png",
  {pictures = scaled(rocks["lithium-iceberg-big"].pictures, 2, {r = 0.6, g = 0.75, b = 1.0})}, 2.4, 1.6)
giant("lumos-giant-shard", SPACE_ICONS .. "lithium-iceberg-huge.png",
  {pictures = scaled(rocks["lithium-iceberg-huge"].pictures, 2, {r = 0.9, g = 0.6, b = 1.0})}, 3.6, 2.4)

-- ── What the Minish Fulgorans left (see docs/art_direction.md) ───────────────
-- All of it reuses Space Age's Fulgoran ruins; numbers are picture indexes in those prototypes.

local RUIN_ICONS = SPACE_ICONS .. "fulgoran-ruin-"
local function ruin_picture(size, index) return rocks["fulgoran-ruin-" .. size].pictures[index] end

-- Pieces of their ship lie around the landing site. The same pieces, seen from inside the
-- crack, are the size of a house.
local FRAGMENTS = {
  {size = "small", index = 1}, {size = "small", index = 2}, {size = "small", index = 9},
  {size = "small", index = 26}, {size = "medium", index = 1}, {size = "medium", index = 2},
}
local fragment_pictures = {}
for i, f in ipairs(FRAGMENTS) do
  local picture = ruin_picture(f.size, f.index)
  fragment_pictures[i] = table.deepcopy(picture)
  giant("lumos-giant-scrap-" .. i, RUIN_ICONS .. f.size .. ".png",
    {picture = scaled(picture, f.size == "small" and 3.5 or 2.4), minable = {mining_time = 2, results = {
      stack("iron-plate", 60), stack("copper-plate", 40), stack("steel-plate", 5)}}}, 2.8, 2.4, "lumos-giant-fragment")
end

local function wreck(name, icon, pictures, half_w, half_h, results)
  giant(name, icon, {
    pictures = pictures, flags = {"placeable-neutral", "placeable-off-grid"},
    minable = {mining_time = 1, results = results},
  }, half_w, half_h)
end
wreck("lumos-ship-wreck", RUIN_ICONS .. "huge.png", {scaled(ruin_picture("huge", 7), 0.8)}, 2.2, 1.8,
  {stack("steel-plate", 20), stack("copper-cable", 40)})
wreck("lumos-ship-fragment", RUIN_ICONS .. "small.png", fragment_pictures, 0.8, 0.7,
  {stack("steel-plate", 2), stack("copper-cable", 4)})

-- Their buildings, inside the cracks at normal sprite size: far too small for anyone else.
-- runtime/micro.lua places them and puts lights in their windows.
-- loot: gears, copper cable, concrete and processing units. A recycler takes 40 gears, 20 concrete
-- and 6 processing units, which is the hall and one or two others.
for _, r in ipairs({
  {name = "hall",    size = "vault",    index = {1},             half = {6.88, 4},    loot = {40, 60, 40, 10}},
  {name = "domes",   size = "colossal", index = {2},             half = {3.47, 2.66}, loot = {25, 40, 30, 6}},
  {name = "tower",   size = "huge",     index = {8},             half = {2.78, 2.33}, loot = {15, 30, 15, 4}},
  {name = "ring",    size = "huge",     index = {2},             half = {2.78, 2.33}, loot = {15, 30, 15, 4}},
  {name = "house",   size = "big",      index = {6},             half = {1.77, 1.49}, loot = {8, 15, 8, 2}},
  {name = "doorway", size = "big",      index = {7},             half = {1.77, 1.49}, loot = {4, 5, 8, 0}},
  {name = "arch",    size = "big",      index = {1},             half = {1.77, 1.49}, loot = {4, 5, 8, 0}},
  {name = "wall",    size = "small",    index = {5, 13, 21, 24}, half = {0.77, 0.68}, loot = {1, 0, 3, 0}},
}) do
  local pictures = {}
  for i, index in ipairs(r.index) do pictures[i] = table.deepcopy(ruin_picture(r.size, index)) end
  local results = {}
  for i, name in ipairs({"iron-gear-wheel", "copper-cable", "concrete", "processing-unit"}) do
    if r.loot[i] > 0 then results[#results + 1] = stack(name, r.loot[i]) end
  end
  giant("lumos-ruin-" .. r.name, RUIN_ICONS .. r.size .. ".png",
    {pictures = pictures, minable = {mining_time = r.half[1] > 2 and 3 or 1, results = results}},
    r.half[1], r.half[2], "lumos-ruin")
end

-- Things to find in the first crack. Taking the hoist teaches how to repair one.
giant("lumos-old-hoist", RUIN_ICONS .. "medium.png",
  {picture = table.deepcopy(ruin_picture("medium", 1)),
   minable = {mining_time = 1, results = {stack("iron-gear-wheel", 10), stack("copper-cable", 20)}}}, 1.2, 0.86)

-- ── Terrain inside a crack ───────────────────────────────────────────────────
-- A closed, winding passage through the origin, with a chamber at the entrance and one near
-- each end. Expressions are named <prefix>_center, _mask, _heat and _ore; runtime/micro.lua
-- reads _center to keep scenery off the middle of the passage.

local function crack_terrain(o)
  local p, seed = o.prefix, o.seed
  local function drift(x)
    return string.format("multioctave_noise{x=%s, y=0, seed0=map_seed, seed1=%d, octaves=3," ..
      " persistence=0.5, input_scale=%f, output_scale=%d}", x, seed, o.freq, o.drift)
  end
  local function disc(cx, cy, radius)
    return string.format("(%g - sqrt((x - (%d))^2 + (y - (%d) - (%s - %s))^2))",
      radius, cx, cy, drift(tostring(cx)), drift("0"))
  end
  local function rough(offset, freq, amount)
    return string.format("basis_noise{x=x, y=y, seed0=map_seed, seed1=%d, input_scale=%f, output_scale=%f}",
      seed + offset, freq, amount)
  end
  local c = o.chamber_x
  data:extend({
    {type = "noise-expression", name = p .. "_center", expression = drift("x") .. " - " .. drift("0")},
    {
      type = "noise-expression", name = p .. "_mask",
      expression = string.format(
        "max(min(max(6, 11 + basis_noise{x=x, y=0, seed0=map_seed, seed1=%d, input_scale=0.05, output_scale=5})" ..
        " - abs(y - %s_center), %d - abs(x)), %s, %s, %s) + %s",
        seed + 1, p, o.half_length, disc(0, 0, 24), disc(c, 0, 30), disc(-c, 0, 30), rough(2, 0.12, 3)),
    },
    {
      -- One hot spot by the entrance, one in each far chamber, and a few along the way.
      type = "noise-expression", name = p .. "_heat",
      expression = string.format("max(%s, %s, %s, if(distance < 30, -9, %s - 7.5)) + %s",
        disc(-10, 9, 5), disc(c - 12, 12, 6), disc(-c + 12, 12, 6), rough(3, 0.06, 11), rough(4, 0.2, 1)),
    },
    {
      type = "noise-expression", name = p .. "_ore",
      expression = string.format("if(%s_mask > 2, if(%s_heat < 0, max(%s, %s, %s), -1), -1)",
        p, p, disc(o.near_ore_x, 0, 8), disc(c + 8, -4, 13), disc(-c - 8, -4, 13)),
    },
  })

  local function tile(base, name, probability)
    local t = table.deepcopy(data.raw["tile"][base])
    t.name                 = name
    t.localised_name       = nil
    t.sprite_usage_surface = nil
    t.autoplace            = {probability_expression = probability}
    return t
  end
  local floor = tile(o.floor, o.floor_name, "if(" .. p .. "_mask > 0, 2, -10)")
  local hot   = tile("volcanic-cracks-hot", o.hot_name,
    "if(" .. p .. "_mask > 1, if(" .. p .. "_heat > 0, 3, -10), -10)")
  hot.collision_mask         = {layers = {ground_tile = true, lumos_hot_ground = true}}
  hot.walking_speed_modifier = 1

  local ore = table.deepcopy(data.raw["resource"][o.ore_base])
  ore.name                  = o.ore
  ore.localised_name        = nil
  ore.localised_description = nil
  ore.category              = "basic-solid"
  ore.map_color             = o.ore_color
  ore.minable               = {mining_time = 1, result = o.ore}
  ore.autoplace             = {
    order = "b", probability_expression = p .. "_ore", richness_expression = "2000 + 40 * abs(x)",
  }
  data:extend({floor, hot, ore})
end

crack_terrain({
  prefix = "lumos_crack", seed = 9107, freq = 0.012, drift = 45,
  half_length = 150, chamber_x = 110, near_ore_x = 38,
  floor = "volcanic-folds", floor_name = "lumos-crack-ground", hot_name = "lumos-crack-hot-ground",
  ore = "lumos-stibnite-grain", ore_base = "tungsten-ore", ore_color = {r = 0.55, g = 0.55, b = 0.6},
})
crack_terrain({
  prefix = "lumos_hairline", seed = 9307, freq = 0.02, drift = 40,
  half_length = 110, chamber_x = 80, near_ore_x = 34,
  floor = "volcanic-smooth-stone", floor_name = "lumos-hairline-ground", hot_name = "lumos-hairline-hot-ground",
  ore = "lumos-antimony-crystal", ore_base = "calcite", ore_color = {r = 0.8, g = 0.6, b = 1.0},
})
