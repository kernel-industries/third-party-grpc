# third-party-grpc

Prebuilt static **gRPC 1.65.5** runtime SDK and code-generation tools targeting **Unreal Engine 5.2.1** (`Win64`, `Linux`, and `Mac`).

## Release Artifacts

Each tagged release publishes two archives per platform plus `SHA256SUMS.txt`:

- **`grpc-1.65.5-ue5.2.1-<win64|linux|mac>.{zip,tar.gz}`** — Pruned static runtime SDK (`include/` + `lib/<Win64|Linux|Mac>/`) built against UE 5.2.1's OpenSSL `1.1.1n`, zlib `1.2.12`, and RE2 `2022-06-01` ABIs (omitting OpenSSL, zlib, and RE2 headers/libs so UE's bundled modules are linked). Extract directly into your UE `ThirdParty/Grpc/1.65.5/` module directory; multiple platforms merge cleanly.
- **`grpc-1.65.5-tools-<win64|linux|mac>.{zip,tar.gz}`** — Lightweight codegen toolchain (`bin/protoc`, `bin/grpc_cpp_plugin`, and `include/google/protobuf/*.proto`).

## ABI Matrix

| Platform | Compiler / Stdlib | CRT / Linkage | OpenSSL | zlib |
| --- | --- | --- | --- | --- |
| `Win64` | MSVC 2022 `14.41` (`x64`), C++17 | `/MD` (`MultiThreadedDLL`), static libs | `1.1.1n` | `1.2.12` |
| `Linux` | `clang-15` + `libc++` (`-stdlib=libc++`), C++17 | `-fPIC`, static libs | `1.1.1n` | `1.2.12` |
| `Mac` | Apple Clang (`arm64`, macOS `11.0+`), C++17 | `-fPIC`, static libs | `1.1.1n` | `1.2.12` |

## Building Locally

Requires CMake 3.24+, Ninja, and Perl (Strawberry Perl on Windows if building OpenSSL from source).

```bash
cmake --preset win64   # or: linux, mac
cmake --build --preset win64 --target verify-package
```

To reuse existing OpenSSL / zlib installations (for example, Unreal Engine's bundled `Engine/Source/ThirdParty/{OpenSSL,zlib}`) instead of building them from source:

```bash
cmake --preset win64 \
  -DOPENSSL_INCLUDE_DIR=... -DOPENSSL_SSL_LIBRARY=... -DOPENSSL_CRYPTO_LIBRARY=... \
  -DZLIB_INCLUDE_DIR=... -DZLIB_LIBRARY=...
```

You can also pass `-DOPENSSL_ROOT_DIR=...`, `-DZLIB_ROOT=...`, or `-DGRPC_SOURCE_DIR=...`.

## License

Build scripts in this repository are licensed under the [MIT License](LICENSE). Packaged upstream components retain their respective licenses (gRPC: Apache-2.0, Protobuf: BSD-3-Clause, Abseil: Apache-2.0, OpenSSL: OpenSSL License, zlib: zlib License).
