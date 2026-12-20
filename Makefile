.PHONY: clean clean_all

PROJ_DIR := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))

EXTENSION_NAME=chess

# DuckDB 2.0's loader requires the v2 entrypoint for unstable-ABI extensions.
# This extension uses the classic duckdb-rs V1 C API, so instead of
# USE_UNSTABLE_C_API=1 we stamp the stable-ABI metadata with a pinned C API
# version (see DUCKDB_CAPI_VERSION and the metadata recipe overrides below),
# which makes the loader call the V1 entrypoint (chess_init_c_api).
USE_UNSTABLE_C_API=0
DUCKDB_CAPI_VERSION=v1.5.6

# Target DuckDB version
TARGET_DUCKDB_VERSION=v2.0.1

all: configure debug

# Include makefiles from DuckDB
include extension-ci-tools/makefiles/c_api_extensions/base.Makefile
include extension-ci-tools/makefiles/c_api_extensions/rust.Makefile

configure: venv platform extension_version

debug: build_extension_library_debug build_extension_with_metadata_debug
release: build_extension_library_release build_extension_with_metadata_release

test: test_debug
test_debug: test_extension_debug
test_release: test_extension_release

clean: clean_build clean_rust
clean_all: clean_configure clean

# Override the base metadata recipes to stamp the pinned C API version
# (DUCKDB_CAPI_VERSION) instead of TARGET_DUCKDB_VERSION, so DuckDB 2.0's
# loader accepts the V1 entrypoint. Mirrors base.Makefile recipes exactly
# except -dv $(DUCKDB_CAPI_VERSION) and no UNSTABLE_C_API_FLAG.
build_extension_with_metadata_debug: check_configure link_wasm_debug build_extension_library_debug
	$(PYTHON_VENV_BIN) extension-ci-tools/scripts/append_extension_metadata.py \
			-l $(EXTENSION_BUILD_PATH)/debug/$(EXTENSION_FILENAME_NO_METADATA) \
			-o $(EXTENSION_BUILD_PATH)/debug/$(EXTENSION_FILENAME) \
			-n $(EXTENSION_NAME) \
			-dv $(DUCKDB_CAPI_VERSION) \
			-evf configure/extension_version.txt \
			-pf configure/platform.txt
	$(PYTHON_VENV_BIN) -c "import shutil;shutil.copyfile('$(EXTENSION_BUILD_PATH)/debug/$(EXTENSION_FILENAME)', '$(EXTENSION_BUILD_PATH)/debug/extension/$(EXTENSION_NAME)/$(EXTENSION_FILENAME)')"

build_extension_with_metadata_release: check_configure link_wasm_release build_extension_library_release
	$(PYTHON_VENV_BIN) extension-ci-tools/scripts/append_extension_metadata.py \
			-l $(EXTENSION_BUILD_PATH)/release/$(EXTENSION_FILENAME_NO_METADATA) \
			-o $(EXTENSION_BUILD_PATH)/release/$(EXTENSION_FILENAME) \
			-n $(EXTENSION_NAME) \
			-dv $(DUCKDB_CAPI_VERSION) \
			-evf configure/extension_version.txt \
			-pf configure/platform.txt
	$(PYTHON_VENV_BIN) -c "import shutil;shutil.copyfile('$(EXTENSION_BUILD_PATH)/release/$(EXTENSION_FILENAME)', '$(EXTENSION_BUILD_PATH)/release/extension/$(EXTENSION_NAME)/$(EXTENSION_FILENAME)')"
