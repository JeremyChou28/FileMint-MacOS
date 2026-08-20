SHELL := /bin/bash

DEFAULT_XCODE_DIR := $(if $(wildcard /Applications/Xcode.app/Contents/Developer),/Applications/Xcode.app/Contents/Developer,$(shell xcode-select -p))
DEVELOPER_DIR ?= $(DEFAULT_XCODE_DIR)
DERIVED_DATA_PATH ?= $(CURDIR)/.build/XcodeBuild
XCRUN = DEVELOPER_DIR="$(DEVELOPER_DIR)" xcrun

.PHONY: help test validate build verify

help:
	@printf '%s\n' \
		'make test      Run FileMintCore unit tests' \
		'make validate  Validate generated files and Office archives' \
		'make build     Compile the app and Finder extension without signing' \
		'make verify    Run tests, validator, and the unsigned Xcode build'

test:
	$(XCRUN) swift test

validate:
	$(XCRUN) swift run FileMintValidator

build:
	DEVELOPER_DIR="$(DEVELOPER_DIR)" xcodebuild \
		-project FileMint.xcodeproj \
		-scheme FileMint \
		-configuration Debug \
		-destination 'platform=macOS' \
		-derivedDataPath "$(DERIVED_DATA_PATH)" \
		CODE_SIGNING_ALLOWED=NO \
		build

verify: test validate build
