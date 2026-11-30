---
name: faire-le-point
description: Mettre à jour AVANCEMENT.md en fin de session ou après une étape validée, pour pouvoir reprendre le projet plus tard (avec le skill reprendre). À utiliser quand l'utilisateur dit « on s'arrête », « fais le point », « sauvegarde l'avancement », ou tape /faire-le-point.
---

# Faire le point

But : qu'une prochaine session (sur n'importe quel ordinateur) sache tout ce qu'il faut en lisant
seulement `AVANCEMENT.md`.

## 1. Rassembler ce qui a changé

- Ce qui a été fait, décidé ou laissé ouvert pendant cette session (d'après la conversation).
- `git status -sb` et `git log --oneline main..HEAD` pour les commits de la branche.
- Ne pas relire le code.

## 2. Mettre à jour `AVANCEMENT.md`

Garder ses sections et **moins de 60 lignes** :

- **Dernière mise à jour** : la date du jour.
- **Où on en est** : l'état réel, avec la branche en cours si elle n'est pas fusionnée, et le dernier
  résultat des tests (nombre réussis, date).
- **Prochaine étape** : une action précise, et qui la fait (l'utilisateur ou Claude).
- **Problèmes ouverts** : ajouter les nouveaux, retirer ceux qui sont réglés.
- **Décisions récentes** : ajouter celles du jour ; déplacer les anciennes dans l'historique.
- **Historique** : une ligne par session, condensée.

Si une phase est validée, mettre aussi à jour la ligne « Dernière phase validée » de `README.md`.

## 3. Enregistrer

- Jamais de commit sur `main`. Sur `main`, créer d'abord `feature/carnet-AAAA-MM-JJ`.
- Un commit en français, par exemple « Carnet de bord : … ».
- Ne pas fusionner ni envoyer sur GitHub sans accord : le proposer.

## 4. Conclure

Dire en 2 lignes ce qui est noté et la prochaine étape, puis rappeler qu'on peut faire `/clear` et
reprendre plus tard avec `/reprendre`.
