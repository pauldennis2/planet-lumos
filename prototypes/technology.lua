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

  -- Early Lumos tree. Trigger techs follow what a player naturally does on arrival
  -- (place the gifted lamps, mine lumite, build the first testing facility); research
  -- costs gate the step after each one.
  --
  --   planet-discovery-lumos
  --   ├─ lumos-illumination   [build a big lamp]  → big lamp
  --   │   └─ shadow-generation (+ lumite-processing) → shadow generator
  --   ├─ lumite-processing    [mine lumite]       → Lumos science pack
  --   │   └─ lumoplating                          → lumoplate
  --   │       └─ miniaturization-1                → testing + research facilities
  --   │           └─ structural-analysis [build a testing facility] → machine data
  --   └─ stibnite-processing  [mine stibnite]     → antimony plate
  --
  -- lumos-illumination hangs off discovery, not lumoplating: players place the gifted
  -- lamps right after landing, before mining any lumite or researching anything, and a
  -- trigger only counts once its prerequisites are researched.

  {
    type = "technology",
    name = "lumos-illumination",
    localised_name = {"technology-name.lumos-illumination"},
    localised_description = {"technology-description.lumos-illumination"},
    icon = "__base__/graphics/technology/lamp.png",
    icon_size = 256,
    order = "e-b-a",
    prerequisites = {"planet-discovery-lumos"},
    research_trigger = {
      type = "build-entity",
      entity = "big-lamp",
    },
    effects = {
      {type = "unlock-recipe", recipe = "big-lamp"},
    },
  },

  {
    type = "technology",
    name = "shadow-generation",
    localised_name = {"technology-name.shadow-generation"},
    localised_description = {"technology-description.shadow-generation"},
    icon = "__base__/graphics/technology/solar-energy.png",
    icon_size = 256,
    order = "e-b-b",
    prerequisites = {"lumos-illumination", "lumite-processing"},
    unit = {
      count = 50,
      ingredients = {{"lumos-science-pack", 1}},
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = "shadow-generator"},
    },
  },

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
    prerequisites = {"lumoplating"},
    unit = {
      count = 50,
      ingredients = {{"lumos-science-pack", 1}},
      time = 60,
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
    prerequisites = {"miniaturization-1", "lumoplating"},
    unit = {
      count = 2000,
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
    name = "shadow-generator-miniaturization-1",
    localised_name = {"technology-name.shadow-generator-miniaturization-1"},
    localised_description = {"technology-description.shadow-generator-miniaturization-1"},
    icon = "__base__/graphics/technology/electric-energy-distribution-1.png",
    icon_size = 256,
    order = "e-q",
    prerequisites = {"miniaturization-1", "shadow-generation"},
    unit = {
      count = 30,
      ingredients = {{"lumos-science-pack", 1}},
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = "shadow-generator-mini1"},
    },
  },

  {
    type = "technology",
    name = "shadow-generator-miniaturization-2",
    localised_name = {"technology-name.shadow-generator-miniaturization-2"},
    localised_description = {"technology-description.shadow-generator-miniaturization-2"},
    icon = "__base__/graphics/technology/electric-energy-distribution-2.png",
    icon_size = 256,
    order = "e-r",
    prerequisites = {"miniaturization-2", "shadow-generator-miniaturization-1"},
    unit = {
      count = 100,
      ingredients = {{"lumos-science-pack", 1}},
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = "shadow-generator-mini2"},
    },
  },

  {
    type = "technology",
    name = "big-lamp-miniaturization-1",
    localised_name = {"technology-name.big-lamp-miniaturization-1"},
    localised_description = {"technology-description.big-lamp-miniaturization-1"},
    icon = "__base__/graphics/technology/electric-energy-distribution-1.png",
    icon_size = 256,
    order = "e-m",
    prerequisites = {"miniaturization-1", "lumos-illumination"},
    unit = {
      count = 20,
      ingredients = {{"lumos-science-pack", 1}},
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = "big-lamp-mini1"},
    },
  },

  {
    type = "technology",
    name = "big-lamp-miniaturization-2",
    localised_name = {"technology-name.big-lamp-miniaturization-2"},
    localised_description = {"technology-description.big-lamp-miniaturization-2"},
    icon = "__base__/graphics/technology/electric-energy-distribution-2.png",
    icon_size = 256,
    order = "e-n",
    prerequisites = {"miniaturization-2", "big-lamp-miniaturization-1"},
    unit = {
      count = 50,
      ingredients = {{"lumos-science-pack", 1}},
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = "big-lamp-mini2"},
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
