# Check of an archive's .sha256 file: <archive>.sha256 holds exactly the line
# "<sha256>  <archive name>" with the archive's SHA-256, in the format of sha256sum, and the line
# ends in LF, without CR (docs/outputs.md#names). The archive is made after ctest, so this is not
# a CTest test; the GitHub Actions workflow runs it on each archive.
#
#   cmake -DARCHIVE=<file.tar.xz or file.zip> -P tests/check_checksum.cmake

cmake_minimum_required(VERSION 3.24)

if(NOT DEFINED ARCHIVE OR ARCHIVE STREQUAL "")
    message(FATAL_ERROR "ARCHIVE is not set")
endif()
foreach(_file IN ITEMS "${ARCHIVE}" "${ARCHIVE}.sha256")
    if(NOT EXISTS "${_file}")
        message(FATAL_ERROR "${_file} does not exist")
    endif()
endforeach()

# The file is compared byte for byte, as hexadecimal digits: file(READ) without HEX reads in text
# mode on Windows, which drops the CR of a CR LF.
file(SHA256 "${ARCHIVE}" _hash)
get_filename_component(_name "${ARCHIVE}" NAME)
string(HEX "${_hash}  ${_name}\n" _expected)
file(READ "${ARCHIVE}.sha256" _actual HEX)
if(NOT _actual STREQUAL _expected)
    if(_actual MATCHES "^(..)*0d")
        message(FATAL_ERROR "${_name}.sha256 contains a carriage return (CR)")
    endif()
    file(STRINGS "${ARCHIVE}.sha256" _lines)
    message(FATAL_ERROR "${_name}.sha256 does not hold \"${_hash}  ${_name}\" and one LF:\n"
        "${_lines}")
endif()
message(STATUS "ok: ${_name}.sha256 holds the archive's SHA-256 and ends in LF")
