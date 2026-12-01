#! /bin/bash

CROWNFOLDER=${1}
ANALYSIS=${2}
CONFIG=${3}
SAMPLES=${4}
ERAS=${5}
SCOPE=${6}
SHIFTS=${7}
INSTALLDIR=${8}
BUILDDIR=${9}
QUANTITIESMAP=${10}
SPDLOG_PREBUILT_LIB=${11}
SPDLOG_PREBUILT_INCLUDE=${12}
NANOAOD_VERSION=${13:-none}

echo "--- CROWN Friends Compilation ---"
echo "Crown folder: ${CROWNFOLDER}"
echo "Install dir:  ${INSTALLDIR}"
echo "Build dir:    ${BUILDDIR}"
echo "Analysis:     ${ANALYSIS}"
echo "spdlog lib:   ${SPDLOG_PREBUILT_LIB}"
echo "spdlog include: ${SPDLOG_PREBUILT_INCLUDE}"

# Exit on any error or pipe failure
set -o pipefail
set -e

# Use 2 threads for Friends compilation to avoid OOM during linking
THREADS=2

echo "Using ${THREADS} threads for compilation"
echo "Active Python: $(which python)"
echo "Active CMake:  $(which cmake)"

# Ensure Build Directory exists
mkdir -p "${BUILDDIR}"

# --- CMake Configuration ---
# We use the compilers and libraries provided by the container's Conda 'env'
CONDA_CC="$(find "${CONDA_PREFIX}/bin" -maxdepth 1 -name '*-cc' | head -n1)"
CONDA_CXX="$(find "${CONDA_PREFIX}/bin" -maxdepth 1 -name '*-c++' | head -n1)"
if [[ -z "${CONDA_CC}" || -z "${CONDA_CXX}" ]]; then
    echo "ERROR: Could not locate conda env compilers in ${CONDA_PREFIX}/bin"
    exit 1
fi
echo "Using CC:  ${CONDA_CC}"
echo "Using CXX: ${CONDA_CXX}"

if cmake "${CROWNFOLDER}" \
    -DANALYSIS="${ANALYSIS}" \
    -DCONFIG="${CONFIG}" \
    -DSAMPLES="${SAMPLES}" \
    -DERAS="${ERAS}" \
    -DSCOPES="${SCOPE}" \
    -DSHIFTS="${SHIFTS}" \
    -DINSTALLDIR="${INSTALLDIR}" \
    -DPRODUCTION=True \
    -DFRIENDS=true \
    -DQUANTITIESMAP="${QUANTITIESMAP}" \
    -DSPDLOG_PREBUILT_LIB="${SPDLOG_PREBUILT_LIB}" \
    -DSPDLOG_PREBUILT_INCLUDE="${SPDLOG_PREBUILT_INCLUDE}" \
    -DNANOAOD_VERSION="${NANOAOD_VERSION}" \
    -DCMAKE_PREFIX_PATH="$(root-config --prefix)" \
    -DCMAKE_C_COMPILER="${CONDA_CC}" \
    -DCMAKE_CXX_COMPILER="${CONDA_CXX}" \
    -B"${BUILDDIR}" 2>&1 | tee "${BUILDDIR}/cmake.log"; then
    echo "CMake finished successfully"
else
    echo "-------------------------------------------------------------------------"
    echo "CMake failed, check the log file ${BUILDDIR}/cmake.log"
    echo "-------------------------------------------------------------------------"
    sleep 0.1 # wait for the log file to be written
    exit 1
fi

cd "${BUILDDIR}"
echo "Starting compilation..."

if make install -j "${THREADS}" 2>&1 | tee "${BUILDDIR}/build.log"; then
    echo "CROWN Friends build and installation successful."
else
    echo "ERROR: Build failed. See ${BUILDDIR}/build.log"
    exit 1
fi
