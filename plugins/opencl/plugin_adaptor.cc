// tensorflow-lite exports -DTFL_STATIC_LIBRARY_BUILD publicly, which empties
// TFL_CAPI_EXPORT so -fvisibility=hidden would strip the plugin entry points.
// Undefining it before including upstream's delegate.cc exports both entry
// points cleanly; the linker export list still hides every other symbol.
#undef TFL_STATIC_LIBRARY_BUILD
#include "tflite/delegates/gpu/delegate.cc"
