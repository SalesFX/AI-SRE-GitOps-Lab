CLUSTER_NAME ?= ai-sre-lab
IMAGE_REPOSITORY ?= localhost:8088/demo/demo-app
IMAGE_TAG ?= v1
ARGOCD_VERSION ?= stable

.PHONY: cluster ingress argocd monitoring harbor build push deploy destroy status

cluster:
	kind create cluster --config kind/cluster.yaml

ingress:
	kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml
	kubectl label node $(CLUSTER_NAME)-control-plane ingress-ready=true --overwrite
	kubectl patch deployment ingress-nginx-controller -n ingress-nginx --type merge --patch-file kind/ingress-controller-node-patch.yaml
	kubectl wait --namespace ingress-nginx --for=condition=ready pod --selector=app.kubernetes.io/component=controller --timeout=180s

argocd:
	kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
	kubectl apply --server-side --force-conflicts -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/$(ARGOCD_VERSION)/manifests/install.yaml
	kubectl patch configmap argocd-cmd-params-cm -n argocd --type merge --patch-file argocd/local-insecure-cmd-params-patch.yaml
	kubectl rollout restart deployment/argocd-server -n argocd
	kubectl wait --namespace argocd --for=condition=available deployment/argocd-server --timeout=300s

monitoring:
	helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
	helm repo add grafana https://grafana.github.io/helm-charts
	helm repo update
	helm upgrade --install kube-prometheus-stack prometheus-community/kube-prometheus-stack --namespace monitoring --create-namespace -f monitoring/prometheus/values.yaml
	helm upgrade --install loki grafana/loki --namespace monitoring -f monitoring/loki/values.yaml
	helm upgrade --install alloy grafana/alloy --namespace monitoring -f monitoring/alloy/values.yaml
	kubectl apply -f monitoring/grafana/dashboards/demo-app-dashboard.yaml

harbor:
	docker compose -f harbor/docker-compose.yml up -d

build:
	docker build -t $(IMAGE_REPOSITORY):$(IMAGE_TAG) app

push:
	docker push $(IMAGE_REPOSITORY):$(IMAGE_TAG)

deploy:
	helm upgrade --install demo helm/demo-app --namespace demo --create-namespace --reset-values --set image.repository=$(IMAGE_REPOSITORY) --set image.tag=$(IMAGE_TAG)

status:
	kubectl get nodes
	kubectl get pods -A
	kubectl get applications -n argocd

destroy:
	kind delete cluster --name $(CLUSTER_NAME)
