-- Compact machines: one table used by the data stage (items, recipes, technologies) and by
-- the runtime (teardowns at the crack).
--
--   item      the compact machine              base    what it is built from
--   tier      1 = precision, 2 = ultrafine     tech    technology that unlocks it
--   packs     science packs needed besides the common ones
--   teardown  the full-size machine to take apart first (tier 1 only)
-- Entries whose base machine does not exist (Bob's mods) are skipped.
return {
  TEARDOWN_COUNT  = 5,
  TEARDOWN_PREFIX = "lumos-teardown-",
  MACHINES = {
    {item = "foundry-mini1",    base = "foundry", tier = 1, tech = "foundry-miniaturization-1",
     packs = {"metallurgic-science-pack"}, teardown = "foundry"},
    {item = "foundry-mini2",    base = "foundry-mini1", tier = 2, tech = "foundry-miniaturization-2",
     packs = {"metallurgic-science-pack"}, after = "foundry-miniaturization-1"},
    {item = "em-plant-mini1",   base = "electromagnetic-plant", tier = 1, tech = "em-plant-miniaturization-1",
     packs = {"electromagnetic-science-pack"}, teardown = "electromagnetic-plant"},
    {item = "chem-plant-mini1", base = "chemical-plant", tier = 1, tech = "chem-plant-miniaturization-1",
     packs = {}, teardown = "chemical-plant"},
    {item = "assembler-mini1",  base = "assembling-machine-3", tier = 1, tech = "assembler-miniaturization-1",
     packs = {}, teardown = "assembling-machine-3", without_mod = "bobassembly"},
    {item = "bob-am6-mini1",    base = "bob-assembling-machine-6", tier = 1, tech = "bob-am6-miniaturization-1",
     packs = {}, teardown = "bob-assembling-machine-6"},
    {item = "bob-chem4-mini1",  base = "bob-chemical-plant-4", tier = 1, tech = "bob-chem4-miniaturization-1",
     packs = {}, teardown = "bob-chemical-plant-4"},
  },
}
