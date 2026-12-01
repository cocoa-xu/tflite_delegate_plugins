# TFLite's OpenCL delegate defines both plugin entry points itself. Compiling
# it through plugin_adaptor.cc strips TFL_STATIC_LIBRARY_BUILD so the entry
# points stay visible under -fvisibility=hidden, and lets the linker resolve
# them directly rather than pulling the hidden copy out of libtensorflow-lite.a.
tflite_plugin_add_library(tflite_opencl_delegate
  SOURCES plugin_adaptor.cc
)

# TFLite compiles its GPU sources with these. Without the first, delegate.cc
# reaches for a GL fallback that is not built here; without the second it wants
# X11 headers.
target_compile_definitions(tflite_opencl_delegate PRIVATE CL_DELEGATE_NO_GL EGL_NO_X11)

