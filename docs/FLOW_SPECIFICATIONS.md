# Spécification des huit situations (0.5.0-rc.2)

Auteur : Tarak Ben Abda – décembre 2026
Source de vérité : `Core/Situations.lua` (règles) et `Core/Guide.lua` (guide). Mécaniques et statut de chaque valeur : `WOW_FOREVER_MECHANICS.md`.

Notation : une règle est « à vérifier » (orange) quand sa condition répond `"maybe"` ou quand elle porte une note non vérifiable. Toutes les règles passent aussi par les contrôles communs du moteur (appris, cible, recharge, mana, portée).

## Conditions communes

| Condition | Vrai | `"maybe"` |
|---|---|---|
| `lowHP` | vie < seuil d'urgence (35 % par défaut) | vie inconnue |
| `consecOK` | mana ≥ seuil Consécration (30 %) | mana inconnu |
| `execute` | vie de la cible < 20 % | vie de la cible inconnue |
| `aggroLost` | menace lisible et la cible frappe un autre (pas un tank désigné) | menace illisible, cible de la cible = allié ou illisible |
| `needCommand` | Autorité absente ou < 3 s, échos libérés | consommation des échos non vue |
| `group` | jamais vrai | toujours (le nombre d'ennemis n'est pas lisible) |

## Vindicte

### ret_single — Élite / boss
Boutons : Croisé, Autorité, Piété, Jugement, Frappe sacrée, Marteau de courroux, Exorcisme, Marteau de la justice (+ Consécration si une place se libère).
Priorités : Croisé (ouverture souhaitée, pas de Croisé jugé) → Jugement sous Croisé → Autorité (`needCommand`) → Piété si Autorité non apprise → Jugement → Marteau de courroux (`execute`) → Frappe sacrée → Piété à 3 échos confirmés → Exorcisme (mort-vivant / démon) → Consécration (`consecOK`).
Enchaînement : `retOpener` (Croisé → Jugement → Autorité).

### ret_solo — Solo / leveling
Priorités : Autorité → Piété (repli) → Jugement → Marteau de courroux → Frappe sacrée → Piété à 3 échos → Exorcisme → Consécration seulement sur une cible qui dure.
Sans Autorité : Piété en permanence. Sans Courroux descellé : jamais d'échange.

### ret_aoe — Plusieurs ennemis
Priorités : Autorité → Piété (repli) → Jugement → Consécration (`consecOK`, ennemi au contact vérifié par la portée de mêlée) → Colère divine (mort-vivant / démon, `group` → toujours orange) → Marteau de courroux → Frappe sacrée → échange → Exorcisme. Message « Mana bas : Consécration mise de côté ».

