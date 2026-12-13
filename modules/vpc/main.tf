resource "aws_vpc" "this" {
    cidr_block = var.cidr
    enable_dns_hostnames = true
    enable_dns_support = true
    tags = { Name = var.name }
}

resource "aws_internet_gateway" "this" {
    vpc_id = aws_vpc.this.id
    tags = { Name = "${var.name}-igw"}
  
}

resource "aws_subnet" "public" {
    count = length(var.public_subnets)
    vpc_id = aws_vpc.this.id
    cidr_block = var.public_subnets[count.index]
    availability_zone = var.azs[count.index]
    map_public_ip_on_launch = true
    tags = {
        Name = "${var.name}-public-${var.azs[count.index]}"
        "kubernetes.io/role/elb" = true
    }
}

resource "aws_subnet" "private" {
    count = length(var.private_subnets)
    vpc_id = aws_vpc.this.id
    cidr_block = var.private_subnets[count.index]
    availability_zone = var.azs[count.index]
    tags = {
        Name = "${var.name}-private-${var.azs[count.index]}"
        "kubernetes.io/role/internal-elb" = 1
    }
}

resource "aws_route_table" "public" {
    vpc_id = aws_vpc.this.id
    tags = { Name = "${var.name}-rt-public" }
}

resource "aws_route" "public_internet" {
    route_table_id = aws_route_table.public.id
    destination_cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  
}

resource "aws_route_table" "private" {
    vpc_id = aws_vpc.this.id
    tags = { Name = "${var.name}-rt-private"}
  
}

resource "aws_eip" "nat" {
    count = var.single_nat_gateway ? 1 : 0
    tags = { Name = "${var.name}-nat-eaip" }
}

resource "aws_nat_gateway" "this" {
    count = var.single_nat_gateway ? 1 : 0
    allocation_id = aws_eip.nat[0].allocation_id
    subnet_id = aws_subnet.public[0].id
    depends_on = [ aws_internet_gateway.this ]
    tags = { Name = "${var.name}-nat"}
}

resource "aws_route" "private_nat" {
    count = var.single_nat_gateway ? 1 : 0
    route_table_id = aws_route_table.private.id
    destination_cidr_block = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this[0].id
}

resource "aws_route_table_association" "public" {
    count = length(var.public_subnets)
    subnet_id = aws_subnet.public[count.index].id
    route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "private" {
    count = length(var.private_subnets)
    subnet_id = aws_subnet.private[count.index].id
    route_table_id = aws_route_table.private.id
}