-- The hoist at the microverse entrance. Taking the old one apart shows how it worked; a repair
-- site then appears at the entrance. The site is an assembling machine that turns materials
-- into progress. When it is done, the entrance opens for materials.

local M = {}

M.FIND_TECH = "lumos-old-hoist"
M.DONE_TECH = "lumos-hoist"
M.INTERVAL  = 60
local STEPS = require("shared.hoist").STEPS
local SITE, HOIST = "lumos-hoist-site", "lumos-hoist"

-- storage.hoist = {site = entity, text = render object, hoist = entity}
local function state()
  storage.hoist = storage.hoist or {}
  return storage.hoist
end

local function valid(object) return object and object.valid end

local function place(name, inside, position)
  local surface = inside.surface
  local pos = position or surface.find_non_colliding_position(name, {inside.position.x - 5, inside.position.y - 1}, 20, 0.5)
  local e = pos and surface.create_entity({name = name, position = pos, force = inside.force})
  if e then e.destructible = false end
  return e
end

local function caption(done)
  return {"lumos-micro.hoist-progress", done, STEPS}
end

-- Brings the hoist in line with what has been researched. Safe to call at any time.
function M.update(inside)
  if not valid(inside) then return end
  local techs, s = inside.force.technologies, state()
  if techs[M.DONE_TECH].researched then
    if valid(s.hoist) then return end
    local position
    if valid(s.site) then
      position = s.site.position
      for _, stack in pairs(s.site.get_inventory(defines.inventory.crafter_input).get_contents()) do
        inside.surface.spill_item_stack({position = position, stack = stack, enable_looted = true})
      end
      s.site.destroy()
    end
    if valid(s.text) then s.text.destroy() end
    s.site, s.text = nil, nil
    s.hoist = place(HOIST, inside, position)
    if s.hoist then
      rendering.draw_light({
        sprite = "utility/light_medium", target = s.hoist, surface = inside.surface,
        color = {r = 1, g = 0.89, b = 0.63}, scale = 1, intensity = 0.7,
      })
    end
  elseif techs[M.FIND_TECH].researched and not valid(s.site) then
    s.site = place(SITE, inside)
    if s.site then
      s.done = 0
      s.text = rendering.draw_text({
        text = caption(0), surface = inside.surface, target = {entity = s.site, offset = {0, -2.6}},
        color = {r = 1, g = 0.89, b = 0.63}, scale = 1.2, alignment = "center",
      })
      inside.force.print({"lumos-micro.hoist-site"})
    end
  end
end

function M.poll()
  local s = storage.hoist
  if not (s and valid(s.site)) then return end
  local done = s.site.products_finished
  if done == s.done then return end
  s.done = done
  if done >= STEPS then
    s.site.force.print({"lumos-micro.hoist-done"})
    s.site.force.script_trigger_research(M.DONE_TECH)  -- comes back through M.update
  elseif valid(s.text) then
    s.text.text = caption(done)
  end
end

return M
