-- =============================================================================
-- Shadsun Divine Flow — Core/Macros.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Bibliothèque de macros de l'onglet « Macros ». Chaque macro a un titre,
--      ce qu'elle fait, quand l'utiliser, quand l'éviter et son texte, écrit
--      avec les noms de sorts de TON client. La vraie macro du jeu n'est créée
--      qu'au moment où tu tires son icône (hors combat). L'add-on n'écrase
--      jamais une macro que tu as modifiée, et n'appuie jamais à ta place :
--      un appui = un sort, choisi par toi.
--      L("français", "English") enregistre la traduction à côté du texte.
-- EN : Macro library of the "Macros" tab. The game macro is only created when
--      you drag its icon (out of combat). Never overwrites a macro you edited.
-- =============================================================================
local _, ns = ...
local TR = ns.T
local S = ns.Spells
local MC = {}
ns.Macros = MC

local function L(fr, en) ns.EN[fr] = en; return fr end

MC.MAX_BODY = 255          -- limite du jeu / game limit
MC.MAX_CHAR = 18           -- macros par personnage / per-character macros
MC.MAX_GENERAL = 120       -- macros communes / general macros
MC.DYNAMIC_ICON = 134400   -- « ? » : l'icône suit le sort (#showtooltip)

MC.GROUPS = {
    { "ret", L("Vindicte : dégâts", "Retribution: damage") },
    { "prot", L("Protection : tank", "Protection: tanking") },
    { "target", L("Ciblage et contrôle", "Targeting and control") },
    { "support", L("Survie et soutien", "Survival and support") },
}

-- Ennemi survolé vivant, sinon ta cible / living hovered enemy, else your target
local FOE = "[@mouseover,harm,nodead][harm,nodead] "
-- Allié survolé, sinon allié ciblé, sinon toi / hovered ally, targeted ally, you
local ALLY = "[@mouseover,help,nodead][help,nodead][@player] "

