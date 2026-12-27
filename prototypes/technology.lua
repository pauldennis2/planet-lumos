data:extend({
  {
    type = "technology",
    name = "cargo-bay-mk2",
    localised_name = {"technology-name.cargo-bay-mk2"},
    localised_description = {"technology-description.cargo-bay-mk2"},
    icon = "__space-age__/graphics/icons/cargo-bay.png",
    icon_size = 64,
    prerequisites = {"space-platform"},
    unit = {
      count = 10,
      ingredients = {{"automation-science-pack", 1}},
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = "cargo-bay-mk2"},
    },
  },
})

-- The Lumos tree has three stages:
--
--   1. Getting started: no science packs, only triggers that follow what you do anyway.
--      planet-discovery-lumos
--      ├─ lumite-processing   [mine lumite]          → lumoplate (furnace), iron and copper from lava
--      ├─ stibnite-processing [mine stibnite]        → antimony plate (foundry)
--      │   └─ thermoelectrics [smelt antimony]       → thermoelectric generator
--      └─ smaller-hands       [smelt lumoplate]      → tiny body, and nothing else
--          ├─ lumos-old-heat  [take the old thermocouple] → thermocouple
--          ├─ lumos-old-hoist [take the old hoist]        → the exit can be repaired
--          │   └─ lumos-hoist [repair it]               → materials fit through
--          └─ lumos-old-press [take the old press]        → press, fine antimony
--              └─ lumos-precision-parts [press fine antimony] → precision part
--                  └─ miniaturization-1 [press precision parts] → Lumos science pack
--      stibnite-processing + lumite-processing
--      └─ lumos-chemistry     [smelt more antimony]  → sulfur, water and stone
--          └─ lumos-photo-plates [roast stibnite]    → photo plates, also needed for miniaturization-1
--      The three finds hang directly on smaller-hands, so they can be taken in any order.
--   2. Living on Lumos: only Lumos packs, so a local lab is enough.
--      miniaturization-testing (testing facility, data packs)
--      lumos-catalysis (oil products from light), lumos-plastics
--      lumos-micro-casting (fine parts from plates, the path for quality)
--      tiny-exoskeleton-1, tiny-mech-armor, miniaturization-2 (nano body), tiny-exoskeleton-2
--      Further down: lumos-filament [mine crystals], lumos-ultrafine-parts [press filament]
--   3. Taking it home (prototypes/compact.lua and the endless technology below): also needs
--      packs from other planets, so Lumos packs are exported to the research hub. Each
--      machine also needs its own data pack, made on Lumos by taking such machines apart.

local function lumos_tech(o)
  o.type = "technology"
  o.icon_size = 256
  o.localised_name = {"technology-name." .. o.name}
  o.localised_description = {"technology-description." .. (o.description or o.name)}
  o.description = nil
  o.effects = o.effects or {}
  for i, effect in ipairs(o.effects) do
    if type(effect) == "string" then o.effects[i] = {type = "unlock-recipe", recipe = effect} end
  end
  return o
end

local TECH = "__base__/graphics/technology/"
local function local_unit(count) return {count = count, ingredients = {{"lumos-science-pack", 1}}, time = 60} end
local EXOSKELETON_EFFECT = {type = "nothing", effect_description = {"technology-effect.tiny-exoskeleton", "60"}}

