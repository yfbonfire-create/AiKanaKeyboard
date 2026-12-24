#ifndef AIKANA_ZENZ_H
#define AIKANA_ZENZ_H
#include <stddef.h>
#ifdef __cplusplus
extern "C" {
#endif
// Handle is confined to a single worker; cancel is the sole thread-safe exception.
void *aikana_zenz_create(const char *model_path);
void aikana_zenz_destroy(void *handle);
void aikana_zenz_cancel(void *handle);
// Scores and reorders existing newline-separated candidates only. Never generates arbitrary text.
// Returns zero on timeout, cancellation or invalid input; caller keeps ordinary candidates.
size_t aikana_zenz_rank(void *handle, const char *reading, const char *left_context,
                       const char *candidates, char *output, size_t capacity, int budget_ms);
const char *aikana_zenz_error(void);
#ifdef __cplusplus
}
#endif
#endif
