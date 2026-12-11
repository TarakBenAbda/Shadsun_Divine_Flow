# Journal des modifications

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
