import pytest
from main import app


@pytest.fixture
def client():
    app.config["TESTING"] = True
    with app.test_client() as c:
        yield c


def test_health_returns_200(client):
    response = client.get("/health")
    assert response.status_code == 200
    assert response.get_json()["status"] == "healthy"


def test_index_lists_endpoints(client):
    response = client.get("/")
    assert response.status_code == 200
    data = response.get_json()
    assert "endpoints" in data
    assert "/health" in data["endpoints"]


def test_status_returns_service_info(client):
    response = client.get("/status")
    assert response.status_code == 200
    data = response.get_json()
    assert "service" in data
    assert "version" in data


def test_error_returns_500(client):
    response = client.get("/error")
    assert response.status_code == 500
    assert response.get_json()["status"] == "error"


def test_slow_respects_delay_bounds(client):
    response = client.get("/slow?delay=0.01")
    assert response.status_code == 200
    data = response.get_json()
    assert data["delay_seconds"] == pytest.approx(0.1, abs=0.01)


def test_metrics_exposes_prometheus_format(client):
    response = client.get("/metrics")
    assert response.status_code == 200
    assert b"demo_app_http_requests_total" in response.data
