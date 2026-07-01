locals {
    common_tags = {
        Project = var.project
        Environment =  var.environment
        Terraform = true # so identify that this resurce is made by using terraform
        Name = local.common_name
    }
    common_name = "${var.project}-${var.environment}" # roboshop-dev
    az_names = slice(data.aws_availability_zones.available.names, 0 , 2) #here 2 is exlcusive means 2 is not print only 0,1 print 
}                  # syntax slice(list, startindex, endindex)         # to get only us-east-1a , us-east-1b by using slice (0,2)