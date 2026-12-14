# Mécaniques WoW Forever utilisées par Shadsun Divine Flow

Auteur : Tarak Ben Abda – décembre 2026 (recherche faite avec Claude)
Client visé : WoW Forever 1.60.1, interface 16001
Consultation des sources : 14 décembre 2026 (sauf mention)

Règle de lecture :

- **Confirmé** : donnée de Blizzard, ou fiche de sort Forever d'une encyclopédie, ou valeur observée en jeu par le joueur (diagnostic).
- **Probable** : plusieurs guides Forever concordants, sans fiche officielle.
- **Non vérifiée** : une seule source, source de la bêta, ou valeur reprise de Classic faute de mieux. Le code la marque comme estimée et ne la présente jamais comme sûre.

Les mécaniques de Classic ou de Retail ne sont pas reprises sans le dire.

## 1. Règles générales

| Mécanique | Valeur retenue | Statut | Source |
|---|---|---|---|
| Le Jugement ne consomme plus le sceau | oui | Confirmé | Blizzard, « WoW Forever Class Deep Dives — Paladin » (15 oct. 2026) ; observé en jeu (0.3.x) |
| Durée d'un sceau | 30 s | Confirmé | warcraft.wiki.gg (fiches Sceau de fureur, Sceau de piété) ; Method (« ne laisse pas tomber les sceaux après 30 s ») |
| Durée des debuffs de Jugement (Croisé, Sagesse, Lumière) | 40 s | Non vérifiée | Warcraft Tavern, « All Changes to Paladins in WoW Forever » (21 sept. 2026, bêta). La fiche Classic donne 10 s. Le code apprend la vraie durée dès qu'elle est lisible. |
| Provocation du Jugement de fureur | 3 s (fiche) ou 4 s (guides) | Non vérifiée | warcraft.wiki.gg « Seal of Fury » : 3 s ; Icy Veins Forever : 4 s. Le code n'utilise pas cette durée pour décider. |
| Portée de la provocation (Jugement) | 10 m | Probable | Kami-labs citant le Deep Dive de Blizzard |
| Aura de sainteté | retirée | Confirmé | Observé en jeu (absente du grimoire) |
| Recharge globale | 1,5 s | Confirmé | Valeur de base du client ; le code ignore toute recharge ≤ 1,6 s |

## 2. Recharges

Valeurs de secours utilisées seulement quand le jeu cache la recharge en combat et qu'aucune valeur n'a été apprise en jeu. Les valeurs apprises (lues hors combat) priment et sont invalidées quand les talents, le niveau ou la version changent.

