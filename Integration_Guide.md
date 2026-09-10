# Adding a Software Repository to S-CORE Reference Integration

This guide explains how to bring another Git repository into the S-CORE Reference Integration workspace.  The goal is to make your software part of the reproducible, pinned Bazel module set, then integrate only as far as its role requires: a library may only need to build; a runnable component may also need showcases, images, and deployed-system tests.

## Integration overview

```text
Your Git repository
      │ Bazel module + targets
      ▼
S-CORE Bazel registry
      │ module can be resolved
      ▼
known_good.json
      │ exact commit, patches, integration metadata
      ▼
generated bazel_common/*.MODULE.bazel fragment
      │ git_override / local_path_override
      ▼
MODULE.bazel dependency graph
      │
      ├── build and unit-test in the shared workspace
      ├── package into showcase/image, when runnable
      └── validate with FIT and ITF, when applicable
```

## 1. Prepare your repository

Your repository should be an independently buildable Bazel **bzlmod** module.  At its root, add a `MODULE.bazel` with a stable module name.  S-CORE modules conventionally use `score_<name>`:

```starlark
module(name = "score_my_software")
```

The repository should expose clear Bazel targets for the parts it provides:

- libraries used by other modules;
- binaries or deployable artifacts, if it runs on a target system;
- unit tests; and
- package/configuration files, if it will be put in an S-CORE image.

Before integration, make sure the module builds and its own tests pass on every platform you intend to claim support for.  The integration documentation identifies Linux `x86_64`, QNX 8 `x86_64`, Red Hat AutoSD `x86_64`, and EB corbos Linux for Safety Applications `aarch64` as the supported target platforms.

## 2. Make the module resolvable

The standard path is to publish/register the module in the S-CORE Bazel registry.  The integration expects a `bazel_dep(name = "score_my_software")` to resolve, and then pins that module to an exact Git commit via `git_override`.

Use an immutable commit SHA for integration.  Do not point the integrated version at a moving branch such as `main`.

## 3. Add a pinned entry to `known_good.json`

`known_good.json` is the source of truth for the integrated module set.  Add your module under:

- `modules.target_sw` for runtime/product software; or
- `modules.tooling` for build, testing, documentation, or developer tooling.

Example for a Rust runtime module:

```json
"score_my_software": {
  "repo": "https://github.com/your-org/my-software.git",
  "hash": "<full-commit-sha>",
  "bazel_patches": [],
  "metadata": {
    "code_root_path": "//src/...",
    "langs": ["rust"]
  }
}
```

Use `langs: ["cpp"]` for C++ modules, or both where appropriate.  Add module-specific test configuration, test exclusions, coverage configuration, or Bazel patches only when they are necessary and documented.  Place any required compatibility patch in `patches/<module>/` and refer to it through `bazel_patches`.

## 4. Generate the Bazel dependency configuration

Do **not** manually edit generated files such as `bazel_common/score_modules_target_sw.MODULE.bazel`.  Generate the Git-pinned configuration from `known_good.json`:

```bash
python3 scripts/known_good/update_module_from_known_good.py --override-type git
```

For a multi-repository development checkout, generate local path overrides instead:

```bash
python3 scripts/known_good/update_module_from_known_good.py --override-type local_path
```

The latter lets the integration build your local clone in place of the pinned remote revision.  You can return to the normal pinned Git configuration by running the first command again.

If you use the complete multi-module development workspace, also refresh its metadata:

```bash
python3 scripts/known_good/known_good_to_workspace_metadata.py
```

## 5. Integrate only the capabilities your software needs

### Library-only module

For a library, it may be sufficient to resolve it through bzlmod, make the appropriate targets depend on it, and ensure its tests work in the shared platform configurations.

### Runnable software or example

For an executable component, add the full delivery path:

1. Create a Bazel package for the executable and its configuration.
2. Add a `*.score.json` descriptor so the Rust showcase CLI can discover and launch it.
3. Include its package files in `//showcases:showcases`.
4. Include that showcase package in each relevant `images/<platform>/` definition.
5. Check it can run through the platform’s `//images/<platform>:run` target.

The showcase CLI scans `/showcases` (or `SCORE_CLI_INIT_DIR`) for `*.score.json` files.  A descriptor supplies the example name, processes, arguments, environment, working directory, and optional startup delays.

### Integration test coverage

Add coverage at the appropriate level:

