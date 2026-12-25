resource "helm_release" "argocd" {
    name = "argocd"
    repository = "https://argoproj.github.io/argo-helm"
    chart = "argo-cd"
    version = "10.20.12"
    namespace = "argocd"
    create_namespace = true
    wait = true

    set = [{
        name = "server.service.type"
        value = "LoadBalancer"
    } ]
  
}

resource "helm_release" "argo_rollouts" {
    name = "argo-rollouts"
    repository = "https://argoproj.github.io/argo-helm"
    chart = "argo-rollouts"
    version = "2.44.1"
    namespace = "argo-rollouts"
    create_namespace = true
    wait = true
}

resource "helm_release" "external_secrets" {
    name = "external-secrets"
    repository = "https://charts.external-secrets.io"
    chart = "external-secrets"
    version = "2.15.0"
    namespace = "external-secrets"
    create_namespace = true
    wait = true

    set = [{
        name = "installCRDs"
        value = "true"
    },

    {
        name = "serviceAccount.annotations.eks\\.amazonaws\\.com/role-arn"
        value = var.eso_role_arn
    }
    ]

    
  
}

resource "helm_release" "kube_prometheus_stack" {
    count = var.enable_monitoring ? 1 : 0
    name = "kube-prometheus-stack"
    repository = "https://prometheus-community.github.io/helm-charts"
    chart = "kube-prometheus-stack"
    version = "96.4.0"
    namespace = "monitoring"
    create_namespace = true
    wait = true

        set = [
    {
        name = "grafana.additionalDataSources[0].name"
        value = "Loki"
    },
    {
        name = "grafana.additionalDataSources[0].type"
        value = "loki"
    },
    {
        name = "grafana.additionalDataSources[0].url"
        value = "http://loki.monitoring.svc:3100"
    },
    {
        name = "grafana.additionalDataSources[0].access"
        value = "proxy"
    }]
  
}

resource "helm_release" "keda" {
    count = var.enable_keda ? 1 : 0
    name = "keda"
    repository = "https://kedacore.github.io/charts"
    chart = "keda"
    version = "2.21.2"
    namespace = "keda"
    create_namespace = true
    wait = true
  
}

resource "helm_release" "loki" {
  count = var.enable_monitoring ? 1 : 0
  name = "loki"
  repository = "https://grafana.github.io/helm-charts"
  chart = "loki"
  version = "22.6.1"
  namespace = "monitoring"
  create_namespace = true
  wait = true

  set = [{
    name = "deploymentMode"
    value = "SingleBinary"
  },
  {
    name = "singleBinary.replicas"
    value = "1"
  },
  {
    # dev sizing - no object storage needed
    name = "loki.storage.type"
    value = "filesystem"
  }]
}

resource "helm_release" "alloy" {
  count = var.enable_monitoring ? 1 : 0
  name = "alloy"
  repository = "https://grafana.github.io/helm-charts"
  chart = "alloy"
  version = "1.17.0"
  namespace = "monitoring"
  create_namespace = true
  wait = true

  values = [yamlencode({
        alloy = {
            configMap = {
                create = true
                content = <<-EOT
                  discovery.kubernetes "pods" {
                    role = "pod"
                  }

                  loki.source.kubernetes "pods" {
                    targets    = discovery.kubernetes.pods.targets
                    forward_to = [loki.write.default.receiver]
                  }

                  loki.write "default" {
                    endpoint {
                      url = "http://loki.monitoring.svc:3100/loki/api/v1/push"
                    }
                  }
                EOT
            }
            mounts = {
                varlog = true                 # /var/log on the node (kubelet pod logs)
                dockercontainers = true     # /var/lib/docker/containers
            }
        }
    })]
}