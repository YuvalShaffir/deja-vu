# deja-vu

My template for new Python projects, with CI, pre-commit hooks, uv and Claude Code skills wired up from the first commit.

## Credits

This setup was inspired by my genius friend Daniel Nachum ([@danielnachumdev](https://github.com/danielnachumdev)), whose [template](https://github.com/danielnachumdev/template), [skills](https://github.com/danielnachumdev/skills) and [quickpub](https://github.com/danielnachumdev/quickpub) repos showed me how a template, a skills library and shared CI fit together. Thanks, Daniel!

## What you get

- **Python project:** uv with a committed `uv.lock`, src layout, type hints shipped (`py.typed`), and an example module with tests.
- **Checks:** ruff, strict mypy, and pytest with at least 80% coverage, all configured in `pyproject.toml`. Pre-commit runs ruff and mypy at the versions in `uv.lock`.
- **CI:** Python 3.11, 3.12 and 3.13, plus a SonarQube Cloud scan on public repos. `CI passed` is the only check `main` requires.
- **Dependabot:** weekly updates for uv and GitHub Actions, merged automatically once CI passes.
- **Releases:** pushing a `v*.*.*` tag runs the release workflow. PyPI publishing has a known limitation, explained at the top of [`release.yml`](.github/workflows/release.yml).
- **GitHub files:** issue forms, a PR template and code owners.
- **Agent setup:** an `AGENTS.md` with the project's commands, which `CLAUDE.md` imports for Claude Code, and a `capabilities.yaml` that installs the same set of skills in every project. Each project gets the newest versions when it's created, then pins them in its own `capabilities.lock`.

## Start a project

You need [uv](https://docs.astral.sh/uv/), git, [CAPA](https://capa.sh) and [gh](https://cli.github.com/), logged in with `gh auth login`. From the folder where the project should go, run:

```bash
bash <(gh api repos/YuvalShaffir/deja-vu/contents/scripts/new-project.sh -H "Accept: application/vnd.github.raw") my-app
```

Add `--public` for a public repo; the default is private. From a clone of this repo, `scripts/new-project.sh my-app` does the same.

The script creates and clones the repo, renames the package, sets up the `dependencies` label, auto-merge and branch protection, writes a starter README, installs the newest dependencies and skills, and pushes the first commit.

CI, releases and Dependabot are off in this repo. The script turns them on in the new project by removing the lines marked `# template only`, so use it instead of GitHub's "Use this template" button.

## What to edit after

- **`README.md` and `pyproject.toml`:** the description, and the Python versions if you need different ones.
- **`src/` and `tests/`:** replace the example `greeting` module and its test.
- **`.github/workflows/release.yml`:** delete it if you don't publish to PyPI. Otherwise follow the comment at the top.
- **`capabilities.yaml`:** add or remove skills for this project, then run `capa install`.
- **`LICENSE`:** the template is MIT. For a closed-source project, replace it and update `license` in `pyproject.toml`.

## How it fits together

- **[green-or-go-home](https://github.com/YuvalShaffir/green-or-go-home)** holds the CI. The workflows here only call its reusable workflows at `@v1`, so a fix there reaches every project without a change in each repo.
- **[CAPA](https://capa.sh)** installs the skills listed in `capabilities.yaml`. For now they come from [mattpocock/skills](https://github.com/mattpocock/skills) and [danielnachumdev/skills](https://github.com/danielnachumdev/skills). To use another agent, change `providers` and run `capa install`.
- **[bags-of-tricks](https://github.com/YuvalShaffir/bags-of-tricks)** is for my own skills. `capabilities.yaml` links the whole repo as a plugin, so new skills there need no change here. Existing projects get them with `capa upgrade`.

## Public and private repos

- **SonarQube Cloud:** the free plan only analyzes public repos. In a private repo the scan skips itself and CI stays green. For a public repo, the script prints the steps to turn it on.
- **Branch protection:** GitHub Free only protects branches in public repos. In a private repo on that plan, the script warns you and carries on.

## License

[MIT](LICENSE)
