"""Health endpoint tests."""

from fastapi.testclient import TestClient


def test_health_root_and_v1(client: TestClient) -> None:
    res_root = client.get("/health")
    assert res_root.status_code == 200
    data = res_root.json()
    assert data["status"] == "ok"
    assert data["database"] == "connected"

    res_v1 = client.get("/api/v1/health")
    assert res_v1.status_code == 200
    assert res_v1.json()["status"] == "ok"
