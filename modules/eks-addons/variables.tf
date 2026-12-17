variable "cluster_name" { 
    type = string 
}
variable "enable_monitoring"  { 
    type = bool
    default = false
    description = "kube-prometheus-stack; deferred to observability phase" 
}