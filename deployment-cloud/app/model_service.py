import pickle
import numpy as np
from pathlib import Path

MODEL_PATH = Path(__file__).resolve().parent.parent / "models" / "sentiment.pkl"

with MODEL_PATH.open("rb") as f:
    model = pickle.load(f)


def _get_word_contributions(text: str, label: str) -> dict:
    try:
        # Ambil vectorizer & classifier dari Pipeline
        vectorizer = list(model.named_steps.values())[0]
        classifier = list(model.named_steps.values())[-1]

        feature_names = vectorizer.get_feature_names_out()
        tfidf_vector = vectorizer.transform([text]).toarray()[0]

        classes = list(model.classes_)
        label_idx = classes.index(label)

        if hasattr(classifier, "coef_"):
            if classifier.coef_.shape[0] == 1:
                coefs = classifier.coef_[0] if label_idx == 1 else -classifier.coef_[0]
            else:
                coefs = classifier.coef_[label_idx]
        elif hasattr(classifier, "feature_log_prob_"):
            coefs = classifier.feature_log_prob_[label_idx]
        else:
            return {"supporting_words": [], "opposing_words": []}

        contributions = tfidf_vector * coefs
        word_indices = np.where(tfidf_vector > 0)[0]

        word_scores = [
            {"word": feature_names[i], "contribution": float(contributions[i])}
            for i in word_indices
        ]

        supporting = sorted(
            [w for w in word_scores if w["contribution"] > 0],
            key=lambda x: x["contribution"], reverse=True
        )[:5]
        opposing = sorted(
            [w for w in word_scores if w["contribution"] < 0],
            key=lambda x: x["contribution"]
        )[:3]

        return {"supporting_words": supporting, "opposing_words": opposing}
    except Exception:
        return {"supporting_words": [], "opposing_words": []}


def predict_text(text: str) -> dict:
    label = str(model.predict([text])[0])
    probabilities = model.predict_proba([text])[0]
    score = float(max(probabilities))
    explanation = _get_word_contributions(text, label)
    return {"label": label, "score": score, "explanation": explanation}
