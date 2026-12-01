# Analyse du jeu : ce qui va marcher, ce qui est moins bien

Analyse faite le 1er décembre 2026, avant le chantier 11 (qualité haute / basse). Elle part du cahier
des charges (`PROMPT.md`), de `docs/conseils-youtube.md` et des réglages, **sans avoir joué**. Le code
ne contient alors aucun son, aucune récompense quotidienne et aucun badge.

## En bref

L'idée est bonne. Elle reprend des mécaniques que les enfants connaissent déjà (graines rares, œufs,
animaux, rebirth, gains hors ligne) et ajoute quelque chose de rare sur Roblox : marcher sur sa
propre petite planète. Les plus gros risques : **trop de systèmes pour des 8-14 ans**, **un jeu
surtout solo**, **peu de raisons de revenir chaque jour**, **aucun son**, **le téléphone jamais
mesuré**.

## Ce qui va bien marcher

1. **Une idée comprise tout de suite.** « Construis ta planète » se lit en une seconde. Une petite
   planète dans l'espace avec un personnage dessus fait une très bonne miniature, et la marche sur la
   sphère surprend dès les premières secondes.
2. **Un genre que Roblox aime en ce moment.** Planter, faire pousser, ouvrir des œufs et tirer des
   raretés : la formule des gros succès récents (Grow a Garden), avec un autre thème.
3. **On voit ce qu'on a construit.** Barre de pourcentage, planète qui se remplit, arbres qui
   grossissent aux niveaux 10, 25, 50 et 100, blocs du Nexus de plus en plus beaux, observatoire avec
   les vraies planètes dans le ciel. Les joueurs reviennent pour ce qu'ils ont construit.
4. **Un début soigné.** Premier achat en moins de 3 minutes, créature dorée garantie dans la
   première minute, premier œuf au moins Rare, Terre en 10 à 15 minutes.
5. **Beaucoup de contenu.** Dix planètes (environ 2 h 30 pour la première partie), puis le Nexus sans
   fin, 22 cases dans l'arbre de rebirth, les reliques et les améliorations du marchand.
6. **Un moment qui réunit le serveur.** La pluie de comètes toutes les 5 à 10 minutes rassemble les
   joueurs sur l'île. Le bonus d'amis et les classements complètent bien.
7. **Une boutique honnête.** Finissable sans payer, pass de confort, règles sur l'aléatoire
   respectées. Important pour un jeu destiné aux enfants.
8. **Une base technique solide.** Serveur qui décide de tout, sauvegarde verrouillée par session,
   213 tests, joueur automatique qui vérifie le rythme.

## Ce qui est moins bien pour un jeu Roblox

Du plus important au moins important.

1. **Trop de systèmes pour 8-14 ans.** Environ 7 « monnaies » visibles (feuilles, blocs, pièces,
   XP et points de compétence, Poussière d'étoile, cristaux, points de rebirth) et **quatre systèmes de
   bonus permanents** qui se recoupent (compétences, reliques, marchand des planètes, arbre de
   rebirth). C'est l'erreur décrite par Tizzy : trop de fonctions, but compris trop tard.
   - Proposition : ne montrer un système qu'au moment où il devient utile (le marchand au premier
     décollage, l'arbre de rebirth au premier rebirth…).
2. **Des bonus trop petits pour être ressentis.** « +5 % de pose », « +4 % de portée » : un enfant ne
   le remarque pas. Les jeux incrémentaux plaisent par les gros chiffres qui grossissent vite (×2,
   1 K, 1 M…), alors que les prix des œufs restent fixes (de 150 à 90 000) tout le jeu.
   - Proposition : moins d'améliorations, mais plus fortes ; des chiffres qui deviennent énormes, en
     affichage abrégé.
3. **Aucun son.** Sans « pop » à la pose d'une tuile, sans petit son de capture ni fanfare à 100 %,
   le jeu paraîtra mou. La bibliothèque de sons gratuite de Roblox suffit.
   - Proposition : l'ajouter à l'étape « graphismes ».
4. **Le geste principal est faible.** Ramasser, déposer au composteur, s'approcher des cases vides :
   tout devient automatique (aimant, animaux, « Poser auto », « Planter tout »). Le geste vraiment
   amusant, c'est **attraper les créatures**. Plus le jeu avance, plus le joueur regarde au lieu
   d'agir.
   - Proposition : mettre les créatures au centre (plus de variété, petits combos, chasse à la rare).
5. **Un jeu surtout solo.** Chacun sur sa planète, visites en lecture seule, pas d'échanges. Dans
   Grow a Garden, on voit en permanence le jardin des autres. L'algorithme de Roblox récompense le
   jeu entre amis.
   - Propositions, sans échanges (risqués pour cet âge) : aider un ami à attraper ses créatures
     (chacun gagne quelque chose) ; son meilleur animal qui suit sur l'île ; les planètes des autres
     bien visibles autour de l'île, avec leur pourcentage.
6. **Pas de raison de revenir demain.** Ni récompense quotidienne, ni série de connexions, ni quêtes
   du jour, ni badges, ni réassort limité. Les gains hors ligne et la pousse des arbres aident, mais la
   rétention à 1 et 7 jours est ce que Roblox mesure en premier.
   - Proposition : au minimum, un cadeau quotidien avec une série de connexions et quelques badges.
7. **Le téléphone jamais mesuré.** 8 planètes de 2 000 tuiles, Nexus de près de 3 000 tuiles,
   environ 14 000 pièces à l'observatoire : risque de lenteur, voire de plantage, sur un téléphone
   modeste. C'est le chantier 11, et **le plus gros risque technique**.
8. **Un vocabulaire qui embrouille.** « Décollage » et « Rebirth », cristaux et points de rebirth,
   deux couches de remise à zéro : flou pour un enfant de 9 ans.
   - Proposition : un seul mot visible par idée ; cristaux supprimés ou cachés.
9. **« Incremental » dans le titre.** Les enfants ne connaissent pas ce mot.
   - Proposition : « Build a Planet » tout court, dans la mode des « Build a… ».
10. **Une collection un peu courte.** 18 animaux, 3 étoiles au plus. Un carnet de collection
    (animaux, arbres, créatures rares) avec une récompense par page remplie donnerait un objectif
    simple.
11. **Jamais essayé en vrai** : serveur plein, sauvegarde réelle, anglais, manette, et surtout **de
    vrais enfants** qui découvrent le jeu sans aide.

## Ce que je ferais avant la sortie, dans l'ordre

1. **Chantier 11** : qualité haute et basse, vraie mesure sur téléphone.
2. **Simplifier ce qu'on voit** : déblocage progressif des systèmes, bonus plus gros et moins
   nombreux, un seul mot pour le rebirth.
3. **Graphismes et sons** ensemble, avec de belles animations aux moments forts.
4. **Revenir chaque jour** : cadeau quotidien, série de connexions, badges.
5. **Un peu plus de social** : aide entre amis, animal qui suit sur l'île, planètes des autres
   visibles depuis l'île.
6. **Faire jouer 3 ou 4 enfants sans rien leur expliquer**, puis corriger ce qui les bloque.
