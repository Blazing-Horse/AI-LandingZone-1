variable "location" {
  type    = string
  default = "koreasouth"
}

variable "backend_rg" {
  type    = string
  default = "rg-tf-backend"
}

variable "tags" {
  type = map(string)
  default = {
    "environment" = ""
  }
}

variable "resource_group_name" {
  type    = string
  default = "rg-ai-landing"
}

variable "data_disk_size_gb" {
  type    = number
  default = 64

}


