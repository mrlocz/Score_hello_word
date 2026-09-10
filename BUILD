load("@rules_shell//shell:sh_test.bzl", "sh_test")
load("@rules_cc//cc:defs.bzl", "cc_binary")

package(default_visibility = ["//visibility:public"])

cc_binary(
    name = "hello_world_c",
    srcs = ["src/c/hello_world.c"],
)

cc_binary(
    name = "hello_world_cpp",
    srcs = ["src/cpp/hello_world.cpp"],
)

sh_test(
    name = "hello_world_c_test",
    srcs = ["tests/hello_world_c_test.sh"],
    args = ["$(rootpath :hello_world_c)"],
    data = [":hello_world_c"],
)

sh_test(
    name = "hello_world_cpp_test",
    srcs = ["tests/hello_world_cpp_test.sh"],
    args = ["$(rootpath :hello_world_cpp)"],
    data = [":hello_world_cpp"],
)
