# Clipboard Sync Utility over SSH (Linux)

**Goal:** Synchronize clipboard from **host → target** over SSH automatically, with minimal setup, using X11 clipboard (`xclip`) and SSH keys.

Works for Ubuntu/Linux desktops.

---

## Features

* Continuous clipboard sync (host → target)
* Uses SSH encryption
* Minimal setup: no external services required
* Runs in the background / as a daemon
* Safe: uses dedicated SSH key if desired

---

## Requirements

**Host & Target:**

```bash
sudo apt update
sudo apt install xclip
```

**SSH access:**

* SSH server running on the target:

```bash
sudo apt install openssh-server
sudo systemctl enable --now ssh
```

* SSH keys set up for passwordless login:

```bash
# Generate new key on host (optional, do not overwrite existing keys)
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_clipai

# Copy key to target
ssh-copy-id -i ~/.ssh/id_ed25519_clipai username@target-ip
```

---

## Setup on the Target

1. **Allow your user to access X11 display:**

```bash
xhost +SI:localuser:$(whoami)
echo $DISPLAY  # note the value, e.g., :1
```

2. **Create clipboard receiver script:**

```bash
cat << 'EOF' > ~/clip-from-ssh.sh
#!/bin/bash
DISPLAY=:1  # replace with your actual DISPLAY
xclip -selection clipboard < /dev/stdin &
EOF

chmod +x ~/clip-from-ssh.sh
```

* This script writes incoming text to the target clipboard asynchronously, avoiding hangs.

---

## Setup on the Host

1. **Create clipboard watcher script:**

```bash
cat << 'EOF' > ~/clip-sync.sh
#!/bin/bash
last_clip=""
while true; do
  current_clip=$(xclip -o -selection clipboard 2>/dev/null)
  if [ "$current_clip" != "$last_clip" ]; then
    echo "$current_clip" | ssh -i ~/.ssh/id_ed25519_clipai username@target-ip "~/clip-from-ssh.sh"
    last_clip="$current_clip"
  fi
  sleep 0.5
done
EOF

chmod +x ~/clip-sync.sh
```

* Monitors host clipboard and pushes updates to the target.
* Adjust `sleep` for responsiveness vs CPU usage.

2. **Optional alias:**

```bash
echo 'alias clip-sync="~/clip-sync.sh &"' >> ~/.bashrc
source ~/.bashrc
```

* Run `clip-sync` once; it will continuously sync your clipboard in the background.

---

## Usage

1. Copy anything on your **host** (Ctrl+C)
2. Run:

```bash
clip-sync
```

3. Paste on the **target** (Ctrl+V)

Clipboard updates automatically.

---

## Optional Improvements

* **Dedicated SSH user:** For least privilege, restrict key to only run `clip-from-ssh.sh`.
* **Auto-start daemon:** Create a `systemd --user` service for host script.
* **Two-way sync:** Add a reverse watcher on target sending clipboard back to host.
* **Wayland support:** Replace `xclip` with `wl-copy` / `wl-paste`.

---

This gives you a **minimal, secure Linux clipboard sync utility** that works over SSH, without installing extra servers or using cloud services.

---

If you want, I can also **write the final ready-to-use systemd service setup** so the sync runs **automatically on login** on both host and target — fully daemonized.

Do you want me to do that?
