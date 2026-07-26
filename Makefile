.PHONY: build test lint format install release clean

build:
	./build.sh

test:
	swift test

lint:
	swift format lint --strict --recursive Sources Tests Package.swift
	scripts/check-js.sh

format:
	swift format --in-place --recursive Sources Tests Package.swift

install:
	./install.sh

release:
	./release.sh

clean:
	swift package clean && rm -rf .build build dist SlidersVortex.saver
