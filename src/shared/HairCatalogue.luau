-- The first eight IDs are part of the original career save format.
local names = {
	"Court",
	"Raie latérale",
	"Houppette",
	"Boucles",
	"Dégradé",
	"Coiffé en arrière",
	"Tresses plaquées",
	"Chignon",
	"Locks longues",
	"Boucles serrées",
	"Afro",
	"Frange légère",
	"Rasé",
	"Ondulations",
	"Rideau",
	"Locks courtes",
}
local families = {
	"Brosse",
	"Fondu",
	"Vagues",
	"Frange",
	"Raie",
	"Boucles",
	"Crépu",
	"Afro",
	"Vanilles",
	"Nattes",
	"Locks",
	"Chignon",
	"Queue",
}
local edges = { "Droit", "Tempes", "Arc", "Pic", "Décalé", "Golfes", "Banane", "Pointe" }
for _, family in families do
	for _, edge in edges do
		table.insert(names, family .. " · " .. edge)
	end
end
names[24] = "Waves 360"
names[56] = "Mulet"
return table.freeze(names)
