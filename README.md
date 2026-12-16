<p align="center"><img src="design/logo/triton-finance-mark.svg" width="96" height="96" alt="Triton Finance logo"></p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/dashboard-dark.webp">
  <img alt="The Triton Finance dashboard in two columns (cashflow, net worth, spending and outflows) beside the AI assistant answering a question about savings" src="docs/screenshots/dashboard-light.webp">
</picture>

# Triton Finance: personal finance for everyone

<b>[Issues](https://github.com/tritonnetlabs/TritonFinance/issues) • [Discussions](https://github.com/tritonnetlabs/TritonFinance/discussions) • [Roadmap](docs/roadmap.md)</b>

Triton Finance is a full-featured personal finance and wealth management app:
accounts and balances, transactions and rules, budgets, investments, loans,
goals, reports and an AI assistant, for one person or a whole household.

## Hosting Triton Finance

Triton Finance can be [self-hosted with Docker](docs/hosting/docker.md) or on
Kubernetes with the [Helm chart](charts/triton-finance/README.md).
It can be used from a browser, the macOS desktop app, the mobile app, API
clients, and LLM agents. See [Triton Finance Clients](docs/clients.md) for an overview.

Download the compose files from the [latest release](https://github.com/tritonnetlabs/TritonFinance/releases/latest), as the Docker guide does. The `compose.example*.yml` files on `main` follow development and can need a newer image than the `stable` one.

## Local Development Setup

**If you are trying to _self-host_ the app, [read this guide to get started](docs/hosting/docker.md).**

The instructions below are for developers working on the app.

### Requirements

- See `.ruby-version` file for required Ruby version
- PostgreSQL >9.3 (latest stable version recommended)
- Redis > 5.4 (latest stable version recommended)

### Getting Started

```sh
git clone https://github.com/tritonnetlabs/TritonFinance.git triton-finance
cd triton-finance
cp .env.local.example .env.local
bin/setup
bin/dev

# Optionally, load demo data
rake demo_data:default
```

Visit http://localhost:3000 to view the app.

If you loaded the optional demo data, log in with these credentials:

- Email: `user@example.com`
- Password: `Password1!`

### Further guides

- [Repository guidance](AGENTS.md) and [development guides](docs/llm-guides/README.md)
- [Contributing](CONTRIBUTING.md)
- [Branding and identifiers](docs/llm-guides/branding.md)
- Dev containers: see the `.devcontainer` folder and [this guide](https://code.visualstudio.com/docs/devcontainers/containers)

## License and Attribution

Triton Finance is distributed under the [AGPLv3 license](LICENSE).

Triton Finance is based on the open-source Maybe Finance codebase. It is **not
affiliated with or endorsed by** Maybe Finance Inc. "Maybe" is a trademark of
Maybe Finance Inc.
