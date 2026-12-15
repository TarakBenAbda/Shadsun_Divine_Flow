# Rapport de tests 0.5.0 (rc.1 à rc.4)

Auteur : Tarak Ben Abda – décembre 2026
Date d'exécution : 14 décembre 2026
Environnement : Linux, Lua 5.1, client simulé strict `tests/wowmock.lua` (méthodes de widgets en liste blanche, événements inconnus refusés). **Aucun test n'a été fait dans le vrai jeu.** Un résultat « PASS » prouve la logique sur le client simulé, pas le comportement du client WoW Forever.

## 000000. Version 0.5.2 (premier enregistrement en jeu, Aurelia niveau 56, 14 décembre 21 h 49)

Constats de l'enregistrement (lu directement dans les SavedVariables du joueur) :
- Vie et mana du joueur illisibles même hors combat ; vie de la cible illisible en combat ; recharges cachées en combat ; auras lisibles hors combat, cachées en combat ; identifiants de sorts lisibles (tous les lancements « confirmés », aucun incertain) ; menace lisible (statut 3, tank de la cible) ; `IsUsableSpell` lisible (Marteau de courroux « inutilisable maintenant » quand la cible était haute).
- Défaut 1 : après Autorité → Piété, Autorité reconseillée tout de suite (un compteur « 0 écho » relu hors combat empêchait la libération). Corrigé : tout passage Autorité → Piété avec le talent ouvre une libération ; sans écho suivi, attente d'un coup d'arme puis vérification visuelle.
- Défaut 2 : « recharge inconnue » sur un sceau relancé. Corrigé : seuls Jugement rapide et Marteau du vertueux peuvent avoir une recharge inconnue.
- Défaut 3 : Marteau de courroux orange alors que le jeu le disait utilisable. Corrigé.
- Défaut 4 : « %s » dans les alertes de l'enregistreur. Corrigé.

Tests R1 à R4 écrits avant les correctifs (4 échecs sur 0.5.1). V06 : état initial précisé (4 s d'attente avant la vérification visuelle, nouveau comportement). 340 réussis, 0 échec, sur les deux variantes d'API.

## 00000. Version 0.5.1 (retour du joueur : trop d'orange, couleurs moins bonnes qu'en 0.4.7)

Cause confirmée par une simulation de combat (recharges et auras cachées, comme sur le client du joueur) : tout sort déjà lancé passait en « recharge estimée » (orange) même avec une durée apprise en jeu, et une utilisabilité cachée rendait chaque conseil orange ; le bleu n'apparaissait presque plus. Correctifs : durée apprise + lancement confirmé = pas d'orange ; utilisabilité cachée signalée seulement pour Marteau de courroux sans vie de cible lisible, ou mana inconnu ou sous 15 %.

Tests : COL6 et COL7 écrits avant le correctif, échouaient ; B05d changé (comportement voulu différent, décidé sur retour du joueur) : il vérifie maintenant Marteau de courroux avec vie de la cible cachée. 336 réussis, 0 échec, sur les deux variantes d'API.

## 0000. Version 0.5.0 (couleurs des touches, signalement du joueur)

Signalement : Marteau de courroux allumé en bleu alors qu'il n'était pas prêt. Cause confirmée : la simulation de « Ensuite » ignorait l'utilisabilité réelle (cible au-dessus de 20 %), et un « Ensuite » à vérifier allumait quand même le bleu. Correctifs : utilisabilité appliquée à « Ensuite » (sauf le Jugement juste après un sceau simulé) ; bleu seulement pour une suite sans élément à vérifier.

Scénarios COL1 à COL5 écrits avant le correctif : COL1 (le cas signalé) et COL3 échouaient ; COL2, COL4, COL5 passaient déjà (recharge, un seul vert, rien sans conseil). Après correctif : 334 réussis, 0 échec, sur les deux variantes d'API.

## 000. Version candidate rc.4 (14 décembre 2026, après le quatrième audit)

| Suite | Résultat rc.4 |
|---|---|
| `lua5.1 run_tests.lua` | 329 réussis, 0 échec (les 316 tests rc.3 + 13 nouveaux) |
| `lua5.1 run_tests_modern.lua` | 329 réussis, 0 échec |
| Globales, traductions, mise en page, syntaxe | sans erreur |
| Scénarios (`tests/TEST_RESULTS.md`) | 121 PASS, 0 FAIL, 1 SKIPPED |

Tests écrits avant les correctifs : 13 scénarios (K1 à K5, T16-5/6/7, Q5 à Q9) ; **12 échouaient** sur rc.3. T16-6 (Tank pack) passait déjà : la Consécration y passe avant le Jugement. Les trois T16 rendent le Sceau de fureur inutilisable (mana) pour atteindre la règle de Jugement ; sans cela, le chemin fautif n'était pas exercé (première version des tests : 3 PASS sur rc.3, donc non probante).

Test existant dont l'état initial a été précisé : Q4 déclare une cible identifiable (`UnitGUID`), désormais exigée pour vérifier un objectif. Aucun résultat attendu modifié.

## 00. Version candidate rc.3 (14 décembre 2026, après le troisième audit)

| Suite | Résultat rc.3 |
|---|---|
| `lua5.1 run_tests.lua` | 316 réussis, 0 échec (les 285 tests rc.2 + 31 nouveaux) |
| `lua5.1 run_tests_modern.lua` | 316 réussis, 0 échec |
| Globales, traductions (500 textes), mise en page, syntaxe | sans erreur |
| Scénarios (`tests/TEST_RESULTS.md`) | 108 PASS, 0 FAIL, 1 SKIPPED |

### Tests rc.3 écrits avant les correctifs

31 scénarios (S1 à S4, G1 à G7, I1 à I6, H1, H2, U1 à U4, Q1 à Q4 et Q3b, F1 à F3) lancés sur le code rc.2 : **25 échouaient**. Les 6 qui passaient déjà :

| Scénario | Pourquoi |
|---|---|
| G5 | Une réussite reçue avant l'envoi n'était déjà pas attribuée. |
| I4, I5 | rc.2 effaçait déjà le debuff de Jugement et l'étourdissement démentis. |
| I6 | La dernière lecture de Fureur vertueuse était déjà gardée. |
| Q3 | Une évaluation intermédiaire interrompait déjà l'enchaînement ; Q3b (sans évaluation entre l'étape et le lancement) échouait et prouve le défaut. |
| F3 | Guide et règles étaient déjà alignés pour les sorts de chaque situation (test gardé comme garde-fou). |

