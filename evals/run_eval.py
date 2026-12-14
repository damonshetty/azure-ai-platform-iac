"""AI eval gate.

Runs a small golden set against the RAG API in-process (local mode, no Azure, no keys) and checks:

- retrieval: the expected source document is ranked first;
- groundedness: the answer contains the expected fact from that document;
- refusal: questions the documents cannot answer get "could not find" and no sources.

Writes eval-results.json and exits non-zero if any metric is below its threshold, which fails the
pipeline stage. In a deployed environment the same script could call the live /ask endpoint with
RAG_MODE=azure; that is out of scope here because nothing is deployed.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "app"))

from fastapi.testclient import TestClient  # noqa: E402

from rag_api.main import create_app  # noqa: E402

THRESHOLDS = {"retrieval": 0.80, "groundedness": 0.80, "refusal": 1.00}


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--golden", default=str(Path(__file__).with_name("golden_set.jsonl")))
    parser.add_argument("--out", default="eval-results.json")
    args = parser.parse_args()

    cases = [json.loads(line) for line in Path(args.golden).read_text().splitlines() if line.strip()]
    client = TestClient(create_app())

    results = []
    for case in cases:
        body = client.post("/ask", json={"question": case["question"]}).json()
        answer = body["answer"].lower()
        contains = all(s.lower() in answer for s in case["must_contain"])
        if case["should_refuse"]:
            ok = contains and body["sources"] == []
            results.append({"id": case["id"], "metric": "refusal", "passed": ok, "answer": body["answer"]})
        else:
            retrieved = bool(body["sources"]) and body["sources"][0] == case["expected_source"]
            results.append({"id": case["id"], "metric": "retrieval", "passed": retrieved, "sources": body["sources"]})
            results.append({"id": case["id"], "metric": "groundedness", "passed": contains, "answer": body["answer"]})

    scores = {}
    for metric in THRESHOLDS:
        subset = [r for r in results if r["metric"] == metric]
        scores[metric] = round(sum(r["passed"] for r in subset) / len(subset), 3) if subset else 1.0

    gate_passed = all(scores[m] >= t for m, t in THRESHOLDS.items())
    report = {"scores": scores, "thresholds": THRESHOLDS, "gate_passed": gate_passed, "results": results}
    Path(args.out).write_text(json.dumps(report, indent=2))

    for m, t in THRESHOLDS.items():
        print(f"{m:13s} {scores[m]:.2f} (threshold {t:.2f}) {'ok' if scores[m] >= t else 'FAIL'}")
    for r in results:
        if not r["passed"]:
            print(f"  failed: {r['id']} {r['metric']}")
    print("EVAL GATE:", "PASSED" if gate_passed else "FAILED")
    return 0 if gate_passed else 1


if __name__ == "__main__":
    sys.exit(main())
