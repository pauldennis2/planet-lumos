-- Ordinary machines work inside the cracks, but have to run on watts there. Each has a hidden
-- low-power version per level, made in data-final-fixes.lua and swapped in on build by
-- runtime/scale.lua. Its name is the prefix of the level plus the name of the ordinary machine.
return {
  PREFIX = {"lumos-micro--", "lumos-nano--"},
  ENERGY = {1 / 1000, 1 / 75000},
}
