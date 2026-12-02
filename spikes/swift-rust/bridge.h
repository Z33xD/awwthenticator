#ifndef AWW_SPIKE_H
#define AWW_SPIKE_H
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
/* C calling convention; scalar values only, no allocation or ownership transfer. */
uint32_t aww_spike_version(void);
int32_t aww_spike_echo(int32_t value);
#ifdef __cplusplus
}
#endif
#endif
