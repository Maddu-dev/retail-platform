variable "secrets" {
    type = map(string)
    sensitive = true
    description = "secret-name -> value; names must macth chart externalSecrets.remoteKeys exactly"
  
}