# Les 6 règles du cabinet et leur gravité

Ici, l'IA ne juge pas : elle relève et cite. **Le jugement, ce sont des règles écrites par le cabinet**, appliquées par un programme sur les valeurs relevées, toujours de la même façon. L'IA relit ensuite le bail face au modèle du cabinet, en second regard.

Les règles ci-dessous sont celles du cabinet fictif de la démo (« Cabinet Exemple »). Ce sont des positions de cabinet, à faire vérifier et à adapter : voir l'avertissement en bas de page.

| # | Règle | Ce que vérifie le programme | Gravité | Réglage dans `regles.json` |
|---|---|---|---|---|
| 1 | Durée d'au moins neuf ans | durée relevée < 9 ans | **grave** | `duree_min_annees` |
| 2 | Indice autorisé | indice relevé hors de la liste (ILC, ILAT) | à surveiller | `indices_autorises` |
| 3 | Indexation dans les deux sens | sens relevé différent de « hausse et baisse » | **grave** | `sens_indexation_attendu` |
| 4 | Pas de renonciation au congé triennal | le preneur renonce à donner congé tous les trois ans | **grave** | `resiliation_triennale_requise` |
| 5 | Au moins un mois dans la clause résolutoire | délai relevé < 30 jours (« 15 jours » = 15, « 1 mois » = 30) | **grave** | `clause_resolutoire_min_jours` |
| 6 | Dépôt de garantie de trois mois de loyer au plus | dépôt ÷ (loyer annuel ÷ 12) > 3 | à surveiller | `depot_max_mois_loyer` |

- **Une valeur absente ne déclenche aucune règle** : la clause est déjà « à vérifier » dans la fiche.
- **Les gravités** possibles sont `grave`, `à surveiller` et `info` (bloc `gravites`).
- **Le texte affiché** dans la fiche pour chaque écart est dans le bloc `explications`.
- Le programme transmet aussi à l'IA les positions du cabinet (indices admis, plafond du dépôt, durée minimale, délai d'un mois) et les faits qu'il a calculés (« le dépôt représente 3,0 mois de loyer »). Raison : sans eux, l'IA signalait un dépôt de trois mois exactement comme excessif, parce qu'elle ne calcule pas, et un ILAT comme un écart, parce que le modèle du cabinet n'écrit que « ILC ».

Exemple, sur le bail atypique de la vidéo (indexation à la hausse seule, renonciation au congé triennal) : les règles 3 et 4 sortent deux écarts **graves**, page 2 et page 1, et l'IA les signale aussi, en « à surveiller ».

## Les adapter à votre cabinet

Le fichier [`regles.json`](regles.json) est recopié tel quel en tête du nœud **« Règles et demande de comparaison »** du workflow 3 (`const REGLES = { … }`). C'est là que vous changez une valeur, une gravité ou une explication, directement dans n8n :

- **Changer un seuil** : par exemple `"depot_max_mois_loyer": 2`.
- **Admettre un autre indice** : `"indices_autorises": ["ILC", "ILAT", "ICC"]`. Pensez à mettre à jour l'explication `indice`, qui nomme les indices retenus.
- **Changer une gravité** : `"indice": "grave"`.
- **Réécrire une explication** : c'est la phrase que lira l'avocat dans la fiche ; citez vos propres sources.
- **Ajouter une règle** demande quelques lignes de code dans ce même nœud, sur le modèle des six existantes (une condition sur une valeur relevée, puis `ecart(…)`). Si vous ne codez pas, faites-vous aider.

Gardez `regles.json` à jour en même temps : c'est la trace lisible de vos règles.

> **Je ne suis pas avocate.** Les explications citent des articles du Code de commerce (L. 145-4, L. 145-38, L. 145-40, L. 145-41) et une jurisprudence de la Cour de cassation sur l'indexation à la hausse seule. Elles ont été écrites pour une démonstration, sur un cabinet fictif : **faites-les vérifier et sourcer par un avocat** avant de vous en servir, et adaptez-les aux positions de votre cabinet.
