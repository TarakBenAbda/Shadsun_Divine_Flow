# Shadsun Divine Flow 0.7.0

Barre de combat pour paladin Protection et Vindicte (WoW Forever 1.60.1, interface 16001). Elle s'ajoute à tes barres d'action sans les remplacer.

## Installation
1. Fermer WoW.
2. Extraire le zip dans `World of Warcraft\_forever_\Interface\AddOns\` : le dossier `ShadsunDivineFlow` doit contenir `ShadsunDivineFlow.toc` directement.
3. Lancer le jeu, activer « Shadsun Divine Flow » dans la liste des add-ons, se connecter avec un paladin.
4. Mise à jour : remplacer le dossier, puis `/reload`.

## Utilisation
- Liste de gauche : spécialisation (Auto selon les talents, Vindicte ou Protection). Liste suivante : situation (hors combat).
- En combat : « < » et « > » (ou leurs touches) changent de situation.
- Bouton vert = sort conseillé, bordure bleue = suivant, bordure orange = étape à surveiller. Les lignes sous les boutons donnent le sort, la raison, le suivant, puis « À surveiller » (ce que le jeu cache en combat, comme les échos) ou un message.
- Onglet « Situations » de la fenêtre (`/sdf config`) : guide complet de chaque situation (quand la choisir, l'idée, chaque sort et pourquoi, à surveiller, erreurs fréquentes, rythme à retenir). Survole une icône pour l'info-bulle du sort ; clic sur un titre pour ouvrir ou fermer une section ; molette pour faire défiler. Les sorts absents de ton grimoire (autre spécialisation, talent ou niveau) sont grisés.
- Rangée du bas : barre utilitaire ; bordure rouge = aura, bénédiction ou Fureur vertueuse absente.
- Barre déplaçable en la tirant (hors combat, si elle n'est pas verrouillée).

## Raccourcis
Onglet « Raccourcis », vue « Ciblage et combat » : touches du jeu (ennemi suivant, cibler sous la souris…). Vue « Barre Divine Flow » (bouton « Changer », puis la touche) ou Échap > Raccourcis > AddOns. Bouton 1 à 8 : le sort change avec la situation affichée.

## Guidage
Onglet « Guidage » : contenu et taille de l'encadré au centre de l'écran, prochaines étapes, couleurs sur tes barres et sur Essential Cooldowns.

## Macros et apprentissage
Onglet « Macros » : tire une icône jusqu'à ta barre (hors combat) ; la macro est créée à ce moment-là. Onglet « Apprendre » : parcours par étapes, comparatif des sceaux, ciblage et fiches de sorts.

## Commandes
`/sdf` (afficher / masquer), `/sdf config`, `/sdf guidage | touches | macros | apprendre`, `/sdf ret | prot | auto`, `/sdf lock`, `/sdf reset`, `/sdf diag`, `/sdf record start|stop|export|clear|status`, `/sdf minimap on|off`, `/sdf lang auto|fr|en`.

## Limites voulues par le jeu
L'add-on conseille, il ne lance rien tout seul. Le contenu des boutons ne change pas en combat, sauf la situation affichée, et seulement par ton action (« < », « > » ou leurs touches).

Créé par Shadsun – code : Tarak Ben Abda – licence GPL v3.
