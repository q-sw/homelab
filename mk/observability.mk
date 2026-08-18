PROMETHEUS_STACK_VERSION=82.10.4
LOKI_VERSION=6.55.0
TEMPO_VERSION=1.24.4
ALLOY_VERSION=1.8.0
KUBE_METRICS_SERVER_VERSION=3.13.0

observability-helm-repos: ## Add and update observability Helm repositories
	helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
	helm repo add grafana https://grafana.github.io/helm-charts
	helm repo add open-telemetry https://open-telemetry.github.io/opentelemetry-helm-charts
	helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/
	helm repo update

observability-install-all: observability-helm-repos observability-install-prometheus-stack observability-install-loki observability-install-tempo observability-install-alloy observability-install-metricsserver

observability-install-prometheus-stack:
	@echo "Installing Prometheus Stack..."
	helm upgrade --install prometheus prometheus-community/kube-prometheus-stack \
		--version ${PROMETHEUS_STACK_VERSION} \
		--namespace observability --create-namespace \
		--kube-context kind-cluster-home-1 \
		-f flux/paas/base/observability/prometheus/00_init-values.yaml --wait

observability-install-loki:
	@echo "Installing Loki..."
	helm upgrade --install loki grafana/loki \
		--version ${LOKI_VERSION} \
		--namespace observability --create-namespace \
		--kube-context kind-cluster-home-1 \
		-f flux/paas/base/observability/loki/00_init-values.yaml --wait

observability-install-tempo:
	@echo "Installing Tempo..."
	helm upgrade --install tempo grafana/tempo \
		--version ${TEMPO_VERSION} \
		--namespace observability --create-namespace \
		--kube-context kind-cluster-home-1 \
		-f flux/paas/base/observability/tempo/00_init-values.yaml --wait

observability-install-alloy:
	@echo "Installing Grafana Alloy..."
	helm upgrade --install alloy grafana/alloy \
		--version ${ALLOY_VERSION} \
		--namespace observability --create-namespace \
		--kube-context kind-cluster-home-1 \
		-f flux/paas/base/observability/alloy/00_init-values.yaml --wait

observability-install-metricsserver:
	@echo "Installing Kube Metrics Server..."
	helm upgrade --install metrics-server metrics-server/metrics-server \
		--version ${KUBE_METRICS_SERVER_VERSION} \
		--namespace observability --create-namespace \
		--kube-context kind-cluster-home-1 \
		-f flux/paas/base/observability/kube-metrics-server/00_init-values.yaml --wait
