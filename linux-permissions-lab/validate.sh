#!/bin/bash
# =============================================================================
# validate.sh — Validation script for the Linux Lab
# Users, Groups and Permissions
#
# Usage:  bash /lab/validate.sh
#         bash /lab/validate.sh --exercise 3     (single exercise only)
# =============================================================================

set -euo pipefail

# ── Colors ───────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[1;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
DIM='\033[2m'
NC='\033[0m'

# ── Counters ─────────────────────────────────────────────────────────────────
PASS=0
FAIL=0
declare -A EX_PASS
declare -A EX_FAIL

# ── Optional filter (--exercise N) ───────────────────────────────────────────
FILTER=""
if [[ "${1:-}" == "--exercise" && -n "${2:-}" ]]; then
    FILTER="$2"
fi

# ── Helpers ───────────────────────────────────────────────────────────────────
current_section=""

section() {
    local num="$1"
    local title="$2"
    [[ -n "$FILTER" && "$FILTER" != "$num" ]] && return 0
    current_section="$num"
    EX_PASS[$num]=0
    EX_FAIL[$num]=0
    echo -e "\n${BLUE}${BOLD}┌─────────────────────────────────────────────────────┐${NC}"
    echo -e "${BLUE}${BOLD}│  Exercise ${num}: ${title}${NC}"
    echo -e "${BLUE}${BOLD}└─────────────────────────────────────────────────────┘${NC}"
}

pass() {
    local msg="$1"
    [[ -n "$FILTER" && "$FILTER" != "$current_section" ]] && return 0
    echo -e "  ${GREEN}✔${NC}  $msg"
    PASS=$((PASS + 1))
    EX_PASS[$current_section]=$(( ${EX_PASS[$current_section]:-0} + 1 ))
}

fail() {
    local msg="$1"
    local hint="${2:-}"
    [[ -n "$FILTER" && "$FILTER" != "$current_section" ]] && return 0
    echo -e "  ${RED}✘${NC}  $msg"
    [[ -n "$hint" ]] && echo -e "     ${DIM}↳ ${hint}${NC}"
    FAIL=$((FAIL + 1))
    EX_FAIL[$current_section]=$(( ${EX_FAIL[$current_section]:-0} + 1 ))
}

# ── Check functions ───────────────────────────────────────────────────────────

check_user_exists() {
    id "$1" &>/dev/null
}

check_uid() {
    [[ "$(id -u "$1" 2>/dev/null)" == "$2" ]]
}

check_home() {
    [[ "$(getent passwd "$1" 2>/dev/null | cut -d: -f6)" == "$2" ]]
}

check_shell() {
    local actual
    actual=$(getent passwd "$1" 2>/dev/null | cut -d: -f7)
    # /sbin → /usr/sbin are equivalent on Debian bookworm
    actual="${actual/\/sbin\//\/usr\/sbin\/}"
    local expected="${2/\/sbin\//\/usr\/sbin\/}"
    [[ "$actual" == "$expected" ]]
}

check_gecos() {
    [[ "$(getent passwd "$1" 2>/dev/null | cut -d: -f5)" == "$2" ]]
}

check_group_exists() {
    getent group "$1" &>/dev/null
}

check_gid() {
    [[ "$(getent group "$1" 2>/dev/null | cut -d: -f3)" == "$2" ]]
}

check_primary_group() {
    [[ "$(id -gn "$1" 2>/dev/null)" == "$2" ]]
}

check_in_group() {
    id "$1" 2>/dev/null | grep -qw "($2)"
}

check_perm() {
    [[ "$(stat -c "%a" "$1" 2>/dev/null)" == "$2" ]]
}

check_owner() {
    [[ "$(stat -c "%U" "$1" 2>/dev/null)" == "$2" ]]
}

check_group_owner() {
    [[ "$(stat -c "%G" "$1" 2>/dev/null)" == "$2" ]]
}

check_acl_user() {
    getfacl "$1" 2>/dev/null | grep -q "^user:${2}:${3}"
}

check_acl_group() {
    getfacl "$1" 2>/dev/null | grep -q "^group:${2}:${3}"
}

check_default_acl_group() {
    # Accept r-x or r-- as minimum read permissions
    getfacl "$1" 2>/dev/null | grep -q "^default:group:${2}:r"
}

check_sgid() {
    local perm
    perm=$(stat -c "%a" "$1" 2>/dev/null)
    # SGID is set when the octal mode starts with 2 (e.g. 2750, 2770)
    [[ "$perm" =~ ^2 ]]
}

