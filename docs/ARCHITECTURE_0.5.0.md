# Architecture de Shadsun Divine Flow 0.5.0

Auteur : Tarak Ben Abda – décembre 2026

## 1. Principes

1. **Conseiller seulement.** L'add-on ne lance aucun sort, ne cible personne et ne modifie aucun bouton en combat. Les boutons sont posés hors combat par un gestionnaire sécurisé (`B.Apply`, différé à `PLAYER_REGEN_ENABLED`).
2. **Respect des restrictions de Blizzard.** Toute valeur venant du jeu passe par `U.Plain` (valeur secrète → `nil`) ou `pcall`. Aucun contournement : les fonctions du jeu sont observées avec `hooksecurefunc` (lecture seule), `CheckInteractDistance` n'est appelée qu'hors combat.
3. **Inconnu = inconnu.** Une information cachée n'est jamais remplacée par une valeur rassurante. Elle reste `nil` ; la règle qui en dépend répond `"maybe"` et la recommandation passe en orange avec la raison.
4. **Tentative ≠ réussite.** Seul `UNIT_SPELLCAST_SUCCEEDED` confirme un lancement.
5. **Une seule source de vérité.** La recommandation produite par `Engine.Evaluate` alimente la barre, le guidage au centre, les couleurs des barres du jeu, les alertes, la ligne à surveiller et l'enregistreur.

## 2. Modules (ordre du `.toc`)

| Module | Rôle |
|---|---|
| `Core/Spells.lua` | Catalogue (identifiants Forever, type de portée : `self`, `help`, `target`, `melee`, `aoe`), grimoire, enveloppes d'API. Nouveaux : `S.RangeState`, `S.CdState`, `S.MacroFor` / `SelfMacro` / `CleanseMacro`. |
| `Core/Tracker.lua` | **Moteur d'état** pour ce que le jeu cache : lancements confirmés, tentatives, échecs, sceau suivi, debuffs posés, Longanimité, défensifs actifs, échos (machine d'état), provenance des recharges, signature des données apprises. |
| `Core/Sequence.lua` | **Moteur d'enchaînements** : ouvertures, Marteau de la justice → Jugement, Repentir → Jugement, Jugement rapide → Jugement. |
| `Core/Situations.lua` | Les 8 situations : boutons, règles ordonnées, alertes, message d'attente, sorts lancés sur soi. Conditions à trois réponses (vrai, faux, `"maybe"` + note). |
| `Core/Guide.lua` | Guide de l'onglet Situations, synchronisé avec les règles. |
| `Core/Engine.lua` | **Contexte de combat** (`E.Snapshot`), **moteur de priorités** (`E.Check`), **simulation** (`E.Simulate`), **moteur de recommandation** (`E.Evaluate`), profil, menace, spécialisation. |
| `Core/Recorder.lua` | Enregistreur de combat (changements seulement, tampon circulaire de 1500 lignes). |
| `UI/Bar.lua`, `UI/Hud.lua`, `UI/GameBars.lua` | Affichage de la recommandation unique (couleurs, raison, à vérifier, écartés). |

## 3. Moteur d'état (Tracker) et provenance

Chaque information de `st` (instantané) porte sa provenance dans `st.src` :

| Valeur | Sens |
|---|---|
| `read` | Lue en clair dans le jeu. |
| `tracked` / `cast` | Déduite d'un lancement confirmé (sceau, debuff, Longanimité). |
| `estimated` | Durée ou recharge supposée (valeur apprise, de base ou documentée). |
| `assumed` | Effet supposé (étourdissement après un Marteau de la justice réussi). |
| `unknown` | Cachée par le jeu. |

Recharges (`S.CdState`) : `state` (`ready`, `cooling`, `unknown`), `source` (`read`, `learned`, `base`, `default`, `none`, `idle`), `confirmed` (vrai seulement si lue en clair). Les recharges apprises sont gardées avec une **signature** (version du jeu, sorts connus, rangs de talents lisibles, Courroux descellé) ; une signature différente les efface (`T.CheckSignature`).

Lancements :

```
clic barre Divine Flow (PostClick) ┐
UseAction (barres du jeu, macros)  ├─► T.Attempt (tentative, 1,5 s)
CastSpellByName / ByID             │
UNIT_SPELLCAST_SENT                ┘
UNIT_SPELLCAST_SUCCEEDED ─► identifiant lisible : clé du sort
                         └► identifiant caché : dernière tentative (si < 1,5 s)
                         ─► T.OnCast : recharge suivie, sceau, debuff, Longanimité,
                            Sequence.OnCast, enregistreur
UNIT_SPELLCAST_FAILED / FAILED_QUIET / INTERRUPTED ─► tentative effacée, Sequence.OnFail
```

