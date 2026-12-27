-- Lava on Lumos became a fluid of its own, with its own recipes. Change what is in the pipes and
-- which recipes foundries there use, so existing iron and copper production keeps running.
for _, force in pairs(game.forces) do
  force.reset_technology_effects()
end

local lumos = game.surfaces["lumos"]
if lumos then
  local RECIPES = {
    ["molten-iron-from-lava"]   = "lumos-molten-iron",
    ["molten-copper-from-lava"] = "lumos-molten-copper",
  }
  for _, machine in pairs(lumos.find_entities_filtered({type = "assembling-machine"})) do
    local recipe, quality = machine.get_recipe()
    local new = recipe and RECIPES[recipe.name]
    if new then
      for _, stack in pairs(machine.set_recipe(new, quality)) do
        lumos.spill_item_stack({position = machine.position, stack = stack, force = machine.force, allow_belts = false})
      end
    end
  end
  for _, holder in pairs(lumos.find_entities_filtered({
    type = {"pipe", "pipe-to-ground", "storage-tank", "pump", "offshore-pump", "infinity-pipe"}})) do
    for i = 1, holder.fluids_count do
      local fluid = holder.get_fluid(i)
      if fluid and fluid.name == "lava" then
        local segment = holder.get_fluid_segment_fluid(i)
        if segment then
          holder.set_fluid_segment_fluid(i, {name = "lumos-lava", amount = segment.amount})
        else
          holder.set_fluid(i, {name = "lumos-lava", amount = fluid.amount})
        end
      end
    end
  end
end
