# Writes the .sha256 file of each archive that CPack made: <archive>.sha256 in
# CPACK_OUTPUT_FILE_PREFIX, beside where CPack puts the archive, with the line
# "<sha256>  <archive>" in the format of sha256sum. The line ends in LF on every platform; CPack's
# own checksum file (CPACK_PACKAGE_CHECKSUM) ends in CR LF on Windows, which shasum -c refuses.
# CPack runs this script (CPACK_POST_BUILD_SCRIPTS) after it has made the archives in its working
# directory, CPACK_PACKAGE_FILES, and before it copies them to CPACK_OUTPUT_FILE_PREFIX.

foreach(_variable IN ITEMS CPACK_PACKAGE_FILES CPACK_OUTPUT_FILE_PREFIX)
    if(NOT DEFINED ${_variable} OR "${${_variable}}" STREQUAL "")
        message(FATAL_ERROR "praenora_pyenv_checksum.cmake: ${_variable} is not set")
    endif()
endforeach()

foreach(_archive IN LISTS CPACK_PACKAGE_FILES)
    file(SHA256 "${_archive}" _hash)
    get_filename_component(_name "${_archive}" NAME)
    file(CONFIGURE OUTPUT "${CPACK_OUTPUT_FILE_PREFIX}/${_name}.sha256"
        CONTENT "${_hash}  ${_name}\n" @ONLY NEWLINE_STYLE UNIX)
    message(STATUS "praenora-runtime-pyenv: ${CPACK_OUTPUT_FILE_PREFIX}/${_name}.sha256")
endforeach()
