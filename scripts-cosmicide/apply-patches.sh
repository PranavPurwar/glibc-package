#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${REPO_ROOT}"

python3 - << 'EOF'
from pathlib import Path
import sys

def replace_once(rel_path: str, old: str, new: str, already_marker: str = None) -> None:
    p = Path(rel_path)
    text = p.read_text(encoding="utf-8")
    if new in text:
        return
    if already_marker and already_marker in text:
        return
    if old not in text:
        print(f"ERROR: Could not find expected block in {rel_path}:\n{old}", file=sys.stderr)
        sys.exit(1)
    if text.count(old) != 1:
        print(f"ERROR: Expected 1 match in {rel_path}, found {text.count(old)}", file=sys.stderr)
        sys.exit(1)
    p.write_text(text.replace(old, new, 1), encoding="utf-8")

# 1. scripts/properties.sh
replace_once(
    "scripts/properties.sh",
    '__TERMUX_BUILD_PROPS__VALIDATE_TERMUX_PREFIX_USR_MERGE_FORMAT="true"',
    '__TERMUX_BUILD_PROPS__VALIDATE_TERMUX_PREFIX_USR_MERGE_FORMAT="false"',
)
replace_once(
    "scripts/properties.sh",
    'TERMUX_APP__PACKAGE_NAME="com.termux"',
    'TERMUX_APP__PACKAGE_NAME="org.cosmicide"',
)
replace_once(
    "scripts/properties.sh",
    'TERMUX__PREFIX_SUBDIR="usr"',
    'TERMUX__PREFIX_SUBDIR=""',
)
replace_once(
    "scripts/properties.sh",
    'TERMUX__PREFIX_GLIBC="$TERMUX__PREFIX/$TERMUX__PREFIX_GLIBC_SUBDIR"\n'
    '__termux_build_props__add_variables_validator_actions "TERMUX__PREFIX_GLIBC" "safe_absolute_path invalid_termux_prefix_paths path_under_termux_rootfs"',
    'TERMUX__PREFIX_GLIBC="$TERMUX__PREFIX/$TERMUX__PREFIX_GLIBC_SUBDIR"\n'
    '__termux_build_props__add_variables_validator_actions "TERMUX__PREFIX_GLIBC" "safe_absolute_path invalid_termux_prefix_paths path_under_termux_rootfs"\n\n'
    'TERMUX__PREFIX_GLIBC_ARCH="$TERMUX__PREFIX/arch"\n'
    '__termux_build_props__add_variables_validator_actions "TERMUX__PREFIX_GLIBC_ARCH" "safe_absolute_path invalid_termux_prefix_paths path_under_termux_rootfs"',
)

# 2. scripts/build/termux_step_setup_variables.sh
replace_once(
    "scripts/build/termux_step_setup_variables.sh",
    '\tif [ "$TERMUX_PACKAGE_LIBRARY" = "glibc" ]; then\n'
    '\t\ttermux_build_props__set_termux_prefix_dir_and_sub_variables "$TERMUX__PREFIX_GLIBC"\n'
    '\t\tif [ "$TERMUX_ON_DEVICE_BUILD" = "false" ] && [ "$TERMUX_PREFIX" != "$CGCT_DEFAULT_PREFIX" ]; then\n'
    '\t\t\texport CGCT_APP_PREFIX="$TERMUX_PREFIX"\n'
    '\t\tfi\n'
    '\t\tif ! termux_package__is_package_name_have_glibc_prefix "$TERMUX_PKG_NAME"; then\n'
    '\t\t\tTERMUX_PKG_NAME="$(termux_package__add_prefix_glibc_to_package_name "${TERMUX_PKG_NAME}")"\n'
    '\t\tfi\n'
    '\tfi',
    '\tif [ "$TERMUX_PACKAGE_LIBRARY" = "glibc" ]; then\n'
    '\t\tif [ "$TERMUX_PKG_NAME" = "glibc" ]; then\n'
    '\t\t\ttermux_build_props__set_termux_prefix_dir_and_sub_variables "$TERMUX__PREFIX_GLIBC_ARCH"\n'
    '\t\telse\n'
    '\t\t\ttermux_build_props__set_termux_prefix_dir_and_sub_variables "$TERMUX__PREFIX_GLIBC"\n'
    '\t\tfi\n'
    '\t\tif [ "$TERMUX_ON_DEVICE_BUILD" = "false" ]; then\n'
    '\t\t\texport CGCT_APP_PREFIX="$TERMUX__PREFIX_GLIBC_ARCH"\n'
    '\t\tfi\n'
    '\t\tif ! termux_package__is_package_name_have_glibc_prefix "$TERMUX_PKG_NAME"; then\n'
    '\t\t\tTERMUX_PKG_NAME="$(termux_package__add_prefix_glibc_to_package_name "${TERMUX_PKG_NAME}")"\n'
    '\t\tfi\n'
    '\tfi',
)