| Sort | Recharge de base | Talents qui la modifient | Statut | Source |
|---|---|---|---|---|
| Jugement | 10 s | Jugement amélioré : -1 s par rang (2 rangs) | Confirmé | Guides Forever (Mobalytics, Icy Veins) ; observé en jeu : 8 s avec 2/2 |
| Frappe sacrée | 12 s | Frappe sacrée améliorée (Sacré) : 10 s ; Serment du bouclier (Protection) : -4 s | Probable | Warcraft Tavern (bêta) ; wow.gg ; fiche Shieldsworn (warcraft.wiki.gg) ; observé en jeu : 10 s |
| Horion sacré | 10 s | — | Confirmé | Blizzard Deep Dive : « réduite à 10 s, contre 30 s » |
| Imposition des mains | 20 min | — | Confirmé | Blizzard Deep Dive : « réduite à 20 minutes, contre 1 heure » |
| Rempart de templier | 5 min | Devoir sacré : -30 s par rang (2 rangs) | Probable | Timesaver (1.60.1, vérifié le 5 déc. 2026) ; Kami-labs ; Conquest Capped |
| Bouclier divin | 5 min | Devoir sacré : -30 s par rang | Non vérifiée | Valeur Classic + effet de Devoir sacré (Kami-labs, Mobalytics) |
| Protection divine | 5 min | Devoir sacré : -30 s par rang | Non vérifiée | Valeur Classic + Devoir sacré |
| Jugement rapide | inconnue | — | Non vérifiée | Effet confirmé (termine la recharge du Jugement, prochain Jugement gratuit : Gamer Guides, Warcraft Tavern), recharge propre introuvable. Le code n'en invente pas : sans lecture en jeu, la recharge est « inconnue ». |
| Bouclier sacré | 10 s (durée 10 s, 4 charges) | — | Non vérifiée | Fiche Classic ; wow.gg Forever confirme 10 s de durée et 4 charges, pas la recharge |
| Marteau du vertueux | inconnue | — | Non vérifiée | Niveau 40 (Kami-labs) ; aucune recharge publiée trouvée |
| Consécration | 8 s | — | Non vérifiée | Valeur Classic |
| Exorcisme | 15 s | — | Non vérifiée | Valeur Classic |
| Marteau de courroux | 6 s | — | Non vérifiée | Valeur Classic ; observé en jeu : 6 s (valeur apprise du joueur) |
| Colère divine | 60 s | — | Non vérifiée | Valeur Classic |
| Marteau de la justice | 60 s | Marteau de la justice amélioré | Non vérifiée | Valeur Classic |
| Repentir | 60 s | — | Non vérifiée | Valeur Classic |
| Bénédiction de protection | 5 min | — | Non vérifiée | Valeur Classic (rang 1) |
| Faveur divine | 2 min | — | Non vérifiée | Valeur Classic |

## 3. Courroux descellé (Vindicte, talent de rang 7)

