cmake_minimum_required(VERSION 3.24)

if(POLICY CMP0135)
    cmake_policy(SET CMP0135 NEW)
endif()

project(third_party_grpc LANGUAGES C CXX)

include(ExternalProject)
include("${CMAKE_CURRENT_SOURCE_DIR}/versions.cmake")

if(WIN32)
    set(TARGET_PLATFORM_NAME "Win64")
    set(TARGET_PLATFORM_SLUG "win64")
    set(ARCHIVE_EXT "zip")
elseif(APPLE)
    set(TARGET_PLATFORM_NAME "Mac")
    set(TARGET_PLATFORM_SLUG "mac")
    set(ARCHIVE_EXT "tar.gz")
else()
    set(TARGET_PLATFORM_NAME "Linux")
    set(TARGET_PLATFORM_SLUG "linux")
    set(ARCHIVE_EXT "tar.gz")
endif()

set(GRPC_SOURCE_DIR "" CACHE PATH "Optional path to an existing gRPC v1.65.5 source checkout")
set(DEPS_PREFIX "${CMAKE_BINARY_DIR}/deps")
set(GRPC_INSTALL_PREFIX "${CMAKE_BINARY_DIR}/install/grpc")
set(DIST_DIR "${CMAKE_BINARY_DIR}/dist")

# Common CMake flags forwarded to subprojects (zlib, gRPC).
set(COMMON_CMAKE_ARGS
    "-DCMAKE_BUILD_TYPE=Release"
    "-DCMAKE_POLICY_VERSION_MINIMUM=3.5"
    "-DCMAKE_POLICY_DEFAULT_CMP0091=NEW"
    "-DCMAKE_POSITION_INDEPENDENT_CODE=ON"
    "-DBUILD_SHARED_LIBS=OFF"
    "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
    "-DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER}"
)

if(CMAKE_C_FLAGS)
    list(APPEND COMMON_CMAKE_ARGS "-DCMAKE_C_FLAGS=${CMAKE_C_FLAGS}")
endif()
if(CMAKE_CXX_FLAGS)
    list(APPEND COMMON_CMAKE_ARGS "-DCMAKE_CXX_FLAGS=${CMAKE_CXX_FLAGS}")
endif()
if(CMAKE_EXE_LINKER_FLAGS)
    list(APPEND COMMON_CMAKE_ARGS "-DCMAKE_EXE_LINKER_FLAGS=${CMAKE_EXE_LINKER_FLAGS}")
endif()
if(CMAKE_SHARED_LINKER_FLAGS)
    list(APPEND COMMON_CMAKE_ARGS "-DCMAKE_SHARED_LINKER_FLAGS=${CMAKE_SHARED_LINKER_FLAGS}")
endif()
if(CMAKE_JOB_POOLS)
    string(REPLACE ";" "|" ESCAPED_JOB_POOLS "${CMAKE_JOB_POOLS}")
    list(APPEND COMMON_CMAKE_ARGS "-DCMAKE_JOB_POOLS:STRING=${ESCAPED_JOB_POOLS}")
endif()
if(CMAKE_JOB_POOL_COMPILE)
    list(APPEND COMMON_CMAKE_ARGS "-DCMAKE_JOB_POOL_COMPILE:STRING=${CMAKE_JOB_POOL_COMPILE}")
endif()
if(CMAKE_JOB_POOL_LINK)
    list(APPEND COMMON_CMAKE_ARGS "-DCMAKE_JOB_POOL_LINK:STRING=${CMAKE_JOB_POOL_LINK}")
endif()
if(WIN32)
    list(APPEND COMMON_CMAKE_ARGS "-DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreadedDLL")
elseif(APPLE)
    if(CMAKE_OSX_ARCHITECTURES)
        list(APPEND COMMON_CMAKE_ARGS "-DCMAKE_OSX_ARCHITECTURES=${CMAKE_OSX_ARCHITECTURES}")
    endif()
    if(CMAKE_OSX_DEPLOYMENT_TARGET)
        list(APPEND COMMON_CMAKE_ARGS "-DCMAKE_OSX_DEPLOYMENT_TARGET=${CMAKE_OSX_DEPLOYMENT_TARGET}")
    endif()
