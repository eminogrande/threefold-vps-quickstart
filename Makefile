SHELL := /usr/bin/env bash

.PHONY: install login deploy bootstrap verify test-wireguard test-vpn-egress cost destroy lint test

install:
	./scripts/install-tfcmd.sh

login:
	./bin/tfcmd-login

deploy:
	./scripts/deploy.sh

bootstrap:
	./scripts/bootstrap.sh

verify:
	./scripts/verify.sh

test-wireguard:
	sudo ./scripts/test-wireguard.sh

test-vpn-egress:
	sudo ./scripts/test-vpn-egress.sh

cost:
	./scripts/estimate-cost.sh 2 4 20 1

destroy:
	./scripts/destroy.sh

lint:
	bash -n bin/tfcmd-login bin/tfcmd-secure remote/bootstrap.sh scripts/*.sh tests/*.sh

test:
	./tests/estimate-cost.sh
