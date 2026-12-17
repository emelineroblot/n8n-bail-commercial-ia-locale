FROM python:3.12-slim

# Tesseract et le modèle français : téléchargés au build (phase d'installation), jamais à l'exécution.
RUN apt-get update \
 && apt-get install -y --no-install-recommends tesseract-ocr tesseract-ocr-fra \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /srv
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app.py .
RUN useradd --uid 10001 --no-create-home lecteur && chown -R lecteur /srv && chmod -R u+rwX /srv
USER lecteur

# Un fil OCR par processus Tesseract : le parallélisme se fait entre pages.
ENV OMP_THREAD_LIMIT=1 PYTHONDONTWRITEBYTECODE=1
EXPOSE 8000
CMD ["uvicorn", "app:app", "--host", "0.0.0.0", "--port", "8000"]
