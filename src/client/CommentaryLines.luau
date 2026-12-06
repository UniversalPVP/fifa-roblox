local Lines = {}

local function play(text: string, energy: string?)
	return { text = text, voice = "play", energy = energy or "steady" }
end

local function analysis(text: string, energy: string?)
	return { text = text, voice = "analysis", energy = energy or "quiet" }
end

-- Short, original calls. Context groups keep every alternative true to the action.
local variants = {
	Kickoff = {
		play("C’est parti au stade du Méridien !"),
		play("Le coup d’envoi est donné. Place au jeu !"),
		play("Et voilà, le match est lancé."),
		analysis("Les deux équipes sont en place. On peut jouer."),
	},
	Halftime = {
		play("C’est la pause. Les deux équipes rentrent aux vestiaires."),
		play("Coup de sifflet. La première période s’arrête ici."),
		analysis("Quarante-cinq minutes jouées. Un moment pour souffler."),
	},
	Fulltime = {
		play("C’est terminé au stade du Méridien."),
		play("L’arbitre siffle la fin de la rencontre."),
		analysis("Le dernier coup de sifflet retentit. Le score est définitif."),
	},
	["Fulltime.Draw"] = {
		play("C’est fini ! Les deux équipes se quittent sur un nul."),
		play("Terminé. Personne n’a pris le dessus au score."),
		analysis("Les deux équipes ont eu le temps de faire la différence. Ça se termine sur un nul."),
	},
	["Fulltime.Win"] = {
		play("C’est fini ! Ils ont tenu leur avantage jusqu’au bout."),
		play("Dernier coup de sifflet. La victoire est acquise !"),
		analysis("Ils terminent devant au tableau d’affichage, après le dernier coup de sifflet."),
	},
	["Fulltime.Shootout"] = {
		play("C’est terminé ! La victoire se joue au bout des tirs au but.", "high"),
		play("Ils remportent la séance. C’est fini !", "high"),
		analysis("Les tirs au but ont départagé les deux équipes."),
	},
	Through = {
		play("La passe est glissée dans le dos de la défense !"),
		play("Dans l’intervalle, pour l’appel en profondeur."),
		analysis("Il a vu la course et joué au bon moment."),
		analysis("Une passe verticale qui prend la ligne à revers."),
	},
	Counter = {
		play("Ballon récupéré et ça repart très vite !", "high"),
		play("Attention à la contre-attaque, ça file vers l’avant !", "high"),
		analysis("Ils jouent tout de suite vers l’avant après la récupération.", "steady"),
		analysis("Ils accélèrent avant que la défense se replace.", "steady"),
	},
	Shot = {
		play("Il tente sa chance !"),
		play("La frappe est partie !"),
		play("Il arme… et il frappe !"),
		analysis("Il prend sa chance dès qu’il trouve l’ouverture."),
	},
	["Shot.Dangerous"] = {
		play("Attention, la frappe !", "high"),
		play("Il a une ouverture. Il frappe !", "high"),
		play("Il s’ouvre le chemin du but… et frappe !", "high"),
	},
	["Shot.Header"] = {
		play("La tête !", "high"),
		play("Il reprend de la tête !"),
		analysis("Il se hausse pour reprendre ce ballon de la tête.", "steady"),
	},
	["Shot.Penalty"] = {
		play("Il s’élance… et frappe le penalty !", "high"),
		play("C’est frappé du point de penalty !", "high"),
		analysis("Le tireur a pris son élan. Le penalty est parti.", "steady"),
	},
	["Shot.FreeKick"] = {
		play("Le coup franc est frappé !"),
		play("Il s’élance… le ballon est parti !", "high"),
		analysis("Il tente directement sur ce coup franc."),
	},
	["Shot.lob"] = {
		play("Il tente de le lober !", "high"),
		play("Il soulève le ballon !"),
		analysis("Il choisit de piquer son ballon."),
	},
	Dribble = {
		play("Bien joué, le changement de direction !"),
		play("Il se donne de l’espace avec cette feinte."),
		analysis("Petit changement d’appui, ballon toujours près du pied."),
		analysis("Le défenseur doit repartir dans l’autre sens."),
	},
	["Dribble.stepOver"] = {
		play("Le passement de jambe !"),
		play("Joli passement de jambe, il enchaîne !"),
		analysis("Le mouvement de jambe masque la direction de la touche."),
	},
	["Dribble.soleStop"] = {
		play("Il bloque le ballon sous la semelle."),
		play("Contrôle de la semelle. Il temporise."),
		analysis("Il freine la conduite pour reprendre son équilibre."),
	},
	Goal = {
		play("Et c’est dedans !", "high"),
		play("But ! Le ballon est au fond !", "high"),
		play("Il marque ! Ça fait trembler le filet !", "high"),
		analysis("Le gardien est battu. Le but est validé.", "steady"),
	},
	["Goal.Opener"] = {
		play("But ! Le score est ouvert !", "high"),
		play("Le premier but du match ! Ils prennent les devants !", "high"),
		play("Ça y est, l’ouverture du score !", "high"),
	},
	["Goal.Equalizer"] = {
		play("Et l’égalisation ! Tout est à refaire !", "high"),
		play("But ! Ils reviennent à hauteur !", "high"),
		play("C’est au fond ! Les deux équipes reviennent à égalité !", "high"),
	},
	["Goal.LateEqualizer"] = {
		play("Ils égalisent dans les dernières minutes ! Quel retour !", "high"),
		play("Au bout du match, l’égalisation !", "high"),
		play("But ! Ils arrachent l’égalité tout près du terme !", "high"),
	},
	["Goal.Lead"] = {
		play("But ! Ils passent devant !", "high"),
		play("C’est dedans ! Ils prennent l’avantage !", "high"),
		play("La frappe termine au fond et ils mènent maintenant !", "high"),
	},
	["Goal.LateLead"] = {
		play("Le but qui les fait passer devant, tout près du terme !", "high"),
		play("C’est au fond ! L’avantage dans les dernières minutes !", "high"),
		play("Il marque ! Quelle fin de match, ils passent devant !", "high"),
	},
	["Goal.Extend"] = {
		play("But ! Ils creusent l’écart !", "high"),
		play("Encore un but, et l’avance grandit !", "high"),
		play("C’est dedans ! Ils prennent un peu plus le large !", "high"),
	},
	["Goal.Reduce"] = {
		play("C’est au fond ! Ils réduisent l’écart !", "high"),
		play("But ! Il en manque encore, mais ils se rapprochent !", "high"),
		play("Ils reviennent dans la partie avec ce but !", "high"),
	},
	["Goal.OwnGoal"] = {
		play("Oh, le ballon finit dans son propre but !", "high"),
		play("C’est un but contre son camp !", "high"),
		analysis("C’est bien un but contre son camp. Quel coup dur pour lui.", "steady"),
	},
	Save = {
		play("Le gardien intervient !"),
		play("C’est bien arrêté !"),
		analysis("Le gardien répond présent sur cette frappe."),
	},
	["Save.Catch"] = {
		play("Le gardien capte le ballon !"),
		play("Bien bloqué par le gardien."),
		analysis("Il sécurise la prise, le ballon reste dans ses gants."),
	},
	["Save.Parry"] = {
		play("Le gardien repousse !", "high"),
		play("C’est détourné par le gardien !"),
		analysis("Une main ferme pour repousser la frappe."),
	},
	["Save.Spectacular"] = {
		play("Quel arrêt du gardien !", "high"),
		play("Oh, la parade ! Il sauve son équipe !", "high"),
		analysis("Il va chercher le ballon juste à temps.", "steady"),
		analysis("Réflexe superbe du gardien sur cette tentative.", "steady"),
	},
	Foul = {
		play("Le jeu est arrêté. L’arbitre a vu une faute."),
		play("Un coup de sifflet pour sanctionner le contact."),
		analysis("L’arbitre intervient tout de suite après le contact."),
	},
	["Foul.FreeKick"] = {
		play("Il y aura coup franc après cette faute."),
		play("Faute sifflée. Le ballon est posé pour un coup franc."),
		analysis("L’arbitre montre le sens du coup franc."),
	},
	["Foul.Penalty"] = {
		play("Penalty ! Il montre le point sans hésiter.", "high"),
		play("Le contact dans la surface, et c’est penalty !", "high"),
		analysis("L’arbitre sanctionne la faute dans la surface.", "steady"),
	},
	Card = {
		play("Le carton est sorti."),
		play("L’arbitre sanctionne le geste d’un carton."),
		analysis("L’arbitre accompagne la faute d’une sanction disciplinaire."),
	},
	["Card.Yellow"] = {
		play("Carton jaune. L’arbitre l’a sorti pour cette intervention."),
		play("Il est averti. Carton jaune."),
		analysis("Avec ce jaune, il va devoir se méfier sur ses prochains duels."),
	},
	["Card.Red"] = {
		play("Carton rouge ! Il doit quitter le terrain.", "high"),
		play("Il est exclu. Son équipe va jouer à dix ou moins.", "high"),
		analysis("L’expulsion change les rapports de force pour la suite.", "steady"),
	},
	Offside = {
		play("Hors-jeu, l’assistant a levé son drapeau."),
		play("Le jeu s’arrête pour un hors-jeu."),
		analysis("Au moment de la passe, il est en position irrégulière."),
	},
	Substitution = {
		play("Le banc s’anime. Il y a du changement."),
		play("On procède à un remplacement."),
		analysis("Du changement dans l’équipe pendant cet arrêt de jeu."),
		analysis("Un joueur frais entre pour la suite du match."),
	},
	Miss = {
		play("Oh, l’occasion ! Ça ne rentre pas !", "high"),
		play("Quelle occasion, et toujours le même score !"),
		analysis("Il avait l’ouverture. Il lui a manqué la précision."),
	},
	["Miss.Wide"] = {
		play("À côté ! Il n’était vraiment pas loin !", "high"),
		play("Ça frôle le cadre ! Quelle occasion !", "high"),
		analysis("Il manque le cadre de très peu."),
	},
	["Miss.High"] = {
		play("Au-dessus ! Il ne trouve pas le cadre.", "high"),
		play("La frappe passe au-dessus de la transversale."),
		analysis("Il lève un peu trop son ballon sur cette occasion."),
	},
	Post = {
		play("Le montant ! Le ballon ressort !", "high"),
		play("Ça frappe le cadre !", "high"),
		analysis("La frappe heurte le montant. Il s’en faut de peu.", "steady"),
	},
	Score = {
		analysis("Le tableau d’affichage a changé. Il faut maintenant s’adapter."),
		analysis("Ce but change la lecture du match."),
		play("Le score évolue, et le match reprend."),
	},
	["Score.Opener"] = {
		analysis("Ce premier but oblige l’autre équipe à réagir."),
		play("Un but à zéro désormais. Le match est lancé pour de bon."),
		analysis("Ils mènent d’un but. Reste à tenir ce nouvel avantage."),
	},
	["Score.Equalizer"] = {
		analysis("Le score est de nouveau à égalité. Ça peut relancer les deux équipes."),
		play("On repart à égalité après ce but."),
		analysis("Le but efface leur retard. Le match est grand ouvert."),
	},
	["Score.Lead"] = {
		analysis("Ils ont un but d’avance. C’est à l’adversaire de trouver une réponse."),
		play("Ils sont devant au score désormais, avec un but d’écart."),
		analysis("Ils sont passés devant. Avec un but d’écart, tout reste possible."),
	},
	["Score.Extend"] = {
		analysis("Leur avance a grandi. Ils ont un peu plus de marge."),
		play("L’écart s’agrandit au tableau d’affichage."),
		analysis("Le nouveau but met encore un peu plus de distance entre les deux équipes."),
	},
	["Score.Reduce"] = {
		analysis("Ils sont encore derrière, mais le retard a diminué."),
		play("L’écart se resserre après ce but."),
		analysis("Ce but leur redonne de l’espoir. Il reste du chemin pour égaliser."),
	},
}

