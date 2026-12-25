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

data:extend({
  {
    type = "technology",
    name = "planet-discovery-lumos",
    icon = "__base__/graphics/technology/space-science-pack.png",
    icon_size = 256,
    order = "e-b",
    prerequisites = {"rocket-silo"},
    unit = {
      count = 1000,
      ingredients = {
        {"automation-science-pack", 1},
        {"logistic-science-pack",   1},
        {"chemical-science-pack",   1},
        {"space-science-pack",      1},
      },
      time = 60,
    },
    effects = {
      {
        type = "unlock-space-location",
        space_location = "lumos",
        use_icon_overlay_constant = true,
      },
    },
  },

  -- The Lumos tree. Trigger techs follow what a player naturally does on arrival; research
  -- costs gate the step after each one.
  --
  --   planet-discovery-lumos
  --   ├─ lumite-processing  [mine lumite]   → Lumos science pack
  --   │   └─ lumoplating                    → lumoplate
  --   ├─ stibnite-processing [mine stibnite] → antimony plate
  --   │   └─ thermoelectrics (+ lumite)     → thermoelectric generator
  --   └─ smaller-hands (lumoplating + thermoelectrics) → tiny body, micro machines
  --       ├─ tiny-exoskeleton-1, -2         → faster remote bodies
  --       └─ miniaturization-1 [craft precision parts] → testing + research facilities
  --           ├─ structural-analysis [build a testing facility] → machine data
  --           │   └─ foundry-, em-plant-, ... -miniaturization-1  (precision parts)
  --           └─ miniaturization-2          → nano body, nano machines
  --               └─ foundry-, mtf-miniaturization-2              (ultrafine parts)

  {
    type = "technology",
    name = "lumoplating",
    localised_name = {"technology-name.lumoplating"},
    localised_description = {"technology-description.lumoplating"},
    icon = "__base__/graphics/technology/advanced-material-processing.png",
    icon_size = 256,
    order = "e-b-d",
    prerequisites = {"lumite-processing"},
    unit = {
      count = 25,
      ingredients = {{"lumos-science-pack", 1}},
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = "lumoplate"},
    },
  },

})

data:extend({
  {
    type = "technology",
    name = "lumite-processing",
    localised_name = {"technology-name.lumite-processing"},
    localised_description = {"technology-description.lumite-processing"},
    icon = "__base__/graphics/technology/advanced-material-processing.png",
    icon_size = 256,
    order = "e-b-c",
    prerequisites = {"planet-discovery-lumos"},
    research_trigger = {
      type = "mine-entity",
      entities = {"lumite"},
    },
    effects = {
      {type = "unlock-recipe", recipe = "lumos-science-pack"},
    },
  },
  {
    type = "technology",
    name = "stibnite-processing",
    localised_name = {"technology-name.stibnite-processing"},
    localised_description = {"technology-description.stibnite-processing"},
    icon = "__base__/graphics/technology/steel-processing.png",
    icon_size = 256,
    order = "e-b-e",
    prerequisites = {"planet-discovery-lumos"},
    research_trigger = {
      type = "mine-entity",
      entities = {"stibnite"},
    },
    effects = {
      {type = "unlock-recipe", recipe = "stibnite-processing"},
    },
  },

  {
    type = "technology",
    name = "thermoelectrics",
    localised_name = {"technology-name.thermoelectrics"},
    localised_description = {"technology-description.thermoelectrics"},
    icon = "__base__/graphics/technology/electric-energy-acumulators.png",
    icon_size = 256,
    order = "e-b-f",
    prerequisites = {"lumite-processing", "stibnite-processing"},
    unit = {
      count = 25,
      ingredients = {{"lumos-science-pack", 1}},
      time = 30,
    },
    effects = {
      {type = "unlock-recipe", recipe = "thermoelectric-generator"},
    },
  },
  {
    -- Micro machine unlocks are added in prototypes/micro.lua.
    type = "technology",
    name = "smaller-hands",
    localised_name = {"technology-name.smaller-hands"},
    localised_description = {"technology-description.smaller-hands"},
    icon = "__base__/graphics/technology/robotics.png",
    icon_size = 256,
    order = "e-b-g",
    prerequisites = {"lumoplating", "thermoelectrics"},
    unit = {
      count = 50,
      ingredients = {{"lumos-science-pack", 1}},
      time = 60,
    },
    effects = {},
  },
  {
    type = "technology",
    name = "tiny-exoskeleton-1",
    localised_name = {"technology-name.tiny-exoskeleton-1"},
    localised_description = {"technology-description.tiny-exoskeleton"},
    icon = "__base__/graphics/technology/exoskeleton-equipment.png",
    icon_size = 256,
    order = "e-b-h",
    prerequisites = {"smaller-hands"},
    unit = {
      count = 50,
      ingredients = {{"lumos-science-pack", 1}},
      time = 60,
    },
    effects = {{type = "nothing", effect_description = {"technology-effect.tiny-exoskeleton", "60"}}},
  },
  {
    type = "technology",
    name = "tiny-exoskeleton-2",
    localised_name = {"technology-name.tiny-exoskeleton-2"},
    localised_description = {"technology-description.tiny-exoskeleton"},
    icon = "__base__/graphics/technology/exoskeleton-equipment.png",
    icon_size = 256,
    order = "e-b-i",
    prerequisites = {"tiny-exoskeleton-1", "miniaturization-2"},
    unit = {
      count = 200,
      ingredients = {{"lumos-science-pack", 1}},
      time = 60,
    },
    effects = {{type = "nothing", effect_description = {"technology-effect.tiny-exoskeleton", "60"}}},
  },
})

