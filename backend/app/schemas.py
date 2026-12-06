from typing import Dict, List, Optional

from pydantic import BaseModel, Field


class SentimentRequest(BaseModel):
    text: str = Field(..., min_length=1, max_length=2000)


class BatchRequest(BaseModel):
    texts: List[str] = Field(..., min_length=1, max_length=1000)


class Keyword(BaseModel):
    word: str
    impact: str  # "positive" | "negative"
    weight: float


class Preprocessing(BaseModel):
    cleaned: str
    no_stopwords: str
    stemmed: str


class SentimentResponse(BaseModel):
    text: str
    sentiment: str  # Positif | Netral | Negatif
    confidence: float
    probabilities: Dict[str, float]
    keywords: List[Keyword]
    preprocessing: Preprocessing
    # field lama (kompatibilitas klien v1.0)
    label: Optional[str] = None
    score: Optional[float] = None


class BatchSummary(BaseModel):
    total: int
    Positif: int
    Netral: int
    Negatif: int


class BatchResponse(BaseModel):
    summary: BatchSummary
    results: List[SentimentResponse]