-- name : nom de la macro dans le jeu (16 caractères au plus) / in-game name
-- key  : sort de l'icône ; keys : sorts utilisés ; over : vise l'ennemi survolé
MC.LIST = {
    -- Vindicte ----------------------------------------------------------------
    { id = "strike", group = "ret", name = "DF Frappe", key = "strike", keys = { "strike" },
        title = L("Frappe sacrée + attaque auto", "Holy Strike + auto attack"),
        what = L("Lance la Frappe sacrée et démarre ton attaque auto en même temps.", "Casts Holy Strike and starts your auto attack at the same time."),
        when = L("Tout le temps, à la place du sort simple. Tes coups d'arme font une grande partie de tes dégâts et déclenchent ton sceau : cette macro évite d'oublier de les lancer.", "All the time, instead of the plain spell. Your weapon swings are a large part of your damage and trigger your seal: this macro makes sure they are running."),
        avoid = L("Près d'un ennemi endormi ou neutralisé par un allié : l'attaque auto le réveillerait.", "Next to an enemy that an ally has put to sleep or incapacitated: auto attack would wake it."),
        body = function(N) return "#showtooltip\n/startattack [harm,nodead]\n/cast [harm,nodead] " .. N("strike") end },
    { id = "judge", group = "ret", name = "DF Jugement", key = "judgement", keys = { "judgement", "command" },
        title = L("Jugement (Maj : Sceau d'autorité)", "Judgement (Shift: Seal of Command)"),
        what = L("Appui simple : Jugement et attaque auto. Avec Maj : remet le Sceau d'autorité.", "Plain press: Judgement and auto attack. With Shift: recasts Seal of Command."),
        when = L("Pour économiser une touche : ton sceau et ton Jugement, les deux gestes qui reviennent le plus, sont au même endroit.", "To save a key: your seal and your Judgement, the two moves you repeat most, sit in one place."),
        avoid = L("Si tu confonds Maj + touche avec un autre raccourci : garde alors deux boutons séparés.", "If Shift + key is already another keybind for you: keep two separate buttons."),
        body = function(N) return "#showtooltip\n/startattack [nomod:shift,harm,nodead]\n/cast [mod:shift] " .. N("command") .. "; " .. N("judgement") end },
    { id = "wrathover", group = "ret", name = "DF Courroux", key = "wrath", keys = { "wrath" }, over = true,
        title = L("Marteau de courroux au survol", "Hammer of Wrath on mouseover"),
        what = L("Lance le Marteau de courroux sur l'ennemi sous ta souris, sans changer de cible. Rien sous la souris : sur ta cible.", "Throws Hammer of Wrath at the enemy under your mouse without changing target. Nothing under the mouse: at your target."),
        when = L("Contre plusieurs ennemis : affiche les barres de vie, passe la souris sur celui qui est presque mort (moins de 20 %) et appuie. C'est la réponse la plus proche de « viser le plus faible ».", "Against several enemies: show the health bars, hover the one that is almost dead (below 20%) and press. This is the closest thing to \"target the weakest\"."),
        avoid = L("Au-dessus de 20 % de vie, le jeu refuse le sort. Garde la souris immobile sur l'ennemi au moment de l'appui.", "Above 20% health the game refuses the spell. Keep the mouse still on the enemy when you press."),
        body = function(N) return "#showtooltip\n/cast " .. FOE .. N("wrath") end },
    { id = "seals", group = "ret", name = "DF Sceaux", key = "command", keys = { "command", "righteousness" },
        title = L("Autorité (Maj : Piété, pour les échos)", "Command (Shift: Righteousness, for echoes)"),
        what = L("Appui simple : Sceau d'autorité. Avec Maj : Sceau de piété.", "Plain press: Seal of Command. With Shift: Seal of Righteousness."),
        when = L("Avec Courroux descellé : à 3 échos, Maj + touche, attends un coup, puis la touche seule. Tu gardes la décision, donc tu apprends à lire le chiffre.", "With Unsealed Wrath: at 3 echoes, Shift + key, wait for one hit, then the key alone. The decision stays yours, so you learn to read the number."),
        avoid = L("Une macro qui alterne les deux sceaux toute seule existe ailleurs : elle ne compte pas tes échos et finit par se décaler.", "Macros that alternate both seals on their own exist elsewhere: they do not count your echoes and end up out of step."),
        body = function(N) return "#showtooltip\n/cast [mod:shift] " .. N("righteousness") .. "; " .. N("command") end },
    { id = "crusader", group = "ret", name = "DF Ouverture", key = "judgement", keys = { "crusader", "judgement" },
        title = L("Ouverture au Croisé (Maj, puis sans Maj)", "Crusader opener (Shift, then without)"),
        what = L("Avec Maj : Sceau du Croisé. Appui simple : Jugement.", "With Shift: Seal of the Crusader. Plain press: Judgement."),
        when = L("Au début d'un combat contre un élite ou un boss : Maj + touche avant d'arriver au contact, puis la touche. La cible prend ensuite plus de dégâts sacrés. Repasse aussitôt en Sceau d'autorité.", "At the start of a fight against an elite or a boss: Shift + key before reaching melee, then the key. The target then takes more holy damage. Go straight back to Seal of Command."),
        avoid = L("Sur un monstre normal : il meurt avant que l'effet rapporte.", "On a normal monster: it dies before the effect pays off."),
        body = function(N) return "#showtooltip\n/startattack [nomod:shift,harm,nodead]\n/cast [mod:shift] " .. N("crusader") .. "; " .. N("judgement") end },
    { id = "exorcism", group = "ret", name = "DF Exorcisme", key = "exorcism", keys = { "exorcism" }, over = true,
        title = L("Exorcisme au survol", "Exorcism on mouseover"),
        what = L("Exorcisme sur l'ennemi survolé, sinon sur ta cible.", "Exorcism on the hovered enemy, otherwise on your target."),
        when = L("Contre les morts-vivants et les démons : pour attirer un ennemi de loin, ou toucher un deuxième ennemi sans quitter le premier.", "Against undead and demons: to pull an enemy from range, or hit a second enemy without leaving the first."),
        avoid = L("Sur les autres types d'ennemis, le sort est refusé. Attention à ne pas attirer un groupe en survolant le mauvais ennemi.", "On other enemy types the spell is refused. Careful not to pull a group by hovering the wrong enemy."),
        body = function(N) return "#showtooltip\n/cast " .. FOE .. N("exorcism") end },
    -- Protection --------------------------------------------------------------
    { id = "tauntover", group = "prot", name = "DF Reprise", key = "judgement", keys = { "judgement", "fury" }, over = true,
        title = L("Jugement au survol (reprendre un ennemi)", "Judgement on mouseover (take an enemy back)"),
        what = L("Jugement sur l'ennemi survolé, sinon sur ta cible. Sous Sceau de fureur, il le force à t'attaquer quelques secondes.", "Judgement on the hovered enemy, otherwise on your target. Under Seal of Fury it forces the enemy to attack you for a few seconds."),
        when = L("Un ennemi court vers ton soigneur : souris dessus, un appui, il revient. Tu gardes ta cible principale.", "An enemy runs to your healer: hover it, press once, it comes back. You keep your main target."),
        avoid = L("Sans Sceau de fureur, le Jugement ne provoque pas. Portée courte (environ 10 mètres) : approche-toi d'abord. Ne prends pas l'ennemi d'un autre tank.", "Without Seal of Fury, Judgement does not taunt. Short range (about 10 yards): move closer first. Do not take another tank's enemy."),
        body = function(N) return "#showtooltip\n/cast " .. FOE .. N("judgement") end },
    { id = "fury", group = "prot", name = "DF Fureur", key = "judgement", keys = { "judgement", "fury" },
        title = L("Jugement (Maj : Sceau de fureur)", "Judgement (Shift: Seal of Fury)"),
        what = L("Appui simple : Jugement et attaque auto. Avec Maj : remet le Sceau de fureur.", "Plain press: Judgement and auto attack. With Shift: recasts Seal of Fury."),
        when = L("Ta touche de base en tank : le sceau avant le combat avec Maj, puis Jugement à chaque recharge.", "Your basic tanking key: the seal before the fight with Shift, then Judgement on every cooldown."),
        avoid = L("Avant un Jugement de sagesse en ouverture : lance d'abord le Sceau de sagesse, puis cette touche.", "When you want to open with Judgement of Wisdom: cast Seal of Wisdom first, then this key."),
        body = function(N) return "#showtooltip\n/startattack [nomod:shift,harm,nodead]\n/cast [mod:shift] " .. N("fury") .. "; " .. N("judgement") end },
    { id = "bulwark", group = "prot", name = "DF Rempart", key = "bulwark", keys = { "bulwark", "divProt" },
        title = L("Rempart de templier (Maj : Protection divine)", "Templar's Bulwark (Shift: Divine Protection)"),
        what = L("Appui simple : Rempart de templier. Avec Maj : Protection divine.", "Plain press: Templar's Bulwark. With Shift: Divine Protection."),
        when = L("Ta touche de survie en tank. Rempart d'abord : il absorbe les dégâts et tu continues à te battre.", "Your tanking survival key. Bulwark first: it absorbs damage and you keep fighting."),
        avoid = L("Protection divine t'empêche d'attaquer, donc tu perds de la menace. L'un laisse Longanimité, qui bloque l'autre pendant un moment : n'espère pas les enchaîner.", "Divine Protection stops you from attacking, so you lose threat. One leaves Forbearance, which blocks the other for a while: do not expect to chain them."),
        body = function(N) return "#showtooltip\n/cast [mod:shift] " .. N("divProt") .. "; " .. N("bulwark") end },
    { id = "hotr", group = "prot", name = "DF Vertueux", key = "hotr", keys = { "hotr", "strike" },
        title = L("Marteau du vertueux (Maj : Frappe sacrée)", "Hammer of the Righteous (Shift: Holy Strike)"),
        what = L("Appui simple : Marteau du vertueux et attaque auto. Avec Maj : Frappe sacrée.", "Plain press: Hammer of the Righteous and auto attack. With Shift: Holy Strike."),
        when = L("Plusieurs ennemis : appui simple. Un seul ennemi : Maj. Les deux partageraient la même recharge (une source) : tu choisis selon le nombre d'ennemis.", "Several enemies: plain press. A single enemy: Shift. Both are said to share one cooldown (one source): choose by the number of enemies."),
        avoid = L("Près d'un ennemi neutralisé : le Marteau touche aussi les ennemis proches.", "Next to an incapacitated enemy: the Hammer also hits nearby enemies."),
        body = function(N) return "#showtooltip\n/startattack [harm,nodead]\n/cast [mod:shift] " .. N("strike") .. "; " .. N("hotr") end },
    -- Ciblage et contrôle -----------------------------------------------------
    { id = "attack", group = "target", name = "DF Attaque", icon = 132223, keys = {},
        title = L("Trouver un ennemi et attaquer", "Find an enemy and attack"),
        what = L("Si tu n'as pas d'ennemi vivant en cible, prend l'ennemi le plus proche, puis démarre l'attaque auto. Si ta cible est bonne, elle ne change pas.", "If you have no living enemy targeted, picks the nearest enemy, then starts auto attack. If your target is fine, it does not change."),
        when = L("Juste après la mort d'un ennemi : un appui et tu frappes le suivant.", "Right after an enemy dies: one press and you are hitting the next one."),
        avoid = L("Près d'ennemis que tu ne veux pas réveiller : « le plus proche » peut être le mauvais.", "Near enemies you do not want to wake: \"the nearest\" may be the wrong one."),
        body = function() return "/targetenemy [noharm][dead]\n/startattack" end },
    { id = "assist", group = "target", name = "DF Assistance", icon = 132333, keys = {},
        title = L("Attaquer la cible de ton allié", "Attack your ally's target"),
        what = L("Prend la cible de l'allié survolé (ou ciblé) et démarre l'attaque auto.", "Takes the target of the hovered (or targeted) ally and starts auto attack."),
        when = L("En donjon, en Vindicte : souris sur le tank dans ton groupe, un appui, et tu tapes le même ennemi que lui. Tu ne voles plus l'attention d'un autre ennemi.", "In a dungeon as Retribution: hover the tank in your group frames, press once, and you hit the same enemy. You no longer grab another enemy's attention."),
        avoid = L("Si ton allié n'a pas d'ennemi en cible, rien d'utile ne se passe.", "If your ally has no enemy targeted, nothing useful happens."),
        body = function() return "/assist [@mouseover,help,nodead][help,nodead]\n/startattack [harm,nodead]" end },
    { id = "justiceover", group = "target", name = "DF Marteau", key = "justice", keys = { "justice" }, over = true,
        title = L("Marteau de la justice au survol", "Hammer of Justice on mouseover"),
        what = L("Étourdit l'ennemi survolé, sinon ta cible.", "Stuns the hovered enemy, otherwise your target."),
        when = L("Un ennemi incante un soin ou un gros sort, ou frappe un allié : étourdis-le sans lâcher ta cible.", "An enemy is casting a heal or a big spell, or is hitting an ally: stun it without dropping your target."),
        avoid = L("Beaucoup de boss y sont insensibles. Longue recharge (environ 1 minute) : ne le gaspille pas sur un ennemi presque mort.", "Many bosses are immune. Long cooldown (about 1 minute): do not waste it on an enemy that is almost dead."),
        body = function(N) return "#showtooltip\n/cast " .. FOE .. N("justice") end },
    { id = "repentover", group = "target", name = "DF Repentir", key = "repentance", keys = { "repentance" }, over = true,
        title = L("Repentir au survol", "Repentance on mouseover"),
        what = L("Neutralise l'humanoïde survolé, sinon ta cible, pendant quelques secondes.", "Incapacitates the hovered humanoid, otherwise your target, for a few seconds."),
        when = L("Deux humanoïdes arrivent : neutralise le deuxième pendant que tu tues le premier.", "Two humanoids come at you: incapacitate the second while you kill the first."),
        avoid = L("Tout dégât le réveille : pas de Consécration à côté. Humanoïdes seulement.", "Any damage wakes it: no Consecration nearby. Humanoids only."),
        body = function(N) return "#showtooltip\n/cast " .. FOE .. N("repentance") end },
    -- Survie et soutien -------------------------------------------------------
    { id = "loh", group = "support", name = "DF Imposition", key = "loh", keys = { "loh" },
        title = L("Imposition des mains : allié survolé, sinon toi", "Lay on Hands: hovered ally, otherwise you"),
        what = L("Sur l'allié survolé, sinon l'allié ciblé, sinon toi.", "On the hovered ally, otherwise the targeted ally, otherwise you."),
        when = L("Dernier recours : le tank ou le soigneur va mourir, ou toi.", "Last resort: the tank or the healer is about to die, or you are."),
        avoid = L("Pour te sauver toi, vérifie que ta souris n'est pas sur un allié. Vide ton mana, et environ 20 minutes de recharge.", "To save yourself, make sure your mouse is not on an ally. Drains your mana, and about 20 minutes of cooldown."),
        body = function(N) return "#showtooltip\n/cast " .. ALLY .. N("loh") end },
    { id = "flash", group = "support", name = "DF Eclair", key = "flash", keys = { "flash" },
        title = L("Éclair lumineux : allié survolé, sinon toi", "Flash of Light: hovered ally, otherwise you"),
        what = L("Petit soin rapide sur l'allié survolé, sinon l'allié ciblé, sinon toi.", "Small quick heal on the hovered ally, otherwise the targeted ally, otherwise you."),
        when = L("Entre deux combats, ou pour aider sans perdre l'ennemi que tu cibles.", "Between two fights, or to help without losing the enemy you are targeting."),
        avoid = L("Pendant que plusieurs ennemis te frappent : l'incantation recule à chaque coup.", "While several enemies are hitting you: each hit pushes the cast back."),
        body = function(N) return "#showtooltip\n/cast " .. ALLY .. N("flash") end },
    { id = "cleanse", group = "support", name = "DF Epuration", key = "cleanse", keys = { "cleanse" },
        title = L("Épuration : allié survolé, sinon toi", "Cleanse: hovered ally, otherwise you"),
        what = L("Retire un poison, une maladie et un effet magique de l'allié survolé, sinon l'allié ciblé, sinon toi.", "Removes a poison, a disease and a magic effect from the hovered ally, otherwise the targeted ally, otherwise you."),
        when = L("En groupe : passe la souris sur le cadre du joueur qui a le mauvais effet et appuie.", "In a group: hover the frame of the player with the bad effect and press."),
        avoid = L("Quand rien n'est à retirer : le jeu refuse ou tu dépenses du mana pour rien. Les malédictions ne sont pas concernées.", "When there is nothing to remove: the game refuses or you waste mana. Curses are not covered."),
        body = function(N) return "#showtooltip\n/cast " .. ALLY .. N("cleanse") end },
    { id = "bop", group = "support", name = "DF Protection", key = "bop", keys = { "bop" },
        title = L("Bénédiction de protection : allié survolé, sinon toi", "Blessing of Protection: hovered ally, otherwise you"),
        what = L("Rend l'allié insensible aux coups physiques quelques secondes.", "Makes the ally immune to physical attacks for a few seconds."),
        when = L("Un soigneur ou un mage se fait frapper : souris sur lui, un appui.", "A healer or a mage is being hit: hover them, press once."),
        avoid = L("Jamais sur le tank : les ennemis iraient frapper quelqu'un d'autre, et il ne pourrait plus attaquer. Laisse Longanimité.", "Never on the tank: enemies would go hit someone else, and the tank could no longer attack. Leaves Forbearance."),
        body = function(N) return "#showtooltip\n/cast " .. ALLY .. N("bop") end },
    { id = "freedom", group = "support", name = "DF Liberte", key = "freedom", keys = { "freedom" },
        title = L("Bénédiction de liberté : allié survolé, sinon toi", "Blessing of Freedom: hovered ally, otherwise you"),
        what = L("Libère des ralentissements et des immobilisations, et en protège quelques secondes.", "Frees from slows and roots, and protects from them for a few seconds."),
        when = L("Tu es immobilisé loin de l'ennemi, ou un allié doit fuir.", "You are rooted away from the enemy, or an ally needs to run."),
        avoid = L("Elle ne retire pas un étourdissement. Elle remplace ta bénédiction habituelle : remets-la ensuite.", "It does not remove a stun. It replaces your usual blessing: recast it afterwards."),
        body = function(N) return "#showtooltip\n/cast " .. ALLY .. N("freedom") end },
    { id = "bubble", group = "support", name = "DF Bouclier", key = "bubble", keys = { "bubble" },
        title = L("Bouclier divin (Maj : l'annuler)", "Divine Shield (Shift: cancel it)"),
        what = L("Appui simple : Bouclier divin. Avec Maj : retire le bouclier avant la fin.", "Plain press: Divine Shield. With Shift: removes the shield early."),
        when = L("Pour survivre ou te soigner sans être interrompu. Annule-le dès que tu es remonté : sous bouclier, tu fais moitié moins de dégâts (source bêta).", "To survive or heal without being interrupted. Cancel it once you have recovered: under the shield you deal half damage (beta source)."),
        avoid = L("En tank avec un groupe : les ennemis se tournent vers tes alliés.", "When tanking for a group: enemies turn to your allies."),
        body = function(N) return "#showtooltip\n/cancelaura [mod:shift] " .. N("bubble") .. "\n/cast [nomod:shift] " .. N("bubble") end },
    { id = "blessing", group = "support", name = "DF Benedictions", key = "might", keys = { "might", "bWisdom", "kings" },
        title = L("Tes bénédictions sur une touche", "Your blessings on one key"),
        what = L("Sur toi : Puissance. Avec Maj : Sagesse. Avec Ctrl : Rois.", "On you: Might. With Shift: Wisdom. With Ctrl: Kings."),
        when = L("Avant un combat ou après une mort. Puissance en Vindicte, Rois en tank, Sagesse si tu manques souvent de mana.", "Before a fight or after a death. Might as Retribution, Kings when tanking, Wisdom if you often run out of mana."),
        avoid = L("Une seule de tes bénédictions à la fois : la nouvelle remplace l'ancienne.", "Only one of your blessings at a time: the new one replaces the old."),
        body = function(N) return "#showtooltip\n/cast [mod:shift,@player] " .. N("bWisdom") .. "; [mod:ctrl,@player] " .. N("kings") .. "; [@player] " .. N("might") end },
    { id = "auras", group = "support", name = "DF Auras", key = "retAura", keys = { "retAura", "devotion", "concentration" },
        title = L("Tes auras sur une touche", "Your auras on one key"),
        what = L("Vindicte. Avec Maj : Dévotion. Avec Ctrl : Concentration.", "Retribution. With Shift: Devotion. With Ctrl: Concentration."),
        when = L("Vindicte par défaut ; Dévotion quand tu prends trop de coups ; Concentration quand toi ou un soigneur devez incanter sous les coups.", "Retribution by default; Devotion when you take too many hits; Concentration when you or a healer must cast while being hit."),
        avoid = L("Dans un groupe avec un autre paladin : prenez deux auras différentes.", "In a group with another paladin: take two different auras."),
        body = function(N) return "#showtooltip\n/cast [mod:shift] " .. N("devotion") .. "; [mod:ctrl] " .. N("concentration") .. "; " .. N("retAura") end },
}
MC.byId = {}
for _, m in ipairs(MC.LIST) do MC.byId[m.id] = m end