check_password_set() {
    local hash
    hash=$(getent shadow "$1" 2>/dev/null | cut -d: -f2)
    # Valid hash: not empty, not !, not *, not !!
    [[ -n "$hash" && "$hash" != "!" && "$hash" != "*" && "$hash" != "!!" && "${hash:0:1}" != "!" ]]
}

check_account_locked() {
    local hash
    hash=$(getent shadow "$1" 2>/dev/null | cut -d: -f2)
    # Locked account: hash starts with !
    [[ "${hash:0:1}" == "!" ]]
}

check_max_days() {
    local actual
    actual=$(getent shadow "$1" 2>/dev/null | cut -d: -f5)
    [[ "$actual" == "$2" ]]
}

# =============================================================================
# EXERCISE 1 — Create Users
# =============================================================================
section "1" "Create Users"

# alice
check_user_exists alice \
    && pass "User 'alice' exists" \
    || fail "User 'alice' does not exist" "useradd -u 1500 -m -s /bin/bash -c 'Alice Developer' alice"

check_uid alice 1500 \
    && pass "alice has UID 1500" \
    || fail "alice does not have UID 1500 (current: $(id -u alice 2>/dev/null || echo 'user not found'))" \
       "useradd -u 1500 ..."

check_home alice /home/alice \
    && pass "alice has home /home/alice" \
    || fail "alice does not have home /home/alice (current: $(getent passwd alice 2>/dev/null | cut -d: -f6 || echo '-'))"

check_shell alice /bin/bash \
    && pass "alice has shell /bin/bash" \
    || fail "alice does not have shell /bin/bash (current: $(getent passwd alice 2>/dev/null | cut -d: -f7 || echo '-'))"

check_gecos alice "Alice Developer" \
    && pass "alice has GECOS 'Alice Developer'" \
    || fail "alice does not have GECOS 'Alice Developer' (current: '$(getent passwd alice 2>/dev/null | cut -d: -f5 || echo '-')')" \
       "useradd -c 'Alice Developer' ...  or  usermod -c 'Alice Developer' alice"

# bob
check_user_exists bob \
    && pass "User 'bob' exists" \
    || fail "User 'bob' does not exist" "useradd -u 1501 -m -s /bin/bash bob"

check_uid bob 1501 \
    && pass "bob has UID 1501" \
    || fail "bob does not have UID 1501 (current: $(id -u bob 2>/dev/null || echo 'user not found'))"

check_home bob /home/bob \
    && pass "bob has home /home/bob" \
    || fail "bob does not have home /home/bob (current: $(getent passwd bob 2>/dev/null | cut -d: -f6 || echo '-'))"

# charlie
check_user_exists charlie \
    && pass "User 'charlie' exists" \
    || fail "User 'charlie' does not exist" "useradd -u 1502 -m -s /usr/sbin/nologin charlie"

check_uid charlie 1502 \
    && pass "charlie has UID 1502" \
    || fail "charlie does not have UID 1502 (current: $(id -u charlie 2>/dev/null || echo 'user not found'))"

check_home charlie /home/charlie \
    && pass "charlie has home /home/charlie" \
    || fail "charlie does not have home /home/charlie (current: $(getent passwd charlie 2>/dev/null | cut -d: -f6 || echo '-'))"

check_shell charlie /usr/sbin/nologin \
    && pass "charlie has shell /usr/sbin/nologin" \
    || fail "charlie does not have shell nologin (current: $(getent passwd charlie 2>/dev/null | cut -d: -f7 || echo '-'))" \
       "usermod -s /usr/sbin/nologin charlie"

# =============================================================================
# EXERCISE 2 — Create Groups
# =============================================================================
section "2" "Create Groups"

check_group_exists developers \
    && pass "Group 'developers' exists" \
    || fail "Group 'developers' does not exist" "groupadd -g 2000 developers"

check_gid developers 2000 \
    && pass "developers has GID 2000" \
    || fail "developers does not have GID 2000 (current: $(getent group developers 2>/dev/null | cut -d: -f3 || echo '-'))"

check_group_exists auditors \
    && pass "Group 'auditors' exists" \
    || fail "Group 'auditors' does not exist" "groupadd -g 2001 auditors"

check_gid auditors 2001 \
    && pass "auditors has GID 2001" \
    || fail "auditors does not have GID 2001 (current: $(getent group auditors 2>/dev/null | cut -d: -f3 || echo '-'))"