- **FIT (Feature Integration Tests):** scenario implementation in `feature_integration_tests/test_scenarios/rust/` or `cpp/`, with a Pytest test under `feature_integration_tests/test_cases/tests/`.  The shared `FitScenario` harness runs the scenario and verifies return status, timeouts, and logs.
- **ITF (Integration Test Framework):** add deployed-system checks under `feature_integration_tests/itf/` when the software needs to be verified inside its Docker or QEMU image (for example, process deployment, SSH access, DLT logs, or cross-component communication).

## 6. Validate the integration

Choose commands based on the scope of your software.  Examples:

```bash
# Build your module in the integration configuration
bazel build --config=linux-x86_64 @score_my_software//...

# Run scenario-level feature integration tests
bazel test --config=linux-x86_64 //feature_integration_tests/test_cases:fit --test_output=streamed

# Verify a deployed Linux image
bazel test --config=linux-x86_64 //feature_integration_tests/itf --test_output=streamed

# Verify a deployed QNX x86_64 image
bazel test --config=itf-qnx-x86_64 //feature_integration_tests/itf --test_output=streamed

# Build the consolidated documentation when docs are affected
bazel run //:docs_combo_experimental
```

Always state the exact Bazel target and `--config` you validated.  Platform configurations select different toolchains and runtime images, so a successful Linux build is not evidence that the QNX or automotive targets work.

## Repository checklist: `integration_process`

The authoritative repository checklist is the Sphinx documentation at:

- [`docs/integration_process/integration_process.rst`](docs/integration_process/integration_process.rst)
- [`docs/integration_process/checklist.rst`](docs/integration_process/checklist.rst)

The process is intentionally incremental.  Work through these stages in order, stopping where your module’s scope ends:

1. **Add the module** — register/pin it through `known_good.json` and generated Bazel dependency configuration.
2. **Documentation** — make the component’s documentation part of the consolidated documentation set.
3. **Unit tests** — ensure its existing tests participate and identify any justified platform-specific setup.
4. **Platforms** — make the component build and, if relevant, run on the required supported platforms.
5. **Component tests** — add focused verification for the component’s own observable behavior.
6. **Integration tests** — add FIT and/or ITF coverage for interactions with other S-CORE modules and target environments.
7. **Reporting** — contribute needed verification, unit-test, coverage, and status evidence.
8. **Code quality** — satisfy formatting, generated-file consistency, lockfile, security, and CI quality gates.

The complete process and its detailed requirements are in `docs/integration_process/step_1_add_module.rst` through `step_8_code_quality.rst`; consult them before opening an integration pull request.

## Pre-PR handoff

Before proposing the change, make sure the pull request clearly records:

- the added module name, remote URL, and exact pinned commit;
- any patches and why they are needed;
- which platforms, images, showcases, FIT scenarios, and ITF checks are affected;
- commands run, including the Bazel configuration; and
- any intentional coverage or platform limitations.

This keeps the reference integration reproducible and makes it clear what evidence proves the new module works with the rest of S-CORE.

# Linux image and Docker run explained(primitive not full)
For Linux, Bazel builds your binary, turns the showcase files into tar archives, then creates an OCI image
  that Docker loads and runs.

  The path is:

  your binary target
  → score_pkg_bundle
  → //showcases:showcases_pkg_tar
  → //images/linux_x86_64:image
  → //images/linux_x86_64:image_load
  → Docker image: score_showcases:latest
  → Docker container running /showcases/bin/cli

  Start from the repository root:

  cd /home/locz/Prj/F_SCore/Repo/SCore_reference_integration

  You need Bazel/Bazelisk, Docker Engine running, and permission to use Docker:

  docker version
  docker ps

  If docker ps reports a permission error, your Linux user likely needs Docker-group access (then log out and
  in after adding it).

  Build the Linux image:

```
  bazel build --config=linux-x86_64 //images/linux_x86_64:image
```

  This does not start Docker. It compiles the required binaries and creates the OCI image artifact in Bazel’s
  output tree.

  To load that image into Docker:
```
  bazel run --config=linux-x86_64 //images/linux_x86_64:image_load
```

  That registers the image with Docker under:

  score_showcases:latest

  Verify it exists:

```
  docker images score_showcases
```

  Then run it through the project’s normal launcher:

```
  bazel run --config=linux-x86_64 //images/linux_x86_64:run
```

  That target does both the image-loading step and this effective Docker command:

