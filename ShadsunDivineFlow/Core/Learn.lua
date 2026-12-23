-- =============================================================================
-- Shadsun Divine Flow — Core/Learn.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Contenu de l'onglet « Apprendre » : parcours par étapes, comparatif des
--      sceaux, ciblage, et une fiche par sort (ce qu'il fait, quand l'utiliser,
--      quand le garder, avec quoi, erreur classique, exemple).
--      Les chiffres viennent de guides Forever (docs/WOW_FOREVER_MECHANICS.md) ;
--      l'info-bulle du jeu, au survol des icônes, fait foi.
--      L("français", "English") enregistre la traduction à côté du texte.
-- EN : Content of the "Learn" tab: step-by-step path, seal comparison,
--      targeting, one sheet per spell. The game tooltip is authoritative.
-- =============================================================================
local _, ns = ...
local LN = {}
ns.Learn = LN
local function L(fr, en) ns.EN[fr] = en; return fr end

-- -----------------------------------------------------------------------------
-- Fiches / sheets
-- -----------------------------------------------------------------------------
LN.SPELLS = {
    -- Sceaux / seals ----------------------------------------------------------
    command = {
        what = L("Pendant 30 secondes, tes coups d'arme ont une chance de frapper une deuxième fois en dégâts sacrés. C'est le sceau de dégâts de la Vindicte.", "For 30 seconds, your weapon swings have a chance to strike again for holy damage. This is the Retribution damage seal."),
        when = L("Tout le temps en Vindicte. Remets-le quand il reste moins de 3 secondes, ou juste avant le combat.", "All the time as Retribution. Recast it with less than 3 seconds left, or just before the fight."),
        hold = L("Rien à garder : il n'a pas de recharge. Évite seulement de le relancer trop tôt, chaque relance coûte du mana et un temps de recharge global (1,5 seconde sans autre sort).", "Nothing to save: it has no cooldown. Just avoid recasting too early, each cast costs mana and one global cooldown (1.5 seconds without another spell)."),
        combo = L("Une arme à deux mains lente : le coup bonus dépend des dégâts de l'arme. Son Jugement fait environ le double sur une cible étourdie, donc Marteau de la justice puis Jugement.", "A slow two-handed weapon: the bonus hit scales with weapon damage. Its Judgement deals about double on a stunned target, so Hammer of Justice then Judgement."),
        mistake = L("Le laisser tomber en plein combat. Sans sceau, tes coups perdent leur bonus et le Jugement est inutilisable.", "Letting it drop mid-fight. Without a seal, your swings lose their bonus and Judgement cannot be used."),
        example = L("Tu arrives sur un monstre : Autorité à 5 mètres, tu frappes, Jugement, Frappe sacrée. Quand il meurt, le sceau est encore actif pour le suivant.", "You reach a monster: Command from a few yards away, you swing, Judgement, Holy Strike. When it dies, the seal is still up for the next one."),
    },
    righteousness = {
        what = L("Ajoute un peu de dégâts sacrés à chaque coup d'arme, sans hasard. Régulier, mais moins fort que l'Autorité avec une arme lente.", "Adds a little holy damage to every weapon swing, with no luck involved. Steady, but weaker than Command with a slow weapon."),
        when = L("Avant d'avoir le Sceau d'autorité. Ensuite, pour un seul coup : celui qui libère tes 3 échos.", "Before you have Seal of Command. After that, for a single hit: the one that releases your 3 echoes."),
        hold = L("Si tu as moins de 3 échos, reste en Autorité.", "If you have fewer than 3 echoes, stay in Command."),
        combo = L("Courroux descellé (talent) : 3 échos d'Autorité, Piété, un coup, retour en Autorité.", "Unsealed Wrath (talent): 3 Command echoes, Righteousness, one hit, back to Command."),
        mistake = L("Repasser en Autorité avant que le coup soit parti : les échos ne sont pas libérés.", "Going back to Command before the hit lands: the echoes are not released."),
        example = L("L'icône Écho d'autorité affiche 3. Tu lances Piété, ton arme frappe, tu vois plusieurs dégâts d'un coup : relance Autorité.", "The Echo of Command icon shows 3. You cast Righteousness, your weapon hits, several damage numbers pop at once: recast Command."),
    },
    crusader = {
        what = L("Le sceau lui-même augmente ta puissance d'attaque. Son vrai intérêt est son Jugement : la cible prend ensuite plus de dégâts sacrés, environ 40 secondes, et tes coups prolongent l'effet.", "The seal itself raises your attack power. Its real value is its Judgement: the target then takes more holy damage for about 40 seconds, and your hits refresh it."),
        when = L("En ouverture sur un élite ou un boss : Croisé, Jugement, puis tout de suite Autorité.", "As an opener on an elite or a boss: Crusader, Judgement, then Command right away."),
        hold = L("Sur un monstre normal, saute cette étape : le combat est trop court.", "On a normal monster skip this step: the fight is too short."),
        combo = L("Tous tes dégâts sacrés en profitent : Jugement d'autorité, Frappe sacrée, Marteau de courroux, Exorcisme.", "All your holy damage benefits: Judgement of Command, Holy Strike, Hammer of Wrath, Exorcism."),
        mistake = L("Rester en Croisé après l'avoir jugé. Autre piège : un paladin ne garde qu'un seul Jugement sur la cible ; en groupe, mettez-vous d'accord.", "Staying in Crusader after judging it. Another trap: a paladin keeps only one Judgement on the target; agree with the others in a group."),
        example = L("Élite de quête : Croisé pendant que tu approches, Jugement au contact, Autorité, puis la rotation normale.", "Quest elite: Crusader while you approach, Judgement in range, Command, then the normal rotation."),
    },
    wisdom = {
        what = L("Tes coups d'arme ont une chance de te rendre du mana. Une fois jugé, ceux qui frappent la cible peuvent aussi en récupérer.", "Your weapon swings have a chance to restore mana. Once judged, those who hit the target can also regain some."),
        when = L("Quand tu manques de mana, sur un ennemi facile. En tank : jugé au début d'un long combat, puis Sceau de fureur.", "When you are low on mana, on an easy enemy. When tanking: judged at the start of a long fight, then Seal of Fury."),
        hold = L("Pas pendant une urgence : tu fais nettement moins de dégâts et de menace avec ce sceau.", "Not in an emergency: you deal clearly less damage and threat with this seal."),
        combo = L("La Bénédiction de sagesse, qui rend aussi du mana.", "Blessing of Wisdom, which also restores mana."),
        mistake = L("L'oublier actif après avoir retrouvé ton mana.", "Leaving it up after your mana is back."),
    },
    light = {
        what = L("Tes coups d'arme ont une chance de te soigner. Une fois jugé, ceux qui frappent la cible peuvent aussi être soignés.", "Your weapon swings have a chance to heal you. Once judged, those who hit the target can also be healed."),
        when = L("Long combat en solo où ta vie baisse doucement, ou groupe d'ennemis faibles que tu tues au corps à corps.", "A long solo fight where your health slowly drops, or a pack of weak enemies you kill in melee."),
        hold = L("Si ta vie chute vite, il ne te sauvera pas : défense ou soin.", "If your health is dropping fast it will not save you: use a defensive or a heal."),
        combo = L("L'Aura de dévotion, pour prendre moins de dégâts en même temps.", "Devotion Aura, to take less damage at the same time."),
        mistake = L("S'en servir en permanence : les combats durent plus longtemps, donc tu prends plus de coups.", "Using it all the time: fights last longer, so you take more hits."),
    },
    justiceSeal = {
        what = L("Tes coups d'arme ont une chance d'étourdir la cible 2 secondes. Dans Classic, son Jugement empêche l'ennemi de fuir ; à vérifier sur Forever dans l'info-bulle.", "Your weapon swings have a chance to stun the target for 2 seconds. In Classic, its Judgement stops the enemy from fleeing; check the tooltip on Forever."),
        when = L("Contre un ennemi qui fuit à basse vie et ramène ses amis (humanoïdes), ou un lanceur de sorts dangereux en solo.", "Against an enemy that flees at low health and brings friends (humanoids), or a dangerous caster when solo."),
        hold = L("Pas contre un boss : la plupart ne peuvent pas être étourdis.", "Not against a boss: most cannot be stunned."),
        combo = L("Le Jugement d'autorité double sur une cible étourdie, mais il faut changer de sceau : c'est rarement rentable. Préfère le Marteau de la justice.", "Judgement of Command doubles on a stunned target, but you must swap seals: rarely worth it. Prefer Hammer of Justice."),
        mistake = L("Compter dessus pour interrompre un sort précis : c'est du hasard.", "Relying on it to interrupt a specific spell: it is luck."),
    },
    fury = {
        what = L("Le sceau du tank. Chaque coup ajoute des dégâts sacrés, donc de la menace, et te donne un bouclier d'absorption si tu portes un bouclier. Son Jugement force la cible à t'attaquer 3 ou 4 secondes selon les sources.", "The tank seal. Each swing adds holy damage, so threat, and grants an absorb shield if you wear a shield. Its Judgement forces the target to attack you for 3 or 4 seconds depending on the source."),
        when = L("Tout le temps quand tu tanks.", "All the time when you tank."),
        hold = L("En Vindicte dans un groupe, ne le prends pas : ton Jugement volerait l'ennemi au tank.", "As Retribution in a group, do not use it: your Judgement would steal the enemy from the tank."),
        combo = L("Fureur vertueuse, qui augmente la menace de tes dégâts sacrés, et un bouclier équipé.", "Righteous Fury, which raises the threat of your holy damage, and an equipped shield."),
        mistake = L("Tanker avec une arme à deux mains : tu perds l'absorption du sceau.", "Tanking with a two-handed weapon: you lose the seal's absorb."),
        example = L("Avant le combat : Fureur vertueuse, Sceau de fureur. Tu engages au Jugement, puis Consécration quand tout le monde est sur toi.", "Before the pull: Righteous Fury, Seal of Fury. You engage with Judgement, then Consecration once everyone is on you."),
    },
    -- Attaques / attacks ------------------------------------------------------
    judgement = {
        what = L("Libère l'effet de ton sceau sur la cible, jusqu'à environ 10 mètres. Le sceau reste actif. Recharge de 10 secondes, 8 avec le talent Jugement amélioré.", "Releases your seal's effect on the target, up to about 10 yards. The seal stays up. 10-second cooldown, 8 with the Improved Judgement talent."),
        when = L("Dès qu'il est prêt, à chaque recharge. C'est le rythme de base du paladin : apprends à le sentir.", "As soon as it is ready, on every cooldown. It is the paladin's basic beat: learn to feel it."),
        hold = L("Une ou deux secondes, dans deux cas : tu vas étourdir la cible (Jugement d'autorité doublé), ou, en tank, un ennemi risque de partir et tu veux garder ta provocation.", "One or two seconds, in two cases: you are about to stun the target (doubled Judgement of Command), or, when tanking, an enemy may run off and you want to keep your taunt."),
        combo = L("Il change selon le sceau actif : Autorité pour les dégâts, Croisé pour affaiblir, Fureur pour provoquer, Sagesse pour le mana.", "It changes with your active seal: Command for damage, Crusader to weaken, Fury to taunt, Wisdom for mana."),
        mistake = L("Appuyer sans sceau actif : rien ne se passe.", "Pressing it with no active seal: nothing happens."),
        example = L("Compte dans ta tête : Jugement, Frappe sacrée, deux ou trois coups d'arme, Jugement. Si tu arrives à le relancer sans regarder l'icône, tu as le rythme.", "Count in your head: Judgement, Holy Strike, two or three weapon swings, Judgement. If you can recast it without looking at the icon, you have the beat."),
    },
    strike = {
        what = L("Une attaque instantanée au corps à corps : une partie des dégâts de ton arme plus des dégâts sacrés. Recharge d'environ 10 secondes, peu de mana.", "An instant melee attack: part of your weapon damage plus holy damage. About 10 seconds of cooldown, little mana."),
        when = L("Dès qu'elle est prête, juste après le Jugement s'ils sont prêts ensemble.", "As soon as it is ready, right after Judgement when both are up."),
        hold = L("Jamais vraiment : elle coûte très peu.", "Never really: it costs very little."),
        combo = L("L'attaque auto : la macro « Frappe sacrée + attaque auto » lance les deux.", "Auto attack: the \"Holy Strike + auto attack\" macro starts both."),
        mistake = L("L'utiliser trop loin : il faut être au contact et face à l'ennemi.", "Using it from too far: you must be in melee range, facing the enemy."),
    },
    wrath = {
        what = L("Un marteau lancé jusqu'à 30 mètres, avec de gros dégâts sacrés, seulement si la cible a moins de 20 % de vie. Une seconde d'incantation, instantané avec le talent Champion de la Lumière. Recharge de 6 secondes.", "A hammer thrown up to 30 yards for big holy damage, only if the target is below 20% health. One-second cast, instant with the Champion of the Light talent. 6-second cooldown."),
        when = L("Dès que la cible passe sous 20 %. Aussi sur un ennemi qui s'enfuit.", "As soon as the target drops below 20%. Also on an enemy running away."),
        hold = L("Si un seul coup d'arme suffit à finir la cible, garde ton mana.", "If a single weapon swing will finish the target, keep your mana."),
        combo = L("La macro « au survol » : tu achèves un deuxième ennemi sans lâcher ta cible.", "The mouseover macro: you finish a second enemy without dropping your target."),
        mistake = L("Bouger pendant l'incantation : elle s'annule.", "Moving during the cast: it cancels."),
        example = L("Trois ennemis, l'un est presque mort à côté : souris sur sa barre de vie, Marteau, et tu continues à frapper le tien.", "Three enemies, one nearly dead beside you: hover its health bar, Hammer, and keep hitting yours."),
    },
    consecration = {
        what = L("Une zone sacrée sous tes pieds, 8 secondes. Elle blesse les ennemis qui s'y trouvent ; les premiers qui y entrent prennent des dégâts en plus (4 ennemis d'après un guide). Coûte cher en mana.", "A holy area under your feet for 8 seconds. It damages enemies inside; the first ones to enter take extra damage (4 enemies according to a guide). Costs a lot of mana."),
        when = L("À partir de 3 ennemis regroupés autour de toi. En tank, dès que le groupe est sur toi.", "From 3 enemies grouped around you. When tanking, as soon as the pack is on you."),
        hold = L("Sur un seul ennemi, ou quand le mana baisse : c'est le premier sort à couper.", "On a single enemy, or when mana runs low: it is the first spell to drop."),
        combo = L("Attends que les ennemis soient au contact, puis lance-la : ils y restent pendant toute la durée.", "Wait until enemies are in melee, then cast it: they stay inside for the full duration."),
        mistake = L("La poser puis reculer : la zone ne te suit pas. Et elle réveille les ennemis neutralisés.", "Placing it then backing up: the area does not follow you. It also wakes incapacitated enemies."),
        example = L("Quatre loups : tu les laisses venir, Consécration, Jugement, Frappe sacrée. Ils meurent presque ensemble.", "Four wolves: let them come, Consecration, Judgement, Holy Strike. They die almost together."),
    },
    exorcism = {
        what = L("Gros dégâts sacrés instantanés, jusqu'à 30 mètres, seulement contre les morts-vivants et les démons. Recharge de 15 secondes.", "Big instant holy damage, up to 30 yards, only against undead and demons. 15-second cooldown."),
        when = L("Dès qu'il est prêt contre ces ennemis. Parfait pour en attirer un seul de loin.", "As soon as it is ready against those enemies. Perfect to pull a single one from range."),
        hold = L("Si ton mana est bas : Jugement et Frappe sacrée sont moins chers.", "If your mana is low: Judgement and Holy Strike are cheaper."),
        combo = L("Dans une zone de morts-vivants, ajoute Colère divine quand ils sont regroupés.", "In an undead area, add Holy Wrath when they are grouped."),
        mistake = L("L'essayer sur un humain ou une bête : le jeu refuse.", "Trying it on a human or a beast: the game refuses."),
    },
    holyWrath = {
        what = L("Dégâts sacrés sur tous les morts-vivants et démons à environ 20 mètres, avec un étourdissement de 2 secondes. 2 secondes d'incantation, 1 minute de recharge, très cher en mana.", "Holy damage to all undead and demons within about 20 yards, with a 2-second stun. 2-second cast, 1-minute cooldown, very expensive in mana."),
        when = L("Un groupe de morts-vivants ou de démons déjà réuni autour de toi.", "A pack of undead or demons already gathered around you."),
        hold = L("Pour un seul ennemi, prends Exorcisme.", "For a single enemy, use Exorcism."),
        combo = L("Marteau de la justice ou Bouclier divin d'abord si les coups retardent ton incantation.", "Hammer of Justice or Divine Shield first if hits delay your cast."),
        mistake = L("La lancer près d'autres groupes : elle les attire tous.", "Casting it near other packs: it pulls them all."),
    },
    -- Tank --------------------------------------------------------------------
    rf = {
        what = L("Un effet permanent qui augmente beaucoup la menace de tes dégâts sacrés.", "A lasting effect that greatly raises the threat of your holy damage."),
        when = L("Avant chaque combat où tu es le tank. Vérifie-la après une mort.", "Before every fight where you are the tank. Check it after dying."),
        hold = L("Retire-la quand tu n'es pas le tank : tu attirerais les ennemis.", "Remove it when you are not the tank: you would pull enemies to you."),
        combo = L("Tout ce qui est sacré : Sceau de fureur, Jugement, Consécration, Frappe sacrée.", "Everything holy: Seal of Fury, Judgement, Consecration, Holy Strike."),
        mistake = L("Faire un donjon en Vindicte avec elle encore active.", "Running a dungeon as Retribution with it still active."),
    },
    holyShield = {
        what = L("10 secondes avec 30 % de chances de bloquer en plus ; chaque blocage renvoie des dégâts sacrés, donc de la menace. Nombre de blocages limité.", "10 seconds with 30% more chance to block; each block deals holy damage back, so threat. Limited number of blocks."),
        when = L("Juste avant de recevoir les coups, puis à chaque recharge. Encore meilleur contre plusieurs ennemis.", "Just before taking hits, then on every cooldown. Even better against several enemies."),
        hold = L("Quand rien ne te frappe : il ne sert à rien sans coups à bloquer.", "When nothing is hitting you: it does nothing without hits to block."),
        combo = L("Un bouclier équipé, obligatoire, et Consécration contre un groupe.", "An equipped shield, required, and Consecration against a pack."),
        mistake = L("Le relancer alors qu'il est encore actif avec des blocages en réserve.", "Recasting it while it is still up with blocks left."),
    },
    hotr = {
        what = L("Frappe ta cible et les ennemis proches avec des dégâts sacrés.", "Hits your target and nearby enemies with holy damage."),
        when = L("Dès deux ennemis au contact.", "From two enemies in melee."),
        hold = L("Sur un seul ennemi, compare avec Frappe sacrée : une source dit qu'ils partagent leur recharge, donc tu choisis l'un ou l'autre.", "On a single enemy, compare with Holy Strike: one source says they share a cooldown, so you pick one or the other."),
        combo = L("Consécration : les deux ensemble tiennent un groupe entier.", "Consecration: together they hold a whole pack."),
        mistake = L("L'utiliser à côté d'un ennemi neutralisé par un allié.", "Using it next to an enemy incapacitated by an ally."),
    },
    swift = {
        what = L("Te donne un Jugement de plus tout de suite. Recharge à part, 1 minute d'après une source.", "Gives you one extra Judgement right away. Separate cooldown, 1 minute according to one source."),
        when = L("Un ennemi part sur un allié alors que ton Jugement est en recharge : c'est ta deuxième provocation.", "An enemy runs to an ally while your Judgement is on cooldown: it is your second taunt."),
        hold = L("En donjon, garde-le pour ces imprévus plutôt que pour les dégâts.", "In dungeons, keep it for these surprises rather than for damage."),
        combo = L("Sceau de fureur actif, sinon il ne provoque pas.", "Seal of Fury active, otherwise it does not taunt."),
        mistake = L("L'utiliser juste après un Jugement réussi, sur la même cible déjà sur toi.", "Using it right after a successful Judgement, on the same target already on you."),
        example = L("Deux ennemis partent vers le soigneur : Jugement sur le premier, Jugement rapide sur le deuxième.", "Two enemies run to the healer: Judgement on the first, Swift Judgement on the second."),
    },
    -- Contrôle / control ------------------------------------------------------
    justice = {
        what = L("Étourdit un ennemi à courte portée pendant quelques secondes. Recharge d'environ 1 minute.", "Stuns an enemy at short range for a few seconds. About 1 minute of cooldown."),
        when = L("Pour arrêter un soin ou un gros sort ennemi, souffler quand ta vie baisse, ou doubler un Jugement d'autorité.", "To stop an enemy heal or big spell, to breathe when your health drops, or to double a Judgement of Command."),
        hold = L("Face à un lanceur de sorts, garde-le pour son incantation.", "Against a caster, keep it for their cast."),
        combo = L("Jugement sous Autorité juste après l'étourdissement. Ou un soin : 3 secondes sans coup suffisent pour un Éclair lumineux.", "Judgement under Command right after the stun. Or a heal: 3 seconds without hits are enough for a Flash of Light."),
        mistake = L("Le lancer sur un boss insensible, ou au début du combat sans raison.", "Throwing it at an immune boss, or at the start of a fight for no reason."),
        example = L("Un mage incante : Marteau, son sort s'arrête, Jugement doublé.", "A mage is casting: Hammer, the spell stops, doubled Judgement."),
    },
    repentance = {
        what = L("Neutralise un humanoïde jusqu'à 6 secondes, à 20 mètres. Le moindre dégât le réveille. Recharge de 1 minute.", "Incapacitates a humanoid for up to 6 seconds, within 20 yards. Any damage wakes it. 1-minute cooldown."),
        when = L("Écarter un deuxième ennemi, interrompre un sort de loin, ou préparer un Jugement doublé.", "To set a second enemy aside, interrupt a spell from range, or set up a doubled Judgement."),
        hold = L("Quand tu combats plusieurs humanoïdes, garde-le pour l'ennemi en trop.", "When fighting several humanoids, keep it for the extra enemy."),
        combo = L("Jugement d'autorité dessus : doublé, mais il se réveille.", "Judgement of Command on it: doubled, but it wakes up."),
        mistake = L("Avoir une Consécration active à côté.", "Having a Consecration active nearby."),
    },
    -- Survie / survival -------------------------------------------------------
    bulwark = {
        what = L("Un bouclier qui absorbe autant de dégâts que toute ta vie, pendant 8 secondes. Tu continues à te battre. Recharge d'environ 5 minutes.", "A shield that absorbs as much damage as your full health, for 8 seconds. You keep fighting. About 5 minutes of cooldown."),
        when = L("Avant un gros coup prévu, ou quand ta vie passe sous la moitié et que le soigneur est en retard. Mieux vaut un peu tôt que trop tard.", "Before a big expected hit, or when you drop below half health and the healer is behind. A little early beats too late."),
        hold = L("Pour un combat facile, garde-le : 5 minutes, c'est souvent un donjon à moitié fait.", "In an easy fight, keep it: 5 minutes is often half a dungeon."),
        combo = L("Il laisse Longanimité : Bouclier divin et Protection divine sont bloqués pendant ce temps. Garde l'Imposition des mains pour la suite.", "It leaves Forbearance: Divine Shield and Divine Protection are blocked meanwhile. Keep Lay on Hands for afterwards."),
        mistake = L("L'utiliser à 5 % de vie, quand un seul coup passe avant lui.", "Using it at 5% health, when a single hit lands before it."),
    },
    divProt = {
        what = L("Quelques secondes d'immunité, mais tu ne peux plus attaquer.", "A few seconds of immunity, but you cannot attack."),
        when = L("Pour survivre seul quand le Bouclier divin n'est pas appris ou est en recharge.", "To survive alone when Divine Shield is not learned or is on cooldown."),
        hold = L("En tank : sans attaque, tu perds de la menace. Le Rempart est meilleur.", "When tanking: without attacking you lose threat. Bulwark is better."),
        combo = L("Un soin pendant l'immunité.", "A heal during the immunity."),
        mistake = L("Croire qu'elle s'enchaîne avec le Bouclier divin : Longanimité l'interdit pendant environ 1 minute.", "Thinking it chains with Divine Shield: Forbearance forbids it for about 1 minute."),
    },
    bubble = {
        what = L("Immunité totale pendant une dizaine de secondes. Tu peux agir, mais tes dégâts sont réduits de moitié. Recharge d'environ 5 minutes.", "Full immunity for about ten seconds. You can act, but your damage is halved. About 5 minutes of cooldown."),
        when = L("Seul et en danger : Bouclier, puis soigne-toi complètement.", "Alone and in danger: Shield, then heal yourself fully."),
        hold = L("En tank dans un groupe : les ennemis partent aussitôt sur tes alliés.", "When tanking for a group: enemies go straight to your allies."),
        combo = L("Éclair lumineux deux ou trois fois pendant l'immunité, ou ta pierre de foyer pour t'échapper.", "Flash of Light two or three times during the immunity, or your hearthstone to escape."),
        mistake = L("Le lancer trop tôt, puis ne plus l'avoir quand un deuxième groupe arrive.", "Using it too early, then not having it when a second pack arrives."),
        example = L("15 % de vie, deux ennemis : Bouclier divin, trois soins, tu reprends le combat presque plein.", "15% health, two enemies: Divine Shield, three heals, you resume the fight almost full."),
    },
    loh = {
        what = L("Rend instantanément autant de vie que ta vie maximale, à toi ou à un allié, mais vide ton mana. Recharge d'environ 20 minutes.", "Instantly restores as much health as your maximum, to you or an ally, but drains your mana. About 20 minutes of cooldown."),
        when = L("Quand quelqu'un va mourir et que rien d'autre ne suffit. Sur Forever, il revient assez vite pour ne pas l'oublier.", "When someone is about to die and nothing else is enough. On Forever it comes back fast enough not to forget it."),
        hold = L("Si un soin normal a le temps de partir.", "If a normal heal has time to land."),
        combo = L("Dépense d'abord ton mana utile : il sera vidé de toute façon. Une potion de mana après.", "Spend your useful mana first: it will be drained anyway. A mana potion afterwards."),
        mistake = L("Mourir avec l'Imposition prête. C'est l'erreur la plus fréquente des paladins.", "Dying with Lay on Hands ready. The most common paladin mistake."),
    },
    flash = {
        what = L("Un petit soin rapide, 1,5 seconde d'incantation, peu cher.", "A small quick heal, 1.5-second cast, cheap."),
        when = L("Entre deux combats, ou pendant un étourdissement ou un bouclier.", "Between two fights, or during a stun or a shield."),
        hold = L("Pendant que des ennemis te frappent : mieux vaut les tuer.", "While enemies are hitting you: better to kill them."),
        combo = L("Aura de concentration si tu dois incanter sous les coups.", "Concentration Aura if you must cast while being hit."),
        mistake = L("Soigner à 90 % de vie en plein combat : c'est du temps de frappe perdu.", "Healing at 90% health mid-fight: it is lost swing time."),
    },
    bop = {
        what = L("Protège un allié des coups physiques pendant quelques secondes. Il ne peut plus attaquer au corps à corps pendant ce temps.", "Protects an ally from physical attacks for a few seconds. They cannot attack in melee meanwhile."),
        when = L("Un soigneur ou un lanceur de sorts se fait frapper.", "A healer or a caster is being hit."),
        hold = L("Garde-la en donjon pour le soigneur. S'il meurt, tout le groupe suit.", "Keep it for the healer in dungeons. If they die, the whole group follows."),
        combo = L("Jugement sur l'ennemi ensuite, si tu es le tank.", "Then Judgement on the enemy, if you are the tank."),
        mistake = L("La mettre sur le tank ou sur un guerrier qui frappe. Elle laisse aussi Longanimité.", "Putting it on the tank or on a warrior who is attacking. It also leaves Forbearance."),
    },
    freedom = {
        what = L("Retire les ralentissements et immobilisations, et en protège quelques secondes.", "Removes slows and roots, and protects from them for a few seconds."),
        when = L("Tu es bloqué loin de ta cible, ou quelqu'un doit fuir.", "You are stuck away from your target, or someone needs to run."),
        hold = L("Rien à garder longtemps : sa recharge est courte.", "Nothing to save for long: its cooldown is short."),
        combo = L("Lance-la juste avant de traverser une zone qui ralentit.", "Cast it just before crossing an area that slows."),
        mistake = L("Oublier de remettre ta bénédiction habituelle après.", "Forgetting to recast your usual blessing afterwards."),
    },
    cleanse = {
        what = L("Retire un poison, une maladie et un effet magique.", "Removes a poison, a disease and a magic effect."),
        when = L("Dès qu'un effet qui te fait perdre de la vie ou te ralentit apparaît, sur toi ou un allié.", "As soon as an effect that drains health or slows you appears, on you or an ally."),
        hold = L("Pour un effet qui va finir dans 2 secondes, laisse tomber.", "For an effect ending in 2 seconds, let it go."),
        combo = L("La macro au survol, sur les cadres de ton groupe.", "The mouseover macro, on your group frames."),
        mistake = L("L'essayer sur une malédiction : le paladin ne les retire pas.", "Trying it on a curse: paladins cannot remove them."),
    },
    -- Bénédictions et auras / blessings and auras -----------------------------
    might = {
        what = L("Plus de puissance d'attaque pour toi ou un allié.", "More attack power for you or an ally."),
        when = L("Par défaut en Vindicte, et pour les alliés qui frappent au corps à corps.", "By default as Retribution, and for allies who fight in melee."),
        hold = L("Inutile sur un lanceur de sorts.", "Useless on a caster."),
        combo = L("Sceau d'autorité : tes coups sont plus forts, donc son bonus aussi.", "Seal of Command: your swings hit harder, and so does its bonus."),
        mistake = L("Oublier de la remettre après une mort.", "Forgetting to recast it after dying."),
    },
    bWisdom = {
        what = L("Rend du mana en continu, même en combat.", "Restores mana continuously, even in combat."),
        when = L("Si tu t'arrêtes souvent pour boire, et pour les soigneurs et lanceurs de sorts.", "If you often stop to drink, and for healers and casters."),
        hold = L("Si ton mana reste au-dessus de la moitié, prends Puissance ou Rois.", "If your mana stays above half, take Might or Kings."),
        combo = L("Sceau de sagesse sur les ennemis faciles.", "Seal of Wisdom on easy enemies."),
        mistake = L("La garder par habitude alors que tu ne manques jamais de mana.", "Keeping it out of habit while you never run out of mana."),
    },
    kings = {
        what = L("Toutes les caractéristiques augmentent de 10 % : vie, mana, dégâts, esquive.", "All attributes go up by 10%: health, mana, damage, dodge."),
        when = L("En tank, et pour presque tout le monde s'il y a déjà un autre paladin.", "When tanking, and for almost anyone if there is already another paladin."),
        hold = L("En solo Vindicte, compare avec Puissance sur ta fiche de personnage.", "As solo Retribution, compare with Might on your character sheet."),
        combo = L("Plus ton équipement est bon, plus elle rapporte.", "The better your gear, the more it gives."),
        mistake = L("Remplacer sans le vouloir la bénédiction qu'un allié t'avait demandée : chaque paladin n'en pose qu'une par joueur.", "Replacing the blessing an ally asked for by accident: each paladin can only place one per player."),
    },
    retAura = {
        what = L("Chaque ennemi qui frappe un membre du groupe au corps à corps prend des dégâts sacrés.", "Every enemy that hits a group member in melee takes holy damage."),
        when = L("Contre plusieurs ennemis, et en tank : plus on te frappe, plus elle rapporte.", "Against several enemies, and when tanking: the more you are hit, the more it gives."),
        hold = L("Contre des lanceurs de sorts, elle ne fait rien.", "Against casters it does nothing."),
        combo = L("Consécration et un groupe d'ennemis autour de toi.", "Consecration and a pack of enemies around you."),
        mistake = L("Jouer sans aucune aura. Une aura est gratuite : il y en a toujours une d'utile.", "Playing with no aura at all. An aura is free: one is always useful."),
    },
    devotion = {
        what = L("Plus d'armure pour tout le groupe proche.", "More armor for the whole nearby group."),
        when = L("Élite ou boss qui frappe fort, ou quand tu prends trop de dégâts physiques.", "An elite or boss that hits hard, or when you take too much physical damage."),
        hold = L("Contre des dégâts magiques, elle n'aide pas : regarde tes auras de résistance.", "Against magic damage it does not help: look at your resistance auras."),
        combo = L("Bénédiction des rois pour tanker.", "Blessing of Kings for tanking."),
        mistake = L("La garder contre des ennemis faibles : Vindicte les tue plus vite.", "Keeping it against weak enemies: Retribution kills them faster."),
    },
    concentration = {
        what = L("Tes incantations, et celles du groupe, sont moins retardées par les coups.", "Your casts, and your group's, are delayed less by hits."),
        when = L("Quand le soigneur se fait frapper, ou quand tu dois te soigner sous les coups.", "When the healer is being hit, or when you must heal yourself under attack."),
        hold = L("Le reste du temps, une autre aura rapporte plus.", "The rest of the time, another aura gives more."),
        combo = L("Éclair lumineux.", "Flash of Light."),
        mistake = L("Oublier de revenir à ton aura habituelle.", "Forgetting to switch back to your usual aura."),
    },
}

