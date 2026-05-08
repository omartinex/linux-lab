# Linux Lab: Users, Groups and Permissions

> **Level:** Junior · **Estimated time:** 60–90 min  
> **Validation:** `bash /lab/validate.sh`

---

## Scenario

You are the system administrator of a Linux server for a software development company.
You need to configure access for three teams: **developers**, **auditors**, and **sysops**.

Each team has its own directories with specific permissions, and fine-grained access
control is required using both classic POSIX permissions (chmod/chown) and
Access Control Lists (ACLs).

> ⚠️ **Lab rules (RHCSA style)**
> - No exact commands are given — only the required end state.
> - The `validate.sh` script checks that the system is in the correct state.
> - Refer to `man useradd`, `man chmod`, `man setfacl`, etc. when in doubt.

---

## Exercise 1 — Create Users

Create the following users with the specified settings:

| User      | UID  | Shell               | Home            | Comment (GECOS)    |
|-----------|------|---------------------|-----------------|--------------------|
| `alice`   | 1500 | `/bin/bash`         | `/home/alice`   | `Alice Developer`  |
| `bob`     | 1501 | `/bin/bash`         | `/home/bob`     | *(not required)*   |
| `charlie` | 1502 | `/usr/sbin/nologin` | `/home/charlie` | *(not required)*   |

> 💡 Key command: `useradd`  
> Check the `-u`, `-m`, `-s`, and `-c` flags in the manual.

---

## Exercise 2 — Create Groups

Create the following groups with the specified GIDs:

| Group        | GID  |
|--------------|------|
| `developers` | 2000 |
| `auditors`   | 2001 |
| `sysops`     | 2002 |

> 💡 Key command: `groupadd`

---

## Exercise 3 — Group Membership

Configure group memberships as follows:

- **alice**: **primary** group → `developers` ; supplementary group → `auditors`
- **bob**: supplementary group → `developers`
- **charlie**: supplementary group → `auditors`

> 💡 Key commands: `usermod -g` (primary group), `usermod -aG` (supplementary groups)  
> Verify with: `id <user>`

---

## Exercise 4 — Passwords and Account Policies

Configure the following:

1. Set **alice**'s password to `Alice2024!`
2. Set **bob**'s password to `Bob2024!`
3. Set **bob**'s password maximum age to **90 days**
4. **Lock** **charlie**'s account (the user must not be able to authenticate)

> 💡 Key commands: `chpasswd`, `chage -M`, `usermod -L`  
> Check password policy with: `chage -l <user>`  
> Check account status with: `passwd -S <user>`

---

## Exercise 5 — Directory Structure

Create the following directory structure under `/srv/`:

```
/srv/
├── devzone/
│   └── projects/
├── auditlog/
└── shared/
```

> 💡 Key command: `mkdir -p`

---

## Exercise 6 — Permissions and Ownership (chmod / chown)

Set ownership and permissions as follows:

| Path                    | Owner   | Group        | Octal mode | Notes                        |
|-------------------------|---------|--------------|------------|------------------------------|
| `/srv/devzone/`         | `alice` | `developers` | `2770`     | SGID + rwx for owner/group   |
| `/srv/devzone/projects/`| `alice` | `developers` | `2770`     | SGID + rwx for owner/group   |
| `/srv/auditlog/`        | `root`  | `auditors`   | `750`      | Owner and group only         |
| `/srv/shared/`          | `root`  | `root`       | `1777`     | Sticky bit (like /tmp)       |

Additionally, create the file `/srv/devzone/readme.txt` with the following properties:

- **Content:** any text that includes the phrase `Dev Zone`
- **Owner:** `alice`, group: `developers`
- **Permissions:** `660`

> 💡 Key commands: `chown user:group path`, `chmod MODE path`  
> Verify with: `stat <path>` or `ls -la <path>`

---

## Exercise 7 — Access Control Lists (setfacl / getfacl)

ACLs allow granting additional permissions beyond the classic user/group/other model.

Configure the following ACLs:

1. Give user **charlie** read and execute permissions (`r-x`) on `/srv/devzone/`  
   *(without changing the directory's owner or group)*

2. Give user **bob** full permissions (`rwx`) on `/srv/auditlog/`  
   *(without changing the directory's owner or group)*

3. Set a **default ACL** on `/srv/devzone/projects/` so that the `auditors` group
   gets read and execute permissions (`r-x`) on all files and subdirectories
   created inside that directory in the future.

> 💡 Key commands:
> ```bash
> setfacl -m u:user:rwx /path          # ACL for a specific user
> setfacl -m g:group:rx /path          # ACL for a specific group
> setfacl -m d:g:group:rx /path        # Default ACL (inherited by new files)
> getfacl /path                        # Show current ACLs
> ```

---

## Exercise 8 — Special Permissions (SGID)

Create the file `/srv/devzone/backup.sh` with the following properties:

- **Minimum content:** must be a valid bash script (with shebang `#!/bin/bash`)
- **Owner:** `alice`, group: `developers`
- **Permissions:** `2750` — this activates the **SGID bit**
  - Owner (`alice`): `rwx`
  - Group (`developers`): `r-x`
  - Others: none

> 💡 The SGID bit on an **executable file** causes it to run with the permissions
> of the owning group.  
> Commands: `chmod 2750 file` or `chmod g+s file`  
> Verify with: `ls -la` (shows as `rwxr-s---`)

---

## Quick Command Reference

```bash
# Users
useradd -u UID -m -s SHELL -c "COMMENT" USER
usermod -g PRIMARY_GROUP USER
usermod -aG SUPPLEMENTARY_GROUP USER
usermod -L USER                           # lock account
passwd USER                               # change password interactively
echo "USER:PASSWORD" | chpasswd           # change password non-interactively
chage -M DAYS USER                        # set max password age

# Groups
groupadd -g GID GROUP

# Permissions
chmod MODE PATH                           # e.g.: chmod 2770 /srv/devzone
chown USER:GROUP PATH                     # change owner and group
chown -R USER:GROUP PATH                  # recursive

# ACLs
setfacl -m u:USER:PERMS PATH             # user ACL
setfacl -m g:GROUP:PERMS PATH            # group ACL
setfacl -m d:g:GROUP:PERMS PATH          # default ACL (inherited)
setfacl -x u:USER PATH                   # remove user ACL
getfacl PATH                             # show ACLs

# Inspection
id USER                                  # show user's groups
stat PATH                                # detailed permissions
ls -la PATH                              # listing with permissions
getent passwd USER                       # entry in /etc/passwd
getent group GROUP                       # entry in /etc/group
chage -l USER                            # password policy
passwd -S USER                           # account status
```

---

## Validation

When you think you've completed all exercises, run:

```bash
bash /lab/validate.sh
```

The script checks each requirement and displays a summary with passed and failed
checks. You can also validate a single exercise:

```bash
bash /lab/validate.sh --exercise 3
```

**Goal: 53/53 points.**

---

*Lab designed for the Blue Team Mentorship Program · Globant · 2026*
