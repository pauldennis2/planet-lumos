-- "Smaller Hands" prototype: the inside of a crack, seen at the scale of a tiny remote body.
--
-- Micro things exist only inside the crack (surface property "lumos-micro"). What comes out
-- is the precision part, which compact (exportable) machines are built from.

local TINT = {r = 0.55, g = 0.85, b = 1.0, a = 1.0}

data:extend({
  {type = "surface-property", name = "lumos-micro", default_value = 0},
  {type = "recipe-category", name = "lumos-micro-press"},
  -- The tiny body cannot handcraft; nothing uses this category.
  {type = "recipe-category", name = "lumos-micro-none"},
  {type = "item-subgroup", name = "lumos-micro", group = "production", order = "z[lumos-micro]"},
})

-- ── Helpers ──────────────────────────────────────────────────────────────────

-- Walks a graphics table and applies fn to every sprite (any table with an image file).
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

local function micro_item(name, icon, order, stack_size, place_result)
  return {
    type = "item", name = name,
    icons = {{icon = icon, icon_size = 64, tint = TINT}},
    subgroup = "lumos-micro", order = order, stack_size = stack_size,
    place_result = place_result,
  }
end

local function micro_copy(kind, base_name, name)
  local e = table.deepcopy(data.raw[kind][base_name])
  e.name                   = name
  e.icon                   = nil
  e.localised_name         = nil
  e.localised_description  = nil
  e.minable                = {mining_time = 0.2, result = name}
  e.next_upgrade           = nil
  e.fast_replaceable_group = nil
  e.surface_conditions     = {{property = "lumos-micro", min = 1}}
  return e
end

-- ── Micro machines ───────────────────────────────────────────────────────────

local ICONS = "__base__/graphics/icons/"
local machines = {
  {kind = "mining-drill",       base = "electric-mining-drill",     name = "lumos-micro-drill",
   icon = ICONS .. "electric-mining-drill.png", stack = 20,
   ingredients = {{type = "item", name = "electric-mining-drill", amount = 1},
                  {type = "item", name = "antimony-plate", amount = 2}}},
  {kind = "assembling-machine", base = "assembling-machine-2",      name = "lumos-micro-press",
   icon = ICONS .. "assembling-machine-2.png", stack = 20,
   ingredients = {{type = "item", name = "assembling-machine-2", amount = 1},
                  {type = "item", name = "antimony-plate", amount = 4}}},
  {kind = "electric-energy-interface", base = "electric-energy-interface", name = "lumos-micro-thermocouple",
   icon = ICONS .. "accumulator.png", stack = 20,
   ingredients = {{type = "item", name = "copper-plate", amount = 10},
                  {type = "item", name = "antimony-plate", amount = 5}}},
  {kind = "inserter",           base = "inserter",                  name = "lumos-micro-inserter",
   icon = ICONS .. "inserter.png", stack = 50,
   ingredients = {{type = "item", name = "inserter", amount = 1}}},
  {kind = "transport-belt",     base = "transport-belt",            name = "lumos-micro-belt",
   icon = ICONS .. "transport-belt.png", stack = 100, count = 10,
   ingredients = {{type = "item", name = "transport-belt", amount = 1}}},
  {kind = "electric-pole",      base = "medium-electric-pole",      name = "lumos-micro-pole",
   icon = ICONS .. "medium-electric-pole.png", stack = 50, count = 5,
   ingredients = {{type = "item", name = "medium-electric-pole", amount = 1}}},
}

local unlocks = data.raw["technology"]["miniaturization-1"].effects

for i, m in ipairs(machines) do
  local e = micro_copy(m.kind, m.base, m.name)
  e.icons  = {{icon = m.icon, icon_size = 64, tint = TINT}}
  e.hidden = nil

  if m.kind == "mining-drill" then
    e.resource_categories = {"basic-solid"}
  elseif m.kind == "assembling-machine" then
    e.crafting_categories = {"lumos-micro-press"}
    e.crafting_speed      = 1
    e.fluid_boxes         = nil
    e.fluid_boxes_off_when_no_fluid_recipe = nil
  elseif m.kind == "electric-energy-interface" then
    e.gui_mode          = "none"
    e.energy_production = "500kW"
    e.energy_source     = {type = "electric", buffer_capacity = "50kJ",
                           usage_priority = "primary-output", input_flow_limit = "0W"}
  elseif m.kind == "transport-belt" then
    e.related_underground_belt = nil
  end

  -- Only the visible sprites, not icons, sounds or circuit connectors.
  for _, key in ipairs({"graphics_set", "wet_mining_graphics_set", "picture", "pictures",
                        "platform_picture", "hand_base_picture", "hand_open_picture",
                        "hand_closed_picture", "belt_animation_set"}) do
    if e[key] then tint_sprites(e[key], TINT) end
  end

  data:extend({
    e,
    micro_item(m.name, m.icon, "a-" .. i, m.stack, m.name),
    {
      type = "recipe", name = m.name, enabled = false, energy_required = 1,
      ingredients = m.ingredients,
      results = {{type = "item", name = m.name, amount = m.count or 1}},
    },
  })
  table.insert(unlocks, {type = "unlock-recipe", recipe = m.name})