# 3. scripts/build/termux_step_setup_cgct_environment.sh
replace_once(
    "scripts/build/termux_step_setup_cgct_environment.sh",
    '\t# Unpacking temporary glibc.\n'
    '\ttar -xJf "$PATH_TMP_GLIBC/$GLIBC_PKG" -C "$PATH_TMP_GLIBC" data\n'
    '\tif [ "$multilib_glibc" = "true" ]; then\n'
    '\t\t# Installing `lib32`.\n'
    '\t\tmkdir -p "$TERMUX__PREFIX__LIB_DIR"\n'
    '\t\tcp -r "$PATH_TMP_GLIBC/$PREFIX_TMP_GLIBC/lib/"* "$TERMUX__PREFIX__LIB_DIR"\n'
    '\t\t# Installing `include32`.\n'
    '\t\tmkdir -p "$TERMUX__PREFIX__INCLUDE_DIR"\n'
    '\t\tlocal hpath\n'
    '\t\tfor hpath in $(find "$PATH_TMP_GLIBC/$PREFIX_TMP_GLIBC/include" -type f); do\n'
    '\t\t\tlocal h=$(sed "s|$PATH_TMP_GLIBC/$PREFIX_TMP_GLIBC/include/||g" <<< "$hpath")\n'
    '\t\t\tif [ -f "$TERMUX__PREFIX__BASE_INCLUDE_DIR/$h" ] && \\\n'
    '\t\t\t\t[ $(md5sum "$hpath" | awk \'{printf $1}\') = $(md5sum "$TERMUX__PREFIX__BASE_INCLUDE_DIR/$h" | awk \'{printf $1}\') ]; then\n'
    '\t\t\t\trm "$hpath"\n'
    '\t\t\tfi\n'
    '\t\tdone\n'
    '\t\tfind "$PATH_TMP_GLIBC/$PREFIX_TMP_GLIBC/include" -type d -empty -delete\n'
    '\t\tcp -r "$PATH_TMP_GLIBC/$PREFIX_TMP_GLIBC/include/"* "$TERMUX__PREFIX__INCLUDE_DIR"\n'
    '\t\t# Installing dynamic linker in lib.\n'
    '\t\tmkdir -p "$TERMUX__PREFIX__BASE_LIB_DIR"\n'
    '\t\tlocal ld_path=$(ls "$TERMUX__PREFIX__LIB_DIR"/ld-*)\n'
    '\t\tln -sr "${ld_path}" "$TERMUX__PREFIX__BASE_LIB_DIR/$(basename ${ld_path})"\n'
    '\telse\n'
    '\t\t# Complete installation of glibc components.\n'
    '\t\tcp -r "$PATH_TMP_GLIBC/$PREFIX_TMP_GLIBC/"* "$TERMUX_PREFIX"\n'
    '\tfi\n'
    '\t# It is necessary to reconfigure the paths in libs for correct\n'
    '\t# work of multilib-compilation and compilation in forked projects.\n'
    '\tgrep -I -s -r -l "/$PREFIX_TMP_GLIBC/lib/" "$TERMUX__PREFIX__LIB_DIR" | xargs sed -i "s|/$PREFIX_TMP_GLIBC/lib/|$TERMUX__PREFIX__LIB_DIR/|g"',
    '\t# Unpacking temporary glibc into TERMUX__PREFIX_GLIBC_ARCH.\n'
    '\tlocal ARCH_BASE_LIB_DIR="$TERMUX__PREFIX_GLIBC_ARCH/$TERMUX__PREFIX__BASE_LIB_SUBDIR"\n'
    '\tlocal ARCH_BASE_INC_DIR="$TERMUX__PREFIX_GLIBC_ARCH/$TERMUX__PREFIX__BASE_INCLUDE_SUBDIR"\n'
    '\tlocal ARCH_LIB_DIR="$ARCH_BASE_LIB_DIR"\n'
    '\tlocal ARCH_INC_DIR="$ARCH_BASE_INC_DIR"\n'
    '\tif [ "$multilib_glibc" = "true" ]; then\n'
    '\t\tARCH_LIB_DIR="$TERMUX__PREFIX_GLIBC_ARCH/$TERMUX__PREFIX__MULTI_LIB_SUBDIR"\n'
    '\t\tARCH_INC_DIR="$TERMUX__PREFIX_GLIBC_ARCH/$TERMUX__PREFIX__MULTI_INCLUDE_SUBDIR"\n'
    '\tfi\n'
    '\ttar -xJf "$PATH_TMP_GLIBC/$GLIBC_PKG" -C "$PATH_TMP_GLIBC" data\n'
    '\tif [ "$multilib_glibc" = "true" ]; then\n'
    '\t\t# Installing `lib32`.\n'
    '\t\tmkdir -p "$ARCH_LIB_DIR"\n'
    '\t\tcp -r "$PATH_TMP_GLIBC/$PREFIX_TMP_GLIBC/lib/"* "$ARCH_LIB_DIR"\n'
    '\t\t# Installing `include32`.\n'
    '\t\tmkdir -p "$ARCH_INC_DIR"\n'
    '\t\tlocal hpath\n'
    '\t\tfor hpath in $(find "$PATH_TMP_GLIBC/$PREFIX_TMP_GLIBC/include" -type f); do\n'
    '\t\t\tlocal h=$(sed "s|$PATH_TMP_GLIBC/$PREFIX_TMP_GLIBC/include/||g" <<< "$hpath")\n'
    '\t\t\tif [ -f "$ARCH_BASE_INC_DIR/$h" ] && \\\n'
    '\t\t\t\t[ $(md5sum "$hpath" | awk \'{printf $1}\') = $(md5sum "$ARCH_BASE_INC_DIR/$h" | awk \'{printf $1}\') ]; then\n'
    '\t\t\t\trm "$hpath"\n'
    '\t\t\tfi\n'
    '\t\tdone\n'
    '\t\tfind "$PATH_TMP_GLIBC/$PREFIX_TMP_GLIBC/include" -type d -empty -delete\n'
    '\t\tcp -r "$PATH_TMP_GLIBC/$PREFIX_TMP_GLIBC/include/"* "$ARCH_INC_DIR"\n'
    '\t\t# Installing dynamic linker in lib.\n'
    '\t\tmkdir -p "$ARCH_BASE_LIB_DIR"\n'
    '\t\tlocal ld_path=$(ls "$ARCH_LIB_DIR"/ld-*)\n'
    '\t\tln -sfr "${ld_path}" "$ARCH_BASE_LIB_DIR/$(basename ${ld_path})"\n'
    '\telse\n'
    '\t\t# Complete installation of glibc components.\n'
    '\t\tmkdir -p "$TERMUX__PREFIX_GLIBC_ARCH"/{bin,etc,lib,include,share}\n'
    '\t\tcp -r "$PATH_TMP_GLIBC/$PREFIX_TMP_GLIBC/"* "$TERMUX__PREFIX_GLIBC_ARCH"\n'
    '\tfi\n'
    '\t# It is necessary to reconfigure the paths in libs for correct\n'
    '\t# work of multilib-compilation and compilation in forked projects.\n'
    '\tgrep -I -s -r -l "/$PREFIX_TMP_GLIBC/lib/" "$ARCH_LIB_DIR" | xargs -r sed -i "s|/$PREFIX_TMP_GLIBC/lib/|$ARCH_LIB_DIR/|g"',
)
replace_once(
    "scripts/build/termux_step_setup_cgct_environment.sh",
    'termux_set_links_to_libgcc_of_cgct() {\n'
    '\tlocal libgcc_cgct\n'
    '\tmkdir -p "$TERMUX__PREFIX__LIB_DIR"\n'
    '\tfor libgcc_cgct in $(find "$CGCT_DIR/$TERMUX_ARCH/lib" -maxdepth 1 -type f -name \'libgcc*\'); do\n'
    '\t\tif [ ! -e "$TERMUX__PREFIX__LIB_DIR/$(basename $libgcc_cgct)" ]; then\n'
    '\t\t\tcp -r "$libgcc_cgct" "$TERMUX__PREFIX__LIB_DIR"\n'
    '\t\tfi\n'
    '\tdone\n'
    '}',
    'termux_set_links_to_libgcc_of_cgct() {\n'
    '\tlocal libgcc_cgct arch_lib_dir\n'
    '\tif [ "$TERMUX_ARCH" != "$TERMUX_REAL_ARCH" ]; then\n'
    '\t\tarch_lib_dir="$TERMUX__PREFIX_GLIBC_ARCH/$TERMUX__PREFIX__MULTI_LIB_SUBDIR"\n'
    '\telse\n'
    '\t\tarch_lib_dir="$TERMUX__PREFIX_GLIBC_ARCH/$TERMUX__PREFIX__BASE_LIB_SUBDIR"\n'
    '\tfi\n'
    '\tmkdir -p "$TERMUX__PREFIX__LIB_DIR" "$arch_lib_dir"\n'
    '\tfor libgcc_cgct in $(find "$CGCT_DIR/$TERMUX_ARCH/lib" -maxdepth 1 -type f -name \'libgcc*\'); do\n'
    '\t\tif [ ! -e "$TERMUX__PREFIX__LIB_DIR/$(basename $libgcc_cgct)" ]; then\n'
    '\t\t\tcp -r "$libgcc_cgct" "$TERMUX__PREFIX__LIB_DIR"\n'
    '\t\tfi\n'
    '\t\tif [ ! -e "$arch_lib_dir/$(basename $libgcc_cgct)" ]; then\n'
    '\t\t\tcp -r "$libgcc_cgct" "$arch_lib_dir"\n'
    '\t\tfi\n'
    '\tdone\n'
    '}',
)

