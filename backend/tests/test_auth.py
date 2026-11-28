"""Authentication, authorization, JWT refresh, rate limiting, and RBAC tests."""

from fastapi.testclient import TestClient


def test_protected_routes_require_authentication(client: TestClient) -> None:
    for path in [
        "/api/v1/customers",
        "/api/v1/garments",
        "/api/v1/orders",
        "/api/v1/dashboard",
        "/api/v1/auth/me",
    ]:
        res = client.get(path)
        assert res.status_code == 401, f"Expected 401 on {path}"


def test_setup_login_refresh_and_password_change(client: TestClient) -> None:
    status_before = client.get("/api/v1/auth/status").json()
    assert status_before["needs_setup"] is True

    setup_res = client.post(
        "/api/v1/auth/setup",
        json={"name": "Gabriel Admin", "username": "gabriel", "password": "Password123"},
    )
    assert setup_res.status_code == 201
    tokens = setup_res.json()
    assert tokens["user"]["role"] == "admin"

    status_after = client.get("/api/v1/auth/status").json()
    assert status_after["needs_setup"] is False

    # Setup endpoint must permanently lock after first user creation
    second_setup = client.post(
        "/api/v1/auth/setup",
        json={"name": "Attacker", "username": "attacker", "password": "Password123"},
    )
    assert second_setup.status_code == 403

    # Login succeeds
    login_res = client.post(
        "/api/v1/auth/login",
        json={"username": "gabriel", "password": "Password123"},
    )
    assert login_res.status_code == 200
    access = login_res.json()["access_token"]
    refresh = login_res.json()["refresh_token"]

    # Refresh token issues new pair
    refresh_res = client.post("/api/v1/auth/refresh", json={"refresh_token": refresh})
    assert refresh_res.status_code == 200
    assert refresh_res.json()["user"]["username"] == "gabriel"

    # Change password
    ch_res = client.post(
        "/api/v1/auth/change-password",
        headers={"Authorization": f"Bearer {access}"},
        json={"current_password": "Password123", "new_password": "NewPassword456"},
    )
    assert ch_res.status_code == 200

    # Old password rejected, new password accepted
    old_login = client.post(
        "/api/v1/auth/login",
        json={"username": "gabriel", "password": "Password123"},
    )
    assert old_login.status_code == 401

    new_login = client.post(
        "/api/v1/auth/login",
        json={"username": "gabriel", "password": "NewPassword456"},
    )
    assert new_login.status_code == 200


def test_rbac_operator_cannot_manage_users_and_rate_limit(client: TestClient) -> None:
    setup = client.post(
        "/api/v1/auth/setup",
        json={"name": "Dono", "username": "dono", "password": "AdminPassword1"},
    ).json()
    admin_headers = {"Authorization": f"Bearer {setup['access_token']}"}

    # Admin creates an operator
    op_res = client.post(
        "/api/v1/auth/users",
        headers=admin_headers,
        json={
            "name": "Atendente Maria",
            "username": "maria",
            "password": "OperatorPass1",
            "role": "operator",
        },
    )
    assert op_res.status_code == 201
    op_id = op_res.json()["id"]

    # Operator logs in
    op_login = client.post(
        "/api/v1/auth/login",
        json={"username": "maria", "password": "OperatorPass1"},
    )
    assert op_login.status_code == 200
    op_headers = {"Authorization": f"Bearer {op_login.json()['access_token']}"}

    # Operator can read business endpoints, but not manage users
    assert client.get("/api/v1/customers", headers=op_headers).status_code == 200
    assert client.get("/api/v1/auth/users", headers=op_headers).status_code == 403

    # Admin can deactivate operator
    deactivate = client.patch(
        f"/api/v1/auth/users/{op_id}",
        headers=admin_headers,
        json={"is_active": False},
    )
    assert deactivate.status_code == 200
    assert client.get("/api/v1/customers", headers=op_headers).status_code == 401

    # Brute force rate limit after repeated wrong passwords
    for _ in range(8):
        res = client.post(
            "/api/v1/auth/login",
            json={"username": "dono", "password": "wrong"},
        )
        assert res.status_code == 401

    blocked = client.post(
        "/api/v1/auth/login",
        json={"username": "dono", "password": "AdminPassword1"},
    )
    assert blocked.status_code == 429
