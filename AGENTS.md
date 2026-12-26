# AGENTS.md

## Setup

```bash
uv sync
uv run pre-commit install
capa install
```

## Run the checks exactly like CI

CI is `python-ci.yml@v1` from [green-or-go-home](https://github.com/YuvalShaffir/green-or-go-home), called by `.github/workflows/ci.yml`. It runs these commands on Python 3.11, 3.12 and 3.13:

```bash
uv sync --locked --no-build --all-groups
uv run --locked --no-build ruff check .
uv run --locked --no-build ruff format --check .
uv run --locked --no-build mypy
uv run --locked --no-build pytest --cov --cov-report=term-missing --cov-fail-under=80
```

- To use one CI version, run `export UV_PYTHON=3.11` first. uv downloads it if needed and rebuilds `.venv`.
- After changing dependencies in `pyproject.toml`, run `uv lock` and commit `uv.lock`. `--locked` fails on a stale lockfile.
- `--no-build` means every dependency needs a wheel. An sdist-only package fails in CI.
- `CI passed` is the only check required to merge. It is green when every Python version passes.

## Releases

Give every PR exactly one label: `bumpPatch` for fixes, `bumpMinor` for features, `bumpMajor` for breaking changes, or `noBump` when users don't need a new version. After the merge, CI tags the next version and creates a GitHub Release with the built package.

The release tag is the version. Leave `version` in `pyproject.toml` alone: CI fills it in while building, so a local install always reports the value in the file.

## Read the SonarQube Cloud result on a PR

A green `sonarqube` job only means the scan ran, not that the quality gate passed. Read the result from the API (public projects need no token), with the PR number in `PR`:

```bash
PR=123
KEY=$(sed -n 's/^sonar.projectKey=//p' sonar-project.properties)
API=https://sonarcloud.io/api

curl -s "$API/qualitygates/project_status?projectKey=$KEY&pullRequest=$PR"
curl -s "$API/issues/search?componentKeys=$KEY&pullRequest=$PR&resolved=false"
curl -s "$API/hotspots/search?projectKey=$KEY&pullRequest=$PR"
```

In the browser: `https://sonarcloud.io/summary/new_code?id=<KEY>&pullRequest=<PR>`.

There is no result when the scan was skipped: private repo, Dependabot PR, fork PR or no `SONAR_TOKEN` secret. The "Check SonarQube prerequisites" job prints the reason.

## Skills

[CAPA](https://capa.sh) installs every skill from `capabilities.yaml`, at the versions pinned in `capabilities.lock`. Edit those skills at their source: `.claude/skills/` is generated and ignored by git.

- **Add one from GitHub:** `capa add owner/repo::path/to/skill --install`.
- **Add one for this project only:** write `skills/<name>/SKILL.md`, then run `capa add ./skills/<name> --install`.
- **Update to newer versions:** `capa upgrade`.

Commit `capabilities.yaml` and `capabilities.lock` after any of these.

Python code follows the `writing-python` skill. Use it before writing or changing any Python.

Use `code-review` on finished changes before opening a PR, and `pr` to write its description.
