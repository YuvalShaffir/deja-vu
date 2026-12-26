#!/usr/bin/env bash
# Create a new Python project from the deja-vu template, in ./<name>.
set -euo pipefail

OWNER="YuvalShaffir"
TEMPLATE="$OWNER/deja-vu"

usage() {
  echo "Usage: new-project.sh <name> [--public]"
  echo
  echo "Creates $OWNER/<name> from $TEMPLATE (private by default) and clones it into ./<name>."
}

step() { printf '\n==> %s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }
die() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

# --- Arguments ---------------------------------------------------------------

name=""
visibility="private"
for arg in "$@"; do
  case "$arg" in
    --public) visibility="public" ;;
    -h | --help)
      usage
      exit 0
      ;;
    -*) die "unknown option '$arg' (see --help)" ;;
    *)
      [ -z "$name" ] || die "expected one project name, got '$name' and '$arg'"
      name="$arg"
      ;;
  esac
done

if [ -z "$name" ]; then
  usage >&2
  exit 2
fi
# The name must work as a GitHub repo, a Python package and (with _) a module.
[[ "$name" =~ ^[a-z][a-z0-9]*(-[a-z0-9]+)*$ ]] ||
  die "invalid name '$name': use lowercase letters, digits and single hyphens, starting with a letter"

module="${name//-/_}"
repo="$OWNER/$name"

# --- Prerequisites -----------------------------------------------------------

for tool in gh git uv perl capa; do
  command -v "$tool" >/dev/null || die "'$tool' is not installed or not on PATH"
done
gh auth status --active --hostname github.com >/dev/null 2>&1 ||
  die "gh is not logged in to github.com; run 'gh auth login'"
[ ! -e "$name" ] || die "'$PWD/$name' already exists"

# --- Create and rename -------------------------------------------------------

step "Creating $visibility repo $repo"
gh repo create "$repo" --template "$TEMPLATE" "--$visibility" --clone
cd "$name"
[ -f pyproject.toml ] ||
  die "the clone in '$PWD' is empty: GitHub may still be copying the template. The repo $repo exists; delete it before retrying"

step "Renaming my-package to $name"
# This script belongs to the template, not to the projects made from it.
git rm -q scripts/new-project.sh
git mv src/my_package "src/$module"
# shellcheck disable=SC2016 # perl, not the shell, expands $ENV{...}
git grep -lIzE 'my[-_]package' -- . ':!uv.lock' |
  NAME="$name" MODULE="$module" xargs -0 perl -pi -e \
    's/my-package/$ENV{NAME}/g; s/my_package/$ENV{MODULE}/g'
KEY="${OWNER}_$name" perl -pi -e \
  's/^sonar\.projectKey=.*/sonar.projectKey=$ENV{KEY}/' sonar-project.properties

# Lines marked "template only" keep CI, releases and Dependabot off in the
# template. Remove them, keeping any condition that comes before "&& github".
perl -ni -e 'if (/# template only$/) { s/ && github\..*// or next } print' \
  .github/workflows/*.yml .github/dependabot.yml
YEAR="$(date +%Y)" perl -pi -e 's/\(c\) \d{4}/(c) $ENV{YEAR}/' LICENSE

cat >README.md <<EOF
# $name

A short description of the project.

## Development

\`\`\`bash
uv sync
uv run pre-commit install
capa install
\`\`\`

[AGENTS.md](AGENTS.md) lists the checks CI runs and how to run them locally.

## License

[MIT](LICENSE)
EOF

# --- GitHub settings ---------------------------------------------------------

step "Configuring $repo"
gh label create dependencies --repo "$repo" --force \
  --color 0366d6 --description "Dependency updates"
# Read by the release workflow after a PR is merged.
gh label create bumpPatch --repo "$repo" --force \
  --color fef2c0 --description "Release: bump patch on merge"
gh label create bumpMinor --repo "$repo" --force \
  --color 006b75 --description "Release: bump minor on merge"
gh label create bumpMajor --repo "$repo" --force \
  --color d93f0b --description "Release: bump major on merge"
gh label create noBump --repo "$repo" --force \
  --color e99695 --description "Release: no new version on merge"
gh api --silent --method PATCH "repos/$repo" \
  -F allow_auto_merge=true -F delete_branch_on_merge=true

# enforce_admins=false lets admins bypass, which the push below relies on.
protected=true
if ! error=$(gh api --silent --method PUT "repos/$repo/branches/main/protection" --input - 2>&1 <<'JSON'
{
  "required_status_checks": { "strict": false, "contexts": ["CI passed"] },
  "enforce_admins": false,
  "required_pull_request_reviews": {
    "required_approving_review_count": 0,
    "require_code_owner_reviews": false
  },
  "restrictions": null
}
JSON
); then
  protected=false
  warn "could not protect main: $error"
fi

# --- First commit ------------------------------------------------------------

step "Installing dependencies"
uv lock --upgrade # start from the newest versions, not the template's
uv sync
uv run pre-commit install
capa --headless install --yes
# The new name can change import order and line lengths.
uv run ruff check --fix .
uv run ruff format .

step "Pushing the first commit"
git add -A
git commit -m "Set up $name from the deja-vu template"
git push origin HEAD:main

# --- Next steps --------------------------------------------------------------

step "Done: https://github.com/$repo (cloned into $PWD)"

if [ "$protected" = false ]; then
  cat <<EOF

main is NOT protected. GitHub Free only protects branches in public repos.
Once the repo is public or you have GitHub Pro, go to
https://github.com/$repo/settings/branches and, for main, require a pull request
with 0 approvals and the status check "CI passed".
EOF
fi

if [ "$visibility" = public ]; then
  cat <<EOF

To turn on SonarQube Cloud:
  1. Import $repo: https://sonarcloud.io/projects/create
  2. In the project, turn off Administration > Analysis Method > Automatic Analysis.
  3. Create a token at https://sonarcloud.io/account/security, then run:
       gh secret set SONAR_TOKEN --repo $repo
  4. Start the first scan:
       gh workflow run ci.yml --repo $repo
EOF
else
  cat <<EOF

SonarQube is skipped: the SonarQube Cloud free plan only analyzes public repos.
CI stays green without it.
EOF
fi
