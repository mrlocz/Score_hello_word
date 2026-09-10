# Eclipse S-CORE Reference Integration — Codebase Guide

## What this repository is

`SCore_reference_integration` is an integration and verification workspace, not the primary implementation repository for a single S-CORE component.  It assembles a fixed, compatible set of Eclipse S-CORE modules into one Bazel build, proves that they build together, packages runnable examples for several target platforms, and runs cross-module tests.

The workspace is therefore the project’s releaseable baseline and an executable example of how downstream products can combine S-CORE modules.  Its own code is mostly build definitions, packaging/image definitions, test harnesses, showcase applications, automation, and documentation.  The bulk of component implementation code is pulled in as external Bazel repositories.

```text
known_good.json
      │ exact upstream commits + local patches
      ▼
bazel_common/*.MODULE.bazel ──► MODULE.bazel / bzlmod dependency graph
      │
      ├──► showcases ──► package bundles ──► OCI / QNX / platform images ──► Docker or QEMU
      │
      ├──► FIT: Python pytest harness ──► C++ and Rust scenario executables
      │
      └──► ITF: system tests ──► Docker or QEMU image + DLT/SSH checks
```

## The dependency and build model

`MODULE.bazel` is the top-level Bazel module (`score_ref_int`).  It includes generated and shared dependency fragments from `bazel_common/` for:

- the foundational Bazel setup and Python/Rust/GCC/QNX toolchains;
- S-CORE target software and tooling modules;
- image-building dependencies; and
- a few direct dependencies such as Boost, TRLC, Lobster, and the JSON-schema validator.

`known_good.json` is the source of truth for the integrated S-CORE set.  It pins exact commits for target software such as `score_baselibs`, `score_communication`, `score_persistency`, `score_orchestrator`, `score_kyron`, `score_lifecycle_health`, `score_logging`, and `score_time`, plus supporting tooling such as ITF and S-CORE tooling.  It also declares the small compatibility patches in `patches/` and per-module metadata used by quality/test automation.  Generated files such as `bazel_common/score_modules_target_sw.MODULE.bazel` should be updated through the scripts in `scripts/known_good/`, rather than edited by hand.

`.bazelrc` defines the supported configurations:

| Configuration | Target/use |
| --- | --- |
| `linux-x86_64` | Native Linux x86_64 builds, Docker image, FIT/ITF work |
| `qnx-x86_64` | QNX 8 x86_64 cross-build and QEMU image |
| `qnx-aarch64` | QNX 8 AArch64 cross-build/image (QEMU or Raspberry Pi) |
| `eb-aarch64` | Elektrobit corbos Linux for Safety Applications AArch64 |
| `autosd-x86_64` | Red Hat AutoSD x86_64 |
| `itf-qnx-x86_64` | QNX ITF test configuration: QNX build plus QEMU test runner |

The common configuration also fixes platform-sensitive switches for JSON, shared memory, logging/datarouter features, compilers, and Rust toolchains.  These are integration compatibility choices, so changing them can affect many external modules.

## Repository map

| Area | Responsibility |
| --- | --- |
| `bazel_common/` | Shared Bazel module fragments, toolchain declarations, and `score_pkg_bundle`, the reusable tar/package helper. |
| `showcases/` | Runnable examples and the Rust showcase launcher.  The parent `showcases` target packages all showcase binaries/configuration into one deployable bundle. |
| `images/` | Per-platform image assembly: Linux OCI/Docker; QNX Image File System (IFS); EB corbos; and AutoSD. |
| `runners/` | Thin Docker/QEMU launch wrappers shared by image targets. |
| `feature_integration_tests/` | Feature integration tests: scenario-level FIT tests and deployed-system ITF tests. |
| `scripts/tooling/` | Python CLI/library for integration workflow, quality/status reporting, and checkout-related tooling. |
| `scripts/known_good/` | Scripts that derive Bazel dependency overrides and workspace metadata from `known_good.json`. |
| `patches/` | Bazel patches applied to pinned upstream source modules for integration compatibility. |
| `rust_coverage/` | Coverage targets for Rust modules. |
| `docs/` | Sphinx documentation, integration process guidance, release/roadmap material, and verification reports. |
| `.github/workflows/` | CI: builds, platform verification, formatting, generated-file consistency, documentation, and multi-repository security scans. |

## Execution paths

### 1. Select and run a target environment

`./score_starter` is a small Python interactive launcher.  Its entries select a Bazel platform config and run the appropriate `//images/<platform>:run` target, using an isolated `build/<platform>` output base.  It supports Linux Docker, QNX x86_64 and AArch64 QEMU, EB AArch64 QEMU, and AutoSD Docker.

The normal image pipeline is:

1. A `showcases/*/BUILD` target produces a binary and optional configuration/data.
2. `score_pkg_bundle` in `bazel_common/bundlers.bzl` lays out binaries under `bin/`, configs under `configs/`, creates a tarball, and exposes an extracted tree.
3. `//showcases:showcases` combines the CLI and individual examples into a `showcases` package.
4. A platform package under `images/` embeds that package in its native image format.
5. A `runners/` wrapper starts Docker or QEMU.

For example, `//images/linux_x86_64:image` is an OCI image based on Ubuntu 22.04 containing the showcase bundle and datarouter binary/configuration.  `:image_load` imports it as `score_showcases:latest`; `:run` invokes the Docker runner.  `//images/qnx_x86_64:image` aliases the built QNX IFS and its `:run` target invokes the QEMU runner with QNX host tooling.

### 2. Launch showcase applications inside an image

