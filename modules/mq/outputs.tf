output "name" {
  value = replace(aws_mq_broker.this.instances[0].endpoints[0],"amqps://", "")
}