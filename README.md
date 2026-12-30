# Project Forma

Cloud-first engineering assistant for formwork drawing QA and structural revision intelligence. It reviews formwork designs against approved rules and identifies how structural drawing revisions affect formwork, while engineers keep working in AutoCAD.

Full background, architecture, and current priorities are in [`PROJECT_CONTEXT.md`](PROJECT_CONTEXT.md). Read it before starting any work.

**Status:** pre-feasibility. The repository holds the layer structure and documentation only; there is no application code yet.

## Repository layout

```
.cursor/rules/   Assistant rules applied to every chat in this project
scripts/         Helper scripts for setup and maintenance checks
src/             One folder per architecture layer (L1–L8), each with its own README
.env.example     Placeholder list of the local secrets each developer needs (copy to .env)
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
- [Cursor](https://cursor.com), with the **C#** extension published by **Anysphere**: in Cursor's Extensions panel (`Cmd+Shift+X`), search `@id:anysphere.csharp` and install it. Uninstall any older C# or OmniSharp extension so they do not conflict. It does not yet recognize C# 14 syntax, so valid newer code may show false error underlines; builds are unaffected.
- **.NET 10 SDK** (long-term support): download the macOS **Arm64** SDK installer (Apple Silicon; choose x64 on Intel Macs) from [dotnet.microsoft.com/download/dotnet/10.0](https://dotnet.microsoft.com/download/dotnet/10.0), open the `.pkg`, and follow the installer. Install 10, not 11, because the target Autodesk engine runs on .NET 10. Check in a new terminal:

  ```bash
  dotnet --list-sdks
  ```

  A line starting with `10.0.` should appear.

The AutoCAD .NET API needs no separate install. It is a NuGet package (`AutoCAD.NET.Core` 26.0.0, for the AutoCAD 2027 engine) that downloads automatically into a cache outside the repository when the add-in project is built.

Node.js, PostgreSQL, Azure, and Docker are not needed yet. They will be added here once their versions are chosen.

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

### 4. Create the Autodesk Platform Services (APS) app

The backend uses an APS app's Client ID and Client Secret to run drawing-extraction jobs on Autodesk's cloud AutoCAD engine. Official guide: [Create an App](https://aps.autodesk.com/en/docs/oauth/v2/tutorials/create-app).

1. Create an account, or sign in, at [aps.autodesk.com](https://aps.autodesk.com). Store the backup code you are given.
2. On the "It seems you don't have a hub yet" page, click **View options** and choose the **Free** tier.
3. At [manage.autodesk.com](https://manage.autodesk.com), go to **Products and Services**, then **Hubs**, then **Create hub**. Choose **APS Developer Hub** (may be labeled **Autodesk Platform Services**), name it `Forma`, and click **Create & Activate**. If that option is missing, the Free plan from step 2 has not been activated yet.
4. On [aps.autodesk.com](https://aps.autodesk.com), click **Developer hub** in the top right (or go to [aps.autodesk.com/hubs](https://aps.autodesk.com/hubs)), select the `Forma` hub, open **Applications**, and click **Create application**. Since December 2025, apps can only be created inside a developer hub; the profile menu's "My applications" page no longer creates them.
   - Name: `forma-cad-extraction`
   - Application type: **Server-to-Server App**, because only the backend calls Autodesk and no user signs in
   - API access: **Automation API** and **Model Derivative API**
5. Click **Create**, then copy the **Client ID** and **Client Secret** from **App settings** into a password manager. Never put them in a file in this repository, a commit, or a chat.

The Free tier includes 300 AutoCAD processing minutes per month; beyond that, Autodesk charges per token (see the [APS rate sheet](https://www.autodesk.com/products/autodesk-platform-services/product-details)). Check usage before moving to a paid tier.

### 5. Store the APS credentials locally and check them

Secrets live in a `.env` file at the repository root. Git ignores it, so it never leaves your Mac. `.env.example` lists the values needed, with placeholders.

1. If `.env` does not exist yet, create it from the example:

   ```bash
   cp .env.example .env
   ```

2. Open `.env` in Cursor and paste the Client ID after `APS_CLIENT_ID=` and the Client Secret after `APS_CLIENT_SECRET=`, with no spaces or quotes. Save.
3. Confirm Autodesk accepts them:

   ```bash
   ./scripts/check-aps-credentials.sh
   ```

   It requests a short-lived access token with the `code:all` scope the Automation API needs, and prints only success or Autodesk's error message, never the secret or token. This makes no Automation job, so it does not use processing minutes.

### 6. Keep real drawings outside the repository

Store real or client drawings in a folder outside this project, for example `~/Documents/Forma Drawings/`. Only synthetic or explicitly authorized drawings go in `fixtures/synthetic/`; `.gitignore` blocks every other `.dwg` and `.dxf`.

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
- **C# project folders** follow the .NET convention of dotted PascalCase matching the project and namespace, for example `Forma.Cad.Contracts/`. Each one goes inside the layer folder it belongs to, for example `src/cad-integration/Forma.Cad.Contracts/`. Tests go in a top-level `tests/` folder. The full planned layout is in `PROJECT_CONTEXT.md` section 9.2.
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

### APS credential check fails

Run `./scripts/check-aps-credentials.sh` and match the message:

- **"No .env file found"** or **"is empty"**: complete [Initial setup](#initial-setup) step 5.
- **HTTP 401, "The client credentials are invalid"**: the ID or secret in `.env` is wrong, has extra spaces, or the secret was regenerated. Copy both again from **App settings** in the developer hub.
- **HTTP 400 mentioning scope**: the app does not have **Automation API** enabled. Enable it under **App settings > API access**.
- **HTTP 403** mentioning capacity: the Free monthly allowance is used up, or the app is not in a developer hub. Check usage at [manage.autodesk.com/feature-usage](https://manage.autodesk.com/feature-usage).

If the secret may have been exposed, regenerate it in **App settings**, update `.env`, and rerun the check.

### `dotnet: command not found` after installing .NET

The installer puts .NET in `/usr/local/share/dotnet` and adds it to the command search path, but only for terminals opened afterwards. Cursor may restore an older terminal ("History restored") that still has the old search path.

1. Close the terminal tab with the trash-can icon in the terminal panel, then open a new one (`` Ctrl+` ``). If that is not enough, quit Cursor completely (`Cmd+Q`) and reopen it.
2. Check:

   ```bash
   dotnet --list-sdks
   ```

If it is still not found, confirm the installation exists with `ls /usr/local/share/dotnet/sdk`. If that folder is missing, rerun the installer.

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
