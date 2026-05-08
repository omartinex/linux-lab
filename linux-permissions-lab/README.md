# Linux Lab: Users, Groups and Permissions

> Hands-on RHCSA-style lab for learning Linux user, group, and permission management.
> Runs inside a Docker container (Debian).

---

## Repository Contents

```
linux-permissions-lab/
├── Dockerfile           # Debian bookworm-slim image with required tools
├── docker-compose.yml   # Configuration to spin up the container
├── lab.md               # Lab instructions (8 exercises)
├── validate.sh          # Automated validation script
└── README.md            # This file
```

---

## Prerequisites

- [Docker](https://docs.docker.com/get-docker/) installed and running
- A terminal with access to `docker` or `docker compose`

---

## Quick Start

### 1. Build the image

```bash
docker build -t linux-lab-permisos .
```

### 2. Start the container

```bash
# Option A: using Docker directly
docker run -it --rm --cap-add SYS_ADMIN --name linux-lab linux-lab-permisos

# Option B: using Docker Compose
docker compose run --rm lab
```

### 3. Read the lab instructions

Inside the container:

```bash
cat /lab/lab.md
# or page by page:
less /lab/lab.md
```

### 4. Complete the exercises

Make changes directly inside the container (create users, groups, set permissions, etc.).
All commands run as `root` inside the container.

### 5. Validate your work

```bash
# Validate all exercises
bash /lab/validate.sh

# Validate a single exercise
bash /lab/validate.sh --exercise 3

# Short alias (available inside the container)
check
```

---

## Example Session

```
[lab] /lab # useradd -u 1500 -m -s /bin/bash -c 'Alice Developer' alice
[lab] /lab # groupadd -g 2000 developers
[lab] /lab # usermod -g developers alice
[lab] /lab # bash /lab/validate.sh

  Exercise 1: Create Users
  ✔  User 'alice' exists
  ✔  alice has UID 1500
  ✔  alice has home /home/alice
  ...
```

---

## How the Validation Script Works

`validate.sh` checks the current system state against the lab requirements:

- **✔ green** = requirement met
- **✘ red** = requirement not met (includes a hint with the correct command)
- At the end it shows the total score and a per-exercise breakdown
- **Goal: 53/53 points**

---

## Exercises Covered

| # | Topic                        | Key Commands                                |
|---|------------------------------|---------------------------------------------|
| 1 | Create users                 | `useradd`, `usermod`                        |
| 2 | Create groups                | `groupadd`                                  |
| 3 | Group memberships            | `usermod -g`, `usermod -aG`                 |
| 4 | Passwords and account locks  | `chpasswd`, `chage`, `usermod -L`           |
| 5 | Directory structure          | `mkdir`                                     |
| 6 | Permissions and ownership    | `chmod`, `chown`, `chgrp`                   |
| 7 | Access Control Lists (ACLs)  | `setfacl`, `getfacl`                        |
| 8 | Special permissions (SGID)   | `chmod 2750`, `chmod g+s`                   |

---

## Technical Notes

### ACLs in Docker

ACLs (`setfacl`/`getfacl`) require filesystem support in the underlying storage driver.
On Docker with overlay2 and a modern kernel (4.16+), this works correctly.
If you see the error `Operation not supported`, try:

```bash
docker run -it --rm --privileged --name linux-lab linux-lab-permisos
```

### Why Debian and not Alpine?

Alpine uses `musl libc` and `busybox`, which behave differently for commands like
`useradd`/`usermod`. Debian uses the same tooling (`shadow-utils`) as RHEL/CentOS,
making the lab more transferable to real-world environments.

### The container starts clean every time

Every time you exit and re-enter with `--rm`, the container starts from scratch.
This is intentional — it encourages practice. If you want to persist your work:

```bash
# Without --rm to keep the state
docker run -it --cap-add SYS_ADMIN --name my-lab linux-lab-permisos

# Next time, resume where you left off
docker start -ai my-lab
```

---

*Blue Team Mentorship Program · 2026*
