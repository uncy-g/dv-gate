# DV-Gate

DV-Gate is the network gateway and perimeter infrastructure capability of the daVinci (DV) ecosystem.

It provides controlled network access, service publishing and infrastructure management for DV deployments.

DV-Gate is implemented by the `dv-gate` component, built upon the common `dv-base` foundation.

## Responsibilities

- **Network gateway:** Routing and network connectivity between deployment networks.
- **Perimeter security:** Firewalling and controlled ingress/egress.
- **Reverse proxy:** Publishing selected internal services over HTTPS.
- **NAT:** Providing outbound internet connectivity to private infrastructure.
- **DNS:** Local name resolution and integration with external DNS services.
- **Bastion:** Controlled administrative access to infrastructure.
- **Network connectivity:** Integration with private overlay networks such as Tailscale (planned; not supported in this version).

### DHCP

DHCP server functionality is not included in the DV-Gate component.

The initial AWS deployment relies on AWS VPC DHCP services and
Netplan/systemd-networkd for network configuration.

DHCP server functionality is intended to be provided by a separate
optional component, `dv-dhcp`, for deployments that require it.


## Architecture

DV-Gate operates as an infrastructure capability, separate from application and storage services.

It provides network services to other DV components, including:

- DV-Data
- DV-Storage
- DV-Search
- DV-Media

DV-Gate does not own or manage the application data held by these services.

## Component Model

DV-Gate is composed of:

`DV-Gate = dv-base + dv-gate`

`dv-base` provides the common operating environment, shared libraries and deployment conventions.

`dv-gate` implements the DV-Gate capability.

Optional DHCP capability:

DV-Gate = dv-base + dv-gate [+ dv-dhcp]

## Installation

The `dv-gate` component requires `dv-base` to be installed first.

The installation entry point is:

`install.sh`

The installer:

- Validates the supported operating system.
- Loads the shared DV library.
- Establishes the DV-Gate installation directories.
- Installs component software and configuration templates.
- Initialises live configuration where it does not already exist.
- Preserves existing deployment configuration during subsequent installations.

## Installation Layout

Source repository and build definitions:

`/opt/dv/build/dv-gate/`

Installed runtime:

`/opt/dv/dv-gate/`

Shared libraries:

`/opt/dv/lib/`

Operational state:

`/var/opt/dv/dv-gate/`

Logs:

`/var/log/dv/dv-gate/`

## Repository Structure

| Directory | Purpose |
|---|---|
| `bin/` | User-facing commands and utilities |
| `sbin/` | Administrative scripts |
| `lib/` | DV-Gate-specific script libraries |
| `etc/` | Configuration templates and defaults |
| `docs/` | Technical documentation |

Common DV functionality is provided by `dv-base` through `/opt/dv/lib/common.sh`.

## Configuration

Sample configuration is maintained in the source repository.

Live configuration is maintained in the installed component directory:

`/opt/dv/dv-gate/etc/`

The installer must not overwrite existing live configuration.

### Forwarding and NAT

Forwarding and NAT are configured in `network.conf`:

| Setting | Purpose |
|---|---|
| `NETWORK_ENABLED` | Enables DV-Gate network management |
| `NETWORK_FORWARDING` | Enables IPv4 forwarding and the forward filter |
| `NETWORK_NAT` | Masquerades internal traffic leaving the external interface; requires `NETWORK_FORWARDING` |
| `NETWORK_EXTERNAL_INTERFACE` | External interface, required for forwarding |
| `NETWORK_INTERNAL_INTERFACES` | Bash array of internal interfaces, required for forwarding |

Apply changes with:

`systemctl restart dv-gate-network`

Internal interfaces can open connections to the external interface and to each
other. All other forwarded IPv4 traffic is dropped, including traffic for
interfaces that are not listed.

IPv4 forwarding is enabled by the service after the filter is loaded, and is
not persisted through `sysctl.d`.

Restarting or reloading `nftables.service` can flush the DV-Gate ruleset.
Restart `dv-gate-network` afterwards.

### Checking an installation

After installing, changing `network.conf` or rebooting, run:

`sudo /opt/dv/dv-gate/sbin/dv-gate-check`

It compares the running system with the configuration without changing
anything, and exits non-zero if a check fails. It does not test traffic through
the gateway, so also test connectivity from an internal machine.

### AWS

The EC2 source/destination check must be disabled on the DV-Gate instance (or
on its network interfaces) for forwarding and NAT to work. Otherwise AWS drops
traffic that is not addressed to or from the instance itself.

### Tailscale

Tailscale is not supported in this version. DV-Gate does not configure it, and
the forward filter drops traffic routed to or from Tailscale interfaces.

## Platform

Initial supported platform:

- Debian GNU/Linux 13 (Trixie)
- x86_64 and other architectures supported by Debian, subject to component requirements.

DV-Gate is intended for deployment on physical and virtual infrastructure.

## Status

Initial component installation framework established. Capability implementation remains under development.
