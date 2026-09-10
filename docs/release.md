# Release delivery

This project publishes two raw Linux x86_64 executables from a semantic-version
tag (for example, `v0.1.0`). A release proves both the build result and the
integrity information that S-CORE consumers later pin.

## Release assets

Each `v*` tag runs `.github/workflows/release.yml` on GitHub-hosted Linux using
Bazelisk. It builds `//:hello_world_c` and `//:hello_world_cpp`, then uploads:

- `hello_world_c-linux-x86_64` and `hello_world_c-linux-x86_64.sha256`
- `hello_world_cpp-linux-x86_64` and `hello_world_cpp-linux-x86_64.sha256`

Each checksum file follows `sha256sum` format and names the corresponding
binary. The workflow uses the repository `GITHUB_TOKEN`; its job has
`contents: write` permission to create the GitHub Release and upload assets.
Repository rules must allow GitHub Actions to create releases with that token.

## Prepare and publish

Run the local checks from this repository on Linux before creating a tag:

```bash
bazel build //:hello_world_c //:hello_world_cpp
mkdir -p /tmp/score-hello-world-release
cp bazel-bin/hello_world_c /tmp/score-hello-world-release/hello_world_c-linux-x86_64
cp bazel-bin/hello_world_cpp /tmp/score-hello-world-release/hello_world_cpp-linux-x86_64
(
  cd /tmp/score-hello-world-release
  sha256sum hello_world_c-linux-x86_64 > hello_world_c-linux-x86_64.sha256
  sha256sum hello_world_cpp-linux-x86_64 > hello_world_cpp-linux-x86_64.sha256
)
scripts/release/verify-release-assets.sh /tmp/score-hello-world-release
```

After master-agent approval and the required GitHub release authority, create
and push a version tag such as `v0.1.0`. Do not publish a release merely to
test the workflow.

## Consumer pinning

Consumers must pin the full tag URL and the hexadecimal SHA-256 from the
matching `.sha256` file. With Bazel `http_file`, use both values:

```starlark
http_file(
    name = "hello_world_c_release",
    urls = ["https://github.com/<owner>/<repo>/releases/download/v0.1.0/hello_world_c-linux-x86_64"],
    sha256 = "<SHA-256 from hello_world_c-linux-x86_64.sha256>",
)
```

Pinning protects reproducibility: changing a release asset without updating
its hash makes Bazel stop rather than execute an unexpected binary.
