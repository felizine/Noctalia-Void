SHELL := /bin/bash

.PHONY: help packages iso test-boot runner clean distclean release

help:
	@printf '%s\n' \
	  'Noctalia Void build targets:' \
	  '  make packages   Build xbps packages in a Void musl container' \
	  '  make iso        Build the live ISO (requires packages)' \
	  '  make test-boot  Boot the newest ISO in QEMU' \
	  '  make runner     Install/start the self-hosted GitHub runner' \
	  '  make clean      Remove generated build output'

packages:
	./scripts/build-packages.sh

iso:
	./scripts/build-iso.sh

test-boot:
	./scripts/vm-boot.sh

runner:
	./scripts/setup-runner.sh

clean:
	rm -rf build/out build/live build/repo
