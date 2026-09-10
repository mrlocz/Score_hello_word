# Repository Guidelines

## Project Structure & Scope

This repository documents the integration of a small runnable software component into the Eclipse S-CORE reference-integration workspace; it does not currently contain the component source or Bazel files. Start with `README.md` for scope, `Integration_Guide.md` for the integration workflow, and `SCore_ref_integration.md` for the reference workspace architecture. Keep cross-references relative, for example `./Integration_Guide.md`.

When implementation is added, keep Bazel metadata at the repository root (`MODULE.bazel`, `BUILD`) and place runnable examples under a focused package such as `showcases/<example>/`. A package normally contains a `BUILD` file, executable, and `<example>.score.json` descriptor.

## Build, Test, and Development Commands

Commands below run from the *SCore_reference_integration* checkout after this module has been integrated:

```bash
# Build the integrated module for native Linux
bazel build --config=linux-x86_64 @score_my_software//...

# Run scenario-level feature integration tests
bazel test --config=linux-x86_64 //feature_integration_tests/test_cases:fit --test_output=streamed

# Run deployed Linux-image checks
bazel test --config=linux-x86_64 //feature_integration_tests/itf --test_output=streamed
```

Use the platform configuration appropriate to the change; Linux validation does not cover QNX or automotive targets. Regenerate dependency overrides from `known_good.json` rather than editing generated `bazel_common/*.MODULE.bazel` files.

## Documentation Style

Write concise Markdown with sentence-case headings, fenced `bash` blocks for commands, and backticks for paths, targets, options, and module names. Describe commands with their working directory and intended platform. Use precise Bazel labels such as `//images/linux_x86_64:run` and stable module names such as `score_my_software`.

## Testing & Integration Guidance

For runnable software, document its `*.score.json` descriptor, image packaging, and the exact build/test targets validated. Add FIT coverage for host-driven scenarios and ITF coverage when deployed-image behavior matters. Record each command and `--config` in the change or pull request.

## Commits & Pull Requests

The available history uses short, imperative summaries (for example, `Initial commit`); follow that style: `Add Linux showcase descriptor`. Keep commits focused. Pull requests should explain the integration purpose, exact pinned commit and patches (if applicable), affected platforms/images, and validation commands. Link the relevant issue and include logs or screenshots only when they clarify runtime behavior.
