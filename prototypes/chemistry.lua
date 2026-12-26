-- Chemistry on Lumos. There is no water, coal or oil here, but there is liquid light, calcite
-- and stibnite. The recipes stop at things the base game takes over from: sulfur, water and the
-- three oils. Together with iron and copper from lava that is enough to build a rocket.
--
-- Step 1, before the first Lumos pack. No loops, only side products that have to go somewhere:
--   stibnite      → antimony oxide + sulfur       (the oxide can be made into plates again)
--   liquid light  → water + a little lumite       (sulfur + water → sulfuric acid, as anywhere)
--   lumoplate + oxide + acid + light → photo plate → Lumos pack
--
-- Step 2, with Lumos packs. Small things have a lot of surface, and surface is what makes a
-- catalyst work, so the catalyst can only be pressed in the microverse:
--   calcite → carbon dioxide
--   carbon dioxide + liquid light + catalyst → heavy oil, light oil, petroleum + spent catalyst
--   spent catalyst + acid → catalyst, most of the time
--   petroleum + antimony oxide → plastic          (the real catalyst for polyester)
-- The loop loses one catalyst in ten, so it has to be topped up but never spoils or breaks.

local ICONS, SPACE_ICONS = "__base__/graphics/icons/", "__space-age__/graphics/icons/"
local CATALYST_RECOVERY  = 0.9
local ACID_PER_WASH      = 10

local function item(name, icon, tint, stack_size)
  return {type = "item", name = name, icons = {{icon = icon, icon_size = 64, tint = tint}}, stack_size = stack_size}
end
local function solid(name, amount) return {type = "item",  name = name, amount = amount} end
local function fluid(name, amount) return {type = "fluid", name = name, amount = amount} end

-- icon: for recipes without a single product.
local function recipe(name, category, time, ingredients, results, options)
  local r = {
    type = "recipe", name = name, categories = {category}, enabled = false, energy_required = time,
    ingredients = ingredients, results = results, allow_productivity = true, auto_recycle = false,
  }
  for k, v in pairs(options or {}) do r[k] = v end
  return r
end

-- A small picture of what goes in, on top of what comes out.
local function from_to(from, to, tint_from, tint_to)
  return {
    {icon = to, icon_size = 64, tint = tint_to},
    {icon = from, icon_size = 64, tint = tint_from, scale = 0.28, shift = {-8, -8}},
  }
end

local ANTIMONY = {r = 0.78, g = 0.58, b = 1.0}
local LUMITE   = {r = 0.45, g = 0.65, b = 1.0}
local OXIDE    = {r = 0.93, g = 0.88, b = 1.0}
local SPENT    = {r = 0.45, g = 0.42, b = 0.4}
local GAS      = {r = 0.6, g = 0.6, b = 0.65}
local STEAM, STIBNITE = ICONS .. "fluid/steam.png", SPACE_ICONS .. "tungsten-ore.png"
local OXIDE_ICON, MESH = SPACE_ICONS .. "lithium.png", SPACE_ICONS .. "carbon-fiber.png"

data:extend({
  item("lumos-antimony-oxide", OXIDE_ICON, OXIDE, 100),
  item("lumos-photo-plate",    SPACE_ICONS .. "holmium-plate.png", LUMITE, 100),
  item("lumos-catalyst",       MESH, LUMITE, 50),
  item("lumos-spent-catalyst", MESH, SPENT, 50),
  {
    type = "fluid", name = "lumos-carbon-dioxide",
    icons = {{icon = STEAM, icon_size = 64, tint = GAS}},
    default_temperature = 25, max_temperature = 100, heat_capacity = "0.1kJ",
    base_color = {r = 0.35, g = 0.35, b = 0.4}, flow_color = {r = 0.7, g = 0.7, b = 0.75}, gas_temperature = 0,
    auto_barrel = false,
  },

  -- Step 1
  recipe("lumos-stibnite-roasting", "chemistry", 3, {solid("stibnite", 2)},
    {solid("lumos-antimony-oxide", 1), solid("sulfur", 1)},
    {icons = from_to(STIBNITE, OXIDE_ICON, ANTIMONY, OXIDE)}),
  recipe("lumos-oxide-reduction", "metallurgy", 4, {solid("lumos-antimony-oxide", 2), solid("calcite", 1)},
    {solid("antimony-plate", 2)},
    {icons = from_to(OXIDE_ICON, ICONS .. "steel-plate.png", OXIDE, ANTIMONY)}),
  recipe("lumos-light-separation", "chemistry", 2, {fluid("liquid-light", 50)},
    {fluid("water", 40), {type = "item", name = "lumite", amount = 1, independent_probability = 0.5}},
    {icons = from_to(STEAM, ICONS .. "fluid/water.png", {r = 1, g = 0.9, b = 0.3})}),
  recipe("lumos-photo-plate", "chemistry", 5,
    {solid("lumoplate", 4), solid("lumos-antimony-oxide", 1), fluid("sulfuric-acid", 10), fluid("liquid-light", 20)},
    {solid("lumos-photo-plate", 2)}, {auto_recycle = true}),

  -- Step 2
  recipe("lumos-calcination", "chemistry", 2, {solid("calcite", 1)}, {fluid("lumos-carbon-dioxide", 30)}),
  recipe("lumos-catalyst", "lumos-micro-press", 5, {solid("lumos-fine-antimony", 4), solid("lumoplate", 1)},
    {solid("lumos-catalyst", 1)}),
  recipe("lumos-light-conversion", "oil-processing", 5,
    {fluid("lumos-carbon-dioxide", 60), fluid("liquid-light", 60), solid("lumos-catalyst", 1)},
    {
      fluid("heavy-oil", 10), fluid("light-oil", 30), fluid("petroleum-gas", 45),
      -- Productivity gives more oil, not more catalyst.
      {type = "item", name = "lumos-spent-catalyst", amount = 1, ignored_by_productivity = 1, ignored_by_stats = 1,
       affected_by_quality = false},
    },
    {icons = from_to(MESH, ICONS .. "fluid/light-oil.png", LUMITE), main_product = ""}),
  recipe("lumos-catalyst-washing", "chemistry", 4,
    {solid("lumos-spent-catalyst", 1), fluid("sulfuric-acid", ACID_PER_WASH)},
    {{type = "item", name = "lumos-catalyst", amount = 1, independent_probability = CATALYST_RECOVERY,
      ignored_by_productivity = 1, ignored_by_stats = 1, affected_by_quality = false}},
    {icons = from_to(MESH, MESH, SPENT, LUMITE), allow_productivity = false}),
  recipe("lumos-plastic", "chemistry", 1, {fluid("petroleum-gas", 20), solid("lumos-antimony-oxide", 1)},
    {solid("plastic-bar", 2)},
    {icons = from_to(OXIDE_ICON, ICONS .. "plastic-bar.png", OXIDE)}),
})
