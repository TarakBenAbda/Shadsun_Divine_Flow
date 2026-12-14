# Rapport de tests 0.5.0-rc.1

Auteur : Tarak Ben Abda – décembre 2026
Date d'exécution : 14 décembre 2026
Environnement : Linux, Lua 5.1, client simulé strict `tests/wowmock.lua` (méthodes de widgets en liste blanche, événements inconnus refusés). **Aucun test n'a été fait dans le vrai jeu.** Un résultat « PASS » prouve la logique sur le client simulé, pas le comportement du client WoW Forever.

## 1. Résultats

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