endif()

set(GRPC_DEPENDS "")

# ---------------------------------------------------------------------------
# 1. zlib 1.2.12 (matches UE 5.2.1; overridable via ZLIB_LIBRARY/ZLIB_ROOT)
# ---------------------------------------------------------------------------
if(ZLIB_LIBRARY AND ZLIB_INCLUDE_DIR)
    set(RESOLVED_ZLIB_LIBRARY "${ZLIB_LIBRARY}")
    set(RESOLVED_ZLIB_INCLUDE_DIR "${ZLIB_INCLUDE_DIR}")
    message(STATUS "Using provided zlib: ${RESOLVED_ZLIB_LIBRARY}")
elseif(ZLIB_ROOT)
    find_package(ZLIB REQUIRED)
    set(RESOLVED_ZLIB_LIBRARY "${ZLIB_LIBRARIES}")
    set(RESOLVED_ZLIB_INCLUDE_DIR "${ZLIB_INCLUDE_DIRS}")
    message(STATUS "Using ZLIB_ROOT: ${RESOLVED_ZLIB_LIBRARY}")
else()
    if(WIN32)
        set(RESOLVED_ZLIB_LIBRARY "${DEPS_PREFIX}/lib/zlibstatic.lib")
    else()
        set(RESOLVED_ZLIB_LIBRARY "${DEPS_PREFIX}/lib/libz.a")
    endif()
    set(RESOLVED_ZLIB_INCLUDE_DIR "${DEPS_PREFIX}/include")

    set(ZLIB_CMAKE_ARGS
        ${COMMON_CMAKE_ARGS}
        "-DCMAKE_INSTALL_PREFIX=${DEPS_PREFIX}"
    )
    if(APPLE)
        # zlib 1.2.12 redefines fdopen under TARGET_OS_MAC (Xcode 16+ SDK) unless fdopen is already defined.
        string(STRIP "${CMAKE_C_FLAGS} -Dfdopen=fdopen" ZLIB_C_FLAGS)
        list(APPEND ZLIB_CMAKE_ARGS "-DCMAKE_C_FLAGS=${ZLIB_C_FLAGS}")
    endif()

    ExternalProject_Add(zlib
        URL "${ZLIB_URL}"
        URL_HASH "SHA256=${ZLIB_SHA256}"
        PREFIX "${CMAKE_BINARY_DIR}/ext/zlib"
        LIST_SEPARATOR |
        CMAKE_ARGS ${ZLIB_CMAKE_ARGS}
        BUILD_BYPRODUCTS "${RESOLVED_ZLIB_LIBRARY}"
    )
    list(APPEND GRPC_DEPENDS zlib)
endif()

# ---------------------------------------------------------------------------
# 2. OpenSSL 1.1.1n (matches UE 5.2.1; overridable via OPENSSL_*/OPENSSL_ROOT_DIR)
# ---------------------------------------------------------------------------
if(OPENSSL_SSL_LIBRARY AND OPENSSL_CRYPTO_LIBRARY AND OPENSSL_INCLUDE_DIR)
    set(RESOLVED_OPENSSL_SSL_LIBRARY "${OPENSSL_SSL_LIBRARY}")
    set(RESOLVED_OPENSSL_CRYPTO_LIBRARY "${OPENSSL_CRYPTO_LIBRARY}")
    set(RESOLVED_OPENSSL_INCLUDE_DIR "${OPENSSL_INCLUDE_DIR}")
    get_filename_component(RESOLVED_OPENSSL_ROOT "${OPENSSL_INCLUDE_DIR}" DIRECTORY)
    message(STATUS "Using provided OpenSSL: ${RESOLVED_OPENSSL_SSL_LIBRARY}")
