local asteroid_util = require("__space-age__.prototypes.planet.asteroid-spawn-definitions")

-- Custom surface property used to gate Lumos-only entity placement.
data:extend({{
  type = "surface-property",
  name = "lumos-surface",
  default_value = 0,
}})

-- Factory buildings are blocked on Lumos until the integration tech is researched.
-- Default 1 (allowed everywhere); Lumos starts at 0 and is flipped to 1 by control.lua on research.
data:extend({{
  type = "surface-property",
  name = "lumos-factory-allowed",
  default_value = 1,
}})

data:extend({
  {
    type = "planet",
    name = "lumos",
    subgroup = "planets",
    label_color = {r = 0.75, g = 0.85, b = 1.0},
    icon = "__base__/graphics/icons/nauvis.png",
    icon_size = 64,
    starmap_icon = "__base__/graphics/icons/nauvis.png",
    starmap_icon_size = 64,
    distance = 20,
    orientation = 0.25,
    magnitude = 0.9,
    draw_orbit = true,

    map_gen_settings = {
      property_expression_names = {
        ["entity:calcite:probability"] = "lumos_calcite_probability",
        ["entity:calcite:richness"]    = "lumos_calcite_richness",
      },
      autoplace_settings = {
        tile = {
          treat_missing_as_default = false,
          settings = {
            ["lumos-ground"] = {},
            ["lumos-hot-ground"] = {},
            ["lumos-lava"] = {},
            ["lumos-rock"] = {},
          },
        },
        entity = {
          treat_missing_as_default = false,
          settings = {
            ["lumite"]      = {},
            ["light-vent"]  = {},
            ["stibnite"]    = {},
            ["calcite"]     = {},
          },
        },
        decorative = {
          treat_missing_as_default = false,
          settings = {
            ["lumos-small-volcanic-rock"]        = {},
            ["lumos-tiny-volcanic-rock"]         = {},
            ["lumos-tiny-rock-cluster"] = {},
          },
        },
      },
      cliff_settings = {cliff_elevation_interval = 0},
      peaceful_mode = true,
    },

    surface_properties = {
      ["day-night-cycle"] = 720000000,  -- effectively permanent night (~138 real days per cycle)
      ["magnetic-field"]  = 99,
      ["solar-power"]     = 0,
      pressure            = 1000,
      gravity             = 10,
      ["lumos-surface"]         = 1,
      ["lumos-factory-allowed"] = 0,
    },

    asteroid_spawn_definitions = asteroid_util.spawn_definitions(asteroid_util.nauvis_lumos, 0.9),
  },
})
