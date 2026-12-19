# Project Forma

Cloud-first engineering assistant for formwork drawing QA and structural revision intelligence. It reviews formwork designs against approved rules and identifies how structural drawing revisions affect formwork, while engineers keep working in AutoCAD.

Full background, architecture, and current priorities are in [`PROJECT_CONTEXT.md`](PROJECT_CONTEXT.md). Read it before starting any work.

**Status:** pre-feasibility. The repository holds the layer structure and documentation only; there is no application code yet.

## Repository layout

```
.cursor/rules/   Assistant rules applied to every chat in this project
src/             One folder per architecture layer (L1–L8), each with its own README
PROJECT_CONTEXT.md
README.md
.gitignore
```

## Initial setup

These steps set up a new Mac to work on this repository.

### Prerequisites

- [Homebrew](https://brew.sh)
- Git: `git --version` (installed with the Xcode Command Line Tools: `xcode-select --install`)
- GitHub CLI: `brew install gh`
- [Cursor](https://cursor.com)

Language and framework tools (.NET SDK, Node.js, PostgreSQL, Autodesk tooling) are not needed yet. They will be added here once their versions are chosen.

### 1. Sign in to GitHub as the repository owner

The repository is owned by the `RPaul07` GitHub account. Sign in with that account, and let Git use it for pushes:

```bash
gh auth login --hostname github.com --git-protocol https --web
gh auth setup-git
gh auth status
```

`gh auth status` should show `Logged in to github.com account RPaul07`.

### 2. Clone the repository

```bash
git clone https://github.com/RPaul07/Forma.git "Forma Source"
cd "Forma Source"
```

### 3. Set your commit identity

```bash
git config --global user.name "RPaul07"
git config --global user.email "<your email>"
```

This only sets the author shown on commits. It does not control which GitHub account pushes; that is set in step 1.

## Naming conventions

### Branches

`main` is the stable branch. Do all work on a short-lived branch, then merge it into `main` and delete it.

Format: `<type>/<short-description>`

- All lowercase, words separated by hyphens.
- Short description of the work, not of who did it. No names, initials, or dates.
- Include a module ID from `PROJECT_CONTEXT.md` when the work targets one module, for example `cad-03` or `edm-02`.

| Type | Use for | Example |
|---|---|---|
| `feature/` | New functionality | `feature/cad-03-entity-extraction` |
| `fix/` | Bug fixes | `fix/unit-conversion-rounding` |
| `spike/` | Throwaway experiments and feasibility proofs | `spike/aps-automation-feasibility` |
| `refactor/` | Restructuring with no behavior change | `refactor/geometry-service-split` |
| `test/` | Adding or improving tests only | `test/edm-02-classification-cases` |
| `docs/` | Documentation only | `docs/cad-schema-draft` |
| `chore/` | Tooling, dependencies, configuration, repository upkeep | `chore/update-gitignore` |

### Folders

- **General folders:** lowercase kebab-case, for example `cad-integration/`, `fixtures/synthetic/`, `docs/architecture/`.
- **Layer folders** under `src/` use the full layer name: `src/central-engineering-data-model/`.
- **C# project folders** follow the .NET convention of dotted PascalCase matching the project and namespace, for example `Forma.Cad.Contracts/`. Where these sit inside the layer folders is still an open decision in `PROJECT_CONTEXT.md` section 12.
- Never use spaces, underscores, or mixed case in general folder names.

### Files

| Kind of file | Convention | Example |
|---|---|---|
| Documentation | kebab-case | `cad-schema-overview.md` |
| Well-known root files | UPPERCASE | `README.md`, `PROJECT_CONTEXT.md`, `LICENSE` |
| Layer READMEs | `README-<layer-folder>.md` | `README-cad-integration.md` |
| C# source | PascalCase, one main type per file, matching the type name | `DrawingIngestionService.cs` |
| C# tests | PascalCase, `<TypeUnderTest>Tests.cs` | `DrawingIngestionServiceTests.cs` |
| React components | PascalCase | `FindingsPanel.tsx` |
| Other TypeScript and JavaScript | kebab-case | `api-client.ts` |
| JSON Schemas | kebab-case with schema version | `cad-contract.v0-1.schema.json` |
| Test fixtures | kebab-case, describe the case | `slab-with-opening.dwg` |
| Configuration examples | Placeholder copy of the real file with `.example` | `.env.example` |
| Assistant rules | kebab-case `.mdc` | `git-security.mdc` |

Synthetic or explicitly authorized drawings go only under `fixtures/synthetic/`. All other `.dwg` and `.dxf` files are ignored by Git.

## Working rules

- Read `PROJECT_CONTEXT.md` before starting work, and update it when a decision, the structure, or a result changes.
- Never commit secrets, real client drawings, or licensed SDK binaries. Run `git status` and review what is staged before every commit.
- Keep commits small and focused, with a short message stating what changed, for example `Add CAD contract draft schema`.

## Maintenance

### Push fails with "Permission denied" or error 403

Git pushed with a GitHub account that does not own the repository. Check which account is active, switch to `RPaul07`, and retry:

```bash
gh auth status
gh auth switch --user RPaul07
gh auth setup-git
git push
```

If `RPaul07` is not listed, sign in again with step 1 of [Initial setup](#initial-setup).

### A file that should be ignored was already committed

Adding a pattern to `.gitignore` does not remove a file Git already tracks. Stop tracking it while keeping the local copy:

```bash
git rm --cached <path>
git commit -m "Stop tracking <path>"
```

### A secret was committed

1. Revoke or rotate the secret at its provider (Azure, Autodesk, and so on) immediately. It remains in Git history even after deletion, so treat it as exposed.
2. Remove it from the repository, add a `.gitignore` pattern so it cannot be committed again, and move the value into an ignored local file.
3. If the commit was already pushed, clean the history before continuing.

### Keeping project files current

| File | Update when |
|---|---|
| `PROJECT_CONTEXT.md` | A decision is made, the structure changes, or a feasibility result is reached |
| `README.md` | Setup steps, tools, conventions, or maintenance procedures change |
| `.gitignore` | A new tool, build output, secret type, drawing format, or licensed SDK is introduced |
| `.cursor/rules/` | A new standing instruction for the assistant is agreed |
