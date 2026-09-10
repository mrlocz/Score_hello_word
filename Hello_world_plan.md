# Plan: Coordinated C/C++ Hello-World S-CORE Integration

## Summary

Build `score_hello_world` as a Linux x86_64 Bazel module with two long-running showcase programs: `hello_world_c` and `hello_world_cpp`. Each prints a fixed startup message (`Hello from C` / `Hello from C++`), handles SIGINT/SIGTERM, and exits successfully. Publish both executables plus SHA-256 files in GitHub Releases from this repository. Integrate source-built and release-binary variants into a later-provided S-CORE reference-integration checkout.

This is a learning-oriented project: each handoff records why the step exists, the expected artifacts, and commands that prove completion.

## Master-Agent Orchestration

The master agent owns sequencing, integration decisions, and final acceptance. It creates `IMPLEMENTATION_PLAN.md` from this plan before delegation. That file is the shared process record.

- Create dedicated sessions for Agents 1–3 using the task briefs below.
- Assign exclusive file ownership; agents must not modify another agent’s owned files.
- Require each agent to update only its assigned entry in `## Agent Progress` after each milestone and before handoff, then notify the master with changed paths, commands run, results, and blockers.
- Review each handoff before opening its dependent task. Resolve merge conflicts or scope changes centrally.
- Do not start Agent 3 until a S-CORE checkout path is supplied and Agent 2 has published a test release.
- Finalize only after all acceptance checks pass; record exact versions, SHA-256 values, Bazel configurations, and image-run evidence.
- Each agents need its own AGENT_x.md, record the process journal, status. Each agent when in doubt shall stop and ask question if unclear/in doubt, no assumption. The master agent when monitor the status, ask user for guideline, help, info then provide information to sub agent to continue working

`IMPLEMENTATION_PLAN.md` must contain this initial status section:

| Agent | State | Current milestone | Evidence / blocker |
|---|---|---|---|
| Master | In progress | Establish workspace and handoffs | — |
| Agent 1 — module | Pending | Create and validate source-built executables | — |
| Agent 2 — release | Blocked by Agent 1 | Publish signed-checksum release workflow | — |
| Agent 3 — S-CORE | Blocked by release + checkout | Wire source and release variants into Linux showcase | — |

Allowed states: `Pending`, `In progress`, `Blocked`, `Ready for review`, `Complete`. Each status update includes a UTC timestamp and a one-line next action.

## Agent 1 Brief — Local Module and Runtime

**Owned paths:** root `MODULE.bazel` and `BUILD`, `src/c/`, `src/cpp/`, `tests/`, `README.md`.

- Add bzlmod module `score_hello_world` and Bazel targets named `hello_world_c` and `hello_world_cpp`.
- Implement independent C and C++ processes. On startup, print exactly `Hello from C` or `Hello from C++` to stdout, flush output, remain alive, and exit code 0 when receiving SIGINT or SIGTERM.
- Add `sh_test` targets that start each executable, assert the exact greeting, send SIGTERM, and assert clean termination.
- Add local learner documentation: prerequisites (Bazelisk, C/C++ compiler, Linux shell), target map, build/test/run commands, and a short explanation of Bazel labels and signal handling.
- Handoff only when `bazel build //...` and `bazel test //...` pass. Report target names and produced executable paths to the master.

## Agent 2 Brief — GitHub Release Delivery

**Owned paths:** `.github/workflows/`, `scripts/release/`, release-focused README sections. Do not change source targets.

- Consume Agent 1’s confirmed executable paths. Add a tag-triggered GitHub Actions workflow for `v*` tags on Linux x86_64.
- Build both binaries with Bazel, name artifacts `hello_world_c-linux-x86_64` and `hello_world_cpp-linux-x86_64`, generate separate `.sha256` files, and attach all four files to the same GitHub Release.
- Add a local verification script that calculates SHA-256 and compares it to the matching checksum file.
- Document the release procedure, required GitHub token permissions, and how consumers pin a version and checksum.
- Handoff only after workflow syntax validation and local checksum verification of release-layout artifacts. The master publishes/observes a test release before Agent 3 begins.

## Agent 3 Brief — S-CORE Showcase Integration

**Owned scope:** only files in the supplied `SCore_reference_integration` checkout; do not edit this component repository.

- First record the supplied checkout path and confirm its working tree state. Read its `AGENTS.md`, `Integration_Guide.md`, and existing Linux showcase/image targets before editing.
- Register the source module through `known_good.json` and the repository’s prescribed generation script; never hand-edit generated `bazel_common/*.MODULE.bazel` files.
- Add source-built C and C++ showcase entries and descriptors. Add distinct prebuilt-release entries that fetch the four GitHub Release assets with Bazel’s `http_file` repository rule, pin the release URLs and SHA-256 values, and package the verified executable files.
- Add all four examples to the Linux x86_64 showcase/image only. Use clear CLI names: `hello-world-c`, `hello-world-cpp`, `hello-world-c-release`, and `hello-world-cpp-release`.
- Handoff only after the Linux image builds and each example starts through the showcase CLI, prints its expected greeting, remains running, and stops cleanly.

## Validation and Learning Acceptance

- Local: `bazel build //...`; `bazel test //...`; manually run each binary and stop it with Ctrl+C.
- Release: verify both published binary checksums against their `.sha256` files.
- S-CORE: run `bazel build --config=linux-x86_64 //images/linux_x86_64:image`, then `bazel run --config=linux-x86_64 //images/linux_x86_64:run`; launch all four CLI examples non-interactively and capture their startup output.
- The master adds a short “What was learned” section to `IMPLEMENTATION_PLAN.md`: Bazel module resolution, C/C++ target builds, signal-safe processes, release integrity, and source-vs-prebuilt deployment.

## Assumptions

- Linux x86_64 Docker is the only v1 platform; FIT, ITF, QNX, EB, and AutoSD are intentionally excluded.
- GitHub Releases are published from this repository under semantic-version tags.
- The S-CORE reference-integration checkout is external and must be supplied before Agent 3 starts.
- No public CLI arguments or configuration are introduced in v1; the fixed messages are the runtime contract.