data:extend({
  {
    type = "technology",
    name = "miniaturization-1",
    localised_name = {"technology-name.miniaturization-1"},
    localised_description = {"technology-description.miniaturization-1"},
    icon = "__base__/graphics/technology/module.png",
    icon_size = 256,
    order = "e-c",
    prerequisites = {"smaller-hands"},
    research_trigger = {
      type = "craft-item",
      item = "lumos-precision-part",
      count = 10,
    },
    effects = {
      {type = "unlock-recipe", recipe = "miniaturization-testing-facility"},
      {type = "unlock-recipe", recipe = "miniaturization-research-facility"},
    },
  },

  {
    type = "technology",
    name = "structural-analysis",
    localised_name = {"technology-name.structural-analysis"},
    localised_description = {"technology-description.structural-analysis"},
    icon = "__base__/graphics/technology/research-speed.png",
    icon_size = 256,
    order = "e-c-a",
    prerequisites = {"miniaturization-1"},
    research_trigger = {
      type = "build-entity",
      entity = "miniaturization-testing-facility",
    },
    -- assembler-miniaturization-data is added in data-updates.lua (absent with bobassembly).
    effects = {
      {type = "unlock-recipe", recipe = "foundry-miniaturization-data"},
      {type = "unlock-recipe", recipe = "em-plant-miniaturization-data"},
    },
  },

  {
    type = "technology",
    name = "em-plant-miniaturization-1",
    localised_name = {"technology-name.em-plant-miniaturization-1"},
    localised_description = {"technology-description.em-plant-miniaturization-1"},
    icon = "__base__/graphics/technology/electronics.png",
    icon_size = 256,
    order = "e-f",
    prerequisites = {"structural-analysis"},
    unit = {
      count = 10,
      ingredients = {{"lumos-science-pack", 1}, {"em-plant-miniaturization-data", 1}},
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = "em-plant-mini1"},
    },
  },

  {
    type = "technology",
    name = "foundry-miniaturization-1",
    localised_name = {"technology-name.foundry-miniaturization-1"},
    localised_description = {"technology-description.foundry-miniaturization-1"},
    icon = "__base__/graphics/technology/rocket-silo.png",
    icon_size = 256,
    order = "e-d",
    prerequisites = {"structural-analysis"},
    unit = {
      count = 100,
      ingredients = {{"lumos-science-pack", 1}, {"foundry-miniaturization-data", 1}},
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = "foundry-mini1"},
    },
  },

  {
    type = "technology",
    name = "miniaturization-2",
    localised_name = {"technology-name.miniaturization-2"},
    localised_description = {"technology-description.miniaturization-2"},
    icon = "__base__/graphics/technology/speed-module-2.png",
    icon_size = 256,
    order = "e-h",
    prerequisites = {"structural-analysis"},
    unit = {
      count = 500,
      ingredients = {{"lumos-science-pack", 1}},
      time = 60,
    },
    effects = {},
  },

  {
    type = "technology",
    name = "foundry-miniaturization-2",
    localised_name = {"technology-name.foundry-miniaturization-2"},
    localised_description = {"technology-description.foundry-miniaturization-2"},
    icon = "__base__/graphics/technology/productivity-module-3.png",
    icon_size = 256,
    order = "e-i",
    prerequisites = {"miniaturization-2", "foundry-miniaturization-1"},
    unit = {
      count = 50,
      ingredients = {{"lumos-science-pack", 1}, {"foundry-miniaturization-data", 1}},
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = "foundry-mini2"},
    },
  },

  {
    type = "technology",
    name = "mtf-miniaturization-1",
    localised_name = {"technology-name.mtf-miniaturization-1"},
    localised_description = {"technology-description.mtf-miniaturization-1"},
    icon = "__base__/graphics/technology/productivity-module-2.png",
    icon_size = 256,
    order = "e-o",
    prerequisites = {"miniaturization-1"},
    unit = {
      count = 50,
      ingredients = {{"lumos-science-pack", 1}},
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = "miniaturization-testing-facility-mini1"},
    },
  },

  {
    type = "technology",
    name = "mtf-miniaturization-2",
    localised_name = {"technology-name.mtf-miniaturization-2"},
    localised_description = {"technology-description.mtf-miniaturization-2"},
    icon = "__base__/graphics/technology/productivity-module-3.png",
    icon_size = 256,
    order = "e-p",
    prerequisites = {"miniaturization-2", "mtf-miniaturization-1"},
    unit = {
      count = 200,
      ingredients = {{"lumos-science-pack", 1}},
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = "miniaturization-testing-facility-mini2"},
    },
  },

  {
    type = "technology",
    name = "chem-plant-miniaturization-1",
    localised_name = {"technology-name.chem-plant-miniaturization-1"},
    localised_description = {"technology-description.chem-plant-miniaturization-1"},
    icon = "__base__/graphics/technology/chemical-science-pack.png",
    icon_size = 256,
    order = "e-k",
    prerequisites = {"miniaturization-1"},
    unit = {
      count = 10,
      ingredients = {{"lumos-science-pack", 1}},
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = "chem-plant-mini1"},
    },
  },
})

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

