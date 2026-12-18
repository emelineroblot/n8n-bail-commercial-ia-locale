# Installation (EN LIGNE, une seule fois) : images Docker, construction du lecteur, modèle d'IA.
# Ensuite, tout tourne hors ligne : docker compose --env-file .env up -d
# Usage (dans le dossier installation) : powershell -ExecutionPolicy Bypass -File outils/installer.ps1
$ErrorActionPreference = 'Stop'
$racine = Split-Path -Parent $PSScriptRoot
Set-Location $racine

if (-not (Test-Path .env)) { throw ".env absent : copier .env.example en .env et le compléter." }
if (Select-String -Path .env -Pattern '<' -Quiet) { throw ".env contient encore des valeurs entre chevrons : les remplacer." }
New-Item -ItemType Directory -Force donnees\depot, donnees\resultats | Out-Null

Write-Host "== Images (n8n, Ollama, Postgres, Caddy, Python pour la sonde)"
docker compose --env-file .env --profile verification pull --ignore-buildable
if ($LASTEXITCODE -ne 0) { throw "Échec du téléchargement des images." }

Write-Host "== Construction du lecteur (Tesseract et sa langue française)"
docker compose --env-file .env build
if ($LASTEXITCODE -ne 0) { throw "Échec de la construction du lecteur." }

Write-Host "== Modèle d'IA (environ 7 Go)"
docker compose -f docker-compose.installation.yml --env-file .env run --rm modeles
if ($LASTEXITCODE -ne 0) { throw "Échec du téléchargement du modèle." }

Write-Host "Installation terminée. Le réseau n'est plus nécessaire."
