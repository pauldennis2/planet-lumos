local cargo_bay_mk2_item = table.deepcopy(data.raw["item"]["cargo-bay"])
cargo_bay_mk2_item.name         = "cargo-bay-mk2"
cargo_bay_mk2_item.place_result = "cargo-bay-mk2"
cargo_bay_mk2_item.order        = "c[cargo-bay-mk2]"
data:extend({cargo_bay_mk2_item})

data:extend({
  {
    type = "fluid",
    name = "liquid-light",
    default_temperature = 25,
    max_temperature = 100,
    heat_capacity = "0.1kJ",
    base_color = {r = 1.0, g = 0.9, b = 0.2},
    flow_color = {r = 1.0, g = 1.0, b = 0.5},
    icon = "__base__/graphics/icons/fluid/steam.png",
    icon_size = 64,
    order = "a[liquid-light]",
    subgroup = "fluid",
    auto_barrel = false,
  },
})

data:extend({
  -- Lumite ore (placeholder icon: iron ore)
  {
    type = "item",
    name = "lumite",
    icon = "__base__/graphics/icons/iron-ore.png",
    icon_size = 64,
    subgroup = "raw-resource",
    order = "z[lumite]",
    stack_size = 50,
  },

  -- Stibnite ore (tungsten ore graphics)
  {
    type = "item",
    name = "stibnite",
    icon = "__space-age__/graphics/icons/tungsten-ore.png",
    icon_size = 64,
    subgroup = "raw-resource",
    order = "z[stibnite]",
    stack_size = 50,
  },
})

data:extend({
  {
    type = "item",
    name = "antimony-plate",
    icon = "__base__/graphics/icons/steel-plate.png",
    icon_size = 64,
    subgroup = "intermediate-product",
    order = "z[antimony-plate]",
    stack_size = 100,
  },
})

data:extend({
  -- Lumoplate (placeholder icon: iron plate)
  {
    type = "item",
    name = "lumoplate",
    icon = "__base__/graphics/icons/iron-plate.png",
    icon_size = 64,
    subgroup = "intermediate-product",
    order = "z[lumoplate]",
    stack_size = 100,
  },

  -- Lumos science pack (placeholder icon: automation science pack)
  {
    type = "tool",
    name = "lumos-science-pack",
    icon = "__base__/graphics/icons/automation-science-pack.png",
    icon_size = 64,
    subgroup = "science-pack",
    order = "z[lumos-science-pack]",
    stack_size = 200,
    durability = 1,
    durability_description_key = "science-pack-remaining-research",
  },
})
