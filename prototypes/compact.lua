-- Items, recipes and technologies for the compact machines listed in shared/compact.lua.
-- Their entities are made in entity.lua.

local compact = require("shared.compact")

local COMMON_PACKS = {"automation-science-pack", "logistic-science-pack", "chemical-science-pack",
                      "space-science-pack", "lumos-science-pack"}
local PART  = {"lumos-precision-part", "lumos-ultrafine-part"}
local AFTER = {"miniaturization-1", "lumos-ultrafine-parts"}
local COST  = {250, 500}

local function icons_of(prototype)
  return prototype.icons and table.deepcopy(prototype.icons)
         or {{icon = prototype.icon, icon_size = prototype.icon_size or 64}}
end

for _, m in ipairs(compact.MACHINES) do
  local base_item = data.raw["item"][m.base]
  if base_item and data.raw["assembling-machine"][m.item] and not (m.without_mod and mods[m.without_mod]) then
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

    if m.teardown then
      local name = compact.TEARDOWN_PREFIX .. m.teardown
      prerequisites = {name}
      for _, pack in ipairs(m.packs) do
        if data.raw["technology"][pack] then prerequisites[#prerequisites + 1] = pack end
      end
      local machine_name = base_item.localised_name or {"entity-name." .. m.teardown}
      data:extend({{
        type = "technology",
        name = name,
        localised_name = {"technology-name.lumos-teardown", machine_name},
        localised_description = {"technology-description.lumos-teardown", tostring(compact.TEARDOWN_COUNT), machine_name},
        icons = icons_of(base_item),
        order = "e-d-" .. m.item,
        prerequisites = {"miniaturization-1"},
        research_trigger = {
          type = "scripted",
          icons = icons_of(base_item),
          trigger_description = {"lumos-micro.teardown-trigger", tostring(compact.TEARDOWN_COUNT), machine_name},
        },
        effects = {},
      }})
    end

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
