-- Lava on Lumos carries lumite. It is a fluid of its own, so the recipes from Vulcanus don't take
-- it, and what is left over after making metal is lumite instead of stone:
--
--   lava + calcite → molten iron or copper + lumite
--   lava + water   → stone, only as much as is wanted (concrete, rails)
--   lumite + water → liquid light, so lumite always has somewhere to go and never blocks iron

local SPACE_ICONS = "__space-age__/graphics/icons/"
local LUMITE_ICON = data.raw["item"]["lumite"].icons[1]

local function with_lumite(icon)
  local small = table.deepcopy(LUMITE_ICON)
  small.scale, small.shift = 0.28, {-8, -8}
  return {{icon = icon, icon_size = 64}, small}
end
local function solid(name, amount) return {type = "item",  name = name, amount = amount} end
local function fluid(name, amount) return {type = "fluid", name = name, amount = amount} end

-- Without icons it looks like its product.
local function recipe(name, category, time, ingredients, results, icons, allow_productivity)
  return {
    type = "recipe", name = name, categories = {category}, enabled = false, energy_required = time,
    ingredients = ingredients, results = results, icons = icons, main_product = icons and "" or nil,
    allow_productivity = allow_productivity, auto_recycle = false,
  }
end

local lava = table.deepcopy(data.raw["fluid"]["lava"])
lava.name  = "lumos-lava"
lava.icon  = nil
lava.icons = with_lumite(SPACE_ICONS .. "fluid/lava.png")

data:extend({
  lava,
  -- Same amounts and time as on Vulcanus.
  recipe("lumos-molten-iron", "metallurgy", 16, {fluid("lumos-lava", 500), solid("calcite", 1)},
    {fluid("molten-iron", 250), solid("lumite", 5)}, with_lumite(SPACE_ICONS .. "fluid/molten-iron-from-lava.png"), true),
  recipe("lumos-molten-copper", "metallurgy", 16, {fluid("lumos-lava", 500), solid("calcite", 1)},
    {fluid("molten-copper", 250), solid("lumite", 5)}, with_lumite(SPACE_ICONS .. "fluid/molten-copper-from-lava.png"), true),
  recipe("lumos-stone-from-lava", "chemistry", 2, {fluid("lumos-lava", 100), fluid("water", 20)},
    {solid("stone", 10)}, nil, true),
  -- No productivity: together with light separation it would make light from nothing.
  recipe("lumos-light-from-lumite", "chemistry", 2, {solid("lumite", 2), fluid("water", 10)},
    {fluid("liquid-light", 50)}, nil, false),
})
