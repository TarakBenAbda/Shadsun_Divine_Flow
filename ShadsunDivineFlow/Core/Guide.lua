-- =============================================================================
-- Shadsun Divine Flow — Core/Guide.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Contenu du guide de l'onglet « Situations » : pour chaque situation,
--      quand la choisir, l'idée, les talents conseillés, le déroulé sort par
--      sort (et pourquoi), quand changer de situation, ce qu'il faut surveiller
--      soi-même, quoi faire si un sort manque, ce que l'add-on ne peut pas voir,
--      les erreurs fréquentes et le rythme à retenir pour jouer sans l'add-on. Plus une partie commune (sceaux,
--      Jugement, bénédictions, auras, Épuration, lecture de l'écran).
--      Les textes sont en français et traduits à l'affichage (enUS_guide.lua).
--      Éléments : { "p", texte } paragraphe ; { "spell", clé, texte } sort
--      avec son icône (info-bulle du jeu au survol).
-- EN : Guide content for the Situations tab (when, idea, steps and why, what
--      to watch, common mistakes, rhythm to learn). Translated on display.
-- =============================================================================
local _, ns = ...
local G = {}
ns.Guide = G

-- -----------------------------------------------------------------------------
-- Partie commune / common part
-- -----------------------------------------------------------------------------
G.COMMON = {
    { id = "c_seals", title = "Les sceaux et le Jugement dans WoW Forever", items = {
        { "p", "Un sceau est un effet que tu poses sur toi : tant qu'il est actif, chacun de tes coups d'arme en profite. Tu n'as qu'un seul sceau à la fois ; en lancer un autre remplace le premier. Un sceau dure 30 secondes : surveille son icône dans tes buffs, en haut à droite de l'écran, et remets-le avant qu'il tombe." },
        { "spell", "judgement", "Le Jugement « libère » l'énergie de ton sceau sur la cible : des dégâts instantanés et, selon le sceau, un effet posé sur la cible. Dans Forever, le Jugement ne consomme plus le sceau : tu n'as pas à le relancer après chaque Jugement. Sa recharge est courte ; chaque seconde où il reste prêt sans être lancé, ce sont des dégâts ou de la menace perdus." },
        { "p", "Les sceaux dont l'effet se lit sur la cible (Croisé, Sagesse) servent surtout en ouverture : on les juge une fois pour poser l'effet, puis on revient au sceau de dégâts ou de tank. Quand le jeu cache tes buffs, l'add-on ne dit jamais que ton sceau manque : il te demande de le vérifier (orange)." },
    } },
    { id = "c_echo", spec = "ret", title = "Courroux descellé et les échos", items = {
        { "p", "Courroux descellé est le dernier talent de l'arbre Vindicte. Chaque coup d'arme porté sous un sceau en met une copie de côté pendant 15 secondes, jusqu'à 3 copies. Le premier coup porté sous un autre sceau dépense toutes les copies : chacune redonne au sceau stocké sa chance normale de se déclencher." },
        { "spell", "command", "Le buff à regarder s'appelle Écho d'autorité : même icône que le Sceau d'autorité, avec un chiffre (1, 2 ou 3) dessus, à côté de l'icône du sceau dans tes buffs." },
        { "spell", "righteousness", "Le geste : à 3 échos, passe en Sceau de piété. Ton coup suivant libère les trois déclenchements d'Autorité d'un seul coup. Laisse partir ce coup, puis remets aussitôt le Sceau d'autorité pour recommencer à stocker." },
        { "p", "En combat, le jeu cache aux add-ons le nombre d'échos ; l'add-on n'en invente jamais. Sous « Maintenant », la barre affiche alors « Nombre d'échos indisponible : vérifie ton buff ; à 3, appuie sur Sceau de piété », avec à sa gauche un bouton Sceau de piété cliquable, encadré en orange : c'est à toi de lire le chiffre. Après ton passage en Piété, l'add-on attend de voir disparaître l'écho (« Attends ton prochain coup réussi ») ; s'il ne peut pas le voir, il te demande de vérifier toi-même avant de remettre l'Autorité." },
    } },
    { id = "c_threat", spec = "prot", title = "La menace en Protection", items = {
        { "p", "En tank, chaque ennemi attaque celui qui lui a causé le plus de « menace ». Ton travail est d'en produire plus que tes alliés, sur chaque ennemi, du début à la fin du combat." },
        { "spell", "rf", "Fureur vertueuse multiplie la menace de tes sorts sacrés. Elle doit être active en permanence ; la barre utilitaire la signale en rouge si elle manque." },
        { "spell", "fury", "Sceau de fureur : le sceau du tank. Il te protège avec des boucliers d'absorption, et son Jugement force l'ennemi à t'attaquer : c'est aussi ta provocation." },
        { "spell", "consecration", "Consécration : de la menace sur tous les ennemis autour de toi en même temps. Indispensable contre un groupe, à doser selon ton mana." },
        { "p", "Si un ennemi part sur un allié, passe à la situation « Reprendre l'aggro » : Jugement sous Sceau de fureur pour le ramener tout de suite." },
    } },
    { id = "c_buffs", title = "Bénédictions, auras et Épuration", items = {
        { "p", "Une seule bénédiction et une seule aura comptent à la fois. La barre utilitaire encadre en rouge celles qui te manquent ; garde-les actives avant chaque combat." },
        { "spell", "might", "Bénédiction de puissance : plus de puissance d'attaque. C'est la bénédiction de la Vindicte." },
        { "spell", "bWisdom", "Bénédiction de sagesse : tu regagnes du mana en continu. À prendre quand ton mana est souvent bas." },
        { "spell", "kings", "Bénédiction des rois : toutes tes caractéristiques augmentent. C'est la meilleure pour tanker." },
        { "spell", "retAura", "Aura de vindicte : chaque ennemi qui te frappe subit des dégâts sacrés. En Protection, elle aide aussi à garder l'attention des ennemis. (L'Aura de sainteté n'existe plus dans Forever.)" },
        { "spell", "devotion", "Aura de dévotion : plus d'armure. À choisir si tu prends trop de dégâts." },
        { "spell", "cleanse", "Épuration : retire un poison, une maladie ou un effet magique. Le bouton la lance sur toi ; Maj + clic la lance sur ton allié ciblé. Quand un tel débuff est sur toi, le bouton passe en rouge et un message s'affiche sous les boutons. Un débuff retiré tôt, c'est de la vie et du temps gagnés." },
    } },
    { id = "c_screen", title = "Lire ton écran", items = {
        { "p", "En haut à droite : tes buffs (sceau, échos, bénédiction, aura) avec leur durée. Sous les boutons de la barre Divine Flow : « Maintenant » (le sort à lancer, avec sa touche sur la grande icône) et sa raison, puis l'étape à surveiller ou « Ensuite », puis un message. Couleurs : vert = conseillé et vérifié ; orange = conseillé mais à vérifier par toi (portée, recharge ou vie inconnues, la raison le dit), ou étape à surveiller ; bleu = ce qui vient ensuite si tout se passe comme prévu ; rouge = alerte ou effet manquant ; gris = en attente ou information indisponible. Le survol du bouton conseillé montre son objectif et les sorts écartés." },
        { "p", "Un bouton grisé n'est pas utilisable pour l'instant ; rouge, la cible est hors de portée ; bleu, il te manque du mana. Le gros chiffre au centre d'un bouton est sa recharge, ou le temps restant de son effet (sceau, bénédiction)." },
    } },
}

