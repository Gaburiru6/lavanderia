"""Garment type CRUD endpoint tests."""

from fastapi.testclient import TestClient


def test_garment_crud_and_duplicate_validation(auth_client: TestClient) -> None:
    res = auth_client.post(
        "/api/v1/garments",
        json={"name": "Camisa", "unit_price": 5.00, "category": "Social", "icon_key": "shirt"},
    )
    assert res.status_code == 201
    garment = res.json()
    assert garment["name"] == "Camisa"
    assert garment["unit_price"] == 5.0

    dup = auth_client.post(
        "/api/v1/garments",
        json={"name": "camisa", "unit_price": 6.00, "category": "Social", "icon_key": "shirt"},
    )
    assert dup.status_code == 409

    upd = auth_client.put(
        f"/api/v1/garments/{garment['id']}",
        json={"unit_price": 6.50},
    )
    assert upd.status_code == 200
    assert upd.json()["unit_price"] == 6.5

    dele = auth_client.delete(f"/api/v1/garments/{garment['id']}")
    assert dele.status_code == 200

    recreate = auth_client.post(
        "/api/v1/garments",
        json={"name": "Camisa", "unit_price": 5.00, "category": "Social", "icon_key": "shirt"},
    )
    assert recreate.status_code == 201
