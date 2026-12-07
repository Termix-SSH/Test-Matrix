#!/bin/sh
# Runs as root inside the FreeBSD VM: labuser (wheel, sh, sudo) with password and
# key login, the known file tree in ~/fixture, sshd with passwords on.
# Env: TARGET, LAB_KEY, LAB_PASSWORD.
set -eu
user=labuser
home=/home/$user
pw useradd "$user" -m -s /bin/sh -G wheel
echo "$LAB_PASSWORD" | pw usermod "$user" -h 0

mkdir -p "$home/fixture/nested/a/b" "$home/fixture/empty-dir" "$home/fixture/drop" "$home/.ssh"
echo "lab-fixture $TARGET" >"$home/fixture/marker.txt"
echo "hello" >"$home/fixture/hello.txt"
echo "space" >"$home/fixture/with space.txt"
echo "deep" >"$home/fixture/nested/a/b/deep.txt"
ln -sf hello.txt "$home/fixture/link-to-hello"
echo "$LAB_KEY" >"$home/.ssh/authorized_keys"
chown -R "$user:$user" "$home/fixture" "$home/.ssh"
chmod 700 "$home/.ssh"
chmod 600 "$home/.ssh/authorized_keys"

# Passwordless sudo, like the Lab's Debian baseline user.
if pkg install -y sudo >/dev/null 2>&1; then
  echo "$user ALL=(ALL:ALL) NOPASSWD: ALL" >/usr/local/etc/sudoers.d/labuser
fi

sed -i '' -e '/^PasswordAuthentication/d' -e '/^KbdInteractiveAuthentication/d' /etc/ssh/sshd_config
printf 'PasswordAuthentication yes\nKbdInteractiveAuthentication yes\n' >>/etc/ssh/sshd_config
sysrc sshd_enable=YES >/dev/null
service sshd restart
freebsd-version
echo "sshd ready for $user on $TARGET"