# 4. scripts/build/toolchain/termux_setup_toolchain_gnu.sh
replace_once(
    "scripts/build/toolchain/termux_setup_toolchain_gnu.sh",
    '\tif [ ! -d "$TERMUX__PREFIX__LIB_DIR/" ]; then\n'
    '\t\ttermux_error_exit "glibc library directory was not found (\'$TERMUX__PREFIX__LIB_DIR/\')"\n'
    '\tfi\n'
    '\tif [ ! -f "$TERMUX__PREFIX__LIB_DIR/libgcc_s.so" ] && [ ! -f "$TERMUX__PREFIX__LIB_DIR/libgcc_s.so.1" ]; then\n'
    '\t\ttermux_error_exit "libgcc not found, there is a risk of incorrect compiler operation"\n'
    '\tfi\n'
    '\tif [ ! -d "$TERMUX__PREFIX__BASE_INCLUDE_DIR/" ]; then\n'
    '\t\ttermux_error_exit "glibc base header directory was not found (\'$TERMUX__PREFIX__BASE_INCLUDE_DIR/\')"\n'
    '\tfi\n'
    '\tif [ "$TERMUX_ARCH" != "$TERMUX_REAL_ARCH" ] && [ ! -d "$TERMUX__PREFIX__MULTI_INCLUDE_DIR/" ]; then\n'
    '\t\ttermux_error_exit "glibc multi header directory was not found (\'$TERMUX__PREFIX__MULTI_INCLUDE_DIR/\')"\n'
    '\tfi',
    '\tlocal _arch_base_lib_dir="$TERMUX__PREFIX_GLIBC_ARCH/$TERMUX__PREFIX__BASE_LIB_SUBDIR"\n'
    '\tlocal _arch_base_inc_dir="$TERMUX__PREFIX_GLIBC_ARCH/$TERMUX__PREFIX__BASE_INCLUDE_SUBDIR"\n'
    '\tlocal _arch_multi_inc_dir="$TERMUX__PREFIX_GLIBC_ARCH/$TERMUX__PREFIX__MULTI_INCLUDE_SUBDIR"\n'
    '\tlocal _arch_lib_dir="$_arch_base_lib_dir"\n'
    '\tif [ "$TERMUX_ARCH" != "$TERMUX_REAL_ARCH" ]; then\n'
    '\t\t_arch_lib_dir="$TERMUX__PREFIX_GLIBC_ARCH/$TERMUX__PREFIX__MULTI_LIB_SUBDIR"\n'
    '\tfi\n'
    '\tif [ ! -d "$_arch_lib_dir/" ]; then\n'
    '\t\ttermux_error_exit "glibc library directory was not found (\'$_arch_lib_dir/\')"\n'
    '\tfi\n'
    '\tif [ ! -f "$_arch_lib_dir/libgcc_s.so" ] && [ ! -f "$_arch_lib_dir/libgcc_s.so.1" ] && [ ! -f "$TERMUX__PREFIX__LIB_DIR/libgcc_s.so" ] && [ ! -f "$TERMUX__PREFIX__LIB_DIR/libgcc_s.so.1" ]; then\n'
    '\t\ttermux_error_exit "libgcc not found, there is a risk of incorrect compiler operation"\n'
    '\tfi\n'
    '\tif [ ! -d "$_arch_base_inc_dir/" ]; then\n'
    '\t\ttermux_error_exit "glibc base header directory was not found (\'$_arch_base_inc_dir/\')"\n'
    '\tfi\n'
    '\tif [ "$TERMUX_ARCH" != "$TERMUX_REAL_ARCH" ] && [ ! -d "$_arch_multi_inc_dir/" ]; then\n'
    '\t\ttermux_error_exit "glibc multi header directory was not found (\'$_arch_multi_inc_dir/\')"\n'
    '\tfi\n'
    '\tif [ "$TERMUX_PKG_NAME" != "glibc" ]; then\n'
    '\t\tCPPFLAGS+=" -isystem ${TERMUX__PREFIX__INCLUDE_DIR}"\n'
    '\t\tLDFLAGS+=" -L${TERMUX__PREFIX__LIB_DIR} -Wl,-rpath=${TERMUX__PREFIX__LIB_DIR}:${_arch_lib_dir} -Wl,-rpath-link=${TERMUX__PREFIX__LIB_DIR}:${_arch_lib_dir}"\n'
    '\tfi',
)
replace_once(
    "scripts/build/toolchain/termux_setup_toolchain_gnu.sh",
    '\texport PATH_DYNAMIC_LINKER="$TERMUX__PREFIX__BASE_LIB_DIR/$DYNAMIC_LINKER"',
    '\texport PATH_DYNAMIC_LINKER="$_arch_base_lib_dir/$DYNAMIC_LINKER"',
)
replace_once(
    "scripts/build/toolchain/termux_setup_toolchain_gnu.sh",
    '\t\tif ! tr \':\' \'\\n\' <<< "$PATH" | grep -q "^$TERMUX_PREFIX/bin$"; then\n'
    '\t\t\texport PATH="$TERMUX_PREFIX/bin:$PATH"\n'
    '\t\tfi',
    '\t\tif ! tr \':\' \'\\n\' <<< "$PATH" | grep -q "^$TERMUX__PREFIX_GLIBC_ARCH/bin$"; then\n'
    '\t\t\texport PATH="$TERMUX__PREFIX_GLIBC_ARCH/bin:$PATH"\n'
    '\t\tfi\n'
    '\t\tif ! tr \':\' \'\\n\' <<< "$PATH" | grep -q "^$TERMUX_PREFIX/bin$"; then\n'
    '\t\t\texport PATH="$TERMUX_PREFIX/bin:$PATH"\n'
    '\t\tfi',
)

