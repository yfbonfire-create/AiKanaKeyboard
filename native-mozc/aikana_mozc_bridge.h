#ifndef AIKANA_MOZC_BRIDGE_H_
#define AIKANA_MOZC_BRIDGE_H_

#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

// Opaque native Mozc session. Pass a path to a licensed mozc.data file.
void* aikana_mozc_create(const char* data_path);
void aikana_mozc_destroy(void* handle);

// The output is UTF-8 candidates separated by '\n'.
// The result is the number of output bytes, or 0 if unavailable.
// A zero result always leaves output[0] as NUL when capacity > 0.
size_t aikana_mozc_candidates(void* handle, const char* reading,
                              char* output, size_t capacity);

#ifdef __cplusplus
}
#endif
#endif  // AIKANA_MOZC_BRIDGE_H_
