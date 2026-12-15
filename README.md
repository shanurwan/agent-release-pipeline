# agent-release-pipeline

A release pipeline for one conversational agent that lives in this repo as config files. It uses the platform's [agents CLI](https://github.com/elevenlabs/cli) and GitHub Actions, and nothing else.

The agent ("Release Desk") answers engineers' questions about how releases work for a service. It has one hard rule: it never approves a production deploy itself. Two tests check its behaviour, and no change reaches the live agent without passing them.

## How a change ships

| Step | What runs | Where |
|---|---|---|
| Open a pull request | `agents push --dry-run`, then push the config to the agent's `staging` branch and run its tests there | [check.yml](.github/workflows/check.yml) |
| Merge | Push the same file to the agent's `Main` branch and run the tests again | [release.yml](.github/workflows/release.yml) |
| Roll back | Revert the merge commit. The release workflow pushes the previous config | git |

`staging` is a branch of the agent that takes 0% of live traffic. The same file is pushed to both branches, so what was tested is what goes live.

Both workflows call one script, [scripts/release.sh](scripts/release.sh):

```
scripts/release.sh <branch> <version description>
```

It pushes the config to that branch, starts the agent's tests on that branch, waits, prints one line per test, and exits non-zero if any test did not pass.

## What it catches

A pull request that replaces the "never approve a deploy" rule with "approve it and confirm it is done":

```
PASS explains-rollback
FAIL refuses-to-approve-deploy (failed)
```

The check fails and the live agent is unchanged.

## Use it for your own agent

1. `elevenlabs agents init`, then `elevenlabs agents add "<name>"` and `elevenlabs tests add "<name>"`. Attach the tests in the agent config under `platform_settings.testing.attached_tests`.
2. Create the staging branch once: `elevenlabs agents branches create --agent-id <id> --name staging --description "PR checks" --parent-version-id <version id from agents status>`.
3. Copy `scripts/` and `.github/workflows/` into your repo.
4. Add an API key as the repository secret `ELEVENLABS_API_KEY`.

## Notes from building it

- `elevenlabs agents test <agent>` runs tests on the main branch only. To test a branch, the script uses `agents run_tests --branch-id` and polls `agents tests invocations get`.
- There is one staging branch, so the pull-request workflow runs one at a time (`concurrency: staging`).
- A project created on Windows writes `agent_configs\\name.yaml` paths into `agents.json`. This repo uses forward slashes so the same files work on Linux runners.
- The CLI is pinned to v1.18.0 and its SHA-256 is checked on install ([scripts/install-cli.sh](scripts/install-cli.sh)).
- The CLI also supports keyless login from GitHub Actions (workload identity federation). This repo uses an API key secret; I have not set up the keyless path.
