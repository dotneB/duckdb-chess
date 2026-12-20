DUCKDB_VERSION := "2.0.1"
# C API version pinned in the extension metadata (-a). DuckDB 2.0's loader
# requires either the v2 entrypoint (duckdb-neo) or an explicit V1 C API pin;
# this extension is built on the classic duckdb-rs V1 API, so pin v1.5.6
# (the last 1.5.x C API) for all 2.x targets.
DUCKDB_CAPI_VERSION := "1.5.6"

install-tools:
  echo "Installing cargo-duckdb-ext-tools..."
  cargo binstall cargo-duckdb-ext-tools --locked
  echo "Installing duckdb-sqllogictest-rs..."
  cargo binstall duckdb-slt --locked

install-hooks:
  git config core.hooksPath .githooks
  @echo "Git hooks installed (commit-msg: conventional titles, pre-push: just check)."

# Preview a release without executing it (dry-run is cargo-release's default)
release-preview level:
  cargo release {{ level }}

# Cut a release: bump version + commit locally (push = false in release.toml).
# Then: git branch release-v<version>, push it, open PR "chore: release <version>",
# squash-merge, tag the merge commit (git tag -a v<version>), push the tag.
cut-release level:
  cargo release {{ level }} --execute

debug:
  cargo duckdb-ext build -a v{{ DUCKDB_CAPI_VERSION }}

release:
  cargo duckdb-ext build -a v{{ DUCKDB_CAPI_VERSION }} -- --release

test: debug
  echo "Running cargo tests..."
  cargo test
  echo "Running duckdb-slt integration tests..."
  duckdb-slt -e ./target/debug/chess.duckdb_extension -u -w . test/sql/*.test

test-release: release
  echo "Running cargo tests..."
  cargo test
  echo "Running duckdb-slt integration tests..."
  duckdb-slt -e ./target/release/chess.duckdb_extension -u -w . test/sql/*.test

check:
  cargo fmt --check
  cargo clippy -- -D warnings

check-fix:
  cargo fmt
  cargo clippy --fix

dev: check test
  echo "Development workflow completed."

full: check test test-release
  echo "Full workflow completed."

bump-duckdb version:
  duckdb_rs_version=$(echo "{{version}}" | awk -F. '{ encoded=$1*10000 + $2*100 + $3; printf "1.%d.0\n", encoded }') && sed -i 's/duckdb = { version = "=[0-9.][0-9.]*"/duckdb = { version = "='"$duckdb_rs_version"'"/' Cargo.toml
  duckdb_rs_version=$(echo "{{version}}" | awk -F. '{ encoded=$1*10000 + $2*100 + $3; printf "1.%d.0\n", encoded }') && sed -i 's/libduckdb-sys = { version = "=[0-9.][0-9.]*"/libduckdb-sys = { version = "='"$duckdb_rs_version"'"/' Cargo.toml
  sed -i 's/\*\*DuckDB\*\* `[0-9.][0-9.]*`/**DuckDB** `{{version}}`/' README.md
  sed -i 's/DUCKDB_VERSION: "[0-9.][0-9.]*"/DUCKDB_VERSION: "{{version}}"/' .github/workflows/ci.yml
  sed -i 's/duckdb_version: v[0-9.][0-9.]*/duckdb_version: v{{version}}/' .github/workflows/MainDistributionPipeline.yml
  sed -i 's/DUCKDB_VERSION: "[0-9.][0-9.]*"/DUCKDB_VERSION: "{{version}}"/' .github/workflows/release.yml
  sed -i 's/- DuckDB target: [0-9.][0-9.]*/- DuckDB target: {{version}}/' openspec/config.yaml
  sed -i 's/TARGET_DUCKDB_VERSION=v[0-9.][0-9.]*/TARGET_DUCKDB_VERSION=v{{version}}/' Makefile
  sed -i 's/DUCKDB_VERSION := "[0-9.][0-9.]*"/DUCKDB_VERSION := "{{version}}"/' justfile

bump-msrv version:
  sed -i 's/rust-version = "[0-9.][0-9.]*"/rust-version = "{{version}}"/' Cargo.toml
  sed -i 's/(MSRV) is `[0-9.][0-9.]*`/(MSRV) is `{{version}}`/' README.md
  sed -i 's/RUST_MSRV: "[0-9.][0-9.]*"/RUST_MSRV: "{{version}}"/' .github/workflows/ci.yml
  sed -i 's/RUST_MSRV: "[0-9.][0-9.]*"/RUST_MSRV: "{{version}}"/' .github/workflows/release.yml
  sed -i 's/Rust MSRV: [0-9.][0-9.]*/Rust MSRV: {{version}}/' openspec/config.yaml

bump-toolchain version:
  sed -i 's/channel = "[0-9.][0-9.]*"/channel = "{{version}}"/' rust-toolchain.toml
  sed -i 's/repo toolchain is `[0-9.][0-9.]*`/repo toolchain is `{{version}}`/' README.md
  sed -i 's/RUST_TOOLCHAIN: "[0-9.][0-9.]*"/RUST_TOOLCHAIN: "{{version}}"/' .github/workflows/ci.yml
  sed -i 's/RUST_TOOLCHAIN: "[0-9.][0-9.]*"/RUST_TOOLCHAIN: "{{version}}"/' .github/workflows/release.yml
  sed -i 's/Toolchain: [0-9.][0-9.]*/Toolchain: {{version}}/' openspec/config.yaml
