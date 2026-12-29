#!/usr/bin/env bash

set -euo pipefail

SOURCE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# Load shared DV functions
COMMON_LIB="/opt/dv/lib/common.sh"

[[ -r "${COMMON_LIB}" ]] || {
    echo "[ERROR] dv-base is not installed. Missing ${COMMON_LIB}" >&2
    exit 1
}

source "${COMMON_LIB}"

DV_GATE="${DV_ROOT}/dv-gate"
DV_GATE_STATE="${DV_STATE}/dv-gate"
DV_GATE_LOG="${DV_LOG}/dv-gate"

install_directories() {
    log_info "Creating DV-Gate directories"

    install -d -o root -g root -m 0755 \
        "${DV_GATE}/bin" \
        "${DV_GATE}/sbin" \
        "${DV_GATE}/lib" \
        "${DV_GATE}/etc"

    install -d -o root -g root -m 0750 \
        "${DV_GATE_STATE}" \
        "${DV_GATE_LOG}"
}

install_files() {
    log_info "Installing DV-Gate files"

    for directory in bin sbin lib; do
        if [[ -d "${SOURCE_DIR}/${directory}" ]]; then
            cp -a "${SOURCE_DIR}/${directory}/." \
                "${DV_GATE}/${directory}/"
        fi
    done

    find "${SOURCE_DIR}/etc" -maxdepth 1 -type f \
        -name '*.sample' \
        -exec install -o root -g root -m 0640 \
        {} "${DV_GATE}/etc/" \;

    chown -R root:root "${DV_GATE}"
    chmod -R go-w "${DV_GATE}"
}

initialise_config() {
    local sample
    local filename
    local destination

    for sample in "${DV_GATE}/etc/"*.sample; do
        [[ -f "${sample}" ]] || continue

        filename="$(basename "${sample}" .sample)"
        destination="${DV_GATE}/etc/${filename}"

        if [[ ! -e "${destination}" ]]; then
            install -o root -g root -m 0640 \
                "${sample}" "${destination}"

            log_info "Created configuration: ${destination}"
        else
            log_info "Preserving configuration: ${destination}"
        fi
    done
}

main() {
    require_root
    require_debian

    log_info "Installing DV-Gate"

    install_directories
    install_files
    initialise_config

    log_info "DV-Gate installation completed"
}

main "$@"
