# Dossier de revue indépendante — Shadsun Divine Flow 0.5.0-rc.2

Auteur : Tarak Ben Abda – décembre 2026 (préparé avec Claude)

## 1. Identification

| Élément | Valeur |
|---|---|
| Version | 0.5.0-rc.2 (version candidate, non publiée ; rc.1 = commit `70be985`) |
| Dépôt | https://github.com/TarakBenAbda/Shadsun_Divine_Flow |
| Branche | `feature/0.5.0-combat-engine-reliability` (main non modifiée) |
| Base | 0.4.7, `d4ad27b64078adc89d51f9432b3a1ae3f1a21aa7` |
| Dernier commit de code testé | rc.2 : `afac6fe` (rc.1 : `33fa693`) ; les commits suivants ne touchent que `docs/` |
| Commit final | dernier commit de la branche |
| Différence avec 0.4.7 (code et tests) | rc.1 : 26 fichiers, +2311 / −374 lignes (`git diff --stat d4ad27b 33fa693 -- ShadsunDivineFlow tests`) |
| Différence rc.1 → rc.2 | 17 fichiers, +869 / −150 lignes (`git diff --stat 33fa693 afac6fe -- ShadsunDivineFlow tests`) |

## 2. Architecture

Voir `ARCHITECTURE_0.5.0.md`. En bref : moteur d'état (`Tracker`, provenance), contexte de combat (`Engine.Snapshot`), moteur de priorités (`Engine.Check`), moteur d'enchaînements (`Sequence`), moteur de recommandation (`Engine.Evaluate` + `Engine.Simulate`), enregistreur (`Recorder`). Une seule recommandation alimente toute l'interface.

## 3. Décisions

1. Une information inconnue produit une recommandation orange avec sa raison, plutôt qu'une suppression ou une affirmation.
2. Les règles de provocation et les étourdissements portent toujours une note « si la cible n'est pas insensible » (orange) : l'insensibilité n'est pas lisible.
3. Colère divine en zone : toujours orange (« seulement si plusieurs ennemis t'entourent ») ; la Consécration ne demande qu'un ennemi au contact, car elle sert aussi en mono-cible.
4. Épuration : sur toi par défaut, Maj + clic pour l'allié ciblé (changement de comportement assumé, signalé dans l'info-bulle et le guide).
5. Migration 0.4.7 : les données apprises sont gardées (signature adoptée au premier relevé) ; elles sont effacées ensuite à chaque changement de sorts, de talents lisibles ou de version.
6. Ordre Protection mono-cible gardé comme en 0.4.7 (Jugement, Consécration, Bouclier sacré, Frappe sacrée), conforme à Timesaver ; Method place la Frappe avant la Consécration. Pack : Consécration en tête (Method).
7. Les écarts de comportement ne sont jamais masqués : les tests 0.4.7 modifiés sont listés dans `TEST_REPORT_0.5.0.md`.
8. Les commits intermédiaires de la branche ne sont pas tous exécutables seuls (le `.toc` référence des fichiers ajoutés dans des commits voisins) ; le dernier commit de code l'est.

## 4. Sources

`WOW_FOREVER_MECHANICS.md` (Blizzard Deep Dive Paladin du 15 octobre 2026, warcraft.wiki.gg, Method, Timesaver, Warcraft Tavern, guides Forever, diagnostics du joueur), consultées le 14 décembre 2026.

## 5. Hypothèses (non vérifiées en jeu)

- Debuffs de Jugement : 40 s. Longanimité : 60 s, aussi posée par le Rempart de templier.
- Recharges Bouclier divin et Protection divine : 5 min (valeur Classic).
- `UseAction`, `CastSpellByName`, `CastSpellByID` sont observables avec `hooksecurefunc` sur ce client.
- `UNIT_SPELLCAST_FAILED*` et `UNIT_SPELLCAST_SENT` sont émis normalement.
- `UnitThreatSituation` / `UnitDetailedThreatSituation` / `UnitGroupRolesAssigned` existent ; valeurs secrètes traitées comme inconnues.
- `CheckInteractDistance` peut être protégée en combat : appelée seulement hors combat.

