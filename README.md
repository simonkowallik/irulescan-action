# irulescan-action

[![Functional Tests](https://github.com/simonkowallik/irulescan-action/actions/workflows/functional_tests.yaml/badge.svg)](https://github.com/simonkowallik/irulescan-action/actions/workflows/functional_tests.yaml)

This action uses [irulescan](https://github.com/simonkowallik/irulescan) to scan iRules within your repository for security issues during execution of a GitHub Actions Workflow.

This action scans all iRules in the repository and returns the result of findings in JSON format. __The workflow step will not fail__ by default, hence the execution of the workflow job succeeds even when security issues are found. The goal is to provide the findings to let you choose what to do with them: fail the step with `fail_on`, compare them with expected results, or show them in GitHub code scanning with `sarif_file`.

`irulescan-action` will scan files with `.tcl`, `.irul`, and `.irule` extensions by default. You can customize the file extensions using the `file_extensions` input parameter.

The action runs irulescan 3.1.0, see the [irulescan changelog](https://github.com/simonkowallik/irulescan/blob/main/CHANGELOG.md) for what changed.

## Usage

In the simplest form the below workflow scans iRules in the whole repository. Please take a look at the provided examples for more details.

```yaml
jobs:
  irulescan-action:
    runs-on: ubuntu-latest
    name: "Workflow"
    steps:
      - name: Checkout
        uses: actions/checkout@v7

      - name: Run irulescan-action
        uses: simonkowallik/irulescan-action@v4
```

Some behavior can be modified, see *inputs* below.

### `inputs`

All inputs are *optional*.

- **`scandir`**: Use `scandir` to scan a custom subdirectory within the repository. File paths in the result are relative to it.

- **`expected_results_file`**: Specify a relative path (based on the GITHUB_WORKSPACE / your repo) to a JSON file with expected results. If the result of scanning `scandir` does not match the expected result, a diff will be returned and __the job step will fail__. An iRule that is not in the file is a difference too.

- **`file_extensions`**: Comma-separated list of file extensions to scan (default: `.tcl,.irul,.irule`). This allows you to customize which file types are scanned for iRules.

- **`fail_on`**: `warning` or `dangerous`: __the job step fails__ when the scan has findings of this type (`warning`: any finding). Not used together with `expected_results_file`, which fails the step on any difference.

- **`sarif_file`**: Also write the findings as [SARIF](https://docs.github.com/en/code-security/code-scanning/integrating-with-code-scanning/sarif-support-for-code-scanning) to this file (relative to the repository), for example to upload them to GitHub code scanning, see below. The paths in it are relative to the repository, also with `scandir`.

- **`options`**: Additional options for `irulescan check`, separated by spaces, for example `--exclude-unknown-commands`, `--exclude-advisories`, `--no-warn`, `--no-suppressions` or `--show-suppressed`.

- **`cmd`**: Specify a custom command to execute within the container (in the root of the repository). The other inputs are ignored then.

### `outputs`

- **`result`**: `result` will be populated with the output results. It can be accessed using `${{ steps.<irulescan-action-step-id>.outputs.result }}`.

### Suppressing findings

A finding you have reviewed can be suppressed with a comment before the command, for example `# irulescan: ignore unsafe-expression -- reviewed, \$one is set by the iRule`. Suppressed findings are left out of the result and the SARIF file. See the [irulescan documentation](https://github.com/simonkowallik/irulescan#readme) for the rule names.

### GitHub code scanning

```yaml
jobs:
  irulescan:
    runs-on: ubuntu-latest
    permissions:
      contents: read
      security-events: write
    steps:
      - uses: actions/checkout@v7

      - uses: simonkowallik/irulescan-action@v4
        with:
          sarif_file: irulescan.sarif

      - uses: github/codeql-action/upload-sarif@v4
        with:
          sarif_file: irulescan.sarif
          category: irulescan
```

The findings then appear in the *Security* tab of the repository and in pull requests.

### Upgrading from v3

`v4` of the action runs irulescan 3.1.0, `v3` stays with irulescan 3.0. irulescan 3.1.0 reports more findings (code it skipped before, invalid regular expressions, ...) and `line` is now the line of the finding itself. Regenerate an `expected_results_file` with the new version: run the action without `expected_results_file` and save its `result`, or run `docker run --rm -v "$PWD:/scandir" ghcr.io/simonkowallik/irulescan:3.1.0` in `scandir`.

`expected_results_file` now compares the scan of the whole `scandir` with the file: an iRule that the file does not list is reported as a difference. Before, only the iRules listed in the file were scanned.

## Examples

The [`example/`](example/) folder contains example iRules and a [JSON file](example/expected_results.json) with expected results.

[`.github/workflows`](.github/workflows) contains several example workflows, click on the icons below to inspect the workflow:

  [![Demo: Successful](https://img.shields.io/github/actions/workflow/status/simonkowallik/irulescan-action/example_success.yaml?style=for-the-badge&label=Demo%3A%20Successful)](.github/workflows/example_success.yaml)

  [![Demo: Failing workflow step](https://img.shields.io/github/actions/workflow/status/simonkowallik/irulescan-action/example_failure.yaml?style=for-the-badge&label=Demo%3A%20Failing%20workflow%20step)](.github/workflows/example_failure.yaml)

  [![Demo: Custom CMD](https://img.shields.io/github/actions/workflow/status/simonkowallik/irulescan-action/example_custom_cmd.yaml?style=for-the-badge&label=Demo%3A%20Custom%20CMD)](.github/workflows/example_custom_cmd.yaml)

  [![Demo: Custom File Extensions](https://img.shields.io/github/actions/workflow/status/simonkowallik/irulescan-action/example_custom_extensions.yaml?style=for-the-badge&label=Demo%3A%20Custom%20File%20Extensions)](.github/workflows/example_custom_extensions.yaml)

  [![Demo: Advanced Usage](https://img.shields.io/github/actions/workflow/status/simonkowallik/irulescan-action/example_advanced.yaml?style=for-the-badge&label=Demo%3A%20Advanced%20Usage)](.github/workflows/example_advanced.yaml)

  [![Demo: GitHub Code Scanning](https://img.shields.io/github/actions/workflow/status/simonkowallik/irulescan-action/example_sarif.yaml?style=for-the-badge&label=Demo%3A%20GitHub%20Code%20Scanning)](.github/workflows/example_sarif.yaml)

## Updating irulescan

The `Dockerfile` names the `dev` image of an irulescan release by digest. For a new release, set `IRULESCAN_IMAGE` to `ghcr.io/simonkowallik/irulescan:<version>-dev@sha256:<digest>` (the digest that `docker buildx imagetools inspect` shows for the tag; verify it first with `cosign verify --key signkeys/cosign.pub` from the irulescan repository, cosign 3 or later).
