-- Better quality thermoelectric generators and thermocouples give more power. The engine does
-- not scale this entity type by itself, so it is set once when one is built. No per-tick work.

local scale = require("runtime.scale")

local M = {}

local GENERATORS = {"thermoelectric-generator", "lumos-micro-thermocouple", "lumos-nano--lumos-micro-thermocouple"}
local IS_GENERATOR = {}
for _, name in ipairs(GENERATORS) do IS_GENERATOR[name] = true end

local function apply(entity)
  if not (entity and entity.valid and IS_GENERATOR[entity.name]) then return end
  entity.power_production = entity.prototype.get_max_energy_production("normal") * entity.quality.default_multiplier
end

local function on_built(entity)
  if entity and entity.valid then apply(scale.normalize(entity)) end
end

-- For generators built before this existed.
function M.update_all()
  for _, surface in pairs(game.surfaces) do
    for _, entity in pairs(surface.find_entities_filtered({name = GENERATORS})) do apply(entity) end
  end
end

function M.register_events()
  -- Only these machines raise the events below; everything else costs nothing.
  local filters = {{filter = "name", name = "thermoelectric-generator"}}
  for name in pairs(scale.BASE) do filters[#filters + 1] = {filter = "name", name = name} end
  for _, event in ipairs({"on_built_entity", "on_robot_built_entity", "script_raised_built", "script_raised_revive"}) do
    script.on_event(defines.events[event], function(e) on_built(e.entity) end, filters)
  end
  script.on_event(defines.events.on_entity_cloned, function(e) on_built(e.destination) end, filters)
  -- Copying settings between generators would copy the output as well.
  script.on_event(defines.events.on_entity_settings_pasted, function(e) apply(e.destination) end)
end

return M
