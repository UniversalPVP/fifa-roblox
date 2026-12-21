-- Six estimates for a single season per exhibit. The same six numbers drive
-- both lists and every detail view. Nothing is stored on the player's save.
local data = {
	{
		name = "Ronaldinho",
		country = "Brésil",
		role = "Meneur offensif",
		year = 2005,
		style = "L’art du contre-pied",
		text = "Il ralentit devant le défenseur, feinte du regard et libère la passe dans le dos du latéral.",
		traits = { 93, 94, 98, 100, 39, 81 },
	},
	{
		name = "Zinédine Zidane",
		country = "France",
		role = "Meneur de jeu",
		year = 2000,
		style = "Maître du tempo",
		text = "Son premier contrôle ouvre le jeu. Une rotation suffit pour effacer le pressing et renverser vers l’aile libre.",
		traits = { 85, 94, 100, 99, 72, 90 },
	},
	{
		name = "Pelé",
		country = "Brésil",
		role = "Second attaquant",
		year = 1970,
		style = "Les deux pieds et la tête",
		text = "Il décroche pour lancer le une-deux, puis surgit devant le but. Sa détente fait la différence sur les centres.",
		traits = { 98, 100, 95, 98, 53, 91 },
	},
	{
		name = "Diego Maradona",
		country = "Argentine",
		role = "Meneur offensif",
		year = 1986,
		style = "La conduite courte",
		text = "Ballon collé au gauche, il change d’appui au dernier instant. Quand deux adversaires sortent, il glisse la passe.",
		traits = { 96, 97, 99, 100, 46, 83 },
	},
	{
		name = "Ronaldo Nazário",
		country = "Brésil",
		role = "Avant-centre",
		year = 1997,
		style = "L’explosivité",
		text = "Sur les premiers mètres, il attaque l’intervalle à pleine vitesse. Face au gardien, il peut encore changer de pied.",
		traits = { 100, 100, 84, 99, 35, 92 },
	},
	{
		name = "Thierry Henry",
		country = "France",
		role = "Attaquant",
		year = 2004,
		style = "L’appel en diagonale",
		text = "Il part à gauche, accélère entre deux défenseurs et ouvre son pied droit pour chercher le petit filet opposé.",
		traits = { 100, 98, 88, 96, 47, 86 },
	},
	{
		name = "Johan Cruyff",
		country = "Pays-Bas",
		role = "Attaquant libre",
		year = 1974,
		style = "Le mouvement permanent",
		text = "Il quitte la pointe pour créer un surnombre. Une feinte de frappe et un crochet derrière la jambe rouvrent le couloir.",
		traits = { 94, 96, 98, 99, 59, 79 },
	},
	{
		name = "David Beckham",
		country = "Angleterre",
		role = "Milieu droit",
		year = 1999,
		style = "La passe brossée",
		text = "Depuis le côté droit, il enroule ses centres entre gardien et défense. Sur coup franc, il contourne le mur.",
		traits = { 83, 91, 100, 87, 73, 84 },
	},
	{
		name = "Paolo Maldini",
		country = "Italie",
		role = "Défenseur",
		year = 1994,
		style = "La lecture du duel",
		text = "Il ferme la ligne de passe, guide l’attaquant vers la touche et choisit le moment où le ballon quitte le pied.",
		traits = { 91, 61, 88, 84, 100, 94 },
	},
	{
		name = "Ronald Koeman",
		country = "Pays-Bas",
		role = "Défenseur central",
		year = 1992,
		style = "La relance longue",
		text = "Depuis l’axe, il trouve l’ailier par une longue diagonale. À distance, sa frappe puissante menace sur coup franc.",
		traits = { 79, 94, 96, 81, 97, 91 },
	},
}
local traits = { "Vitesse", "Frappe", "Passes", "Dribble", "Défense", "Physique" }

for _, record in data do
	local total = 0
	assert(#record.traits == #traits, record.name)
	for _, n in record.traits do
		assert(n >= 0 and n <= 100 and n % 1 == 0, record.name)
		total += n
	end
	record.total = total
	record.grade = math.round(total / #record.traits)
	table.freeze(record.traits)
	table.freeze(record)
end

return table.freeze({ data = table.freeze(data), traits = table.freeze(traits) })
