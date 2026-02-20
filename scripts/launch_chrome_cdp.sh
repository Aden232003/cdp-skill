#!/bin/bash
# Launch Chrome with CDP for agent-browser access to logged-in sessions
# Usage: ./launch_chrome_cdp.sh [port] [url]

PORT=${1:-9222}
URL=${2:-"https://x.com"}
PROFILE_SRC="$HOME/Library/Application Support/Google/Chrome/Default"
PROFILE_DST="/tmp/chrome-debug-profile"

echo "=== Chrome CDP Launcher ==="

# Check OS and set paths
if [[ "$OSTYPE" == "darwin"* ]]; then
    CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
    PROFILE_SRC="$HOME/Library/Application Support/Google/Chrome/Default"
elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
    CHROME=$(which google-chrome || which google-chrome-stable || echo "/usr/bin/google-chrome")
    PROFILE_SRC="$HOME/.config/google-chrome/Default"
else
    echo "Unsupported OS: $OSTYPE"
    exit 1
fi

# Step 1: Copy Chrome profile
echo "[1/4] Copying Chrome profile..."
rm -rf "$PROFILE_DST" 2>/dev/null
mkdir -p "$PROFILE_DST"
cp -r "$PROFILE_SRC" "$PROFILE_DST/Default" 2>/dev/null

if [ ! -d "$PROFILE_DST/Default" ]; then
    echo "ERROR: Failed to copy Chrome profile from $PROFILE_SRC"
    exit 1
fi
echo "      Profile copied to $PROFILE_DST"

# Step 2: Kill existing Chrome
echo "[2/4] Stopping existing Chrome..."
killall "Google Chrome" 2>/dev/null || pkill -f chrome 2>/dev/null
sleep 2

# Step 3: Launch Chrome with debugging
echo "[3/4] Launching Chrome with CDP on port $PORT..."
"$CHROME" \
    --remote-debugging-port=$PORT \
    --user-data-dir="$PROFILE_DST" \
    --no-first-run \
    "$URL" &

sleep 5

# Step 4: Verify CDP is ready
echo "[4/4] Verifying CDP connection..."
if curl -s "http://127.0.0.1:$PORT/json/version" > /dev/null 2>&1; then
    echo ""
    echo "=== SUCCESS ==="
    echo "Chrome is running with CDP on port $PORT"
    echo ""
    echo "Connect with agent-browser:"
    echo "  agent-browser --cdp $PORT snapshot -i"
    echo ""
    curl -s "http://127.0.0.1:$PORT/json/version" | grep -E '"Browser"|"webSocketDebuggerUrl"'
else
    echo ""
    echo "=== FAILED ==="
    echo "CDP not responding on port $PORT"
    echo "Try: curl http://127.0.0.1:$PORT/json/version"
    exit 1
fi
