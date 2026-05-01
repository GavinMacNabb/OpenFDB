FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY openfdb_downloader ./openfdb_downloader

RUN mkdir -p /data/nflverse

CMD ["python", "-m", "openfdb_downloader", "scheduler"]
