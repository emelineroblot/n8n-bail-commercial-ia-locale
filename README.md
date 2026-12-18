# Un bail commercial relu par une IA locale, sans qu'il quitte le cabinet

**Vous déposez un bail commercial dans un dossier de votre ordinateur. Environ une minute plus tard, les 13 clauses qui comptent sont relevées, chacune avec sa page et la phrase exacte du bail ; ce qui s'écarte du modèle du cabinet remonte, du plus grave au moins grave ; les échéances sont prêtes pour votre agenda.** Tout tourne sur l'ordinateur, sans Internet : l'IA relève et cite, un programme vérifie la page, les règles du cabinet jugent, l'avocat décide.

C'est le système présenté dans la vidéo YouTube de la chaîne [EMDIGITAL](https://www.youtube.com/@emdigitalfr) : « l'IA relit un bail commercial en 1 minute, sans qu'il quitte le cabinet ».

Ce dépôt contient le kit du bail commercial :

| Dossier | Contenu |
|---|---|
| [`grille/`](grille) | La grille des 13 clauses à relever (ce qu'on cherche, un exemple de formulation, pourquoi c'est important) et les 7 clauses du modèle du cabinet |
| [`regles/`](regles) | Les 6 règles du cabinet et leur gravité, et comment les adapter aux vôtres |
| [`consignes/`](consignes) | Les deux consignes données à l'IA (lire et citer, comparer au modèle), commentées règle par règle |
| [`workflows/`](workflows) | Les 5 workflows n8n à importer, et leur rôle |
| [`installation/`](installation) | Le guide d'installation hors ligne, et tout ce qu'il faut pour faire tourner le système : fichiers Docker, service de lecture des PDF, base de données, scripts de vérification |

## Comment ça marche

Un workflow, c'est une suite d'étapes qui se déclenchent toutes seules. Ici, il y en a quatre :

