# Makefile for Terraform Azure Spring Boot Template

.PHONY: help init plan apply destroy validate fmt clean logs tail rebuild

help:
	@echo "Available commands:"
	@echo "  make init        - Initialize Terraform"
	@echo "  make plan        - Generate and show an execution plan"
	@echo "  make apply       - Apply the Terraform configuration"
	@echo "  make destroy     - Destroy all resources"
	@echo "  make validate    - Validate the Terraform files"
	@echo "  make fmt         - Format Terraform files"
	@echo "  make clean       - Clean Terraform cache"
	@echo "  make logs        - Tail application logs"
	@echo "  make output      - Show Terraform outputs"
	@echo "  make state       - Show Terraform state"
	@echo "  make refresh     - Refresh Terraform state"

init:
	terraform init

plan:
	terraform plan -out=tfplan

apply: plan
	terraform apply tfplan

destroy:
	terraform destroy

validate:
	terraform validate
	terraform fmt -check -recursive

fmt:
	terraform fmt -recursive

clean:
	rm -rf .terraform/
	rm -f tfplan
	rm -f .terraform.lock.hcl

logs:
	@RG=$$(terraform output -raw resource_group_name); \
	CONTAINER_APP=$$(terraform output -raw container_app_id | xargs basename); \
	az containerapp logs show -n $$CONTAINER_APP -g $$RG --tail 100

tail:
	@RG=$$(terraform output -raw resource_group_name); \
	CONTAINER_APP=$$(terraform output -raw container_app_id | xargs basename); \
	az containerapp logs show -n $$CONTAINER_APP -g $$RG --tail 100 --follow

output:
	terraform output

state:
	terraform state list

refresh:
	terraform refresh

# Useful for debugging - connects to Container App shell
shell:
	@RG=$$(terraform output -raw resource_group_name); \
	CONTAINER_APP=$$(terraform output -raw container_app_id | xargs basename); \
	az containerapp exec -n $$CONTAINER_APP -g $$RG

# Scale application replicas
scale-up:
	@echo "Scaling to max replicas..."; \
	VARS=$$(cat terraform.tfvars | grep max_replicas | awk '{print $$3}'); \
	terraform apply -var="min_replicas=2" -auto-approve

scale-down:
	@echo "Scaling to min replicas..."; \
	terraform apply -var="min_replicas=1" -var="max_replicas=1" -auto-approve