-- -----------------------------------------------------------------------------
-- Chapitres / chapters
-- -----------------------------------------------------------------------------
LN.CHAPTERS = {
    { id = "path", title = L("Parcours : apprendre pas à pas", "Path: learn step by step"),
        intro = L("Un ou deux gestes à la fois. Reste sur une étape autant de combats qu'il faut : le but est de ne plus y penser. Cache la barre Divine Flow de temps en temps pour vérifier que tu sais.", "One or two moves at a time. Stay on a step for as many fights as you need: the goal is to stop thinking about it. Hide the Divine Flow bar now and then to check that you know it."),
        steps = {
            { title = L("Le sceau et le Jugement", "The seal and Judgement"), spells = { "command", "righteousness", "judgement" },
                learn = L("Un sceau toujours actif, et le Jugement à chaque recharge. C'est la moitié du paladin.", "A seal always up, and Judgement on every cooldown. That is half of the paladin."),
                drill = L("Dix monstres normaux avec seulement ces deux touches et ton attaque auto. Regarde ton sceau en haut à droite, pas le monstre.", "Ten normal monsters with only these two keys and your auto attack. Watch your seal at the top right, not the monster."),
                done = L("Ton sceau n'est pas tombé une seule fois en cinq combats.", "Your seal did not drop once in five fights.") },
            { title = L("Choisir sa cible", "Choosing your target"),
                learn = L("Ennemi suivant, ennemi précédent, cibler sous la souris. Sans ça, le reste de la rotation part sur le mauvais ennemi.", "Next enemy, previous enemy, target under the mouse. Without this, the rest of your rotation lands on the wrong enemy."),
                drill = L("Règle les touches (onglet Raccourcis, Combat). Devant trois ennemis éloignés, passe de l'un à l'autre sans cliquer, puis reviens au premier.", "Set the keys (Keys tab, Combat). In front of three distant enemies, move from one to the next without clicking, then come back to the first."),
                done = L("Quand un ennemi meurt, tu frappes le suivant en moins de deux secondes.", "When an enemy dies, you are hitting the next one in under two seconds.") },
            { title = L("La Frappe sacrée", "Holy Strike"), spells = { "strike" },
                learn = L("Un troisième geste, au même rythme que le Jugement.", "A third move, on the same beat as Judgement."),
                drill = L("Dix monstres : Jugement, Frappe sacrée, coups d'arme, et on recommence.", "Ten monsters: Judgement, Holy Strike, weapon swings, and again."),
                done = L("Aucune des deux recharges ne reste prête plus de deux secondes.", "Neither cooldown stays ready for more than two seconds.") },
            { title = L("Achever", "Finishing"), spells = { "wrath" },
                learn = L("Repérer les 20 % de vie sur la barre de l'ennemi et lancer le Marteau de courroux aussitôt.", "Spot 20% health on the enemy's bar and throw Hammer of Wrath at once."),
                drill = L("Affiche les barres de vie des ennemis. Finis chaque combat au Marteau. Ensuite, essaie la macro au survol sur un deuxième ennemi.", "Show enemy health bars. Finish every fight with the Hammer. Then try the mouseover macro on a second enemy."),
                done = L("Le Marteau part tout seul dès que la barre devient courte.", "The Hammer goes out by itself as soon as the bar gets short.") },
            { title = L("Les échos (Vindicte)", "Echoes (Retribution)"), spells = { "command", "righteousness" },
                learn = L("Lire le chiffre sur Écho d'autorité. À 3 : Piété, un coup, Autorité.", "Read the number on Echo of Command. At 3: Righteousness, one hit, Command."),
                drill = L("Sur un élite, ou un mannequin d'entraînement si tu en trouves un : ne fais que les sceaux, cinq fois de suite. Remets le Jugement et la Frappe après.", "On an elite, or a training dummy if you find one: do only the seals, five times in a row. Add Judgement and Holy Strike back afterwards."),
                done = L("Tu attends toujours le coup avant de revenir en Autorité.", "You always wait for the hit before going back to Command.") },
            { title = L("Plusieurs ennemis", "Several enemies"), spells = { "consecration", "retAura" },
                learn = L("Regrouper, puis Consécration. Surveiller le mana.", "Gather, then Consecration. Watch your mana."),
                drill = L("Trois ennemis faibles à la fois. Attends qu'ils soient tous au contact avant de la lancer.", "Three weak enemies at once. Wait until all are in melee before casting it."),
                done = L("Tu finis le groupe avec au moins un tiers de ton mana.", "You finish the pack with at least a third of your mana.") },
            { title = L("Survivre", "Surviving"), spells = { "justice", "bubble", "flash", "loh" },
                learn = L("Un ordre simple quand ta vie baisse : étourdir, bouclier, soigner, Imposition des mains en dernier.", "A simple order when your health drops: stun, shield, heal, Lay on Hands last."),
                drill = L("Prends un ennemi un peu trop fort. À 40 % de vie, Marteau de la justice et un Éclair lumineux. À 20 %, Bouclier divin et des soins.", "Take an enemy a bit too strong. At 40% health, Hammer of Justice and one Flash of Light. At 20%, Divine Shield and heals."),
                done = L("Tu ne meurs plus avec l'Imposition des mains prête.", "You no longer die with Lay on Hands ready.") },
            { title = L("Tanker : les bases", "Tanking: the basics"), spells = { "rf", "fury", "judgement", "consecration", "holyShield" },
                learn = L("Fureur vertueuse, bouclier équipé, Sceau de fureur. Jugement sur la cible principale, Consécration pour les autres.", "Righteous Fury, shield equipped, Seal of Fury. Judgement on the main target, Consecration for the others."),
                drill = L("Un donjon de niveau inférieur au tien. Avant chaque groupe, regarde Fureur vertueuse et ton sceau.", "A dungeon below your level. Before every pack, check Righteous Fury and your seal."),
                done = L("Les ennemis restent sur toi pendant tout le combat.", "Enemies stay on you for the whole fight.") },
            { title = L("Tanker : reprendre un ennemi", "Tanking: taking an enemy back"), spells = { "judgement", "swift", "justice", "bop" },
                learn = L("Voir l'ennemi qui part, le ramener au Jugement, puis au Jugement rapide, puis le Marteau.", "See the enemy that leaves, bring it back with Judgement, then Swift Judgement, then the Hammer."),
                drill = L("Avec la macro Jugement au survol : garde ta cible, ramène chaque ennemi qui s'échappe en passant la souris dessus.", "With the mouseover Judgement macro: keep your target, bring back each runaway by hovering it."),
                done = L("Tu réagis avant que ton soigneur le dise.", "You react before your healer says anything.") },
        } },
    { id = "compare", title = L("Comparer les sceaux", "Compare the seals"),
        intro = L("Un sceau agit de deux façons : à chaque coup d'arme, et quand tu le juges. Tous durent 30 secondes et tu n'en as qu'un à la fois. Clique sur une icône pour ouvrir la fiche complète.", "A seal works in two ways: on every weapon swing, and when you judge it. All last 30 seconds and you have only one at a time. Click an icon to open the full sheet."),
        table = {
            { key = "command", hit = L("chance d'un gros coup sacré en plus.", "chance of a big extra holy hit."), judge = L("gros dégâts, environ doublés sur une cible étourdie.", "big damage, about doubled on a stunned target."), pick = L("en Vindicte, tout le temps.", "as Retribution, all the time.") },
            { key = "righteousness", hit = L("un peu de dégâts sacrés, à chaque fois.", "a little holy damage, every time."), judge = L("dégâts sacrés.", "holy damage."), pick = L("avant l'Autorité, ou un coup pour libérer 3 échos.", "before Command, or for one hit to release 3 echoes.") },
            { key = "crusader", hit = L("plus de puissance d'attaque.", "more attack power."), judge = L("la cible prend plus de dégâts sacrés, environ 40 secondes.", "the target takes more holy damage for about 40 seconds."), pick = L("en ouverture sur un élite ou un boss.", "as an opener on an elite or a boss.") },
            { key = "fury", hit = L("dégâts sacrés, et absorption avec un bouclier.", "holy damage, and an absorb with a shield."), judge = L("dégâts et provocation, 3 ou 4 secondes.", "damage and taunt, 3 or 4 seconds."), pick = L("en tank, tout le temps.", "when tanking, all the time.") },
            { key = "wisdom", hit = L("chance de récupérer du mana.", "chance to regain mana."), judge = L("ceux qui frappent la cible peuvent récupérer du mana.", "those who hit the target can regain mana."), pick = L("mana bas, ou ouverture d'un long combat en tank.", "low mana, or opening a long tanking fight.") },
            { key = "light", hit = L("chance de te soigner.", "chance to heal you."), judge = L("ceux qui frappent la cible peuvent être soignés.", "those who hit the target can be healed."), pick = L("long combat où ta vie baisse doucement.", "a long fight where your health slowly drops.") },
            { key = "justiceSeal", hit = L("chance d'étourdir 2 secondes.", "chance to stun for 2 seconds."), judge = L("empêche de fuir dans Classic, à vérifier sur Forever.", "prevents fleeing in Classic, to be checked on Forever."), pick = L("ennemi qui fuit, ou lanceur de sorts en solo.", "an enemy that flees, or a caster when solo.") },
        } },
    { id = "aim", title = L("Bien cibler en combat", "Targeting well in combat"),
        intro = L("La plupart des sorts ratés partent sur la mauvaise cible, ou sur aucune. Trois habitudes règlent presque tout.", "Most wasted spells go to the wrong target, or to none. Three habits fix almost everything."),
        parts = {
            { L("Les barres de vie au-dessus des ennemis", "Health bars above enemies"),
                L("Affiche-les avec la touche « Barres de vie des ennemis » (onglet Raccourcis, Combat). Tu vois d'un coup d'œil combien ils sont, lequel est presque mort, et tu peux cliquer sur la barre au lieu du monstre.", "Show them with the \"Enemy health bars\" key (Keys tab, Combat). You see at a glance how many there are, which one is almost dead, and you can click the bar instead of the monster."),
                L("La barre de ta cible ressort des autres : vérifie-la avant ton premier Jugement.", "Your target's bar stands out from the others: check it before your first Judgement.") },
            { L("Passer d'un ennemi à l'autre", "Moving from one enemy to the next"),
                L("« Ennemi suivant » (Tab d'habitude) prend surtout les ennemis devant ta caméra. Tourne-toi vers eux avant d'appuyer. Trop loin ? « Ennemi précédent » revient en arrière.", "\"Next enemy\" (usually Tab) mostly picks enemies in front of your camera. Face them before pressing. Went too far? \"Previous enemy\" goes back."),
                L("« Cible d'avant » sert après un soin ou une bénédiction sur un allié : tu retrouves ton ennemi d'un appui.", "\"Previous target\" helps after healing or blessing an ally: one press and you are back on your enemy.") },
            { L("Viser le plus faible", "Going for the weakest"),
                L("Aucun add-on ne peut le faire à ta place : le jeu lui cache la vie des ennemis et lui interdit de choisir une cible. Toi, tu la vois.", "No add-on can do it for you: the game hides enemy health from it and forbids it to pick a target. You can see it."),
                L("Méthode : barres de vie affichées, souris sur la plus courte, puis « Cibler sous la souris » pour le prendre, ou la macro Marteau de courroux au survol pour l'achever sans changer de cible.", "Method: health bars on, mouse on the shortest one, then \"Target under the mouse\" to take it, or the mouseover Hammer of Wrath macro to finish it without changing target.") },
            { L("En groupe", "In a group"),
                L("En Vindicte, frappe la cible du tank : souris sur lui, macro « Attaquer la cible de ton allié ». Tuer les ennemis un par un va plus vite que de les blesser tous.", "As Retribution, hit the tank's target: hover them, \"Attack your ally's target\" macro. Killing enemies one by one is faster than wounding them all."),
                L("En tank, ta cible principale reste la même. Les autres sont tenus par la Consécration et repris au survol.", "When tanking, your main target stays the same. The others are held by Consecration and taken back on mouseover.") },
        } },
    { id = "attacks", title = L("Fiches : attaques", "Sheets: attacks"),
        intro = L("Les sorts de ta rotation. Survole une icône pour lire le texte exact du jeu à ton rang.", "The spells of your rotation. Hover an icon to read the exact game text at your rank."),
        spells = { "judgement", "strike", "wrath", "consecration", "exorcism", "holyWrath" } },
    { id = "seals", title = L("Fiches : sceaux", "Sheets: seals"),
        intro = L("Un seul sceau actif à la fois. Le chapitre « Comparer les sceaux » en donne la version courte.", "Only one active seal at a time. The \"Compare the seals\" chapter has the short version."),
        spells = { "command", "righteousness", "crusader", "fury", "wisdom", "light", "justiceSeal" } },
    { id = "tank", title = L("Fiches : tank", "Sheets: tanking"),
        intro = L("Les sorts propres à la Protection. Le Sceau de fureur est dans les sceaux.", "The spells specific to Protection. Seal of Fury is with the seals."),
        spells = { "rf", "holyShield", "hotr", "swift", "bulwark" } },
    { id = "control", title = L("Fiches : contrôle", "Sheets: control"),
        intro = L("Arrêter un ennemi quelques secondes, au bon moment.", "Stopping an enemy for a few seconds, at the right time."),
        spells = { "justice", "repentance" } },
    { id = "survival", title = L("Fiches : survie et aide", "Sheets: survival and help"),
        intro = L("Retiens Longanimité : après Bouclier divin, Protection divine, Rempart ou Bénédiction de protection, les autres sont bloqués un moment. Une seule de ces défenses à la fois.", "Remember Forbearance: after Divine Shield, Divine Protection, Bulwark or Blessing of Protection, the others are blocked for a while. Only one of these defences at a time."),
        spells = { "bubble", "loh", "flash", "divProt", "bop", "freedom", "cleanse" } },
    { id = "buffs", title = L("Fiches : bénédictions et auras", "Sheets: blessings and auras"),
        intro = L("Une bénédiction par joueur et par paladin, une aura par paladin. À vérifier avant chaque combat.", "One blessing per player per paladin, one aura per paladin. Check them before every fight."),
        spells = { "might", "kings", "bWisdom", "retAura", "devotion", "concentration" } },
}
LN.byId, LN.chapterOf = {}, {}
for _, c in ipairs(LN.CHAPTERS) do
    LN.byId[c.id] = c
    for _, key in ipairs(c.spells or {}) do LN.chapterOf[key] = c.id end
end
