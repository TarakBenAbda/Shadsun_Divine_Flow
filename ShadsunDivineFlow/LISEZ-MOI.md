# Shadsun Divine Flow 0.3.12

Barre de combat pour paladin Protection et Vindicte (WoW Forever 1.60.1, interface 16001). Elle s'ajoute à tes barres d'action sans les remplacer.

## Installation
1. Fermer WoW.
2. Extraire le zip dans `World of Warcraft\_forever_\Interface\AddOns\` : le dossier `ShadsunDivineFlow` doit contenir `ShadsunDivineFlow.toc` directement.
3. Lancer le jeu, activer « Shadsun Divine Flow » dans la liste des add-ons, se connecter avec un paladin.
4. Mise à jour : remplacer le dossier, puis `/reload`.

## Utilisation
- Liste de gauche : spécialisation (Auto selon les talents, Vindicte ou Protection). Liste suivante : situation (hors combat).
- En combat : « < » et « > » (ou leurs touches) changent de situation.
- Bouton vert = sort conseillé, bordure bleue = suivant. Les lignes sous les boutons donnent le sort, la raison, le suivant et les alertes.
- Rangée du bas : barre utilitaire ; bordure rouge = aura, bénédiction ou Fureur vertueuse absente.
- Barre déplaçable en la tirant (hors combat, si elle n'est pas verrouillée).

## Raccourcis
Onglet « Raccourcis » de la fenêtre (bouton « Changer », puis la touche) ou Échap > Raccourcis > AddOns. Bouton 1 à 8 : le sort change avec la situation affichée.

## Commandes
`/sdf` (afficher / masquer), `/sdf config`, `/sdf ret | prot | auto`, `/sdf lock`, `/sdf reset`, `/sdf diag`, `/sdf minimap on|off`, `/sdf lang auto|fr|en`.

## Limites voulues par le jeu
L'add-on conseille, il ne lance rien tout seul. Le contenu des boutons ne change pas en combat, sauf la situation affichée, et seulement par ton action (« < », « > » ou leurs touches).

Créé par Shadsun – code : Tarak Ben Abda – licence GPL v3.
