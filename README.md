# Water Shield Tracker (WoW Forever)

Water Shield's charges (the shaman rune, spell 409941) on the spell's icon, for WoW Forever.

**FR** — Les charges du Bouclier d'eau (la rune de chaman, sort 409941) sur l'icône du sort, pour WoW Forever.

- **L'icône** : le nombre de charges dessus (sa taille, sa couleur et sa place sur l'icône au choix). Sans Bouclier d'eau : l'icône **en rouge**, elle **clignote**, et un rappel **« Rafraîchir ! »** s'affiche au-dessus (chacun désactivable).
- **Un clic sur l'icône relance le Bouclier d'eau** (désactivable).
- **Déverrouillée** (par défaut) : elle se **déplace** en la glissant et se **redimensionne** par la poignée de son coin bas-droit. `/ws lock` la verrouille, `/ws unlock` la déverrouille, `/ws reset` la remet à sa place.
- **Options** : `/ws`, ou Échap > Options > AddOns > Suivi du Bouclier d'eau : l'afficher, la verrouiller, taille de l'icône, échelle, taille et couleur du texte, place du texte, icône rouge, clignotement, rappel, clic pour relancer, affichage sur les autres classes.
- Seulement sur un chaman, sauf si **« Afficher aussi sur les autres classes »** est coché.
- Les réglages sont gardés dans `WaterShieldTrackerDB`, pour tout le compte.

**EN**
- **The icon**: the number of charges on it (its size, color and place on the icon as you like). No Water Shield: the icon turns **red**, **flashes**, and a **"Refresh!"** reminder shows above it (each can be turned off).
- **A click on the icon recasts Water Shield** (can be turned off).
- **Unlocked** (by default): **drag** it to move it, **resize** it by the grip on its bottom right corner. `/ws lock` locks it, `/ws unlock` unlocks it, `/ws reset` puts it back.
- **Options**: `/ws`, or Esc > Options > AddOns > Water Shield Tracker.
- Only on a shaman, unless **"Also show on non-Shaman classes"** is ticked.

## 1.0.2

- **Community fixes** (the same as Clara Combo Points', one copy running at a time): a community chat the game failed to join at the login joined again; the Guild & Communities window shows who is online in a community (the game's window never asked for its members' presence). Appear Offline on Battle.net still hides a player from the communities: the player's choice.

- **Correctifs des communautés** (les mêmes que ceux de Clara Combo Points, une seule copie tourne à la fois) : un chat de communauté que le jeu n'a pas rejoint à la connexion est rejoint à nouveau ; la fenêtre Guilde & Communautés montre qui est en ligne dans une communauté (la fenêtre du jeu ne demandait jamais la présence de ses membres). « Apparaître hors ligne » sur Battle.net cache toujours un joueur des communautés : c'est son choix.

## 1.0.1

- **No more `ADDON_ACTION_BLOCKED` errors in combat** (`WaterShieldTrackerFrame:Hide()`): the click-to-cast button is a secure button, so the icon's frame holding it is protected too, and in combat the game refuses to show, hide, move or resize it. The icon is now shown or hidden only when that changes, and what changes in combat (shown or hidden, size, scale, place) is done as soon as the fight is over. Dragging it waits for the end of the fight too.

**FR** — **Plus d'erreurs `ADDON_ACTION_BLOCKED` en combat** : le bouton qui relance le sort est un bouton sécurisé, donc le cadre de l'icône qui le contient est protégé lui aussi, et en combat le jeu refuse de l'afficher, le masquer, le déplacer ou le redimensionner. L'icône n'est plus affichée ou masquée que quand ça change, et ce qui change en combat (affichage, taille, échelle, place) se fait dès la fin du combat.

## Also in Clara Combo Points

Clara Combo Points has it built in (its **Water Shield Tracker** module, on its Combat page). With this addon enabled too, this one runs for that session, its settings are carried over to Clara at logout, then Clara turns it off for that character and the built-in one runs from the next reload (turning the module off in Clara turns this one back on).

**FR** — Clara Combo Points l'intègre (son module **Water Shield Tracker**, page Combat). Si cet addon est aussi activé, il tourne pour cette session, ses réglages passent à Clara à la déconnexion, puis Clara le désactive pour ce personnage et la version intégrée prend le relais au rechargement suivant (désactiver le module dans Clara le réactive).
