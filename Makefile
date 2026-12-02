IMAGE := ublguard-builder:1.100.1
RUN := docker run --rm --user $(shell id -u):$(shell id -g) -e CARGO_HOME=/work/.cargo -v $(CURDIR):/work -w /work $(IMAGE)

.PHONY: image build test lint format format-check check run

image:
	docker build -q -t $(IMAGE) docker

build: image
	$(RUN) cargo build --workspace

test: image
	$(RUN) cargo test --workspace

lint: image
	$(RUN) cargo clippy --workspace --all-targets -- -D warnings

format: image
	$(RUN) cargo fmt --all

format-check: image
	$(RUN) cargo fmt --all -- --check

check: format-check lint test

run: image
	$(RUN) cargo run -q -p ublguard-cli -- $(ARGS)
