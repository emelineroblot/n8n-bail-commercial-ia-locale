# Vérifie la stack : isolement réseau (structure + essai réel de sortie), carte graphique, modèle.
# Usage (dans le dossier installation) : powershell -ExecutionPolicy Bypass -File outils/verifier-isolement.ps1
# Code de sortie 0 = tout est conforme.
$ErrorActionPreference = 'Continue'
$racine = Split-Path -Parent $PSScriptRoot
Set-Location $racine
$compose = @('compose', '--env-file', '.env')
$echecs = 0
function Write-Resultat([bool]$ok, [string]$texte) {
    if ($ok) { Write-Host "  OK    $texte" -ForegroundColor Green }
    else { Write-Host "  ÉCHEC $texte" -ForegroundColor Red; $script:echecs++ }
}

Write-Host "1. Structure : réseaux de chaque conteneur"
$internes = @{}
docker network ls --filter 'name=bail_ia_' --format '{{.Name}}' | ForEach-Object {
    $internes[$_] = ((docker network inspect $_ --format '{{.Internal}}') -eq 'true')
}
$conteneurs = docker ps --filter 'label=com.docker.compose.project=bail-ia' --format '{{.Names}}'
if (-not $conteneurs) { Write-Resultat $false "aucun conteneur du projet bail-ia ne tourne" }
foreach ($c in $conteneurs) {
    $service = (docker inspect $c --format '{{json .Config.Labels}}' | ConvertFrom-Json).'com.docker.compose.service'
    $reseaux = (docker inspect $c --format '{{range $k, $v := .NetworkSettings.Networks}}{{$k}} {{end}}').Trim() -split ' '
    $externes = @($reseaux | Where-Object { -not $internes[$_] })
    if ($service -eq 'proxy') {
        Write-Resultat ($externes.Count -eq 1) "proxy : relais seul sur un réseau sortant ($($reseaux -join ', '))"
    } else {
        Write-Resultat ($externes.Count -eq 0) "$service : réseaux internes uniquement ($($reseaux -join ', '))"
    }
}

Write-Host "2. Essai réel : sortie vers Internet depuis le réseau isolé"
$isole = (& docker @compose --profile verification run --rm sonde) | Select-Object -Last 1 | ConvertFrom-Json
Write-Resultat ((-not $isole.dns) -and (-not $isole.tcp)) "réseau isolé : DNS public=$($isole.dns), TCP 1.1.1.1:443=$($isole.tcp) (attendu : False, False)"
$temoin = (docker run --rm --network bail_ia_poste -v "${racine}/outils:/outils:ro" python:3.12-slim python -I /outils/sonde_reseau.py) | Select-Object -Last 1 | ConvertFrom-Json
if ($temoin.tcp) { Write-Host "  OK    témoin sur le réseau du proxy : la même sonde sort bien (le test n'est pas vide)" -ForegroundColor Green }
else { Write-Host "  INFO  témoin sans accès : le poste est hors ligne" -ForegroundColor Yellow }

Write-Host "3. Carte graphique et modèle"
$smi = docker exec bail-ia-ollama-1 nvidia-smi --query-gpu=name,memory.total --format=csv,noheader 2>$null
Write-Resultat ([bool]$smi) "carte graphique visible dans le conteneur Ollama : $smi"
$modeles = docker exec bail-ia-ollama-1 ollama list 2>$null
Write-Resultat (@($modeles).Count -gt 1) "modèles installés : $((@($modeles) | Select-Object -Skip 1 | ForEach-Object { ($_ -split '\s+')[0] }) -join ', ')"

if ($echecs -eq 0) { Write-Host "Stack conforme : 100 % local." -ForegroundColor Green; exit 0 }
Write-Host "$echecs contrôle(s) en échec." -ForegroundColor Red; exit 1
