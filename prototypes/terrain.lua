-- Lumos terrain: lava tubes. When a lava flow drains it leaves a long, dark tunnel, so the
-- map is one endless main tube with a web of side tunnels, solid rock in between, and a
-- landing chamber under a collapsed piece of roof (the skylight).
--
-- Every *_mask expression is positive inside open cave and grows toward the middle of it.
-- lumos_heat is positive in lava and slightly negative on the hot ground around it.

data:extend({{type = "collision-layer", name = "lumos_hot_ground"}})

-- Drift of the main tube, shifted so that it always passes through the origin.
local function drift(x)
  return "multioctave_noise{x=" .. x .. ", y=0, seed0=map_seed, seed1=7294, octaves=3," ..
         " persistence=0.6, input_scale=0.004, output_scale=70}"
end

-- A disc relative to the main tube's centerline: positive inside, 0 at its edge.
local function disc(cx, cy, radius)
  return string.format("(%g - sqrt((x - (%g))^2 + (y - (%g) - lumos_tube_center_at_%s)^2))",
    radius, cx, cy, tostring(cx):gsub("%-", "m"))
end

local DISC_X = {-40, -22, 18, 30, 42}
for _, x in ipairs(DISC_X) do
  data:extend({{type = "noise-expression",
    name = "lumos_tube_center_at_" .. tostring(x):gsub("%-", "m"),
    expression = drift(tostring(x)) .. " - " .. drift("0")}})
end

data:extend({
  {type = "noise-expression", name = "lumos_tube_center", expression = drift("x") .. " - " .. drift("0")},
  {
    type = "noise-expression",
    name = "lumos_cave_mask",
    expression =
      "max(" ..
      -- main tube
      "20 + basis_noise{x=x, y=0, seed0=map_seed, seed1=4421, input_scale=0.012, output_scale=6} - abs(y - lumos_tube_center)," ..
      -- side tunnels: the zero lines of a 2D noise field form long winding loops
      "9 - abs(basis_noise{x=x, y=y, seed0=map_seed, seed1=4422, input_scale=0.008, output_scale=70})," ..
      -- landing chamber
      "65 - distance)" ..
      -- ragged walls
      " + basis_noise{x=x, y=y, seed0=map_seed, seed1=4423, input_scale=0.09, output_scale=3}",
  },
  {
    type = "noise-expression",
    name = "lumos_heat",
    expression =
      -- The outer min keeps lava off the middle of the main tube, so it can never be dammed.
      "min(abs(y - lumos_tube_center) - 6, max(" ..
      -- the lava lake in the landing chamber
      disc(-40, 20, 13) .. "," ..
      -- what is left of the flow: a stream along one side of the main tube, with gaps
      "if(distance < 90, -20," ..
      "  min(3.5 - abs(y - lumos_tube_center - 11)," ..
      "      basis_noise{x=x, y=0, seed0=map_seed, seed1=4431, input_scale=0.015, output_scale=30} + 2))," ..
      -- scattered pools
      "if(distance < 90, -20, basis_noise{x=x, y=y, seed0=map_seed, seed1=4432, input_scale=0.03, output_scale=16} - 11)))" ..
      " + basis_noise{x=x, y=y, seed0=map_seed, seed1=4433, input_scale=0.15, output_scale=1.5}",
  },
})

-- ── Resources ────────────────────────────────────────────────────────────────

-- Light vents: about one per 80×80 region, placed where the cave is widest, plus one that
-- is always close to the landing site.
local vent_spots =
  "spot_noise{x=x, y=y, seed0=map_seed, seed1=5519, region_size=80, candidate_spot_count=24," ..
  " suggested_minimum_candidate_point_spacing=12, skip_span=1, skip_offset=0, density_expression=1," ..
  " spot_quantity_expression=1, spot_radius_expression=1.5," ..
  " spot_favorability_expression=lumos_cave_mask, hard_region_target_quantity=0," ..
  " basement_value=-1, maximum_spot_basement_radius=2}"

