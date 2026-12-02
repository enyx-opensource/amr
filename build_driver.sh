#!/usr/bin/env bash

# Copyright (c) 2023 - 2026 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#
# Standalone AMI kernel driver build (independent from the hw and fw stages).
# Builds the .deb packages from sw/AMI: ami, libami, amitool.
# The sources are built from a private copy of sw/AMI, so concurrent runs with
# different -output directories do not interfere with each other.
#
# Usage:
#   ./build_driver.sh [-output <dir>]

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AMI_SRC="${SCRIPT_DIR}/sw/AMI"
EXPECTED_DEBS=(ami libami amitool)

# Build results directory. Defaults to the current directory.
OUTPUT_DIR="$(pwd)"

print_help() {
	cat <<-EOF
	================================ AMI driver build script ================================

	  -output <path>      Directory where build_ami/ is written. Created if missing.
	                      Use a distinct directory per concurrent run.
	                      Default: current directory
	  -h, -help, --help   Show this help message

	Examples:
	  ./build_driver.sh
	  ./build_driver.sh -output /data/runs/ami_1

	=========================================================================================
	EOF
}

while [[ $# -gt 0 ]]; do
	case "$1" in
	-h|-help|--help)
		print_help
		exit 0
		;;
	-output|--output|-out|--out)
		shift
		if [[ -z "${1:-}" ]]; then
			echo "Error: -output requires a path argument" >&2
			exit 1
		fi
		mkdir -p "$1"
		OUTPUT_DIR="$(cd "$1" && pwd)"
		;;
	*)
		echo "Error: Unknown option '$1'" >&2
		echo "Run './build_driver.sh -help' for usage information" >&2
		exit 1
		;;
	esac
	shift
done

for tool in dpkg-deb python3 git; do
	if ! command -v "${tool}" >/dev/null 2>&1; then
		echo "Error: required tool '${tool}' not found" >&2
		exit 1
	fi
done

if [[ ! -d "/lib/modules/$(uname -r)/build" ]]; then
	echo "Error: kernel headers for $(uname -r) not found (/lib/modules/$(uname -r)/build)." >&2
	echo "       Install them: sudo apt install linux-headers-$(uname -r)" >&2
	exit 1
fi

# The package scripts read GIT_HASH/GIT_DATE with git commands run from the current
# directory. Pin them to this repository so the output dir may be anywhere.
if ! GIT_DIR_ABS="$(git -C "${SCRIPT_DIR}" rev-parse --absolute-git-dir 2>/dev/null)"; then
	echo "Error: ${SCRIPT_DIR} is not inside a git repository (needed for GIT_HASH/GIT_DATE)" >&2
	exit 1
fi
export GIT_DIR="${GIT_DIR_ABS}"
export GIT_WORK_TREE="${SCRIPT_DIR}"

echo "Using output dir=${OUTPUT_DIR}"

# The packaging scripts build in place (make clean/make in driver, api, app):
# work on a private copy of sw/AMI, removed on exit.
WORK_DIR="$(mktemp -d "${OUTPUT_DIR}/.ami_src.XXXXXX")"
trap 'rm -rf "${WORK_DIR}"' EXIT
cp -a "${AMI_SRC}/." "${WORK_DIR}/"

cd "${OUTPUT_DIR}"
"${WORK_DIR}/scripts/build.sh" -driver ami

# sw/AMI/scripts/build.sh exits 0 even when no package was produced: check ourselves.
missing=0
for pkg in "${EXPECTED_DEBS[@]}"; do
	if ! compgen -G "${OUTPUT_DIR}/build_ami/${pkg}_*.deb" >/dev/null; then
		echo "Error: package '${pkg}' not found in ${OUTPUT_DIR}/build_ami" >&2
		missing=1
	fi
done
if [[ "${missing}" -ne 0 ]]; then
	exit 1
fi

echo "OK: ${EXPECTED_DEBS[*]} packages in ${OUTPUT_DIR}/build_ami"
