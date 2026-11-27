terraform {
  backend "azurerm" {
    resource_group_name  = "fhooe-aidlc-tfstate-rg"
    storage_account_name = "beertrackertfmdf2026" # created by scripts/bootstrap-tf-state.sh
    container_name       = "tfstate"
    key                  = "dev/terraform.tfstate"
  }
}