`showcases/cli/main.rs` builds the `//showcases/cli:cli` Rust binary.  On target systems it recursively scans `SCORE_CLI_INIT_DIR` (default `/showcases`) for `*.score.json` descriptors.  A descriptor names an example and the processes it needs.  The CLI offers interactive multi-selection, or non-interactive `--examples <name[,name]|all>`, then starts the configured processes in order, honoring per-process delay, working directory, arguments, and environment variables.

The principal examples are:

- `showcases/standalone/`: communication, Kyron, logging, and time examples;
- `showcases/orchestration_persistency/`: a multi-module orchestration/persistency example; and
- `showcases/simple_lifecycle/`: lifecycle-management example.

### 3. Run feature integration tests (FIT)

FIT is a host-driven, scenario-based test layer.  `feature_integration_tests/test_cases/BUILD` creates two Pytest targets—`fit_rust` and `fit_cpp`—and groups them as `:fit`.

Python test classes provide assertions and orchestration; the scenario executables contain the implementation-specific test actions in `feature_integration_tests/test_scenarios/rust/` and `cpp/`.  The tests choose the executable with Bazel runfiles paths passed as `--rust-target-path` or `--cpp-target-path`.

`FitScenario` (`test_cases/fit_scenario.py`) is the central Python base class.  It selects Rust/C++ build tools, runs commands with a timeout, rejects unexpected success/failure or hangs, filters target-originated log records, and prints selected trace output.  `PersistencyScenario` and the test classes beneath `test_cases/tests/` specialize this harness for persistency and cross-module behaviour.

Typical commands:

```bash
bazel run //feature_integration_tests/test_scenarios/rust:rust_test_scenarios -- --list-scenarios
bazel test --config=linux-x86_64 //feature_integration_tests/test_cases:fit --test_output=streamed
```

### 4. Run integration test framework tests (ITF)

ITF verifies a deployed target environment rather than only a host scenario executable.  `feature_integration_tests/itf/BUILD` builds a single `py_itf_test` with showcase, remote-logging, and SSH checks.

The target selects its execution plugins and artifacts from the platform constraints:

- Linux x86_64: DLT + Docker plugins, loading `//images/linux_x86_64:image_load` and testing `score_showcases:latest`.
- QNX x86_64: DLT + QEMU plugins, booting `//images/qnx_x86_64:image` with the QEMU bridge configuration.

The ITF target is tagged `manual`, so it is deliberately invoked explicitly:

```bash
bazel test --config=linux-x86_64 //feature_integration_tests/itf --test_output=streamed
bazel test --config=itf-qnx-x86_64 //feature_integration_tests/itf --test_output=streamed
```

## Tooling, documentation, and quality

`scripts/tooling/` is a Bazel-packaged Python application.  `//scripts/tooling:tooling` exposes its CLI; `:checkout_repos` and `:recategorize_guidelines` expose workflow tasks; and `:tooling_tests` is the dedicated tooling test target.  Its library supports known-good status/report generation and integration workflow operations.

The root `BUILD` uses the `docs(...)` rule to merge documentation needs from selected external modules with this repository’s `docs/` tree.  `bazel run //:docs_combo_experimental` generates the consolidated documentation.  The long-form integration process explains the intended contribution ladder: pin a module, wire documentation and unit tests, support target platforms, add component/integration tests, reporting, and code-quality checks.

The key validation commands are:

```bash
# Tooling changes
bazel test //scripts/tooling:tooling_tests

# Full FIT suite
bazel test --config=linux-x86_64 //feature_integration_tests/test_cases:fit --test_output=streamed

# Linux deployed-system checks
bazel test --config=linux-x86_64 //feature_integration_tests/itf --test_output=streamed

# Documentation aggregation
bazel run //:docs_combo_experimental
```

## How to make changes safely

- **Change an upstream module version:** edit `known_good.json`, use the known-good generation workflow to refresh derived Bazel fragments/workspace metadata, update Bazel’s lockfile when needed, and validate the impacted platform/test targets.
- **Add a runnable example:** create its Bazel package and `*.score.json` descriptor, add its package files to `//showcases:showcases`, and include it in every target image where it should run.  Add ITF coverage if it must be verified after deployment.
- **Add a FIT scenario:** put the test implementation under `test_scenarios/rust` or `cpp`, then add/extend a Python test under `test_cases/tests/` using the shared scenario harness.
- **Change an image or runner:** test the matching `//images/<platform>:run` target and the corresponding ITF target.  Platform changes should be explicit about their `--config` because compilation and runtime targets vary.
- **Change integration tooling:** run `bazel test //scripts/tooling:tooling_tests` and avoid hand-editing files generated from `known_good.json`.

## Practical starting points

- **Understand the resolved module set:** `known_good.json`, `MODULE.bazel`, then the matching `bazel_common/score_*.MODULE.bazel` fragment.
- **Understand a Linux deployment:** `showcases/BUILD` → `images/linux_x86_64/BUILD` → `runners/docker_x86_64/`.
- **Understand QNX deployment:** `images/qnx_x86_64/BUILD` or `images/qnx_aarch64/` → the corresponding `runners/qemu_*/` wrapper.
- **Understand cross-module behaviour:** `feature_integration_tests/test_cases/BUILD` → `fit_scenario.py` / `persistency_scenario.py` → a Python test and its Rust/C++ scenario.
- **Understand deployment verification:** `feature_integration_tests/itf/BUILD` and its three `test_*.py` files.

In short: this repository is the place where module versions, platform toolchains, packaging, examples, integration tests, and verification evidence meet.  Treat its manifests and generated dependency fragments as the integration contract, and its image/test targets as the proof that contract works on real target environments.
