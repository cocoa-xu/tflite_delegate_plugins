# Puts LiteRT's tflite build into this one, downloading the sources when the
# caller has not supplied a tree. LiteRT 2.4.0's CMake build is TensorFlow-free
# by default and fetches only the few header-only TensorFlow files it needs via
# Findtensorflow_headers.cmake.

# neon2sse, which only x86 targets pull in, declares a cmake_minimum_required
# that CMake 4 refuses outright. This has to be set before TFLite is added.
set(CMAKE_POLICY_VERSION_MINIMUM 3.5 CACHE STRING "" FORCE)

if(LITERT_SOURCE_DIR STREQUAL "")
  include(FetchContent)
  # DOWNLOAD_EXTRACT_TIMESTAMP arrived in CMake 3.24; older versions read it as
  # another URL entry and fail with "At least one entry of URL is a path".
  set(_tflite_fetch_extra "")
  if(CMAKE_VERSION VERSION_GREATER_EQUAL 3.24)
    set(_tflite_fetch_extra DOWNLOAD_EXTRACT_TIMESTAMP TRUE)
  endif()
  FetchContent_Declare(litert
    URL "https://github.com/google-ai-edge/LiteRT/archive/refs/tags/v${LITERT_VER}.zip"
    ${_tflite_fetch_extra}
  )
  FetchContent_MakeAvailable(litert)
  set(LITERT_SOURCE_DIR "${litert_SOURCE_DIR}" CACHE PATH "" FORCE)
endif()

if(NOT EXISTS "${LITERT_SOURCE_DIR}/tflite/CMakeLists.txt")
  message(FATAL_ERROR
    "No TFLite sources under LITERT_SOURCE_DIR=${LITERT_SOURCE_DIR}")
endif()

# LiteRT sets CMAKE_CXX_STANDARD itself (20 today). That governs C++ but not
# Objective-C++, so a .mm left at 17 while the archives around it are at 20
# fails to link on abseil's source_location overloads.
file(STRINGS "${LITERT_SOURCE_DIR}/tflite/CMakeLists.txt" _litert_std_line
     REGEX "^set\\(CMAKE_CXX_STANDARD [0-9]+\\)")
if(NOT _litert_std_line)
  message(FATAL_ERROR
    "LiteRT's CMakeLists no longer sets CMAKE_CXX_STANDARD, so the standard "
    "the Objective-C++ sources have to match cannot be read off it.")
endif()
string(REGEX MATCH "[0-9]+" LITERT_CXX_STANDARD "${_litert_std_line}")
set(CMAKE_CXX_STANDARD ${LITERT_CXX_STANDARD})
set(CMAKE_OBJCXX_STANDARD ${LITERT_CXX_STANDARD})
message(STATUS "LiteRT builds at C++${LITERT_CXX_STANDARD}; Objective-C++ follows")

set(TFLITE_ENABLE_GPU ON CACHE BOOL "" FORCE)
set(TFLITE_ENABLE_XNNPACK OFF CACHE BOOL "" FORCE)
if(APPLE AND TFLITE_PLUGINS_METAL)
  set(TFLITE_ENABLE_METAL ON CACHE BOOL "" FORCE)
else()
  set(TFLITE_ENABLE_METAL OFF CACHE BOOL "" FORCE)
endif()

add_subdirectory(
  "${LITERT_SOURCE_DIR}/tflite"
  "${CMAKE_BINARY_DIR}/tflite"
  EXCLUDE_FROM_ALL
)

# TFLite ships find-modules for its own dependencies (protobuf among them);
# consumers need them on the module path to reuse the same versions.
list(APPEND CMAKE_MODULE_PATH "${LITERT_SOURCE_DIR}/tflite/tools/cmake/modules")

# Where TFLite's own build leaves the headers its sources include by bare name.
# fp16 is fetched by the GPU path and included as "fp16.h" from the Core ML
# sources, which have no CMake target upstream to carry the path for them.
set(TFLITE_GENERATED_INCLUDE_DIRS
  "${LITERT_SOURCE_DIR}"
  "${TENSORFLOW_HEADERS_INCLUDE_DIR}"
  "${CMAKE_BINARY_DIR}/flatbuffers/include"
  "${CMAKE_BINARY_DIR}/abseil-cpp"
  "${CMAKE_BINARY_DIR}/fp16_headers/include"
  # The GPU sources include these by bare name (<CL/cl.h>, <EGL/egl.h> and so
  # on). TFLite fetches them but carries the paths only on its own targets, and
  # opengl/egl put theirs under api/ rather than include/.
  "${CMAKE_BINARY_DIR}/opencl_headers"
  "${CMAKE_BINARY_DIR}/vulkan_headers/include"
  "${CMAKE_BINARY_DIR}/opengl_headers/api"
  "${CMAKE_BINARY_DIR}/egl_headers/api"
)
