"""Service `lecteur` (étape 2 « lire et citer », 100 % local) : texte d'un PDF page par page.

Pour chaque page : texte natif (pypdfium2) ; si la page n'a pas assez de texte utile (scan),
rendu en image à 300 dpi puis OCR Tesseract en français. Aucun appel réseau.

POST /pages {"chemin": "/donnees/..."} ->
  {"nb_pages", "methode": natif|ocr|mixte, "duree_s", "pages": [{"page", "texte", "methode"}]}
"""
from __future__ import annotations

import hashlib
import io
import os
import re
import subprocess
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import pypdfium2 as pdfium
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, ConfigDict

RACINE = Path(os.environ.get("LECTEUR_RACINE", "/donnees")).resolve()
SEUIL_TEXTE_UTILE = 50          # caractères alphanumériques en dessous desquels la page est un scan
DPI_OCR = 300
OCR_PARALLELE = int(os.environ.get("LECTEUR_OCR_PARALLELE", "4"))

app = FastAPI(title="Lecteur B1 local")


class Demande(BaseModel):
    model_config = ConfigDict(extra="forbid")
    chemin: str


def chemin_autorise(chemin: str) -> Path:
    """Refuse tout fichier hors de la racine montée (pas de traversée de répertoire)."""
    p = Path(chemin)
    p = (p if p.is_absolute() else RACINE / p).resolve()
    if p != RACINE and RACINE not in p.parents:
        raise HTTPException(status_code=400, detail="chemin hors du dossier des documents")
    if p.suffix.lower() != ".pdf":
        raise HTTPException(status_code=400, detail="seuls les PDF sont lus")
    if not p.is_file():
        raise HTTPException(status_code=404, detail="fichier introuvable")
    return p


def texte_utile(t: str) -> int:
    return len(re.sub(r"[^0-9A-Za-zÀ-ÿ]", "", t))


def ocr(image_png: bytes) -> str:
    r = subprocess.run(
        ["tesseract", "stdin", "stdout", "-l", "fra", "--psm", "3"],
        input=image_png, capture_output=True, timeout=180, check=False,
    )
    if r.returncode != 0:
        raise RuntimeError(r.stderr.decode("utf-8", "replace")[:300])
    return r.stdout.decode("utf-8", "replace")


DEPOT = RACINE / "depot"
_empreintes: dict[tuple[str, int, int], str] = {}   # (chemin, taille, mtime_ns) -> SHA-256


def empreinte(p: Path) -> str:
    st = p.stat()
    cle = (str(p), st.st_size, st.st_mtime_ns)
    if cle not in _empreintes:
        h = hashlib.sha256()
        with p.open("rb") as f:
            for bloc in iter(lambda: f.read(1 << 20), b""):
                h.update(bloc)
        _empreintes[cle] = h.hexdigest()
    return _empreintes[cle]


@app.get("/depot")
def depot() -> dict:
    """PDF du dossier surveillé, avec leur empreinte (le relevé de n8n reconnaît un bail déjà traité).

    Un fichier modifié depuis moins de 3 s est signalé `en_cours` : sa copie n'est peut-être pas terminée.
    """
    fichiers = []
    if DEPOT.is_dir():
        maintenant = time.time()
        for p in sorted(DEPOT.iterdir()):
            if p.is_file() and p.suffix.lower() == ".pdf":
                st = p.stat()
                fichiers.append({
                    "nom_fichier": p.name, "chemin": str(p), "taille": st.st_size,
                    "en_cours": maintenant - st.st_mtime < 3, "empreinte": empreinte(p),
                })
    return {"fichiers": fichiers}


@app.get("/sante")
def sante() -> dict:
    version = subprocess.run(["tesseract", "--version"], capture_output=True, text=True).stdout.split("\n")[0]
    langues = subprocess.run(["tesseract", "--list-langs"], capture_output=True, text=True).stdout.split()
    return {"ok": True, "tesseract": version, "fra": "fra" in langues}


@app.post("/pages")
def pages(demande: Demande) -> dict:
    chemin = chemin_autorise(demande.chemin)
    debut = time.perf_counter()
    try:
        pdf = pdfium.PdfDocument(str(chemin))
    except pdfium.PdfiumError as e:
        raise HTTPException(status_code=422, detail=f"PDF illisible : {e}") from e
    try:
        resultat, a_ocr = [], {}
        for i in range(len(pdf)):
            page = pdf[i]
            natif = page.get_textpage().get_text_range()
            if texte_utile(natif) >= SEUIL_TEXTE_UTILE:
                resultat.append({"page": i + 1, "texte": natif.strip(), "methode": "natif"})
            else:
                img = page.render(scale=DPI_OCR / 72, grayscale=True).to_pil()
                tampon = io.BytesIO()
                img.save(tampon, "PNG")
                a_ocr[i] = tampon.getvalue()
                resultat.append({"page": i + 1, "texte": "", "methode": "ocr"})
    finally:
        pdf.close()

    if a_ocr:
        with ThreadPoolExecutor(max_workers=OCR_PARALLELE) as pool:
            for i, texte in zip(a_ocr, pool.map(ocr, a_ocr.values())):
                resultat[i]["texte"] = texte.strip()

    methodes = {p["methode"] for p in resultat}
    return {
        "nb_pages": len(resultat),
        "methode": methodes.pop() if len(methodes) == 1 else "mixte",
        "duree_s": round(time.perf_counter() - debut, 2),
        "pages": resultat,
    }
