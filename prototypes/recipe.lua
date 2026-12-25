data:extend({
  {
    type = "recipe",
    name = "cargo-bay-mk2",
    enabled = false,
    energy_required = 10,
    ingredients = {
      {type = "item", name = "cargo-bay",   amount = 1},
      {type = "item", name = "steel-plate", amount = 5},
    },
    results = {{type = "item", name = "cargo-bay-mk2", amount = 1}},
  },
  {
    type = "recipe",
    name = "stibnite-processing",
    enabled = false,
    categories = {"metallurgy"},
    allow_productivity = true,
    energy_required = 4,
    ingredients = {
      {type = "item",  name = "stibnite",     amount = 2},
      {type = "fluid", name = "liquid-light", amount = 10},
    },
    results = {{type = "item", name = "antimony-plate", amount = 1}},
  },
  {
    type = "recipe",
    name = "lumoplate",
    enabled = false,
    categories = {"metallurgy"},
    allow_productivity = true,
    energy_required = 1,
    ingredients = {{type = "item", name = "lumite", amount = 1}},
    results = {{type = "item", name = "lumoplate", amount = 1}},
  },
  {
    -- Made in the big world from a part that only the crack can supply.
    type = "recipe",
    name = "lumos-science-pack",
    enabled = false,
    categories = {"crafting"},
    allow_productivity = true,
    energy_required = 10,
    ingredients = {
      {type = "item", name = "lumos-precision-part", amount = 1},
      {type = "item", name = "lumoplate",            amount = 5},
      {type = "item", name = "antimony-plate",       amount = 1},
    },
    results = {{type = "item", name = "lumos-science-pack", amount = 1}},
  },
})
