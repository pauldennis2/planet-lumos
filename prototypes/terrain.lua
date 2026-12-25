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

-- The snake's wandering centerline: multioctave noise sampled along x only (y=0).
-- x_expr is a noise-expression string, e.g. "x" for the live coordinate or a constant
-- to find the centerline's y at a fixed x (used to anchor the stibnite starter patch).
local function center_y(x_expr)
  return string.format(
    "multioctave_noise{x=%s, y=0, seed0=map_seed, seed1=7294, octaves=3, persistence=0.6, input_scale=%f, output_scale=%f}",
    x_expr, path_freq, amplitude)
end

-- Snake mask: positive = inside the snake, negative = outside.
-- half_width: slowly varying half-width, floored at 2.5 tiles (5 tile minimum width),
--             plus a spawn bulge that fades to zero at bulge_r tiles from origin.
data:extend({
  {
    type = "noise-expression",
    name = "lumos_snake_mask",
    expression = string.format(
      "max(2.5, %f + basis_noise{x=x, y=0, seed0=map_seed, seed1=4421, input_scale=%f, output_scale=%f}" ..
      " + max(0, %f - sqrt(x*x+y*y)) * %f)" ..
      " - abs(y - %s)",
      half_w_base,
      width_freq, half_w_var,
      bulge_r, bulge_scale,
      center_y("x")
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

-- Stibnite ore: scarce by design, to push big mining out along the snake (trains).
--
-- Starter patch: one small disc on the snake's centerline at x = STARTER_X, so it is
--   always inside the (wide) spawn bulge, near spawn but clear of the landing gifts.
-- Far patches: one per FAR_REGION×FAR_REGION region, only beyond FAR_MIN_DIST. Each
--   region's spot is chosen from many candidates by favorability = snake mask, so it
--   lands near the centerline instead of in lava. Clipped to the interior (mask > 2),
--   which also keeps it off the lumite strips along the edges.
local STARTER_X      = 40
local STARTER_R      = 5      -- tiles; ~80 tiles of ore
local STARTER_RICH   = 1500   -- per tile; ~120k total
local FAR_MIN_DIST   = 400
local FAR_REGION     = 256
local FAR_R          = 10
local starter_dist = string.format(
  "sqrt((x - %d)^2 + (y - %s)^2)", STARTER_X, center_y(tostring(STARTER_X)))
local far_spot = string.format(
  "spot_noise{x=x, y=y, seed0=map_seed, seed1=8833," ..
  "  region_size=%d, candidate_spot_count=32, suggested_minimum_candidate_point_spacing=32," ..
  "  skip_span=1, skip_offset=0, density_expression=%f," ..
  "  spot_quantity_expression=1, spot_radius_expression=%d," ..
  "  spot_favorability_expression=lumos_snake_mask," ..
  "  hard_region_target_quantity=1, basement_value=-1, maximum_spot_basement_radius=%d}",
  FAR_REGION, 1 / (FAR_REGION * FAR_REGION), FAR_R, FAR_R * 2)

data:extend({
  {
    type = "noise-expression",
    name = "lumos_stibnite_probability",
    expression = string.format(
      "if(lumos_snake_mask > 2," ..
      "  max(if(%s < %d, 1, -1)," ..
      "      if(distance > %d, if(%s > 0, 1, -1), -1))," ..
      "  -1)",
      starter_dist, STARTER_R, FAR_MIN_DIST, far_spot),
  },
  {
    type = "noise-expression",
    name = "lumos_stibnite_richness",
    expression = string.format(
      "if(distance < %d, %d, 8000 + distance * 20)", FAR_MIN_DIST, STARTER_RICH),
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
