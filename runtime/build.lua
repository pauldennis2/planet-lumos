-- Everything that happens when something is built. Filtered, so other entities cost nothing.

local scale = require("runtime.scale")
local power = require("runtime.power")
local glow  = require("runtime.glow")

local M = {}

local function on_built(entity)
  if not (entity and entity.valid) then return end
  entity = scale.normalize(entity)
  power.apply(entity)
  glow.add(entity)
end

function M.register_events()
  local filters = {{filter = "name", name = "thermoelectric-generator"}}
  for name in pairs(scale.BASE) do filters[#filters + 1] = {filter = "name", name = name} end
  for _, kind in ipairs(glow.TYPES) do filters[#filters + 1] = {filter = "type", type = kind} end
  for _, event in ipairs({"on_built_entity", "on_robot_built_entity", "script_raised_built", "script_raised_revive"}) do
    script.on_event(defines.events[event], function(e) on_built(e.entity) end, filters)
  end
  script.on_event(defines.events.on_entity_cloned, function(e) on_built(e.destination) end, filters)
  -- Copying settings between generators would copy the output as well.
  script.on_event(defines.events.on_entity_settings_pasted, function(e) power.apply(e.destination) end)
end

return M
