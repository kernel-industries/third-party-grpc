# Verify that the shallow-cloned gRPC checkout matches the pinned commit hash.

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
