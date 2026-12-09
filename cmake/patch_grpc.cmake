# Verify pinned gRPC commit (when EXPECTED_COMMIT is provided) and apply minimal build-compatibility patches.

if(NOT DEFINED SOURCE_DIR)
    message(FATAL_ERROR "SOURCE_DIR must be defined")
endif()

if(DEFINED EXPECTED_COMMIT AND NOT EXPECTED_COMMIT STREQUAL "")
    find_package(Git REQUIRED)

    execute_process(
        COMMAND "${GIT_EXECUTABLE}" -C "${SOURCE_DIR}" rev-parse HEAD
        OUTPUT_VARIABLE ACTUAL_COMMIT
        OUTPUT_STRIP_TRAILING_WHITESPACE
        RESULT_VARIABLE GIT_RC
    )

    if(NOT GIT_RC EQUAL 0)
        message(FATAL_ERROR "Failed to inspect git HEAD in ${SOURCE_DIR}")
    endif()

    if(NOT ACTUAL_COMMIT STREQUAL EXPECTED_COMMIT)
        message(FATAL_ERROR
            "gRPC commit mismatch in ${SOURCE_DIR}:\n"
            "  expected: ${EXPECTED_COMMIT}\n"
            "  actual:   ${ACTUAL_COMMIT}"
        )
    endif()

    message(STATUS "Verified gRPC commit: ${ACTUAL_COMMIT}")
endif()

# Upstream Abseil bug (fixed post-20240116): CMake deduplicates repeated "-Xarch_x86_64" tokens unless grouped with
# SHELL:, causing Apple Clang 17+ on arm64 to reject the unguarded "-msse4.1" flag.
set(ABSL_COPTS_FILE "${SOURCE_DIR}/third_party/abseil-cpp/absl/copts/AbseilConfigureCopts.cmake")
if(EXISTS "${ABSL_COPTS_FILE}")
    file(READ "${ABSL_COPTS_FILE}" ABSL_COPTS_CONTENT)
    set(ABSL_OLD [[list(APPEND ABSL_RANDOM_RANDEN_COPTS "-Xarch_${_arch}" "${_flag}")]])
    set(ABSL_NEW [[list(APPEND ABSL_RANDOM_RANDEN_COPTS "SHELL:-Xarch_${_arch} ${_flag}")]])
    string(REPLACE "${ABSL_OLD}" "${ABSL_NEW}" ABSL_COPTS_PATCHED "${ABSL_COPTS_CONTENT}")
    if(NOT ABSL_COPTS_PATCHED STREQUAL ABSL_COPTS_CONTENT)
        file(WRITE "${ABSL_COPTS_FILE}" "${ABSL_COPTS_PATCHED}")
        message(STATUS "Patched AbseilConfigureCopts.cmake to preserve -Xarch_ flag pairing via SHELL:")
    endif()
endif()
