-- Recipes for the inside of the cracks moved to technologies that follow from what is found
-- there. Re-derive every force's recipe unlocks from what it has researched.
for _, force in pairs(game.forces) do
  force.reset_technology_effects()
end