-- Ore patches: a small one at the landing site, and further out one per region. Each region's
-- spot goes where the cave is widest, picked from many candidates.
local function ore_patches(o)
  local spots = string.format(
    "spot_noise{x=x, y=y, seed0=map_seed, seed1=%d, region_size=%d, candidate_spot_count=32," ..
    " suggested_minimum_candidate_point_spacing=%d, skip_span=1, skip_offset=0, density_expression=%f," ..
    " spot_quantity_expression=1, spot_radius_expression=%d, spot_favorability_expression=lumos_cave_mask," ..
    " hard_region_target_quantity=1, basement_value=-1, maximum_spot_basement_radius=%d}",
    o.seed, o.region, o.region / 8, 1 / (o.region * o.region), o.radius, o.radius * 2)
  return string.format(
    "if(lumos_cave_mask > 2, if(lumos_heat < -5, max(%s, if(distance > %d, if(%s > 0, 1, -1), -1)), -1), -1)",
    o.starter, o.from, spots)
end

data:extend({
  {
    type = "noise-expression",
    name = "lumos_lumite_probability",
    expression = ore_patches({starter = disc(-22, -30, 7), from = 150, seed = 6120, region = 192, radius = 8}),
  },
  {
    -- Turns lava into iron and copper, so basic metals can be made on site.
    type = "noise-expression",
    name = "lumos_calcite_probability",
    expression = ore_patches({starter = disc(30, 38, 5), from = 200, seed = 6121, region = 224, radius = 7}),
  },
  {
    type = "noise-expression",
    name = "lumos_calcite_richness",
    expression = "if(distance < 200, 1000, 4000 + distance * 10)",
  },
  {
    type = "noise-expression",
    name = "lumos_lumite_richness",
    expression = "if(distance < 150, 800, 3000 + distance * 10)",
  },
  {
    type = "noise-expression",
    name = "lumos_light_vent_probability",
    expression = "if(lumos_cave_mask > 3, if(lumos_heat < -5, max(" ..
      disc(18, -34, 1.5) .. ", if(distance > 80, " .. vent_spots .. ", -1)), -1), -1)",
  },
  {
    type = "noise-expression",
    name = "lumos_light_vent_richness",
    expression = "300000 + distance * 5000",
  },
  {
    type = "noise-expression",
    name = "lumos_stibnite_probability",
    expression = ore_patches({starter = disc(42, 12, 6), from = 300, seed = 8833, region = 256, radius = 10}),
  },
  {
    type = "noise-expression",
    name = "lumos_stibnite_richness",
    expression = "if(distance < 300, 1500, 8000 + distance * 20)",
  },
})

-- ── Tiles ────────────────────────────────────────────────────────────────────
-- The tile with the highest probability wins: rock 1, ground 2, hot ground 3, lava 4.

local function cave_tile(base, name, probability)
  local tile = table.deepcopy(data.raw["tile"][base])
  tile.name                 = name
  tile.localised_name       = nil
  tile.sprite_usage_surface = nil  -- allow rendering outside the tile's home planet
  tile.autoplace            = {probability_expression = probability}
  return tile
end

local rock   = cave_tile("out-of-map", "lumos-rock", "1")
local ground = cave_tile("volcanic-soil-dark", "lumos-ground", "if(lumos_cave_mask > 0, 2, -10)")
-- The default mask of flying characters collides only with trigger_target, so without it mech
-- armor could fly through solid rock.
rock.collision_mask.layers.trigger_target = true
rock.collision_mask.layers.rail           = true
local hot    = cave_tile("volcanic-cracks-hot", "lumos-hot-ground",
  "if(lumos_cave_mask > 0, if(lumos_heat > -5, 3, -10), -10)")
hot.collision_mask         = {layers = {ground_tile = true, lumos_hot_ground = true}}
hot.walking_speed_modifier = 1
local lava   = cave_tile("lava", "lumos-lava",
  "if(lumos_cave_mask > 2, if(lumos_heat > 0, 4, -10), -10)")

lava.fluid = "lumos-lava"  -- prototypes/lava.lua

data:extend({rock, ground, hot, lava})

-- ── Small rubble on the cave floor ───────────────────────────────────────────

for i, base in ipairs({"small-volcanic-rock", "tiny-volcanic-rock", "tiny-rock-cluster"}) do
  local deco = table.deepcopy(data.raw["optimized-decorative"][base])
  deco.name = "lumos-" .. base
  deco.autoplace = {
    order = "z-" .. i,
    probability_expression = string.format(
      "if(lumos_cave_mask > 0.5, 0.04 + 0.12 * (lumos_cave_mask < 5)" ..
      " + basis_noise{x=x, y=y, seed0=map_seed, seed1=%d, input_scale=0.1, output_scale=0.06}, -1)", 7000 + i),
  }
  data:extend({deco})
end
