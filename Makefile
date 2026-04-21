PYTHON ?= python
TERRAFORM ?= terraform
ENV ?= dev
TF_ENV_DIR := terraform/environments/$(ENV)

.PHONY: install lint test package fmt terraform-fmt terraform-init terraform-validate terraform-plan clean

install:
	$(PYTHON) -m pip install --upgrade pip
	$(PYTHON) -m pip install -r app/requirements-dev.txt

lint:
	ruff check app
	ruff format --check app
	mypy app/src

test:
	pytest -q

package:
	$(PYTHON) -m compileall app/src

fmt:
	ruff format app

terraform-fmt:
	$(TERRAFORM) -chdir=terraform fmt -recursive

terraform-init:
	$(TERRAFORM) -chdir=$(TF_ENV_DIR) init

terraform-validate:
	$(TERRAFORM) -chdir=$(TF_ENV_DIR) validate

terraform-plan:
	$(TERRAFORM) -chdir=$(TF_ENV_DIR) plan -var-file=$(ENV).tfvars

clean:
	Get-ChildItem -Recurse -Directory -Filter __pycache__ | Remove-Item -Recurse -Force
	Remove-Item -Recurse -Force .pytest_cache,.ruff_cache,htmlcov -ErrorAction SilentlyContinue

