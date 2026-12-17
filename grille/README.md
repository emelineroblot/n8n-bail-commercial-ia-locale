# La grille des 13 clauses à relever

C'est la liste de ce que l'IA relève dans chaque bail. Pour chaque clause, elle doit rendre trois choses : **la valeur**, **la page** et **la phrase du bail, mot pour mot**. Un programme vérifie ensuite que la phrase existe bien dans le texte et retient la page où il la retrouve. Sinon, la clause est marquée « à vérifier ». Pas de page, pas de réponse.

Les exemples de formulation viennent des baux d'essai de la démo (entièrement fictifs, noms remplacés).

| # | Clause | Ce qu'on cherche | Exemple de formulation (la phrase relevée) | Pourquoi c'est important |
|---|---|---|---|---|
| 1 | **Bailleur** | Le nom du bailleur (société ou personnes), sans adresse ni immatriculation | « SCI Exemple » | Savoir qui s'engage, et à qui adresser un congé ou une demande |
| 2 | **Preneur** | Le nom du locataire, sans adresse ni immatriculation | « SARL Preneur Exemple » | Identifier votre client dans la fiche et dans les rappels d'agenda |
| 3 | **Adresse des locaux** | Numéro, voie, code postal, ville | « 12 rue Exemple, 33000 Bordeaux » | Savoir de quels locaux on parle |
| 4 | **Date d'effet** | La date de prise d'effet du bail | « commenceront à courir le 1er avril 2025 » | Point de départ de toutes les échéances : une erreur ici décale tout l'agenda. Le programme la signale si elle est à plus de 20 ans dans le passé ou 2 ans dans le futur |
| 5 | **Durée** | La durée en années | « neuf années entières et consécutives » | Règle du cabinet : au moins 9 ans. Sert aussi à calculer la fin du bail et les périodes de trois ans |
| 6 | **Loyer annuel hors taxes** | Le loyer annuel, hors taxes et hors charges, en euros | « loyer annuel de 24 000 euros » | Sert à calculer le dépôt de garantie en mois de loyer |
| 7 | **Indice d'indexation** | L'indice qui fait évoluer le loyer : indice des loyers commerciaux (ILC), indice des loyers des activités tertiaires (ILAT), indice du coût de la construction (ICC) ou autre | « indice des loyers commerciaux (ILC) » | Règle du cabinet : ILC ou ILAT. Un autre indice est « à surveiller » |
| 8 | **Périodicité de l'indexation** | Annuelle, triennale ou autre | « chaque année à la date anniversaire » | Une indexation annuelle place une échéance par an dans l'agenda |
| 9 | **Sens de l'indexation** | Dans les deux sens, ou seulement à la hausse | « aussi bien à la hausse qu'à la baisse » | Règle du cabinet : dans les deux sens. Une indexation à la hausse seule est un écart grave |
| 10 | **Dépôt de garantie** | Le montant, en euros | « la somme de 6 000 euros, représentant trois mois » | Règle du cabinet : trois mois de loyer au plus. Le programme fait la division, pas l'IA |
| 11 | **Destination des lieux** | L'activité autorisée dans les locaux | « épicerie fine, vente de produits alimentaires et de vins, dégustation sur place » | Vérifier que le projet du client entre dans ce qui est autorisé |
| 12 | **Délai de la clause résolutoire** | Le délai entre un commandement resté sans effet et la résiliation du bail | « un mois après un commandement de payer » | Règle du cabinet : au moins un mois. En dessous, écart grave |
| 13 | **Congé tous les trois ans (preneur)** | Le locataire peut-il donner congé à la fin de chaque période de trois ans, ou y renonce-t-il ? | « faculté de donner congé à l'expiration de chaque période triennale » | Règle du cabinet : le locataire garde cette faculté. Si elle existe, les dates limites de congé partent dans l'agenda |

Les clauses 8 et 9 sont facultatives (une valeur absente ne bloque rien) ; les 11 autres sont requises : si l'IA ne les trouve pas, elles sont « à vérifier ».

## Les fichiers

- [`schema-bail.json`](schema-bail.json) : la grille telle qu'elle est donnée à l'IA. Pour chaque clause : un nom technique (`nom`), un type (texte, date, montant, nombre, choix parmi une liste, oui/non), `requis`, et une description en français, que l'IA lit. Plus un contrôle (`date_effet_plausible`) fait par le programme.
- [`clauses-reference.json`](clauses-reference.json) : les **7 clauses du modèle de bail du cabinet** (durée, congé triennal, indexation, charges, dépôt de garantie, entretien et réparations, clause résolutoire), avec ce que le cabinet admet comme variantes. L'IA relit le bail face à chacune, à l'étape 3, et ne signale que les différences de fond. Les éléments entre crochets (« [date de prise d'effet] ») sont propres à chaque affaire et ne comptent pas.

## L'adapter à votre cabinet

- **Remplacer les clauses de référence par celles de votre modèle de bail** : c'est le réglage le plus utile. Dans le workflow 3, nœud « Règles et demande de comparaison », et dans le même workflow, nœud « Lire la comparaison », la liste `REFERENCE` reprend le contenu de `clauses-reference.json` : remplacez chaque `texte` par la clause de votre modèle, et écrivez dans `variantes_admises` ce que vous acceptez sans le signaler (par exemple « indice des loyers des activités tertiaires pour des bureaux »). Sans ces variantes, l'IA signale tout ce qui diffère de la lettre du modèle. Modifiez les deux nœuds à l'identique.
- **Changer une description** : dans le workflow 1b, nœud « Demande de lecture », l'objet `s` reprend `schema-bail.json`. Une description plus précise (« écrit en chiffres : 1 mois, 15 jours ») aide l'IA.
- **Ajouter une clause** est possible (ajoutez-la à `schema` dans ce même nœud, avec son type) ; ajoutez aussi son nom lisible dans la liste `CLAUSES` du nœud « Préparer la fiche et l'agenda » du workflow 1b, pour qu'elle apparaisse dans la fiche. Plus la grille est longue, plus la lecture est longue. Testez sur des baux que vous connaissez avant de vous y fier.

> Les formulations et les motifs ci-dessus sont des exemples. Faites relire la grille par un avocat de votre cabinet avant de l'utiliser.
