FROM debian:bookworm-slim

LABEL maintainer="Oscar Martinez <o.martinez@globant.com>"
LABEL description="Linux Lab: Users, Groups and Permissions"
LABEL version="1.0"

# ── Install required packages ────────────────────────────
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        acl \
        vim \
        nano \
        less \
        tree \
        bash-completion \
        procps \
    && rm -rf /var/lib/apt/lists/*

# ── Create base directories ──────────────────────────────
RUN mkdir -p /srv /lab

# ── Copy lab files ───────────────────────────────────────
COPY lab.md      /lab/lab.md
COPY validate.sh /lab/validate.sh

RUN chmod +x /lab/validate.sh

# ── Shell aliases and custom prompt ──────────────────────
RUN echo 'alias ll="ls -la --color=auto"' >> /root/.bashrc && \
    echo 'alias l="ls -lh --color=auto"'  >> /root/.bashrc && \
    echo 'alias check="bash /lab/validate.sh"' >> /root/.bashrc && \
    echo 'export PS1="\[\033[1;36m\][lab]\[\033[0m\] \[\033[1;33m\]\w\[\033[0m\] # "' >> /root/.bashrc

# ── MOTD: welcome message on container startup ───────────
RUN printf '#!/bin/bash\n\
echo ""\n\
echo "  \033[1;36m╔══════════════════════════════════════════════════════╗\033[0m"\n\
echo "  \033[1;36m║\033[0m  \033[1;37mLinux Lab: Users, Groups and Permissions\033[0m         \033[1;36m║\033[0m"\n\
echo "  \033[1;36m╠══════════════════════════════════════════════════════╣\033[0m"\n\
echo "  \033[1;36m║\033[0m  \033[0;33mcat /lab/lab.md\033[0m        → read the lab instructions \033[1;36m║\033[0m"\n\
echo "  \033[1;36m║\033[0m  \033[0;33mbash /lab/validate.sh\033[0m  → check your answers        \033[1;36m║\033[0m"\n\
echo "  \033[1;36m║\033[0m  \033[0;33mcheck\033[0m                  → alias for the above        \033[1;36m║\033[0m"\n\
echo "  \033[1;36m╚══════════════════════════════════════════════════════╝\033[0m"\n\
echo ""\n\
' > /etc/profile.d/00-lab-motd.sh && \
    chmod +x /etc/profile.d/00-lab-motd.sh

WORKDIR /lab

CMD ["/bin/bash", "--login"]
