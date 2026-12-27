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
do
  local compact = require("shared.compact")
  local packs = {"lumos-science-pack"}
  for _, m in ipairs(compact.MACHINES) do
    local name = m.data .. compact.DATA_SUFFIX
    if m.sacrifice and data.raw["tool"][name] then packs[#packs + 1] = name end
  end
  for _, lab in pairs(data.raw["lab"]) do
    local has = {}
    for _, input in ipairs(lab.inputs) do has[input] = true end
    for _, pack in ipairs(packs) do
      if not has[pack] then table.insert(lab.inputs, pack) end
    end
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

-- Roasting stibnite gives two things, and ordinary furnaces have one slot for products. Only adds
-- slots, and only to furnaces that smelt. Before the low-power copies below, so those match.
for _, furnace in pairs(data.raw["furnace"]) do
  for _, category in pairs(furnace.crafting_categories) do
    if category == "smelting" then furnace.result_inventory_size = math.max(furnace.result_inventory_size, 2) end
  end
end

-- ── Ordinary machines at crack scale ─────────────────────────────────────────
-- Hidden copies that use watts instead of kilowatts; see shared/scale.lua. Made last, so they
-- match what other mods did to the originals.
do
  local scale = require("shared.scale")
  local SI = {[""] = 1, k = 1e3, K = 1e3, M = 1e6, G = 1e9, T = 1e12}

  local function scaled(value, factor)
    local number, prefix, unit = value:match("^%s*([%d%.]+)%s*([kKMGT]?)([JW])$")
    if not number then return value end
    return string.format("%.9f", tonumber(number) * SI[prefix] * factor) .. unit
  end

  local function add(base, level)
    local result = base.minable and (base.minable.result or base.minable.results and #base.minable.results == 1
                                     and base.minable.results[1].name)
    if not result or not data.raw["item"][result] then return end
    -- A shallow copy: graphics stay shared, and every table changed below is replaced.
    local e = {}
    for k, v in pairs(base) do e[k] = v end
    e.name                       = scale.PREFIX[level] .. base.name
    e.localised_name             = base.localised_name or {"entity-name." .. base.name}
    e.localised_description      = base.localised_description or {"?", {"entity-description." .. base.name}, ""}
    e.hidden                     = true
    e.hidden_in_factoriopedia    = true
    e.next_upgrade               = nil
    e.placeable_by               = {item = result, count = 1}
    e.flags                      = table.deepcopy(base.flags or {})
    table.insert(e.flags, "not-in-made-in")
    for _, key in ipairs({"energy_usage", "energy_usage_per_tick", "energy_per_movement", "energy_per_rotation",
                          "energy_production"}) do
      if type(e[key]) == "string" then e[key] = scaled(e[key], scale.ENERGY[level]) end
    end
    e.energy_source = table.deepcopy(base.energy_source)
    for _, key in ipairs({"drain", "buffer_capacity", "input_flow_limit", "output_flow_limit"}) do
      if e.energy_source[key] then e.energy_source[key] = scaled(e.energy_source[key], scale.ENERGY[level]) end
    end
    data:extend({e})
    return e
  end

  local bases = {
    data.raw["mining-drill"]["electric-mining-drill"],
    data.raw["assembling-machine"]["assembling-machine-1"],
    data.raw["assembling-machine"]["assembling-machine-2"],
    data.raw["assembling-machine"]["assembling-machine-3"],
    data.raw["beacon"]["beacon"],
    data.raw["lamp"]["small-lamp"],
    data.raw["furnace"]["electric-furnace"],
  }
  -- Turns processing units from the ruins into green circuits.
  if data.raw["furnace"]["recycler"] then bases[#bases + 1] = data.raw["furnace"]["recycler"] end
  for _, inserter in pairs(data.raw["inserter"]) do
    if not inserter.hidden and inserter.energy_source.type == "electric" then bases[#bases + 1] = inserter end
  end
  for _, base in ipairs(bases) do
    for level = 1, 2 do add(base, level) end
  end

  -- The special machines are already at the first level's scale. Presses and foundries make
  -- other things further down.
  scale = {PREFIX = scale.PREFIX, ENERGY = {1, scale.ENERGY[2] / scale.ENERGY[1]}}
  add(data.raw["assembling-machine"]["lumos-micro-press"], 2).crafting_categories = {"lumos-nano-press"}
  add(data.raw["assembling-machine"]["lumos-micro-foundry"], 2).crafting_categories = {"lumos-nano-casting"}
  add(data.raw["electric-energy-interface"]["lumos-micro-thermocouple"], 2)

  -- Remote bodies craft by hand whatever you can.
  local own = data.raw["character"]["character"]
  for _, name in ipairs({"lumos-tiny-body", "lumos-nano-body"}) do
    data.raw["character"][name].crafting_categories = table.deepcopy(own.crafting_categories)
  end
end
