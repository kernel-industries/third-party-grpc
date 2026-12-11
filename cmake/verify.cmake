# Extract packaged Runtime SDK + Tools archives and run the smoke test against them.

file(REMOVE_RECURSE "${VERIFY_DIR}")
set(SDK_DIR "${VERIFY_DIR}/sdk")
set(TOOLS_DIR "${VERIFY_DIR}/tools")
set(BUILD_DIR "${VERIFY_DIR}/smoke-build")

file(MAKE_DIRECTORY "${SDK_DIR}" "${TOOLS_DIR}" "${BUILD_DIR}")

execute_process(
    COMMAND "${CMAKE_COMMAND}" -E tar xf "${SDK_ARCHIVE}"
    WORKING_DIRECTORY "${SDK_DIR}"
    RESULT_VARIABLE RC
)
if(NOT RC EQUAL 0)
    message(FATAL_ERROR "Failed to extract SDK archive ${SDK_ARCHIVE}")
endif()

execute_process(
    COMMAND "${CMAKE_COMMAND}" -E tar xf "${TOOLS_ARCHIVE}"
    WORKING_DIRECTORY "${TOOLS_DIR}"
    RESULT_VARIABLE RC
)
if(NOT RC EQUAL 0)
    message(FATAL_ERROR "Failed to extract Tools archive ${TOOLS_ARCHIVE}")
endif()

if(PLATFORM_NAME STREQUAL "Win64")
    set(EXE_SUFFIX ".exe")
else()
    set(EXE_SUFFIX "")
endif()

# Sanity-check packaged protoc standalone execution (catches missing DLLs like zlib.dll).
execute_process(
    COMMAND "${TOOLS_DIR}/bin/protoc${EXE_SUFFIX}" --version
    RESULT_VARIABLE RC
)
if(NOT RC EQUAL 0)
    message(FATAL_ERROR "Packaged protoc failed to run (exit ${RC})")
endif()

set(SMOKE_ARGS
    -G "${GENERATOR}"
    -S "${SMOKE_SOURCE_DIR}"
    -B "${BUILD_DIR}"
    "-DCMAKE_BUILD_TYPE=Release"
    "-DCMAKE_CXX_COMPILER=${CXX_COMPILER}"
    "-DSDK_DIR=${SDK_DIR}"
    "-DTOOLS_DIR=${TOOLS_DIR}"
    "-DPLATFORM_NAME=${PLATFORM_NAME}"
    "-DOPENSSL_INCLUDE_DIR=${OPENSSL_INCLUDE_DIR}"
    "-DOPENSSL_SSL_LIBRARY=${OPENSSL_SSL_LIBRARY}"
    "-DOPENSSL_CRYPTO_LIBRARY=${OPENSSL_CRYPTO_LIBRARY}"
    "-DZLIB_INCLUDE_DIR=${ZLIB_INCLUDE_DIR}"
    "-DZLIB_LIBRARY=${ZLIB_LIBRARY}"
    "-DRE2_LIBRARY=${RE2_LIBRARY}"
)

if(CXX_FLAGS)
    list(APPEND SMOKE_ARGS "-DCMAKE_CXX_FLAGS=${CXX_FLAGS}")
endif()
if(EXE_LINKER_FLAGS)
    list(APPEND SMOKE_ARGS "-DCMAKE_EXE_LINKER_FLAGS=${EXE_LINKER_FLAGS}")
endif()
if(PLATFORM_NAME STREQUAL "Win64")
    list(APPEND SMOKE_ARGS "-DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreadedDLL")
elseif(PLATFORM_NAME STREQUAL "Mac")
    if(OSX_ARCH)
        list(APPEND SMOKE_ARGS "-DCMAKE_OSX_ARCHITECTURES=${OSX_ARCH}")
    endif()
    if(OSX_DEPLOYMENT_TARGET)
        list(APPEND SMOKE_ARGS "-DCMAKE_OSX_DEPLOYMENT_TARGET=${OSX_DEPLOYMENT_TARGET}")
    endif()
endif()

execute_process(COMMAND "${CMAKE_COMMAND}" ${SMOKE_ARGS} RESULT_VARIABLE RC)
if(NOT RC EQUAL 0)
    message(FATAL_ERROR "Smoke test configure failed (exit ${RC})")
endif()

execute_process(COMMAND "${CMAKE_COMMAND}" --build "${BUILD_DIR}" RESULT_VARIABLE RC)
if(NOT RC EQUAL 0)
    message(FATAL_ERROR "Smoke test build failed (exit ${RC})")
endif()

execute_process(COMMAND "${BUILD_DIR}/grpc_smoke${EXE_SUFFIX}" RESULT_VARIABLE RC)
if(NOT RC EQUAL 0)
    message(FATAL_ERROR "Smoke test execution failed (exit ${RC})")
endif()

message(STATUS "Packaged SDK + Tools verification passed.")