-- -----------------------------------------------------------------------------
-- Situations / situations (clé = identifiant de situation)
-- -----------------------------------------------------------------------------
G.SIT = {}

G.SIT.ret_solo = {
    when = "Monstres normaux, en quête ou en exploration, qui meurent en 10 à 20 secondes. Pas d'élite, pas de groupe d'ennemis serrés.",
    idea = "Ton sceau ajoute des dégâts sacrés à chacun de tes coups d'arme : c'est ta première source de dégâts, il reste donc toujours actif. Tout le reste se lance dès que c'est prêt, pour ne jamais laisser une recharge dormir. Pas de Sceau du Croisé : le monstre meurt avant que son effet ne rapporte.",
    talents = "Jugement amélioré (Jugement toutes les 8 s au lieu de 10), Sceau d'autorité (niveau 20 environ), puis Courroux descellé au bout de l'arbre Vindicte.",
    steps = {
        { "command", "Sceau d'autorité, toujours actif. Tes coups d'arme ont une chance d'infliger des dégâts sacrés en plus, très forts avec une arme lente. Remets-le quand son icône approche de la fin (moins de 3 secondes)." },
        { "righteousness", "Sans Sceau d'autorité (avant le talent) : Sceau de piété comme sceau principal, toujours actif." },
        { "judgement", "Jugement dès qu'il est prêt : gros dégâts instantanés, sans perdre le sceau. C'est ton sort le plus rentable." },
        { "wrath", "Marteau de courroux quand la cible passe sous 20 % de vie : il ne s'utilise qu'à ce moment-là et achève vite. Il a un court temps d'incantation." },
        { "strike", "Frappe sacrée dès qu'elle est prête : une attaque d'arme renforcée de dégâts sacrés." },
        { "exorcism", "Exorcisme contre un mort-vivant ou un démon : de gros dégâts sacrés, inutilisable sur les autres cibles." },
    },
    switch = "Élite ou cible qui dure : « Élite / boss ». Trois ennemis ou plus : « Plusieurs ennemis ».",
    watch = "Le chiffre sur l'icône Écho d'autorité. À 3 : Sceau de piété, un coup, puis Sceau d'autorité.",
    alternatives = "Pas de Sceau d'autorité : Sceau de piété en permanence. Pas de Courroux descellé : jamais d'échange de sceaux. Pas d'Exorcisme ou de Marteau de courroux (bas niveau) : Jugement et Frappe sacrée suffisent.",
    limits = "En combat, le jeu cache le nombre d'échos, les auras et parfois les recharges : l'add-on suit tes lancements et marque en orange ce qu'il ne peut pas vérifier.",
    mistakes = "Laisser le sceau tomber pendant le combat. Garder le Jugement en réserve. Passer en Piété avant 3 échos : le gain est plus petit et coûte un temps de recharge global.",
    without = "Autorité toujours active, Jugement à chaque recharge, Frappe sacrée à chaque recharge, Marteau de courroux sous 20 %. À 3 échos : Piété, un coup, Autorité.",
}