```
  docker run --rm -it score_showcases:latest \
    bash -c "/showcases/bin/cli; exec bash"
```

  So you get the S-CORE showcase CLI first; after it exits, you get an interactive shell in the container.

  Useful commands once inside the container:

```
  ls -R /showcases
  /showcases/bin/cli
  /showcases/bin/cli --examples all
```

  After you add your own binary to the showcase bundle, it should normally appear at:

  /showcases/bin/<your-binary>

  and its CLI descriptor at a path below:

  /showcases/configs/

  The CLI scans /showcases recursively for *.score.json, so it can discover your example automatically when
  that descriptor is packaged.

  For fast iteration, rebuild after source or package-definition changes:

```
  bazel run --config=linux-x86_64 //images/linux_x86_64:run
```

  Bazel caches unchanged work, so it generally rebuilds only what changed.

# Integrate new binary directly
Yes. You can package a prebuilt Linux binary into the existing showcase image without building its source
  through Bazel.

  The simplest approach is to store the binary in this repository, expose it as a Bazel file, and include it
  in a showcase bundle.

  Example layout:

  showcases/prebuilt/
  ├── BUILD
  ├── my_binary
  └── my_binary.score.json

  showcases/prebuilt/BUILD:

```
  load("//bazel_common:bundlers.bzl", "score_pkg_bundle")

  exports_files([
      "my_binary",
      "my_binary.score.json",
  ])

  score_pkg_bundle(
      name = "my_binary_showcase",
      bins = [":my_binary"],
      config_data = [":my_binary.score.json"],
      package_dir = "prebuilt",
  )
```

  showcases/prebuilt/my_binary.score.json:

```
  {
    "name": "My Binary Demo",
    "description": "Runs a prebuilt Linux binary.",
    "apps": [
      {
        "path": "/showcases/bin/my_binary",
        "args": [],
        "env": {},
        "delay": 0
      }
    ]
  }
```

  Then add its package files to showcases/BUILD:

```
  other_package_files = [
      # Existing packages...
      "//showcases/prebuilt:my_binary_showcase_pkg_files",
  ]
```

  Build and launch:

```
  bazel run --config=linux-x86_64 //images/linux_x86_64:run
```

  The binary is copied into the Docker image as /showcases/bin/my_binary; the existing CLI discovers the JSON
  descriptor and can launch it.

  Important requirements:

  - It must be a Linux x86_64 executable, since this image targets Linux x86_64.
  - It needs execute permission in Git locally, though the bundle also applies executable permissions.
  - If dynamically linked, all required shared libraries must exist in the image’s Ubuntu 22.04 base. A
    statically linked binary is often simpler for this approach.

  - Any config files, models, certificates, or other runtime resources must also be added through
    custom_layout.

  - You should still add an ITF test if “the binary starts and works inside Docker” is an integration
    requirement.

  For a binary hosted outside this repository, you can also download a pinned release artifact with a checksum
  during Bazel setup, but committing or otherwise supplying the exact binary artifact is the easiest first
  implementation.


# Build dev repo with integration env
Git repository
  → Bazel fetches its source as @score_my_software
  → Bazel builds its targets with linux-x86_64 config
  → showcase package copies the built binary/configuration
  → Linux OCI image embeds the package
  → Docker runs the completed image

  For this, your repository needs to be a Bazel module with a MODULE.bazel and exported targets, for example:

  module(name = "score_my_software")

  Then add it to known_good.json:

  "score_my_software": {
    "repo": "https://github.com/your-org/my-software.git",
    "hash": "<exact-commit-sha>",
    "bazel_patches": [],
    "metadata": {
      "code_root_path": "//src/...",
      "langs": ["cpp"]
    }
  }

  Generate the dependency configuration:

  python3 scripts/known_good/update_module_from_known_good.py --override-type git

  After that, your project’s binary is addressable from this workspace, for example:

  "@score_my_software//apps:my_binary"

  You package that label into a showcase using score_pkg_bundle, add the generated package files to //
  showcases:showcases, and build/run the existing Docker image:

  bazel run --config=linux-x86_64 //images/linux_x86_64:run

  Important distinction: Docker is not the build environment here. Bazel fetches and compiles your source on
  the host using the configured Linux toolchain; Docker receives the final packaged binary and runs it.

  For active development, clone your repository locally and switch to:

  python3 scripts/known_good/update_module_from_known_good.py --override-type local_path

  That makes Bazel build your local source checkout while preserving the same showcase/Docker packaging flow.