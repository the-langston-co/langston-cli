# Langston CLI

Signs a Langston employee's Mac in to Google and runs the Cloud SQL Auth Proxy, so tools on the laptop reach the stage and production databases as that person.

Two things use it:

- **Fetch Desktop** carries a copy inside the app. People who only use Fetch install nothing from this repo.
- **Developers** install it from a clone, for `langston db start`, the database MCP tools and the infra dashboard.

It needs macOS 12 or later and Python 3, which Apple's Command Line Tools provide (any Mac with Xcode, Homebrew or git has them). `langston login` installs the Google Cloud CLI, and asks macOS to install the Command Line Tools first when they are missing. `langston db start` downloads `cloud-sql-proxy`.

## Install

Clone the repo anywhere except `~/langston-cli`: that folder is the installed copy, not a checkout.

```shell
git clone git@github.com:the-langston-co/langston-cli.git ~/src/langston-cli
cd ~/src/langston-cli
bin/langston install
```

`install` copies `bin/` and `resources/` into `~/langston-cli` and adds `~/langston-cli/bin` to your PATH in `~/.zshrc` and `~/.bash_profile`. Open a new terminal window, then:

```shell
langston login      # once; opens the browser. Choose your @thelangstonco.com account.
langston db start   # prod. Or: langston db start stage
```

Your access comes from your Google account's groups (`platform-developers@` for engineers, `fetch-users@` for Fetch). There is no password or key file to install.

## Update

```shell
cd ~/src/langston-cli
git pull
bin/langston install
```

## Commands

`langston help` lists every command. The database ones:

```shell
langston db start <ENV>     # ENV = prod (default) | stage | analyst (the prod read replica)
langston db check <ENV>     # ENV = prod | stage | prod-replica | all
langston db restart <ENV>   # fixes a proxy that reports healthy but drops connections
langston db stop <ENV>
```

[bin/scripts/auth-proxy/README.md](bin/scripts/auth-proxy/README.md) explains how the proxy picks its credentials and what to do when it hangs.

## Release

```shell
./release.sh vX.Y.Z
```

Run it on an up-to-date `main` with a clean working tree. It writes the version to `resources/VERSION.txt`, commits, tags and pushes. If the push fails, run the same command again. Nothing is uploaded anywhere:

- Developers get the change with `git pull`.
- Fetch users get it in the next Fetch release. Fetch's build copies the CLI from the tag pinned in its build script (`analysis-gui`), so raise that pin and release Fetch.

## Fetch's Kandji item

`kandji/fetch/` holds what Fetch Desktop's Kandji Custom App uses: the audit script that keeps an installed Fetch at a minimum version, and the tool that uploads a Fetch DMG through the Kandji API (`kandji/fetch/upload`, which reads `KANDJI_API_TOKEN` from an untracked `.env`).
