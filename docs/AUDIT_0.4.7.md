# Audit de Shadsun Divine Flow 0.4.7

Auteur : Tarak Ben Abda – décembre 2026 (audit rédigé avec Claude)
Version auditée : 0.4.7, commit `d4ad27b64078adc89d51f9432b3a1ae3f1a21aa7` (branche `main`)
Date de l'audit : 14 décembre 2026
Méthode : lecture complète de `Core/Engine.lua`, `Core/Situations.lua`, `Core/Tracker.lua`, `Core/Spells.lua`, `Core/Database.lua`, des parties utiles de `UI/Bar.lua`, puis comparaison avec les mécaniques WoW Forever documentées dans `WOW_FOREVER_MECHANICS.md`. Aucun test en jeu n'a été fait pendant cet audit.

Légende des verdicts :

- **Confirmé** : le défaut est visible dans le code, avec la ligne en cause.
- **Partiellement confirmé** : le constat est juste en partie ; la nuance est donnée.
- **Réfuté** : le code ne présente pas ce défaut.

## 1. Points soulevés par l'audit de ChatGPT

| ID | Point | Verdict | Preuve dans le code 0.4.7 |
|---|---|---|---|
| C1 | La portée n'est pas vérifiée dans `Engine.Evaluate` | **Confirmé** | `E.Evaluate` teste seulement : sort sur la barre, connu, cible hostile (ou `solo`), `S.Ready`, `S.Usable`, condition. `S.RawInRange` n'est utilisée que pour teinter l'icône (`tint` dans `UI/Bar.lua`). Un Jugement hors de portée ou une Consécration sans ennemi proche peut être conseillé en vert. |
| C2 | Vie et mana inconnues remplacées par 100 % | **Confirmé** | `st.hp, st.mana = hp or 100, mana or 100` dans `E.Snapshot`. Conséquences : `lowHP` reste faux quand la vie est cachée, la barre Urgence affiche « Aucune urgence : vie au-dessus du seuil » alors que la vie est inconnue, `consecOK` reste vrai sans mana connu. |
| C3 | Recharges de secours codées en dur | **Confirmé** | `T.DEFAULT_CD` dans `Core/Tracker.lua`. Plusieurs valeurs ne correspondent pas à Forever : Frappe sacrée 6 s (Forever : 12 s de base, 10 s avec Frappe sacrée améliorée), Horion sacré 30 s (Forever : 10 s), Imposition des mains 3600 s (Forever : 20 min), Jugement rapide 30 s (aucune source). Ces valeurs servent quand le jeu cache la recharge en combat et rien n'indique au joueur qu'il s'agit d'une estimation. |
| C4 | Le suivi des sorts dépend du clic sur la barre Divine Flow | **Partiellement confirmé** | Le succès d'un sort est lu sur `UNIT_SPELLCAST_SUCCEEDED`, quelle que soit la façon de le lancer (barre Divine Flow, barres Blizzard, macros) **tant que l'identifiant du sort est lisible** ; c'est le cas sur le client du joueur (« sort lancé false » dans le diagnostic). En revanche, le secours utilisé quand l'identifiant est caché (`T.Attempt`) n'est alimenté que par `PostClick` des boutons Divine Flow : un sort lancé depuis une barre du jeu ou une macro n'a alors aucun secours. Les échecs (`UNIT_SPELLCAST_FAILED`, `INTERRUPTED`) ne sont pas écoutés : une tentative ratée reste en mémoire 1 s. |
| C5 | « Ensuite » n'anticipe pas l'effet du premier sort | **Confirmé** | `E.Evaluate` prend la deuxième règle valide dans l'état actuel. Exemple : sous Sceau du Croisé en ouverture, « Maintenant » = Jugement, mais « Ensuite » est calculé comme si le Jugement n'était pas lancé ; il ne montre pas le retour au Sceau d'autorité. |
| C6 | Un écho est compté à chaque mise à jour d'aura | **Confirmé** | `T.OnUnitAura` : `e.count = math.min(T.ECHO_MAX, e.count + 1)` à chaque `updatedAuraInstanceIDs` contenant l'instance de l'écho quand le nombre n'est pas lisible. Une mise à jour peut venir d'autre chose qu'une nouvelle charge (rafraîchissement de durée à 3 charges, changement de valeur). Le nombre obtenu est ensuite présenté comme connu (`source = "events"`, `echoKnown = true`). |
| C7 | La vitesse de l'arme sert de preuve de coup porté | **Confirmé** | `st.releasing = (now - casts.righteousness) < T.Swing() + 0.2`. Passé ce délai, le moteur conseille de revenir en Autorité comme si le coup avait touché ; un coup raté, esquivé ou retardé n'est pas distingué. |
| C8 | Le correctif d'expiration du sceau (0.4.7) peut prolonger un sceau | **Confirmé (cas limite)** | `T.Remember` : quand le jeu ne donne pas la fin d'un sceau et que l'estimation est dépassée, la fin repart à `maintenant + 30 s` à chaque relevé. Un sceau visible juste après l'expiration estimée est donc prolongé artificiellement. |
| C9 | Épuration peut partir sur un allié | **Confirmé** | Épuration utilise la macro `/cast [@target,help,nodead][@player]`. L'alerte « Débuff à retirer sur toi » est donnée pour toi, mais si un allié est ciblé, le sort part sur lui. |

