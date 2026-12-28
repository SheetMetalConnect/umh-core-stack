<p align="center">
  <img src="docs/assets/banner.svg" alt="umh-core-stack" width="100%">
</p>

<h1 align="center">umh-core-stack</h1>

Your own Unified Namespace, up and running with one command. For the factory, the classroom or the homelab. This is a community starter kit; for production support, talk to the [UMH team](https://www.umh.app/).

| Repository | Responsibility |
|---|---|
| umh-core-stack · you are here | Docker Compose stack around UMH Core, with example dataflows |
| [📡 uns-mqtt-simulator](https://github.com/SheetMetalConnect/uns-mqtt-simulator) | Simulated sheet metal company that fills the namespace |
| [🖥️ mqtt-explorer-macos](https://github.com/SheetMetalConnect/mqtt-explorer-macos) | Native Mac app to browse the topics |

## How it works

```mermaid
flowchart LR
    src["Machines, sensors, ERP"] --> umh["UMH Core"]
    mqtt["HiveMQ broker"] --> umh
    nr["Node-RED"] <--> umh
    umh -->|"historian flow"| db["TimescaleDB"]
    db --> gf["Grafana"]
```

## Use

| Guide | Contents |
|---|---|
| [Get started](docs/getting-started.md), or let [an AI agent](AGENTS.md) set it up | Install and configure |
| [Data modeling](docs/data-modeling.md), [integration patterns](docs/integration-patterns.md), [third-party components](docs/third-party.md) and [changelog](CHANGELOG.md) | Components and changelogs |
| [Check the stack](docs/getting-started.md#contributing) | Reproducible checks |
| [Operations](docs/operations.md), [networking](docs/networking.md), [historian](docs/historian.md) and [troubleshooting](docs/troubleshooting.md) | Operate and recover |

```bash
git clone https://github.com/SheetMetalConnect/umh-core-stack.git
cd umh-core-stack
tools/setup.sh
```

## Disclaimer

Shared as an open-source contribution under the [Apache 2.0 licence](LICENSE), as is and without warranty of any kind. Things can change without notice. UMH, Grafana, HiveMQ, Node-RED, TimescaleDB and other product names are trademarks of their respective owners; naming them implies no affiliation or endorsement. Everything here is generic and contains no customer-specific information.

For customer-specific requests, contact [Sheet Metal Connect](https://sheetmetalconnect.com/contact).
