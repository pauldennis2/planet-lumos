-- Block standard small lamps on Lumos. Big lamps are built for it; small lamps are not.
-- Done in final-fixes so entity.lua's big-lamp copy (from small-lamp) already exists
-- and won't inherit this restriction.
data.raw["lamp"]["small-lamp"].surface_conditions = {{property = "lumos-surface", max = 0}}

-- Block nuclear power on Lumos. Thermal instability makes reactor operation unsafe.
data.raw["reactor"]["nuclear-reactor"].surface_conditions = {{property = "lumos-surface", max = 0}}
data.raw["boiler"]["heat-exchanger"].surface_conditions = {{property = "lumos-surface", max = 0}}
data.raw["heat-pipe"]["heat-pipe"].surface_conditions = {{property = "lumos-surface", max = 0}}

-- Block fusion power on Lumos. Extreme ambient temperatures prevent containment.
data.raw["fusion-reactor"]["fusion-reactor"].surface_conditions = {{property = "lumos-surface", max = 0}}
data.raw["fusion-generator"]["fusion-generator"].surface_conditions = {{property = "lumos-surface", max = 0}}

-- Block factory buildings on Lumos until the integration tech is researched.
-- Uses a dedicated surface property flipped to 1 by control.lua on research completion.
if mods["factorissimo-2-notnotmelon"] then
  local factory_cond = {{property = "lumos-factory-allowed", min = 1}}
  for _, name in ipairs({"factory-1", "factory-2", "factory-3", "space-factory-1", "space-factory-2", "space-factory-3"}) do
    if data.raw["storage-tank"][name] then
      data.raw["storage-tank"][name].surface_conditions = factory_cond
    end
  end
end

-- Runs after all mods, so catches every lab regardless of load order.
-- Guard against shared input tables (shallow-copied labs would get duplicate entries).
for _, lab in pairs(data.raw["lab"]) do
  local already_has = false
  for _, input in ipairs(lab.inputs) do
    if input == "lumos-science-pack" then
      already_has = true
      break
    end
  end
  if not already_has then
    table.insert(lab.inputs, "lumos-science-pack")
  end
end

-- Inert night vision copies, swapped in by control.lua while a player is on Lumos so that
-- night vision can't cut through the darkness. One copy per night-vision-equipment
-- prototype (including other mods' variants, e.g. a Mk2), named "lumos-inert-<original>",
-- so each copy restores to exactly the equipment it replaced. Same shape and categories,
-- so the swap always fits in the same grid position. Removing one by hand returns the
-- original item. darkness_to_turn_on = 1 means it never activates (Lumos' darkness is
-- capped below 1 by min_brightness).
do
  local INERT_PREFIX = "lumos-inert-"
  local inert = {}
  for name, nv in pairs(data.raw["night-vision-equipment"]) do
    if name:sub(1, #INERT_PREFIX) ~= INERT_PREFIX then
      local copy = table.deepcopy(nv)
      copy.name                = INERT_PREFIX .. name
      copy.localised_name      = {"equipment-name.lumos-inert-night-vision",
                                  nv.localised_name or {"equipment-name." .. name}}
      copy.localised_description = {"equipment-description.lumos-inert-night-vision"}
      copy.take_result         = nv.take_result or name
      copy.darkness_to_turn_on = 1
      copy.sunglasses          = false
      copy.activate_sound      = nil
      copy.deactivate_sound    = nil
      copy.hidden              = true
      inert[#inert + 1] = copy
    end
  end
  if #inert > 0 then data:extend(inert) end
end
