-- Where everything shows up in the crafting menu. Loaded last: it assigns every item to a row in one
-- place, in display order. Recipes follow their product. The science pack stays with the other packs.
--
-- A startup setting picks one of two layouts: a tab of our own, or the tabs of the base game.

local OWN_TAB = settings.startup["planet-lumos-own-crafting-tab"].value

local MATERIALS = {"lumite", "stibnite", "lumoplate", "antimony-plate"}
local CHEMISTRY = {"lumos-antimony-oxide", "lumos-photo-plate", "lumos-catalyst", "lumos-spent-catalyst"}
local PARTS     = {"lumos-stibnite-grain", "lumos-fine-antimony", "lumos-precision-part",
                   "lumos-antimony-crystal", "lumos-antimony-filament", "lumos-ultrafine-part"}
local DATA      = {"foundry-miniaturization-data", "em-plant-miniaturization-data", "chem-plant-miniaturization-data",
                   "assembler-miniaturization-data", "bob-am6-miniaturization-data", "bob-chem4-miniaturization-data"}

-- Some items only exist with or without Bob's Assembling Machines.
local function find(name)
  return data.raw["item"][name] or data.raw["tool"][name] or data.raw["fluid"][name]
end

local function add_row(group, subgroup, order, names)
  data:extend({{type = "item-subgroup", name = subgroup, group = group, order = order}})
  for i, name in ipairs(names) do
    local prototype = find(name)
    if prototype then
      prototype.subgroup = subgroup
      prototype.order    = string.format("%02d[%s]", i, name)
    end
  end
end

if OWN_TAB then
  data:extend({{
    type  = "item-group",
    name  = "planet-lumos",
    order = "z[planet-lumos]",
    icon = "__planet-lumos__/graphics/icons/lumos-item-group.png",
    icon_size = 128,
  }})

  for i, row in ipairs({
    {"lumos-materials", {"lumite", "stibnite", "liquid-light", "lumos-lava", "lumoplate", "antimony-plate"}},
    {"lumos-chemistry", {
      "lumos-antimony-oxide", "lumos-photo-plate", "lumos-carbon-dioxide", "lumos-catalyst", "lumos-spent-catalyst"}},
    {"lumos-parts", PARTS},
    {"lumos-machines", {"thermoelectric-generator", "miniaturization-testing-facility", "cargo-bay-mk2"}},
    {"lumos-data", DATA},
    {"lumos-compact", {
      "foundry-mini1", "foundry-mini2", "em-plant-mini1", "chem-plant-mini1", "assembler-mini1",
      "bob-am6-mini1", "bob-chem4-mini1"}},
    {"lumos-micro", {"lumos-tiny-body", "lumos-nano-body", "lumos-micro-press", "lumos-micro-thermocouple",
                      "lumos-micro-foundry"}},
  }) do
    add_row("planet-lumos", row[1], string.char(96 + i), row[2])
  end
else
  -- Rows of our own among the intermediate products, after those of the other planets ("k" to "p").
  -- The data goes right below the science packs ("y").
  add_row("intermediate-products", "lumos-materials", "q[lumos]-a", MATERIALS)
  add_row("intermediate-products", "lumos-chemistry", "q[lumos]-b", CHEMISTRY)
  add_row("intermediate-products", "lumos-parts",     "q[lumos]-c", PARTS)
  add_row("intermediate-products", "lumos-data",      "y[lumos-data]", DATA)

  -- Everything else joins an existing row.
  for name, place in pairs({
    ["liquid-light"]         = {"fluid", "b[new-fluid]-f[lumos]-a[liquid-light]"},
    ["lumos-lava"]           = {"fluid", "b[new-fluid]-f[lumos]-b[lumos-lava]"},
    ["lumos-carbon-dioxide"] = {"fluid", "b[new-fluid]-f[lumos]-c[lumos-carbon-dioxide]"},
    ["thermoelectric-generator"] = {"energy", "d[solar-panel]-b[thermoelectric-generator]"},
    ["lumos-micro-thermocouple"] = {"energy", "d[solar-panel]-c[lumos-micro-thermocouple]"},
    ["miniaturization-testing-facility"] = {"production-machine", "z[z-miniaturization-testing-facility]"},
    ["lumos-tiny-body"] = {"transport", "b[personal-transport]-d[lumos-tiny-body]"},
    ["lumos-nano-body"] = {"transport", "b[personal-transport]-e[lumos-nano-body]"},
  }) do
    local prototype = find(name)
    prototype.subgroup, prototype.order = place[1], place[2]
  end

  -- Variants of an existing machine come right after it.
  local function place_after(name, base_name)
    local base = data.raw["item"][base_name]
    local item = data.raw["item"][name]
    item.subgroup = base.subgroup
    item.order    = (base.order or "") .. "-z[" .. name .. "]"
  end
  place_after("cargo-bay-mk2",       "cargo-bay")
  place_after("lumos-micro-press",   "assembling-machine-3")
  place_after("lumos-micro-foundry", "foundry")
  for _, m in ipairs(require("shared.compact").MACHINES) do
    if data.raw["item"][m.item] then place_after(m.item, m.base) end
  end
end

-- Recipes that make something the base game already has, or more than one thing.
for i, name in ipairs({"lumos-molten-iron", "lumos-molten-copper", "lumos-stone-from-lava", "lumos-light-from-lumite",
                       "lumos-stibnite-roasting", "lumos-oxide-reduction", "lumos-light-separation", "lumos-calcination",
                       "lumos-light-conversion", "lumos-catalyst-washing", "lumos-plastic"}) do
  data.raw["recipe"][name].subgroup = "lumos-chemistry"
  data.raw["recipe"][name].order    = string.format("z%02d[%s]", i, name)
end
