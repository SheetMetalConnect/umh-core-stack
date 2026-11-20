#!/usr/bin/env bash
# First-time setup for the UMH Core Starter Kit.
# Checks prerequisites, creates .env with random passwords, asks for the
# Management Console AUTH_TOKEN, starts the stack and registers the MCP servers.
#
# Usage: tools/setup.sh            (interactive: prompts for AUTH_TOKEN, hidden)
#        AUTH_TOKEN=... tools/setup.sh
#        tools/setup.sh --no-start (only prepare .env)
set -euo pipefail

cd "$(dirname "$0")/.."
START=1
[[ "${1:-}" == "--no-start" ]] && START=0

say()  { printf '%s\n' "$*"; }
fail() { printf 'setup: %s\n' "$*" >&2; exit 1; }

# 1. Prerequisites
command -v docker >/dev/null 2>&1 || fail "docker is not installed (https://docs.docker.com/get-docker/)"
docker compose version >/dev/null 2>&1 || fail "docker compose v2 is required"
docker info >/dev/null 2>&1 || fail "the Docker daemon is not running"
command -v openssl >/dev/null 2>&1 || fail "openssl is required to generate passwords"
for c in jq python3; do
  command -v "$c" >/dev/null 2>&1 || say "note: $c is missing; tools/umh needs it"
done

# 2. .env with random passwords (never overwrite an existing one)
if [[ -f .env ]]; then
  say ".env exists, keeping it"
else
  cp .env.example .env
  chmod 600 .env
  while grep -q '=changeme$' .env; do
    pw=$(openssl rand -hex 16)
    # replace the first remaining changeme only
    awk -v pw="$pw" '!done && /=changeme$/ {sub(/=changeme$/, "=" pw); done=1} {print}' .env > .env.tmp
    mv .env.tmp .env
  done
  chmod 600 .env
  say "created .env with random passwords"
fi

# 3. AUTH_TOKEN from the Management Console
current=$(grep -E '^AUTH_TOKEN=' .env | cut -d= -f2-)
if [[ -z "$current" ]]; then
  token="${AUTH_TOKEN:-}"
  if [[ -z "$token" && -t 0 ]]; then
    say "Paste the AUTH_TOKEN of a new instance from https://management.umh.app (input hidden):"
    read -rs token
    say ""
  fi
  [[ -n "$token" ]] || fail "AUTH_TOKEN is empty. Run again in a terminal, or set AUTH_TOKEN in the environment."
  awk -v t="$token" '/^AUTH_TOKEN=/ {print "AUTH_TOKEN=" t; next} {print}' .env > .env.tmp
  mv .env.tmp .env
  chmod 600 .env
  say "AUTH_TOKEN saved to .env"
fi

# 4. MCP servers for Claude Code (also listed in .mcp.json for project scope)
if command -v claude >/dev/null 2>&1; then
  claude mcp get umh-docs >/dev/null 2>&1 || claude mcp add --transport http umh-docs https://docs.umh.app/~gitbook/mcp >/dev/null && say "MCP: umh-docs ready"
  claude mcp get redpanda >/dev/null 2>&1 || claude mcp add --transport http redpanda https://docs.redpanda.com/mcp >/dev/null && say "MCP: redpanda ready"
else
  say "Claude Code not found; MCP servers are listed in .mcp.json for any client"
fi

# 5. Start the stack
if [[ $START -eq 1 ]]; then
  docker compose pull
  docker compose up -d
  say "waiting for containers to become healthy..."
  for _ in $(seq 1 60); do
    unhealthy=$(docker compose ps --format '{{.Name}} {{.Health}}' | awk '$2=="starting" || $2=="unhealthy"' | wc -l | tr -d ' ')
    [[ "$unhealthy" == "0" ]] && break
    sleep 5
  done
  docker compose ps
  say ""
  say "Grafana:   http://localhost:3000  (user admin, password GF_ADMIN_PASSWORD in .env)"
  say "Node-RED:  http://localhost:1880"
  say "Portainer: http://localhost:9000"
  say "Next: deploy the historian flow, see README 'Deploy the Historian'."
fi
