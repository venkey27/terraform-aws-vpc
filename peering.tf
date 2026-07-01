resource "aws_vpc_peering_connection" "default" {  # create a VPC peering connection.
  count = var.is_peering_required ? 1 : 0
  peer_vpc_id   = data.aws_vpc.default.id            # acceptor = default vpc   
  vpc_id        = aws_vpc.main.id                    # requestor = roboshop-dev
  auto_accept = true
  
  accepter {
    allow_remote_vpc_dns_resolution = true            #  not only IP ADDRESS, but accept DNS each other 
  }

  requester {
    allow_remote_vpc_dns_resolution = true            #  not only IP ADDRESS, but accept DNS each other
  }
  tags = merge (
    var.vpc_peering_tags,
    local.common_tags,
    {
        Name = "${local.common_name}-default"
    }
  )
}

resource "aws_route" "public_peering" {
  count = var.is_peering_required ? 1 : 0
  route_table_id            = aws_route_table.public.id
  destination_cidr_block    = data.aws_vpc.default.cidr_block   # deafult cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.default[count.index].id #This is the specific peering connection tunnel you built between the two VPCs.
} # Internet Gateway and a VPC Peering Connection do the exact same job for a route table: they act as the Target (the gateway out of your VPC).

# Building A and Building B do not connect their public routes to each other. Instead, the private tunnel 
# (the VPC Peering Connection) connects the entire virtual networks together privately, completely bypassing the public internet.

# roboshop-dev route tables for example publice should have default VPC as destination and route through peering
# default vpc route table should have roboshop-dev VPC as destination and route through peering


resource "aws_route" "private_peering" {
  count = var.is_peering_required ? 1 : 0
  route_table_id            = aws_route_table.private.id
  destination_cidr_block    = data.aws_vpc.default.cidr_block   # deafult cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.default[count.index].id
}

resource "aws_route" "database_peering" {
  count = var.is_peering_required ? 1 : 0
  route_table_id            = aws_route_table.database.id
  destination_cidr_block    = data.aws_vpc.default.cidr_block   # deafult cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.default[count.index].id
}


resource "aws_route" "default_peering" {
  count = var.is_peering_required ? 1 : 0
  route_table_id            = data.aws_route_table.default.id  # default route table id 
  destination_cidr_block    = var.vpc_cidr  # roboshop-dev vpc cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.default[count.index].id
}