end

-- ── Micro materials ──────────────────────────────────────────────────────────

data:extend({
  micro_item("lumos-stibnite-grain", "__space-age__/graphics/icons/tungsten-ore.png", "b-1", 50),
  micro_item("lumos-fine-antimony", ICONS .. "iron-stick.png", "b-2", 100),
  micro_item("lumos-precision-part", ICONS .. "iron-gear-wheel.png", "b-3", 50),
  micro_item("lumos-tiny-body", "__core__/graphics/icons/entity/character.png", "c-1", 1),
  {
    type = "recipe", name = "lumos-fine-antimony", enabled = false, energy_required = 2,
    categories = {"lumos-micro-press"},
    ingredients = {{type = "item", name = "lumos-stibnite-grain", amount = 2}},
    results = {{type = "item", name = "lumos-fine-antimony", amount = 1}},
  },
  -- Lumoplate comes from the big world, so the crack needs supplies as well as sending goods out.
  {
    type = "recipe", name = "lumos-precision-part", enabled = false, energy_required = 5,
    categories = {"lumos-micro-press"},
    ingredients = {{type = "item", name = "lumos-fine-antimony", amount = 2},
                   {type = "item", name = "lumoplate", amount = 1}},
    results = {{type = "item", name = "lumos-precision-part", amount = 1}},
  },
  {
    type = "recipe", name = "lumos-tiny-body", enabled = false, energy_required = 5,
    ingredients = {{type = "item", name = "antimony-plate", amount = 10},
                   {type = "item", name = "processing-unit", amount = 5},
                   {type = "item", name = "electric-engine-unit", amount = 2}},
    results = {{type = "item", name = "lumos-tiny-body", amount = 1}},
  },
})
for _, name in ipairs({"lumos-tiny-body", "lumos-fine-antimony", "lumos-precision-part"}) do
  table.insert(unlocks, {type = "unlock-recipe", recipe = name})
end

-- The payoff: compact foundries are packed with precision parts.
data.raw["recipe"]["foundry-mini1"].ingredients = {
  {type = "item", name = "foundry", amount = 1},
  {type = "item", name = "lumos-precision-part", amount = 10},
}

-- ── The tiny body ────────────────────────────────────────────────────────────

local body = table.deepcopy(data.raw["character"]["character"])
body.name                = "lumos-tiny-body"
body.localised_name      = nil
body.crafting_categories = {"lumos-micro-none"}
body.inventory_size      = 40
tint_sprites(body.animations, {r = 0.45, g = 0.8, b = 1.0, a = 1.0})
data:extend({body})

-- ── The crack ────────────────────────────────────────────────────────────────
-- One linked container on each side, sharing an inventory. The engine does the transfer, so
-- goods passing through cost no script time. Script sets filters so only small things fit.

data:extend({{
  type = "linked-container",
  name = "lumos-crack",
  icon = "__base__/graphics/icons/linked-chest-icon.png",
  flags = {"placeable-neutral", "not-rotatable", "not-blueprintable", "not-deconstructable"},
  hidden = true,
  max_health = 1000,
  collision_box = {{-0.8, -0.8}, {0.8, 0.8}},
  selection_box = {{-1, -1}, {1, 1}},
  inventory_size = 20,
  inventory_type = "with_filters_and_bar",
  gui_mode = "none",
  map_color = {r = 0.3, g = 0.9, b = 1.0},
  picture = {layers = {
    {
      filename = "__space-age__/graphics/decorative/vulcanus-cracks/vulcanus-cracks-hot-huge-01.png",
      width = 256, height = 256, scale = 0.6, tint = {r = 0.5, g = 0.9, b = 1.0},
    },
    {
      filename = "__base__/graphics/entity/linked-chest/linked-chest.png",
      width = 66, height = 74, scale = 0.9, tint = TINT,
    },
  }},
}})

