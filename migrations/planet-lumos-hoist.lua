-- Finding the old hoist used to open the microverse for materials at once. Now it has to be
-- repaired first; forces that had it open keep it open.
for _, force in pairs(game.forces) do
  if force.technologies["lumos-old-hoist"].researched then force.technologies["lumos-hoist"].researched = true end
  force.reset_technology_effects()
end
