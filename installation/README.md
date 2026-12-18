# Installer le système hors ligne, pas à pas

Le principe : **on installe une fois, en ligne ; ensuite, on coupe.** Une fois l'installation faite, le bail ne quitte jamais l'ordinateur, et tout fonctionne câble débranché.

| Phase | Réseau | Ce qui se passe |
|---|---|---|
| Installation (une fois) | en ligne | Téléchargement des logiciels et du modèle d'IA |
| Exploitation (tous les jours) | **hors ligne** possible | Lecture des baux, comparaison, échéances |

Il faut être à l'aise avec un terminal (la fenêtre où l'on tape des commandes). Sinon, faites-vous accompagner : voir « Aller plus loin » dans le [README principal](../README.md).

## Ce qu'il faut

- **Un ordinateur assez puissant**, sous Windows 10 ou 11 (ou Linux) :
  - une **carte graphique NVIDIA avec 12 Go de mémoire vidéo** : le modèle en occupe 8,7 Go pendant la lecture (mesuré sur la démo, une RTX 3060 12 Go) ;
  - **32 Go de mémoire vive** (RAM) ;
  - une trentaine de Go libres sur le disque, par prudence : les logiciels téléchargés occupent environ 11 Go et le modèle d'IA 7 Go, sans compter le lecteur et vos baux.
  Sans carte NVIDIA, le système fonctionne sur le processeur, mais il faut alors compter plusieurs minutes par bail (non mesuré) : retirez le bloc `deploy` du service `ollama` dans `docker-compose.yml`.
- **Docker** : le logiciel qui fait tourner chaque brique du système dans sa propre boîte (un « conteneur »), sans rien installer d'autre sur l'ordinateur. Sous Windows : [Docker Desktop](https://www.docker.com/products/docker-desktop/), avec WSL 2 (proposé à l'installation), et un pilote NVIDIA à jour pour que Docker voie la carte graphique. Sous Linux : Docker Engine et le NVIDIA Container Toolkit.

Ce que le système fait tourner, une fois installé :

| Brique | Rôle |
|---|---|
| **n8n** | Le logiciel d'automatisation qui enchaîne les étapes (les workflows) |
| **Ollama** + **Mistral Nemo 12B** | Ollama fait tourner l'IA sur la carte graphique ; Mistral Nemo est un modèle en libre accès de Mistral AI, téléchargé une fois |
| **Lecteur** (dossier [`lecteur/`](lecteur)) | Petit service qui donne le texte d'un PDF page par page, et passe une page scannée à l'OCR (Tesseract, en français) |
| **Postgres** | La base de données : baux, clauses, écarts, échéances |
| **Caddy** | Un simple relais, qui ouvre l'éditeur n8n sur votre ordinateur (http://127.0.0.1:5679), et rien d'autre |

## 1. En ligne : télécharger (une seule fois)

1. **Téléchargez ce dépôt** (bouton *Code*, *Download ZIP*, puis décompressez-le), et ouvrez un terminal dans le dossier `installation/` (sous Windows : clic droit dans le dossier, *Ouvrir dans le terminal*).
2. **Créez votre fichier de réglages** : copiez `.env.example` en `.env`, dans le même dossier, puis remplacez les deux valeurs entre chevrons par des valeurs aléatoires. Pour en générer une :
   ```
   python -c "import secrets; print(secrets.token_urlsafe(32))"
   ```
   Le fichier `.env` contient vos mots de passe : ne le partagez jamais.
3. **Lancez l'installation** :
   - sous Windows : `powershell -ExecutionPolicy Bypass -File outils/installer.ps1`
   - sous Linux, les mêmes étapes à la main :
     ```
     mkdir -p donnees/depot donnees/resultats
     docker compose --env-file .env --profile verification pull --ignore-buildable
     docker compose --env-file .env build
     docker compose -f docker-compose.installation.yml --env-file .env run --rm modeles
     ```

   Ce qui est téléchargé, et seulement à ce moment-là : les images Docker de n8n, Ollama, Postgres, Caddy et Python ; Tesseract et sa langue française, avec les bibliothèques Python du lecteur (pendant la construction du lecteur) ; le modèle `mistral-nemo:12b-instruct-2407-q4_K_M`. **Rien ne se télécharge ensuite** : aucune image n'est reconstruite en exploitation.
4. **Démarrez le système** :
   ```
   docker compose --env-file .env up -d
   ```
5. **Ouvrez n8n** sur http://127.0.0.1:5679 et créez le compte propriétaire. Ce compte reste sur votre ordinateur.
6. **Importez et branchez les workflows** : suivez [`../workflows/README.md`](../workflows/README.md) (un accès Postgres à créer, 5 fichiers à importer, 4 sous-workflows à relier, puis publier).

## 2. Couper Internet, et le vérifier

1. **Débranchez le câble réseau et coupez le Wi-Fi.**
2. **Vérifiez l'isolement** (Windows) :
   ```
   powershell -ExecutionPolicy Bypass -File outils/verifier-isolement.ps1
   ```
   Le script contrôle trois choses :
   - **la structure** : chaque brique n'est branchée que sur le réseau Docker isolé (`bail_ia_isole`, déclaré `internal: true`, c'est-à-dire sans aucune route vers Internet, quel que soit le programme qui tourne dedans). Seul le relais Caddy est aussi sur le réseau du poste, pour l'éditeur n8n ;
   - **un essai réel** : une sonde lancée sur le réseau isolé tente de joindre Internet (résolution de `example.com`, connexion à `1.1.1.1`) et doit échouer. La même sonde, lancée sur le réseau du poste, sert de témoin : câble débranché, elle affiche « INFO témoin sans accès : le poste est hors ligne », ce qui prouve que la coupure est effective ;
   - **la carte graphique et le modèle** : visibles dans le conteneur Ollama.

   Sous Linux : `docker compose --env-file .env --profile verification run --rm sonde` doit afficher `{"dns": false, "tcp": false}`.

