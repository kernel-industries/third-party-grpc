# Cross-platform OpenSSL 1.1.1n static library build helper invoked by ExternalProject_Add.

include(ProcessorCount)
ProcessorCount(CPU_COUNT)
if(CPU_COUNT EQUAL 0)
    set(CPU_COUNT 4)
endif()

if(CMAKE_HOST_WIN32)
    # Prefer native Win32 Strawberry Perl over MSYS2/Git Perl so Configure emits Windows paths.
    find_program(PERL_EXECUTABLE
        NAMES perl
        PATHS "C:/Strawberry/perl/bin"
        NO_DEFAULT_PATH
    )
    if(NOT PERL_EXECUTABLE)
        find_program(PERL_EXECUTABLE NAMES perl REQUIRED)
    endif()
    execute_process(
        COMMAND "${PERL_EXECUTABLE}" -e "print $^O"
        OUTPUT_VARIABLE PERL_OS
        OUTPUT_STRIP_TRAILING_WHITESPACE
    )
    if(NOT PERL_OS STREQUAL "MSWin32")
        message(FATAL_ERROR
            "OpenSSL VC-WIN64A requires native Win32 Perl (e.g. Strawberry Perl), "
            "but found '${PERL_EXECUTABLE}' ($^O=${PERL_OS}). "
            "Install Strawberry Perl or pass -DOPENSSL_ROOT_DIR=..."
        )
    endif()
    find_program(NMAKE_EXECUTABLE NAMES nmake REQUIRED)
else()
    find_program(PERL_EXECUTABLE NAMES perl REQUIRED)
    find_program(MAKE_EXECUTABLE NAMES make REQUIRED)
endif()

if(STEP STREQUAL "configure")
    file(MAKE_DIRECTORY "${BINARY_DIR}")
    if(CMAKE_HOST_WIN32)
        file(TO_NATIVE_PATH "${INSTALL_DIR}" NATIVE_PREFIX)
        file(TO_NATIVE_PATH "${INSTALL_DIR}/ssl" NATIVE_OPENSSLDIR)
        set(CMD
            "${PERL_EXECUTABLE}" "${SOURCE_DIR}/Configure"
            VC-WIN64A
            no-shared
            no-asm
            no-tests
            "--prefix=${NATIVE_PREFIX}"
            "--openssldir=${NATIVE_OPENSSLDIR}"
        )
    elseif(CMAKE_HOST_APPLE)
        set(TARGET "darwin64-arm64-cc")
        if(OSX_ARCH STREQUAL "x86_64")
            set(TARGET "darwin64-x86_64-cc")
        endif()
        set(MIN_VER "11.0")
        if(OSX_DEPLOYMENT_TARGET)
            set(MIN_VER "${OSX_DEPLOYMENT_TARGET}")
        endif()
        set(CMD
            "${PERL_EXECUTABLE}" "${SOURCE_DIR}/Configure"
            "${TARGET}"
            no-shared
            no-asm
            no-tests
            -fPIC
            "-mmacosx-version-min=${MIN_VER}"
            "--prefix=${INSTALL_DIR}"
            "--openssldir=${INSTALL_DIR}/ssl"
            "--libdir=lib"
        )
    else()
        set(ENV{CC} "${C_COMPILER}")
        set(CMD
            "${PERL_EXECUTABLE}" "${SOURCE_DIR}/Configure"
            linux-x86_64
            no-shared
            no-asm
            no-tests
            -fPIC
            "--prefix=${INSTALL_DIR}"
            "--openssldir=${INSTALL_DIR}/ssl"
            "--libdir=lib"
        )
    endif()

    execute_process(
        COMMAND ${CMD}
        WORKING_DIRECTORY "${BINARY_DIR}"
        RESULT_VARIABLE RC
    )
    if(NOT RC EQUAL 0)
        message(FATAL_ERROR "OpenSSL configure failed with exit code ${RC}")
    endif()

elseif(STEP STREQUAL "build")
    if(CMAKE_HOST_WIN32)
        set(CMD "${NMAKE_EXECUTABLE}" /NOLOGO build_libs)
    else()
        set(CMD "${MAKE_EXECUTABLE}" "-j${CPU_COUNT}" build_libs)
    endif()

    execute_process(
        COMMAND ${CMD}
        WORKING_DIRECTORY "${BINARY_DIR}"
        RESULT_VARIABLE RC
    )
    if(NOT RC EQUAL 0)
        message(FATAL_ERROR "OpenSSL build_libs failed with exit code ${RC}")
    endif()

elseif(STEP STREQUAL "install")
    if(CMAKE_HOST_WIN32)
        set(CMD "${NMAKE_EXECUTABLE}" /NOLOGO install_dev)
    else()
        set(CMD "${MAKE_EXECUTABLE}" install_dev)
    endif()

    execute_process(
        COMMAND ${CMD}
        WORKING_DIRECTORY "${BINARY_DIR}"
        RESULT_VARIABLE RC
    )
    if(NOT RC EQUAL 0)
        message(FATAL_ERROR "OpenSSL install_dev failed with exit code ${RC}")
    endif()
else()
    message(FATAL_ERROR "Unknown STEP='${STEP}'")
endif()
