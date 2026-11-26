# WhiteLotusAI Documentation

Official documentation repository for the WhiteLotusAI project. 

## Purpose

This repository maintains the product, engineering, architecture, API, integration, security, testing, deployment, and operational documentation associated with WhiteLotusAI.

The documentation is intended for developers, QA engineers, DevOps engineers, technical leads, product stakeholders, and future maintainers.

## Technology

* Documentation format: Markdown
* Documentation framework: MkDocs
* Theme: Material for MkDocs
* Search: MkDocs Material search plugin
* Version control: Git
* Automated validation: GitHub Actions

## Prerequisites

* Python 3.10 or a compatible version supported by the selected MkDocs dependencies
* pip
* Git

## Installation

Create a virtual environment and install the documentation dependencies.

```bash
python -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
```

On Windows PowerShell:

```powershell
python -m venv .venv
.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
```

## Run locally

```bash
mkdocs serve
```

Open the local URL displayed by MkDocs in your browser.

## Build the website

```bash
mkdocs build --strict
```

The generated website is placed in the `site/` directory.

## Documentation principles

1. Documentation must reflect verified application behavior.
2. Technical statements must be traceable to source code, configuration, tests, or approved specifications.
3. Security-sensitive values must never be committed.
4. API contracts must document authentication, validation, responses, and error behavior.
5. Planned functionality must be clearly distinguished from implemented functionality.
6. Documentation changes must be reviewed alongside relevant application changes.

## Contribution workflow

1. Create a feature branch.
2. Update the relevant Markdown files.
3. Validate navigation, links, examples, and technical accuracy.
4. Run `mkdocs build --strict`.
5. Open a pull request for review.
6. Merge only after required checks pass.

## Documentation status

The repository structure is a proposed baseline. Each page must be validated against the current WhiteLotusAI implementation before it is considered authoritative.
