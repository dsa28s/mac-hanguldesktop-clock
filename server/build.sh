#!/bin/sh
# Builds the widget server into server/release and copies the Node.js binary
# used for the build to server/release/localnode (the app runs the server with it).
#
# Requires Node.js 22 (LTS), installed from https://nodejs.org (the official
# macOS installer; a Homebrew node depends on external dylibs and can't be bundled).
set -e

export PATH="$PATH:/usr/local/bin:/opt/homebrew/bin:/opt/local/bin"
if [ -s "$HOME/.nvm/nvm.sh" ]; then . "$HOME/.nvm/nvm.sh" >/dev/null 2>&1 || true; fi

cd "$(dirname "$0")"

if ! command -v node >/dev/null 2>&1 || ! command -v npm >/dev/null 2>&1; then
  echo "error: Node.js 22 not found. Install it from https://nodejs.org and build again." >&2
  exit 1
fi

NODE_BIN="$(command -v node)"
NODE_MAJOR="$(node -p 'process.versions.node.split(".")[0]')"
if [ "$NODE_MAJOR" != "22" ]; then
  echo "error: Node.js 22 is required to build the widget server (found $(node -v) at $NODE_BIN)." >&2
  echo "       Install Node.js 22 LTS from https://nodejs.org (the old dependencies of the server don't work on newer versions)." >&2
  exit 1
fi

if command -v otool >/dev/null 2>&1 && \
   otool -L "$NODE_BIN" | grep -q -E '@rpath|/opt/homebrew|/usr/local/(Cellar|opt)'; then
  echo "error: $NODE_BIN depends on external libraries and can't be bundled in the app." >&2
  echo "       Install Node.js 22 with the official installer from https://nodejs.org." >&2
  exit 1
fi

# nothing to do when the server is already built from the current sources
if [ -d release/node_modules ] && [ -x release/localnode ] && [ -f release/server.js ] && \
   [ "$(wc -c < release/public/client.js 2>/dev/null || echo 0)" -gt 10000 ] && \
   [ -z "$(find src client.coffee server.coffee package.json -newer release/server.js -print -quit)" ]; then
  echo "widget server is up to date"
  exit 0
fi

# the runtime the app launches the server with
cp "$NODE_BIN" release/localnode
chmod +x release/localnode

if [ ! -d node_modules/.bin ] || [ package.json -nt node_modules ]; then
  npm install --no-audit --no-fund
fi
npm run-script release
