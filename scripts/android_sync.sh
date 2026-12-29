#!/usr/bin/env bash
# Android (Termux) Git Sparse-Checkout Sync Script
# Syncs ONLY `rtl/` and `Learning/` via SSH Key.

set -euo pipefail

# ==================== Configuration ====================
REPO_URL="git@github.com:yrtxc1986/Verilog-playground.git"
BRANCH="main"
TARGET_DIR="$HOME/storage/shared/Verilog-playground"
# IMPORTANT: Keep SSH key inside Termux $HOME/.ssh (NOT /sdcard) so chmod 600 works.
SSH_KEY="$HOME/.ssh/id_ed25519"
GIT_USER_NAME="wilson wong"
GIT_USER_EMAIL="keso.haneyou@gmail.com"
# =======================================================

log()  { printf '[sync] %s\n' "$*"; }
warn() { printf '[warn] %s\n' "$*" >&2; }
err()  { printf '[error] %s\n' "$*" >&2; exit 1; }

usage() {
    cat <<EOF
Usage: $(basename "$0") [command] [commit_message]

Commands:
  setup              Install check, generate SSH key (if needed), and test GitHub SSH
  sync [message]     Two-way sync: commit local changes in rtl/ & Learning/, pull --rebase, push (default)
  pull               Pull latest rtl/ & Learning/ from GitHub (keeps uncommitted edits via autostash)
  push [message]     Commit local changes in rtl/ & Learning/ and push to GitHub
  status             Show Git status of the synced repository
  help               Show this help message

Current target directory: $TARGET_DIR
EOF
}

check_deps() {
    local missing=()
    command -v git >/dev/null 2>&1 || missing+=("git")
    command -v ssh >/dev/null 2>&1 || missing+=("openssh")
    if [ "${#missing[@]}" -gt 0 ]; then
        err "Missing packages: ${missing[*]}. In Termux, run: pkg update && pkg install -y ${missing[*]}"
    fi
}

setup_ssh_env() {
    [ -f "$SSH_KEY" ] || err "SSH key not found at '$SSH_KEY'. Run: $0 setup"
    chmod 600 "$SSH_KEY" 2>/dev/null || warn "Could not chmod 600 '$SSH_KEY' (keep SSH keys inside Termux \$HOME/.ssh, not /sdcard)."
    export GIT_SSH_COMMAND="ssh -i \"$SSH_KEY\" -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new"
}

cmd_setup() {
    check_deps
    mkdir -p "$(dirname "$SSH_KEY")"
    chmod 700 "$(dirname "$SSH_KEY")" 2>/dev/null || true

    if [ ! -f "$SSH_KEY" ]; then
        log "Generating new Ed25519 SSH key at $SSH_KEY ..."
        ssh-keygen -t ed25519 -C "${GIT_USER_EMAIL}-android" -f "$SSH_KEY"
    else
        log "SSH key already exists: $SSH_KEY"
    fi

    chmod 600 "$SSH_KEY" 2>/dev/null || true

    printf '\n================ Public Key (copy to GitHub) ================\n'
    cat "${SSH_KEY}.pub"
    printf '=============================================================\n\n'
    log "Add the key above at: https://github.com/settings/ssh/new"
    log "Testing SSH connection to GitHub..."

    local output status=0
    output="$(ssh -i "$SSH_KEY" -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new -T git@github.com 2>&1)" || status=$?
    printf '%s\n' "$output"
    # GitHub returns exit code 1 on successful authentication (no shell access)
    if [ "$status" -eq 1 ] && printf '%s' "$output" | grep -qi "successfully authenticated"; then
        log "GitHub SSH authentication succeeded! You can now run: $0 sync"
    else
        warn "GitHub SSH not authenticated yet. Add the public key above to GitHub, then re-run: $0 setup"
        return 1
    fi
}

ensure_safe_directory() {
    # Useful when TARGET_DIR is on Android shared storage (/sdcard / ~/storage/shared)
    if [ -d "$TARGET_DIR" ]; then
        local abs_dir
        abs_dir="$(cd "$TARGET_DIR" && pwd)"
        if ! git config --global --get-all safe.directory 2>/dev/null | grep -Fxq "$abs_dir"; then
            git config --global --add safe.directory "$abs_dir" 2>/dev/null || true
        fi
    fi
}

