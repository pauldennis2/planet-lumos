local cargo_bay_mk2 = table.deepcopy(data.raw["cargo-bay"]["cargo-bay"])
cargo_bay_mk2.name    = "cargo-bay-mk2"
cargo_bay_mk2.minable = {mining_time = 1, result = "cargo-bay-mk2"}

local base_hatch = table.deepcopy(cargo_bay_mk2.hatch_definitions[1])
cargo_bay_mk2.hatch_definitions = {}
for _, x in ipairs({-1.5, -0.5, 0.5, 1.5}) do
  local h = table.deepcopy(base_hatch)
  h.offset = {x, -1.5}
  table.insert(cargo_bay_mk2.hatch_definitions, h)
end

data:extend({cargo_bay_mk2})

local function scale_fluid_boxes(fluid_boxes, sx, sy, new_w, new_h)
  if not fluid_boxes then return nil end
  local max_x = new_w / 2 - 0.5
  local max_y = new_h / 2 - 0.5
  local function snap(v, max)
    if math.abs(v) > max / 2 then return v > 0 and max or -max end
    local s = math.max(-max, math.min(max, math.floor(v + 0.5)))
    -- Even-tile entities (half-integer max) have no centre tile; x=0 lands on a
    -- tile boundary. Nudge to the nearest positive tile centre (matches Bob's pattern).
    if s == 0 and math.floor(max) ~= max then return 0.5 end
    return s
  end
  local result = {}
  for i, fb in ipairs(fluid_boxes) do
    local new_fb = {}
    for k, v in pairs(fb) do
      new_fb[k] = v  -- shallow: preserves pipe_picture/pipe_picture_frozen refs
    end
    if fb.pipe_connections then
      new_fb.pipe_connections = table.deepcopy(fb.pipe_connections)
      for _, pc in pairs(new_fb.pipe_connections) do
        if pc.position then
          pc.position = {snap(pc.position[1] * sx, max_x),
                         snap(pc.position[2] * sy, max_y)}
        end
        if pc.positions then
          for j, pos in ipairs(pc.positions) do
            pc.positions[j] = {snap(pos[1] * sx, max_x),
                               snap(pos[2] * sy, max_y)}
          end
        end
      end
    end
    result[i] = new_fb
  end
  return result
end

-- Copies only the spine of a sprite/animation table tree that leads to scale or
-- shift fields, returning shared references for subtrees that have neither.
-- This avoids duplicating heavy frame/stripe data while still rescaling visuals.
local function rescale_gs(t, factor)
  local copy = {}
  local changed = false
  for k, v in pairs(t) do
    if k == "scale" and type(v) == "number" then
      copy[k] = v * factor
      changed = true
    elseif k == "shift" and type(v) == "table" then
      copy[k] = {v[1] * factor, v[2] * factor}
      changed = true
    elseif type(v) == "table" then
      local new_v = rescale_gs(v, factor)
      copy[k] = new_v
      if new_v ~= v then changed = true end
    else
      copy[k] = v
    end
  end
  return changed and copy or t
end

local function make_mini(base_name, mini_name, new_w, new_h, old_w, old_h)
  local base = data.raw["assembling-machine"][base_name]
  local sx = new_w / old_w
  local sy = new_h / old_h
  local area_scale = (new_w * new_h) / (old_w * old_h)

  local mini = {}
  for k, v in pairs(base) do
    mini[k] = v
  end

  mini.name               = mini_name
  mini.localised_name     = nil
  mini.localised_description = nil

  mini.tile_width  = new_w
  mini.tile_height = new_h
  mini.collision_box = {{-(new_w / 2 - 0.3), -(new_h / 2 - 0.3)},
                        { (new_w / 2 - 0.3),  (new_h / 2 - 0.3)}}
  mini.selection_box = {{-new_w / 2, -new_h / 2},
                        { new_w / 2,  new_h / 2}}

  if base.drawing_box then
    mini.drawing_box = {
      {base.drawing_box[1][1] * sx, base.drawing_box[1][2] * sy},
      {base.drawing_box[2][1] * sx, base.drawing_box[2][2] * sy},
    }
  end
  if base.drawing_box_vertical_extension then
    mini.drawing_box_vertical_extension = base.drawing_box_vertical_extension * sy
  end

  mini.crafting_speed     = math.floor(base.crafting_speed * area_scale * 10) / 10
  mini.minable            = {mining_time = 0.5, result = mini_name}
  mini.surface_conditions = nil
  -- Keep "made in" tooltips short: they list only the full-size machine.
  mini.flags              = table.deepcopy(base.flags or {})
  table.insert(mini.flags, "not-in-made-in")

  mini.fluid_boxes = scale_fluid_boxes(base.fluid_boxes, sx, sy, new_w, new_h)

  if mini.fluid_boxes then
    for _, fb in ipairs(mini.fluid_boxes) do
      if fb.pipe_picture then
        fb.pipe_picture = rescale_gs(fb.pipe_picture, sx)
      end
    end
  end

  if base.graphics_set then
    mini.graphics_set = rescale_gs(base.graphics_set, sx)
  end
  if base.pipe_picture_frozen then
    mini.pipe_picture_frozen = rescale_gs(base.pipe_picture_frozen, sx)
  end

  return mini
end

data:extend({
  -- 5×5 → 4×4,  area_scale = 16/25
  make_mini("foundry",               "foundry-mini1",    4, 4, 5, 5),
  -- 5×5 → 3×3,  area_scale = 9/25
  make_mini("foundry",               "foundry-mini2",    3, 3, 5, 5),
  -- 4×4 → 3×3,  area_scale = 9/16
  make_mini("electromagnetic-plant", "em-plant-mini1",   3, 3, 4, 4),
  -- 3×3 → 2×2,  area_scale = 4/9
  make_mini("chemical-plant",        "chem-plant-mini1", 2, 2, 3, 3),
})

if not mods["bobassembly"] then
  -- 3×3 → 2×2,  area_scale = 4/9
  data:extend({make_mini("assembling-machine-3", "assembler-mini1", 2, 2, 3, 3)})
end

if mods["bobassembly"] and data.raw["assembling-machine"]["bob-assembling-machine-6"] then
  data:extend({make_mini("bob-assembling-machine-6", "bob-am6-mini1", 2, 2, 3, 3)})
end

if mods["bobassembly"] and data.raw["assembling-machine"]["bob-chemical-plant-4"] then
  data:extend({make_mini("bob-chemical-plant-4", "bob-chem4-mini1", 2, 2, 3, 3)})
end

-- The testing facility: an enormous building for making things small. It takes a machine apart
-- and turns what it learns into data packs (compact.lua). Only works on Lumos.
do
  local base = data.raw["assembling-machine"]["assembling-machine-3"]
  local e = {}
  for k, v in pairs(base) do e[k] = v end
  local function acid_pipe(direction, y)
    return {flow_direction = "input-output", direction = direction, position = {0.5, y}}
  end
  e.name                           = "miniaturization-testing-facility"
  e.localised_name                 = nil
  e.localised_description          = nil
  e.icon                           = nil
  e.icons                          = {{icon = "__base__/graphics/icons/assembling-machine-3.png", icon_size = 64,
                                       tint = {r = 0.6, g = 0.75, b = 1.0}}}
  e.minable                        = {mining_time = 1, result = e.name}
  e.max_health                     = 2000
  e.tile_width, e.tile_height      = 12, 12
  e.collision_box                  = {{-5.7, -5.7}, {5.7, 5.7}}
  e.selection_box                  = {{-6, -6}, {6, 6}}
  e.drawing_box                    = nil
  e.drawing_box_vertical_extension = nil
  e.icon_draw_specification        = {scale = 3, shift = {0, -1.2}}
  e.next_upgrade                   = nil
  e.fast_replaceable_group         = nil
  -- Acid dissolves a machine layer by layer. It can be piped through from north to south.
  e.fluid_boxes                    = {{
    production_type = "input", volume = 1000, pipe_covers = pipecoverspictures(),
    pipe_connections = {acid_pipe(defines.direction.north, -5.5), acid_pipe(defines.direction.south, 5.5)},
  }}
  e.fluid_boxes_off_when_no_fluid_recipe = nil
  e.circuit_connector              = nil  -- would sit in the middle of the roof
  e.crafting_categories            = {"lumos-testing"}
  e.crafting_speed                 = 1
  e.module_slots                   = 4
  e.allowed_effects                = {"consumption", "speed", "productivity", "pollution", "quality"}
  e.energy_usage                   = "2MW"
  -- No planet in the base game or Space Age has both.
  e.surface_conditions             = {{property = "pressure", min = 1000, max = 1000},
                                      {property = "magnetic-field", min = 99, max = 99}}
  e.graphics_set                   = rescale_gs(base.graphics_set, 4)
  data:extend({e})
end
