from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware

from .model_service import predict_many, predict_text
from .schemas import (BatchRequest, BatchResponse, SentimentRequest,
                      SentimentResponse)

app = FastAPI(title="SentiKampus API", version="2.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/")
def root():
    return {"message": "SentiKampus API v2.0 berjalan", "docs": "/docs", "health": "/health"}


@app.get("/health")
def health():
    return {"status": "ok", "version": "2.0.0"}


# Path sesuai PRD (/predict, /predict-batch) + alias /api/v1/* (klien lama).
@app.post("/predict", response_model=SentimentResponse)
@app.post("/api/v1/predict", response_model=SentimentResponse)
def predict(data: SentimentRequest):
    if not data.text.strip():
        raise HTTPException(status_code=422, detail="Teks tidak boleh kosong.")
    return predict_text(data.text.strip())


@app.post("/predict-batch", response_model=BatchResponse)
@app.post("/api/v1/predict-batch", response_model=BatchResponse)
def predict_batch(data: BatchRequest):
    texts = [t.strip() for t in data.texts if t and t.strip()]
    if not texts:
        raise HTTPException(status_code=422, detail="Tidak ada teks valid.")
    results = predict_many(texts)
    summary = {"total": len(results), "Positif": 0, "Netral": 0, "Negatif": 0}
    for r in results:
        summary[r["sentiment"]] = summary.get(r["sentiment"], 0) + 1
    return {"summary": summary, "results": results}
