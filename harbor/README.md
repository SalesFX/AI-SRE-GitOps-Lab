# Local HTTP Registry

This lab uses a lightweight HTTP registry for local-only use.

The active local service is defined in `docker-compose.yml` and exposes the Docker Registry API on port `8088`.

The file `harbor.yml` is kept as an optional reference for a full Harbor installation with TLS disabled:

```yaml
hostname: harbor.local
http:
  port: 8088
```

Optional host entry if you want to use `harbor.local` later:

```txt
127.0.0.1 harbor.local
```

Configure Docker Desktop insecure registries:

```json
{
  "insecure-registries": ["localhost:8088"]
}
```

Restart Docker Desktop after changing the daemon settings.

Optional full Harbor setup:

```bash
# Download the Harbor offline installer from the official releases page.
# Copy harbor/harbor.yml into the extracted installer directory.
sudo ./install.sh --with-trivy
```

On Windows/WSL, the full Harbor UI can require extra permission and volume fixes. For this portfolio lab, the default registry-only mode is the recommended path.

Start the local registry:

```bash
docker compose -f harbor/docker-compose.yml up -d
docker build -t localhost:8088/demo/demo-app:v1 app
docker push localhost:8088/demo/demo-app:v1
```

Registry health check:

```bash
curl http://localhost:8088/v2/
```

Expected response:

```json
{}
```

Production note: HTTP is acceptable here only because this is a local lab. Use TLS and trusted certificates outside local development.
