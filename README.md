# linux-local-llm

A Linux-first template for running a private local AI chat server with Ollama,
Open WebUI, Docker Compose, Tailscale, and an optional Caddy safety proxy.

The default setup keeps everything bound to `127.0.0.1`. Use Tailscale Serve
when you want private HTTPS access from your own devices. Use the optional Caddy
proxy with Tailscale Funnel when you deliberately want a temporary public link
with file uploads blocked at the proxy.

This template is for Linux hosts. It uses Docker host networking and localhost
binding in the way Docker behaves on Linux. Docker Desktop on macOS or Windows is
not covered.

## What You Get

- Open WebUI at `http://127.0.0.1:3000` for chatting with local Ollama models.
- Optional Groq support as an OpenAI-compatible hosted provider.
- Optional SearXNG at `http://127.0.0.1:8890` for web search in Open WebUI.
- Optional Caddy proxy at `http://127.0.0.1:3002` for public sharing windows.
- Pinned container image tags so a fresh install does not silently drift.

## Requirements

- A Linux machine with Docker Compose.
- Ollama installed on the host.
- A Tailscale account and Tailscale installed on the host.
- Optional: a Groq API key.

Useful upstream docs:

- Tailscale Linux install: <https://tailscale.com/docs/install/linux>
- Tailscale Serve: <https://tailscale.com/docs/features/tailscale-serve>
- Tailscale Funnel: <https://tailscale.com/docs/features/tailscale-funnel>
- Open WebUI Knowledge: <https://docs.openwebui.com/features/workspace/knowledge/>
- Open WebUI environment variables: <https://docs.openwebui.com/reference/env-configuration/>

## Quick Start

Install Ollama and pull a model that fits your hardware:

```bash
ollama pull llama3.1:8b
ollama serve
```

On many Linux installs, Ollama runs as a systemd service instead. Either way,
check that the API responds:

```bash
curl http://127.0.0.1:11434/api/tags
```

Configure and start Open WebUI:

```bash
cp .env.example .env
docker compose up -d
```

Open `http://127.0.0.1:3000`, create the first admin account, and keep signup
disabled unless you have a reason to open it.

For private tailnet access:

```bash
tailscale serve --bg 3000
tailscale serve status
```

Turn it off with:

```bash
tailscale serve reset
```

## Public Sharing With Caddy

If you need a temporary public URL, start the optional Caddy proxy and expose the
proxy port rather than Open WebUI directly:

```bash
docker compose --profile public-proxy up -d caddy
tailscale funnel --bg 3002
tailscale funnel status
```

Caddy listens on `127.0.0.1:3002`, proxies to Open WebUI on `127.0.0.1:3000`,
and blocks browser file uploads by default. Authentication still happens inside
Open WebUI, so keep signup disabled and create one account per external user.

Turn public access off with:

```bash
tailscale funnel reset
```

## Adding Documents

For personal, project, or team documents, create a Knowledge base in Open WebUI:

1. Open Open WebUI.
2. Go to `Workspace` -> `Knowledge`.
3. Click `+ New Knowledge`.
4. Upload PDFs, Markdown, text files, spreadsheets, or other supported docs.
5. Attach the Knowledge base to a model in `Workspace` -> `Models` -> `Edit`, or
   reference it in chat with `#`.

More detailed setup and agent handoff notes live in `AGENTS.md`.

## Optional Groq Provider

Add a Groq key to `.env` if you want hosted models alongside Ollama:

```dotenv
GROQ_API_KEY=your_groq_api_key
OPENAI_API_BASE_URL=https://api.groq.com/openai/v1
```

Open WebUI treats Groq as an OpenAI-compatible provider.

## Optional SearXNG Search

The root Compose file includes SearXNG. It binds to localhost by default:

```text
http://127.0.0.1:8890
```

Create a local config directory before first start if you want to manage SearXNG
settings yourself:

```bash
mkdir -p searxng
```

In Open WebUI, configure the web-search backend as:

```text
http://127.0.0.1:8890/search?q=<query>&format=json
```

SearXNG must allow JSON output for this to work.

## Security Checklist

- Keep Ollama, Open WebUI, SearXNG, and Caddy bound to `127.0.0.1`.
- Use Tailscale Serve for private access whenever possible.
- Use Caddy plus Funnel for deliberate public sharing windows.
- Keep `ENABLE_SIGNUP=false`.
- Create one account per external user; do not share logins.
- Store API keys and admin credentials only in ignored local files.
- Do not commit `.env`, chat databases, uploaded documents, or generated SearXNG
  config.
- Review Open WebUI permissions after upgrades, especially file upload and tool
  access for public users.

## Publishing

This repository is intended to publish as `linux-local-llm` under the MIT
license.

Before publishing, run:

```bash
git status --short
git ls-files
git status --ignored --short
```

Expected tracked files are the Compose file, Caddyfile, examples, README,
`AGENTS.md`, and `LICENSE`. Ignored local files may include `.env` and generated
`searxng/` configuration.
