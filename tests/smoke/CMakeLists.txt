cmake_minimum_required(VERSION 3.24)
project(grpc_sdk_smoke LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

if(PLATFORM_NAME STREQUAL "Win64")
    set(EXE_SUFFIX ".exe")
    set(LIB_EXT "lib")
else()
    set(EXE_SUFFIX "")
    set(LIB_EXT "a")
endif()

set(PROTOC "${TOOLS_DIR}/bin/protoc${EXE_SUFFIX}")
set(GRPC_PLUGIN "${TOOLS_DIR}/bin/grpc_cpp_plugin${EXE_SUFFIX}")

set(GEN_DIR "${CMAKE_CURRENT_BINARY_DIR}/gen")
file(MAKE_DIRECTORY "${GEN_DIR}")

set(PROTO_SRCS
    "${GEN_DIR}/hello.pb.cc"
    "${GEN_DIR}/hello.grpc.pb.cc"
)
set(PROTO_HDRS
    "${GEN_DIR}/hello.pb.h"
    "${GEN_DIR}/hello.grpc.pb.h"
)

add_custom_command(
    OUTPUT ${PROTO_SRCS} ${PROTO_HDRS}
    COMMAND "${PROTOC}"
        "-I${CMAKE_CURRENT_SOURCE_DIR}"
        "-I${TOOLS_DIR}/include"
        "--cpp_out=${GEN_DIR}"
        "--grpc_out=${GEN_DIR}"
        "--plugin=protoc-gen-grpc=${GRPC_PLUGIN}"
        "${CMAKE_CURRENT_SOURCE_DIR}/hello.proto"
    DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/hello.proto"
    COMMENT "Running packaged protoc + grpc_cpp_plugin on hello.proto"
)

add_executable(grpc_smoke smoke.cpp ${PROTO_SRCS} ${PROTO_HDRS})

target_include_directories(grpc_smoke PRIVATE
    "${GEN_DIR}"
    "${SDK_DIR}/include"
    "${OPENSSL_INCLUDE_DIR}"
    "${ZLIB_INCLUDE_DIR}"
)

file(GLOB GRPC_LIBS "${SDK_DIR}/lib/${PLATFORM_NAME}/*.${LIB_EXT}")
list(SORT GRPC_LIBS)

if(PLATFORM_NAME STREQUAL "Win64")
    target_link_libraries(grpc_smoke PRIVATE
        ${GRPC_LIBS}
        "${OPENSSL_SSL_LIBRARY}"
        "${OPENSSL_CRYPTO_LIBRARY}"
        "${ZLIB_LIBRARY}"
        "${RE2_LIBRARY}"
        ws2_32
        iphlpapi
        crypt32
        bcrypt
        dbghelp
    )
elseif(PLATFORM_NAME STREQUAL "Linux")
    target_link_libraries(grpc_smoke PRIVATE
        -Wl,--start-group
        ${GRPC_LIBS}
        "${RE2_LIBRARY}"
        -Wl,--end-group
        "${OPENSSL_SSL_LIBRARY}"
        "${OPENSSL_CRYPTO_LIBRARY}"
        "${ZLIB_LIBRARY}"
        pthread
        dl
        rt
    )
elseif(PLATFORM_NAME STREQUAL "Mac")
    target_link_libraries(grpc_smoke PRIVATE
        ${GRPC_LIBS}
        "${OPENSSL_SSL_LIBRARY}"
        "${OPENSSL_CRYPTO_LIBRARY}"
        "${ZLIB_LIBRARY}"
        "${RE2_LIBRARY}"
        resolv
        "-framework CoreFoundation"
        "-framework Security"
    )
endif()
