-- The way out of a microverse, on the inside. The first one starts out broken: a player can walk
-- through it, but there is no hoist to move materials. Taking the old hoist apart shows how it
-- worked, and then the exit can be repaired: it is an assembling machine that turns materials into
-- progress. The working exit is a container that shows the slots of the entrance outside.

local M = {}

M.BROKEN    = "lumos-microverse-exit-broken"
M.FIND_TECH = "lumos-old-hoist"
M.DONE_TECH = "lumos-hoist"
M.INTERVAL  = 60
local STEPS = require("shared.exit").STEPS
local LAMP  = {r = 1, g = 0.89, b = 0.63}

-- storage.repair = {exit = entity, done = steps finished, before = steps done on an earlier exit,
--                   text = render object}. Only exists while an exit is under repair.

local function valid(object) return object and object.valid end

local function caption(done)
  return {"lumos-micro.hoist-progress", done, STEPS}
end

local function end_repair()
  local repair = storage.repair
  if repair and valid(repair.text) then repair.text.destroy() end
  storage.repair = nil
end

local function allow_repair(entity)
  entity.disabled_by_script = false
  entity.custom_status      = nil
  -- Up to 0.0.7's test versions the site was a machine of its own; storage.hoist is its progress.
  local before = storage.hoist and storage.hoist.done or 0
  storage.hoist = nil
  storage.repair = {
    exit = entity, before = before, done = before,
    text = rendering.draw_text({
      text = caption(before), surface = entity.surface, target = {entity = entity, offset = {0, -4.6}},
      color = LAMP, scale = 1.2, alignment = "center",
    }),
  }
  entity.force.print({"lumos-micro.hoist-site"})
end

-- Brings rec.inside in line with what has been researched. Safe to call at any time.
--   rec: {outside = entrance, inside = exit}, working: name of the working exit
function M.update(rec, surface, working, can_break)
  local force = game.forces["player"]
  local broken = can_break and not force.technologies[M.DONE_TECH].researched
  local wanted, position = broken and M.BROKEN or working, nil

  local old = rec.inside
  if valid(old) and old.name ~= wanted then
    position = old.position
    if old.name == M.BROKEN then
      for _, stack in pairs(old.get_inventory(defines.inventory.crafter_input).get_contents()) do
        surface.spill_item_stack({position = {position.x, position.y + 2}, stack = stack, enable_looted = true})
      end
      end_repair()
    end
    old.destroy()
  end

  if not valid(rec.inside) then
    -- Exactly where the last one was, if there was one.
    local spot = position or surface.find_non_colliding_position(wanted, {0, 0}, 40, 1)
    if not spot then return end
    local entity = surface.create_entity({name = wanted, position = spot, force = force})
    entity.destructible = false
    entity.minable_flag = false
    rec.inside = entity
    if broken then
      entity.disabled_by_script = true
      entity.custom_status = {diode = defines.entity_status_diode.red, label = {"lumos-micro.hoist-missing"}}
    end
    rendering.draw_light({
      sprite = "utility/light_medium", target = entity, surface = surface,
      color = LAMP, scale = broken and 1 or 2, intensity = broken and 0.4 or 0.8,
    })
  end

  if not broken then
    storage.hoist = nil
    if valid(rec.outside) then
      rec.inside.proxy_target_entity    = rec.outside
      rec.inside.proxy_target_inventory = defines.inventory.chest
    end
  elseif force.technologies[M.FIND_TECH].researched and not storage.repair then
    allow_repair(rec.inside)
  end
end

function M.poll()
  local repair = storage.repair
  if not (repair and valid(repair.exit)) then return end
  local done = repair.before + repair.exit.products_finished
  if done == repair.done then return end
  repair.done = done
  if done >= STEPS then
    local force = repair.exit.force
    force.print({"lumos-micro.hoist-done"})
    force.script_trigger_research(M.DONE_TECH)  -- comes back through M.update
  elseif valid(repair.text) then
    repair.text.text = caption(done)
  end
end

return M
