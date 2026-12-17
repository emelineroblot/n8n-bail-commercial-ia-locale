# Charge le modèle d'IA en mémoire de la carte graphique avant le premier bail (près d'une minute à froid).
# Même contexte que les workflows (16 384 tokens) ; le modèle reste ensuite chargé 30 minutes.
# Usage (dans le dossier installation, stack démarrée) : powershell -ExecutionPolicy Bypass -File outils/prechauffer.ps1
param([string]$Modele = 'mistral-nemo:12b-instruct-2407-q4_K_M')
$ErrorActionPreference = 'Stop'

# Appel depuis un conteneur jetable sur le réseau isolé (Ollama n'est pas joignable depuis le poste).
$code = "import json, urllib.request; urllib.request.urlopen(urllib.request.Request('http://ollama:11434/api/generate', data=json.dumps({'model': '$Modele', 'prompt': 'OK', 'stream': False, 'keep_alive': '30m', 'options': {'num_ctx': 16384, 'num_predict': 1}}).encode(), headers={'content-type': 'application/json'}), timeout=300).read()"
$debut = Get-Date
docker run --rm --network bail_ia_isole python:3.12-slim python -I -c $code
if ($LASTEXITCODE -ne 0) { throw "Le modèle $Modele ne se charge pas (stack démarrée ? modèle téléchargé ?)." }
Write-Host ("Modèle chargé en {0:N0} s." -f ((Get-Date) - $debut).TotalSeconds)
