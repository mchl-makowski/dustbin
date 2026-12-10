# azure-devops-auth-check

A minimal Azure Pipelines "hello world" that checks Azure DevOps can sign in to Azure through each environment's service connection. It runs `az account show` once per environment (`dev`, `prod`) and deploys nothing.

## Prerequisites

- An Azure DevOps project with an Azure Resource Manager service connection per environment (workload identity federation recommended).
- Azure DevOps environments for dev and prod.
- An agent: the pipeline uses Microsoft-hosted `ubuntu-latest`. To use a self-hosted pool, change `pool:`.

## Use

Copy this directory to the machine you'll work from and run the text guide from it:

```bash
./wizard.sh
```

It prints each step and says where to do it: **[Browser]** (Azure DevOps), **[Editor]** or **[Terminal]**. You do every step yourself: the guide opens nothing, writes no files and runs no commands. The names you type in are used only to print exact URLs, YAML and git commands. The stages:

1. Your organization and project.
2. The dev/prod service connection names.
3. The dev/prod environment names.
4. The `targets` block to paste into `azure-pipelines.yml`.
5. The git commands that push `azure-pipelines.yml` to Azure Repos.
6. Creating the pipeline from that file.
7. Permitting the service connections and environments on the first run, and approving any environment checks.
8. Verifying that each stage's log shows the expected subscription and tenant, with fixes for the common errors.

To skip the guide, edit the `targets` defaults in `azure-pipelines.yml` by hand, or override them in the **Run pipeline** panel.

## Files

- `azure-pipelines.yml`: the pipeline. Manual trigger only.
- `wizard.sh`: text-only setup guide.
