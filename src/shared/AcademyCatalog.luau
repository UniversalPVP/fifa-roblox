local function drill(id, category, title, instructions, goal, target, gold, controls, keyboardInstructions)
	return table.freeze({
		id = id,
		category = category,
		title = title,
		instructions = instructions,
		keyboardInstructions = keyboardInstructions,
		controls = table.freeze(controls),
		goal = goal,
		target = target,
		gold = gold,
		silver = math.ceil(gold * 1.55),
		limit = math.ceil(gold * 2.5),
	})
end

local drills = {
	drill(
		"movement",
		"Fondamentaux",
		"Les premiers appuis",
		"Traverse le portique lumineux. Le suivant s’allume dès que tu l’as franchi.",
		"Franchir les quatre portiques",
		4,
		14,
		{ "move" }
	),
	drill(
		"sprint",
		"Fondamentaux",
		"Accélérer et tourner",
		"Garde le sprint en franchissant le portique. Relâche-le entre deux portiques pour tourner plus facilement.",
		"Franchir quatre portiques en accélérant",
		4,
		15,
		{ "sprint", "move" }
	),
	drill(
		"carry",
		"Fondamentaux",
		"Conduite rapprochée",
		"Conduis le ballon jusqu’à chaque repère. Tourne progressivement pour le garder à portée.",
		"Franchir les quatre repères avec le ballon",
		4,
		18,
		{ "move" }
	),
	drill(
		"slalom",
		"Fondamentaux",
		"Slalom avec ballon",
		"Contourne les plots orange et fais passer le joueur et le ballon dans le portique actif.",
		"Réussir le slalom entre les plots",
		5,
		23,
		{ "move" }
	),
	drill(
		"shield",
		"Fondamentaux",
		"Protection de balle",
		"Tourne le dos au défenseur et garde le ballon à tes pieds. Maintiens la protection pendant qu’il est proche.",
		"Protéger le ballon 3 secondes",
		3,
		10,
		{ "protect", "move" }
	),
	drill(
		"short_pass",
		"Construction",
		"Passes courtes",
		"Oriente-toi vers le coéquipier dans le cercle, puis joue une passe courte à ses pieds.",
		"Réussir trois passes au sol",
		3,
		16,
		{ "pass", "move" }
	),
	drill(
		"through",
		"Construction",
		"Dans la course",
		"Joue une passe légère vers le cercle. Après la passe, dirige le receveur vers ce cercle.",
		"Servir deux appels en profondeur",
		2,
		17,
		{ "through", "move" }
	),
	drill(
		"long_pass",
		"Construction",
		"Renversement de jeu",
		"Dose un ballon aérien vers le cercle éloigné. Fais-le retomber dans la zone.",
		"Atteindre deux zones éloignées",
		2,
		18,
		{ "cross", "move" }
	),
	drill(
		"cross",
		"Construction",
		"Centre dans la surface",
		"Depuis l’aile, dose ton centre pour faire retomber le ballon dans le cercle de la surface.",
		"Déposer deux centres dans leur zone",
		2,
		19,
		{ "cross", "move" }
	),
	drill(
		"power_shot",
		"Finition",
		"Dosage du tir",
		"Vise la moitié du but indiquée. Maintiens le tir jusqu’au milieu de la jauge, puis relâche.",
		"Marquer deux frappes dosées",
		2,
		19,
		{ "shoot", "move" }
	),
	drill(
		"finesse",
		"Finition",
		"Tir placé",
		"Ouvre ton angle et dose un tir placé vers le repère du côté opposé du but.",
		"Marquer deux tirs placés",
		2,
		20,
		{ "finesse", "move" }
	),
	drill(
		"chip",
		"Finition",
		"Au-dessus du gardien",
		"Pique le ballon au-dessus du gardien avancé. Dose la frappe pour le faire retomber sous la barre.",
		"Réussir un tir piqué",
		1,
		16,
		{ "lob", "move" }
	),
	drill(
		"one_on_one",
		"Finition",
		"Face au gardien",
		"Avance balle au pied. Observe le placement du gardien et frappe quand l’angle s’ouvre.",
		"Gagner deux face-à-face",
		2,
		24,
		{ "move", "shoot" },
		"Avance balle au pied. Pour contourner le gardien, maintiens deux directions en diagonale quand tu relâches le tir."
	),
	drill(
		"standing",
		"Défense",
		"Tacle debout",
		"Approche le porteur de face et attends que la balle soit à portée avant de tacler debout.",
		"Récupérer deux ballons sans faute",
		2,
		18,
		{ "tackle", "move" }
	),
	drill(
		"sliding",
		"Défense",
		"Tacle glissé",
		"Interviens en diagonale, depuis le côté du ballon, avec un tacle glissé.",
		"Réussir deux tacles glissés sans faute",
		2,
		19,
		{ "slide", "move" }
	),
	drill(
		"jockey",
		"Défense",
		"Défense rapprochée",
		"Reste face au porteur, à quelques pas de lui. Maintiens le cadrage et accompagne ses déplacements.",
		"Cadrer le porteur pendant trois secondes",
		3,
		13,
		{ "protect", "move" }
	),
	drill(
		"intercept",
		"Défense",
		"Couper la ligne de passe",
		"Place-toi dans le cercle sur la ligne de passe. Coupe la trajectoire avant que le receveur touche le ballon.",
		"Intercepter deux passes",
		2,
		18,
		{ "move" }
	),
	drill(
		"switch",
		"Défense",
		"Trouver le bon joueur",
		"Oriente la sélection vers le coéquipier dans le cercle.",
		"Sélectionner trois fois le joueur indiqué",
		3,
		14,
		{ "switch", "move" },
		"Oriente le déplacement vers le coéquipier dans le cercle, puis change de joueur en gardant cette direction."
	),
	drill(
		"free_kick",
		"Reprises",
		"Coup franc direct",
		"Après le signal, règle la direction, choisis une technique et dose la puissance. Ajuste l’effet pour contourner le mur.",
		"Marquer sur coup franc",
		1,
		20,
		{ "call", "shoot" }
	),
	drill(
		"corner",
		"Reprises",
		"Corner travaillé",
		"Après le signal, vise le cercle dans la surface. Dose ton centre pour y faire retomber le ballon.",
		"Faire arriver le corner dans la zone",
		1,
		18,
		{ "cross", "move" }
	),
	drill(
		"penalty",
		"Reprises",
		"Penalty",
		"Vise un côté du but, charge la frappe puis relâche quand le cercle mobile entre dans la zone verte.",
		"Marquer deux penalties",
		2,
		22,
		{ "shoot", "move" }
	),
	drill(
		"throw_in",
		"Reprises",
		"Touche à un partenaire",
		"Après le signal, vise le coéquipier dans le cercle et appuie brièvement sur la commande de passe. Attends que le ballon retombe.",
		"Réussir deux touches",
		2,
		18,
		{ "pass", "move" }
	),
	drill(
		"goal_kick",
		"Reprises",
		"Relance sur six mètres",
		"Après le signal, vise le défenseur dans le cercle. Dose la passe pour qu’il la reçoive près du repère.",
		"Réussir deux relances",
		2,
		18,
		{ "pass", "move" }
	),
}