data:extend({
  {
    type = "technology",
    name = "planet-discovery-lumos",
    icons = util.technology_icon_constant_planet("__planet-lumos__/graphics/technology/lumos.png"),
    order = "e-b",
    -- Antimony is smelted in a foundry, so Lumos comes after Vulcanus. If the way to the first
    -- Lumos packs ever needs a building from another planet, add that planet's pack as well.
    prerequisites = {"rocket-silo", "space-science-pack", "metallurgic-science-pack"},
    unit = {
      count = 1000,
      ingredients = {
        {"automation-science-pack", 1},
        {"logistic-science-pack",   1},
        {"chemical-science-pack",   1},
        {"space-science-pack",      1},
        {"metallurgic-science-pack", 1},
      },
      time = 60,
    },
    effects = {
      {type = "unlock-space-location", space_location = "lumos", use_icon_overlay_constant = true},
    },
  },

  -- 1. Getting started
  lumos_tech({
    name = "lumite-processing", icon = TECH .. "advanced-material-processing.png", order = "e-b-a",
    prerequisites = {"planet-discovery-lumos"},
    research_trigger = {type = "mine-entity", entities = {"lumite"}},
    effects = {"lumoplate", "lumos-molten-iron", "lumos-molten-copper"},
  }),
  lumos_tech({
    name = "stibnite-processing", icon = TECH .. "steel-processing.png", order = "e-b-b",
    prerequisites = {"planet-discovery-lumos"},
    research_trigger = {type = "mine-entity", entities = {"stibnite"}},
    effects = {"stibnite-processing"},
  }),
  lumos_tech({
    name = "thermoelectrics", icon = TECH .. "electric-energy-acumulators.png", order = "e-b-c",
    prerequisites = {"stibnite-processing"},
    research_trigger = {type = "craft-item", item = "antimony-plate", count = 10},
    effects = {"thermoelectric-generator"},
  }),
  lumos_tech({
    -- Recipe unlocks for everything inside the cracks are in prototypes/micro.lua.
    name = "smaller-hands", icon = "__planet-lumos__/graphics/technology/smaller-hands.png", order = "e-b-d",
    prerequisites = {"lumite-processing", "thermoelectrics"},
    research_trigger = {type = "craft-item", item = "lumoplate", count = 20},
  }),
  lumos_tech({
    name = "lumos-old-heat", icon = TECH .. "electric-energy-acumulators.png", order = "e-b-e",
    prerequisites = {"smaller-hands"},
    research_trigger = {type = "mine-entity", entities = {"lumos-micro-thermocouple"}},
  }),
  lumos_tech({
    name = "lumos-old-press", icon = TECH .. "automation-2.png", order = "e-b-f",
    prerequisites = {"smaller-hands"},
    research_trigger = {type = "mine-entity", entities = {"lumos-micro-press"}},
  }),
  lumos_tech({
    name = "lumos-old-hoist", icon = TECH .. "logistics-1.png", order = "e-b-g",
    prerequisites = {"smaller-hands"},
    research_trigger = {type = "mine-entity", entities = {"lumos-old-hoist"}},
    effects = {{type = "nothing", effect_description = {"technology-effect.lumos-old-hoist"}}},
  }),
  lumos_tech({
    name = "lumos-hoist", icon = TECH .. "logistics-2.png", order = "e-b-g2",
    prerequisites = {"lumos-old-hoist"},
    research_trigger = {type = "scripted", icon = "__space-age__/graphics/icons/fulgoran-ruin-medium.png", icon_size = 64,
                        trigger_description = {"lumos-micro.hoist-trigger"}},
    effects = {{type = "nothing", effect_description = {"technology-effect.lumos-hoist"}}},
  }),
  lumos_tech({
    name = "lumos-precision-parts", icon = TECH .. "advanced-circuit.png", order = "e-b-h",
    prerequisites = {"lumos-old-press"},
    research_trigger = {type = "craft-item", item = "lumos-fine-antimony", count = 5},
  }),
  lumos_tech({
    -- Chemistry: recipes are in prototypes/chemistry.lua.
    name = "lumos-chemistry", icon = TECH .. "sulfur-processing.png", order = "e-b-i",
    prerequisites = {"lumite-processing", "stibnite-processing", "sulfur-processing"},
    research_trigger = {type = "craft-item", item = "antimony-plate", count = 50},
    effects = {"lumos-stibnite-roasting", "lumos-oxide-reduction", "lumos-light-separation",
               "lumos-light-from-lumite", "lumos-stone-from-lava"},
  }),
  lumos_tech({
    name = "lumos-photo-plates", icon = TECH .. "laser.png", order = "e-b-j",
    prerequisites = {"lumos-chemistry"},
    research_trigger = {type = "craft-item", item = "lumos-antimony-oxide", count = 10},
    effects = {"lumos-photo-plate"},
  }),
  lumos_tech({
    name = "miniaturization-1", icon = TECH .. "module.png", order = "e-c-a",
    prerequisites = {"lumos-precision-parts", "lumos-photo-plates"},
    research_trigger = {type = "craft-item", item = "lumos-precision-part", count = 10},
    effects = {"lumos-science-pack"},
  }),

  -- 2. Living on Lumos
  lumos_tech({
    -- The data recipes are added in prototypes/compact.lua.
    name = "miniaturization-testing", icon = TECH .. "automation-3.png", order = "e-c-a2",
    prerequisites = {"miniaturization-1"}, unit = local_unit(50), effects = {"miniaturization-testing-facility"},
  }),
  lumos_tech({
    name = "lumos-catalysis", icon = TECH .. "advanced-oil-processing.png", order = "e-c-g",
    prerequisites = {"miniaturization-1", "advanced-oil-processing"}, unit = local_unit(100),
    effects = {"lumos-calcination", "lumos-catalyst", "lumos-light-conversion", "lumos-catalyst-washing"},
  }),
  lumos_tech({
    name = "lumos-plastics", icon = TECH .. "plastics.png", order = "e-c-h",
    prerequisites = {"lumos-catalysis"}, unit = local_unit(50), effects = {"lumos-plastic"},
  }),
  lumos_tech({
    name = "lumos-micro-casting", icon = "__space-age__/graphics/technology/foundry.png", order = "e-c-a3",
    prerequisites = {"miniaturization-1"}, unit = local_unit(100),
  }),
  lumos_tech({
    name = "tiny-mech-armor", icon = "__space-age__/graphics/technology/mech-armor.png", order = "e-c-b2",
    prerequisites = {"tiny-exoskeleton-1"}, unit = local_unit(150),
    effects = {{type = "nothing", effect_description = {"technology-effect.tiny-mech-armor"}}},
  }),
  lumos_tech({
    name = "tiny-exoskeleton-1", description = "tiny-exoskeleton",
    icon = TECH .. "exoskeleton-equipment.png", order = "e-c-b",
    prerequisites = {"miniaturization-1"}, unit = local_unit(50), effects = {EXOSKELETON_EFFECT},
  }),
  lumos_tech({
    name = "miniaturization-2", icon = TECH .. "speed-module-2.png", order = "e-c-c",
    prerequisites = {"miniaturization-1"}, unit = local_unit(250),
  }),
  lumos_tech({
    name = "lumos-filament", icon = TECH .. "advanced-material-processing-2.png", order = "e-c-e",
    prerequisites = {"miniaturization-2"},
    research_trigger = {type = "mine-entity", entities = {"lumos-antimony-crystal"}},
  }),
  lumos_tech({
    name = "lumos-ultrafine-parts", icon = TECH .. "speed-module-3.png", order = "e-c-f",
    prerequisites = {"lumos-filament"},
    research_trigger = {type = "craft-item", item = "lumos-antimony-filament", count = 5},
  }),
  lumos_tech({
    name = "tiny-exoskeleton-2", description = "tiny-exoskeleton",
    icon = TECH .. "exoskeleton-equipment.png", order = "e-c-d",
    prerequisites = {"tiny-exoskeleton-1", "miniaturization-2"}, unit = local_unit(200),
    effects = {EXOSKELETON_EFFECT},
  }),
})

