# AIT Jira -> GitHub Copilot -> Robot Framework -> GitHub Actions

## What it does

1. On demand, searches Jira Cloud Stories with `project = "AIT" AND issuetype = Story AND labels = "test"` (project and label are workflow inputs).
2. Uses `POST https://api.atlassian.com/ex/jira/{JIRA_CLOUD_ID}/rest/api/3/search/jql` with `Authorization: Bearer ...`, explicit fields and `nextPageToken` pagination.
3. Sends the summary, ADF description and acceptance criteria to GitHub Copilot (Copilot CLI in programmatic mode).
4. Validates and executes one generated Robot Framework suite per Story. Failed suites can be repaired by Copilot and rerun, with a bounded attempt count (default initial + 2 repairs).
5. Publishes the `.robot` files, per-attempt Robot `output.xml`, `log.html`, `report.html`, aggregate `quality-report.html` and `metrics.json` as GitHub Actions artifacts.
6. A second workflow runs only committed suites in `generated/`, without Jira or Copilot.

## Setup

Create a GitHub repository with these files. In **Settings > Secrets and variables > Actions** configure:

| Type | Name | Meaning |
| --- | --- | --- |
| Secret | `JIRA_CLOUD_ID` | Atlassian Cloud ID |
| Secret | `JIRA_BEARER_TOKEN` | OAuth 2.0 access token valid for `api.atlassian.com` with issue-read scopes and Jira project permissions |
| Secret | `COPILOT_GITHUB_TOKEN` | Fine-grained PAT (owner with an active Copilot licence) with the **Copilot Requests** permission. Not needed in organization repos that use `GITHUB_TOKEN` + `copilot-requests: write` |
| Secret | `TEST_BASE_URL` | Base URL of the application under test, reachable by GitHub-hosted runner |
| Secret | `TEST_AUTH_TOKEN` | Optional application-under-test bearer token |
| Variable | `COPILOT_MODEL` | Optional. Empty = Copilot default model; set it to a model available to your Copilot plan |

**Important:** An Atlassian API token used with Basic authentication is **not** automatically a valid Bearer token for `api.atlassian.com`. Use an OAuth 2.0 access token; this starter expects you to provision/refresh it externally. Tokens expire, so implement OAuth refresh or use a managed secret rotation in production. Do not commit credentials.

## Run

- GitHub **Actions > AI Generate and Test Jira Stories > Run workflow**: set `project=AIT`, `label=test`, `max_stories=20`, `max_repairs=2`.
- Download the `ai-robot-<run id>` artifact from the completed run. Review scripts before promoting them to source control.
- Commit approved `.robot` files into `generated/`. Then run **Retest Generated Robot Suites** manually or by pushing changes to `generated/`.
- Open `reports/quality-report.html` locally from the artifact; per-suite `report.html` and `log.html` show detailed results.

## Limitations / quality controls

- The example focuses on **REST API testing** with RequestsLibrary, not browser/UI tests. For Browser Library add Node.js/Playwright dependencies and `rfbrowser init`.
- Jira Stories must contain executable API contracts: paths, methods, sample payloads, expected responses, and acceptance criteria. When unspecified, prompt requests an explicit failing `MISSING CONTRACT` test, not fabricated passing assertions.
- A generated suite is untrusted executable test code. Review before use with production credentials. Run against a disposable test environment with minimal privileges. Static validation here is a lightweight guard, not a security sandbox.
- Automated repair **cannot guarantee** all scenarios pass. Real application defects, unavailable environments, missing acceptance criteria and model errors should keep the quality gate red.
- `max_repairs` bounds loops; default is 2 repairs (3 total attempts). There is no silent deletion of failing cases by design, but a human should compare generated test cases against acceptance criteria.
- Reports show test outcomes and duration, not genuine requirements coverage, branch coverage or performance SLA compliance.
- Suites are attached to the **GitHub Actions run as artifacts**, not to Jira issues or Git commits. The separate retest workflow requires checked-in suites.
- For corporate VPN/internal environments, replace `ubuntu-latest` with a suitably secured self-hosted runner.

## Local usage

```bash
python -m pip install -r requirements.txt
export JIRA_CLOUD_ID='...'
export JIRA_BEARER_TOKEN='...'
export COPILOT_GITHUB_TOKEN='...'   # fine-grained PAT, 'Copilot Requests' permission
npm install -g @github/copilot
export TEST_BASE_URL='https://test.example.com'
export TEST_AUTH_TOKEN='...'
python src/pipeline.py generate --project AIT --label test --max-stories 20 --max-repairs 2
python src/pipeline.py retest
```

## Recommended next hardening steps

Use OAuth refresh, explicit story-to-test traceability review, stable contract fixtures, separate network/security controls for AI-generated code, and automated check that no assertions were removed in repair iterations.

<img width="1581" height="1802" alt="Ai-Driven-SQAOps" src="https://github.com/user-attachments/assets/b2f7ba29-1dda-44c5-a010-c1208e40d1f0" />

# Check Copilot locally

npm install -g @github/copilot   ` 
$env:COPILOT_GITHUB_TOKEN = 'your tokenb with Copilot requests enable' ` 
copilot -p "diz olá" -s
copilot  --model
