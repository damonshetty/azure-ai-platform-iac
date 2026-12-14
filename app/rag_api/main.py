"""A small retrieval-augmented generation (RAG) API.

This is the example workload that the Terraform and pipelines in this repo deploy.
It runs in two modes:

- Local / CI (default): documents come from ``sample_docs/`` and answers are extractive,
  so tests and the eval gate run without any Azure resource or key.
- Azure (``RAG_MODE=azure``): documents are read from Blob Storage and answers come from
  Azure OpenAI. Both use the user-assigned managed identity through ``DefaultAzureCredential``;
  there are no API keys or connection strings.
"""

from __future__ import annotations

import math
import os
import re
from collections import Counter
from pathlib import Path

from fastapi import FastAPI
from pydantic import BaseModel, Field

SAMPLE_DOCS = Path(__file__).resolve().parent.parent / "sample_docs"
TOKEN_RE = re.compile(r"[a-z0-9]+")
# Common words carry no meaning for retrieval and would make unrelated questions look like matches.
STOPWORDS = set(
    "a an and are as at be by did do does for from how i in is it its of on or that the this to was what "
    "when where which who why will with you your".split()
)
# Below this cosine similarity a question is treated as not covered by the documents.
MIN_SIMILARITY = 0.05


def tokenise(text: str) -> list[str]:
    return [t for t in TOKEN_RE.findall(text.lower()) if t not in STOPWORDS]


class Document(BaseModel):
    id: str
    text: str


def load_local_documents() -> list[Document]:
    docs = []
    for path in sorted(SAMPLE_DOCS.glob("*.md")):
        docs.append(Document(id=path.stem, text=path.read_text(encoding="utf-8")))
    return docs


def load_blob_documents() -> list[Document]:
    """Read documents from Blob Storage using managed identity (no account key)."""
    from azure.identity import DefaultAzureCredential
    from azure.storage.blob import BlobServiceClient

    client = BlobServiceClient(
        account_url=os.environ["DOCUMENTS_BLOB_ENDPOINT"],
        credential=DefaultAzureCredential(),
    )
    container = client.get_container_client(os.environ.get("DOCUMENTS_CONTAINER", "rag-documents"))
    docs = []
    for blob in container.list_blobs():
        if blob.name.endswith(".md"):
            data = container.download_blob(blob.name).readall().decode("utf-8")
            docs.append(Document(id=Path(blob.name).stem, text=data))
    return docs


class Retriever:
    """Tiny TF-IDF retriever. Good enough to show the retrieval step and to test it."""

    def __init__(self, docs: list[Document]):
        self.docs = docs
        self.term_counts = [Counter(tokenise(d.text)) for d in docs]
        df: Counter[str] = Counter()
        for counts in self.term_counts:
            df.update(counts.keys())
        n = max(len(docs), 1)
        self.idf = {t: math.log((1 + n) / (1 + c)) + 1 for t, c in df.items()}

    def _vector(self, counts: Counter[str]) -> dict[str, float]:
        return {t: c * self.idf.get(t, 0.0) for t, c in counts.items()}

    def search(self, query: str, k: int = 2) -> list[tuple[Document, float]]:
        q = self._vector(Counter(tokenise(query)))
        scored = []
        for doc, counts in zip(self.docs, self.term_counts):
            d = self._vector(counts)
            dot = sum(v * d.get(t, 0.0) for t, v in q.items())
            norm = math.sqrt(sum(v * v for v in q.values())) * math.sqrt(sum(v * v for v in d.values()))
            scored.append((doc, dot / norm if norm else 0.0))
        scored.sort(key=lambda x: x[1], reverse=True)
        return [s for s in scored[:k] if s[1] > MIN_SIMILARITY]


def extractive_answer(question: str, hits: list[tuple[Document, float]]) -> str:
    """Pick the sentence from the retrieved documents that overlaps the question most."""
    if not hits:
        return "I could not find that in the documents."
    q = set(tokenise(question))
    best, best_score = "", -1
    for doc, _ in hits:
        for sentence in re.split(r"(?<=[.!?])\s+", doc.text.replace("\n", " ")):
            score = len(q & set(tokenise(sentence)))
            if score > best_score and sentence.strip():
                best, best_score = sentence.strip(), score
    return best


def azure_openai_answer(question: str, hits: list[tuple[Document, float]]) -> str:
    """Ask Azure OpenAI, authenticated with managed identity (Entra ID token, no API key)."""
    from azure.identity import DefaultAzureCredential, get_bearer_token_provider
    from openai import AzureOpenAI

    token_provider = get_bearer_token_provider(
        DefaultAzureCredential(), "https://cognitiveservices.azure.com/.default"
    )
    client = AzureOpenAI(
        azure_endpoint=os.environ["AZURE_OPENAI_ENDPOINT"],
        azure_ad_token_provider=token_provider,
        api_version="2024-10-21",
    )
    context = "\n\n".join(f"[{doc.id}] {doc.text}" for doc, _ in hits)
    response = client.chat.completions.create(
        model=os.environ["AZURE_OPENAI_CHAT_DEPLOYMENT"],
        temperature=0,
        messages=[
            {
                "role": "system",
                "content": (
                    "Answer only from the context. If the answer is not in the context, say you "
                    "could not find it. Cite the document id in square brackets."
                ),
            },
            {"role": "user", "content": f"Context:\n{context}\n\nQuestion: {question}"},
        ],
    )
    return response.choices[0].message.content or ""


class AskRequest(BaseModel):
    question: str = Field(min_length=3, max_length=500)


class AskResponse(BaseModel):
    answer: str
    sources: list[str]
    mode: str


def create_app() -> FastAPI:
    mode = os.environ.get("RAG_MODE", "local")
    docs = load_blob_documents() if mode == "azure" else load_local_documents()
    retriever = Retriever(docs)
    app = FastAPI(title="RAG API (infrastructure showcase)", version="0.1.0")

    @app.get("/healthz")
    def healthz() -> dict[str, str]:
        return {"status": "ok", "mode": mode}

    @app.post("/ask", response_model=AskResponse)
    def ask(req: AskRequest) -> AskResponse:
        hits = retriever.search(req.question)
        answer = azure_openai_answer(req.question, hits) if mode == "azure" else extractive_answer(req.question, hits)
        return AskResponse(answer=answer, sources=[d.id for d, _ in hits], mode=mode)

    return app


app = create_app()