function MC.Body(m) return m.body(S.Name) end
function MC.Icon(m) return m.key and S.Icon(m.key) or m.icon or MC.DYNAMIC_ICON end

-- Sort principal connu ? / main spell known?
function MC.Usable(m) return not m.key or S.Known(m.key) end

-- Macros qui utilisent un sort / macros using a spell
function MC.ForSpell(key)
    local out = {}
    for _, m in ipairs(MC.LIST) do
        for _, k in ipairs(m.keys) do if k == key then out[#out + 1] = m; break end end
    end
    return out
end

local function trim(s) return (tostring(s or ""):gsub("\r", ""):gsub("%s+$", "")) end

-- Position dans la liste du jeu, texte actuel / index in the game list, current text
function MC.Find(m)
    if not (GetMacroIndexByName and GetMacroInfo) then return nil end
    local ok, idx = pcall(GetMacroIndexByName, m.name)
    if not ok or type(idx) ~= "number" or idx <= 0 then return nil end
    local ok2, name, _, body = pcall(GetMacroInfo, idx)
    if not ok2 or name ~= m.name then return nil end
    return idx, body
end

-- "absent" | "ok" | "edited"
function MC.State(m)
    local idx, body = MC.Find(m)
    if not idx then return "absent" end
    return (trim(body) == trim(MC.Body(m))) and "ok" or "edited", idx
end

-- Crée la macro si elle manque : personnage d'abord, puis liste commune.
-- Creates the macro if missing: character list first, then the general list.
function MC.Ensure(m)
    if InCombatLockdown() then return nil, TR(L("Impossible en combat : le jeu bloque la création de macros.", "Not possible in combat: the game blocks macro creation.")) end
    if not MC.Usable(m) then return nil, TR(L("Tu n'as pas encore ce sort : %s.", "You do not have this spell yet: %s."), S.Name(m.key)) end
    local idx = MC.Find(m)
    if idx then return idx end
    if not (CreateMacro and GetNumMacros) then return nil, TR(L("Ce client ne permet pas de créer la macro : copie son texte à la main.", "This client does not allow creating the macro: copy its text by hand.")) end
    local okN, general, char = pcall(GetNumMacros)
    general, char = okN and tonumber(general) or 0, okN and tonumber(char) or 0
    local perChar = char < (tonumber(MAX_CHARACTER_MACROS) or MC.MAX_CHAR)
    if not perChar and general >= (tonumber(MAX_ACCOUNT_MACROS) or MC.MAX_GENERAL) then
        return nil, TR(L("Plus de place : supprime une macro dans la fenêtre du jeu (/macro).", "No room left: delete a macro in the game window (/macro)."))
    end
    local ok, res = pcall(CreateMacro, m.name, m.key and MC.DYNAMIC_ICON or MC.Icon(m), MC.Body(m), perChar)
    if not ok then return nil, TR(L("Le jeu a refusé la macro : %s", "The game refused the macro: %s"), tostring(res)) end
    return MC.Find(m) or tonumber(res), nil, true
end

-- Met la macro sur le curseur / puts the macro on the cursor
function MC.Pickup(m)
    local idx, err, created = MC.Ensure(m)
    if not idx then return false, err end
    local ok, e = pcall(PickupMacro, idx)
    if not ok then return false, tostring(e) end
    return true, nil, created
end

-- Rétablit le texte d'origine, à ta demande / restores the original text on request
function MC.Restore(m)
    if InCombatLockdown() then return false end
    local idx = MC.Find(m)
    if not idx or not EditMacro then return false end
    return (pcall(EditMacro, idx, nil, nil, MC.Body(m)))
end

-- As-tu créé une macro « au survol » pour ce sort ? (voir Tracker.OffTarget)
-- Did you create a mouseover macro for this spell?
function MC.HasMouseover(key)
    for _, m in ipairs(MC.LIST) do
        if m.over and m.key == key and MC.Find(m) then return true end
    end
    return false
end