Remise à zéro : changement de cible (debuffs, enchaînement), mort (sceau, libération, enchaînement), fin du combat (debuffs, enchaînement), changement de spécialisation (enchaînement).

## 4. Courroux descellé : machine d'état

```
inactive ── talent absent
building ── nombre confirmé < 3, ou « au moins N » (instance vue)
ready ───── 3 échos confirmés (lus en clair)            → Piété conseillée (vert)
unknown ─── nombre caché, instance non suivie           → ligne « Nombre d'échos indisponible »
releasing ─ Piété lancée sous Autorité avec des échos   → « Attends ton prochain coup réussi »
consumed ── instance de l'écho retirée (événement vu)   → Autorité conseillée (vert)
consumeUnknown ─ instance inconnue ou rien vu en 16 s   → Autorité en orange, vérification visuelle
```

Preuves acceptées : nombre lu en clair ; nouvelle instance = au moins 1 ; mise à jour = au moins le dernier nombre ; disparition = 0. La vitesse de l'arme n'est plus utilisée.

## 5. Moteur de recommandation

`E.Evaluate(sit, st)` :

1. Boutons réellement posés : `E.SlotsOf(sit)` (même liste que la barre).
2. Étape d'enchaînement attendue (si possible) : prioritaire, avec `step` et `stepPos`.
3. Sinon, règles dans l'ordre ; `E.Check` contrôle dans cet ordre : sort appris, cible hostile, recharge (`cooling` = écarté, `unknown` / estimée = à vérifier), utilisabilité et mana, portée (`out` = écarté, `unknown` = à vérifier), condition (`false` = écarté, `"maybe"` = à vérifier), note `unverified` de la règle.
4. Recommandation : `{ key, reason, goal, step, stepPos, confidence ("verified" | "conditional"), unknowns, rejected (sorts plus prioritaires écartés et pourquoi), alternatives }`.
5. « Ensuite » : état simulé après le premier sort (`E.Simulate` : sceau posé, Jugement en recharge, debuff posé, étourdissement supposé, Longanimité, défensif actif…), puis même sélection ; confiance `anticipated`.
6. Alertes de la situation, puis « Hors de portée » si tout ce qui est utile est hors de portée.

Couleurs : vert = `verified`, orange = `conditional` ou ligne à surveiller, bleu = `anticipated`, rouge = alerte ou effet manquant, gris = attente.

## 6. Performance

- Évaluation toutes les 0,1 s (boucle existante) ; recharges lues une fois par évaluation (`st.cds`, partagé avec la simulation).
- Événements : `UNIT_AURA`, `UNIT_SPELLCAST_*`, `PLAYER_TARGET_CHANGED`, `PLAYER_DEAD`, `PLAYER_REGEN_ENABLED` ; aucun journal de combat.
- Enregistreur : une ligne seulement quand une valeur change (`R.Change`), rien quand il est arrêté.

## 7. Réglages (schéma 2)

Migration 1 → 2 sans effacement : positions, tailles, touches, préférences, page par spécialisation, seuils, langue et données apprises sont gardés ; `learned.sig` est adoptée au premier relevé du grimoire. Nouveau : `record` (enregistreur).

## 8. Compléments rc.2

- **Enchaînements** : chaque définition a `flows` (situations), `valid` (validité par étape, en plus de la règle), `abort` (interruption). `SEQ.Expected(st, sitId)` applique délai, interruption et situation ; `E.Check` complet (sans `ignoreCond`, supprimé) pour l'étape.
- **Lectures** : `S.RawCooldown` et `S.RawUsable` renvoient un état `plain` / `secret` / `error`. `S.CdState` : `idle` (jamais lancé, suivi couvrant toute la recharge) ou `unreadable` (sinon).
- **Réconciliation** : lecture fiable > suivi, après `E.GRACE` = 0,5 s.
- **Échos** : `T.echoGone.cause` ∈ `consumed`, `consumedAssumed`, `expired`, `disappeared` ; `T.echo.exp` = fin lue de l'aura quand elle l'est.
- **Lancements** : tentative associée par GUID quand il est lisible ; `T.TrackingGap()` signale un lancement non identifié (60 s).
- **Données apprises** : une entrée par configuration (`learned.sets`, 4 au plus).
- **Alertes** : champ `prio` (1 urgence, 2 aggro, 3 sceau / Fureur / Épuration, 4 échos, 6 par défaut), tri stable, rotation au centre (`B.CanShowBig`).
