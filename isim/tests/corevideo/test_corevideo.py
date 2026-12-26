"""CoreVideo CVMetalTextureCache + Metal library data self-test (CoreVideoTest.app): pixel buffer -> Metal texture
with padded stride, invalid plane/size/format errors, Flush lifetime, unknown Apple MTLB rejected as unsupported with
its SHA-256 digest, and isim's source-backed ISIMMETALLIB still compiling."""
from isimtest import need_apps, selftest


def test_corevideo_metal_texture_cache(device_data):
    need_apps("CoreVideoTest")
    selftest("CoreVideoTest", data=device_data, executable=True, timeout=120)
