-- Swaps ordinary machines for their low-power version when they are built inside a crack, and
-- back when a blueprint puts such a version anywhere else. Runs once per build, never per tick.

local PREFIX = require("shared.scale").PREFIX

local M = {}

-- [any version's name] = name of the ordinary machine
M.BASE = {}
for name in pairs(prototypes.entity) do
  for _, prefix in ipairs(PREFIX) do
    if name:sub(1, #prefix) == prefix then
      local base = name:sub(#prefix + 1)
      M.BASE[name], M.BASE[base] = base, base
    end
  end
end

-- The version of a machine that belongs on a surface.
function M.name_for(surface, name)
  local base = M.BASE[name]
  if not base then return name end
  local prefix = PREFIX[surface.get_property("lumos-scale")]
  return prefix and prototypes.entity[prefix .. base] and prefix .. base or base
end

-- Returns the entity to go on with, which may be a new one.
function M.normalize(entity)
  local wanted = M.name_for(entity.surface, entity.name)
  if wanted == entity.name then return entity end
  local old_unit = entity.unit_number
  local new = entity.surface.create_entity({
    name = wanted, position = entity.position, direction = entity.direction, mirror = entity.mirroring,
    quality = entity.quality, force = entity.force,
    fast_replace = true, spill = false, create_build_effect_smoke = false,
  })
  if not new then return entity end
  -- Machines without a fast-replace group end up on top of each other instead.
  if entity.valid and entity.unit_number == old_unit and entity ~= new then
    new.copy_settings(entity)
    entity.destroy()
  end
  return new
end

return M
