# Changements de la 0.5.0 (détail technique)

## rc.4 (quatrième audit)

BUG-15 à BUG-17 : voir `INDEPENDENT_REVIEW_HANDOFF.md`, section 10 ter. Fichiers : `Core/Tracker.lua`, `Core/Sequence.lua`, `Core/Situations.lua`, `Core/Engine.lua`, tests.

## rc.3 (troisième audit)

BUG-09 à BUG-14 et vérifications finales F-1 à F-3 : voir `INDEPENDENT_REVIEW_HANDOFF.md`, section 10 bis. Fichiers : `Core/Tracker.lua`, `Core/Spells.lua`, `Core/Sequence.lua`, `Core/Engine.lua`, `Core/Situations.lua`, `Core/Guide.lua`, `Core/Diagnostics.lua`, `UI/Bar.lua`, `Locale/*`, tests.

## rc.2 (deuxième audit)

BUG-01 à BUG-08 et vérifications V1 à V6 : voir `INDEPENDENT_REVIEW_HANDOFF.md`, section 11. Fichiers modifiés : `Core/Sequence.lua`, `Core/Engine.lua`, `Core/Situations.lua`, `Core/Tracker.lua`, `Core/Spells.lua`, `Core/Recorder.lua`, `Core/Diagnostics.lua`, `UI/Bar.lua`, `Locale/enUS.lua`, tests.

## rc.1

Auteur : Tarak Ben Abda – décembre 2026
Résumé pour les joueurs : `ShadsunDivineFlow/CHANGELOG.md` (FR) et `CHANGELOG-EN.md` (EN).

## Corrections

- **Portée** (C1) : `E.Check` refuse un sort hors de portée et marque « portée inconnue » ; sorts de zone : ennemi au contact vérifié avec un sort de mêlée connu (`S.RangeState`).
- **Vie et mana inconnus** (C2) : `st.hp` / `st.mana` restent `nil` ; conditions à trois réponses ; barre Urgence sans faux « Aucune urgence ».
- **Recharges** (C3, A11, A12) : valeurs de secours Forever, provenance (`learned`, `base`, `default`, `none`), confirmation (`S.CdState`), signature et effacement des données apprises.
- **Lancements** (C4) : tentatives depuis toutes les sources, échecs écoutés, réussite seulement sur `SUCCEEDED`.
- **« Ensuite »** (C5) : simulation de l'effet du premier sort.
- **Échos** (C6, C7) : machine d'état, aucune charge inventée, plus de délai fondé sur la vitesse de l'arme.
- **Fin de sceau** (C8) : une estimation n'est jamais repoussée.
- **Cibles des sorts d'aide** (C9, A1) : Épuration sur toi (Maj pour l'allié ciblé) ; Imposition des mains et Éclair lumineux de la barre Urgence toujours sur toi.
- **Longanimité** (A2) suivie depuis les lancements ; pas de défensif en double.
- **Debuffs de Jugement** (A3) : 40 s (non vérifiée), apprise quand elle est lisible.
- **Étourdissement** (A4) : supposé, jamais confirmé par un simple lancement.
- **Profils** (A5, A6, A7) : sceau de repli sans Autorité ou sans Fureur ; échange de sceaux seulement avec 3 échos confirmés.
- **Consécration** (A8) sans ennemi au contact refusée.
- **Menace** (A9) : API de menace, autre tank, insensibilité signalée.
- **Spécialisation** (A10) : détection par les sorts de talent quand les talents sont illisibles.
- **Urgence** (A13) : « Aucun défensif disponible ».
- **Remises à zéro** (A14) : fin de combat et mort.

## Nouveautés

- Moteur d'enchaînements (`Core/Sequence.lua`).
- Enregistreur de combat (`Core/Recorder.lua`, `/sdf record`, onglet Diagnostic).
- Recommandation enrichie (objectif, à vérifier, écartés) visible au survol du bouton conseillé.
- Couleurs : vert vérifié, orange à vérifier, bleu anticipé.
- Guide : talents, changement de situation, sorts manquants, limites.
- Diagnostic : provenance des recharges, lancements, Longanimité, enchaînement, menace, confiance du conseil.
- Tests : 42 scénarios avec rapport généré, variante API moderne dans le dépôt.

## Fichiers

Nouveaux : `Core/Sequence.lua`, `Core/Recorder.lua`, `tests/run_tests_modern.lua`, `tests/TEST_RESULTS.md`, `docs/*.md`.
Modifiés : `Core/Engine.lua`, `Core/Situations.lua`, `Core/Tracker.lua`, `Core/Spells.lua`, `Core/Guide.lua`, `Core/Database.lua`, `Core/Diagnostics.lua`, `Core/Init.lua`, `UI/Bar.lua`, `UI/Hud.lua`, `UI/MainFrame.lua`, `UI/Commands.lua`, `Locale/enUS.lua`, `Locale/enUS_guide.lua`, `ShadsunDivineFlow.toc`, journaux, tests.
Non modifié : Shadsun Gold Lens (aucun changement nécessaire ; voir la remarque sur le numéro de version dans `INDEPENDENT_REVIEW_HANDOFF.md`).
