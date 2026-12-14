# Rapport de tests 0.5.0 (rc.1 puis rc.2)

Auteur : Tarak Ben Abda – décembre 2026
Date d'exécution : 14 décembre 2026
Environnement : Linux, Lua 5.1, client simulé strict `tests/wowmock.lua` (méthodes de widgets en liste blanche, événements inconnus refusés). **Aucun test n'a été fait dans le vrai jeu.** Un résultat « PASS » prouve la logique sur le client simulé, pas le comportement du client WoW Forever.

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