if not mods["bobassembly"] then
  data:extend({
    {
      type = "technology",
      name = "assembler-miniaturization-1",
      localised_name = {"technology-name.assembler-miniaturization-1"},
      localised_description = {"technology-description.assembler-miniaturization-1"},
      icon = "__base__/graphics/technology/automation-3.png",
      icon_size = 256,
      order = "e-e",
      prerequisites = {"structural-analysis"},
      unit = {
        count = 10,
        ingredients = {{"lumos-science-pack", 1}},
        time = 60,
      },
      effects = {
        {type = "unlock-recipe", recipe = "assembler-mini1"},
      },
    },
  })
end

if mods["bobassembly"] and data.raw["assembling-machine"]["bob-assembling-machine-6"] then
  data:extend({
    {
      type = "technology",
      name = "bob-am6-miniaturization-1",
      localised_name = {"technology-name.bob-am6-miniaturization-1"},
      localised_description = {"technology-description.bob-am6-miniaturization-1"},
      icon = "__base__/graphics/technology/bulk-inserter.png",
      icon_size = 256,
      order = "e-j",
      prerequisites = {"miniaturization-1"},
      unit = {
        count = 10,
        ingredients = {{"lumos-science-pack", 1}},
        time = 60,
      },
      effects = {
        {type = "unlock-recipe", recipe = "bob-am6-mini1"},
      },
    },
  })
end

if mods["bobassembly"] and data.raw["assembling-machine"]["bob-chemical-plant-4"] then
  data:extend({
    {
      type = "technology",
      name = "bob-chem4-miniaturization-1",
      localised_name = {"technology-name.bob-chem4-miniaturization-1"},
      localised_description = {"technology-description.bob-chem4-miniaturization-1"},
      icon = "__base__/graphics/technology/chemical-science-pack.png",
      icon_size = 256,
      order = "e-l",
      prerequisites = {"chem-plant-miniaturization-1"},
      unit = {
        count = 10,
        ingredients = {{"lumos-science-pack", 1}},
        time = 60,
      },
      effects = {
        {type = "unlock-recipe", recipe = "bob-chem4-mini1"},
      },
    },
  })
end