## 6. Matrice de corrections

| ID | Priorité | Description | Cause | Fichiers | Correctif | Tests | Résultat | Risque restant | Validation en jeu |
|---|---|---|---|---|---|---|---|---|---|
| C1 | P0 | Portée non vérifiée | `Evaluate` sans contrôle de portée | Engine, Spells | `S.RangeState` + `E.Check` | M01, M02, M03 | PASS | `IsSpellInRange` illisible → orange fréquent | Étapes 3, 7 |
| C2 | P0 | Vie / mana inconnus = 100 % | `hp or 100` | Engine, Situations | `nil` + `"maybe"` | M04, M05, M06 | PASS | Seuils non évalués quand la vie est cachée (orange) | Étape 13 |
| C3 | P0 | Recharges de secours fausses | Valeurs codées en dur | Tracker | Valeurs Forever + provenance | M07, M08 | PASS | Valeurs « non vérifiées » | Étape 17 |
| C4 | P0 | Secours de lancement limité à la barre | `Attempt` via `PostClick` seulement | Tracker | Crochets, SENT, FAILED | M11, M12, M13 | PASS | Crochets non vérifiés sur le client | Étapes 3, 14 |
| C5 | P1 | « Ensuite » sans simulation | 2e règle valide | Engine | `E.Simulate` | M14, M15 | PASS | Simulation partielle (pas de mana) | Étape 4 |
| C6 | P1 | +1 écho par mise à jour | Incrément aveugle | Tracker | « au moins N » | V04 | PASS | Plus de nombre en combat : mode manuel | Étape 6 |
| C7 | P1 | Vitesse d'arme = preuve | `releasing` minuté | Tracker, Situations | Machine d'état | V05, V06 | PASS | Attente plus longue si l'écho n'est pas vu | Étape 6 |
| C8 | P1 | Sceau prolongé | Estimation repoussée | Tracker | Estimation figée | V07 | PASS | Fin inconnue quand le sceau reste lu après l'estimation | Étape 5 |
| C9 | P0 | Épuration sur l'allié | Macro d'aide | Spells, Bar | Macro sur toi, Maj = allié | P08 | PASS | Changement d'habitude | Étape 13 |
| A1 | P0 | Imposition / Éclair sur l'allié | Macro d'aide | Situations, Spells, Bar | `selfCast` | P08 | PASS | — | Étape 13 |
| A2 | P0 | Longanimité cachée = absente | Lecture refusée | Tracker, Engine | Suivi des lancements | P06, P07 | PASS | Durée 60 s supposée | Étape 13 |
| A3 | P0 | Debuffs de Jugement 10 s | Valeur Classic | Tracker | 40 s + apprentissage | aucun test dédié | non testé | 40 s non vérifiée | Étape 4 |
| A4 | P0 | Étourdissement supposé réussi | Lancement = effet | Tracker, Engine, Situations | `stunSrc = assumed` | M16 | PASS | — | Étape 8 |
| A5 | P1 | Pas de sceau sans Autorité | Règle unique | Situations | Repli Piété | V01 | PASS | — | Étape 3 (bas niveau) |
| A6 | P1 | Pas de sceau sans Fureur | Règle unique | Situations | Repli Piété | P01 | PASS | — | — |
| A7 | P1 | Échange sans talent | Condition sur le nombre | Situations | 3 échos confirmés | V02, V03 | PASS | — | Étape 6 |
| A8 | P1 | Consécration sans ennemi proche | Mana seulement | Engine, Spells | Contact vérifié | M03 | PASS | Sans sort de mêlée en combat : orange | Étape 7 |
| A9 | P1 | Menace ignorée | Cible de la cible seulement | Engine, Situations | API de menace, autre tank | P02 à P05 | PASS | Menace probablement secrète en instance | Étape 12 |
| A10 | P1 | Spécialisation toujours Vindicte | Talents illisibles | Engine | Sorts de talent | P10 | PASS | Double spécialisation : à confirmer | Étapes 2, 9 |
| A11 | P1 | Données apprises jamais invalidées | Pas de signature | Tracker | `CheckSignature` | M09, M10 | PASS | Talents passifs illisibles non détectés | Étape 9 |
| A12 | P1 | Estimé affiché comme sûr | Pas de provenance | Spells, Engine, Bar | `CdState`, orange | M07 | PASS | — | Étape 17 |
| A13 | P1 | Message rassurant sans défensif | Message générique | Situations | « Aucun défensif disponible » | P09, M05 | PASS | — | Étape 13 |
| A14 | P1 | Débuffs suivis jamais remis à zéro | Changement de cible seulement | Tracker | Fin de combat, mort | aucun test dédié (changement de cible : M17) | non testé | — | — |
| A15 | P2 | Astuce non vérifiée | Texte du guide | Guide, Situations | Retirée | Guide (tests d'affichage) | PASS | — | — |
| A16 | P2 | Pas d'enregistreur | — | Recorder, Commands, MainFrame | `/sdf record` | M19, M20 | PASS | Taille des réglages (1500 lignes) | Étape 16 |
| A17 | P2 | Vert sans distinction | — | Bar, Hud, Engine | `confidence` | M02, M04… | PASS | — | Étape 15 |
| A18 | P2 | Guide incomplet | — | Guide, Locale | 4 sections par situation | Tests du guide (FR/EN) | PASS | Textes à relire en jeu | — |

## 7. Non corrigé ou hors portée

- Nombre d'échos en combat sur le client du joueur : impossible à lire, mode manuel assumé.
- Nombre d'ennemis autour du joueur : non lisible, choix de la situation laissé au joueur.
- Insensibilité aux étourdissements et provocations : non lisible.
- Simulation de « Ensuite » sans coût en mana.

## 8. Risques de régression

1. Plus d'orange qu'avant quand le client cache la portée ou les recharges : à mesurer à l'étape 3.
2. Épuration : Maj + clic nécessaire pour un allié.
3. Retour en Autorité plus tardif (attente de la disparition de l'écho).
4. Version « 0.5.0-rc.1 » : la publication automatique se déclenche sur `main` seulement ; vérifier que l'application Gold Lens compare correctement une version avec suffixe avant toute fusion (`sgl_core.is_newer`).

## 9. Vérifications recommandées pour le relecteur

1. Lire `E.Check` et `E.Evaluate` : aucun chemin ne compare une valeur du jeu sans `U.Plain` / `pcall`.
2. Vérifier `T.OnUnitAura` : aucune incrémentation sans nombre lisible.
3. Vérifier `T.Remember` : estimation jamais repoussée.
4. Vérifier `B.Apply` : macros d'aide selon `S.MacroFor`, rien de modifié en combat.
5. Relancer les suites (section 10) et relire `tests/TEST_RESULTS.md`.
6. Suivre `IN_GAME_VALIDATION.md` avant toute fusion dans `main`.
7. rc.2 : vérifier qu'aucun appel à `E.Check` ne contourne les conditions (`ignoreCond` n'existe plus) ; relire `Sequence.DEFS` (`flows`, `valid`, `abort`) ; relire `gone()` dans `Tracker.lua` (causes de retrait des échos).

## 10. Corrections rc.2 (deuxième audit indépendant)

Chaque point a été vérifié dans le code rc.1 avant correction ; les tests ont été écrits d'abord et 30 sur 36 échouaient sur rc.1 (détail dans `TEST_REPORT_0.5.0.md`, section 0). Les numéros d'étapes de validation renvoient à `IN_GAME_VALIDATION.md`.

| ID | Priorité | Constat vérifié | Cause | Fichiers | Correctif | Tests (échec sur rc.1 → PASS) | Risque restant | Validation en jeu |
|---|---|---|---|---|---|---|---|---|
| BUG-01 | P0 | Confirmé : `pick()` appelait `E.Check(rule, st, onBar, true)` ; une étape d'enchaînement passait sans la condition de sa règle, hors de sa situation, après un changement de sceau ou de menace | Paramètre `ignoreCond` | Sequence, Engine | Enchaînements liés à leurs situations (`flows`), validité par étape (`valid`), conditions d'interruption (`abort` : cible perdue, sceau changé, menace reprise, autre tank), remise à zéro au changement de situation ; l'étape n'est prioritaire que si la règle de la situation passe entièrement | B01a à B01e | Une étape valide mais dont la règle échoue n'est plus mise en avant (rotation normale) | Étapes 4, 8, 12 |
| BUG-02 | P0 | Confirmé : la règle générique « Jugement : menace » restait disponible sous Fureur quand un autre tank avait la cible | `protJudge` ne regardait pas la menace | Situations | `protJudge` refuse le Jugement sous Fureur quand un autre tank (rôle lisible) a la cible ; vaut pour Tank mono-cible, Tank pack, Reprendre l'aggro ; l'anticipation « Ensuite » suit la même règle | B02-5, B02-6, B02-7 (sort maintenant et ensuite), B01b | Rôle TANK illisible hors groupe organisé : la protection ne joue pas | Groupe (hors protocole solo) |
| BUG-03 | P1 | Confirmé : `SWAP` et l'alerte « 3 échos » acceptaient `echoKnown and echo >= 3` sans `st.unsealed` | Raccourci | Situations | Talent exigé dans la règle, les alertes et le retour en Autorité | B03 | Un écho lu en clair avec identifiant apprend l'identifiant (preuve du talent) ; effacé si la configuration change | Étape 6 |
| BUG-04 | P1 | Confirmé : tout retrait de l'instance de l'écho valait « consommation confirmée » | Pas de distinction de cause | Tracker, Situations, Engine | Causes : `consumed` (retrait avant la fin lue de l'aura, pendant une libération), `consumedAssumed` (fin non lue), `expired` (fin lue atteinte ou 15 s sans mise à jour), `disappeared`, inconnu ; messages sans affirmation de coup réussi | B04a à B04e, V05 | Fin de l'aura rarement lisible en combat : surtout « probable » | Étape 6 |
| BUG-05 | P0 | Confirmé : `RawCooldown` renvoyait `0, 0, false` en cas d'échec (disponible et confirmé) ; `PlainUsable` supposait utilisable sans le signaler | Valeur par défaut rassurante | Spells, Engine | États `plain` / `secret` / `error` ; recharge illisible jamais confirmée (« recharge non lisible » sauf si le suivi couvre toute la recharge depuis le chargement) ; utilisabilité cachée → « utilisabilité inconnue » | B05a à B05e | Plus d'orange si le client cache l'utilisabilité en combat | Étapes 3, 17 |
| BUG-06 | P1 | Confirmé : débuffs lus et supposés combinés par « ou » même avec des auras lisibles | Fusion sans priorité | Engine | Lecture fiable prioritaire après un délai serveur de 0,5 s ; suivi effacé et contradiction notée dans l'enregistreur (Croisé, Sagesse, Marteau de la justice, Repentir, Longanimité, défensifs ; sceaux et Fureur vertueuse déjà lus en priorité) | B06a à B06f | Délai de 0,5 s supposé | Étapes 4, 8, 13 |
| BUG-07 | P1 | Confirmé : la portée d'une seule cible écartait la Consécration ; pas de priorité défensive en pack ; Bouclier divin sans réserve en groupe | Règles trop simples | Engine, Situations | Cible loin en combat → Consécration en orange (« seulement si d'autres ennemis t'entourent ») ; Tank pack : Bouclier sacré d'abord quand tu encaisses (menace lisible ou la cible te frappe) ; Colère divine seulement en combat ; Bouclier divin en groupe → orange (effet sur la menace non vérifié) | B07a, B07b, B07c | « Tu encaisses » repose sur la menace ou la cible de la cible, parfois illisibles | Étapes 11, 13 |
| BUG-08 | P2 | Confirmé : pas de vie, mana, menace, disparition d'alerte, rejets sans conseil ; rien quand la barre était masquée sans autre affichage | Portée limitée | Recorder, Bar | Vie et mana par paliers de 5 %, cible (GUID lisible), menace, raison et éléments à vérifier dans la ligne « Maintenant », apparition et disparition des alertes, « Rejets » sans conseil, spécialisation et situation ; évaluation maintenue barre masquée quand l'enregistreur tourne ; valeurs cachées écrites « inconnue » | B08a, B08b | Taille des réglages (1500 lignes) | Étape 16 |
| V1 | — | Confirmé : une ancienne tentative pouvait être associée à un autre lancement à identifiant caché | Pas d'identifiant de lancement | Tracker | GUID de `UNIT_SPELLCAST_SENT` / `SUCCEEDED` comparés quand lisibles ; tentative gardée si GUID différent ; suivi marqué incomplet 60 s | C1 | GUID secret : fenêtre de 1,5 s seulement | Étape 14 |
| V2 | — | Confirmé : chaque changement de spécialisation effaçait les recharges apprises | Signature unique | Tracker, Bar | Données gardées par configuration (4 au plus), rétablies au retour ; `ACTIVE_TALENT_GROUP_CHANGED` écouté | C2, P10 | Événement non vérifié sur Forever (les autres déclencheurs restent) | Étape 9 |
| V3 | — | Vérifié : migration 0.4.7 garde les recharges apprises | — | — | — | M10 | — | Étape 1 |
| V4 | — | Confirmé : une fin de sceau estimée et dépassée repartait à +30 s au relevé suivant | `T.Seal` oubliait l'estimation | Tracker | Estimation dépassée gardée tant qu'aucun nouveau lancement | C4, V07 | — | Étape 5 |
| V5 | — | Confirmé hors Urgence : la première grande alerte (Épuration) passait toujours avant « Vie basse » | Ordre d'insertion | Engine, Situations, Bar | Priorités (urgence 1, aggro 2, sceau / Fureur / Épuration 3, échos 4) et rotation : une alerte montrée il y a moins de 6 s laisse la place | C5, C5b | — | Étape 15 |
| V6 | — | Vérifié : même confiance sur la barre, le centre et les barres du jeu | — | — | — | C6 | — | Étape 15 |

### Limites rc.2

- La consommation des échos n'est « confirmée » que si la fin de l'aura a été lue ; sinon « probable ». Aucun message n'affirme qu'un coup a touché.
- Rafraîchissement des Jugements par la Frappe sacrée : **non confirmé** sur Forever (aucune source) ; non implémenté.
- L'autre tank n'est reconnu que par son rôle lisible (`UnitGroupRolesAssigned`).
- Toutes ces corrections sont testées sur le client simulé uniquement.

## 11. Reproduction

```
git clone https://github.com/TarakBenAbda/Shadsun_Divine_Flow
cd Shadsun_Divine_Flow
git checkout feature/0.5.0-combat-engine-reliability
cd tests
lua5.1 run_tests.lua && lua5.1 run_tests_modern.lua
sh check_globals.sh && python3 check_traductions.py
SDF_LAYOUT=1 lua5.1 run_tests.lua > /dev/null && python3 render_layout.py
```

Paquet installable : `ShadsunDivineFlow-0.5.0-rc.2.zip` (dossier `ShadsunDivineFlow` à placer dans `Interface\AddOns`, sans tests ni documents de développement).
