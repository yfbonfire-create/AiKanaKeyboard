#!/usr/bin/env python3
"""Stage our native target in the pinned official Mozc source tree."""
from pathlib import Path
import shutil
import sys

root = Path(__file__).resolve().parent
source = Path(sys.argv[1]).resolve() / 'src'

def replace_once(path: Path, old: str, new: str) -> None:
    text = path.read_text()
    if text.count(old) != 1:
        raise SystemExit(f'Unexpected pinned source: {path}: {old[:70]}')
    path.write_text(text.replace(old, new))

replace_once(source / 'base/BUILD.bazel',
             'android = ["--target_platform=Android"],',
             'android = ["--target_platform=Android"],\n               ios = ["--target_platform=iOS"],')
replace_once(source / 'BUILD.bazel',
             'ios = [\n            "MOZC_USE_MOZC_TESTING",\n        ],',
             'ios = [\n            "MOZC_USE_MOZC_TESTING",\n            "MOZC_BUILD",\n        ],')
apple = '''apple_cc_configure = use_extension(
    "@build_bazel_apple_support//crosstool:setup.bzl",
    "apple_cc_configure_extension",
)
use_repo(apple_cc_configure, "local_config_apple_cc", "local_config_apple_cc_toolchains")
register_toolchains("@local_config_apple_cc_toolchains//:all")
'''
replace_once(source / 'MODULE.bazel', 'register_toolchains("@local_config_cc//:all")',
             apple + '\nregister_toolchains("@local_config_cc//:all")')
for name in ['aikana_mozc_bridge.h', 'aikana_mozc_bridge.cc',
             'aikana_mozc_smoke.cc', 'aikana_bundle.bzl']:
    shutil.copy2(root / name, source / 'ios' / name)
with (source / 'ios/BUILD.bazel').open('a') as f:
    f.write('''
load("//:build_defs.bzl", _aikana_cc_binary = "mozc_cc_binary")
load(":aikana_bundle.bzl", "aikana_static_inputs")
mozc_cc_library(
    name = "aikana_native_bridge",
    srcs = ["aikana_mozc_bridge.cc"],
    hdrs = ["aikana_mozc_bridge.h"],
    deps = [
        "//base:system_util",
        "//data_manager",
        "//engine:engine",
        "//protocol:commands_cc_proto",
        "//protocol:config_cc_proto",
        "//session:session_handler",
    ],
)
_aikana_cc_binary(
    name = "aikana_native_smoke",
    srcs = ["aikana_mozc_smoke.cc"],
    deps = [":aikana_native_bridge"],
)
aikana_static_inputs(
    name = "aikana_native_inputs",
    library = ":aikana_native_bridge",
)
platform(
    name = "aikana_native_ios_arm64",
    constraint_values = [
        "@platforms//os:ios",
        "@platforms//cpu:aarch64",
        "@build_bazel_apple_support//constraints:apple",
        "@build_bazel_apple_support//constraints:device",
    ],
)
''')
print('Pinned upstream patched; real engine, smoke test and complete archive targets staged')
