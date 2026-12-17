-- Base des baux (la base `n8n` est créée par l'image Postgres, via POSTGRES_DB).
-- Exécuté une seule fois, au premier démarrage sur un volume vide (docker-entrypoint-initdb.d).
-- Les workflows créent les lignes ; les colonnes valeur_corrigee, page_corrigee et statut servent à la relecture.

CREATE DATABASE bail OWNER bail;

\connect bail

SET timezone = 'Europe/Paris';

CREATE SEQUENCE bail_seq;   -- numéro des identifiants B001, B002…

CREATE TABLE baux (
    bail_id              text PRIMARY KEY,                       -- B001
    nom_fichier          text        NOT NULL,
    empreinte            text        NOT NULL UNIQUE,            -- SHA-256 : un fichier n'est traité qu'une fois
    nb_pages             integer,
    methode              text CHECK (methode IN ('natif', 'ocr', 'mixte')),
    modele               text,
    statut               text        NOT NULL DEFAULT 'détecté'
                         CHECK (statut IN ('détecté', 'en lecture', 'à relire', 'validé', 'erreur')),
    confiance            numeric(4, 3),
    depose_le            timestamptz NOT NULL DEFAULT now(),
    lu_le                timestamptz,
    duree_lecture_s      numeric(8, 2),
    duree_comparaison_s  numeric(8, 2),
    pret_le              timestamptz,                            -- temps de synthèse = pret_le - depose_le
    valide_le            timestamptz,
    erreur               text
);

CREATE TABLE champs (
    bail_id          text    NOT NULL REFERENCES baux (bail_id) ON DELETE CASCADE,
    champ            text    NOT NULL,
    valeur           text,
    page             integer,
    citation         text,
    trace_ok         boolean,
    requis           boolean NOT NULL DEFAULT false,
    statut           text    NOT NULL DEFAULT 'extrait'
                     CHECK (statut IN ('extrait', 'à vérifier', 'validé', 'corrigé')),
    valeur_corrigee  text,
    page_corrigee    integer,
    decide_le        timestamptz,
    PRIMARY KEY (bail_id, champ)
);

CREATE TABLE ecarts (
    ecart_id          text PRIMARY KEY,                          -- B001-E01
    bail_id           text NOT NULL REFERENCES baux (bail_id) ON DELETE CASCADE,
    source            text NOT NULL CHECK (source IN ('règle', 'llm')),
    clause            text NOT NULL,
    gravite           text NOT NULL CHECK (gravite IN ('info', 'à surveiller', 'grave')),
    explication       text NOT NULL,
    valeur_bail       text,
    valeur_reference  text,
    page              integer,
    statut            text NOT NULL DEFAULT 'à confirmer'
                      CHECK (statut IN ('à confirmer', 'confirmé', 'écarté')),
    commentaire       text,
    decide_le         timestamptz
);
CREATE INDEX ecarts_bail ON ecarts (bail_id);

CREATE TABLE echeances (
    echeance_id         text PRIMARY KEY,                        -- B001-H01
    bail_id             text    NOT NULL REFERENCES baux (bail_id) ON DELETE CASCADE,
    type                text    NOT NULL CHECK (type IN (
                            'fin_triennale_1', 'fin_triennale_2', 'fin_bail', 'conge_triennal',
                            'indexation', 'revision_triennale')),
    date                date    NOT NULL,
    date_limite_action  date,
    libelle             text    NOT NULL,
    rappel_jours        integer NOT NULL DEFAULT 30,
    provisoire          boolean NOT NULL DEFAULT true
);
CREATE INDEX echeances_date ON echeances (date);
