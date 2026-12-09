# Package pruned Unreal runtime SDK and lightweight codegen Tools archives.

include("${VERSIONS_FILE}")

set(STAGE_ROOT "${DIST_DIR}/stage-${PLATFORM_SLUG}")
set(SDK_STAGE "${STAGE_ROOT}/sdk")
set(TOOLS_STAGE "${STAGE_ROOT}/tools")

file(REMOVE_RECURSE "${STAGE_ROOT}")
file(MAKE_DIRECTORY "${SDK_STAGE}/include" "${SDK_STAGE}/lib/${PLATFORM_NAME}")
file(MAKE_DIRECTORY "${TOOLS_STAGE}/bin" "${TOOLS_STAGE}/include/google/protobuf")
file(MAKE_DIRECTORY "${DIST_DIR}")

# ---------------------------------------------------------------------------
# 1. Runtime SDK: headers (pruned) + static libraries (pruned)
# ---------------------------------------------------------------------------
file(COPY "${GRPC_INSTALL_PREFIX}/include/" DESTINATION "${SDK_STAGE}/include/")

foreach(PRUNE_PATH IN LISTS GRPC_PRUNE_INCLUDE_PATHS)
    file(REMOVE_RECURSE "${SDK_STAGE}/include/${PRUNE_PATH}")
endforeach()

file(GLOB_RECURSE SDK_PROTOS "${SDK_STAGE}/include/*.proto")
if(SDK_PROTOS)
    file(REMOVE ${SDK_PROTOS})
endif()

if(PLATFORM_NAME STREQUAL "Win64")
    set(LIB_EXT "lib")
else()
    set(LIB_EXT "a")
endif()

string(JOIN "|" PRUNE_STEM_REGEX ${GRPC_PRUNE_LIB_STEMS})
# Escape '+' in grpc++_* stems for CMake regex.
string(REPLACE "+" "\\+" PRUNE_STEM_REGEX "${PRUNE_STEM_REGEX}")
set(PRUNE_LIB_REGEX "^(lib)?(${PRUNE_STEM_REGEX})\\.${LIB_EXT}$")

file(GLOB ALL_LIBS "${GRPC_INSTALL_PREFIX}/lib/*.${LIB_EXT}")
if(NOT ALL_LIBS)
    message(FATAL_ERROR "No *.${LIB_EXT} libraries found in ${GRPC_INSTALL_PREFIX}/lib")
endif()

set(KEPT_LIB_COUNT 0)
foreach(LIB_FILE IN LISTS ALL_LIBS)
    get_filename_component(LIB_NAME "${LIB_FILE}" NAME)
    if(LIB_NAME MATCHES "${PRUNE_LIB_REGEX}")
        continue()
    endif()
    file(REAL_PATH "${LIB_FILE}" REAL_LIB_FILE)
    file(COPY_FILE "${REAL_LIB_FILE}" "${SDK_STAGE}/lib/${PLATFORM_NAME}/${LIB_NAME}")
    math(EXPR KEPT_LIB_COUNT "${KEPT_LIB_COUNT} + 1")
endforeach()

message(STATUS "Staged ${KEPT_LIB_COUNT} static libraries into SDK (${PLATFORM_NAME})")

# ---------------------------------------------------------------------------
# 2. Lightweight Tools: protoc + grpc_cpp_plugin + well-known .proto schemas
# ---------------------------------------------------------------------------
if(PLATFORM_NAME STREQUAL "Win64")
    set(EXE_SUFFIX ".exe")
else()
    set(EXE_SUFFIX "")
endif()

foreach(TOOL_NAME IN ITEMS protoc grpc_cpp_plugin)
    set(TOOL_PATH "${GRPC_INSTALL_PREFIX}/bin/${TOOL_NAME}${EXE_SUFFIX}")
    if(NOT EXISTS "${TOOL_PATH}")
        message(FATAL_ERROR "Expected tool binary not found: ${TOOL_PATH}")
    endif()
    # Resolve versioned symlinks (e.g. protoc -> protoc-26.1.0 on Unix) so the packaged binary is self-contained.
    file(REAL_PATH "${TOOL_PATH}" REAL_TOOL_PATH)
    set(DEST_TOOL "${TOOLS_STAGE}/bin/${TOOL_NAME}${EXE_SUFFIX}")
    file(COPY_FILE "${REAL_TOOL_PATH}" "${DEST_TOOL}")
    if(NOT PLATFORM_NAME STREQUAL "Win64")
        file(CHMOD "${DEST_TOOL}"
            PERMISSIONS
                OWNER_READ OWNER_WRITE OWNER_EXECUTE
                GROUP_READ GROUP_EXECUTE
                WORLD_READ WORLD_EXECUTE
        )
    endif()
endforeach()

file(GLOB WKT_PROTOS "${GRPC_INSTALL_PREFIX}/include/google/protobuf/*.proto")
if(NOT WKT_PROTOS)
    message(FATAL_ERROR "No well-known .proto files found in ${GRPC_INSTALL_PREFIX}/include/google/protobuf")
endif()
file(COPY ${WKT_PROTOS} DESTINATION "${TOOLS_STAGE}/include/google/protobuf")

# ---------------------------------------------------------------------------
# 3. Create release archives with CMake's built-in archiver
# ---------------------------------------------------------------------------
set(SDK_ARCHIVE "${DIST_DIR}/grpc-${GRPC_VERSION}-ue${UE_VERSION}-${PLATFORM_SLUG}.${ARCHIVE_EXT}")
set(TOOLS_ARCHIVE "${DIST_DIR}/grpc-${GRPC_VERSION}-tools-${PLATFORM_SLUG}.${ARCHIVE_EXT}")

if(ARCHIVE_EXT STREQUAL "zip")
    set(TAR_ARGS cf)
    set(FORMAT_ARGS --format=zip)
else()
    set(TAR_ARGS czf)
    set(FORMAT_ARGS "")
endif()

execute_process(
    COMMAND "${CMAKE_COMMAND}" -E tar ${TAR_ARGS} "${SDK_ARCHIVE}" ${FORMAT_ARGS} -- include lib
    WORKING_DIRECTORY "${SDK_STAGE}"
    RESULT_VARIABLE RC
)
if(NOT RC EQUAL 0)
    message(FATAL_ERROR "Failed to create ${SDK_ARCHIVE}")
endif()

execute_process(
    COMMAND "${CMAKE_COMMAND}" -E tar ${TAR_ARGS} "${TOOLS_ARCHIVE}" ${FORMAT_ARGS} -- bin include
    WORKING_DIRECTORY "${TOOLS_STAGE}"
    RESULT_VARIABLE RC
)
if(NOT RC EQUAL 0)
    message(FATAL_ERROR "Failed to create ${TOOLS_ARCHIVE}")
endif()

file(REMOVE_RECURSE "${STAGE_ROOT}")

message(STATUS "Packaged Runtime SDK: ${SDK_ARCHIVE}")
message(STATUS "Packaged Tools:       ${TOOLS_ARCHIVE}")
