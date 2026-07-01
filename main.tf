resource "aws_vpc" "main" {        #resource "aws_vpc" "main" { ... }          # resource "aws_internet_gateway" "main" { ... }
  cidr_block       = var.vpc_cidr  #resource "aws_vpc" "main" { ... } # ERROR! #resource "aws_internet_gateway" "this" { ... } # PERFECT!
  instance_tenancy = "default"     # Rule: If the last name (Resource Type) is the same, the first name (Resource Name) must be different.                          
  enable_dns_hostnames = true                 
                        # Give the servers inside this VPC human-readable web addresses, not just raw numbers."
  tags = merge (
   var.vpc_tags,                              # (written first, can be overwritten)
   local.common_tags                           # (written last, overwrites previous duplicates))
  )  
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id  # from above aws_vpc and main resource + id ---->  aws_vpc.main.id

  tags = merge (
    var.igw_tags,
    local.common_tags
  )
}

resource "aws_subnet" "public" {
  count = length(var.public_subnet_cidrs)
  vpc_id     = aws_vpc.main.id
  cidr_block = var.public_subnet_cidrs[count.index]               # for us-east-1a = "10.0.1.0/24", for us-east-1a "10.0.2.0/24"
  availability_zone = local.az_names[count.index]                    # to get only us-east-1a , us-east-1b
  map_public_ip_on_launch = true                                     # local.az_names[count.index] =  us-east-1a , us-east-1b
  tags =  merge (
    var.public_subnet_tags,
    local.common_tags,
    {
      Name = "${local.common_name}-public-${split("-",local.az_names[count.index])[2]}" # split("-", "us-east-1a")[2]  # Returns "1a"
    }                     # roboshop-dev-public-1a , roboshop-dev-public-1b     # syntax split(separator, string)
  ) 
}

resource "aws_subnet" "private" {
  count = length(var.private_subnet_cidrs)
  vpc_id     = aws_vpc.main.id
  cidr_block = var.private_subnet_cidrs[count.index]               # for us-east-1a = "10.0.11.0/24", for us-east-1a "10.0.12.0/24"
  availability_zone = local.az_names[count.index]                    # to get only us-east-1a , us-east-1b
  map_public_ip_on_launch = false                                    # local.az_names[count.index] =  us-east-1a , us-east-1b
  tags =  merge (
    var.private_subnet_tags,
    local.common_tags,
    {
      Name = "${local.common_name}-private-${split("-",local.az_names[count.index])[2]}" # split("-", "us-east-1a")[2]  # Returns "1a"
    }                     # roboshop-dev-privaet-1a , roboshop-dev-privaet-1b
  ) 
}

resource "aws_subnet" "database" {
  count = length(var.database_subnet_cidrs)
  vpc_id     = aws_vpc.main.id
  cidr_block = var.database_subnet_cidrs[count.index]               # for us-east-1a = "10.0.21.0/24", for us-east-1a "10.0.22.0/24"
  availability_zone = local.az_names[count.index]                    # to get only us-east-1a , us-east-1b
  map_public_ip_on_launch = false                                    # local.az_names[count.index] =  us-east-1a , us-east-1b
  tags =  merge (
    var.database_subnet_tags,
    local.common_tags,
    {
      Name = "${local.common_name}-database-${split("-",local.az_names[count.index])[2]}" # split("-", "us-east-1a")[2]  # Returns "1a"
    }                     # roboshop-dev-database-1a , roboshop-dev-database-1b
  ) 
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  tags = merge (
    var.public_route_table_tags,
    local.common_tags,
    {
      Name = "${local.common_name}-public"                        # roboshop-dev-public    ---->>> Name is used to overwrite 
    }
  )
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  tags = merge (
    var.private_route_table_tags,
    local.common_tags,
    {
      Name = "${local.common_name}-private"
    }
  )
}

resource "aws_route_table" "database" {
  vpc_id = aws_vpc.main.id

  tags = merge (
    var.database_route_table_tags,
    local.common_tags,
    {
      Name = "${local.common_name}-database"
    }
  )
}

resource "aws_route_table_association" "public" {
  count = length(var.public_subnet_cidrs)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "private" {
  count = length(var.private_subnet_cidrs)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "database" {
  count = length(var.database_subnet_cidrs)
  subnet_id      = aws_subnet.database[count.index].id
  route_table_id = aws_route_table.database.id
}

resource "aws_eip" "nat" {                            # this is for creating elastic address
  domain   = "vpc"

  tags = merge (
    var.eip_tags,
    local.common_tags,
    {
      Name = "${local.common_name}-nat"               # roboshop-dev-nat
    }  
  )
}

resource "aws_nat_gateway" "main" {                   # this is for assigning elastic address to nat gateway"
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id             # assiging nat_gateway to public subnet

  tags = merge (
      var.nat_gateway_tags,
      local.common_tags
  )  

  # To ensure proper ordering, it is recommended to add an explicit dependency
  # on the Internet Gateway for the VPC.
  depends_on = [aws_internet_gateway.main]  # here we are telling that nat_gateway is connecting to inter
}

resource "aws_route" "public" {
  route_table_id            = aws_route_table.public.id
  destination_cidr_block    = "0.0.0.0/0" # When you attach 0.0.0.0/0 to an Internet Gateway (IGW) in a Route Table, it is strictly handling outbound traffic
  gateway_id = aws_internet_gateway.main.id #0.0.0.0/0 is attached to the Internet Gateway through that route table.
}  # Public servers use their own public IP address to talk to the internet. The Internet Gateway doesn't hide the server; it just acts
   #  like a translator, matching the server's inside address to its outside address so traffic can go back and forth."
   
resource "aws_route" "private" {
  route_table_id            = aws_route_table.private.id
  destination_cidr_block    = "0.0.0.0/0" 
  nat_gateway_id = aws_nat_gateway.main.id  # only for egress/outbound purpose
}

resource "aws_route" "database" {
  route_table_id            = aws_route_table.database.id
  destination_cidr_block    = "0.0.0.0/0" 
  nat_gateway_id = aws_nat_gateway.main.id  # only for egress/outbound purpose
}