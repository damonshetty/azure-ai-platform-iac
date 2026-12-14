from fastapi.testclient import TestClient

from rag_api.main import create_app

client = TestClient(create_app())


def test_healthz():
    r = client.get("/healthz")
    assert r.status_code == 200
    assert r.json()["status"] == "ok"


def test_retrieves_private_endpoint_doc():
    r = client.post("/ask", json={"question": "What does a private endpoint do?"})
    assert r.status_code == 200
    body = r.json()
    assert body["sources"][0] == "private-endpoints"
    assert "private IP" in body["answer"]


def test_retrieves_managed_identity_doc():
    r = client.post("/ask", json={"question": "How does managed identity avoid storing a key?"})
    assert r.json()["sources"][0] == "managed-identity"


def test_unknown_question_is_refused():
    r = client.post("/ask", json={"question": "zebra xylophone quokka"})
    body = r.json()
    assert body["sources"] == []
    assert "could not find" in body["answer"].lower()


def test_rejects_empty_question():
    assert client.post("/ask", json={"question": ""}).status_code == 422
