data:extend({
  {
    type = "autoplace-control",
    name = "lumite",
    richness = true,
    category = "resource",
    order = "b-a",
  },
  {
    type = "autoplace-control",
    name = "stibnite",
    richness = true,
    category = "resource",
    order = "b-b",
  },
  {
    type = "autoplace-control",
    name = "light-vent",
    richness = true,
    category = "resource",
    order = "b-c",
  },
})

-- Inherit iron-ore's sprite sheets so we have valid graphics without custom art.
-- Autoplace uses direct expressions + control field so treat_missing_as_default=false
-- on the Lumos entity whitelist correctly matches these controls.
local lumite = table.deepcopy(data.raw["resource"]["iron-ore"])
lumite.name               = "lumite"
lumite.localised_name     = nil
lumite.localised_description = nil
lumite.map_color          = {r = 0.45, g = 0.55, b = 0.9}
lumite.minable            = {mining_time = 1, result = "lumite", required_fluid = "liquid-light", fluid_amount = 10}
lumite.autoplace          = {
  control              = "lumite",
  order                = "b-a",
  probability_expression = "lumos_lumite_probability",
  richness_expression    = "lumos_lumite_richness",
}
data:extend({lumite})

local stibnite = table.deepcopy(data.raw["resource"]["tungsten-ore"])
stibnite.name                  = "stibnite"
stibnite.category              = "basic-solid"
stibnite.localised_name        = nil
stibnite.localised_description = nil
stibnite.map_color             = {r = 0.55, g = 0.55, b = 0.6}
stibnite.minable               = {mining_time = 1, result = "stibnite"}
stibnite.autoplace             = {
  control              = "stibnite",
  order                = "b-b",
  probability_expression = "lumos_stibnite_probability",
  richness_expression    = "lumos_stibnite_richness",
}
data:extend({stibnite})

data:extend({
  {
    type = "resource",
    name = "light-vent",
    icon = "__base__/graphics/icons/fluid/steam.png",
    icon_size = 64,
    flags = {"placeable-neutral"},
    category = "basic-fluid",
    subgroup = "mineable-fluids",
    order = "b",
    infinite = true,
    highlight = false,
    minimum = 60000,
    normal = 300000,
    infinite_depletion_amount = 10,
    resource_patch_search_radius = 12,
    tree_removal_probability = 0.7,
    tree_removal_max_distance = 32 * 32,
    minable = {
      mining_time = 1,
      results = {
        {
          type = "fluid",
          name = "liquid-light",
          amount_min = 10,
          amount_max = 10,
          independent_probability = 1,
        }
      }
    },
    collision_box = {{-1.4, -1.4}, {1.4, 1.4}},
    selection_box = {{-0.5, -0.5}, {0.5, 0.5}},
    autoplace = {
      control              = "light-vent",
      order                = "b-c",
      probability_expression = "lumos_light_vent_probability",
      richness_expression    = "lumos_light_vent_richness",
    },
    stage_counts = {0},
    stages = {
      sheet = util.sprite_load("__planet-lumos__/graphics/entity/light-vent",
      {
        priority = "extra-high",
        variation_count = 1,
        frame_count = 4,
        animation_speed = 0.5,
      })
    },
    map_color = {r = 1.0, g = 0.9, b = 0.3},
  },
})