| Point | Valeur | Statut | Source |
|---|---|---|---|
| Effet | Chaque attaque de mêlée stocke une copie du sceau actif pendant 15 s, jusqu'à 3 fois. Une attaque portée sous un autre sceau consomme toutes les charges ; chaque charge donne au sceau stocké sa chance normale de se déclencher. | Confirmé | warcraft.wiki.gg « Unsealed Wrath » |
| Aura | « Echo of Command » (Écho d'autorité), 15 s, 3 charges au plus ; une aura par sceau (Echo of Fury, Echo of Justice…) | Confirmé | warcraft.wiki.gg ; observé en jeu : identifiant 1311703 « Echo of Command » |
| Rotation conseillée | Autorité ; à 3 charges, passer en Piété pour un coup, puis revenir en Autorité | Probable | Method (Vindicte, 1.60.1) ; Gfinity |
| Nombre de charges en combat | caché par le client du joueur | Confirmé (observé) | Diagnostics 0.3.8 à 0.4.2 : lecture des auras refusée en combat, `GetPlayerAuraBySpellID` répond « aucun » à tort |

Conséquence pour le code : en combat, le nombre de charges n'est jamais inventé. Seules une lecture en clair ou la disparition observée de l'aura (instance retirée) sont des preuves. Sinon, le moteur passe en mode manuel (« vérifie ton buff »).

## 4. Protection

| Point | Valeur | Statut | Source |
|---|---|---|---|
| Sceau de fureur | Niveau 10. Dégâts sacrés à chaque coup, 100 % convertis en absorption avec un bouclier (correctif du 7 déc. 2026) ; son Jugement provoque la cible | Confirmé | warcraft.wiki.gg « Seal of Fury » ; Blizzard Deep Dive |
| Priorité mono-cible | Sceau de fureur actif, Jugement, Frappe sacrée, Consécration ; Bouclier sacré maintenu ; Exorcisme sur mort-vivant ou démon | Probable | Method (Protection, 1.60.1) ; Timesaver |
| Priorité multi-cibles | Consécration en tête, puis Bouclier sacré | Probable | Method |
| Rempart de templier | Absorbe 100 % de la vie maximale pendant 8 s ; applique Longanimité | Probable | Gfinity, Kami-labs ; Warcraft Tavern pour la Longanimité |
| Jugement rapide | Termine la recharge du Jugement ; le prochain Jugement ne coûte pas de mana | Probable | Gamer Guides ; Warcraft Tavern |
| Longanimité | Bloque Bouclier divin, Protection divine, Bénédiction de protection ; 60 s | Non vérifiée | Comportement Classic ; aucune fiche Forever consultée |

## 5. Vindicte

| Point | Valeur | Statut | Source |
|---|---|---|---|
| Sceau principal | Sceau d'autorité dès qu'il est appris (talent), Sceau de piété avant | Probable | Mobalytics leveling (« garde Autorité ou Piété actif ») ; Icy Veins |
| Priorité | Jugement en recharge, Frappe sacrée, Marteau de courroux sous 20 %, Exorcisme sur mort-vivant ou démon, Consécration selon le mana | Probable | Warcraft Tavern, Icy Veins, Method |
| Jugement d'autorité sur cible étourdie | Dégâts doublés | Probable | Gfinity ; fiche Classic de Seal of Command |
| Ouverture au Croisé | Juger le Croisé sur les cibles longues | Probable | Mobalytics ; utile car le debuff dure 40 s (non vérifié) |

## 6. Interface de programmation (client Forever)

| Point | Comportement | Statut | Source |
|---|---|---|---|
| Valeurs secrètes | Vie, noms, auras, recharges, menace peuvent être cachés en combat ou en contenu restreint | Confirmé | Page CurseForge « WhyHidden » (client Forever et Midnight) ; warcraft.wiki.gg « Secret aspects » ; observé en jeu |
| Lecture des auras en combat | Refusée (« Auras cannot be accessed when secret while tainted ») | Confirmé (observé) | Diagnostic 0.3.10 |
| `UNIT_SPELLCAST_SUCCEEDED` | Identifiant de sort lisible sur le client du joueur | Confirmé (observé) | Diagnostic 0.4.x (« sort lancé false » = non caché) |
| Journal de combat | Inscription bloquée | Confirmé (observé) | Fenêtre d'erreur 0.3.8 |
| `UnitThreatSituation` / `UnitDetailedThreatSituation` | Existent ; peuvent renvoyer des valeurs secrètes, y compris un booléen secret | Probable | warcraft.wiki.gg ; notes de mise à jour d'add-ons de menace (CurseForge) |
| `GetTalentTabInfo` | Renvoie 0 point par arbre | Confirmé (observé) | Diagnostic 0.3.x (« talents 0/0 ») |
| `UNIT_AURA` `isFullUpdate` | Booléen secret en combat : tout test direct lève une erreur | Confirmé (observé) | Erreurs 0.3.8 |

## 7. Ce qui reste à vérifier en jeu

1. Durée réelle des debuffs de Jugement (40 s ?) : visible hors combat sur la cible.
2. Recharges de Jugement rapide, Bouclier sacré, Marteau du vertueux, Bouclier divin et Protection divine avec Devoir sacré : apprises automatiquement hors combat, à relever dans `/sdf diag`.
3. Longanimité appliquée par le Rempart de templier.
4. Lisibilité de `UnitThreatSituation` en combat sur le client du joueur (l'enregistreur le note).

## Sources

- Blizzard, « World of Warcraft: Forever Class Deep Dives — Paladin », 15 octobre 2026 : https://worldofwarcraft.blizzard.com/en-us/news/24302099/
- warcraft.wiki.gg : Unsealed Wrath, Seal of Fury, Shieldsworn, Paladin abilities (Forever)
- Warcraft Tavern, « All Changes to Paladins in WoW Forever », 21 septembre 2026
- Method, guides Protection et Vindicte, patch 1.60.1 (9 novembre 2026)
- Timesaver, rotation Protection, 1.60.1 (5 décembre 2026)
- Kami-labs, Gamer Guides, Conquest Capped, Mobalytics, Icy Veins, wow.gg, Gfinity (guides Forever)
- Diagnostics en jeu envoyés par le joueur (versions 0.3.8 à 0.4.7)