G.SIT.ret_single = {
    when = "Élites, boss, monstres rares, et toute cible qui a beaucoup plus de vie que toi : le combat dure assez longtemps pour qu'un effet posé en ouverture rapporte.",
    idea = "On commence par affaiblir la cible avec le Jugement du Croisé, qui lui fait prendre plus de dégâts sacrés. Ensuite, c'est la rotation de dégâts habituelle : Sceau d'autorité, Jugement et Frappe sacrée dès qu'ils sont prêts, avec l'échange de sceaux à 3 échos.",
    talents = "Jugement amélioré, Sceau d'autorité, Courroux descellé ; Sceau du Croisé amélioré si tu le prends.",
    steps = {
        { "crusader", "Ouverture : Sceau du Croisé. Il ne sert qu'à être jugé tout de suite." },
        { "judgement", "Jugement sous Croisé : la cible garde le Jugement du Croisé et prend plus de dégâts sacrés de ta part (40 s sur Forever d'après les sources, à confirmer en jeu)." },
        { "command", "Puis Sceau d'autorité pour le reste du combat, renouvelé avant la fin de ses 30 secondes." },
        { "judgement", "Jugement à chaque recharge." },
        { "wrath", "Marteau de courroux sous 20 % de vie de la cible." },
        { "strike", "Frappe sacrée à chaque recharge." },
        { "righteousness", "À 3 échos : Sceau de piété pour un coup, puis Autorité." },
        { "exorcism", "Exorcisme contre un mort-vivant ou un démon." },
    },
    switch = "La cible meurt vite : « Solo / leveling ». Plusieurs ennemis arrivent : « Plusieurs ennemis ».",
    watch = "Le Croisé posé sur la cible au début (l'add-on le déduit de ton Jugement), puis le chiffre des échos.",
    alternatives = "Pas de Sceau du Croisé : passe l'ouverture, commence directement en Autorité (ou Piété).",
    limits = "En combat, l'add-on ne lit pas toujours les débuffs de la cible : il déduit le Croisé de ton Jugement réussi. Le nombre d'échos n'est jamais deviné.",
    mistakes = "Ouvrir au Croisé sur un monstre normal : le combat finit avant que ça rapporte (choisis alors « Solo / leveling »). Oublier de repasser en Autorité après le Jugement du Croisé.",
    without = "Croisé, Jugement, puis Autorité. Ensuite comme en solo : Jugement et Frappe sacrée à chaque recharge, Marteau sous 20 %, Piété à 3 échos.",
}

