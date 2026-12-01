# Defects in LiteRT's own CMake build, worked around here.

# LiteRT 2.4.0 builds the metal_delegate target cleanly, except for two gaps:
#   1. Its flatc rule writes inference_context_generated.h under
#      tensorflow/lite/delegates/gpu/metal/, while inference_context.h includes
#      tflite/delegates/gpu/metal/inference_context_generated.h.
#   2. metal_delegate omits its absl link libraries and fp16_headers include
#      directory, relying on callers linking the whole runtime together.
function(tflite_fixup_metal_delegate)
  if(NOT APPLE OR NOT TARGET metal_delegate)
    return()
  endif()

  set(_upstream_metal_gen "${CMAKE_BINARY_DIR}/tflite/tensorflow/lite/delegates/gpu/metal")
  set(_compat_metal_parent "${CMAKE_BINARY_DIR}/tflite/tflite/delegates/gpu")
  file(MAKE_DIRECTORY "${_upstream_metal_gen}" "${_compat_metal_parent}")
  if(NOT EXISTS "${_compat_metal_parent}/metal")
    file(CREATE_LINK "${_upstream_metal_gen}" "${_compat_metal_parent}/metal" SYMBOLIC)
  endif()

  target_link_libraries(metal_delegate PUBLIC
    absl::status
    absl::statusor
    absl::strings
    absl::span
    absl::flat_hash_map
  )
  target_include_directories(metal_delegate PRIVATE
    "${CMAKE_BINARY_DIR}/fp16_headers/include"
    "${TENSORFLOW_HEADERS_INCLUDE_DIR}"
  )
endfunction()