-- 3. Taking it home: the endless technology.
do
  local effects = {}
  for _, recipe in ipairs({"lumos-fine-antimony", "lumos-precision-part", "lumos-antimony-filament",
                           "lumos-ultrafine-part", "lumos-fine-antimony-casting", "lumos-antimony-filament-casting"}) do
    effects[#effects + 1] = {type = "change-recipe-productivity", recipe = recipe, change = 0.1}
  end
  local fine_parts = lumos_tech({
    name = "lumos-fine-part-productivity", icon = TECH .. "productivity-module-3.png", order = "e-f",
    prerequisites = {"lumos-ultrafine-parts", "metallurgic-science-pack", "electromagnetic-science-pack"},
    unit = {
      count_formula = "1.5^L*500",
      ingredients = {
        {"automation-science-pack", 1}, {"logistic-science-pack", 1}, {"chemical-science-pack", 1},
        {"space-science-pack", 1}, {"metallurgic-science-pack", 1}, {"electromagnetic-science-pack", 1},
        {"lumos-science-pack", 1},
      },
      time = 60,
    },
    max_level = "infinite",
    upgrade = true,
  })
  fine_parts.effects = effects
  data:extend({fine_parts})
end

if mods["factorissimo-2-notnotmelon"] then
  data:extend({
    {
      type = "technology",
      name = "factorissimo-lumos-integration",
      icon = "__base__/graphics/technology/construction-robotics.png",
      icon_size = 256,
      order = "e-z",
      prerequisites = {"planet-discovery-lumos"},
      unit = {
        count = 1000000,
        ingredients = {{"lumos-science-pack", 1}},
        time = 60,
      },
      effects = {},
    },
  })
end
