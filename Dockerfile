FROM python:3.11-slim

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends \
    libglib2.0-0 libgl1 \
    && rm -rf /var/lib/apt/lists/*

COPY ml_pipeline/requirements.txt ./requirements.txt
RUN pip install --no-cache-dir -r requirements.txt

COPY ml_pipeline/ ./ml_pipeline/

ENV PORT=7860
EXPOSE 7860

CMD ["python", "ml_pipeline/web_app.py"]