elseif(OPENSSL_ROOT_DIR)
    set(OPENSSL_USE_STATIC_LIBS ON)
    find_package(OpenSSL REQUIRED)
    set(RESOLVED_OPENSSL_SSL_LIBRARY "${OPENSSL_SSL_LIBRARY}")
    set(RESOLVED_OPENSSL_CRYPTO_LIBRARY "${OPENSSL_CRYPTO_LIBRARY}")
    set(RESOLVED_OPENSSL_INCLUDE_DIR "${OPENSSL_INCLUDE_DIR}")
    set(RESOLVED_OPENSSL_ROOT "${OPENSSL_ROOT_DIR}")
    message(STATUS "Using OPENSSL_ROOT_DIR: ${RESOLVED_OPENSSL_SSL_LIBRARY}")
else()
    if(WIN32)
        set(RESOLVED_OPENSSL_SSL_LIBRARY "${DEPS_PREFIX}/lib/libssl.lib")
        set(RESOLVED_OPENSSL_CRYPTO_LIBRARY "${DEPS_PREFIX}/lib/libcrypto.lib")
    else()
        set(RESOLVED_OPENSSL_SSL_LIBRARY "${DEPS_PREFIX}/lib/libssl.a")
        set(RESOLVED_OPENSSL_CRYPTO_LIBRARY "${DEPS_PREFIX}/lib/libcrypto.a")
    endif()
    set(RESOLVED_OPENSSL_INCLUDE_DIR "${DEPS_PREFIX}/include")
    set(RESOLVED_OPENSSL_ROOT "${DEPS_PREFIX}")

    set(OPENSSL_HELPER "${CMAKE_CURRENT_SOURCE_DIR}/cmake/build_openssl.cmake")
    set(OPENSSL_ARGS
        "-DSOURCE_DIR=<SOURCE_DIR>"
        "-DBINARY_DIR=<BINARY_DIR>"
        "-DINSTALL_DIR=${DEPS_PREFIX}"
        "-DC_COMPILER=${CMAKE_C_COMPILER}"
        "-DOSX_ARCH=${CMAKE_OSX_ARCHITECTURES}"
        "-DOSX_DEPLOYMENT_TARGET=${CMAKE_OSX_DEPLOYMENT_TARGET}"
    )

    ExternalProject_Add(openssl
        URL "${OPENSSL_URL}"
        URL_HASH "SHA256=${OPENSSL_SHA256}"
        PREFIX "${CMAKE_BINARY_DIR}/ext/openssl"
        CONFIGURE_COMMAND "${CMAKE_COMMAND}" -DSTEP=configure ${OPENSSL_ARGS} -P "${OPENSSL_HELPER}"
        BUILD_COMMAND "${CMAKE_COMMAND}" -DSTEP=build ${OPENSSL_ARGS} -P "${OPENSSL_HELPER}"
        INSTALL_COMMAND "${CMAKE_COMMAND}" -DSTEP=install ${OPENSSL_ARGS} -P "${OPENSSL_HELPER}"
        BUILD_BYPRODUCTS "${RESOLVED_OPENSSL_SSL_LIBRARY}" "${RESOLVED_OPENSSL_CRYPTO_LIBRARY}"
    )
    list(APPEND GRPC_DEPENDS openssl)
endif()

# ---------------------------------------------------------------------------
# 3. gRPC 1.65.5 (static libraries + protoc + grpc_cpp_plugin)
# ---------------------------------------------------------------------------
if(GRPC_SOURCE_DIR)
    set(GRPC_DOWNLOAD_ARGS
        SOURCE_DIR "${GRPC_SOURCE_DIR}"
        DOWNLOAD_COMMAND ""
        UPDATE_COMMAND ""
    )
else()
    set(GRPC_DOWNLOAD_ARGS
        GIT_REPOSITORY "${GRPC_GIT_REPO}"
        GIT_TAG "${GRPC_GIT_TAG}"
        GIT_SHALLOW TRUE
        GIT_SUBMODULES
            "third_party/abseil-cpp"
            "third_party/cares/cares"
            "third_party/protobuf"
            "third_party/re2"
        GIT_SUBMODULES_RECURSE FALSE
        PATCH_COMMAND
            "${CMAKE_COMMAND}"
            "-DSOURCE_DIR=<SOURCE_DIR>"
            "-DEXPECTED_COMMIT=${GRPC_GIT_COMMIT}"
            -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/patch_grpc.cmake"
    )