G.SIT.ret_aoe = {
    when = "Trois ennemis ou plus regroupés autour de toi.",
    idea = "La Consécration touche tous les ennemis dans la zone pendant plusieurs secondes : contre un groupe, elle rapporte plus que n'importe quelle attaque sur une seule cible. Mais elle coûte cher en mana ; c'est elle qu'on coupe en premier quand le mana baisse.",
    talents = "Les mêmes qu'en solo ; la Consécration est apprise au niveau 20 pour toutes les spécialisations.",
    steps = {
        { "command", "Sceau d'autorité actif." },
        { "judgement", "Jugement dès qu'il est prêt." },
        { "consecration", "Consécration sous le groupe, tant que ton mana est au-dessus du seuil choisi dans les réglages (30 % par défaut). L'add-on vérifie qu'un ennemi est au contact." },
        { "holyWrath", "Colère divine si ce sont des morts-vivants ou des démons regroupés : l'add-on ne peut pas compter les ennemis, il te la propose en orange." },
        { "wrath", "Marteau de courroux sur une cible sous 20 %." },
        { "strike", "Frappe sacrée dès qu'elle est prête." },
        { "exorcism", "Exorcisme contre un mort-vivant ou un démon." },
    },
    switch = "Il ne reste qu'un ennemi : « Solo / leveling » ou « Élite / boss ».",
    watch = "Ton mana : sous le seuil, la Consécration est mise de côté et un message l'indique.",
    alternatives = "Pas de Consécration (avant le niveau 20) : la rotation de « Solo / leveling ».",
    limits = "L'add-on ne sait pas combien d'ennemis t'entourent : c'est toi qui choisis cette situation.",
    mistakes = "Lancer la Consécration contre un seul ennemi. Vider ton mana dès le début d'un long combat.",
    without = "Autorité, Jugement, Consécration sous le groupe, puis Frappe sacrée. Sans mana, garde Jugement et Frappe seulement.",
}

G.SIT.ret_control = {
    when = "Une cible sensible aux étourdissements, quand ton Jugement va être prêt.",
    idea = "Le Jugement d'autorité fait à peu près le double de dégâts sur une cible étourdie ou neutralisée. On étourdit donc juste avant le Jugement, puis on juge aussitôt.",
    talents = "Sceau d'autorité (indispensable ici), Repentir (talent Vindicte), Marteau de la justice amélioré si tu le prends.",
    steps = {
        { "command", "Sceau d'autorité actif : c'est son Jugement qui double." },
        { "justice", "Marteau de la justice juste avant que le Jugement soit prêt : la cible est étourdie quelques secondes. Longue recharge, garde-le pour ça." },
        { "repentance", "Repentir à la place sur un humanoïde : il neutralise la cible (un coup le rompt)." },
        { "judgement", "Jugement pendant que la cible est étourdie : dégâts doublés." },
        { "strike", "Puis la rotation habituelle : Frappe sacrée, Marteau de courroux sous 20 %, échos." },
    },
    switch = "Boss ou cible insensible : « Élite / boss ». Pas de Sceau d'autorité : « Solo / leveling ».",
    watch = "La cible étourdie : l'add-on sait que ton Marteau ou ton Repentir est parti, pas qu'il a pris. Le Jugement qui suit est en orange : vérifie l'étourdissement à l'écran.",
    alternatives = "Pas de Repentir : Marteau de la justice seulement. Pas de Sceau d'autorité : cette situation n'apporte rien, prends « Solo / leveling ».",
    limits = "Les immunités de la cible ne sont pas lisibles par l'add-on ; les boss sont exclus d'office.",
    mistakes = "Étourdir alors que le Jugement a encore une longue recharge : l'étourdissement est gaspillé. Essayer sur une cible insensible (beaucoup de boss).",
    without = "Regarde la recharge du Jugement ; à environ 1 seconde de la fin : Marteau de la justice, puis Jugement.",
}

