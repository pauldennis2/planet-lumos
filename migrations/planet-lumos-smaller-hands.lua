-- "Smaller Hands" rework: technologies were removed, added and rewired. Re-derive every
-- force's recipe unlocks from what it has actually researched.
for _, force in pairs(game.forces) do
  force.reset_technology_effects()
end
