#!/usr/bin/env bash
# Linux or macOS runner: start sshd with password and key login, add labuser
# (admin, passwordless sudo like the Lab's Debian baseline) and the known file
# tree in ~/fixture.
# Env: TARGET, LAB_KEY, LAB_PASSWORD.
set -euo pipefail
: "${TARGET:?}" "${LAB_KEY:?}" "${LAB_PASSWORD:?}"
user=labuser

if [ "$(uname -s)" = Darwin ]; then
  home=/Users/$user
  sudo sysadminctl -addUser "$user" -fullName "Lab User" -password "$LAB_PASSWORD" -admin -shell /bin/zsh
  sudo createhomedir -c -u "$user" >/dev/null
  group=staff
  conf_dir=/etc/ssh/sshd_config.d
  sudo mkdir -p "$conf_dir"
  printf 'PasswordAuthentication yes\nKbdInteractiveAuthentication yes\nPubkeyAuthentication yes\n' |
    sudo tee "$conf_dir/000-lab.conf" >/dev/null
  sudo launchctl load -w /System/Library/LaunchDaemons/ssh.plist 2>/dev/null ||
    sudo systemsetup -setremotelogin on
  sudo launchctl kickstart -k system/com.openssh.sshd 2>/dev/null || true
else
  home=/home/$user
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq openssh-server >/dev/null
  sudo useradd -m -s /bin/bash -G sudo "$user"
  echo "$user:$LAB_PASSWORD" | sudo chpasswd
  group=$user
  printf 'PasswordAuthentication yes\nKbdInteractiveAuthentication yes\nPubkeyAuthentication yes\n' |
    sudo tee /etc/ssh/sshd_config.d/00-lab.conf >/dev/null
  sudo systemctl enable ssh >/dev/null 2>&1 || true
  sudo systemctl restart ssh
fi

echo "$user ALL=(ALL) NOPASSWD: ALL" | sudo tee /etc/sudoers.d/90-labuser >/dev/null
sudo chmod 440 /etc/sudoers.d/90-labuser

tree=$(mktemp -d)
mkdir -p "$tree/nested/a/b" "$tree/empty-dir" "$tree/drop"
echo "lab-fixture $TARGET" >"$tree/marker.txt"
echo "hello" >"$tree/hello.txt"
echo "space" >"$tree/with space.txt"
echo "deep" >"$tree/nested/a/b/deep.txt"
ln -s hello.txt "$tree/link-to-hello"
sudo rm -rf "$home/fixture"
sudo cp -R "$tree" "$home/fixture"
rm -rf "$tree"

probe=$(mktemp -d)
ssh-keygen -q -t ed25519 -N "" -f "$probe/key"
sudo mkdir -p "$home/.ssh"
{ echo "$LAB_KEY"; cat "$probe/key.pub"; } | sudo tee "$home/.ssh/authorized_keys" >/dev/null
sudo chown -R "$user:$group" "$home/.ssh" "$home/fixture"
sudo chmod 700 "$home/.ssh"
sudo chmod 600 "$home/.ssh/authorized_keys"

# Self test with a throwaway key, then drop that key again.
ok=""
for _ in $(seq 1 20); do
  if out=$(ssh -i "$probe/key" -o BatchMode=yes -o StrictHostKeyChecking=no \
    -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR "$user@127.0.0.1" \
    "cat fixture/marker.txt" 2>&1) && [ "$out" = "lab-fixture $TARGET" ]; then
    ok=1
    break
  fi
  sleep 3
done
echo "$LAB_KEY" | sudo tee "$home/.ssh/authorized_keys" >/dev/null
rm -rf "$probe"
[ -n "$ok" ] || { echo "::error::sshd self test failed: $out"; exit 1; }
echo "TARGET_HOME=$home" >>"$GITHUB_ENV"
echo "sshd ready for $user on $TARGET"