G.SIT.prot_single = {
    when = "Tu tanks un boss ou un élite pour ton groupe.",
    idea = "En tank, l'objectif n'est pas les dégâts mais la menace : que l'ennemi te frappe toi, et pas tes alliés. On ouvre avec le Jugement de sagesse pour poser son effet, puis on passe au Sceau de fureur, le sceau du tank.",
    talents = "Bouclier sacré, Rempart de templier, Devoir sacré (recharges défensives plus courtes), Sceau de fureur amélioré pour le mana, Serment du bouclier.",
    steps = {
        { "rf", "Fureur vertueuse active en permanence : tes sorts sacrés génèrent beaucoup plus de menace. Sans elle, tu perds l'aggro." },
        { "wisdom", "Ouverture : Sceau de sagesse." },
        { "judgement", "Jugement sous Sagesse : l'effet posé sur la cible rend du mana à ceux qui la frappent, et tu prends l'aggro tout de suite." },
        { "fury", "Puis Sceau de fureur : il te protège avec des boucliers d'absorption, et son Jugement force l'ennemi à t'attaquer." },
        { "judgement", "Jugement à chaque recharge : c'est ta menace principale." },
        { "consecration", "Consécration si ton mana le permet : de la menace en continu." },
        { "holyShield", "Bouclier sacré : plus de chances de bloquer et des dégâts sacrés à chaque blocage. Garde-le actif." },
        { "strike", "Frappe sacrée dès qu'elle est prête ; avec Serment du bouclier, elle frappe avec ton bouclier et déclenche ton Bouclier sacré sans en consommer les charges." },
    },
    switch = "Plusieurs ennemis : « Tank pack ». Un ennemi part sur un allié : « Reprendre l'aggro ». Ta vie chute : « Urgence ».",
    watch = "Que la cible te frappe bien toi. Si elle part sur un allié, passe à la situation « Reprendre l'aggro ».",
    alternatives = "Pas de Sceau de fureur (avant le niveau 10) : Sceau de piété. Pas de Bouclier sacré : Jugement, Frappe sacrée et Consécration.",
    limits = "La menace et la cible de ta cible peuvent être cachées par le jeu : l'add-on le dit au lieu de supposer que tout va bien.",
    mistakes = "Oublier la Fureur vertueuse. Rester en Sceau de sagesse après l'ouverture. Vider ton mana en Consécration au début d'un long combat.",
    without = "Fureur vertueuse ; Sagesse, Jugement ; Fureur ; puis Jugement, Bouclier sacré, Frappe sacrée, Consécration si le mana suit.",
}

G.SIT.prot_aoe = {
    when = "Tu tanks plusieurs ennemis à la fois.",
    idea = "La menace doit toucher tout le groupe, pas une seule cible : la Consécration et les sorts de zone passent devant.",
    talents = "Les mêmes qu'en mono-cible ; Marteau du vertueux au niveau 40.",
    steps = {
        { "fury", "Sceau de fureur actif." },
        { "consecration", "Consécration sous le groupe : la menace sur tous les ennemis à la fois." },
        { "judgement", "Jugement sur la cible principale." },
        { "holyWrath", "Colère divine contre des morts-vivants ou des démons : elle les étourdit 2 secondes (source bêta). Quand plusieurs ennemis te frappent, son incantation peut être gênée (temps d'incantation non vérifié sur Forever) : l'add-on la propose alors en orange, après le Bouclier sacré." },
        { "holyShield", "Bouclier sacré pour encaisser les coups de tout le groupe ; quand tu encaisses, il passe avant la Consécration. Il n'est pas renouvelé tant qu'il est vu actif." },
        { "hotr", "Marteau du vertueux : il frappe ta cible et les ennemis proches." },
        { "strike", "Frappe sacrée." },
        { "exorcism", "Exorcisme contre un mort-vivant ou un démon." },
    },
    switch = "Il ne reste qu'un ennemi : « Tank mono-cible ».",
    watch = "Les ennemis qui partent vers un allié, et ton mana.",
    alternatives = "Pas de Consécration : Jugement sur chaque ennemi à tour de rôle. Pas de Marteau du vertueux : Frappe sacrée.",
    limits = "L'add-on ne voit que ta cible : il ne sait pas quel autre ennemi du groupe frappe un allié.",
    mistakes = "Taper une seule cible pendant que les autres frappent tes alliés.",
    without = "Fureur, Consécration, Jugement, puis Bouclier sacré et Marteau du vertueux.",
}

