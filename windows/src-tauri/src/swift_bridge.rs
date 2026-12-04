//! Isolated Rust FFI module for the Swift AuthCore bridge.
//!
//! All Swift FFI declarations live here so unsafe code stays in one place.

use std::os::raw::{c_char, c_int, c_uint, c_uchar, c_uint32, c_uint64};

unsafe extern "C" {
    fn aww_totp_code(
        algorithm: c_uint32,
        digits: c_uint32,
        counter: c_uint64,
        secret: *const c_uchar,
        secret_len: c_uint32,
        out: *mut c_uchar,
        out_cap: c_uint32,
        out_len: *mut c_uint32,
    ) -> c_int;
}

pub const AWW_TOTP_OK: i32 = 0;
pub const AWW_TOTP_ERR_INVALID_ARGUMENT: i32 = 1;
pub const AWW_TOTP_ERR_INVALID_SECRET: i32 = 2;
pub const AWW_TOTP_ERR_UNSUPPORTED_ALGORITHM: i32 = 3;
pub const AWW_TOTP_ERR_OUTPUT_TOO_SMALL: i32 = 4;

pub fn totp_code(
    algorithm: u32,
    digits: u32,
    counter: u64,
    secret: &[u8],
    out: &mut [u8],
) -> Result<u32, i32> {
    let mut out_len: u32 = 0;
    let secret_ptr = if secret.is_empty() { std::ptr::null() } else { secret.as_ptr() as *const u8 };
    let out_ptr = if out.is_empty() { std::ptr::null_mut() } else { out.as_mut_ptr() as *mut u8 };
    let rc = unsafe {
        aww_totp_code(
            algorithm as u32,
            digits as u32,
            counter as u64,
            secret_ptr,
            secret.len() as u32,
            out_ptr,
            out.len() as u32,
            &mut out_len,
        )
    };
    if rc == AWW_TOTP_OK && !out.is_empty() {
        Ok(out_len)
    } else {
        Err(rc)
    }
}