## 2. Défauts supplémentaires trouvés

| ID | Priorité | Défaut | Preuve |
|---|---|---|---|
| A1 | P0 | Imposition des mains et Éclair lumineux de la barre Urgence partent sur l'allié ciblé | Même macro d'aide que C9 ; la barre Urgence concerne ta propre survie. |
| A2 | P0 | Longanimité cachée en combat = absente | `st.forbearance` vient de la lecture des débuffs ; en combat la lecture est refusée, la valeur devient fausse, et Bouclier divin / Protection divine peuvent être conseillés sous Longanimité. Aucun suivi par lancement (Bouclier divin, Protection divine, Bénédiction de protection, Rempart de templier). |
| A3 | P0 | Durée des debuffs de Jugement fausse | `T.debuff[d] = { dur = 10 }`. Sur Forever, les debuffs de Jugement durent 40 s (sauf Justice) selon Warcraft Tavern ; l'ouverture au Croisé est redemandée trop tôt quand la lecture est refusée. |
| A4 | P0 | Étourdissement supposé réussi | `T.debuff.stun` est posé dès que Marteau de la justice ou Repentir est lancé avec succès. Une cible insensible ou un sort résisté donne quand même « Cible neutralisée ». |
| A5 | P1 | Sans Sceau d'autorité (avant le niveau 20), aucun sceau n'est conseillé en Vindicte | Les règles de sceau ne proposent que l'Autorité ; la Piété n'apparaît que dans l'échange à 3 échos. |
| A6 | P1 | Sans Sceau de fureur (avant le niveau 10), aucun sceau n'est conseillé en Protection | Même cause. |
| A7 | P1 | L'échange de sceaux à 3 échos ne vérifie pas le talent | `SWAP` dépend de `st.echo >= 3` seulement ; sans talent le nombre reste 0, mais un nombre suivi par erreur suffirait. |
| A8 | P1 | Consécration conseillée sans ennemi proche | `consecOK` ne regarde que le mana ; aucune vérification de distance. |
| A9 | P1 | Reprise d'aggro : seule la cible de la cible est regardée | Pas de `UnitThreatSituation` / `UnitDetailedThreatSituation`, pas de détection d'un autre tank, pas de mention des cibles insensibles à la provocation. |
| A10 | P1 | Détection de spécialisation inopérante sur Forever | `GetTalentTabInfo` renvoie 0/0 sur le client du joueur (diagnostic 0.3.x) : en mode automatique, la spécialisation reste toujours Vindicte. |
| A11 | P1 | Données apprises jamais invalidées | `db.learned.cd` / `dur` restent après un changement de talents (Jugement amélioré, Devoir sacré) ou de version. |
| A12 | P1 | Recharge estimée affichée comme sûre | `S.Ready` et le minuteur utilisent indifféremment la recharge lue et la recharge suivie ; rien ne distingue « confirmé » et « estimé ». |
| A13 | P1 | Urgence : message rassurant quand aucun défensif n'est disponible | La barre affiche « Attaque automatique : attends la prochaine recharge » quand tous les défensifs sont en recharge, ou « Aucune urgence » avec une vie inconnue. |
| A14 | P1 | Débuffs suivis non remis à zéro en fin de combat ou à la mort | `T.debuff` n'est vidé qu'au changement de cible. |
| A15 | P2 | Astuce non vérifiée dans le guide de reprise d'aggro | « Bouclier divin puis Jugement rapide garde l'ennemi sur toi » : aucune source ; la durée de provocation (4 s) diffère de la fiche du sort (3 s). |
| A16 | P2 | Aucun enregistreur de combat | Le diagnostic donne un instantané, pas la suite des décisions. |
| A17 | P2 | Le vert ne distingue pas « vérifié » et « à vérifier » | Une recommandation faite avec une portée inconnue ou une recharge estimée est en vert comme les autres. |
| A18 | P2 | Le guide ne dit pas quoi faire sans un sort | Pas de section talents conseillés, solutions de remplacement, limites de ce que l'add-on peut voir. |

## 3. Points vérifiés sans défaut

- Le moteur ne lance aucun sort et ne modifie aucun bouton en combat (`B.Apply` refuse en combat et reporte à `PLAYER_REGEN_ENABLED`).
- Les valeurs secrètes passent par `U.Plain` ou `pcall` avant toute comparaison dans `Engine.lua` et `Tracker.lua`.
- Le journal de combat n'est plus utilisé (bloqué sur Forever).
- Le Jugement ne consomme pas le sceau dans le suivi (`T.OnCast` ne retire pas le sceau), conforme à Forever.
- Les réglages sont fusionnés sans écraser et bornés (`DB.Sanitize`).

## 4. Risques de régression à surveiller pendant la 0.5.0

- Toute recommandation qui disparaît parce qu'une information devient « inconnue » : la 0.5.0 doit la garder en orange (« à vérifier ») plutôt que la supprimer.
- Les positions, tailles, touches et préférences enregistrées : migration de schéma obligatoire.
- Les barres du jeu et le guidage au centre : ils lisent la même recommandation que la barre.

## 5. Suite

Chaque défaut ci-dessus a une ligne dans la matrice de corrections (`INDEPENDENT_REVIEW_HANDOFF.md`, section 6) avec le correctif, les tests et le risque restant.