Scénarios dont l'état initial a été précisé avant correction : G1 (recharges cachées : avec une recharge lisible, la lecture l'emporte à juste titre sur l'incertitude du lancement) ; U2 (redéfini sans écho lu en clair, car un écho lu prouve le talent, voir U4).

### Tests existants dont l'état initial a été précisé

| Test | Changement | Raison |
|---|---|---|
| « Combat, charges cachées, talent absent » (suite principale) | `IsPlayerSpell` répond faux | rc.3 : un écho vu en clair plus tôt dans la session prouve le talent ; l'absence doit être explicite. |
| B03 | `IsPlayerSpell` répond faux | Même raison. |

Aucun résultat attendu n'a été modifié en rc.3. Le test « Sceau expiré en combat (durée apprise) » passe toujours : l'alerte de sceau reste, formulée « Sceau probablement expiré (durée estimée) ».

## 0. Version candidate rc.2 (14 décembre 2026, après le deuxième audit)

| Suite | Résultat rc.2 |
|---|---|
| `lua5.1 run_tests.lua` | 285 réussis, 0 échec |
| `lua5.1 run_tests_modern.lua` | 285 réussis, 0 échec |
| Globales, traductions (491 textes), mise en page, syntaxe | sans erreur |
| Scénarios (`tests/TEST_RESULTS.md`) | 77 PASS, 0 FAIL, 1 SKIPPED |

### Tests rc.2 écrits avant les correctifs

Les 36 nouveaux scénarios (B01a à B08b, C1 à C6) ont été lancés sur le code rc.1 avant toute correction : **30 échouaient**, ce qui montre qu'ils détectent les défauts signalés. Les 6 qui passaient déjà :

| Scénario | Pourquoi il passait sur rc.1 |
|---|---|
| B04c | rc.1 appelait toute disparition « consommation confirmée » : le résultat était juste pour une mauvaise raison ; ce test n'est pas une preuve à lui seul (B04a et B04b le sont). |
| B04d, B04e | Le comportement était déjà correct (attente maintenue) : gardés comme tests de non-régression. |
| B06f | Le sceau et la Fureur vertueuse lus avaient déjà priorité : non-régression. |
| C5 | Dans la barre Urgence, l'alerte « Aucun défensif » était déjà placée avant l'Épuration ; C5b (Tank mono-cible) échouait et prouve le défaut. |
| C6 | La confiance était déjà partagée par la barre, le centre et les barres du jeu : vérification demandée, gardée. |

### Tests existants dont l'état initial a été précisé (pas l'attendu)

| Test | Changement | Raison |
|---|---|---|
| « 3 échos (Courroux descellé) » (suite principale), V03 | Talent Courroux descellé déclaré appris (`IsPlayerSpell`) | BUG-03 : le talent est désormais exigé ; l'attendu (Piété conseillée) est inchangé. |
| P07 | Lecture des débuffs refusée en combat, comme en jeu | BUG-06 : une liste de débuffs vide et lisible prouve maintenant l'absence de Longanimité. |
| B06a à B06e | 1 s écoulée avant la lecture | Délai du serveur (0,5 s) pendant lequel le suivi reste valable. |

