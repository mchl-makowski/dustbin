#!/usr/bin/env bash
#
# Text guide for setting up and running azure-pipelines.yml in Azure DevOps.
# It only prints instructions: it opens nothing, writes no files and runs no commands.
# The names you type in are used only to print exact URLs, YAML and commands.

set -euo pipefail

if [[ -t 1 ]] && command -v tput >/dev/null 2>&1 && [[ "$(tput colors 2>/dev/null || echo 0)" -ge 8 ]]; then
  BOLD=$(tput bold); DIM=$(tput dim); RESET=$(tput sgr0)
  BLUE=$(tput setaf 4); GREEN=$(tput setaf 2); YELLOW=$(tput setaf 3)
else
  BOLD=""; DIM=""; RESET=""; BLUE=""; GREEN=""; YELLOW=""
fi

TOTAL_STAGES=8
STAGE_INDEX=0
GUIDE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

stage() {
  [[ -t 1 ]] && printf '\033[2J\033[3J\033[H'
  STAGE_INDEX=$((STAGE_INDEX + 1))
  printf '\n%s%s▸ Stage %s/%s · %s%s\n' "$BOLD" "$BLUE" "$STAGE_INDEX" "$TOTAL_STAGES" "$1" "$RESET"
}
where() { printf '\n  %s%s[%s]%s\n' "$BOLD" "$YELLOW" "$1" "$RESET"; }
say()   { printf '  %s\n' "$1"; }
step()  { printf '  %s•%s %s\n' "$BLUE" "$RESET" "$1"; }
note()  { printf '  %s%s%s\n' "$DIM" "$1" "$RESET"; }
url()   { printf '    %s%s%s\n' "$GREEN" "$1" "$RESET"; }
code()  { printf '%s' "$GREEN"; sed 's/^/    /'; printf '%s' "$RESET"; }
pause() { printf '\n  %s%s%s ' "$DIM" "${1:-Press Enter when done.}" "$RESET"; read -r _ || true; }
ask() {
  local input=""
  while [[ -z "$input" ]]; do
    read -e -r -p "  $BOLD$2$RESET " input || { printf '\n'; exit 1; }
  done
  printf -v "$1" '%s' "$input"
}
confirm() { local reply=""; printf '  %s? %s [y/N]%s ' "$YELLOW" "$1" "$RESET"; read -r reply || true; [[ "$reply" =~ ^[Yy] ]]; }
yaml_quote() { printf "'%s'" "${1//\'/\'\'}"; }

[[ -t 1 ]] && printf '\033[2J\033[3J\033[H'
printf '\n%s%s  Azure DevOps → Azure auth check%s\n' "$BOLD" "$BLUE" "$RESET"
printf '%s  %s stages. Each says where to act: [Browser], [Editor] or [Terminal].\n' "$DIM" "$TOTAL_STAGES"
printf '  You do every step yourself; this guide only prints instructions.%s\n' "$RESET"
pause "Press Enter to start."

stage "Azure DevOps project"
where "Browser"
say "Open your Azure DevOps project. Its URL looks like:"
url "https://dev.azure.com/<organization>/<project>"
ask ADO_ORG "Organization name:"
ask ADO_PROJECT "Project name:"
PROJECT_URL="https://dev.azure.com/${ADO_ORG}/${ADO_PROJECT// /%20}"

stage "Service connections"
where "Browser"
url "$PROJECT_URL/_settings/adminservices"
step "Project settings → Pipelines → Service connections."
step "Find the Azure Resource Manager connection for dev, then the one for prod."
step "Copy each name exactly (case and spaces matter)."
ask DEV_SERVICE_CONNECTION "dev service connection name:"
ask PROD_SERVICE_CONNECTION "prod service connection name:"

stage "Environments"
where "Browser"
url "$PROJECT_URL/_environments"
step "Pipelines → Environments: note the exact names of the dev and prod environments."
ask DEV_ENVIRONMENT "dev environment name:"
ask PROD_ENVIRONMENT "prod environment name:"

stage "Fill in the pipeline targets"
where "Editor"
say "Open this file:"
url "$GUIDE_DIR/azure-pipelines.yml"
say "Replace the 'default:' list under 'parameters: - name: targets' with:"
code <<YAML
default:
  - environment: $(yaml_quote "$DEV_ENVIRONMENT")
    serviceConnection: $(yaml_quote "$DEV_SERVICE_CONNECTION")
  - environment: $(yaml_quote "$PROD_ENVIRONMENT")
    serviceConnection: $(yaml_quote "$PROD_SERVICE_CONNECTION")
YAML
note "Keep the indentation of the existing 'default:' line. Save the file."
pause

stage "Push the YAML to Azure Repos"
where "Browser"
url "$PROJECT_URL/_git"
step "Pick the repo the pipeline should read from (repo dropdown at the top)."
step "Clone → copy the HTTPS URL."
ask ADO_REPO "Repo name:"
ask PIPELINE_DIR "Folder in the repo for the YAML (e.g. pipelines/azure-auth-check):"
where "Terminal"
say "In a directory outside this one, run:"
code <<SH
git clone https://${ADO_ORG}@dev.azure.com/${ADO_ORG}/${ADO_PROJECT// /%20}/_git/${ADO_REPO// /%20}
cd '${ADO_REPO}'
mkdir -p '${PIPELINE_DIR}'
cp '${GUIDE_DIR}/azure-pipelines.yml' '${PIPELINE_DIR}/'
git add '${PIPELINE_DIR}/azure-pipelines.yml'
git commit -m "Add Azure auth check pipeline"
git push
SH
note "If the clone URL differs from the one you copied, use the copied one."
note "If the default branch is protected, push a branch and merge a pull request instead."
pause

stage "Create the pipeline"
where "Browser"
url "$PROJECT_URL/_build"
step "New pipeline (or Create Pipeline) → Azure Repos Git → $ADO_REPO."
step "Existing Azure Pipelines YAML file → branch with the file → path /${PIPELINE_DIR#/}/azure-pipelines.yml → Continue."
step "Click Run."
pause "Press Enter once the run has started."

stage "Permit resources and approve"
where "Browser"
say "A pipeline's first use of a service connection or environment must be permitted."
step "On the run page, if a banner says the pipeline needs permission: View → Permit, for each resource."
step "If an environment has approvals (often prod): Review → Approve."
note "Permission is granted once per pipeline; later runs don't ask again."
pause "Press Enter once both stages have finished."

stage "Verify"
where "Browser"
step "Open stage 'Azure auth · $DEV_ENVIRONMENT' → job 'az account show' → step 'Sign in and show account'."
step "Its table must show the expected subscription and tenant. Repeat for '$PROD_ENVIRONMENT'."
if confirm "Both stages green, each showing the expected subscription?"; then
  printf '\n%s%s  ✓ Azure DevOps can sign in to Azure for both environments.%s\n\n' "$BOLD" "$GREEN" "$RESET"
else
  printf '\n'
  say "Match the failing step's error:"
  step "'service connection … could not be found' → name mismatch: redo stages 2–5."
  step "AADSTS… or 'Failed to get access token' → broken identity or federated credential:"
  note "    Service connections → <name> → Edit → Verify and save."
  step "'No hosted parallelism has been purchased or granted' → request the free grant at"
  note "    https://aka.ms/azpipelines-parallelism-request, or set pool: to a self-hosted agent pool."
  say "Then re-run the pipeline."
  printf '\n'
fi
