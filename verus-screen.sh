#!/usr/bin/env bash
# ==================================================
# Verus Miner Auto Restart + Screen Session
# Pool   : sg.vipor.net:5040
# Wallet : RYSCQiCeQc23JbxzypAhR7dp8d1ecMQkVb
# ==================================================

set -euo pipefail

# --- Konfigurasi ---
WALLET="RYSCQiCeQc23JbxzypAhR7dp8d1ecMQkVb"
POOL="stratum+tcp://sg.vipor.net:5040"
THREADS=$(nproc)  # jumlah core CPU
WORKDIR="$HOME/verus-miner"
REPO="https://github.com/nunospot/verus-mining.git"
SESSION_NAME="verusminer"

# --- Install dependensi ---
echo "=== Instalasi dependensi ==="
sudo apt-get update -y
sudo apt-get install -y build-essential automake autotools-dev autoconf libcurl4-openssl-dev libssl-dev libjansson-dev libgmp-dev git pkg-config libtool libomp-dev screen

# --- Clone repo & build miner ---
if [ ! -d "$WORKDIR" ]; then
    echo "=== Clone repository verus-mining ==="
    git clone --depth 1 "$REPO" "$WORKDIR"
    cd "$WORKDIR/ccminer"
    chmod +x build.sh autogen.sh configure.sh || true

    echo "=== Build miner ==="
    if [ -f "./build.sh" ]; then
        ./build.sh
    else
        ./autogen.sh || true
        ./configure CFLAGS="-O3 -march=native"
        make -j"$(nproc)"
    fi
else
    echo "=== Folder miner sudah ada, skip clone ==="
    cd "$WORKDIR/ccminer"
fi

# --- Buat script miner auto restart ---
cat > "$WORKDIR/start-miner.sh" <<EOF
#!/usr/bin/env bash
cd "$WORKDIR/ccminer"
while true; do
    echo "[$(date)] Menjalankan ccminer..."
    ./ccminer -a verus -o "$POOL" -u "$WALLET" -p x -t "$THREADS"
    echo "[$(date)] Miner berhenti — restart dalam 10 detik..."
    sleep 10
done
EOF
chmod +x "$WORKDIR/start-miner.sh"

# --- Cek apakah screen sudah jalan ---
if screen -list | grep -q "$SESSION_NAME"; then
    echo "=== Screen session '$SESSION_NAME' sudah berjalan. Restarting... ==="
    screen -S "$SESSION_NAME" -X quit
fi

# --- Jalankan miner di dalam screen ---
echo "=== Menjalankan miner di dalam screen ==="
screen -dmS "$SESSION_NAME" bash "$WORKDIR/start-miner.sh"

echo "✅ Miner berjalan di background dengan nama session: $SESSION_NAME"
echo "🪟 Untuk melihat layar miner:"
echo "   screen -r $SESSION_NAME"
echo "👋 Untuk keluar dari screen (tanpa matikan miner): tekan CTRL + A lalu D"
echo "❌ Untuk menghentikan miner:"
echo "   screen -S $SESSION_NAME -X quit"
