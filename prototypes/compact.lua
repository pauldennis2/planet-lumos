-- Items, recipes and technologies for the compact machines listed in shared/compact.lua, and
-- the data packs needed to research them. Their entities are made in entity.lua.

local compact = require("shared.compact")

local COMMON_PACKS = {"automation-science-pack", "logistic-science-pack", "chemical-science-pack",
                      "space-science-pack", "lumos-science-pack"}
local PART  = {"lumos-precision-part", "lumos-ultrafine-part"}
local AFTER = {"miniaturization-testing", "lumos-ultrafine-parts"}
local COST  = {250, 500}

local function icons_of(prototype)
  return prototype.icons and table.deepcopy(prototype.icons)
         or {{icon = prototype.icon, icon_size = prototype.icon_size or 64}}
end

-- A flask, with the machine in the corner.
local function data_icons(prototype)
  local icons = {{icon = "__base__/graphics/icons/space-science-pack.png", icon_size = 64}}
  for _, layer in ipairs(icons_of(prototype)) do
    local shift = layer.shift or {0, 0}
    layer.scale = (layer.scale or 32 / (layer.icon_size or 64)) * 0.6
    layer.shift = {(shift.x or shift[1]) * 0.6 + 6, (shift.y or shift[2]) * 0.6 + 6}
    icons[#icons + 1] = layer
  end
  return icons
end

-- ── Testing facility ─────────────────────────────────────────────────────────

data:extend({
  {type = "recipe-category", name = "lumos-testing"},
  {
    type = "item", name = "miniaturization-testing-facility", stack_size = 10,
    icons = table.deepcopy(data.raw["assembling-machine"]["miniaturization-testing-facility"].icons),
    place_result = "miniaturization-testing-facility",
  },
  {
    type = "recipe", name = "miniaturization-testing-facility", enabled = false, energy_required = 30,
    categories = {"crafting"},
    ingredients = {
      {type = "item", name = "steel-plate",          amount = 50},
      {type = "item", name = "processing-unit",      amount = 20},
      {type = "item", name = "lumoplate",            amount = 50},
      {type = "item", name = "lumos-precision-part", amount = 20},
    },
    results = {{type = "item", name = "miniaturization-testing-facility", amount = 1}},
  },
})

-- The machine is the only solid ingredient, so its quality carries over to the data. Packs of higher
-- quality last longer in a lab, which makes a better machine a more valuable sacrifice.
local function add_data_pack(m, base_item)
  local name = m.data .. compact.DATA_SUFFIX
  local machine_name = base_item.localised_name or {"?", {"item-name." .. m.sacrifice}, {"entity-name." .. m.sacrifice}}
  data:extend({
    {
      type = "tool", name = name, icons = data_icons(base_item), stack_size = 200,
      localised_name = {"item-name.miniaturization-data", machine_name},
      localised_description = {"item-description.miniaturization-data", machine_name},
      durability = 1,
      durability_description_key = "science-pack-remaining-research",
    },
    {
      type = "recipe", name = name, enabled = false, energy_required = 60,
      categories = {"lumos-testing"}, allow_productivity = true, auto_recycle = false,
      ingredients = {{type = "item", name = m.sacrifice, amount = 1},
                     {type = "fluid", name = "sulfuric-acid", amount = compact.ACID_PER_MACHINE}},
      results = {{type = "item", name = name, amount = compact.DATA_PER_MACHINE}},
    },
  })
  table.insert(data.raw["technology"]["miniaturization-testing"].effects, {type = "unlock-recipe", recipe = name})
end

-- ── Compact machines ─────────────────────────────────────────────────────────

for _, m in ipairs(compact.MACHINES) do
  local base_item = data.raw["item"][m.base]
  if base_item and data.raw["assembling-machine"][m.item] and not (m.without_mod and mods[m.without_mod]) then
    if m.sacrifice then add_data_pack(m, base_item) end

    local item = table.deepcopy(base_item)
    item.name                  = m.item
    item.localised_name        = nil
    item.localised_description = nil
    item.place_result          = m.item

    local prerequisites = {AFTER[m.tier], m.after}
    local ingredients = {}
    for _, pack in ipairs(COMMON_PACKS) do ingredients[#ingredients + 1] = {pack, 1} end
    for _, pack in ipairs(m.packs) do
      ingredients[#ingredients + 1] = {pack, 1}
      if data.raw["technology"][pack] then prerequisites[#prerequisites + 1] = pack end
    end
    ingredients[#ingredients + 1] = {m.data .. compact.DATA_SUFFIX, 1}

    data:extend({
      item,
      {
        type = "recipe", name = m.item, enabled = false, energy_required = 10,
        categories = {"advanced-crafting"},
        ingredients = {{type = "item", name = m.base, amount = 1},
                       {type = "item", name = PART[m.tier], amount = 10}},
        results = {{type = "item", name = m.item, amount = 1}},
      },
      {
        type = "technology",
        name = m.tech,
        localised_name = {"technology-name." .. m.tech},
        localised_description = {"technology-description." .. m.tech},
        icons = icons_of(base_item),
        order = "e-e-" .. m.item,
        prerequisites = prerequisites,
        unit = {count = COST[m.tier], ingredients = ingredients, time = 60},
        effects = {{type = "unlock-recipe", recipe = m.item}},
      },
    })
  end
end