1. **Surveiller le dossier.** Toutes les dix secondes, le système regarde le dossier `donnees/depot/`. Il calcule l'empreinte de chaque fichier, un numéro unique tiré de son contenu : un bail déjà lu, même renommé, n'est pas relu. Il prend un bail à la fois.
2. **Lire et citer.** D'abord le texte, page par page. Une page sans texte, c'est un scan : elle passe par l'OCR (la reconnaissance de caractères, qui transforme l'image en texte), sur l'ordinateur. Puis l'IA remplit les 13 cases de la [grille](grille), chacune avec sa page et la phrase du bail, mot pour mot. **Un programme vérifie** que cette phrase existe bien dans le bail, retient la page où il la retrouve (pas celle annoncée par l'IA), et vérifie que la valeur s'y lit. Sinon, la case est « à vérifier ». Pas de page, pas de réponse.
3. **Comparer au modèle du cabinet.** Deux regards. D'abord [6 règles écrites par le cabinet](regles), appliquées par le programme : une durée d'au moins neuf ans, un indice autorisé, une indexation dans les deux sens, pas de renonciation au congé triennal, au moins un mois dans la clause résolutoire, un dépôt de trois mois de loyer au plus. Ensuite, l'IA relit le bail face aux clauses du modèle du cabinet et ne signale que ce qui change sur le fond. Les écarts graves viennent d'abord des règles ; l'IA est un second regard.
4. **Poser les échéances.** Pas d'IA ici : un calcul, à partir de la date d'effet et de la durée. Les fins des périodes de trois ans, la date limite pour donner congé (six mois avant), chaque indexation, chaque révision, la fin du bail. Un rappel avant chacune : trois mois avant la fin du bail, quinze jours avant une indexation.

À la fin, deux fichiers arrivent dans `donnees/resultats/` : **la fiche à relire** (une page à ouvrir dans le navigateur, qui s'imprime en PDF) et **l'agenda** (un fichier `.ics` à importer dans Outlook, Google Agenda ou Calendrier, après relecture).

> Différence avec la vidéo : l'application de relecture (cliquer une citation pour ouvrir le bail à la page, confirmer ou écarter chaque écart, valider la fiche) n'est pas dans le kit. La relecture se fait avec la fiche, à côté du PDF. Voir [`workflows/README.md`](workflows/README.md#ce-que-le-kit-ne-contient-pas).

## Ce qu'il vous faut

- **Un ordinateur assez puissant.** Celui de la démo : une carte graphique NVIDIA avec **12 Go** de mémoire vidéo (RTX 3060) et **32 Go** de mémoire vive. Sans carte graphique NVIDIA, le système tourne, mais beaucoup plus lentement.
- **Docker** (gratuit), qui fait tourner chaque brique du système dans sa propre boîte : n8n (l'automatisation), Ollama et le modèle Mistral Nemo 12B (l'IA, en libre accès, de Mistral AI), le service de lecture des PDF et de l'OCR, la base de données.
- **Une connexion Internet, une seule fois**, pour l'installation. Ensuite, plus jamais.
- **Aucun abonnement d'IA, aucune clé d'API** : rien n'est facturé à la page.
- **Un peu d'aisance avec un terminal** pour l'installation, ou quelqu'un pour vous accompagner.

## Installation

Le guide pas à pas est dans [`installation/README.md`](installation/README.md). En résumé :

1. **En ligne, une fois** : copier `installation/.env.example` en `.env` et le compléter, puis lancer `installation/outils/installer.ps1` (images Docker, lecteur, modèle d'IA d'environ 7 Go).
2. **Démarrer** : `docker compose --env-file .env up -d` dans `installation/`, puis ouvrir n8n sur http://127.0.0.1:5679.
3. **Brancher les workflows** : créer l'accès à la base de données, importer les 5 workflows, relier les sous-workflows, publier ([`workflows/README.md`](workflows/README.md)).
4. **Couper Internet**, et le vérifier avec `installation/outils/verifier-isolement.ps1`.
5. **Adapter à votre cabinet** : vos [règles](regles), les clauses de [votre modèle de bail](grille#ladapter-à-votre-cabinet).
6. **Tester sur des baux que vous connaissez** avant de vous y fier.

## Les chiffres de la démo

Mesurés sur l'ordinateur de la démo (RTX 3060 12 Go, 32 Go de mémoire vive), avec Mistral Nemo 12B, le 19/11/2026 :

- **Environ une minute par bail**, du dépôt à la fiche prête à relire : de 59,5 à 67,5 secondes sur les quatre baux d'essai (lecture et comparaison comprises). Le premier chargement du modèle prend près d'une minute de plus : préchauffez-le (`installation/outils/prechauffer.ps1`).
- **13 clauses sur 13, avec la bonne page, sur 4 baux d'essai, dont 2 scannés** (un scan propre, un scan dégradé : de travers, bruité, flou).
- **Les 5 écarts attendus retrouvés, avec la bonne gravité, et aucun faux écart** sur ces 4 baux.

**La réserve, à garder en tête** : ce sont des **baux d'essai**, générés pour la démo, de 5 à 7 pages, à la rédaction régulière. Les réglages de la comparaison ont été faits sur ces mêmes baux. Un vrai bail, scanné de travers, annoté ou rédigé autrement, fera moins bien. Ces chiffres ne valent pas taux de réussite sur vos dossiers.

Pourquoi Mistral Nemo : au banc d'essai, il a relevé 52 valeurs justes sur 52 ; Llama 3.1 8B, un peu plus rapide (environ 5 secondes par bail), en a manqué 2, précisément sur les clauses atypiques que le système doit faire ressortir.

## Secret professionnel, RGPD et AI Act

- **Le bail ne quitte pas l'ordinateur.** L'IA est installée sur le poste et tourne sans Internet. Toutes les briques sont sur un réseau Docker sans aucune route vers l'extérieur ; un script le prouve, câble débranché ([`installation/`](installation#2-couper-internet-et-le-vérifier)). Il n'y a personne d'autre dans la boucle : pas de fournisseur d'IA, pas de service en ligne.
- **Un bail contient des données personnelles** (bailleurs personnes physiques, gérants, signataires). Ici, elles restent sur l'ordinateur : dans la base de données et dans le dossier `donnees/`. À faire de votre côté : protéger le poste (session, chiffrement du disque), sauvegarder ces données comme vos autres dossiers clients, fixer combien de temps vous les gardez et supprimer au-delà, et inscrire ce traitement à votre registre.
- **L'avocat décide.** La fiche ne vaut pas conseil : c'est une aide à la relecture ; l'avocat valide. Chaque valeur porte sa page et la phrase du bail, pour être vérifiée d'un coup d'œil ; les échéances restent provisoires tant qu'elles n'ont pas été relues. La responsabilité reste celle de l'avocat qui signe, et les règles du cabinet, c'est le cabinet qui les écrit et qui les vérifie.
- **Transparence** : décision humaine, traçabilité de chaque réponse, information de vos clients si vous le jugez utile. C'est dans l'esprit de l'AI Act.

> Je ne suis pas avocate. Les règles et leurs explications (articles du Code de commerce, jurisprudence) ont été écrites pour une démonstration, sur un cabinet fictif : faites-les vérifier par un avocat avant usage, et faites valider votre dispositif (secret professionnel, RGPD) par votre ordre, un juriste ou votre délégué à la protection des données si vous avez un doute.

## Limites connues

- **Le droit change, les règles ne se mettent pas à jour seules.** Celles du kit tiennent compte de la loi du 26 mai 2026 sur les baux commerciaux, à la date du 18 décembre 2026 (voir [`regles/`](regles#ce-que-change-la-loi-du-26-mai-2026)). À vous de les tenir à jour.
- **Des faux écarts sont possibles sur de vrais baux.** Le zéro faux écart vaut pour les baux d'essai, sur lesquels la comparaison a été réglée. Sur des baux réels, attendez-vous à des écarts « à surveiller » superflus, à écarter à la relecture. Mettez vos tolérances dans les `variantes_admises` de vos clauses de référence ([`grille/`](grille)).
- **L'IA ne calcule pas : c'est le programme.** Le dépôt en mois de loyer, les échéances, la vérification des pages sont faits par le programme. Dans les essais, l'IA signalait un dépôt de trois mois exactement comme excessif tant qu'on ne lui donnait pas le calcul.
- **Une clause « à choix » sans code court n'est pas toujours vérifiable par la citation** : pour le sens de l'indexation, l'IA peut citer le début de l'article sans que rien ne contredise sa réponse. Les filets : la règle du cabinet, la comparaison au modèle et votre relecture.
- **Des baux longs** : au-delà d'une vingtaine de pages, le texte approche la taille maximale que le modèle lit en une fois ; une partie du bail risque d'être ignorée.
- **Pas d'écran de relecture** dans le kit : la fiche et l'agenda sont des fichiers. Si vous corrigez une date d'effet ou une durée, corrigez aussi les échéances dans votre agenda.
- **Un bail à la fois**, et seulement des PDF.
- **Le temps dépend de l'ordinateur** : d'autres programmes lourds en marche allongent la lecture.

## Aller plus loin

Je peux mettre ce système en place chez vous, avec l'interface de relecture montrée dans la vidéo : le bail qui s'ouvre à la page de chaque citation, les écarts à confirmer ou écarter, les corrections tracées, la fiche validée et les échéances dans l'agenda. Et surtout, avec les règles et la comparaison réglées sur vos propres modèles de bail.

Vous voulez savoir si c'est utile chez vous ? Je propose un **diagnostic gratuit de 30 minutes** : [prendre rendez-vous](https://tidycal.com/emelineroblot/30-minute-meeting?utm_source=github&utm_medium=readme&utm_campaign=ia-revue-bail-commercial).

## Licence

[MIT](LICENSE) : vous pouvez utiliser, modifier et redistribuer ces fichiers, y compris pour vos clients. Le modèle Mistral Nemo, Ollama, n8n, Tesseract et les autres logiciels installés ont leurs propres licences.
