# AGENTS.md

This repo is a Linux-only Docker Compose template for a local LLM chat stack. It
is meant to publish as `linux-local-llm`.

## Scope

- Target platform: Linux host with Docker Compose.
- Primary app: Open WebUI connected to Ollama on the host.
- Private access path: Tailscale Serve.
- Optional public access path: Caddy proxy exposed through Tailscale Funnel.
- Optional provider: Groq via OpenAI-compatible API settings.
- Optional search backend: SearXNG.

Do not broaden the README to macOS, Windows, Kubernetes, reverse-proxy stacks, or
cloud-hosted model servers unless the repo explicitly grows those paths.

## Pinned Images

Current pinned defaults:

- Open WebUI: `ghcr.io/open-webui/open-webui:v0.10.2`
- SearXNG: `searxng/searxng:2026.7.16-f2432e33d`
- Caddy: `caddy:2.11.4-alpine`

When updating image tags:

1. Check upstream release notes first, especially Open WebUI database migrations
   and security notes.
2. Update `docker-compose.yml`, `.env.example`, and this section.
3. Run `docker compose config`.
4. Note any manual upgrade steps in the README if users might have existing
   volumes.

## Initial Setup Runbook

Use this flow when helping someone set up a fresh host.

1. Confirm the host is Linux and Docker Compose works:

   ```bash
   docker compose version
   ```

2. Install Ollama from the upstream Linux instructions and pull a model:

   ```bash
   ollama pull llama3.1:8b
   ```

3. Confirm Ollama is reachable on localhost:

   ```bash
   curl http://127.0.0.1:11434/api/tags
   ```

4. Configure this repo:

   ```bash
   cp .env.example .env
   ```

   Keep `WEBUI_BIND_ADDRESS=127.0.0.1` and `ENABLE_SIGNUP=false` unless there is
   a deliberate reason to change them.

5. Add optional hosted model access by setting `GROQ_API_KEY` in `.env`. Leave it
   blank for local-only use.

6. Start Open WebUI:

   ```bash
   docker compose up -d
   docker compose logs -f open-webui
   ```

7. Open `http://127.0.0.1:3000` and create the first admin user.

8. Expose privately through Tailscale Serve:

   ```bash
   tailscale serve --bg 3000
   tailscale serve status
   ```

9. For public sharing, start Caddy and expose the proxy with Funnel:

   ```bash
   docker compose --profile public-proxy up -d caddy
   tailscale funnel --bg 3002
   tailscale funnel status
   ```

   Caddy proxies to Open WebUI and blocks `POST /api/v1/files/*` by default.
   Edit `Caddyfile` if the deployment intentionally needs browser uploads.

10. Turn access off when done:

   ```bash
   tailscale serve reset
   tailscale funnel reset
   ```

## Where To Upload Documents

For normal use, upload source documents to Open WebUI Knowledge:

1. Open Open WebUI.
2. Go to `Workspace` -> `Knowledge`.
3. Choose `+ New Knowledge`.
4. Upload the user's documents.
5. Attach the Knowledge base to a model in `Workspace` -> `Models` -> `Edit`, or
   reference it directly in chat with `#`.

Use Knowledge for larger document sets because Open WebUI retrieves relevant
chunks instead of injecting every document into every prompt. For short always-on
instructions, prefer a model system prompt or saved prompt.

## Agent Editing Guidance

- Keep the README short and user-facing.
- Put procedural detail, maintenance notes, and setup runbooks here.
- Keep generated/local state out of git: `.env`, `searxng/`, Open WebUI data
  volumes, uploaded documents, and chat databases.
- Preserve conservative security defaults: localhost binding, disabled signup,
  private Tailscale Serve by default, Caddy plus Funnel for public sharing.
- Do not commit real API keys, personal documents, hostnames, or admin
  credentials.
- Keep this template use-case agnostic. Do not add role-specific, company-
  specific, or persona-specific examples.
- If adding scripts, make them idempotent where practical and document required
  local files.

## Validation Before Publishing

Run these checks:

```bash
git status --short
git ls-files
git status --ignored --short
docker compose config
docker compose --profile public-proxy config
```

Then scan committed files for secrets and personal data. Expected tracked files
are docs, Compose files, examples, helper scripts, and generic proxy config only.

## Upstream References

- Open WebUI releases: <https://github.com/open-webui/open-webui/releases>
- Open WebUI Knowledge docs: <https://docs.openwebui.com/features/workspace/knowledge/>
- Open WebUI environment variables: <https://docs.openwebui.com/reference/env-configuration/>
- SearXNG Docker tags: <https://hub.docker.com/r/searxng/searxng/tags>
- Caddy Docker image: <https://hub.docker.com/_/caddy>
- Tailscale Serve: <https://tailscale.com/docs/features/tailscale-serve>
- Tailscale Funnel: <https://tailscale.com/docs/features/tailscale-funnel>
