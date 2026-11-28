"""Customer CRUD endpoint tests."""

from fastapi.testclient import TestClient


def test_customer_crud_and_search(auth_client: TestClient) -> None:
    res = auth_client.post(
        "/api/v1/customers",
        json={"name": "João da Silva", "phone": "(11) 98888-7777", "notes": "Entrega rápida"},
    )
    assert res.status_code == 201
    created = res.json()
    assert created["name"] == "João da Silva"
    assert created["orders_count"] == 0
    assert created["total_spent"] == 0.0

    res_list = auth_client.get("/api/v1/customers", params={"search": "João"})
    assert res_list.status_code == 200
    assert len(res_list.json()) == 1

    res_upd = auth_client.put(
        f"/api/v1/customers/{created['id']}",
        json={"phone": "(11) 97777-6666"},
    )
    assert res_upd.status_code == 200
    assert res_upd.json()["phone"] == "(11) 97777-6666"

    res_del = auth_client.delete(f"/api/v1/customers/{created['id']}")
    assert res_del.status_code == 200

    res_after = auth_client.get("/api/v1/customers")
    assert res_after.status_code == 200
    assert len(res_after.json()) == 0
