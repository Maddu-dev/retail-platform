variable "cluster_name" { 
    type = string 
}
variable "enable_monitoring"  { 
    type = bool
    default = false
    description = "kube-prometheus-stack; deferred to observability phase" 
}

variable "enable_keda" {
    type = bool
    default = true
    description = "KEDA controller - pod/event autoscaling; ScaledObjects come from retail-gitops"
  
}