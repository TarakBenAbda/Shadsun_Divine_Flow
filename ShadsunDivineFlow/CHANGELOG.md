# Journal des modifications

## 0.7.0 – décembre 2026
- Macros : un bouton qui contient une macro s'allume de nouveau. Une macro à deux sorts s'allume pour les deux, avec « Maj » écrit dessus quand il faut tenir cette touche.
- Essential et Utility Cooldowns : mêmes couleurs que sur tes barres d'action.
- Nouvel onglet « Guidage » : choisis ce que montre l'encadré (icône, touche, nom, explication, ligne « À surveiller »), un modèle tout prêt, et sa taille.
- Prochaines étapes : 1 à 3 petites icônes à côté de la grande, soit la suite prévue avec le temps restant, soit seulement les sorts déjà prêts.
- /sdf guidage.

## 0.6.0 – décembre 2026
- Raccourcis > « Ciblage et combat » : règle ici les touches du jeu (ennemi suivant, précédent, cibler sous la souris, cible d'avant, cible de ton allié, barres de vie des ennemis, attaque auto). Bouton « Mettre les touches conseillées » : seulement sur des touches libres, rien n'est remplacé.
- Nouvel onglet « Macros » : 22 macros pour Vindicte, Protection, ciblage et soutien, avec quand les utiliser et quand les éviter. Tire l'icône jusqu'à ta barre. Une macro que tu as modifiée n'est jamais écrasée.
- Nouvel onglet « Apprendre » : parcours en 9 étapes avec exercices, comparatif des sceaux, conseils de ciblage et une fiche détaillée pour 33 sorts.
- Onglet Situations : clic sur une icône pour ouvrir la fiche du sort.
- Un Jugement, un Marteau de la justice ou un Repentir lancé sur un autre ennemi (au survol) ne compte plus comme posé sur ta cible.
- /sdf touches, /sdf macros, /sdf apprendre.

## 0.5.2 – décembre 2026
- D'après ton premier enregistrement en jeu :
- Passage en Sceau de piété pour les échos : l'add-on attend maintenant ton coup (« Attends ton prochain coup réussi ») au lieu de te renvoyer tout de suite en Autorité ; si le jeu ne montre pas la disparition des échos, il te demande ensuite de vérifier (orange).
- Sceaux relancés : plus de « recharge inconnue » (un sceau n'a pas de recharge propre).
- Marteau de courroux : vert quand le jeu dit lui-même qu'il est utilisable, même si la vie de la cible est cachée.
- Enregistreur : texte complet des alertes.

## 0.5.1 – décembre 2026
- Moins d'orange en combat : une recharge que l'add-on a vue en jeu (durée apprise) et un lancement confirmé suffisent pour un conseil vert. Avant, presque tout passait en orange dès que le jeu cachait les recharges en combat.
- Utilisabilité cachée en combat : ne rend plus le conseil orange, sauf pour Marteau de courroux quand la vie de la cible est cachée, ou quand ton mana est inconnu ou très bas.
- Rappel des couleurs : vert = à lancer maintenant ; bleu = la suite (seulement si elle est vérifiable) ; orange = à vérifier par toi ; rouge = alerte.

## 0.5.0 – décembre 2026
- Couleurs de tes touches corrigées : le bleu (« Ensuite ») ne s'allume plus sur un sort inutilisable (par exemple Marteau de courroux quand la cible est au-dessus de 20 %), et seulement pour une suite que l'add-on peut vérifier. Vert = sort à lancer maintenant, vérifié ; orange = à vérifier par toi ; bleu = la suite ; rouge = alerte.
- Moteur de combat revu (versions candidates rc.1 à rc.4) : portée, recharges, mana et talents vérifiés ; ce qui est caché par le jeu n'est plus jamais affirmé (orange avec la raison) ; « Ensuite » anticipe l'effet du premier sort ; enchaînements (ouverture au Croisé, Marteau de la justice puis Jugement, Jugement rapide…).
- Courroux descellé : aucun écho inventé ; retour en Autorité quand l'écho disparaît, ou vérification demandée.
- Protection : menace du jeu quand elle est lisible, pas de Jugement qui provoquerait la cible d'un autre tank, Bouclier sacré d'abord quand tu encaisses, défensifs sans doublon, Longanimité suivie.
- Imposition des mains et Éclair lumineux de la barre Urgence toujours sur toi ; Épuration sur toi (Maj + clic pour l'allié ciblé).
- Enregistreur de combat : /sdf record start | stop | export | clear | status (onglet Diagnostic). Envoie-moi l'export si un conseil te semble faux.
- Guide : talents conseillés, quand changer de situation, sorts manquants, limites de l'add-on.
- Réglages gardés (position, taille, touches, préférences).

## 0.5.0-rc.4 – décembre 2026 (version candidate, à valider en jeu)
- Un sort dont l'identité n'est pas sûre ne compte plus que pour sa recharge estimée : il ne pose plus de sceau, de debuff, de défensif ni de Longanimité, et ne fait pas avancer un enchaînement. L'enregistreur l'écrit « identité incertaine ».
- Protection : plus de Jugement quand un autre tank a la cible et que ton sceau est illisible.
- Enchaînements : délai vérifié à chaque lancement ; objectif vérifié seulement sur la même cible, peu après la fin, sinon « non vérifiable ».

## 0.5.0-rc.3 – décembre 2026 (version candidate, à valider en jeu)
- Sceaux : quand le jeu cache tes buffs, l'add-on ne dit plus « Plus de sceau actif » ; il te demande de vérifier ton sceau (orange), ou indique « Sceau probablement expiré » quand sa durée estimée est passée.
- Lancements : plusieurs tentatives suivies à la fois, avec leur identifiant de lancement ; une association incertaine n'est jamais présentée comme sûre.
- Un effet démenti par une lecture fiable (Longanimité, défensif, sceau, Fureur vertueuse) ne réapparaît plus quand la lecture se perd.
- Tank pack : Colère divine en orange quand tu encaisses (incantation non vérifiée sous les coups) ; Bouclier sacré jamais renouvelé tant qu'il est vu actif.
- Courroux descellé : un ancien identifiant appris ne prouve plus le talent ; « talent non vérifiable » en orange.
- Enchaînements : démarrés seulement dans leur situation, vérifiés à chaque lancement ; l'enregistreur distingue enchaînement terminé et objectif atteint.
- Touches de tes barres du jeu : Imposition des mains, Éclair lumineux (Urgence) et Épuration gardent la touche Divine Flow, et une alerte prévient quand une cible amie est sélectionnée.

## 0.5.0-rc.2 – décembre 2026 (version candidate, à valider en jeu)
- Enchaînements : liés à leur situation, interrompus si le sceau, la cible ou la menace change ; ils ne contournent plus jamais les conditions des règles.
- Protection : plus de Jugement sous Sceau de fureur quand un autre tank a la cible (il provoquerait). En Tank pack, Bouclier sacré d'abord quand tu encaisses ; Consécration en orange si ta cible est loin (d'autres ennemis peuvent t'entourer). Bouclier divin en groupe : à décider (orange).
- Courroux descellé : talent exigé pour tout conseil sur les échos ; la disparition de l'écho est qualifiée (consommation confirmée, probable, ou expiration), sans jamais affirmer qu'un coup a touché.
- Recharges ou utilisabilité illisibles : le conseil n'est jamais présenté comme vérifié.
- Ce qui est lu dans le jeu l'emporte sur ce que l'add-on a supposé (debuffs de Jugement, étourdissements, Longanimité, défensifs).
- Alertes au centre : les urgences passent en premier ; une alerte répétée laisse la place aux autres.
- Recharges apprises gardées pour chaque spécialisation (double spécialisation).
- Enregistreur : vie et mana, menace, cible, raisons, alertes qui apparaissent et disparaissent, rejets ; il continue barre masquée.

## 0.5.0-rc.1 – décembre 2026 (version candidate, à valider en jeu)
- Moteur de combat revu : chaque conseil vérifie la portée, la recharge, le mana, le talent et l'état de la cible. Ce qui ne peut pas être vérifié n'est plus affirmé : le conseil passe en orange avec la raison (« portée inconnue », « recharge estimée », « vie inconnue »…). Le survol du bouton conseillé montre son objectif et les sorts écartés.
- Couleurs : vert = conseillé et vérifié ; orange = à vérifier par toi ou étape à surveiller ; bleu = ensuite ; rouge = alerte ; gris = attente ou information indisponible.
- Vie et mana cachés par le jeu : plus jamais remplacés par 100 %. La barre Urgence n'affiche plus « Aucune urgence » quand ta vie est inconnue, et dit « Aucun défensif disponible » quand tout est en recharge.
- Recharges : valeurs de secours corrigées pour Forever (Frappe sacrée 12 s, Horion sacré 10 s, Imposition des mains 20 min) ; Jugement rapide sans valeur inventée ; les recharges apprises sont effacées quand tes sorts ou tes talents changent.
- Lancements suivis quelle que soit leur origine (barre Divine Flow, barres du jeu, macros) ; une tentative ratée n'est plus comptée.
- « Ensuite » anticipe l'effet du premier sort (exemple : Croisé → Jugement → Autorité) et des enchaînements (Marteau de la justice puis Jugement, Jugement rapide puis Jugement…) guident l'étape suivante.
- Courroux descellé : aucun écho n'est plus compté à chaque mise à jour du buff ; le retour en Autorité attend la disparition de l'écho (« Attends ton prochain coup réussi »), ou te demande de vérifier toi-même si le jeu ne la montre pas.
- Sans Sceau d'autorité (avant le talent) : Sceau de piété conseillé. Sans Sceau de fureur : Sceau de piété en Protection.
- Reprise d'aggro : API de menace du jeu quand elle est lisible ; un autre tank qui a la cible n'est pas repris ; provocation en orange quand la menace est illisible.
- Imposition des mains et Éclair lumineux de la barre Urgence : toujours sur toi. Épuration : sur toi, Maj + clic pour l'allié ciblé.
- Longanimité suivie depuis tes lancements quand elle n'est pas lisible ; pas de deuxième défensif tant qu'un défensif est actif.
- Nouvel enregistreur de combat : /sdf record start | stop | export | clear | status, et onglet Diagnostic (liste « Rapport »).
- Guide : pour chaque situation, talents conseillés, quand changer de situation, quoi faire si un sort manque, ce que l'add-on ne peut pas voir.
- Réglages : migration automatique, rien n'est perdu (position, taille, touches, préférences, données apprises).
## 0.4.7 – décembre 2026
- Corrigé : l'expiration du Sceau d'autorité passait inaperçue en combat. Quand le jeu ne donnait pas l'heure de fin du sceau, l'add-on le croyait permanent. Il prend maintenant la durée apprise (30 s) : à l'expiration, « Maintenant : Sceau d'autorité » revient.
- Nouveau message « Plus de sceau actif : remets [icône] Sceau d'autorité » (aussi au centre de l'écran si les alertes sont activées), et « [icône] Sceau d'autorité se termine : remets-le » dans les 3 dernières secondes. En Protection, même chose avec le Sceau de fureur.
- L'alerte du centre de l'écran se déplace : ouvre la fenêtre des réglages, elle s'affiche avec « tire pour déplacer ». « Replacer » la remet à sa place. Une seule alerte à la fois (la plus importante), et elle s'affiche aussi quand la barre est masquée.
- Nouveau (onglet Raccourcis) : « Touches des boutons : Personnalisées / Les mêmes que mes barres du jeu ». Dans le second cas, chaque bouton et la grande icône affichent la touche de ton bouton de barre qui contient le même sort ; tu appuies sur ta touche habituelle.
- Onglet Général : « Replacer la barre » tout en bas de la colonne de droite.

## 0.4.6 – décembre 2026
- Nouveau : « Guidage au centre de l'écran » (onglet Général, désactivé par défaut). Grande icône du sort à lancer avec sa touche en grand, nom du sort, raison, et l'étape à surveiller avec ses icônes, au milieu de l'écran. Visible en combat ou avec une cible ennemie, aussi quand la barre est masquée. Il laisse passer les clics ; pour le déplacer, garde la fenêtre des réglages ouverte et tire-le. « Replacer » le remet à sa place.

## 0.4.5 – décembre 2026
- Couleurs sur tes barres du jeu même quand la barre Divine Flow est masquée : le guidage continue de tourner pour elles tant que l'option est cochée. Décochée et barre masquée, l'add-on ne calcule plus rien.
- Onglet Général : « Replacer la barre » passe en fin de colonne, après les cases à cocher.

## 0.4.4 – décembre 2026
- Nouveau : les mêmes couleurs sur tes propres barres d'action (vert = conseillé, bleu = suivant, orange = à surveiller, rouge = bénédiction, aura ou Épuration qui manque), là où tu as placé les mêmes sorts. Barres de Blizzard, Bartender4, Dominos et ElvUI. Un cadre coloré est posé par-dessus le bouton sans y toucher. Option « Couleurs aussi sur mes barres du jeu » (onglet Général).
- Nouveau : affichage de la barre « Toujours » ou « Seulement en combat » (onglet Général). En combat seulement, c'est le jeu lui-même qui la fait apparaître au début du combat.
- Nouveau : raccourci « Afficher / masquer la barre » (onglet Raccourcis), qui marche aussi en combat.
- Nouveau : bouton « Replacer » à côté de X sur la barre : position et taille par défaut.
- Grande icône « Maintenant » : la touche du bouton conseillé s'affiche en grand, au centre, en doré cerné de noir. Le bouton Piété « À surveiller » affiche aussi sa touche.
- Guide : les six sections de la situation sont ouvertes par défaut (dont « Erreurs fréquentes » et « Pour jouer sans l'add-on », propres à chaque situation) ; les sections communes viennent sous le titre « Bases communes à toutes les situations », repliées. Les échos ne s'affichent qu'en Vindicte ; nouvelle section « La menace en Protection ».

## 0.4.3 – décembre 2026
- Corrigé : en combat, la ligne des échos et l'alerte Épuration n'apparaissaient qu'après le combat.
  - Échos : un nombre lu avant le combat était repris tel quel alors qu'il est périmé dès le premier coup. En combat, seul un compte tenu pendant le combat vaut ; sinon la ligne s'affiche.
  - Débuffs : en combat, le jeu refuse les lectures habituelles. Nouvelle méthode : chaque aura qui apparaît sur toi est suivie par son numéro, et le jeu dit pour chacune si tu peux la retirer. Un « oui » de n'importe quelle méthode l'emporte.
- Nouveau : l'étape à surveiller s'affiche en 3e ligne, en orange et à la taille de « Maintenant » : « À 3 échos : appuie sur [icône] Sceau de piété (touche) ». À sa gauche, un bouton Sceau de piété cliquable (vif et encadré en orange quand il faut regarder les échos, estompé sinon). Il est permis en combat car son sort ne change jamais. « Ensuite » passe alors en 4e ligne.
- Après Piété : « Un coup sous Piété, puis [icône] Sceau d'autorité (touche) ».
- Retiré de la barre : les boutons « - », « + », « 100 % » (la taille se change librement par le coin) ; ils restent dans la fenêtre des réglages. La barre utilitaire a toute la largeur.
- Déplacement de la barre plus stable : le jeu n'enregistre plus sa propre position en plus de celle de l'add-on (les deux se contredisaient au rechargement), un redimensionnement resté actif est arrêté avant de déplacer, et la position est gardée par le coin haut-gauche.
- /sdf diag : méthodes de détection des débuffs et leur réponse.

## 0.4.2 – décembre 2026
- Le texte sous les boutons (Maintenant, raison, Ensuite, À surveiller) suit maintenant la taille de la barre : sa police grandit et rapetisse avec les boutons au lieu d'être coupée.
- Grande icône « Maintenant » : affiche la touche du bouton conseillé (la même que sur la barre). Elle ne peut pas lancer le sort elle-même : le jeu interdit à un add-on de changer en combat le sort d'un bouton.
- En-tête : bouton Réglages à gauche du titre « Divine Flow », un peu plus grand, avec l'icône du marteau zoomée (plus lisible).
- Débuff que tu peux retirer : l'alerte Épuration s'affiche aussi au centre de l'écran (une fois toutes les 6 secondes au plus), en plus du bouton rouge et du message.

## 0.4.1 – décembre 2026
- Corrigé : la ligne « À surveiller : à 3 Écho d'autorité » n'apparaissait jamais en combat. Le jeu répond « aucun écho » à la recherche par identifiant même quand 3 échos sont à l'écran ; l'add-on prenait cette réponse pour « 0 écho ». En combat, seule une instance d'écho réellement retrouvée compte maintenant ; sinon le nombre est inconnu et la ligne s'affiche.
- Corrigé : carrés devant les titres du guide (la police du jeu n'a pas les caractères « ▼ ▶ ») ; remplacés par la flèche dorée des listes déroulantes.
- Corrigé : chiffres superposés sur les boutons en recharge (« 125 », « 563 ») : le compte à rebours intégré du jeu s'affichait par-dessus le gros minuteur ; il est masqué.

## 0.4.0 – décembre 2026
- Nouveau : guide complet dans l'onglet « Situations ». Pour chaque situation : quand la choisir, l'idée, le déroulé sort par sort avec pourquoi il est à cette place, ce qu'il faut surveiller soi-même, les erreurs fréquentes et le rythme à retenir pour jouer sans l'add-on. Plus une partie commune : sceaux et Jugement dans Forever, Courroux descellé et les échos, bénédictions, auras et Épuration, lecture de l'écran.
  - Vraies icônes des sorts ; au survol, l'info-bulle du jeu (texte exact, langue du client).
  - Sections qui s'ouvrent et se ferment d'un clic ; zone qui défile à la molette, avec un repère de position.
  - Sorts absents de ton grimoire grisés et signalés automatiquement (talent, niveau, ou autre spécialisation en double spécialisation).
- Nouveau : ligne « À surveiller » sous les boutons quand le jeu cache le nombre d'échos en combat : « à 3 [icône] Écho d'autorité, passe en [icône] Sceau de piété (touche) », et bouton du Sceau de piété encadré en orange. Affichée seulement avec le talent Courroux descellé.
- Après un passage en Sceau de piété : l'add-on attend la durée d'un coup de ton arme (« un coup sous Piété, puis remets l'Autorité », bouton Autorité en orange) avant de conseiller le Sceau d'autorité.
- Retiré : l'Aura de sainteté (supprimée du jeu dans Forever) ; l'Aura de dévotion la remplace dans la barre utilitaire de Vindicte.
- Nouveau : Colère divine conseillée en « Plusieurs ennemis » contre des morts-vivants ou des démons (le bouton était sur la barre mais jamais conseillé).

## 0.3.12 – décembre 2026
- Corrigé : « passe en Sceau de piété » conseillé avant 3 charges. Quand le jeu refuse de lister tes buffs en combat, la 0.3.10 prenait la première aura apparue sous Autorité pour l'écho ; un débuff ou un effet d'arme faussait le compte. Cette estimation est retirée : sans compte sûr, aucun échange n'est conseillé et le rappel « à 3, passe en Piété » s'affiche.
- Nouveau : Épuration signalée (bouton en rouge dans la barre utilitaire et message en tête) quand un débuff que tu peux retirer est sur toi (poison, maladie, magie). L'add-on utilise le filtre du jeu qui ne garde que les débuffs retirables par toi, avec trois méthodes de lecture si le jeu en refuse une en combat.
- /sdf diag : ligne « Débuff à retirer (Épuration) ».

## 0.3.11 – décembre 2026
- Corrigé : erreur au chargement « Attempt to register unknown event LEARNED_SPELL_IN_TAB » (événement absent de WoW Forever, désormais ignoré).
- /sdf diag : nombre d'événements d'aura reçus en combat (ajoutées, mises à jour, retirées, illisibles), écho trouvé ou estimé, et trace des charges d'écho pendant les combats, pour vérifier le compteur après coup.

## 0.3.10 – décembre 2026
- Corrigé : « Remets le Sceau d'autorité » en combat alors que le sceau était actif. En combat, le jeu refuse parfois de lister tes buffs (erreur au lieu de valeurs cachées) ; l'add-on prenait la liste vide pour « plus de sceau ». Il garde maintenant le sceau suivi d'après tes lancements.
- Échos d'autorité quand le jeu refuse aussi de les identifier : une nouvelle aura apparue sous Sceau d'autorité sans sort lancé juste avant est comptée comme l'écho (marquée « estimée » dans /sdf diag).
- Nom lisible mais nombre caché : plus de « 1 charge » inventé.
- /sdf diag : « Dernier relevé en combat » (auras lues, refus du jeu) pour vérifier ce que l'add-on voit pendant un combat.

## 0.3.9 – décembre 2026
- Corrigé : erreur répétée « isFullUpdate (a secret boolean value) » à chaque changement de buff en combat. Le jeu cache aussi ce champ ; il est maintenant lu prudemment. Le compteur de charges de Courroux descellé fonctionne enfin en combat.
- Retiré : le test du journal de combat. Sur WoW Forever, le jeu le bloque (fenêtre « has been blocked from an action only available to the Blizzard UI » à l'ouverture) et n'envoie aucun événement. La fenêtre n'apparaît plus.
- /sdf diag : indique aussi si le nombre de charges est caché en combat.

## 0.3.8 – décembre 2026
- Charges de Courroux descellé (échos d'autorité) comptées en combat, alors que le jeu cache leur nombre :
  - l'écho est retrouvé par son identifiant, appris hors combat la première fois que tu l'as ;
  - chaque nouvelle charge signalée par le jeu compte pour une (3 au plus), et le compteur repart à zéro quand l'écho est consommé ou expire (15 s) ;
  - à 3 charges, « passe en Sceau de piété » est de nouveau conseillé en combat.
- Bouton Sceau de piété : nombre de charges en bas à gauche, et halo vert à 3 charges. Si l'add-on ne peut pas compter, c'est le jeu qui affiche ce chiffre et ce halo à partir du nombre caché.
- Test du journal de combat : l'add-on vérifie s'il peut le lire sur ce client et s'en sert pour compter les charges si c'est le cas. Si le jeu bloque l'accès, le test se désactive pour ce personnage (le message du jeu n'apparaît qu'une fois). Résultat visible dans /sdf diag.
- /sdf diag : charges suivies et leur source, état du journal de combat.

## 0.3.7 – décembre 2026
- Corrigé : en combat, le jeu cache le nom, les charges et la durée de tes buffs ainsi que les recharges de tes sorts. L'add-on ne voyait plus ton sceau (« Remets le Sceau d'autorité » alors qu'il était actif) et croyait tous les sorts prêts. Il suit maintenant l'état autrement :
  - chaque buff lu hors combat reste reconnu en combat grâce à son numéro, que le jeu ne cache pas ;
  - les sorts que tu lances (identifiant visible en combat, sinon le bouton de la barre cliqué) : sceau actif et sa durée (le Jugement ne consomme plus le sceau dans Forever), recharges, Croisé ou Sagesse jugés, étourdissements ;
  - les recharges et durées lues hors combat sont mémorisées par personnage, avec la recharge de base du jeu en secours.
- Sceau à moins de 3 s de la fin : conseillé à nouveau.
- Charges de Courroux descellé cachées en combat : l'échange vers Piété n'est plus conseillé au hasard ; un rappel s'affiche (« à 3, passe en Piété »).
- /sdf diag : valeurs cachées constatées, sceau suivi, derniers sorts suivis, recharges apprises.

## 0.3.6 – décembre 2026
- Minuteurs : les minutes s'affichent sans « m » (« 13 » au lieu de « 13m »), comme les autres minuteurs du jeu ; « h » reste pour les heures.

## 0.3.5 – décembre 2026
- Minuteurs plus visibles : un gros chiffre blanc cerné de noir au centre de l'icône (recharge en priorité, sinon durée restante du sceau, de la bénédiction ou de l'aura), taille proportionnelle au bouton, et une jauge orangée sous le bouton qui se vide avec la durée de l'effet.

## 0.3.4 – décembre 2026
- Corrigé : sans cible, les bénédictions partaient sur l'allié le plus proche (cible « douce » du jeu) au lieu de toi. Les sorts d'aide (bénédictions, Bénédiction de protection, de liberté, Épuration, Imposition des mains, Éclair lumineux) vont maintenant sur ta cible amicale si tu en as une, sinon sur toi. Les auras, sceaux et attaques ne changent pas.

## 0.3.3 – décembre 2026
- Minuteurs sur les boutons : recharge restante au centre (dixièmes sous 10 s), durée restante de l'effet actif en bas (sceau, bénédiction, aura, Fureur vertueuse, Bouclier sacré, Rempart de templier…) avec une jauge dorée qui se vide.
- Réglage « Minuteurs sur les boutons » (Réglages > Général), activé par défaut ; minuteurs masqués sur les boutons trop petits.

## 0.3.2 – décembre 2026
- Bouton Fermer en haut à droite de la barre (pour la rouvrir : /sdf ou le bouton de la minicarte).
- Bandeau du haut réservé au déplacement (titre « Divine Flow ») ; le bouton Réglages y est déplacé.
- La barre se réduit beaucoup plus (jusqu'à 120 × 44) : marges et écarts réduits, puis la spécialisation, la liste des situations, les flèches, les textes et la barre utilitaire se masquent quand la place manque ; les 8 boutons restent toujours visibles.

## 0.3.1 – décembre 2026
- Corrigé : « Erreur interne : Engine.lua:26 » en jeu, guidage bloqué. Le client renvoie des valeurs secrètes (vie, certaines auras) sur lesquelles aucun calcul n'est permis. Toutes les valeurs lues dans le jeu sont maintenant contrôlées : une valeur secrète est ignorée au lieu de bloquer le guidage.
- Vie de la cible cachée : le Marteau de courroux est conseillé seulement quand le jeu le rend utilisable (cible sous 20 %).
- Barre Urgence : message si ta propre vie est cachée par le jeu.

## 0.3.0 – décembre 2026
- Corrigé : le guidage ne s'affichait pas en jeu (aucun bouton en surbrillance, lignes de texte vides). L'effacement des recharges utilisait une fonction absente du client ; chaque bouton est maintenant traité à part, et une erreur éventuelle s'affiche sur la barre (à envoyer avec /sdf diag).
- Redimensionnement libre : tirer le coin en bas à droite (hors combat, barre déverrouillée). Boutons, listes, textes et barre utilitaire s'adaptent à la taille ; taille mémorisée. « Replacer la barre » rétablit aussi la taille d'origine.
- Transparence réglable dans Réglages > Général > Apparence : fond de la barre (0 à 100 %) et barre entière (20 à 100 %).
- Guidage plus visible : grande icône du sort conseillé à côté de « Maintenant ».
- Barre utilitaire : une seule bénédiction et une seule aura recommandées (Vindicte : Puissance, ou Sagesse si le mana manque ; aura de sainteté si apprise. Protection : Rois, aura de vindicte). Info-bulle de chaque bouton : à quoi il sert, s'il est recommandé, et rappel « une seule de tes bénédictions à la fois sur une même cible ».
- Nouveau logo et nouvelle icône, plus lisibles (Aurelia en armure rouge, noir et or ; marteau à deux mains).

## 0.2.2 – décembre 2026
- Nouveau logo (Aurelia en paladine, bouclier et marteau, violet et or) : icône du bouton de minicarte, du bouton Réglages de la barre et de la liste des add-ons, grand médaillon en haut à gauche de la fenêtre (comme les autres add-ons Shadsun), logo dans Échap > Options > AddOns.
- Installation et mise à jour possibles depuis l'application Shadsun Gold Lens (page Divine Flow).

## 0.2.1 – décembre 2026
- Corrigé : la barre restait vide (situation « 0 », aucun bouton) et « < » / « > » provoquaient une erreur Lua. Le client Forever n'a pas la méthode SetFrameRef : la construction de la barre s'arrêtait. Références de cadre posées par la fonction de Blizzard SecureHandlerSetFrameRef ; « < » et « > » utilisent directement la barre (leur parent).
- La spécialisation enregistrée par le brouillon 0.1.0 (Protection par défaut) n'est plus reprise : retour en automatique selon les talents.
- La liste des situations n'affiche plus « 0 » quand aucune page n'est encore choisie.

## 0.2.0 – décembre 2026
- Refonte complète du brouillon 0.1.0 (aide-mémoire statique) en barre de combat qui s'ajoute aux barres d'action du jeu, sans les remplacer.
- 8 situations : Vindicte (Élite / boss, Solo / leveling, Plusieurs ennemis, Contrôle) et Protection (Tank mono-cible, Tank pack, Reprendre l'aggro, Urgence), d'après les guides Wowhead WoW Forever 1.60.1.
- Boutons cliquables et bindables (Échap > Raccourcis > AddOns, ou onglet Raccourcis de la fenêtre) : 8 boutons de situation, 8 boutons utilitaires, situation précédente / suivante. Les touches marchent en combat.
- Situation choisie par liste déroulante hors combat ; en combat par « < » et « > » ou leurs touches (gestionnaire sécurisé du jeu).
- Guidage en direct : bouton conseillé en vert, suivant en bleu, raison du conseil, recharges, portée et manque de mana sur les boutons ; alertes au centre de l'écran (3 échos de Courroux descellé, Fureur vertueuse absente, vie basse, cible sur un allié).
- Barre utilitaire : bénédictions, auras, Épuration, Bénédiction de protection, Imposition des mains ; repère rouge quand une aura, une bénédiction ou la Fureur vertueuse manque.
- Spécialisation automatique selon les talents, ou choisie à la main.
- Fenêtre de réglages au style Shadsun : onglets Général, Raccourcis, Situations (priorités de chaque situation) et Diagnostic ; boutons Taille - / + / 100 % ; bouton de minicarte ; entrée dans Échap > Options > AddOns ; français et anglais.
- Les sorts non appris n'apparaissent pas sur les barres ; le rapport de diagnostic liste ce qui est reconnu dans le grimoire.
