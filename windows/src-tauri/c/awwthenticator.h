#ifndef AWWTHENTICATOR_H
#define AWWTHENTICATOR_H

#include <stdint.h>

#define AWW_TOTP_OK 0
#define AWW_TOTP_ERR_INVALID_ARGUMENT 1
#define AWW_TOTP_ERR_INVALID_SECRET 2
#define AWW_TOTP_ERR_UNSUPPORTED_ALGORITHM 3
#define AWW_TOTP_ERR_OUTPUT_TOO_SMALL 4

int32_t aww_totp_code(
    uint32_t algorithm,
    uint32_t digits,
    uint64_t counter,
    const uint8_t *secret,
    uint32_t secret_len,
    uint8_t *out,
    uint32_t out_cap,
    uint32_t *out_len);

#endif