check_group_exists sysops \
    && pass "Group 'sysops' exists" \
    || fail "Group 'sysops' does not exist" "groupadd -g 2002 sysops"

check_gid sysops 2002 \
    && pass "sysops has GID 2002" \
    || fail "sysops does not have GID 2002 (current: $(getent group sysops 2>/dev/null | cut -d: -f3 || echo '-'))"

# =============================================================================
# EXERCISE 3 — Group Membership
# =============================================================================
section "3" "Group Membership"

check_primary_group alice developers \
    && pass "alice has primary group 'developers'" \
    || fail "alice does not have primary group 'developers' (current: $(id -gn alice 2>/dev/null || echo '-'))" \
       "usermod -g developers alice"

check_in_group alice auditors \
    && pass "alice is in supplementary group 'auditors'" \
    || fail "alice is not in group 'auditors'" "usermod -aG auditors alice"

check_in_group bob developers \
    && pass "bob is in group 'developers'" \
    || fail "bob is not in group 'developers'" "usermod -aG developers bob"

check_in_group charlie auditors \
    && pass "charlie is in group 'auditors'" \
    || fail "charlie is not in group 'auditors'" "usermod -aG auditors charlie"

# =============================================================================
# EXERCISE 4 — Passwords and Account Policies
# =============================================================================
section "4" "Passwords and Account Policies"

check_password_set alice \
    && pass "alice has a password set" \
    || fail "alice does NOT have a password set" "echo 'alice:Alice2024!' | chpasswd"

check_password_set bob \
    && pass "bob has a password set" \
    || fail "bob does NOT have a password set" "echo 'bob:Bob2024!' | chpasswd"

check_max_days bob 90 \
    && pass "bob has a maximum password age of 90 days" \
    || fail "bob does not have a 90-day max password age (current shadow field: $(getent shadow bob 2>/dev/null | cut -d: -f5 || echo '-'))" \
       "chage -M 90 bob"

check_account_locked charlie \
    && pass "charlie's account is locked" \
    || fail "charlie's account is NOT locked" "usermod -L charlie"

# =============================================================================
# EXERCISE 5 — Directory Structure
# =============================================================================
section "5" "Directory Structure"

[[ -d /srv/devzone ]] \
    && pass "Directory /srv/devzone exists" \
    || fail "Directory /srv/devzone does not exist" "mkdir -p /srv/devzone"

[[ -d /srv/devzone/projects ]] \
    && pass "Directory /srv/devzone/projects exists" \
    || fail "Directory /srv/devzone/projects does not exist" "mkdir -p /srv/devzone/projects"

[[ -d /srv/auditlog ]] \
    && pass "Directory /srv/auditlog exists" \
    || fail "Directory /srv/auditlog does not exist" "mkdir -p /srv/auditlog"

[[ -d /srv/shared ]] \
    && pass "Directory /srv/shared exists" \
    || fail "Directory /srv/shared does not exist" "mkdir -p /srv/shared"

# =============================================================================
# EXERCISE 6 — Permissions and Ownership (chmod / chown)
# =============================================================================
section "6" "Permissions and Ownership (chmod / chown)"

# /srv/devzone
check_perm /srv/devzone 2770 \
    && pass "/srv/devzone has permissions 2770 (SGID + rwxrwx---)" \
    || fail "/srv/devzone does not have permissions 2770 (current: $(stat -c '%a' /srv/devzone 2>/dev/null || echo 'not found'))" \
       "chmod 2770 /srv/devzone"

check_owner /srv/devzone alice \
    && pass "/srv/devzone owner is 'alice'" \
    || fail "/srv/devzone owner is not 'alice' (current: $(stat -c '%U' /srv/devzone 2>/dev/null || echo '-'))" \
       "chown alice:developers /srv/devzone"

check_group_owner /srv/devzone developers \
    && pass "/srv/devzone group is 'developers'" \
    || fail "/srv/devzone group is not 'developers' (current: $(stat -c '%G' /srv/devzone 2>/dev/null || echo '-'))" \
       "chown alice:developers /srv/devzone"

# /srv/devzone/projects
check_perm /srv/devzone/projects 2770 \
    && pass "/srv/devzone/projects has permissions 2770" \
    || fail "/srv/devzone/projects does not have permissions 2770 (current: $(stat -c '%a' /srv/devzone/projects 2>/dev/null || echo 'not found'))" \
       "chmod 2770 /srv/devzone/projects"