# 5. scripts/build/termux_step_massage.sh & scripts/build/termux_create_pacman_subpackages.sh
replace_once(
    "scripts/build/termux_step_massage.sh",
    '\tlocal ADDING_PREFIX=""\n'
    '\tif [ "$TERMUX_PACKAGE_LIBRARY" = "glibc" ]; then\n'
    '\t\tADDING_PREFIX="glibc/"\n'
    '\tfi',
    '\tlocal ADDING_PREFIX=""\n'
    '\tif [ "$TERMUX_PACKAGE_LIBRARY" = "glibc" ]; then\n'
    '\t\tADDING_PREFIX="${TERMUX_PREFIX#"${TERMUX_PREFIX_CLASSICAL}/"}/"\n'
    '\tfi',
)
replace_once(
    "scripts/build/termux_step_massage.sh",
    '\t# Remove ldconfig cache:\n'
    '\trm -f glibc/etc/ld{,32}.so.cache\n'
    '\trm -rf glibc/var/cache/ldconfig{,32}',
    '\t# Remove ldconfig cache:\n'
    '\trm -f {arch,glibc}/etc/ld{,32}.so.cache\n'
    '\trm -rf {arch,glibc}/var/cache/ldconfig{,32}',
)
replace_once(
    "scripts/build/termux_step_massage.sh",
    '\tif [ "$TERMUX_PACKAGE_LIBRARY" = "glibc" ]; then\n'
    '\t\tfor file in glibc/sbin/*; do if test -f "$file"; then mv "$file" glibc/bin/; fi; done\n'
    '\tfi',
    '\tif [ "$TERMUX_PACKAGE_LIBRARY" = "glibc" ]; then\n'
    '\t\tfor file in ${ADDING_PREFIX}sbin/*; do if test -f "$file"; then mv "$file" ${ADDING_PREFIX}bin/; fi; done\n'
    '\tfi',
)
replace_once(
    "scripts/build/termux_create_pacman_subpackages.sh",
    '\tlocal _ADD_PREFIX=""\n'
    '\tif [[ "$TERMUX_PACKAGE_LIBRARY" == \'glibc\' ]]; then\n'
    '\t\t_ADD_PREFIX="glibc/"\n'
    '\tfi',
    '\tlocal _ADD_PREFIX=""\n'
    '\tif [[ "$TERMUX_PACKAGE_LIBRARY" == \'glibc\' ]]; then\n'
    '\t\t_ADD_PREFIX="${TERMUX_PREFIX#"${TERMUX_PREFIX_CLASSICAL}/"}/"\n'
    '\tfi',
)

# 6. scripts/build/termux_step_copy_into_massagedir.sh
replace_once(
    "scripts/build/termux_step_copy_into_massagedir.sh",
    'tar -C "$TERMUX_PREFIX_CLASSICAL" -N "$TERMUX_BUILD_TS_FILE" --exclude=\'tmp\' --exclude=\'__pycache__\' -cf - . | \\',
    'tar -C "$TERMUX_PREFIX_CLASSICAL" -N "$TERMUX_BUILD_TS_FILE" --exclude=\'tmp\' --exclude=\'home\' --exclude=\'__pycache__\' -cf - . | \\',
)

# 7. scripts/build/configure/termux_step_configure_cmake.sh
replace_once(
    "scripts/build/configure/termux_step_configure_cmake.sh",
    '\t\t-DCMAKE_FIND_ROOT_PATH=$TERMUX_PREFIX \\',
    '\t\t-DCMAKE_FIND_ROOT_PATH="$(if [ "$TERMUX_PACKAGE_LIBRARY" = "glibc" ]; then echo "$TERMUX_PREFIX;$TERMUX__PREFIX_GLIBC_ARCH"; else echo "$TERMUX_PREFIX"; fi)" \\',
)

print("All Cosmic IDE build-system patches applied successfully.")
EOF
