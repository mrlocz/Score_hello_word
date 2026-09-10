# Local development guide

## Prerequisites

Work on Linux with a POSIX shell, [Bazelisk](https://github.com/bazelbuild/bazelisk) (or Bazel 9.1.1), GCC for C, and G++ for C++. Confirm the tools are available:

```bash
bazel --version
gcc --version
g++ --version
```

## Project and target map

`MODULE.bazel` defines the `score_hello_world` bzlmod module. The root `BUILD` file exposes the runnable targets and their lifecycle tests:

- `//:hello_world_c` builds `src/c/hello_world.c`.
- `//:hello_world_cpp` builds `src/cpp/hello_world.cpp`.
- `//:hello_world_c_test` and `//:hello_world_cpp_test` verify startup output and SIGTERM shutdown.

Bazel labels use `//` for the repository root and `:` to separate a package from a target. This makes build dependencies unambiguous and lets the same target be addressed locally or by another Bazel module.

## Build, test, and run

From the repository root, build and test everything:

```bash
bazel build //...
bazel test //... --test_output=errors
```

Run either program after a successful build:

```bash
./bazel-bin/hello_world_c
./bazel-bin/hello_world_cpp
```

The programs print `Hello from C` or `Hello from C++`, then continue running. Press Ctrl+C to send SIGINT and stop the foreground program. To verify SIGTERM manually, run it in the background and terminate its process ID:

```bash
./bazel-bin/hello_world_c & process_id=$!
kill -TERM "$process_id"
wait "$process_id"
```

Both signals set a signal-safe stop flag. The main loop wakes from `pause()`, observes that flag, and returns normally with exit code 0. The tests use the same lifecycle: start the program, assert its exact flushed greeting, send SIGTERM, and require successful termination.
