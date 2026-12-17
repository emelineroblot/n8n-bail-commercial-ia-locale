# Les workflows

Un workflow, c'est une suite d'étapes qui se déclenchent toutes seules. Ces 5 fichiers sont à importer dans n8n, le logiciel d'automatisation installé sur l'ordinateur par le guide [`../installation/`](../installation). Chaque workflow porte une note (post-it) qui résume son rôle ; le code des nœuds *Code* est commenté en français.

## Le parcours d'un bail

```
PDF déposé dans donnees/depot/
   │
   ▼
1 · Surveiller le dossier  (toutes les 10 s)
   │  nouveau bail, un à la fois
   ▼
1b · Traiter un bail ──► 2 · Lire et citer        (lecteur local + IA locale + contrôles)
                     ──► 3 · Comparer au modèle   (6 règles du cabinet + second regard de l'IA)
                     ──► 4 · Poser les échéances  (calcul, sans IA)
                     ──► fiche HTML + agenda .ics dans donnees/resultats/
```

## Rôle de chaque workflow

| Fichier | Déclencheur | Rôle | À choisir après l'import |
|---|---|---|---|
| `1-surveiller-le-dossier.json` | **toutes les 10 secondes** | Demande au lecteur la liste des PDF de `donnees/depot/` avec leur empreinte (un numéro unique tiré du contenu du fichier). Ignore un fichier en cours de copie, un bail déjà connu (même renommé) et attend qu'un bail en lecture soit fini. Crée la ligne du bail (B001, B002…) et lance 1b sans attendre. Les exécutions réussies ne sont pas conservées (il y en a une toutes les 10 s). | Accès Postgres (2 nœuds) ; workflow 1b dans « Traiter le bail (workflow 1b) » |
| `1b-traiter-un-bail.json` | appelé par 1 | Enchaîne 2, 3 et 4, enregistre les 13 clauses, passe le bail « à relire » (ou « erreur » si le PDF est illisible), puis écrit `B001-fiche.html` et `B001-echeances.ics` dans `donnees/resultats/`. | Accès Postgres (4 nœuds) ; workflows 2, 3 et 4 dans les nœuds « Lire et citer (workflow 2) », « Comparer au modèle (workflow 3) », « Poser les échéances (workflow 4) » |
| `2-lire-et-citer.json` | appelé par 1b | Texte page par page par le lecteur local (texte du PDF, ou OCR Tesseract pour une page scannée), puis l'IA (Mistral Nemo, via Ollama) remplit la grille, puis **le programme vérifie chaque citation** et retient la page où il la retrouve. | rien |
| `3-comparer-au-modele.json` | appelé par 1b | Les 6 règles du cabinet (en code), puis l'IA relit le bail face aux 7 clauses du modèle. Enregistre les écarts. **C'est ici qu'on adapte les règles** (objet `REGLES`, voir [`../regles/`](../regles)). | Accès Postgres (2 nœuds) |
| `4-poser-les-echeances.json` | appelé par 1b | Calcule les échéances à partir de la date d'effet et de la durée : fins des périodes de trois ans, congé du preneur (au plus tard six mois avant, seulement s'il en a la faculté), fin du bail, indexations annuelles, révisions triennales, chacune avec son rappel. | Accès Postgres (3 nœuds) |

Aucun workflow n'appelle Internet : le lecteur (`http://lecteur:8000`) et Ollama (`http://ollama:11434`) sont des services de l'ordinateur, sur le réseau Docker isolé.

## L'accès à créer dans n8n

Un seul : **Postgres**, la base de données où sont rangés les baux, les clauses, les écarts et les échéances (*Overview*, *Credentials*, *Create credential*, *Postgres*) :

| Champ | Valeur |
|---|---|
| Host | `postgres` |
| Database | `bail` |
| User | `bail` |
| Password | la valeur de `POSTGRES_PASSWORD` dans votre fichier `installation/.env` |
| Port | `5432` |
| SSL | `disable` |

Nommez-le par exemple « Postgres local (bail) ». Il n'y a ni clé d'API ni compte en ligne : l'IA tourne sur l'ordinateur.

## Importer et brancher

1. **Importez les 5 fichiers** : dans n8n, *Create workflow*, menu *…*, *Import from File*. Commencez par 4, 3 et 2, puis 1b, puis 1 : un workflow appelé doit exister avant celui qui l'appelle.
2. **Choisissez l'accès Postgres** dans chaque nœud Postgres (marqué en rouge), soit 11 nœuds au total.
3. **Reliez les sous-workflows** : dans chaque nœud *Execute Workflow*, choisissez dans la liste (*From list*) le workflow indiqué par le nom du nœud. Il y en a 4 : 3 dans 1b (« Lire et citer (workflow 2) », « Comparer au modèle (workflow 3) », « Poser les échéances (workflow 4) »), 1 dans 1 (« Traiter le bail (workflow 1b) »).
4. **Enregistrez puis publiez** chaque workflow (bouton *Publish* ; *Active* dans les versions plus anciennes de n8n), dans l'ordre 4, 3, 2, 1b, et **1 en dernier** : dès qu'il est publié, il surveille le dossier.
5. **Testez** : déposez un bail dans `installation/donnees/depot/`. Le premier passage charge le modèle d'IA en mémoire (près d'une minute de plus, sauf si vous avez lancé `outils/prechauffer.ps1`). Environ une minute plus tard, la fiche et l'agenda sont dans `installation/donnees/resultats/`. Le suivi est dans *Executions* (workflow 1b).

## Ce que le kit ne contient pas

Dans la vidéo, l'avocate relit la fiche dans une application : elle clique sur une citation et le bail s'ouvre à la page, elle confirme ou écarte chaque écart, corrige une valeur, puis valide, et les échéances sont recalculées sur les valeurs relues. **Cette application n'est pas dans le kit.** Ici :

- la relecture se fait avec la fiche HTML ouverte à côté du PDF (chaque valeur porte sa page et sa phrase) ;
- les échéances du fichier `.ics` sont marquées `[provisoire]` : importez-le dans votre agenda une fois la date d'effet et la durée vérifiées, ou corrigez les dates dans l'agenda ;
- tout reste dans la base Postgres (tables `baux`, `champs`, `ecarts`, `echeances`) : un développeur peut y brancher son propre écran de relecture.

## Repartir de zéro

Un bail déjà lu n'est pas relu, même renommé : le système le reconnaît à son empreinte. Pour relancer la lecture d'un bail (par exemple après avoir changé une règle), supprimez sa ligne de la base :

```
docker compose --env-file .env exec postgres psql -U bail -d bail -c "delete from baux where bail_id = 'B001';"
```

Pour tout effacer (baux, clauses, écarts, échéances, numérotation remise à B001) :

```
docker compose --env-file .env exec postgres psql -U bail -d bail -c "truncate baux cascade; alter sequence bail_seq restart;"
```

Les commandes se lancent dans le dossier `installation/`. Les fichiers de `donnees/` ne sont pas touchés : videz `donnees/depot/` vous-même, sinon les PDF encore présents sont relus aussitôt.