for key, group in variants do
	for index, line in group do
		line.id = string.format("%s.%d", key, index)
		table.freeze(line)
	end
	table.freeze(group)
end
Lines.variants = table.freeze(variants)

local function context(event): string?
	local kind = event.kind
	if kind == "Goal" then
		if event.ownGoal then
			return "OwnGoal"
		elseif event.late and event.outcome == "Equalizer" then
			return "LateEqualizer"
		elseif event.late and (event.outcome == "Lead" or event.outcome == "Opener") then
			return "LateLead"
		end
	elseif kind == "Save" and (event.intensity or 0) >= 3 then
		return "Spectacular"
	elseif kind == "Shot" and event.outcome == "shoot" and (event.intensity or 0) >= 3 then
		return "Dangerous"
	end
	return event.outcome
end

function Lines.choose(event, _clubs, previous: string?, random: Random?, accept)
	local kind = event.kind
	local suffix = context(event)
	local preferred = suffix and variants[kind .. "." .. suffix]
	local alternatives = variants[kind]
	local repeatLine
	for _, group in { preferred or alternatives, preferred and alternatives or nil } do
		local eligible = {}
		for _, line in group do
			if not accept or accept(line) then
				if line.id == previous then
					repeatLine = repeatLine or line
				else
					table.insert(eligible, line)
				end
			end
		end
		if #eligible > 0 then
			return eligible[if random then random:NextInteger(1, #eligible) else math.random(1, #eligible)]
		end
	end
	return repeatLine
end

return table.freeze(Lines)
