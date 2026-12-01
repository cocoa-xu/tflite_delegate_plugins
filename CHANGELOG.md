# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[semantic versioning](https://semver.org/).

Note that the LiteRT version a release was built against is independent of this
project's version, and is named in the release notes rather than in any
filename. Upstream provides no binary-stable delegate interface, so a plugin is
only valid for a host built from the same LiteRT release, which is the number
`tflite_beam:tflite_version/0` answers.

## [0.2.0] - 2026-12-01

Built against LiteRT 2.4.0. Pairs with `tflite_beam` 1.2.0 and later (`tflite_beam:tflite_version/0` answers `<<"2.4.0">>`).

### Changed

- Upgraded `LITERT_VER` from `2.2.0` to `2.4.0`.
- Dropped the full TensorFlow source download (`TFLITE_VER` / `TENSORFLOW_SOURCE_DIR`) and the Eigen GitLab mirror override: LiteRT 2.4.0 fetches only the header-only TensorFlow files it needs via `Findtensorflow_headers.cmake` and downloads Eigen from `mirror.tensorflow.org` by default.
- Added `TFLITE_PLUGINS_USE_CCACHE` (`auto` by default) to `CMakeLists.txt`, enabled `CMAKE_OBJCXX_COMPILER_LAUNCHER=ccache` on macOS CI, scoped CI ccache keys to `LITERT_VER` and runner image, and migrated the retired `macos-14` runner to `macos-15`.

### Removed

- Deleted `cmake/UpstreamPatches.cmake`: LiteRT 2.4.0 fixed both the inverted `strcmp` option checks in the OpenCL delegate and the null-pointer guard in `TfLiteGpuDelegateV2Delete`. `plugins/opencl/plugin_adaptor.cc` now simply undefines `TFL_STATIC_LIBRARY_BUILD` before including upstream's `delegate.cc` to keep both entry points visible.
- Removed the `absl::log` link workaround and the duplicated Metal source list and `flatc` rule from `cmake/UpstreamFixups.cmake`: LiteRT 2.4.0 links `absl::log` into `tensorflow-lite` and builds `metal_delegate` directly. Only the `inference_context_generated.h` path symlink and `metal_delegate`'s absl/fp16 dependencies remain.

## [0.1.0] - 2026-08-26

Built against LiteRT 2.2.0. A plugin only loads into a host built from the same
release, so this pairs with tflite_beam 1.0.0-rc1 and later, not with the 0.x
line, which was built from TensorFlow's `tensorflow/lite` instead.


### Added

- OpenCL GPU delegate plugin for macOS and Linux, on x86_64 and aarch64.
- Metal delegate plugin for macOS. TFLite's Metal delegate exports no plugin
  ABI, so `plugins/metal/plugin_adaptor.mm` supplies one; it must be
  Objective-C++ because `metal_delegate.h` imports `Metal/Metal.h`.
- Core ML delegate plugin for macOS, **off by default**. It builds, loads and
  computes correctly, but upstream's delegate accepts only operator version 1
  and only float32, so it delegates no nodes from any current model. The build
  generates 33 coremltools protobuf definitions and compiles the 19 delegate
  sources that upstream provides no CMake target for. See
  [`docs/coreml.md`](docs/coreml.md).
- `scripts/verify_plugin.sh`, run in CI on every target: fails the build unless
  exactly the two plugin entry points are exported and nothing but system
  libraries is linked.
- `test/load_plugin.c`, which opens a plugin the way TFLite's loader does and
  exercises both entry points, including the case where no device is present.
  With `--reject-unknown-options` it also asserts that an adaptor we wrote
  refuses an option it does not know.

- [`docs/arm-sbc.md`](docs/arm-sbc.md): measurements on two ARM boards. The
  OpenCL plugin needs nothing board-specific to reach **2.25x** on an RK3588's
  Mali-G610, with
  output matching the CPU, given a panthor kernel and `RUSTICL_ENABLE=panthor`.
  A Raspberry Pi 5 has no OpenCL device available today, for packaging reasons
  documented there. Also records why the RK3588's NPU is not usable through
  TFLite yet.

### Fixed

TFLite's OpenCL delegate tested every option key with a bare `strcmp` and so
acted on the mismatches instead of the matches, which meant an invented key was
accepted and a real one landed in the next field along. Options passed to the
plugin now do what they say. The correction is applied to a copy of upstream's
source at configure time and lives in `cmake/UpstreamPatches.cmake`. A second
patch used to sit beside it, teaching Core ML's Neural Engine check to see Apple
silicon; LiteRT does that upstream, so it was deleted rather than carried.

`cmake/UpstreamFixups.cmake` holds the rest of what this build has to smooth
over, each explained at the point it is applied. One of them is not a defect but
a version window: the release this builds against was tagged before the change
that gives `tensorflow-lite` its absl logging dependency, so a shared library
linked against it needs that spelled out. Still open against LiteRT 2.2.0.
