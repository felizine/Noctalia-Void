SHELL := /bin/bash

.PHONY: help packages iso stock builder-image test-boot runner clean distclean release

help:
	@printf '%s\n' \
	  'Noctalia Void build targets:' \
	  '  make packages   Build xbps packages in a Void musl container' \
	  '  make builder-image  Cache the Void musl package-builder image' \
	  '  make iso        Build the live ISO (requires packages)' \
	  '  make stock      Build an unmodified Void musl ISO (pipeline test)' \
	  '  make test-boot  Boot the newest ISO in QEMU' \
	  '  make runner     Install/start the self-hosted GitHub runner' \
	  '  make clean      Remove generated build output'

packages:
	./scripts/build-packages.sh

builder-image:
	./scripts/build-builder-image.sh

iso:
	./scripts/build-iso.sh

stock:
	./scripts/build-stock-iso.sh

test-boot:
	./scripts/vm-boot.sh

runner:
	./scripts/setup-runner.sh

clean:
	rm -rf build/out build/live build/repo
