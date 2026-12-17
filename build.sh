#!/usr/bin/env bash

# Copyright (c) 2023 - 2026 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#
# Top-level AMR build script.
# Builds BSP (amc_bsp), amc.elf and OSPI images.
# The AMI driver/debian packages are built separately by build_driver.sh.
#
# Usage:
#   ./build.sh -profile <v80|rave>
#   ./build.sh -xsa <path_to_xsa> -profile <v80|rave>
#   ./build.sh -sdt <path_to_sdt> -profile <v80|rave>
#   ./build.sh -profile <v80|rave> -output <dir>   # write build results to <dir>
#
# The tools are taken from the environment: source their settings
# before running this script.
#   source <Vivado install>/settings64.sh   # only to build the hardware (no -xsa / -sdt)
#   source <Vitis install>/settings64.sh
#   export PATH=<Vitis install>/gnu/armr5/lin/gcc-arm-none-eabi/bin:${PATH}   # R5 compiler

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Build results directory. Defaults to the current directory (historical behaviour).
OUTPUT_DIR="$(pwd)"

XSA="ve2302_xdma_base.xsa"
PROFILE="rave"
USE_XSA=false
USE_SDT=false
SDT=""
JOBS=8

# Vivado designs repo. Defaults to the public GitHub mirror; pass -designs <path or url>
# to use a local directory or another repository instead.
HW_REPO_URL_PUBLIC="https://github.com/Xilinx/amr_vivado_designs.git"
HW_REPO_URL="${HW_REPO_URL_PUBLIC}"

# Profile name -> repo-relative path to the Vivado platform directory
declare -A PROFILE_PLATFORM_PATHS=(
	[rave]="emb_plus_ve2302/platforms/ve2302_amr_base"
	[v80]="alveo_v80/platforms/v80_base"
)

print_help() {
	cat <<-EOF
	=================================== AMR Build script ====================================

	  -profile <name>     Profile to build for (${!PROFILE_PLATFORM_PATHS[*]}, v80ll with -xsa or -sdt)
	  -xsa <path>         XSA to generate BSP from
	  -sdt <path>         SDT folder path
	  -designs <path|url> Use a local amr_vivado_designs directory or another repository
	                      instead of the public GitHub mirror (-internal is an alias)
	  -output <path>      Directory where build results are written (build_<profile>,
	                      build_amc, amc_bsp). Created if missing.
	                      Default: current directory
	  -jobs <n>           Number of parallel synthesis/implementation jobs (default: ${JOBS})
	  -h, -help, --help   Show this help message

	Examples:
	  ./build.sh -profile rave
	  ./build.sh -sdt /path/to/sdt -profile v80
	  ./build.sh -xsa /path/to/example.xsa -profile rave
	  ./build.sh -profile v80 --designs ../amr_vivado_designs
	  ./build.sh -profile v80 --designs ../amr_vivado_designs -jobs 24
	  ./build.sh -profile v80ll -xsa /path/to/example.xsa
	  ./build.sh -profile v80 --designs ../amr_vivado_designs -output /data/runs/v80

	=========================================================================================
	EOF
}

# Stops with the way to set up a tool when its environment variable is not set.
# $1: variable set by the settings64.sh of the tool, $2: name of the tool
require_tool_env() {
	if [[ -z "${!1:-}" ]]; then
		echo "Error: ${1} is not set. Source the settings64.sh of ${2} before running this script." >&2
		exit 1
	fi
}

