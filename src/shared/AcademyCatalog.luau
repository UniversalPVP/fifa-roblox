local function drill(id, category, title, instructions, goal, target, gold)
	return table.freeze({
		id = id,
		category = category,
		title = title,
		instructions = instructions,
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
		"Dirige le joueur vers le secteur lumineux. Passe par chaque portique dans l’ordre.",
		"Franchir les quatre portiques",
		4,
		14
	),
	drill(
		"sprint",
		"Fondamentaux",
		"Accélérer et tourner",
		"Maintiens Sprint dans les lignes droites. Relâche à l’approche du virage si tu dois corriger ta trajectoire.",
		"Franchir quatre portiques en accélérant",
		4,
		15
	),
	drill(
		"carry",
		"Fondamentaux",
		"Conduite rapprochée",
		"Conduis le ballon jusqu’à chaque repère. Tourne progressivement pour le garder à portée.",
		"Franchir les quatre repères avec le ballon",
		4,
		18
	),
	drill(
		"slalom",
		"Fondamentaux",
		"Slalom avec ballon",
		"Contourne les plots orange et fais passer le joueur et le ballon dans le portique actif.",
		"Réussir le slalom entre les plots",
		5,
		23
	),
	drill(
		"shield",
		"Fondamentaux",
		"Protection de balle",
		"Place ton corps entre l’adversaire et le ballon. Maintiens Protection quand il se rapproche.",
		"Protéger le ballon sous pression",
		3,
		10
	),
	drill(
		"short_pass",
		"Construction",
		"Passes courtes",
		"Vise le coéquipier indiqué, utilise Passe et laisse le ballon arriver jusqu’à lui.",
		"Réussir trois passes au sol",
		3,
		16
	),
	drill(
		"through",
		"Construction",
		"Dans la course",
		"Joue une passe en profondeur pendant l’appel. Oriente le receveur vers la zone d’arrivée.",
		"Servir deux appels en profondeur",
		2,
		17
	),
	drill(
		"long_pass",
		"Construction",
		"Renversement de jeu",
		"Charge la passe longue vers le portique éloigné. Le ballon doit parcourir la distance dans les airs.",
		"Atteindre deux zones éloignées",
		2,
		18
	),
	drill(
		"cross",
		"Construction",
		"Centre dans la surface",
		"Depuis l’aile, dose Centre en visant le rond lumineux dans la surface.",
		"Déposer deux centres dans leur zone",
		2,
		19
	),
	drill(
		"power_shot",
		"Finition",
		"Dosage du tir",
		"Maintiens Tir jusqu’au milieu de la jauge, puis relâche. Vise la moitié du but indiquée.",
		"Marquer deux frappes dosées",
		2,
		19
	),
	drill(
		"finesse",
		"Finition",
		"Tir placé",
		"Ouvre ton angle et utilise Tir placé vers la moitié opposée du but.",
		"Marquer deux tirs placés",
		2,
		20
	),
	drill(
		"chip",
		"Finition",
		"Au-dessus du gardien",
		"Utilise Tir piqué au-dessus du gardien avancé, puis laisse le ballon retomber sous la barre.",
		"Réussir un tir piqué",
		1,
		16
	),
	drill(
		"one_on_one",
		"Finition",
		"Face au gardien",
		"Avance balle au pied. Observe le placement du gardien et frappe quand l’angle s’ouvre.",
		"Gagner deux face-à-face",
		2,
		24
	),
	drill(
		"standing",
		"Défense",
		"Tacle debout",
		"Approche le porteur de face et attends que la balle soit à portée avant de tacler debout.",
		"Récupérer deux ballons sans faute",
		2,
		18
	),
	drill(
		"sliding",
		"Défense",
		"Tacle glissé",
		"Interviens en diagonale, depuis le côté du ballon, avec un tacle glissé.",
		"Réussir deux tacles glissés sans faute",
		2,
		19
	),
	drill(
		"jockey",
		"Défense",
		"Défense rapprochée",
		"Maintiens Défense rapprochée, reste face au porteur et accompagne son déplacement à faible distance.",
		"Cadrer le porteur pendant trois secondes",
		3,
		13
	),
	drill(
		"intercept",
		"Défense",
		"Couper la ligne de passe",
		"Repère le passeur et le receveur adverses. Coupe la ligne puis prends le ballon avant le receveur.",
		"Intercepter deux passes",
		2,
		18
	),
	drill(
		"switch",
		"Défense",
		"Trouver le bon joueur",
		"Indique la direction du coéquipier signalé, puis change de joueur.",
		"Sélectionner trois fois le joueur indiqué",
		3,
		14
	),
	drill(
		"free_kick",
		"Reprises",
		"Coup franc direct",
		"Le ballon est arrêté devant le mur. Utilise un tir placé ou un tir piqué et vise une ouverture.",
		"Marquer sur coup franc",
		1,
		20
	),
	drill(
		"corner",
		"Reprises",
		"Corner travaillé",
		"Attends le signal de remise, puis dose un centre vers la zone au second poteau.",
		"Faire arriver le corner dans la zone",
		1,
		18
	),
	drill(
		"penalty",
		"Reprises",
		"Penalty",
		"Choisis un côté du but et charge ton tir. Le gardien peut se déplacer après la frappe.",
		"Marquer deux penalties",
		2,
		22
	),
	drill(
		"throw_in",
		"Reprises",
		"Touche à un partenaire",
		"Attends l’autorisation, puis vise ton coéquipier. Attends que le ballon retombe pour le contrôler.",
		"Réussir deux touches",
		2,
		18
	),
	drill(
		"goal_kick",
		"Reprises",
		"Relance sur six mètres",
		"Relance vers le défenseur démarqué. La réception doit avoir lieu près du repère.",
		"Réussir deux relances",
		2,
		18
	),
}

local byId = {}
for _, item in drills do
	byId[item.id] = item
end

return table.freeze({
	Drills = table.freeze(drills),
	ById = table.freeze(byId),
	FreeId = "free",
	Free = table.freeze({
		id = "free",
		title = "Arène libre",
		instructions = "Entraîne-toi face au gardien. Le ballon revient après chaque tir ou sortie.",
		goal = "Essayer différentes courses et frappes",
	}),
})
