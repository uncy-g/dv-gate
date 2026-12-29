# DV-Gate

DV-Gate is the network gateway and perimeter infrastructure component of the Da Vinci (DV) ecosystem.

It provides controlled network access, service publishing and infrastructure management for DV deployments.

## Responsibilities

- **Network gateway:** Routing and network connectivity between deployment networks.
- **Perimeter security:** Firewalling and controlled ingress/egress.
- **Reverse proxy:** Publishing selected internal services over HTTPS.
- **NAT:** Providing outbound internet connectivity to private infrastructure.
- **DNS:** Local name resolution and integration with external DNS services.
- **Bastion:** Controlled administrative access to infrastructure.
- **Network connectivity:** Integration with private overlay networks such as Tailscale.

## Architecture

DV-Gate operates as an infrastructure component, separate from application and storage services.

It provides network services to other DV components, including:

- DV-Data
- DV-Storage
- DV-Search
- DV-Media

DV-Gate does not own or manage the application data held by these services.

## Repository Structure

| Directory | Purpose |
|---|---|
| `bin/` | User-facing commands and utilities |
| `sbin/` | Administrative scripts |
| `lib/` | Shared script libraries |
| `etc/` | Configuration templates and defaults |
| `docs/` | Technical documentation |

## Deployment

Development source is maintained in `~/src/dv-gate`.

The intended installation location is:

`/opt/dv/dv-gate`

Runtime state and configuration should be maintained separately from the source repository.

## Platform

Initial target platform:

- Debian GNU/Linux 13 (Trixie)
- AWS EC2

## Status

Initial development and deployment setup.