configure_repo() {
    git -C "$TARGET_DIR" config core.fileMode false
    git -C "$TARGET_DIR" config user.name "$GIT_USER_NAME"
    git -C "$TARGET_DIR" config user.email "$GIT_USER_EMAIL"
    git -C "$TARGET_DIR" remote set-url origin "$REPO_URL"

    local expected=$'/rtl/\n/Learning/'
    if [ "$(git -C "$TARGET_DIR" sparse-checkout list 2>/dev/null || true)" != "$expected" ]; then
        git -C "$TARGET_DIR" sparse-checkout init --no-cone
        git -C "$TARGET_DIR" sparse-checkout set '/rtl/' '/Learning/'
    fi
}

init_repo() {
    if [ -d "$TARGET_DIR/.git" ]; then
        ensure_safe_directory
        configure_repo
        return 0
    fi

    if [[ "$TARGET_DIR" == "$HOME/storage/shared"* ]] && [ ! -d "$HOME/storage/shared" ]; then
        err "Android shared storage not initialized ('$HOME/storage/shared' not found). Run 'termux-setup-storage' first."
    fi

    if [ -e "$TARGET_DIR" ] && [ -n "$(ls -A "$TARGET_DIR" 2>/dev/null)" ]; then
        err "Target directory '$TARGET_DIR' exists and is not empty (and not a git repo)."
    fi

    log "Cloning only rtl/ and Learning/ into $TARGET_DIR ..."
    mkdir -p "$(dirname "$TARGET_DIR")"
    git clone --filter=blob:none --no-checkout --branch "$BRANCH" "$REPO_URL" "$TARGET_DIR"
    ensure_safe_directory
    configure_repo
    git -C "$TARGET_DIR" checkout "$BRANCH"
    log "Initialized sparse checkout (only rtl/ and Learning/)."
}

commit_local_changes() {
    local msg="${1:-Android sync $(date '+%Y-%m-%d %H:%M')}"
    git -C "$TARGET_DIR" add -A -- rtl Learning
    if ! git -C "$TARGET_DIR" diff --cached --quiet; then
        log "Committing local changes in rtl/ and Learning/ ..."
        git -C "$TARGET_DIR" commit -m "$msg"
    else
        log "No local changes in rtl/ or Learning/."
    fi
}

cmd_pull() {
    check_deps
    setup_ssh_env
    init_repo
    log "Pulling latest rtl/ and Learning/ from origin/$BRANCH ..."
    git -C "$TARGET_DIR" pull --rebase --autostash origin "$BRANCH"
    log "Pull complete."
}

cmd_push() {
    local msg="${1:-}"
    check_deps
    setup_ssh_env
    init_repo
    commit_local_changes "$msg"
    log "Rebasing onto origin/$BRANCH ..."
    git -C "$TARGET_DIR" pull --rebase origin "$BRANCH"
    log "Pushing to origin/$BRANCH ..."
    git -C "$TARGET_DIR" push origin "$BRANCH"
    log "Push complete."
}

cmd_sync() {
    local msg="${1:-}"
    check_deps
    setup_ssh_env
    init_repo
    commit_local_changes "$msg"

    log "Fetching and rebasing onto origin/$BRANCH ..."
    if ! git -C "$TARGET_DIR" pull --rebase origin "$BRANCH"; then
        err "Rebase conflict detected in '$TARGET_DIR'. Resolve conflicts and run 'git rebase --continue', or cancel with 'git rebase --abort'."
    fi

    local ahead
    ahead="$(git -C "$TARGET_DIR" rev-list --count "origin/${BRANCH}..HEAD" 2>/dev/null || echo 0)"
    if [ "$ahead" -gt 0 ]; then
        log "Pushing $ahead commit(s) to origin/$BRANCH ..."
        git -C "$TARGET_DIR" push origin "$BRANCH"
    else
        log "Already up to date with origin/$BRANCH."
    fi
    log "Sync complete."
}

cmd_status() {
    check_deps
    [ -d "$TARGET_DIR/.git" ] || err "Repo not initialized at '$TARGET_DIR'. Run: $0 sync"
    ensure_safe_directory
    log "Repository: $TARGET_DIR"
    git -C "$TARGET_DIR" status -sb
    log "Sparse-checkout patterns:"
    git -C "$TARGET_DIR" sparse-checkout list
}

main() {
    local cmd="${1:-sync}"
    shift || true
    case "$cmd" in
        setup)  cmd_setup ;;
        sync)   cmd_sync "${1:-}" ;;
        pull)   cmd_pull ;;
        push)   cmd_push "${1:-}" ;;
        status) cmd_status ;;
        -h|--help|help) usage ;;
        *) err "Unknown command: $cmd (run '$0 help' for usage)" ;;
    esac
}

main "$@"
