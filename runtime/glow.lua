-- Pipes and tanks on Lumos glow while liquid light runs through them. The fluid already glows
-- in their windows by itself (draw_as_glow); this adds the light around them.
--
-- No event says when a pipe fills up or runs dry, so they are looked at in turn. The number
-- looked at per check is fixed, which keeps the cost the same however large the base is.

local M = {}

M.INTERVAL = 20              -- ticks between checks
local BUDGET  = 50           -- pipes per check: 1000 pipes with a light take under 7 seconds
local SPACING = 3            -- only every third pipe gets a light
local FLUID, SURFACE = "liquid-light", "lumos"

-- Tuning: how far and how brightly each kind shines.
local SHINE = {
  ["pipe"]           = {scale = 1.4, intensity = 0.8},
  ["pipe-to-ground"] = {scale = 1.2, intensity = 0.8},
  ["storage-tank"]   = {scale = 2.4, intensity = 1.0},
}
local COLOR = {r = 1, g = 0.94, b = 0.65}
M.TYPES = {}
for kind in pairs(SHINE) do M.TYPES[#M.TYPES + 1] = kind end

-- storage.glow = {pipes = {{entity, light}, ...}, next = index}
local function state()
  storage.glow = storage.glow or {pipes = {}, next = 1}
  return storage.glow
end

function M.add(entity)
  if not SHINE[entity.type] or entity.surface.name ~= SURFACE then return end
  local pos = entity.position
  if entity.type == "pipe" and (math.floor(pos.x) + math.floor(pos.y)) % SPACING ~= 0 then return end
  local pipes = state().pipes
  pipes[#pipes + 1] = {entity = entity}
end

function M.poll()
  local glow = storage.glow
  if not glow then return end
  local pipes = glow.pipes
  for _ = 1, math.min(BUDGET, #pipes) do
    if glow.next > #pipes then glow.next = 1 end
    local pipe = pipes[glow.next]
    if not pipe then return end
    local entity = pipe.entity
    if not entity.valid then
      -- Its light went with it. The last one takes its place and is looked at next.
      pipes[glow.next] = pipes[#pipes]
      pipes[#pipes] = nil
    else
      local fluid = entity.has_fluid_segment(1) and entity.get_fluid_segment_fluid(1)
      local lit = fluid and fluid.name == FLUID
      if lit and not pipe.light then
        local shine = SHINE[entity.type]
        pipe.light = rendering.draw_light({
          sprite = "utility/light_medium", target = entity, surface = entity.surface,
          color = COLOR, scale = shine.scale, intensity = shine.intensity,
        })
      elseif pipe.light and not lit then
        pipe.light.destroy()
        pipe.light = nil
      end
      glow.next = glow.next + 1
    end
  end
end

-- For pipes built before this existed.
function M.on_configuration_changed()
  if storage.glow or not game.surfaces[SURFACE] then return end
  state()
  for _, entity in pairs(game.surfaces[SURFACE].find_entities_filtered({type = M.TYPES})) do M.add(entity) end
end

return M
