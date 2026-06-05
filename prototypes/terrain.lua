local avg_w  = settings.startup["lumos-average-width"].value
local snek_n = settings.startup["lumos-snek-number"].value

-- How far the snake centerline drifts from the x-axis (tiles).
-- At snek=1: gentle drift. At snek=10: wild amplitude.
local amplitude   = avg_w * snek_n * 0.5

-- How quickly the path turns. snek^0.8 keeps low values gentle, high values tight.
local path_freq   = (snek_n ^ 0.8) / 2000

-- Half-width base and variation. Floor of 2.5 → minimum 5-tile width.
local half_w_base = avg_w / 2
local half_w_var  = half_w_base * 0.3

-- Width modulation frequency: slower than the path so width feels independent.
local width_freq  = 0.003

-- Spawn bulge: widens the snake around x=0,y=0 so the landing area feels like
-- the inside of a stomach. Linear falloff from bulge_r tiles out.
local bulge_r        = 150
local bulge_extra_hw = avg_w * 1.5          -- extra half-width right at spawn
local bulge_scale    = bulge_extra_hw / bulge_r

-- Snake mask: positive = inside the snake, negative = outside.
-- center_y  : multioctave noise sampled along x only (y=0) → the wandering centerline
-- half_width: slowly varying half-width, floored at 2.5 tiles (5 tile minimum width),
--             plus a spawn bulge that fades to zero at bulge_r tiles from origin.
data:extend({
  {
    type = "noise-expression",
    name = "lumos_snake_mask",
    expression = string.format(
      "max(2.5, %f + basis_noise{x=x, y=0, seed0=map_seed, seed1=4421, input_scale=%f, output_scale=%f}" ..
      " + max(0, %f - sqrt(x*x+y*y)) * %f)" ..
      " - abs(y - multioctave_noise{x=x, y=0, seed0=map_seed, seed1=7294, octaves=3, persistence=0.6, input_scale=%f, output_scale=%f})",
      half_w_base,
      width_freq, half_w_var,
      bulge_r, bulge_scale,
      path_freq, amplitude
    ),
  },
})

-- Lumite ore: 2-tile strip along both edges of the snake.
-- lumos_snake_mask is 0 at the edge, positive inside, negative outside.
-- if(mask > 0, 2 - mask, -1) is positive only when 0 < mask < 2.
data:extend({
  {
    type = "noise-expression",
    name = "lumos_lumite_probability",
    expression = "if(lumos_snake_mask, 2 - lumos_snake_mask, -1)",
  },
  {
    type = "noise-expression",
    name = "lumos_lumite_richness",
    expression = "max(3000, 3000 + distance * 100)",
  },
})

-- Light vent: sparse isolated deposits. Two independent spot_noise layers:
-- layer A (seed 5519) is always active — 1 spot per 80×80 region everywhere.
-- layer B (seed 6630) activates only beyond the 150-tile starting bulge — adds a
-- second independent spot per region, doubling density outside the starting area.
-- max() of both means a vent spawns wherever either layer has a spot.
-- Tune region_size on both layers together to adjust overall density.
local light_vent_spot = function(seed)
  return
    "spot_noise{" ..
    "  x=x, y=y, seed0=map_seed, seed1=" .. seed .. "," ..
    "  region_size=80," ..
    "  candidate_spot_count=1," ..
    "  suggested_minimum_candidate_point_spacing=70," ..
    "  skip_span=1, skip_offset=0," ..
    "  density_expression=1," ..
    "  spot_quantity_expression=1," ..
    "  spot_radius_expression=1.5," ..
    "  spot_favorability_expression=1," ..
    "  hard_region_target_quantity=0," ..
    "  basement_value=-1," ..
    "  maximum_spot_basement_radius=2" ..
    "}"
end

data:extend({
  {
    type = "noise-expression",
    name = "lumos_light_vent_probability",
    expression =
      "if(lumos_snake_mask > 0," ..
      "  max(" ..
        light_vent_spot(5519) .. "," ..
        "if(distance > 150, " .. light_vent_spot(6630) .. ", -1)" ..
      "  )," ..
      "  -1)",
  },
  {
    type = "noise-expression",
    name = "lumos_light_vent_richness",
    expression = "max(300000, 300000 + distance * 10000)",
  },
})

-- Stibnite ore: patchy deposits in the snake interior (mask > 4 = > 4 tiles from either edge).
-- The starting bulge makes the snake wide enough at origin that interior patches appear there naturally.
data:extend({
  {
    type = "noise-expression",
    name = "lumos_stibnite_probability",
    expression =
      "if(lumos_snake_mask - 4," ..
      "  multioctave_noise{x=x, y=y, seed0=map_seed, seed1=8833, octaves=3, persistence=0.6, input_scale=0.05, output_scale=0.4} - 0.1," ..
      "  -1)",
  },
  {
    type = "noise-expression",
    name = "lumos_stibnite_richness",
    expression = "max(3000, 3000 + distance * 80)",
  },
})

-- Land tile: volcanic-soil-dark graphics, Lumos autoplace.
local ground = table.deepcopy(data.raw["tile"]["volcanic-soil-dark"])
ground.name                = "lumos-ground"
ground.sprite_usage_surface = nil  -- allow rendering on Lumos, not just Vulcanus
ground.autoplace           = { probability_expression = "lumos_snake_mask" }

-- Lava tile: standard lava graphics/hazard, fills everywhere ground doesn't win.
-- effect = nil: removes the animated lava-2 glow overlay, which was creating
-- ambient light that overwhelmed lamp light circles on the snake path.
local lava_out = table.deepcopy(data.raw["tile"]["lava"])
lava_out.name                = "lumos-lava"
lava_out.sprite_usage_surface = nil
lava_out.effect              = nil
lava_out.autoplace           = { probability_expression = "1" }

data:extend({ ground, lava_out })
