# Validation en jeu de la 0.5.0-rc.4

Auteur : Tarak Ben Abda – décembre 2026

Protocole progressif : chaque étape suppose la précédente réussie. Pour éviter les morts et les risques pour un groupe, les étapes 1 à 13 se font **en solo**, sur des monstres de ton niveau ou plus faibles, près d'un point de résurrection ; aucune étape ne demande de groupe.

Avant de commencer : `/sdf record start`. Après chaque étape ratée : `/sdf record export` (onglet Diagnostic, liste « Rapport : Enregistrement de combat », Ctrl+A, Ctrl+C) et `/sdf diag` (liste « Rapport : Diagnostic »). Envoie les deux textes avec le numéro de l'étape. `/sdf record clear` entre deux étapes garde les exports courts.

| # | Étape | Prérequis | Ennemi | Actions | Résultat attendu | Signes d'échec | À envoyer |
|---|---|---|---|---|---|---|---|
| 1 | Chargement et migration | 0.4.7 installée et utilisée | aucun | Remplacer le dossier, `/reload` | Barre à la même place et à la même taille, mêmes touches, même page ; `/sdf diag` : version 0.5.0-rc.4, « effacements 0 », recharges apprises gardées | Barre replacée, touches perdues, erreur Lua | Capture, diag |
| 2 | Spécialisation Vindicte | Talents Vindicte | aucun | `/sdf auto`, onglet Diagnostic | « spécialisation détectée par talents » ou « sorts », pages 1 à 4 | Pages Protection | Diag |
| 3 | Solo | Situation Solo | monstre normal | Combat complet en suivant la barre | Autorité, Jugement, Frappe sacrée en vert ; « Ensuite » cohérent ; pas d'orange sans raison affichée | Conseil vert sur un sort hors de portée, « Ensuite » = même sort | Enregistrement |
| 4 | Élite / boss | Situation Élite / boss | élite de ton niveau ou monstre rare (sinon un monstre normal pour l'ouverture seulement) | Ouverture | Croisé → Jugement (étape « Ouverture au Croisé 2/3 ») → Autorité, « Ensuite : Sceau d'autorité » pendant le Jugement | Croisé redemandé dans les 40 s | Enregistrement, diag |
| 5 | Expiration du sceau | Solo, hors de portée des monstres | aucun | Poser l'Autorité, attendre 30 s en combat factice (frapper un mannequin) | « se termine (durée estimée) » à 3 s, puis « Plus de sceau actif » à l'expiration, jamais de sceau prolongé | Sceau conseillé alors qu'il est actif, ou expiration ratée | Enregistrement |
| 6 | Courroux descellé | Talent appris | monstre normal | Combat long, regarder le buff Écho d'autorité | Hors combat : nombre lu ; en combat : « Nombre d'échos indisponible : vérifie ton buff » ; à 3 : Piété ; puis « Attends ton prochain coup réussi » ; Autorité en vert si la disparition est vue, sinon en orange « Consommation des échos inconnue » | Piété conseillée sans 3 échos ; Autorité en vert sans preuve | Enregistrement (lignes « Échos ») |
| 7 | Plusieurs ennemis | Situation Plusieurs ennemis | 2 ou 3 monstres faibles | Combat au contact puis à distance | Consécration seulement au contact ; Colère divine en orange (morts-vivants) ; à distance : « Hors de portée » | Consécration à distance | Enregistrement |
| 8 | Contrôle | Situation Contrôle, Autorité | humanoïde normal | Attendre la fin de recharge du Jugement | Marteau de la justice puis Jugement en orange « étourdissement non confirmé », étape « Étourdir puis juger 2/2 » | Jugement en vert sur une cible non étourdie | Enregistrement |
| 9 | Passage en Protection | Double spécialisation | aucun | Changer de spécialisation hors combat | Pages 5 à 8, enchaînement remis à zéro, `/sdf diag` : recharges apprises effacées si les talents changent | Pages Vindicte | Diag |
| 10 | Tank mono-cible | Situation Tank mono-cible | monstre normal | Combat | Sagesse → Jugement → Fureur ; Jugement, Consécration, Bouclier sacré, Frappe sacrée | Fureur vertueuse non signalée | Enregistrement |
| 11 | Pack | Situation Tank pack | 2 ou 3 monstres faibles | Combat | Consécration en tête au contact | Consécration à distance | Enregistrement |
| 12 | Aggro | Situation Reprendre l'aggro | monstre normal | Avec un familier ou un PNJ allié si possible ; sinon vérifier seulement que rien n'est conseillé à tort | Sans allié : aucune provocation ; ligne « Menace » du diag : lisible ou non | Provocation conseillée alors que tu tankes | Diag (ligne Menace), enregistrement |
| 13 | Urgence | Situation Urgence | monstre normal, vie basse | Laisser descendre la vie sous 35 % | Rempart, puis pas de doublon tant qu'il est actif ; Imposition des mains part sur toi même avec un allié ciblé ; tout en recharge : « Aucun défensif disponible » | Imposition des mains sur l'allié ; « Aucune urgence » avec une vie inconnue | Enregistrement |
| 14 | Touches de tes barres | Onglet Raccourcis : « Les mêmes que mes barres du jeu » | monstre normal | Lancer les sorts depuis tes barres | Couleurs vert / orange / bleu sur tes boutons ; recharges suivies (lancements « barre du jeu » dans le diag, ligne Lancements) | Recharge non suivie après un lancement depuis tes barres | Diag (ligne Lancements) |
| 15 | Guidage au centre et alertes | Options cochées | monstre normal | Combat barre masquée | Même conseil et mêmes couleurs que la barre ; une seule alerte à la fois | Conseil différent entre barre et centre | Capture |
| 16 | Enregistreur | — | — | `/sdf record status`, `stop`, `export`, `clear` | Statut, texte exporté avec en-tête (version, client, niveau, spécialisation, sorts) | Export vide | Export |
| 17 | Export du diagnostic | — | — | `/sdf diag` | Lignes « Recharges de secours » (provenance), « Lancements », « Longanimité suivie », « Conseil … [verified/conditional] », « Menace » | Erreurs récentes | Diag complet |

## Questions à trancher grâce à ces étapes

1. Durée réelle des debuffs de Jugement (40 s ?) : étape 4, hors combat, survol du debuff sur la cible.
2. `UNIT_SPELLCAST_FAILED` reçu sur ce client : étape 3, lancer un sort hors de portée, ligne « Lancements » (échecs).
3. `UseAction` observé : étape 14.
4. Menace lisible en combat : étape 12.
5. Recharges de Jugement rapide, Bouclier sacré, Marteau du vertueux : `/sdf diag` après les avoir lancés hors combat (ligne « Recharges apprises »).

## Points ajoutés en rc.2

- Étape 6 : à la fin d'une libération, noter lequel des trois messages apparaît (« confirmée », « probable », « expirés ») et la ligne « dernier retrait d'écho » du diagnostic.
- Étape 9 : changer de spécialisation deux fois ; au retour, la ligne « configurations retrouvées » du diagnostic doit augmenter et les recharges apprises revenir.
- Étape 11 : s'éloigner de sa cible pendant un pack : la Consécration doit passer en orange, pas disparaître.
- Étape 15 : provoquer en même temps une Épuration et une vie basse : l'alerte « Vie basse » doit s'afficher en premier.

## Points ajoutés en rc.3

- Étape 2 : relever dans `/sdf diag` la ligne « Courroux descellé : état … · IsPlayerSpell … ». Si l'état est « absent » alors que le talent est appris, le signaler : c'est la seule hypothèse de rc.3 qui peut couper les conseils d'échos.
- Étape 3 : après le combat, ligne « Lancements » : le nombre de lancements « incertains » doit rester proche de zéro. S'il grimpe, les GUID ne sont pas lisibles sur ce client.
- Étape 5 : en combat, si le jeu cache tes buffs, le message doit être « Sceau illisible : vérifie… » ou « Sceau probablement expiré (durée estimée) », jamais « Plus de sceau actif ».
- Étape 11 : lire le temps d'incantation de Colère divine dans son info-bulle ; noter si les coups reçus la retardent. La barre doit la proposer en orange quand tu encaisses, après le Bouclier sacré.
- Étape 13 : sélectionner un allié, descendre sous 15 % : la touche affichée pour Imposition des mains doit être celle de Divine Flow, pas celle de ta barre, et l'alerte « Attention, cible amie sélectionnée » doit apparaître.
- Étape 16 : après un enchaînement (ouverture au Croisé), l'enregistreur doit écrire « objectif atteint », « non atteint » ou « non vérifiable ».

## Points ajoutés en rc.4

- Étape 3 : dans l'enregistrement, compter les lignes « Lancé (identité incertaine) ». Nombreuses = GUID illisibles sur ce client : les sceaux et défensifs suivis passeront alors en orange.
- Étape 4 : l'objectif de l'ouverture au Croisé ne peut être « atteint » que si le jeu donne l'identifiant de la cible ; sinon « non vérifiable » (normal, pas une erreur).

## 0.6.0 : touches, macros, apprendre (à vérifier en jeu, rien de ceci n'a été testé dans le vrai client)

1. Raccourcis > Ciblage et combat : « Mettre les touches conseillées », puis Tab change de cible en combat. Aucune ligne « absente de ce client ».
2. Macros : tirer « Marteau de courroux au survol » sur la barre ; l'icône et l'info-bulle du sort s'affichent.
3. Survoler un ennemi sous 20 % (monstre, puis sa barre de vie) et appuyer : le Marteau part sur lui, la cible ne change pas.
4. Jugement au survol sur un deuxième ennemi : l'add-on ne croit pas que le debuff est sur la cible (ligne « Lancé sur un autre ennemi » de l'enregistreur).
5. Appuis longs de texte dans « Apprendre » : rien ne se chevauche, la molette va jusqu'en bas.

## 0.7.0 : macros, Essential Cooldowns, encadré (à vérifier en jeu)

1. Onglet Guidage : la ligne « Boutons reconnus » donne plus de 0 sur les barres, et plus de 0 dans les barres de recharges si Essential Cooldowns est affiché.
2. Macro « Jugement (Maj : Sceau d'autorité) » : verte sans texte quand le Jugement est conseillé, verte avec « Maj » quand c'est le sceau.
3. Essential Cooldowns : l'icône du sort conseillé a un cadre vert, celle du suivant un cadre bleu ; aucune erreur « action bloquée ».
4. Petites icônes : l'ordre annoncé correspond à ce qui devient vert ensuite.

Source du correctif des macros : github.com/markgravity/ImprovedForever/pull/47 (GetActionInfo relevé en jeu sur 19 macros : "macro", numéro du sort, "spell").
