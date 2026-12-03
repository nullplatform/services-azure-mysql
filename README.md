# services-azure-mysql

Nullplatform **dependency service** that creates a **database** on an existing **Azure Database for MySQL
Flexible Server**, or attaches one that already exists, and gives each linked application its own MySQL
user with the privileges it asks for. The service never creates or deletes servers, and never drops
databases.

## What it does

| Capability | Notes |
| :---- | :---- |
| Create | `CREATE DATABASE` with the chosen collation (character set derived). Refused if the database already exists: the service never adopts someone else's database by accident |
| Attach | **Create database** off: registers a database that already exists on the server, e.g. to bring an existing application under nullplatform. **Off unless the installation enables it** (`MYSQL_ALLOW_ATTACH=true`), because it hands an existing database, and through links its data, to whoever creates the service; `MYSQL_ATTACH_ALLOWED` limits it to matching names. System databases are always refused |
| Name | Given at creation, or derived from the service slug (`orders-db` → `orders_db`). Letters, digits and underscores, up to 64. Fixed after creation |
| Delete | Refused while applications are linked. **Keeps the database and its data**: drop it by hand if it has to go |
| Test Connection from Admin | Custom action: connects as the admin and checks that the database exists |

## Links

**Connect** creates a MySQL user for the link, named `np_<link id>` (32 characters, MySQL's limit), with
the privileges of the permissions chosen when linking, on this database only:

| Permission | Default | Grants (from [`values.yaml`](./azure-mysql/values.yaml)) |
| :---- | :---- | :---- |
| Read | on | `SELECT`, `SHOW VIEW`, `CREATE TEMPORARY TABLES`, `EXECUTE` |
| Write | off | `INSERT`, `UPDATE`, `DELETE` (never `TRUNCATE`) |
| Migrations | off | `CREATE`, `ALTER`, `INDEX`, `DROP`, `REFERENCES`, views, routines, triggers, events |

Right after creating the user, the link connects with it (`SELECT 1` on the database), so a link that ends
well is a working connection.

The application receives these variables through the link's exported attributes. nullplatform names
each one `<service slug>_<attribute>` in upper case, so a service `orders-db` delivers `ORDERS_DB_MYSQL_HOST`,
and several MySQL services linked to one application never collide. Values follow the link's dimensions
(a link for `production` and another for `staging` give each environment its own user):

| Variable | Value |
| :---- | :---- |
| `<SLUG>_MYSQL_HOST` | Server hostname |
| `<SLUG>_MYSQL_PORT` | Server port |
| `<SLUG>_MYSQL_DATABASE` | Database name |
| `<SLUG>_MYSQL_USERNAME` | The link's user |
| `<SLUG>_MYSQL_PASSWORD` | Its password, as a secret variable |
| `<SLUG>_MYSQL_JDBC_URL` | `jdbc:mysql://<host>:<port>/<database>?sslMode=VERIFY_IDENTITY`, without credentials |

**Rotate password**: edit the link, check *Rotate password* and save. The user gets a new password at once
(the old one stops working) and the link the new value: **redeploy the application** to pick it up. A
link update also re-applies the link's privileges, and recreates the user if someone dropped it.

**Unlink** drops the link's user. The database and its data stay.

## Layout

```
azure-mysql/
  entrypoint/   entrypoint (agent calls it), service and link (route an action to its workflow)
  workflows/    create, update, delete, read, test-connection-from-admin, link, link-update, unlink
  scripts/      one script per action; lib/context (server, the service's database) and lib/mysql
  specs/        service-spec.json.tpl, actions/ and links/connect.json.tpl
  publish/      publishes the service as the package np-azure-mysql (release workflow only)
  values.yaml   the privileges of each permission
Dockerfile      worker image: worker-bridge + MariaDB client + yq + this service
mise.toml       run it on your machine as a package (`np package run`)
```

## Configuration

The worker's environment, set by the organization when installing (see below):

| Variable | Required | Purpose |
| :---- | :---- | :---- |
| `MYSQL_HOST` | yes | The Flexible Server, e.g. `myserver.mysql.database.azure.com` |
| `MYSQL_PORT` | no, `3306` | Its port |
| `MYSQL_ADMIN_USERNAME` | yes | A user that can create databases and users and grant privileges |
| `MYSQL_ADMIN_PASSWORD` | yes | Its password. Pass it from a Kubernetes secret, never in plain values |
| `MYSQL_ALLOW_ATTACH` | no, `false` | `true` lets services attach an existing database. Anyone who can create the service can then reach any attachable database: narrow it with `MYSQL_ATTACH_ALLOWED` |
| `MYSQL_ATTACH_ALLOWED` | no | Extended regex the whole database name must match to be attached, e.g. `legacy_[a-z0-9_]+` |
| `MYSQL_SSL_CA` | no | A CA bundle path, if the image's CA bundle does not cover the server's certificate |

Connections always use TLS and verify the server's certificate and hostname. Credentials reach the client
through a temporary `0600` file, never the command line.

One installation serves **one server**. To keep production databases on their own server, install the
package twice (two agents, or two channels with different selectors), each with its own server.

The admin user needs, on the server: `CREATE` (databases), `CREATE USER`, and `GRANT OPTION` with every
privilege in [`values.yaml`](./azure-mysql/values.yaml). Azure's server admin login has them all.

## Install in your organization

The service is published as the package `np-azure-mysql` (specification "Azure MySQL"), visible to every
organization. How installing a package works, how to upgrade and when to fork instead are in the
[package installation guide](https://docs.nullplatform.com/docs/packages/install).

```hcl
# ── agent ────────────────────────────────────────────────────────────
# In tofu-modules' nullplatform/agent:
  worker_orchestrated_packages = ["np-azure-mysql"]

  worker = {
    patches = [{
      target = { package = "np-azure-mysql" }
      merge = {
        spec = {
          containers = [{
            name = "worker"
            env = [
              { name = "MYSQL_HOST",           value = "<server>.mysql.database.azure.com" },
              { name = "MYSQL_ADMIN_USERNAME", value = "<admin user>" },
              { name = "MYSQL_ADMIN_PASSWORD", valueFrom = { secretKeyRef = { name = "<secret>", key = "<key>" } } },
            ]
          }]
        }
      }
    }]
  }

# ── nullplatform layer ───────────────────────────────────────────────
module "azure_mysql" {
  source = "git::https://github.com/nullplatform/tofu-modules.git//nullplatform/service_package_installation?ref=v9.16.0"

  nrn                  = var.nrn
  package_slug         = "np-azure-mysql"
  package_version      = "X.Y.Z" # a release of this repository, without the v
  agent_tags_selectors = { cluster = "runtime" } # must match the agent's TAGS
}
```

Prerequisites: an agent whose `TAGS` match the channel's `tags_selectors`, with
`public.ecr.aws/nullplatform/*` in `worker.allowedRegistries`, and network access from the worker to the
server on its port (Flexible Server firewall rules or private access).

## Local testing

The steps only need network access to a test server, so the service runs on your machine: export
`MYSQL_HOST`, `MYSQL_ADMIN_USERNAME` and `MYSQL_ADMIN_PASSWORD` in your shell and use `np package run`
(below), which forwards them to the worker. Each push to a pull request also publishes
`beta/agent-plugins/services/azure-mysql:test-<branch>-<sha>` (see [Image tags](#image-tags)) to try the
change on an agent behind a channel no production workload selects.

## Run locally as a package

`np package run` runs this service on your machine the way production does: a
local controlplane-agent that registers with the platform, spawns the worker
image built from this repo, and hands it every action routed to it. No cluster,
no publish. The two tasks in `mise.toml` are the whole contract with the CLI:

| Command | Runs | Does |
|---|---|---|
| `np package build --image` | `mise run build:image` | Builds `azure-mysql-worker:dev` |
| `np package run` | `mise run run` | Builds the image, then starts the local agent |

Prerequisites: **Docker** with host networking (Linux as is; on Docker Desktop
enable *host networking*), **[mise](https://mise.jdx.dev)** (`mise trust` once
here), an **`NP_API_KEY`** for the agent to register with, and `np` from the
**alpha** channel, which carries `np package run`:

```bash
curl -fsSL https://cli.nullplatform.com/install.sh | VERSION=alpha sh   # ~/.local/bin/np
np package run --help                                                   # must list --no-forward-env
```

```bash
export NP_API_KEY=...
eval "$(aws configure export-credentials --format env)"   # cloud credentials as variables
np package run --log-level DEBUG                          # Ctrl+C to stop
```

The agent is tagged `package:azure-mysql` and `local:<your user>`. It receives an
action only when the service's notification channel selects those tags, so
point a channel at `local:<your user>` to route work to your machine.

> **Tags decide who gets the work.** Never start a local agent with tags a
> production channel selects: it would receive production actions.

`np package run` forwards your shell's environment to the agent container,
minus what describes your machine (`PATH`, `HOME`, `DOCKER_*`, `KUBECONFIG`,
`AWS_PROFILE` and the other file-pointing AWS variables), and the `run` task
passes the same variables to the worker through an `NP_WORKER_RULES` entry.
Every secret in your shell crosses too, and is readable with `docker inspect`;
pass `--no-forward-env` to forward nothing.

| Variable | Default | Purpose |
|---|---|---|
| `NP_API_KEY` | required | The key the agent registers with (`--api-key` also sets it) |
| `NP_LOG_LEVEL` | `INFO` | Agent log level (`--log-level` also sets it) |
| `NP_PACKAGE_SLUG` | `azure-mysql` | The slug in the `package:<slug>` tag, when published under another slug |
| `NP_LOCAL_USER` | `$USER` | The value of the `local:<user>` tag |
| `NP_AGENT_IMAGE` | `controlplane-agent:latest` | The agent image; needs worker rules (0.11.1+) |

The local run never changes what the platform runs. To ship the change, merge
it: the release publishes the image and registers the artifact.

## CI

| Workflow | When | What |
|---|---|---|
| branch-validation | PR | branch named `feat/…`, `fix/…`, `chore/…` |
| conventional-commit | PR | commit messages (release-please reads them) |
| shellcheck | PR | every bash script |
| trivy | PR | IaC misconfiguration and image scan, to the Security tab |
| beta | PR (opened, push, reopened) | publish-test-image-oci: pushes `beta/<image>:test-<branch>-<short sha>` and registers it as a nullplatform artifact |
| release | push to `main` | release-please → build and push `vX.Y.Z` and `latest` to ECR Public → nullplatform artifact → GitHub release |
| auto-merge-release | after release | merges the release PR |
| dependabot | daily / weekly | base image and shared workflow bumps |

## Image tags

| Image | Moved by | Use it to |
|---|---|---|
| `agent-plugins/services/<name>:vX.Y.Z` | its release, once | pin an exact version |
| `agent-plugins/services/<name>:latest` | each release | follow the last released version |
| `beta/agent-plugins/services/<name>:test-<branch>-<short sha>` | each push to a pull request of this repository | deploy a change to a test scope before merging it |

Beta images live in a separate repository that the beta role can write and the production role cannot, so a beta can never overwrite a released image. Pull requests from this repository can assume the beta role (fork and bot pull requests are skipped), and the tag carries the commit SHA, so two pull requests never overwrite each other by accident. Nothing deletes beta tags: they are ephemeral by convention. Each beta is also registered as its own nullplatform oci_image artifact (the `beta/` repository, under `NP_ARTIFACT_NRN`), separate from the release artifact, so it can be deployed to a test scope from the platform.

## Publishing

After adding the **Public ECR** service to the application, set in this repository:

| Name | Kind | Value |
|---|---|---|
| `AWS_ROLE_ARN_ECR_PUSH` | secret | the publisher role ARN the Public ECR service returns |
| `NP_ARTIFACT_NRN` | variable | the NRN of the organization that owns the artifacts |

`ARTIFACT_NP_API_KEY` comes from the organization. The release checks all three before building and fails with a clear error if one is missing. Beta images assume the role in the organization secret `AWS_BETA_ROLE_ARN` (no role is written in the workflow) and push to the image's `beta/` repository in ECR Public, which the dispatcher creates together with the production one. In this template repository neither workflow runs.
