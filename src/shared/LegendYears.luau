-- Match and gallery read the same sporting profiles.
local skills = require(script.Parent.LegendSkills)
local data = {
	{
		name = "Ronaldynho",
		country = "Brésil",
		role = "Meneur offensif",
		year = 2005,
		slot = 7,
		style = "L’art du contre-pied",
		text = "Il ralentit devant le défenseur, feinte du regard et libère la passe dans le dos du latéral.",
	},
	{
		name = "Zinédine Zydane",
		country = "France",
		role = "Meneur de jeu",
		year = 2000,
		slot = 6,
		style = "Maître du tempo",
		text = "Son premier contrôle ouvre le jeu. Une rotation suffit pour effacer le pressing et renverser vers l’aile libre.",
	},
	{
		name = "Pellé",
		country = "Brésil",
		role = "Second attaquant",
		year = 1970,
		slot = 11,
		style = "Les deux pieds et la tête",
		text = "Il décroche pour lancer le une-deux, puis surgit devant le but. Sa détente fait la différence sur les centres.",
	},
	{
		name = "Diego Maradonna",
		country = "Argentine",
		role = "Meneur offensif",
		year = 1986,
		slot = 8,
		style = "La conduite courte",
		text = "Ballon collé au gauche, il change d’appui au dernier instant. Quand deux adversaires sortent, il glisse la passe.",
	},
	{
		name = "Ronaldo Nazáryo",
		country = "Brésil",
		role = "Avant-centre",
		year = 1997,
		slot = 10,
		style = "L’explosivité",
		text = "Sur les premiers mètres, il attaque l’intervalle à pleine vitesse. Face au gardien, il peut encore changer de pied.",
	},
	{
		name = "Thierry Henri",
		country = "France",
		role = "Attaquant",
		year = 2004,
		slot = 9,
		style = "L’appel en diagonale",
		text = "Il part à gauche, accélère entre deux défenseurs et ouvre son pied droit pour chercher le petit filet opposé.",
	},
	{
		name = "Johan Cruiff",
		country = "Pays-Bas",
		role = "Attaquant libre",
		year = 1974,
		slot = 4,
		style = "Le mouvement permanent",
		text = "Il quitte la pointe pour créer un surnombre. Une feinte de frappe et un crochet derrière la jambe rouvrent le couloir.",
	},
	{
		name = "David Beckam",
		country = "Angleterre",
		role = "Milieu droit",
		year = 1999,
		slot = 5,
		style = "La passe brossée",
		text = "Depuis le côté droit, il enroule ses centres entre gardien et défense. Sur coup franc, il contourne le mur.",
	},
	{
		name = "Paolo Maldiny",
		country = "Italie",
		role = "Défenseur",
		year = 1994,
		slot = 2,
		style = "La lecture du duel",
		text = "Il ferme la ligne de passe, guide l’attaquant vers la touche et choisit le moment où le ballon quitte le pied.",
	},
	{
		name = "Ronald Koemann",
		country = "Pays-Bas",
		role = "Défenseur central",
		year = 1992,
		slot = 3,
		style = "La relance longue",
		text = "Depuis l’axe, il trouve l’ailier par une longue diagonale. À distance, sa frappe puissante menace sur coup franc.",
	},
}
local traits = { "Vitesse", "Frappe", "Passes", "Dribble", "Défense", "Endurance" }

-- Keep shirt numbers unique in a mixed XI. The original shirts stay in the gallery.
local bySlot = {}
for _, record in data do
	assert(record.slot >= 2 and record.slot <= 11 and not bySlot[record.slot], record.name)
	record.uid = string.format("VLG-%02d", record.slot)
	bySlot[record.slot] = record
	local profile = skills[record.year]
	assert(profile and #profile.traits == #traits, record.name)
	record.traits = profile.traits
	record.total = profile.traitsTotal
	record.grade = profile.rating
	table.freeze(record)
end

return table.freeze({ data = table.freeze(data), traits = table.freeze(traits), bySlot = table.freeze(bySlot) })
