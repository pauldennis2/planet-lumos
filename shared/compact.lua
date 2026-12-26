-- Compact machines: items, recipes, technologies and the data packs needed to research them.
--
--   item    the compact machine              base  what it is built from
--   tier    1 = precision, 2 = ultrafine     tech  technology that unlocks it
--   packs   science packs needed besides the common ones
--   data    prefix of the data pack it needs; the testing facility makes that from `sacrifice`
-- Entries whose base machine does not exist (Bob's mods) are skipped.
return {
  DATA_SUFFIX      = "-miniaturization-data",
  DATA_PER_MACHINE = 50,  -- at 250 packs per technology, that is five machines
  ACID_PER_MACHINE = 200,
  MACHINES = {
    {item = "foundry-mini1",    base = "foundry", tier = 1, tech = "foundry-miniaturization-1",
     packs = {"metallurgic-science-pack"}, data = "foundry", sacrifice = "foundry"},
    {item = "foundry-mini2",    base = "foundry-mini1", tier = 2, tech = "foundry-miniaturization-2",
     packs = {"metallurgic-science-pack"}, data = "foundry", after = "foundry-miniaturization-1"},
    {item = "em-plant-mini1",   base = "electromagnetic-plant", tier = 1, tech = "em-plant-miniaturization-1",
     packs = {"electromagnetic-science-pack"}, data = "em-plant",
     sacrifice = "electromagnetic-plant"},
    {item = "chem-plant-mini1", base = "chemical-plant", tier = 1, tech = "chem-plant-miniaturization-1",
     packs = {}, data = "chem-plant", sacrifice = "chemical-plant"},
    {item = "assembler-mini1",  base = "assembling-machine-3", tier = 1, tech = "assembler-miniaturization-1",
     packs = {}, data = "assembler", sacrifice = "assembling-machine-3", without_mod = "bobassembly"},
    {item = "bob-am6-mini1",    base = "bob-assembling-machine-6", tier = 1, tech = "bob-am6-miniaturization-1",
     packs = {}, data = "bob-am6", sacrifice = "bob-assembling-machine-6"},
    {item = "bob-chem4-mini1",  base = "bob-chemical-plant-4", tier = 1, tech = "bob-chem4-miniaturization-1",
     packs = {}, data = "bob-chem4", sacrifice = "bob-chemical-plant-4"},
  },
}
