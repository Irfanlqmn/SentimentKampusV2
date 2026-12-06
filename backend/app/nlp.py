"""Pipeline preprocessing untuk PRATINJAU (Fitur 5).

Catatan: model sentiment.pkl dilatih dengan TfidfVectorizer standar pada teks
mentah (lowercase + token \\w\\w+), jadi prediksi TIDAK memakai hasil stemming.
Tahapan di bawah ditampilkan sebagai edukasi / transparansi NLP.
"""
import re

try:  # opsional: stemmer Bahasa Indonesia yang akurat
    from Sastrawi.Stemmer.StemmerFactory import StemmerFactory

    _SASTRAWI = StemmerFactory().create_stemmer()
except Exception:  # pragma: no cover
    _SASTRAWI = None

STOPWORDS = {
    "yang", "dan", "di", "ke", "dari", "ini", "itu", "untuk", "pada", "dengan",
    "atau", "juga", "saja", "sudah", "telah", "akan", "adalah", "ialah", "dalam",
    "oleh", "karena", "agar", "supaya", "saat", "ketika", "sangat", "sekali",
    "pun", "lah", "kah", "nya", "para", "sebuah", "suatu", "saya", "kami",
    "kita", "anda", "mereka", "ada", "bahwa", "sebagai", "kepada", "seperti",
}

_URL = re.compile(r"(https?://\S+|www\.\S+)", re.I)
_NON_ALPHA = re.compile(r"[^a-z\s]")
_SPACES = re.compile(r"\s+")

_PREFIXES = ("meng", "meny", "men", "mem", "peng", "peny", "pen", "pem",
             "ber", "ter", "di")
_SUFFIXES = ("kan", "an", "lah", "kah", "pun", "nya")


def clean_text(text: str) -> str:
    t = _URL.sub(" ", text.lower())
    t = _NON_ALPHA.sub(" ", t)
    return _SPACES.sub(" ", t).strip()


def remove_stopwords(cleaned: str) -> str:
    return " ".join(w for w in cleaned.split() if w not in STOPWORDS)


def _stem_fallback(word: str) -> str:
    """Stemmer aturan sederhana (dipakai jika Sastrawi tidak terpasang)."""
    w = word
    for s in _SUFFIXES:
        if w.endswith(s) and len(w) - len(s) >= 4:
            w = w[: -len(s)]
            break
    for p in _PREFIXES:
        if w.startswith(p) and len(w) - len(p) >= 4:
            w = w[len(p):]
            break
    return w


def stem(no_stopwords: str) -> str:
    if _SASTRAWI is not None:
        return _SASTRAWI.stem(no_stopwords)
    return " ".join(_stem_fallback(w) for w in no_stopwords.split())


def preprocess(text: str) -> dict:
    cleaned = clean_text(text)
    no_stop = remove_stopwords(cleaned)
    return {"cleaned": cleaned, "no_stopwords": no_stop, "stemmed": stem(no_stop)}
