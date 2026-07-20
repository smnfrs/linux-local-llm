# local-llm-template

A publishable template for running a private Open WebUI chat interface against a local Ollama model and exposing
the UI through Tailscale. The same Open WebUI instance can also use Groq as an
OpenAI-compatible cloud provider when you want fast hosted models alongside your
local one.

The default configuration keeps the model API and web UI bound to localhost. That
means the service is reachable only from the host itself until Tailscale Serve or
Tailscale Funnel proxies it.

## Architecture

| Component | Purpose | Default bind |
| --- | --- | --- |
| Ollama | Runs the local model on the host | `127.0.0.1:11434` |
| Open WebUI | Browser chat UI for Ollama and Groq | `127.0.0.1:3000` |
| SearXNG | Optional self-hosted web-search backend | `127.0.0.1:8890` |
| Tailscale Serve | Private HTTPS access inside your tailnet | Tailscale-managed |
| Tailscale Funnel | Optional public internet access | Tailscale-managed |

## Requirements

- A Linux machine that can run Docker Compose.
- A local model runtime. This repo assumes Ollama, but any reachable
  OpenAI-compatible local endpoint can be adapted.
- A Tailscale account and the Tailscale client installed on the host.
- Optional: a Groq account and API key for hosted fallback models.

Official docs:

- Tailscale Linux install: <https://tailscale.com/docs/install/linux>
- Tailscale Serve: <https://tailscale.com/docs/features/tailscale-serve>
- Tailscale Funnel: <https://tailscale.com/docs/features/tailscale-funnel>
- Groq API keys: <https://console.groq.com/keys>
- Groq OpenAI compatibility: <https://console.groq.com/docs/openai>
- Open WebUI environment variables:
  <https://docs.openwebui.com/reference/env-configuration/>

## 1. Install and test Ollama

Install Ollama using the upstream instructions for your platform, then pull a
model that fits your hardware:

```bash
ollama pull llama3.1:8b
ollama serve
```

On many Linux installs, Ollama runs as a systemd service instead of a foreground
process. Either way, confirm the local API responds:

```bash
curl http://127.0.0.1:11434/api/tags
```

Keep Ollama bound to localhost unless you have a separate firewall and
authentication layer in front of it. Open WebUI can reach it through host
networking without exposing the raw model API to your LAN or tailnet.

## 2. Configure this stack

Copy the example environment file:

```bash
cp .env.example .env
```

Edit `.env` for your host. The defaults are intentionally conservative:

```dotenv
WEBUI_PORT=3000
WEBUI_BIND_ADDRESS=127.0.0.1
OLLAMA_BASE_URL=http://127.0.0.1:11434
ENABLE_SIGNUP=false
```

To add Groq, create an API key at <https://console.groq.com/keys> and set:

```dotenv
GROQ_API_KEY=your_groq_api_key
OPENAI_API_BASE_URL=https://api.groq.com/openai/v1
```

Open WebUI treats Groq as an OpenAI-compatible provider. Groq's documented base
URL is `https://api.groq.com/openai/v1`.

## 3. Start Open WebUI

```bash
docker compose up -d
docker compose logs -f open-webui
```

Open the UI locally:

```text
http://127.0.0.1:3000
```

Create the first admin account in Open WebUI. Because `ENABLE_SIGNUP=false`,
future users must be created by an admin.

## 4. Expose it privately with Tailscale Serve

Install Tailscale on the host and join your tailnet:

```bash
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up
```

Expose the local Open WebUI port inside your tailnet:

```bash
tailscale serve --bg 3000
tailscale serve status
```

Tailscale prints a tailnet HTTPS URL for the machine. Only users and devices
allowed by your tailnet ACLs can reach that Serve URL.

Disable it later with:

```bash
tailscale serve reset
```

## 5. Optional public access with Tailscale Funnel

Use Funnel only when you want people outside your tailnet to reach the UI. This
makes your login page internet-accessible, so keep Open WebUI authentication on,
disable signup, use strong per-user passwords, and turn Funnel off when you no
longer need it.

```bash
tailscale funnel --bg 3000
tailscale funnel status
```

Turn it off with:

```bash
tailscale funnel reset
```

Funnel command behavior has changed across Tailscale releases, so check the
current CLI docs if your local command output differs:
<https://tailscale.com/docs/reference/tailscale-cli/funnel>

## Optional: SearXNG web search

The Compose file includes SearXNG for Open WebUI web search. It binds to
localhost by default:

```text
http://127.0.0.1:8890
```

Create a local config directory before first start if you want to manage
SearXNG settings yourself:

```bash
mkdir -p searxng
```

In Open WebUI, configure the web-search backend to use:

```text
http://127.0.0.1:8890/search?q=<query>&format=json
```

SearXNG must allow JSON output in its settings for this to work.

## Optional: Public demo profile

The `recruiter/` folder contains a separate Open WebUI deployment for a
public-facing or recruiter-facing demo. It uses a separate Docker volume, a
separate port, and a Caddy proxy that blocks file uploads by default.

Start it:

```bash
cd recruiter
cp .env.example .env
docker compose up -d
```

Local URLs:

```text
Open WebUI: http://127.0.0.1:3001
Caddy proxy: http://127.0.0.1:3002
```

Expose the proxy instead of the raw app:

```bash
tailscale serve --bg 3002
# or, for temporary public access:
tailscale funnel --bg 3002
```

After creating the Open WebUI admin account, create a locked-down group such as
`reviewers`, create a model preset with `recruiter/system-prompt.md`, and attach
your real CV or profile documents as that model's knowledge source. The
`recruiter/placeholder-cv.md` file is test data only.

To create a one-person guest account from the command line:

```bash
cp credentials.local.example credentials.local
chmod 600 credentials.local
./add-recruiter.sh "Jane Doe" jane@example.com
```

The script reads the admin login from `credentials.local`, creates a user with a
random password, and adds the user to the configured group if it exists.

## Security checklist

- Bind Ollama, Open WebUI, SearXNG, and Caddy to `127.0.0.1`.
- Use Tailscale Serve for private access whenever possible.
- Use Funnel only for deliberate public sharing windows.
- Keep `ENABLE_SIGNUP=false`.
- Create one account per external user; do not share logins.
- Store Groq keys and Open WebUI admin credentials only in ignored local files.
- Do not commit `.env`, `credentials.local`, chat databases, uploaded documents,
  or generated SearXNG config.
- Review Open WebUI permissions after upgrades, especially file upload and tool
  access for public demo users.

## Publishable state

This repository is designed to be safe to publish as a template. Before pushing
your own fork, run:

```bash
git status --short
find . -maxdepth 3 -type f -not -path './.git/*' -not -name 'credentials.local' -not -name '.env' -print
```

Then search for hostnames, real names, absolute home paths, and secrets in the
files you intend to commit.
