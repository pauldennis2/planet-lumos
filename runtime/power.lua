-- Better quality thermoelectric generators and thermocouples give more power. The engine does
-- not scale this entity type by itself, so it is set once when one is built (build.lua). No
-- per-tick work.

local M = {}

local GENERATORS = {"thermoelectric-generator", "lumos-micro-thermocouple", "lumos-nano--lumos-micro-thermocouple"}
local IS_GENERATOR = {}
for _, name in ipairs(GENERATORS) do IS_GENERATOR[name] = true end

function M.apply(entity)
  if not (entity and entity.valid and IS_GENERATOR[entity.name]) then return end
  entity.power_production = entity.prototype.get_max_energy_production("normal") * entity.quality.default_multiplier
end

-- For generators built before this existed.
function M.update_all()
  for _, surface in pairs(game.surfaces) do
    for _, entity in pairs(surface.find_entities_filtered({name = GENERATORS})) do M.apply(entity) end
  end
end

return M