local byId = {}
for _, item in drills do
	byId[item.id] = item
end

local function lesson(id, title, instructions, controls, gamepadInstructions, touchInstructions)
	return table.freeze({
		id = id,
		title = title,
		instructions = instructions,
		gamepadInstructions = gamepadInstructions,
		touchInstructions = touchInstructions,
		controls = table.freeze(controls),
	})
end

local tutorialId = "controls_intro"
local lessons = table.freeze({
	lesson("movement", "Se déplacer", "Rejoins le cercle lumineux pour prendre tes premiers appuis.", { "move" }),
	lesson(
		"sprint",
		"Accélérer",
		"Garde le sprint enfoncé en entrant dans le cercle, puis relâche pour ralentir.",
		{ "sprint", "move" }
	),
	lesson(
		"carry",
		"Conduire et protéger le ballon",
		"Rejoins le cercle balle au pied. Dans le cercle, maintiens la protection jusqu’à la confirmation.",
		{ "move", "protect" }
	),
	lesson(
		"short_pass",
		"Passer au sol",
		"Joue une passe courte vers le coéquipier dans le cercle. Une pression brève suffit.",
		{ "pass" }
	),
	lesson(
		"power_shot",
		"Frapper au but",
		"Maintiens la frappe pour charger la jauge. Relâche vers la moitié pour frapper dans le but.",
		{ "shoot" }
	),
	lesson(
		"feint",
		"Déclencher un geste technique",
		"Appuie sur Feinte en indiquant une direction. Essaie un côté pour rouler le ballon sous la semelle.",
		{ "feint" },
		"Donne une impulsion du stick de visée sur le côté, puis ramène-le au centre pour enchaîner un autre geste.",
		"Glisse le doigt vers la gauche ou la droite depuis Sprint pour faire une feinte."
	),
	lesson(
		"switch",
		"Changer de joueur",
		"Relâche le déplacement et change de joueur. Le petit losange indique le coéquipier que tu vas prendre.",
		{ "switch" }
	),
	lesson(
		"standing",
		"Récupérer le ballon",
		"Tu défends. Avance vers le porteur et tacle à portée. La commande de tir devient un tacle debout.",
		{ "move", "tackle" }
	),
	lesson(
		"through",
		"Lancer en profondeur",
		"Vise devant le partenaire. Dose à un quart de jauge et fais-lui recevoir le ballon dans le cercle.",
		{ "through", "move" }
	),
	lesson(
		"cross",
		"Centrer dans la surface",
		"Vise le cercle et relâche à mi-jauge. Le ballon doit retomber dans la zone après un vrai centre.",
		{ "cross" }
	),
	lesson(
		"precision",
		"Viser le côté du but",
		"Vise en diagonale vers le poteau proche du cercle. Relâche la frappe avant la moitié de la jauge.",
		{ "shoot" }
	),
})

return table.freeze({
	Drills = table.freeze(drills),
	ById = table.freeze(byId),
	IntroId = "first_match",
	Intro = table.freeze({
		"movement",
		"sprint",
		"receive",
		"short_pass",
		"through",
		"shoot",
		"switch",
		"press",
		"standing",
		"freedom",
	}),
	TutorialId = tutorialId,
	Tutorial = table.freeze({
		id = tutorialId,
		title = "Tutoriel guidé",
		steps = lessons,
		target = #lessons,
	}),
	FreeId = "free",
	Free = table.freeze({
		id = "free",
		title = "Arène libre",
		instructions = "Entraîne-toi face au gardien. Le ballon revient après chaque tir ou sortie.",
		goal = "Essayer différentes courses et frappes",
		controls = table.freeze({ "move", "shoot" }),
	}),
})
