#[link(name = "AwwSpike", kind = "dylib")]
unsafe extern "C" {
    fn aww_spike_version() -> u32;
    fn aww_spike_echo(value: i32) -> i32;
}

fn main() {
    // SAFETY: declarations match bridge.h; calls accept and return only scalars.
    unsafe {
        assert_eq!(aww_spike_version(), 1);
        for value in [i32::MIN, -1, 0, 42, i32::MAX] {
            assert_eq!(aww_spike_echo(value), value);
        }
    }
    println!("Swift C ABI checks passed");
}
