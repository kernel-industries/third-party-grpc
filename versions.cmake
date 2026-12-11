# Pinned upstream versions, integrity hashes, and SDK pruning lists.

set(UE_VERSION "5.2.1")

set(GRPC_VERSION "1.65.5")
set(GRPC_GIT_REPO "https://github.com/grpc/grpc.git")
set(GRPC_GIT_TAG "v1.65.5")
set(GRPC_GIT_COMMIT "c93b7788310705514a84d0f6f8921b9aef87f5d9")

set(OPENSSL_VERSION "1.1.1n")
set(OPENSSL_URL "https://github.com/openssl/openssl/releases/download/OpenSSL_1_1_1n/openssl-1.1.1n.tar.gz")
set(OPENSSL_SHA256 "40dceb51a4f6a5275bde0e6bf20ef4b91bfc32ed57c0552e2e8e15463372b17a")

set(ZLIB_VERSION "1.2.12")
set(ZLIB_URL "https://zlib.net/fossils/zlib-1.2.12.tar.gz")
set(ZLIB_SHA256 "91844808532e5ce316b3c010929493c0244f3d37593afd6de04f71821d5136d9")

# Static library stems omitted from the Unreal runtime SDK (tools, unsecure, reflection, lite, etc.).
set(GRPC_PRUNE_LIB_STEMS
    "grpc++_alts"
    "grpc++_error_details"
    "grpc++_reflection"
    "grpc++_unsecure"
    "grpcpp_channelz"
    "grpc_authorization_provider"
    "grpc_plugin_support"
    "grpc_unsecure"
    "protobuf-lite"
    "protoc"
    "re2"
)

# Header paths omitted from the Unreal runtime SDK (compiler internals and UE-provided deps).
set(GRPC_PRUNE_INCLUDE_PATHS
    "google/protobuf/compiler"
    "upb"
    "upb_generator"
    "openssl"
    "re2"
    "zconf.h"
    "zlib.h"
)