endif()

ExternalProject_Add(grpc
    DEPENDS ${GRPC_DEPENDS}
    PREFIX "${CMAKE_BINARY_DIR}/ext/grpc"
    ${GRPC_DOWNLOAD_ARGS}
    LIST_SEPARATOR |
    CMAKE_ARGS
        ${COMMON_CMAKE_ARGS}
        "-DCMAKE_CXX_STANDARD=17"
        "-DCMAKE_INSTALL_PREFIX=${GRPC_INSTALL_PREFIX}"
        "-DgRPC_INSTALL=ON"
        "-DgRPC_INSTALL_LIBDIR=lib"
        "-DgRPC_BUILD_TESTS=OFF"
        "-DgRPC_BUILD_CODEGEN=ON"
        "-DgRPC_BUILD_GRPC_CPP_PLUGIN=ON"
        "-DgRPC_BUILD_GRPC_CSHARP_PLUGIN=OFF"
        "-DgRPC_BUILD_GRPC_NODE_PLUGIN=OFF"
        "-DgRPC_BUILD_GRPC_OBJECTIVE_C_PLUGIN=OFF"
        "-DgRPC_BUILD_GRPC_PHP_PLUGIN=OFF"
        "-DgRPC_BUILD_GRPC_PYTHON_PLUGIN=OFF"
        "-DgRPC_BUILD_GRPC_RUBY_PLUGIN=OFF"
        "-DgRPC_BUILD_GRPCPP_OTEL_PLUGIN=OFF"
        "-DgRPC_ABSL_PROVIDER=module"
        "-DgRPC_CARES_PROVIDER=module"
        "-DgRPC_PROTOBUF_PROVIDER=module"
        "-DgRPC_RE2_PROVIDER=module"
        "-DgRPC_SSL_PROVIDER=package"
        "-DgRPC_ZLIB_PROVIDER=package"
        "-DgRPC_DOWNLOAD_ARCHIVES=ON"
        "-DgRPC_USE_PROTO_LITE=OFF"
        "-DgRPC_MSVC_STATIC_RUNTIME=OFF"
        "-DABSL_PROPAGATE_CXX_STD=ON"
        "-DABSL_BUILD_TESTING=OFF"
        "-DCARES_STATIC=ON"
        "-DCARES_SHARED=OFF"
        "-DCARES_STATIC_PIC=ON"
        "-DCARES_MSVC_STATIC_RUNTIME=OFF"
        "-DCARES_BUILD_TESTS=OFF"
        "-DCARES_BUILD_TOOLS=OFF"
        "-DRE2_BUILD_TESTING=OFF"
        "-Dprotobuf_INSTALL=ON"
        "-Dprotobuf_BUILD_TESTS=OFF"
        "-Dprotobuf_BUILD_EXAMPLES=OFF"
        "-Dprotobuf_BUILD_CONFORMANCE=OFF"
        "-Dprotobuf_BUILD_PROTOBUF_BINARIES=ON"
        "-Dprotobuf_BUILD_PROTOC_BINARIES=ON"
        "-Dprotobuf_BUILD_SHARED_LIBS=OFF"
        "-Dprotobuf_MSVC_STATIC_RUNTIME=OFF"
        "-Dprotobuf_WITH_ZLIB=OFF"
        "-DOPENSSL_ROOT_DIR=${RESOLVED_OPENSSL_ROOT}"
        "-DOPENSSL_USE_STATIC_LIBS=ON"
        "-DOPENSSL_INCLUDE_DIR=${RESOLVED_OPENSSL_INCLUDE_DIR}"
        "-DOPENSSL_SSL_LIBRARY=${RESOLVED_OPENSSL_SSL_LIBRARY}"
        "-DOPENSSL_CRYPTO_LIBRARY=${RESOLVED_OPENSSL_CRYPTO_LIBRARY}"
        "-DSSL_EAY_RELEASE=${RESOLVED_OPENSSL_SSL_LIBRARY}"
        "-DLIB_EAY_RELEASE=${RESOLVED_OPENSSL_CRYPTO_LIBRARY}"
        "-DZLIB_INCLUDE_DIR=${RESOLVED_ZLIB_INCLUDE_DIR}"
        "-DZLIB_LIBRARY=${RESOLVED_ZLIB_LIBRARY}"
)