check_owner /srv/devzone/projects alice \
    && pass "/srv/devzone/projects owner is 'alice'" \
    || fail "/srv/devzone/projects owner is not 'alice'" "chown alice:developers /srv/devzone/projects"

check_group_owner /srv/devzone/projects developers \
    && pass "/srv/devzone/projects group is 'developers'" \
    || fail "/srv/devzone/projects group is not 'developers'" "chown alice:developers /srv/devzone/projects"

# /srv/auditlog
check_perm /srv/auditlog 750 \
    && pass "/srv/auditlog has permissions 750 (rwxr-x---)" \
    || fail "/srv/auditlog does not have permissions 750 (current: $(stat -c '%a' /srv/auditlog 2>/dev/null || echo 'not found'))" \
       "chmod 750 /srv/auditlog"

check_owner /srv/auditlog root \
    && pass "/srv/auditlog owner is 'root'" \
    || fail "/srv/auditlog owner is not 'root' (current: $(stat -c '%U' /srv/auditlog 2>/dev/null || echo '-'))"

check_group_owner /srv/auditlog auditors \
    && pass "/srv/auditlog group is 'auditors'" \
    || fail "/srv/auditlog group is not 'auditors' (current: $(stat -c '%G' /srv/auditlog 2>/dev/null || echo '-'))" \
       "chown root:auditors /srv/auditlog"

# /srv/shared
check_perm /srv/shared 1777 \
    && pass "/srv/shared has permissions 1777 (sticky bit + rwxrwxrwx)" \
    || fail "/srv/shared does not have permissions 1777 (current: $(stat -c '%a' /srv/shared 2>/dev/null || echo 'not found'))" \
       "chmod 1777 /srv/shared"

# /srv/devzone/readme.txt
[[ -f /srv/devzone/readme.txt ]] \
    && pass "File /srv/devzone/readme.txt exists" \
    || fail "File /srv/devzone/readme.txt does not exist" "echo 'Dev Zone - Restricted Access' > /srv/devzone/readme.txt"

grep -qi "dev zone" /srv/devzone/readme.txt 2>/dev/null \
    && pass "readme.txt contains the phrase 'Dev Zone'" \
    || fail "readme.txt does not contain the phrase 'Dev Zone'" "echo 'Dev Zone' >> /srv/devzone/readme.txt"

check_perm /srv/devzone/readme.txt 660 \
    && pass "readme.txt has permissions 660 (rw-rw----)" \
    || fail "readme.txt does not have permissions 660 (current: $(stat -c '%a' /srv/devzone/readme.txt 2>/dev/null || echo 'not found'))" \
       "chmod 660 /srv/devzone/readme.txt"

check_owner /srv/devzone/readme.txt alice \
    && pass "readme.txt owner is 'alice'" \
    || fail "readme.txt owner is not 'alice' (current: $(stat -c '%U' /srv/devzone/readme.txt 2>/dev/null || echo '-'))" \
       "chown alice:developers /srv/devzone/readme.txt"

check_group_owner /srv/devzone/readme.txt developers \
    && pass "readme.txt group is 'developers'" \
    || fail "readme.txt group is not 'developers' (current: $(stat -c '%G' /srv/devzone/readme.txt 2>/dev/null || echo '-'))" \
       "chown alice:developers /srv/devzone/readme.txt"

# =============================================================================
# EXERCISE 7 — ACLs (setfacl / getfacl)
# =============================================================================
section "7" "ACLs (setfacl / getfacl)"

check_acl_user /srv/devzone charlie "r-x" \
    && pass "charlie has ACL 'r-x' on /srv/devzone" \
    || fail "charlie does NOT have ACL 'r-x' on /srv/devzone" \
       "setfacl -m u:charlie:r-x /srv/devzone"

check_acl_user /srv/auditlog bob "rwx" \
    && pass "bob has ACL 'rwx' on /srv/auditlog" \
    || fail "bob does NOT have ACL 'rwx' on /srv/auditlog" \
       "setfacl -m u:bob:rwx /srv/auditlog"

check_default_acl_group /srv/devzone/projects "auditors" \
    && pass "/srv/devzone/projects has default ACL for group 'auditors' (r*)" \
    || fail "/srv/devzone/projects does NOT have a default ACL for group 'auditors'" \
       "setfacl -m d:g:auditors:r-x /srv/devzone/projects"

