# Tournage de la vidéo promotionnelle

Vidéo d'environ 30 secondes : 7 plans courts de vrai jeu, une légende chacun, l'image de fin et
notre musique. Roblox veut du **vrai gameplay** (angles de caméra libres permis, pas d'image retouchée).

## Avant de filmer (une seule fois)

1. **Enregistreur de Windows** : Paramètres → Jeux → Captures : qualité vidéo **Élevée**, **60 images/s**,
   « Enregistrer l'audio » activé. Les vidéos vont dans `Vidéos\Captures`.
2. **Studio** : agrandir la fenêtre, fermer les panneaux (Explorateur, Propriétés, Sortie) pour que
   le jeu prenne le plus de place. Je recadre ensuite pour enlever les barres de Studio.
3. Claude met la **sauvegarde factice** (`TestMock`) : ta vraie partie n'est pas touchée.

## Pendant le tournage

- Tu dis à Claude « plan N » : il prépare la partie (pièces, planète, créature rare…).
- Tu lances l'enregistrement avec **Win + Alt + R**, tu joues **15 à 20 secondes**, puis **Win + Alt + R**
  pour arrêter. Claude ne garde que les 3 ou 4 meilleures secondes.
- Bouger la caméra doucement (clic droit maintenu). Pour une vue de cinéma sans interface :
  **Maj + P** (caméra libre : ZQSD ou WASD, E et A pour monter et descendre, Maj + P pour revenir).

## Les 7 plans

| Plan | Ce qu'on voit | Claude prépare | Toi |
| --- | --- | --- | --- |
| P1 | La petite planète au début | partie neuve | caméra libre : tourner lentement autour de la planète |
| P2 | Construire | jeu accéléré, pièces | ramasser des feuilles, composteur, poser des blocs sur les cases fantômes |
| P3 | Créatures rares | dorée puis arc-en-ciel près de toi (10 s après « prêt ») | courir l'attraper |
| P4 | Œufs et animaux | beaucoup de pièces | sur l'île, acheter x5 (R) devant les œufs, puis voir l'animal te suivre |
| P5 | Planète pleine et décollage | planète remplie à 97 % | poser les derniers blocs, 100 %, cliquer sur le décollage |
| P6 | Pluie de comètes | pluie dans 20 s | aller sur l'île, attraper les comètes |
| P7 | Le Nexus | planète 11, bien remplie, beaucoup d'arbres | caméra libre : grand tour lent autour |

## Tournage du 03/12 (fait par Claude)

Claude a tout filmé seul : enregistreur de Windows lancé par script (Win + Alt + R, Studio au
premier plan, souris dans le coin), partie préparée par les attributs `Test…`, caméra posée par
script (`Scriptable`) pour P1, P6 et P7. Vidéos de 1920 x 1020 à 30 images/s : on garde tout le
jeu (`"fit": "contain"`, fines bandes noires) au lieu de couper les côtés, sinon l'interface est
tranchée. Le décollage est coupé en deux plans (100 %, puis arrivée sur la planète suivante).
Les fenêtres (cartes, fin de planète) sont masquées pendant P5 à P7. Limite : l'interface du jeu
est en français dans les deux versions (langue de Studio).

## Après

Ranger les vidéos (ou laisser dans `Vidéos\Captures`) et dire à Claude lesquelles sont P1 à P7.
Claude règle `assets/video/montage.json` (fichiers, début, durée, recadrage) puis :

```
python assets/video/make_music.py
python -P assets/video/make_titles.py
"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b -P assets/video/make_video.py
```

Résultat : `assets/video/out/promo_en.mp4` et `promo_fr.mp4`. L'envoi se fait sur le Creator
Dashboard (Configuration → Lieux → le lieu de départ → Vidéos) : **3 envois par mois**, un refus compte.
