# CLASH Dedicated Server Cheat Sheet

Consolidated reference for building, uploading, running, and troubleshooting the `CLASH` headless WebSocket server on Oracle Cloud.

---

## Quick Info & Paths

| Item | Value |
|---|---|
| **Local Server Folder** | `C:\Users\joely\Desktop\Godot_v4.5.1-stable_win64.exe\GodotServer` |
| **SSH Key** | `oracle.key` (inside the local `GodotServer` folder) |
| **Oracle Server SSH** | `ubuntu@84.8.149.50` |
| **Public Client URL** | `wss://clashmulti.crushingboredom.uk` (defined in `Scripts/NetworkManager.gd`) |
| **Local Test Client URL** | `ws://localhost:8080` (use `--local` CLI flag or lobby toggle) |
| **Server Port** | `8080` (WebSocket server auto-starts with `--headless` / `--server`) |
| **Godot Engine & Preset** | Godot `4.7.2`, preset `"Linux"` → `../GodotServer/godot_server.x86_64` (`embed_pck=false`) |

---

## Verified Infrastructure Status

- **DNS:** `clashmulti.crushingboredom.uk` has an `A` record pointing directly to `84.8.149.50` (Hostinger CDN proxy removed).
- **Reverse Proxy & TLS:** **Nginx** (`nginx/1.18.0` on Ubuntu) + **Certbot** (`Let's Encrypt` cert at `/etc/letsencrypt/live/clashmulti.crushingboredom.uk/fullchain.pem`), terminating `wss://` on port `443` and forwarding to `localhost:8080`.
- **SSL Renewal (if ever needed):** `sudo certbot renew && sudo systemctl reload nginx`.
- **Export Templates:** Godot `4.7.2.stable` Linux & Web export templates installed in `%APPDATA%\Godot\export_templates\4.7.2.stable\`.

---

## Fresh Build & Update Server Workflow

> **Important:** Always stop the running server **before** uploading new files — overwriting a running binary on Linux causes `Text file busy`.

### Step 1: Export the Fresh Linux Release Build (Windows)

**Option A — Godot Editor:**
1. Open the project in Godot `4.7.2`.
2. Go to **Project → Export…** and select the **Linux** preset.
3. Click **Export Project**, ensure **Export With Debug** is **unchecked**, and save to `../GodotServer/godot_server.x86_64` (this also writes `godot_server.pck`).

**Option B — PowerShell Headless CLI (from the `clash` project folder):**
```powershell
..\Godot_v4.7.2-stable_win64.exe --headless --path . --export-release "Linux" "..\GodotServer\godot_server.x86_64"
```

### Step 2: Stop the Running Server BEFORE Uploading (Local PowerShell)

Move into the actual `GodotServer` folder (not `Desktop\GodotServer`):

```powershell
cd "$env:USERPROFILE\Desktop\Godot_v4.5.1-stable_win64.exe\GodotServer"
ssh -i oracle.key ubuntu@84.8.149.50 "pkill -f godot_server || true"
```

*(It won't print a confirmation message if it kills the server — that's normal.)*

### Step 3: Upload Only the Binary & Pack (Local PowerShell)

Upload only `godot_server.x86_64` and `godot_server.pck` (avoid `godot_server*`, which can also upload stale `.sh` or old library files):

```powershell
scp -i oracle.key godot_server.x86_64 godot_server.pck ubuntu@84.8.149.50:~/
```

### Step 4: SSH In & Restart in the Background

```powershell
ssh -i oracle.key ubuntu@84.8.149.50
```

Once you see the `ubuntu@godotserver:~$` prompt:

```bash
# Only needed if you ever get "Permission Denied"
chmod +x godot_server.x86_64

# Start in a persistent background screen session
screen -S gameserver ./godot_server.x86_64 --headless --server
```

- **Detach and leave running:** Press **`Ctrl + A`**, then **`D`**.
- **Disconnect from SSH:** Type `exit`.

---

## Daily Operations Reference

### Connect via SSH (Windows PowerShell)
```powershell
cd "$env:USERPROFILE\Desktop\Godot_v4.5.1-stable_win64.exe\GodotServer"
ssh -i oracle.key ubuntu@84.8.149.50
```

### Start the Server (on Ubuntu)
- **Foreground (live logs for active debugging):**
  ```bash
  ./godot_server.x86_64 --headless --server
  ```
- **Background (keeps running after you disconnect):**
  ```bash
  screen -S gameserver ./godot_server.x86_64 --headless --server
  ```
  - Detach: `Ctrl + A`, then `D`
  - Reattach later: `screen -r gameserver`

### Check Server Status (on Ubuntu)
```bash
# Is the process running?
pgrep -af godot_server

# List active screen sessions
screen -ls
```

### Stop the Server (on Ubuntu)
- **Foreground:** Press `Ctrl + C`.
- **Background:**
  ```bash
  pkill -f godot_server
  ```
- **Nuclear option (frozen/stuck process):**
  ```bash
  sudo pkill -9 -f godot_server
  ```

### Log Out
```bash
exit
```

---

## Troubleshooting Quick Fixes

| Symptom | Fix |
|---|---|
| `Permission Denied` when launching | Run `chmod +x godot_server.x86_64` on the Ubuntu server. |
| `Text file busy` during `scp` | Stop the running server first: `pkill -f godot_server`. |
| Client says `Version mismatch` | Check `PROTOCOL_VERSION` in `Scripts/NetworkManager.gd` and re-export **both** the Web/Desktop client and the Linux server from the same commit. |
| Clients can't connect | Run `screen -r gameserver` and confirm you see `Starting dedicated WebSocket server on port 8080`. Verify Nginx (`sudo systemctl status nginx`), check TLS cert (`curl.exe -I https://clashmulti.crushingboredom.uk` from Windows — renew with `sudo certbot renew && sudo systemctl reload nginx`), and confirm DNS resolves to `84.8.149.50`. |
| Server says `Server busy` | The current server supports one concurrent 1v1 match per instance (`_is_match_active` in `Scripts/NetworkManager.gd`). Wait for the active match to finish or restart the server if stuck. |
| Need to test locally before deploying | Run the server on Windows with `--headless --server`, then start clients with `--local` (or toggle Local Server in the online lobby) to connect via `ws://localhost:8080`. |
