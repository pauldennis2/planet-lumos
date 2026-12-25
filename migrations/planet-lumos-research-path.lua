-- Research path rework: the science pack, plates and compact machines moved to other
-- technologies. Re-derive every force's recipe unlocks from what it has researched.
for _, force in pairs(game.forces) do
  force.reset_technology_effects()
end
