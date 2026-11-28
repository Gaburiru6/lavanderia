"""End-to-end tests for orders, historical snapshots, WhatsApp message, and dashboard."""

from fastapi.testclient import TestClient


def test_order_creation_snapshots_and_dashboard_metrics(auth_client: TestClient) -> None:
    cust = auth_client.post(
        "/api/v1/customers",
        json={"name": "João", "phone": "(11) 91234-5678"},
    ).json()

    camisa = auth_client.post(
        "/api/v1/garments",
        json={"name": "Camisa", "unit_price": 5.00, "category": "Social", "icon_key": "shirt"},
    ).json()
    calca = auth_client.post(
        "/api/v1/garments",
        json={"name": "Calça", "unit_price": 8.00, "category": "Dia a dia", "icon_key": "pants"},
    ).json()

    order_res = auth_client.post(
        "/api/v1/orders",
        json={
            "customer_id": cust["id"],
            "items": [
                {"garment_type_id": camisa["id"], "quantity": 3},
                {"garment_type_id": calca["id"], "quantity": 2},
            ],
            "payment_status": "paid",
            "notes": "Passar bem as camisas",
        },
    )
    assert order_res.status_code == 201
    order = order_res.json()
    assert order["code"] == "LAV-0001"
    assert order["total_pieces"] == 5
    assert order["subtotal"] == 31.0
    assert order["total_amount"] == 31.0
    assert "João" in order["whatsapp_message"]
    assert "3x Camisa" in order["whatsapp_message"]
    assert "R$ 31,00" in order["whatsapp_message"]

    auth_client.put(f"/api/v1/garments/{camisa['id']}", json={"unit_price": 10.00})
    fetched_order = auth_client.get(f"/api/v1/orders/{order['id']}").json()
    assert fetched_order["total_amount"] == 31.0
    assert fetched_order["items"][0]["unit_price"] == 5.0

    dash = auth_client.get("/api/v1/dashboard", params={"period": "30d"}).json()
    assert dash["total_revenue"] == 31.0
    assert dash["paid_revenue"] == 31.0
    assert dash["pending_revenue"] == 0.0
    assert dash["orders_count"] == 1
    assert dash["total_pieces"] == 5
    assert dash["average_ticket"] == 31.0
    assert dash["top_garments"][0]["garment_name"] == "Calça"
    assert dash["top_customers"][0]["customer_name"] == "João"

    patch_res = auth_client.patch(f"/api/v1/orders/{order['id']}", json={"status": "cancelled"})
    assert patch_res.status_code == 200
    dash_after = auth_client.get("/api/v1/dashboard", params={"period": "30d"}).json()
    assert dash_after["total_revenue"] == 0.0
    assert dash_after["orders_count"] == 0
    assert dash_after["cancelled_orders_count"] == 1
