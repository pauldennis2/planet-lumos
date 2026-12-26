-- The mod's own crafting tab. Loaded last: it assigns every item to a row in one place, in
-- display order. Recipes follow their product. The science pack stays with the other packs.

data:extend({{
  type  = "item-group",
  name  = "planet-lumos",
  order = "z[planet-lumos]",
  -- Placeholder: a tinted crystal, like the lumite specks inside the crack.
  icons = {{icon = "__space-age__/graphics/icons/lithium-iceberg-huge.png", icon_size = 64,
            tint = {r = 0.6, g = 0.75, b = 1.0}}},
}})

local ROWS = {
  {"lumos-materials", {"lumite", "stibnite", "liquid-light", "lumoplate", "antimony-plate"}},
  {"lumos-chemistry", {
    "lumos-antimony-oxide", "lumos-photo-plate", "lumos-carbon-dioxide", "lumos-catalyst", "lumos-spent-catalyst"}},
  {"lumos-parts", {
    "lumos-stibnite-grain", "lumos-fine-antimony", "lumos-precision-part",
    "lumos-antimony-crystal", "lumos-antimony-filament", "lumos-ultrafine-part"}},
  {"lumos-machines", {"thermoelectric-generator", "miniaturization-testing-facility", "cargo-bay-mk2"}},
  {"lumos-data", {
    "foundry-miniaturization-data", "em-plant-miniaturization-data", "chem-plant-miniaturization-data",
    "assembler-miniaturization-data", "bob-am6-miniaturization-data", "bob-chem4-miniaturization-data"}},
  {"lumos-compact", {
    "foundry-mini1", "foundry-mini2", "em-plant-mini1", "chem-plant-mini1", "assembler-mini1",
    "bob-am6-mini1", "bob-chem4-mini1"}},
  {"lumos-micro", {"lumos-tiny-body", "lumos-nano-body", "lumos-micro-press", "lumos-micro-thermocouple",
                    "lumos-micro-foundry"}},
}

for row_index, row in ipairs(ROWS) do
  local subgroup, names = row[1], row[2]
  data:extend({{type = "item-subgroup", name = subgroup, group = "planet-lumos",
                order = string.char(96 + row_index)}})
  for i, name in ipairs(names) do
    -- Some items only exist with or without Bob's Assembling Machines.
    local prototype = data.raw["item"][name] or data.raw["tool"][name] or data.raw["fluid"][name]
    if prototype then
      prototype.subgroup = subgroup
      prototype.order    = string.format("%02d[%s]", i, name)
    end
  end
end

-- Recipes that make something the base game already has, or more than one thing.
for i, name in ipairs({"lumos-stibnite-roasting", "lumos-oxide-reduction", "lumos-light-separation", "lumos-calcination",
                       "lumos-light-conversion", "lumos-catalyst-washing", "lumos-plastic"}) do
  data.raw["recipe"][name].subgroup = "lumos-chemistry"
  data.raw["recipe"][name].order    = string.format("z%02d[%s]", i, name)
end