# =============================================================================
# EXERCISE 8 — Special Permissions (SGID)
# =============================================================================
section "8" "Special Permissions (SGID)"

[[ -f /srv/devzone/backup.sh ]] \
    && pass "File /srv/devzone/backup.sh exists" \
    || fail "File /srv/devzone/backup.sh does not exist" \
       "printf '#!/bin/bash\necho Backup started\n' > /srv/devzone/backup.sh"

grep -q "^#!/bin/bash" /srv/devzone/backup.sh 2>/dev/null \
    && pass "backup.sh is a valid bash script (has shebang)" \
    || fail "backup.sh does not have a #!/bin/bash shebang on the first line"

check_sgid /srv/devzone/backup.sh \
    && pass "backup.sh has the SGID bit set" \
    || fail "backup.sh does NOT have the SGID bit set (current: $(stat -c '%a' /srv/devzone/backup.sh 2>/dev/null || echo 'not found'))" \
       "chmod 2750 /srv/devzone/backup.sh   (or: chmod g+s /srv/devzone/backup.sh)"

check_perm /srv/devzone/backup.sh 2750 \
    && pass "backup.sh has exact permissions 2750 (rwxr-s---)" \
    || fail "backup.sh does not have permissions 2750 (current: $(stat -c '%a' /srv/devzone/backup.sh 2>/dev/null || echo 'not found'))" \
       "chmod 2750 /srv/devzone/backup.sh"

check_owner /srv/devzone/backup.sh alice \
    && pass "backup.sh owner is 'alice'" \
    || fail "backup.sh owner is not 'alice' (current: $(stat -c '%U' /srv/devzone/backup.sh 2>/dev/null || echo '-'))" \
       "chown alice:developers /srv/devzone/backup.sh"

check_group_owner /srv/devzone/backup.sh developers \
    && pass "backup.sh group is 'developers'" \
    || fail "backup.sh group is not 'developers' (current: $(stat -c '%G' /srv/devzone/backup.sh 2>/dev/null || echo '-'))" \
       "chown alice:developers /srv/devzone/backup.sh"

# =============================================================================
# FINAL SUMMARY
# =============================================================================
TOTAL=$((PASS + FAIL))

echo ""
echo -e "${BOLD}╔═══════════════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}║                    FINAL RESULTS                     ║${NC}"
echo -e "${BOLD}╠═══════════════════════════════════════════════════════╣${NC}"
printf "${BOLD}║  %-52s  ║${NC}\n" "Checks passed : ${PASS} / ${TOTAL}"
printf "${BOLD}║  %-52s  ║${NC}\n" "Checks failed : ${FAIL}"

# Per-exercise breakdown (only when no filter is active)
if [[ -z "$FILTER" ]]; then
    echo -e "${BOLD}╠═══════════════════════════════════════════════════════╣${NC}"
    echo -e "${BOLD}║  Breakdown by exercise:                               ║${NC}"
    for ex in 1 2 3 4 5 6 7 8; do
        local_pass=${EX_PASS[$ex]:-0}
        local_fail=${EX_FAIL[$ex]:-0}
        local_total=$((local_pass + local_fail))
        if [[ $local_fail -eq 0 ]]; then
            status="${GREEN}✔${NC}"
        else
            status="${RED}✘${NC}"
        fi
        printf "${BOLD}║  ${NC}  Exercise %-2s: %s  %-3s / %-3s checks           ${BOLD}      ║${NC}\n" \
            "$ex" "$status" "$local_pass" "$local_total"
    done
fi

echo -e "${BOLD}╠═══════════════════════════════════════════════════════╣${NC}"

if [[ $FAIL -eq 0 ]]; then
    echo -e "${BOLD}║  ${GREEN}Lab completed successfully! Great work! 🎉${NC}${BOLD}         ║${NC}"
elif [[ $PASS -ge $((TOTAL * 80 / 100)) ]]; then
    echo -e "${BOLD}║  ${YELLOW}Almost there! ${FAIL} check(s) still need attention.${NC}${BOLD}  ║${NC}"
else
    echo -e "${BOLD}║  ${RED}Keep going — ${FAIL} check(s) still failing.${NC}${BOLD}          ║${NC}"
fi

echo -e "${BOLD}╚═══════════════════════════════════════════════════════╝${NC}"
echo ""

[[ -n "$FILTER" ]] && echo -e "${DIM}Tip: run without --exercise to see the full breakdown${NC}\n"

exit $FAIL