### ret_control — Contrôle
Priorités : Autorité → Piété (repli) → Jugement sur cible étourdie (étourdissement supposé → orange) → Marteau de la justice (Jugement bientôt prêt, pas un boss, note « si la cible n'est pas insensible ») → Repentir (humanoïde, mêmes conditions) → Jugement → Marteau de courroux → Frappe sacrée → échange → Exorcisme. Message « Boss : souvent insensible aux étourdissements ».
Enchaînements : `hojJudge`, `repJudge`.

### Messages communs Vindicte (machine d'état des échos)
`ready` → « 3 échos confirmés : passe en Sceau de piété » (alerte) ; `unknown` en combat → « Nombre d'échos indisponible : vérifie ton buff ; à 3, appuie sur [Piété] » ; `releasing` → « Attends ton prochain coup réussi, puis [Autorité] » ; `consumed` → « Consommation des échos confirmée : reviens en [Autorité] » ; `consumeUnknown` → « Consommation des échos inconnue : vérifie visuellement, puis [Autorité] ». Sceau absent ou finissant (durée lue ou estimée).

## Protection

### prot_single — Tank mono-cible
Priorités : Sagesse (ouverture) → Jugement sous Sagesse → Fureur → Piété si Fureur non apprise → Jugement (sous Fureur, ou n'importe quel sceau sans Fureur) → Consécration (`consecOK`) → Bouclier sacré → Frappe sacrée → Exorcisme → Marteau de courroux.
Enchaînement : `protOpener`. Alertes : Fureur vertueuse absente, vie basse, sceau.

### prot_aoe — Tank pack
Priorités : Fureur → Piété (repli) → Consécration → Jugement → Colère divine (`group`, orange) → Bouclier sacré → Marteau du vertueux → Frappe sacrée → Exorcisme.

### prot_taunt — Reprendre l'aggro
Priorités : Fureur → Jugement de provocation (`aggroLost`, note « si la cible n'est pas insensible à la provocation » → toujours orange) → Jugement rapide (Jugement en recharge, `aggroLost`) → Marteau de la justice (pas un boss) → Piété (repli) → Jugement → Consécration → Frappe sacrée.
Enchaînement : `swiftTaunt`. Messages : « La cible frappe un allié » (rouge, menace lisible), « … peut-être … : vérifie sa cible » (menace illisible), « Un autre tank a la cible : laisse-la ».

### prot_emergency — Urgence
Boutons : Rempart, Protection divine, Bouclier divin, Imposition des mains (sur toi), Éclair lumineux (sur toi), Marteau de la justice, Bénédiction de protection, Épuration.
Priorités : Rempart (`lowHP`, aucun défensif actif) → Protection divine (`lowHP`, pas de Longanimité ; Longanimité illisible → orange) → Bouclier divin (vie < 20 %, mêmes conditions) → Imposition des mains (vie < 15 %) → Marteau de la justice → Éclair lumineux hors combat.
Message d'attente : vie inconnue → « Vie inconnue : surveille ta barre de vie » ; vie basse sans défensif → « Aucun défensif disponible : recule, potion ou demande un soin » (aussi en alerte) ; sinon « Aucune urgence ». Bouclier divin conseillé → « effet sur ta menace non vérifié sur Forever ».

## Profils selon le niveau et les talents

| Profil | Effet |
|---|---|
| Vindicte sans Autorité | Piété comme sceau principal dans les 4 situations. |
| Vindicte sans Courroux descellé | Pas d'échange de sceaux, pas de ligne d'échos. |
| Vindicte avec Courroux descellé | Machine d'état des échos. |
| Protection sans Fureur | Piété comme sceau, Jugement sous n'importe quel sceau. |
| Protection sans Bouclier sacré / Rempart / Jugement rapide | Règles absentes de la barre (sort non appris) : la suivante prend le relais. |
| Talents changés | Recharges apprises effacées (signature). |
| Spécialisation | Talents lisibles, sinon sorts de talent connus (Bouclier sacré, Rempart, Jugement rapide / Autorité, Repentir). |

## Changements rc.2

- `protJudge` : sous Sceau de fureur, faux quand un autre tank (rôle lisible) a la cible, dans les trois situations de tank.
- Tank pack : nouvelle règle en tête après le sceau, « Tu encaisses : Bouclier sacré d'abord » (menace 3, tank de la cible, ou la cible te frappe en combat, et Bouclier sacré non lu actif). Colère divine seulement en combat.
- Consécration (Vindicte et Protection) : en combat, une cible hors de portée de mêlée ne l'écarte plus ; elle passe en orange.
- Urgence : Bouclier divin en groupe → orange (« en groupe : la cible peut quitter ton personnage (non vérifié) »).
- Vindicte : échange de sceaux, alertes d'échos et attente de libération exigent le talent Courroux descellé. Messages de fin de libération : « Consommation des échos confirmée », « Échos disparus (consommation probable) », « Échos expirés ».
- Enchaînements : `retOpener` → Élite / boss ; `protOpener` → Tank mono-cible ; `hojJudge`, `repJudge` → Contrôle ; `swiftTaunt` → Reprendre l'aggro.
- Priorités des alertes : vie basse et « Aucun défensif » (1), aggro (2), sceau, Fureur vertueuse, Épuration (3), échos (4).