# ---------------------------------------------------------------------------
# 4. Package Runtime SDK + Lightweight Tools archives
# ---------------------------------------------------------------------------
set(SDK_ARCHIVE "${DIST_DIR}/grpc-${GRPC_VERSION}-ue${UE_VERSION}-${TARGET_PLATFORM_SLUG}.${ARCHIVE_EXT}")
set(TOOLS_ARCHIVE "${DIST_DIR}/grpc-${GRPC_VERSION}-tools-${TARGET_PLATFORM_SLUG}.${ARCHIVE_EXT}")

add_custom_target(package ALL
    DEPENDS grpc
    COMMAND "${CMAKE_COMMAND}"
        "-DGRPC_INSTALL_PREFIX=${GRPC_INSTALL_PREFIX}"
        "-DDIST_DIR=${DIST_DIR}"
        "-DVERSIONS_FILE=${CMAKE_CURRENT_SOURCE_DIR}/versions.cmake"
        "-DPLATFORM_NAME=${TARGET_PLATFORM_NAME}"
        "-DPLATFORM_SLUG=${TARGET_PLATFORM_SLUG}"
        "-DARCHIVE_EXT=${ARCHIVE_EXT}"
        -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/package.cmake"
    COMMENT "Packaging gRPC ${GRPC_VERSION} Runtime SDK and Tools (${TARGET_PLATFORM_NAME})"
)

# ---------------------------------------------------------------------------
# 5. Post-packaging end-to-end smoke test
# ---------------------------------------------------------------------------
if(WIN32)
    set(RESOLVED_RE2_LIBRARY "${GRPC_INSTALL_PREFIX}/lib/re2.lib")
else()
    set(RESOLVED_RE2_LIBRARY "${GRPC_INSTALL_PREFIX}/lib/libre2.a")
endif()

add_custom_target(verify-package
    DEPENDS package
    COMMAND "${CMAKE_COMMAND}"
        "-DSDK_ARCHIVE=${SDK_ARCHIVE}"
        "-DTOOLS_ARCHIVE=${TOOLS_ARCHIVE}"
        "-DSMOKE_SOURCE_DIR=${CMAKE_CURRENT_SOURCE_DIR}/tests/smoke"
        "-DVERIFY_DIR=${CMAKE_BINARY_DIR}/verify"
        "-DPLATFORM_NAME=${TARGET_PLATFORM_NAME}"
        "-DGENERATOR=${CMAKE_GENERATOR}"
        "-DCXX_COMPILER=${CMAKE_CXX_COMPILER}"
        "-DCXX_FLAGS=${CMAKE_CXX_FLAGS}"
        "-DEXE_LINKER_FLAGS=${CMAKE_EXE_LINKER_FLAGS}"
        "-DOSX_ARCH=${CMAKE_OSX_ARCHITECTURES}"
        "-DOSX_DEPLOYMENT_TARGET=${CMAKE_OSX_DEPLOYMENT_TARGET}"
        "-DOPENSSL_INCLUDE_DIR=${RESOLVED_OPENSSL_INCLUDE_DIR}"
        "-DOPENSSL_SSL_LIBRARY=${RESOLVED_OPENSSL_SSL_LIBRARY}"
        "-DOPENSSL_CRYPTO_LIBRARY=${RESOLVED_OPENSSL_CRYPTO_LIBRARY}"
        "-DZLIB_INCLUDE_DIR=${RESOLVED_ZLIB_INCLUDE_DIR}"
        "-DZLIB_LIBRARY=${RESOLVED_ZLIB_LIBRARY}"
        "-DRE2_LIBRARY=${RESOLVED_RE2_LIBRARY}"
        -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/verify.cmake"
    COMMENT "Verifying packaged gRPC ${GRPC_VERSION} SDK and Tools via smoke test"
)