resolve_absolute_path() {
	if [[ "$1" = /* ]]; then
		echo "$1"
	else
		echo "$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
	fi
}

while [[ $# -gt 0 ]]; do
	case "$1" in
	-h|-help|--help)
		print_help
		exit 0
		;;
	-xsa|--xsa)
		shift
		if [[ -z "${1:-}" ]]; then
			echo "Error: -xsa requires a path argument"
			exit 1
		fi
		XSA="$(resolve_absolute_path "$1")"
		USE_XSA=true
		echo "Using xsa=${XSA}"
		;;
	-profile|--profile)
		shift
		if [[ -z "${1:-}" ]]; then
			echo "Error: -profile requires a profile name"
			exit 1
		fi
		PROFILE="$1"
		echo "Using profile=${PROFILE}"
		;;
	-sdt|--sdt)
		shift
		if [[ -z "${1:-}" ]]; then
			echo "Error: -sdt requires a path argument"
			exit 1
		fi
		SDT="$(resolve_absolute_path "$1")"
		USE_SDT=true
		echo "Using sdt=${SDT}"
		;;
	-designs|--designs|-internal|--internal)
		shift
		if [[ -z "${1:-}" ]]; then
			echo "Error: -designs requires a path or a url argument"
			exit 1
		fi
		if [[ -d "$1" ]]; then
			HW_REPO_URL="$(resolve_absolute_path "$1")"
		else
			HW_REPO_URL="$1"
		fi
		echo "Using designs repo=${HW_REPO_URL}"
		;;
	-output|--output|-out|--out)
		shift
		if [[ -z "${1:-}" ]]; then
			echo "Error: -output requires a path argument"
			exit 1
		fi
		OUTPUT_DIR="$(resolve_absolute_path "$1")"
		echo "Using output dir=${OUTPUT_DIR}"
		;;
	-jobs|--jobs)
		shift
		if [[ ! "${1:-}" =~ ^[1-9][0-9]*$ ]]; then
			echo "Error: -jobs requires a positive integer"
			exit 1
		fi
		JOBS="$1"
		echo "Using jobs=${JOBS}"
		;;
	*)
		echo "Warning: Unknown option '$1' (ignored)"
		;;
	esac
	shift
done

if $USE_XSA && $USE_SDT; then
	echo "Error: -xsa and -sdt are mutually exclusive"
	exit 1
fi

if ! $USE_XSA && ! $USE_SDT; then
	if [[ -z "${PROFILE_PLATFORM_PATHS[$PROFILE]+x}" ]]; then
		echo "Error: No hardware platform for profile '${PROFILE}' (available: ${!PROFILE_PLATFORM_PATHS[*]}). Pass -xsa or -sdt."
		exit 1
	fi
	require_tool_env XILINX_VIVADO Vivado
fi

require_tool_env XILINX_VITIS Vitis
if ! command -v armr5-none-eabi-gcc >/dev/null 2>&1; then
	echo "Error: armr5-none-eabi-gcc is not in the PATH. Add the R5 compiler of Vitis to it:" >&2
	echo "       export PATH=\${XILINX_VITIS}/gnu/armr5/lin/gcc-arm-none-eabi/bin:\${PATH}" >&2
	exit 1
fi

# All build results (build_*, amc_bsp) are created relative to the current directory
mkdir -p "${OUTPUT_DIR}"
cd "${OUTPUT_DIR}"

# Build HW from source when no XSA or SDT is provided
if ! $USE_XSA && ! $USE_SDT; then
	HW_DIR="build_${PROFILE}"
	rm -rf "${HW_DIR}"
	mkdir -p "${HW_DIR}"
	pushd "${HW_DIR}"

	platform_path="${PROFILE_PLATFORM_PATHS[$PROFILE]}"
	if [[ -d "${HW_REPO_URL}" ]]; then
		echo "Copying local repo ${HW_REPO_URL}"
		mkdir -p amr_vivado_designs
		tar -C "${HW_REPO_URL}" --exclude=.git --exclude=project --exclude=project_sdt -cf - . |
			tar -C amr_vivado_designs -xf -
	else
		echo "Cloning ${HW_REPO_URL}"
		git clone "${HW_REPO_URL}" amr_vivado_designs
	fi
	cd "amr_vivado_designs/${platform_path}"

	make xsa JOBS="${JOBS}"
	XSA="$(realpath "project/$(basename "${platform_path}").xsa")"
	USE_XSA=true

	popd
fi

# Build OSPI and AMC FW
if $USE_XSA; then
	"${SCRIPT_DIR}/fw/AMC/scripts/build.sh" -xsa "${XSA}" -profile "${PROFILE}"
else
	"${SCRIPT_DIR}/fw/AMC/scripts/build.sh" -sdt "${SDT}" -profile "${PROFILE}"
fi
