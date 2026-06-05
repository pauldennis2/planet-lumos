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
