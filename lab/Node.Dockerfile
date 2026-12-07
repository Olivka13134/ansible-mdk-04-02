FROM ubuntu:24.04
RUN apt-get update \
 && apt-get install -y --no-install-recommends openssh-server sudo python3 ca-certificates \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --create-home --shell /bin/bash student \
 && mkdir -p /run/sshd /home/student/.ssh \
 && chown student:student /home/student/.ssh \
 && chmod 700 /home/student/.ssh \
 && echo 'student ALL=(ALL) NOPASSWD: ALL' >/etc/sudoers.d/student \
 && chmod 0440 /etc/sudoers.d/student \
 && rm -f /etc/ssh/ssh_host_*_key /etc/ssh/ssh_host_*_key.pub
CMD ["sh", "-c", "ssh-keygen -A && exec /usr/sbin/sshd -D -e -o PasswordAuthentication=no"]
