output "env_file_snippets" {
    value = <<-EOT
    catalog: persistence.endpoint = "${module.rds_catalog.address}:3306"
    orders: persistence.endpoint = "${module.rds_orders.address}:3306"
    messaging.rabbitmq.addresses = "${module.mq.amqp.name}
    cart: tableName stays "retail-cart-dev"
    AWS_REGION = US-EAST-1

    EOT
}