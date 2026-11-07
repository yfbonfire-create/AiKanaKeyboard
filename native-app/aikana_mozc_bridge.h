#ifndef AIKANA_NATIVE_MOZC_BRIDGE_H_
#define AIKANA_NATIVE_MOZC_BRIDGE_H_
#include <stddef.h>
#ifdef __cplusplus
extern "C" {
#endif
// All calls for a handle must run on one serial queue. The dictionary is
// validated; initialization never silently substitutes Mozc's minimal engine.
void* aikana_mozc_create(const char* data_path, const char* profile_path);
void aikana_mozc_destroy(void* handle);
// UTF-8, newline-separated, whole-reading candidates; NUL terminated.
size_t aikana_mozc_candidates(void* handle, const char* reading,
                             char* output, size_t capacity);
const char* aikana_mozc_last_error(void);
#ifdef __cplusplus
}
#endif
#endif
