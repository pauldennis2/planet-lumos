-- Better quality thermoelectric generators and thermocouples give more power. The engine does
-- not scale this entity type by itself, so it is set once when one is built. No per-tick work.

local M = {}

local GENERATORS = {"thermoelectric-generator", "lumos-micro-thermocouple", "lumos-nano-thermocouple"}
local IS_GENERATOR, FILTERS = {}, {}
for i, name in ipairs(GENERATORS) do
  IS_GENERATOR[name] = true
  FILTERS[i] = {filter = "name", name = name}
end

local function apply(entity)
  if not (entity and entity.valid and IS_GENERATOR[entity.name]) then return end
  entity.power_production = entity.prototype.get_max_energy_production("normal") * entity.quality.default_multiplier
end

-- For generators built before this existed.
function M.update_all()
  for _, surface in pairs(game.surfaces) do
    for _, entity in pairs(surface.find_entities_filtered({name = GENERATORS})) do apply(entity) end
  end
end

function M.register_events()
  for _, event in ipairs({"on_built_entity", "on_robot_built_entity", "script_raised_built", "script_raised_revive"}) do
    script.on_event(defines.events[event], function(e) apply(e.entity) end, FILTERS)
  end
  script.on_event(defines.events.on_entity_cloned, function(e) apply(e.destination) end, FILTERS)
  -- Copying settings between generators would copy the output as well.
  script.on_event(defines.events.on_entity_settings_pasted, function(e) apply(e.destination) end)
end

return M
