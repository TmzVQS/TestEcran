# TestEcran

Deux outils pour vérifier qu'un écran est bien réglé.

![Netteté en mouvement](docs/1-mouvement.png)
![Dégradés](docs/2-degrades.png)
![Couleurs](docs/3-couleurs.png)
![Niveaux de noir](docs/4-noirs.png)

- **`test-ecran.html`** : à ouvrir dans un navigateur. Fréquence réelle et images perdues, netteté en mouvement, noirs, blancs, gamma, dégradés, pixels morts et uniformité, couleurs. Rien à installer, aucune connexion.
- **`verifier-ecran.sh`** : sous Linux (KDE Plasma, Wayland). Vérifie la fréquence, le VRR, le HDR et le profil couleur. Avec `--corriger`, passe à la fréquence maximale et met le VRR en automatique. Demande `kscreen-doctor`, `edid-decode` et `python3`.

Réalisé pour un Samsung Odyssey OLED G5 (G50SF, 1440p, 180 Hz) : les valeurs attendues sont à adapter aux autres écrans.

Licence GPL-3.0.