-- ── Giant scenery ────────────────────────────────────────────────────────────
-- Ordinary things, enlarged. Too heavy for a tiny body to move, so factories go around them.

local function giant(name, pictures, half_w, half_h)
  data:extend({{
    type = "simple-entity",
    name = name,
    icon = "__space-age__/graphics/icons/huge-volcanic-rock.png",
    flags = {"placeable-neutral", "placeable-off-grid", "not-on-map"},
    hidden = true,
    max_health = 10000,
    collision_box = {{-half_w, -half_h}, {half_w, half_h}},
    selection_box = {{-half_w, -half_h}, {half_w, half_h}},
    render_layer = "object",
    pictures = pictures,
  }})
end

local pebble = table.deepcopy(data.raw["simple-entity"]["huge-volcanic-rock"].pictures)
scale_sprites(pebble, 2.5)
giant("lumos-giant-pebble", pebble, 3.6, 2.6)

local crystal = table.deepcopy(data.raw["simple-entity"]["lithium-iceberg-big"].pictures)
scale_sprites(crystal, 2)
tint_sprites(crystal, {r = 0.6, g = 0.75, b = 1.0, a = 1.0})
giant("lumos-giant-crystal", crystal, 2.4, 1.6)

for name, icon in pairs({["lumos-giant-gear"] = "iron-gear-wheel", ["lumos-giant-cable"] = "copper-cable"}) do
  giant(name, {{filename = ICONS .. icon .. ".png", size = 64, scale = 4}}, 3.2, 3.2)
end

-- ── Terrain inside the crack ─────────────────────────────────────────────────
-- A closed, winding passage through the origin, about 300 tiles long, with a chamber at the
-- entrance and one near each end.

local function center(x)
  return "multioctave_noise{x=" .. x .. ", y=0, seed0=map_seed, seed1=9107, octaves=3," ..
         " persistence=0.5, input_scale=0.012, output_scale=45}"
end
local CENTER_Y = "(" .. center("x") .. " - " .. center("0") .. ")"
local function chamber(cx, radius)
  return string.format("%d - sqrt((x - (%d))^2 + (y - (%s - %s))^2)",
    radius, cx, center(tostring(cx)), center("0"))
end

data:extend({
  -- Also read by runtime/micro.lua, to keep giant scenery off the middle of the passage.
  {type = "noise-expression", name = "lumos_crack_center", expression = CENTER_Y},
  {
    type = "noise-expression",
    name = "lumos_crack_mask",
    expression = "max(min(max(6, 11 + basis_noise{x=x, y=0, seed0=map_seed, seed1=9108, input_scale=0.05, output_scale=5})" ..
      " - abs(y - lumos_crack_center), 150 - abs(x)), " ..
      chamber(0, 24) .. ", " .. chamber(110, 30) .. ", " .. chamber(-110, 30) .. ")" ..
      " + basis_noise{x=x, y=y, seed0=map_seed, seed1=9109, input_scale=0.12, output_scale=3}",
  },
  {
    -- One vein close to the entrance, a richer one in each far chamber.
    type = "noise-expression",
    name = "lumos_grain_probability",
    expression = "if(lumos_crack_mask > 2, max(" .. chamber(38, 8) .. ", " ..
      chamber(118, 13) .. ", " .. chamber(-118, 13) .. "), -1)",
  },
})

local ground = table.deepcopy(data.raw["tile"]["volcanic-folds"])
ground.name                 = "lumos-crack-ground"
ground.localised_name       = nil
ground.sprite_usage_surface = nil
ground.autoplace            = {probability_expression = "lumos_crack_mask"}

local wall = table.deepcopy(data.raw["tile"]["out-of-map"])
wall.name           = "lumos-crack-wall"
wall.localised_name = nil
wall.autoplace      = {probability_expression = "0"}

local grain = table.deepcopy(data.raw["resource"]["stibnite"])
grain.name      = "lumos-stibnite-grain"
grain.minable   = {mining_time = 1, result = "lumos-stibnite-grain"}
grain.autoplace = {
  order = "b",
  probability_expression = "lumos_grain_probability",
  richness_expression    = "2000 + 40 * abs(x)",
}

data:extend({ground, wall, grain})