Même sans couper Internet, les briques n'y ont pas accès : la coupure sert à le prouver. n8n tente de joindre ses serveurs au démarrage (catalogue de modules) ; c'est désactivé dans `docker-compose.yml`, et de toute façon bloqué par le réseau isolé.

## 3. Tous les jours

1. **Démarrer** (s'il ne tourne pas déjà, il redémarre seul avec Docker) : `docker compose --env-file .env up -d`
2. **Préchauffer le modèle**, pour que le premier bail ne paie pas le chargement (près d'une minute) : `powershell -ExecutionPolicy Bypass -File outils/prechauffer.ps1`. Le modèle reste ensuite chargé 30 minutes après le dernier bail.
3. **Déposer un bail** (PDF, texte ou scanné) dans `donnees/depot/`. Un bail à la fois est lu ; les suivants attendent leur tour.
4. **Environ une minute plus tard**, dans `donnees/resultats/` :
   - `B001-fiche.html` : la fiche à relire, à ouvrir dans votre navigateur (elle s'imprime en PDF). Les écarts d'abord, du plus grave au moins grave, puis les 13 clauses avec leur page et la phrase du bail, puis les échéances ;
   - `B001-echeances.ics` : les échéances, avec leurs rappels, à importer dans votre agenda (Outlook, Google Agenda, Calendrier…) **après relecture**. Elles sont marquées `[provisoire]`.
5. **Arrêter** : `docker compose --env-file .env down` (les données sont conservées).

## Sauvegarde et nettoyage

- Les données sont dans des volumes Docker : `bail_ia_postgres` (la base des baux et celle de n8n), `bail_ia_n8n` (réglages de n8n), `bail_ia_ollama` (le modèle). Les PDF et les fiches sont dans `donnees/`, sur votre disque.
- Ces données contiennent des informations confidentielles : sauvegardez-les comme vos autres dossiers clients, sur un support chiffré, et supprimez ce que vous n'avez plus à garder.
- Tout effacer (sauf le modèle, pour ne pas le retélécharger) : `docker compose --env-file .env down`, puis `docker volume rm bail_ia_postgres bail_ia_n8n`. Il faudra alors refaire les étapes 5 et 6 de l'installation.

## En cas de problème

- **Rien ne se passe après le dépôt** : le workflow 1 est-il publié ? Le fichier est-il bien un `.pdf` ? Un bail déjà lu n'est pas relu (voir « Repartir de zéro » dans [`../workflows/README.md`](../workflows/README.md)).
- **Le bail passe en « erreur »** : PDF protégé, abîmé, ou illisible (aucune clause requise trouvée). Le message est dans la table `baux`, colonne `erreur`, et dans *Executions* (workflow 1b) de n8n.
- **La fiche n'est pas écrite** (Linux) : le dossier `donnees/resultats` doit être accessible en écriture à n8n, qui tourne avec l'utilisateur 1000 : `sudo chown 1000:1000 donnees/resultats`.
- **La lecture prend plusieurs minutes** : la carte graphique n'est pas utilisée (voir le point 3 de `verifier-isolement.ps1`), ou d'autres programmes lourds tournent en même temps. Dans la démo, les temps passaient de 46-63 s à 59-68 s par bail avec d'autres conteneurs en marche.
- **Un bail de plus de 20 pages** approche la taille maximale de texte que le modèle lit en une fois (16 384 « tokens », des morceaux de mots) : une partie du bail risque d'être ignorée. Les baux de la démo faisaient 5 à 7 pages.
