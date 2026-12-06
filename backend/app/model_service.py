import pickle
from pathlib import Path
from typing import List

import numpy as np

from .nlp import preprocess

MODEL_PATH = Path(__file__).resolve().parent.parent / "models" / "sentiment.pkl"

with MODEL_PATH.open("rb") as f:
    model = pickle.load(f)

LABEL_ID = {"positive": "Positif", "neutral": "Netral", "negative": "Negatif"}
KEYWORD_MIN_WEIGHT = 0.03
KEYWORD_TOP_N = 8

# model = Pipeline([('tfidf', TfidfVectorizer), ('model', LogisticRegression)])
_steps = getattr(model, "named_steps", {})
_vec = _steps.get("tfidf")
_clf = _steps.get("model")
_classes = [str(c).lower() for c in model.classes_]


def _to_id(label: str) -> str:
    return LABEL_ID.get(label.lower(), label.capitalize())


def _keywords(row, class_weights) -> list:
    """Kontribusi token = nilai TF-IDF x (koef Positif - koef Negatif).
    > 0 mendorong ke Positif, < 0 mendorong ke Negatif."""
    out = []
    names = _vec.get_feature_names_out()
    for idx, val in zip(row.indices, row.data):
        w = float(val) * class_weights[idx]
        if abs(w) >= KEYWORD_MIN_WEIGHT:
            out.append({"word": str(names[idx]),
                        "impact": "positive" if w > 0 else "negative",
                        "weight": round(w, 4)})
    out.sort(key=lambda k: abs(k["weight"]), reverse=True)
    return out[:KEYWORD_TOP_N]


def predict_many(texts: List[str]) -> List[dict]:
    probas = model.predict_proba(texts)
    can_explain = (_vec is not None and _clf is not None
                   and "positive" in _classes and "negative" in _classes
                   and getattr(_clf, "coef_", None) is not None
                   and _clf.coef_.shape[0] == len(_classes))
    if can_explain:
        coef = _clf.coef_
        weights = coef[_classes.index("positive")] - coef[_classes.index("negative")]
        X = _vec.transform(texts).tocsr()

    results = []
    for i, text in enumerate(texts):
        p = probas[i]
        best = int(np.argmax(p))
        label = _to_id(str(model.classes_[best]))
        conf = round(float(p[best]), 4)
        results.append({
            "text": text,
            "sentiment": label,
            "confidence": conf,
            "probabilities": {_to_id(str(c)): round(float(p[j]), 4)
                              for j, c in enumerate(model.classes_)},
            "keywords": _keywords(X[i], weights) if can_explain else [],
            "preprocessing": preprocess(text),
            "label": str(model.classes_[best]),
            "score": conf,
        })
    return results


def predict_text(text: str) -> dict:
    return predict_many([text])[0]