### Tests dont l'attendu a changé (comportement demandé par l'audit)

| Test | Avant | Après |
|---|---|---|
| V05 | « consumed » (confirmée) | « consumedAssumed » : la fin de l'aura n'étant pas lue, la consommation n'est que supposée (BUG-04). Le test « Écho retiré (événement) » de la suite principale reste « confirmée » : la fin de l'aura y a été lue hors combat et le retrait est arrivé avant elle. |
| « Débuff retirable… message en tête » | inchangé | toujours vrai : l'Épuration a la même priorité que le sceau, mais passe après les urgences (vie basse, aggro) |

## 1. Résultats (rc.1)

| Suite | Commande | Résultat |
|---|---|---|
| Suite complète (ancienne API, comme Classic) | `lua5.1 run_tests.lua` | 249 réussis, 0 échec |
| Même suite, API moderne seulement (`C_Spell`, `C_UnitAuras`) | `lua5.1 run_tests_modern.lua` | 249 réussis, 0 échec |
| Globales | `sh check_globals.sh` | aucune globale inconnue |
| Traductions | `python3 check_traductions.py` | 483 textes affichés, 0 sans anglais, 0 paramètre différent |
| Mise en page | `SDF_LAYOUT=1 lua5.1 run_tests.lua` puis `python3 render_layout.py` | aucun problème |
| Syntaxe | `luac5.1 -p` sur chaque fichier | sans erreur |

Les 249 tests comprennent les 207 tests de non-régression de la 0.4.7 (dont 8 adaptés au nouveau comportement, voir section 3) et 42 scénarios 0.5.0 (41 PASS, 1 SKIPPED).

## 2. Scénarios 0.5.0

Le tableau complet (état initial, événements, attendu, obtenu, statut) est généré à chaque exécution dans `tests/TEST_RESULTS.md`. Résumé :

| Groupe | Scénarios | PASS | FAIL | SKIPPED |
|---|---|---|---|---|
| Moteur (portée, vie et mana inconnus, recharges, apprentissage, migration, tentatives, « Ensuite », enchaînements, enregistreur) | M01 à M20 | 20 | 0 | 0 |
| Vindicte (bas niveau, sans talent, échos, libération, sceau, contrôle, zone) | V01 à V09 | 9 | 0 | 0 |
| Protection (sans Fureur, menace, autre tank, défensifs, Longanimité, cibles des sorts, spécialisation) | P01 à P10 | 10 | 0 | 0 |
| Non-régression (ouvertures) | N01, N02 | 2 | 0 | 0 |
| Interface en jeu | N03 | 0 | 0 | 1 (non testable hors jeu) |

Chaque scénario vérifie aussi qu'aucune erreur interne n'a été interceptée.

## 3. Tests de la 0.4.7 modifiés (comportement volontairement changé)

| Test 0.4.7 | Nouveau test | Raison |
|---|---|---|
| « Sous Piété avec échos : on attend le coup » (message « Laisse partir un coup ») | même attente, message « Attends ton prochain coup réussi » | Nouveau message de la machine d'état. |
| « 3e ligne À 3 échos : appuie sur… » | « Nombre d'échos indisponible : vérifie ton buff… » | Message manuel demandé par la spécification. |
| « Après Piété : un coup sous Piété » puis « un coup d'arme plus tard : Autorité » | attente maintenue après 2 s ; Autorité seulement après le retrait de l'écho (« Consommation confirmée ») | La vitesse de l'arme n'est plus une preuve (C7). |
| « Chaque mise à jour compte, plafond 3 → passe en Piété » | « Une mise à jour n'ajoute pas d'écho (au moins 1) » | Correctif C6. |
| « Lecture refusée : ligne À 3 échos » | même cas, nouveau texte | Message manuel. |
| « Réglages du brouillon : schéma 1 » | schéma 2 | Migration 0.5.0. |

## 4. Ce que ces tests ne couvrent pas

- Le comportement réel du client Forever : valeurs secrètes réelles, protection de `CheckInteractDistance`, déclenchement de `UseAction` avec « Lancer à l'appui », lisibilité de `UnitThreatSituation` en combat, événements `UNIT_SPELLCAST_FAILED`.
- Les durées et recharges marquées « non vérifiée » dans `WOW_FOREVER_MECHANICS.md`.
- Le rendu graphique réel (polices, textures) : seule la géométrie est contrôlée.

Ces points font l'objet du protocole `IN_GAME_VALIDATION.md`.

## 5. Reproduction

```
cd tests
lua5.1 run_tests.lua
lua5.1 run_tests_modern.lua
sh check_globals.sh
python3 check_traductions.py
SDF_LAYOUT=1 lua5.1 run_tests.lua > /dev/null && python3 render_layout.py
```
