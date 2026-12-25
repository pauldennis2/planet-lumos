-- Early tech tree rework: lumoplating no longer unlocks the big lamp, facilities, data
-- recipes or shadow generator, and planet discovery no longer unlocks the Lumos science
-- pack. Re-derive every force's recipe unlocks from what it has actually researched.
-- New trigger techs (e.g. "build a big lamp") start unresearched on existing saves.
for _, force in pairs(game.forces) do
  force.reset_technology_effects()
end
