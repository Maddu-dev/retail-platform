output "addons_installed" {
    value = compact( [helm_release.argocd.name, 
    helm_release.argo_rollouts.name,
    helm_release.external_secrets.name, 
    var.enable_monitoring ? helm_release.helm_release.kube_prometheus_stack[0].name : ""])
}