G.SIT.prot_taunt = {
    when = "Un ennemi a quitté ton personnage et frappe un allié.",
    idea = "Sous Sceau de fureur, ton Jugement force l'ennemi à t'attaquer quelques secondes (3 ou 4 selon les sources) : c'est ta provocation.",
    talents = "Jugement rapide (Protection) pour une seconde provocation.",
    steps = {
        { "fury", "Sceau de fureur actif : sans lui, le Jugement ne provoque pas." },
        { "judgement", "Jugement sur l'ennemi qui frappe l'allié : il revient sur toi." },
        { "swift", "Jugement rapide si le Jugement est en recharge : il le rend disponible tout de suite." },
        { "justice", "Marteau de la justice pour étourdir l'ennemi et gagner du temps." },
    },
    switch = "L'ennemi est revenu sur toi : retour à « Tank mono-cible » ou « Tank pack ».",
    watch = "Sur qui frappe la cible : le jeu peut cacher cette information en combat ; regarde la cible de ta cible.",
    alternatives = "Pas de Jugement rapide : Marteau de la justice en secours. Pas de Sceau de fureur : aucune provocation, demande de l'aide.",
    limits = "Quand la menace est illisible, l'add-on s'appuie sur la cible de la cible et affiche la provocation en orange. Il ne sait pas si la cible est insensible à la provocation. Si un allié désigné tank a la cible, il ne te pousse pas à la reprendre.",
    mistakes = "Provoquer sans Sceau de fureur. Garder Jugement rapide alors qu'un allié fragile se fait frapper.",
    without = "Fureur actif ; ennemi qui part : Jugement ; Jugement en recharge : Jugement rapide, sinon Marteau de la justice.",
}

G.SIT.prot_emergency = {
    when = "Ta vie descend sous le seuil d'urgence (35 % par défaut, réglable).",
    idea = "Une défense à la fois, de la moins coûteuse à la plus coûteuse : on garde la plus forte pour le dernier moment. Plusieurs laissent Longanimité, qui empêche d'en relancer une autre pendant un moment.",
    talents = "Rempart de templier, Devoir sacré (recharges de Rempart, Bouclier divin et Protection divine réduites).",
    steps = {
        { "bulwark", "Rempart de templier en premier : il absorbe des dégâts jusqu'à l'équivalent de toute ta vie pendant 8 secondes." },
        { "divProt", "Protection divine si tu n'as pas Longanimité." },
        { "bubble", "Bouclier divin sous 20 % de vie : immunité, mais il laisse Longanimité, et sur Forever il réduirait tes dégâts de 50 % (source bêta) : moins de menace pendant sa durée. En groupe, l'add-on le propose en orange." },
        { "loh", "Imposition des mains sous 15 %, en dernier recours, toujours sur toi : elle rend toute ta vie mais vide ton mana (20 minutes de recharge sur Forever). Le bouton Divine Flow la lance sur toi ; un bouton de tes barres du jeu viserait ta cible amie si tu en as une." },
        { "justice", "Marteau de la justice pour étourdir l'ennemi qui te frappe." },
        { "flash", "Éclair lumineux sur toi, hors combat, pour remonter vite." },
    },
    switch = "Ta vie est remontée : retour à ta situation de tank.",
    watch = "Ta barre de vie, et Longanimité dans tes débuffs.",
    alternatives = "Pas de Rempart de templier : Protection divine puis Bouclier divin. Tout est en recharge : recule, potion, demande un soin (l'add-on l'affiche en rouge).",
    limits = "Si le jeu cache ta vie, l'add-on ne dit jamais « aucune urgence » : il te demande de surveiller ta barre de vie. La Longanimité est suivie depuis tes lancements quand elle n'est pas lisible.",
    mistakes = "Utiliser l'Imposition des mains trop tôt. Lancer le Bouclier divin juste avant une phase dangereuse et ne plus l'avoir.",
    without = "Rempart, puis Protection divine ou Bouclier divin sous 20 %, Imposition des mains sur toi en dernier.",
}

-- Texte d'un sort absent du grimoire / text for a spell not in your spellbook
G.NOT_KNOWN = "Pas dans tes sorts actuels : talent, niveau requis, ou autre spécialisation."

-- Titre placé avant les sections communes / heading before the common sections
G.COMMON_TITLE = "Bases communes à toutes les situations"

G.SECTIONS = {
    { "when", "Quand choisir cette situation" },
    { "idea", "L'idée" },
    { "talents", "Talents conseillés" },
    { "steps", "Le déroulé, étape par étape" },
    { "switch", "Quand changer de situation" },
    { "watch", "À surveiller toi-même" },
    { "alternatives", "Si un sort te manque" },
    { "limits", "Ce que l'add-on ne peut pas voir" },
    { "mistakes", "Erreurs fréquentes" },
    { "without", "Pour jouer sans l'add-on" },
}
