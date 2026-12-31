#!/usr/bin/env bash

set -euo pipefail

SOURCE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

COMMON_LIB="/opt/dv/lib/common.sh"

[[ -r "${COMMON_LIB}" ]] || {
    echo "[ERROR] dv-base is not installed. Missing ${COMMON_LIB}" >&2
    exit 1
}

source "${COMMON_LIB}"

DV_GATE="${DV_ROOT}/dv-gate"
DV_GATE_STATE="${DV_STATE}/dv-gate"
DV_GATE_LOG="${DV_LOG}/dv-gate"

DNS_CONFIG="${DV_GATE}/etc/dns.conf"
DNSMASQ_CONFIG="${DV_GATE}/etc/dnsmasq.conf"
DNS_HOSTS="${DV_GATE}/etc/hosts"
DNSMASQ_INCLUDE="/etc/dnsmasq.d/dv-gate.conf"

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
    local sample filename destination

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

    # dnsmasq runs unprivileged and needs to read the hosts file.
    chown root:root "${DNS_HOSTS}"
    chmod 0644 "${DNS_HOSTS}"
}

install_systemd() {
    log_info "Installing DV-Gate systemd services"

    install -o root -g root -m 0644 \
        "${SOURCE_DIR}/systemd/dv-gate-network.service" \
        /etc/systemd/system/dv-gate-network.service

    systemctl daemon-reload
    systemctl enable dv-gate-network.service

    # The service remains active after running, so restart it to apply changes.
    systemctl restart dv-gate-network.service

    log_info "DV-Gate network service enabled"
}

install_dnsmasq() {

    if ! command -v dnsmasq >/dev/null 2>&1; then
        log_info "Installing dnsmasq"

        DEBIAN_FRONTEND=noninteractive apt-get install -y dnsmasq
    else
        log_info "dnsmasq is already installed"
    fi

    # Configure before starting the service.
    systemctl stop dnsmasq 2>/dev/null || true

    if ! command -v dig >/dev/null 2>&1; then
        log_info "Installing dig"

        DEBIAN_FRONTEND=noninteractive apt-get install -y dnsutils
    else
        log_info "dig is already installed"
    fi

}

configure_dnsmasq() {
    local DNS_ENABLED DNS_DHCP_ENABLED

    source "${DNS_CONFIG}"

    if [[ "${DNS_ENABLED:-false}" != "true" ]]; then
        log_info "DV-Gate DNS is disabled"

        rm -f "${DNSMASQ_INCLUDE}"
        systemctl disable --now dnsmasq 2>/dev/null || true
        return
    fi

    [[ "${DNS_DHCP_ENABLED:-false}" == "false" ]] ||
        die "DHCP is not supported by the current DV-Gate DNS implementation"

    [[ -f "${DNSMASQ_CONFIG}" ]] ||
        die "dnsmasq configuration not found: ${DNSMASQ_CONFIG}"

    [[ -f "${DNS_HOSTS}" ]] ||
        die "DNS hosts file not found: ${DNS_HOSTS}"

    install -d -o root -g root -m 0755 /etc/dnsmasq.d

    log_info "Installing dnsmasq configuration reference"

    cat > "${DNSMASQ_INCLUDE}" <<EOF
# DV-Gate dnsmasq configuration reference
conf-file=${DNSMASQ_CONFIG}
EOF

    chown root:root "${DNSMASQ_INCLUDE}"
    chmod 0644 "${DNSMASQ_INCLUDE}"

    log_info "Validating dnsmasq configuration"
    dnsmasq --test

    systemctl enable --now dnsmasq

    log_info "DV-Gate DNS service enabled"
}

install_nftables() {
    if ! command -v nft >/dev/null 2>&1; then
        log_info "Installing nftables"
        DEBIAN_FRONTEND=noninteractive apt-get install -y nftables
    else
        log_info "nftables is already installed"
    fi
}

main() {
    require_root
    require_debian

    log_info "Installing DV-Gate"

    install_directories
    install_files
    initialise_config

    update_package_index

    install_nftables

    install_systemd
    
    install_dnsmasq
    configure_dnsmasq

    log_info "DV-Gate installation completed"
}

main "$@"
