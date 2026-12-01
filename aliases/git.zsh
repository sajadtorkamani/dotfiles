alias gs="git status"
alias gd="git diff"
alias gdc="git diff --cached"
alias ga="git add"
alias gc="git commit"
alias gcb="git checkout -b"
alias gch="git checkout"
alias gcp="git cherry-pick"
alias gl='git log --pretty=format:"%C(yellow)%h %C(white)%s %C(blue)%ad %C(green)(%an)" --date=relative'
alias gl1='git log --pretty=format:"%C(yellow)%h %C(white)%s %C(blue)%ad %C(green)(%an)" --date=relative'
alias glast="git show"
alias gfo="git fetch origin"
alias gst="git stash -u"
alias gstap="git stash apply"
alias gsl="git stash list"
alias gr="git remote -v"
alias gu="git reset HEAD"
alias gp="git push origin HEAD"
alias gf="git push origin HEAD --force"
alias gpu="git pull"
alias gwip="git add . && git commit -m 'wip' && git push origin HEAD"
alias gcwip="ga . && gc --amend -m 'wip' && gp --force"
alias gref="git add . && git commit -m 'Refactor' && git push origin HEAD"
alias gsty="git add . && git commit -m 'Style' && git push origin HEAD"
alias numcommits="git rev-list HEAD --count"
alias gbranch="git symbolic-ref --short HEAD"
alias gut="git ls-files -o -z --exclude-standard | xargs -0"
alias gupstream='git branch --set-upstream-to=origin/git symbolic-ref --short HEAD`'
alias gbranches='git for-each-ref --sort=-committerdate refs/heads/ --format="%(committerdate:iso8601) %(refname:short)" | head'
alias gbranchesall='git for-each-ref --sort=-committerdate refs/heads/ --format="%(committerdate:iso8601) %(refname:short)"'
alias glastcommit
alias delete-other-branches="git branch | grep -v '^\*' | xargs git branch -d"
alias force-delete-other-branches="git branch | grep -v '^\*' | xargs git branch -D"
# The main worktree is always listed first, so skip it and remove the rest
alias remove-all-worktrees="git worktree list --porcelain | grep '^worktree ' | tail -n +2 | cut -d' ' -f2- | xargs -I{} git worktree remove {}; git worktree prune"
alias force-remove-all-worktrees="git worktree list --porcelain | grep '^worktree ' | tail -n +2 | cut -d' ' -f2- | xargs -I{} git worktree remove --force {}; git worktree prune"

# Force delete a branch, first force removing any worktree that has it checked out
function delete-branch() {
  if [[ -z "$1" ]]; then
    echo "Usage: delete-branch <branch>"
    return 1
  fi

  local branchName="$1"
  local worktreePath
  worktreePath=$(git worktree list --porcelain | awk -v ref="branch refs/heads/$branchName" '
    /^worktree / { path = substr($0, 10) }
    $0 == ref { print path }
  ')

  if [[ -n "$worktreePath" ]]; then
    git worktree remove --force "$worktreePath" || return 1
    echo "Removed worktree $worktreePath"
  fi

  git branch -D "$branchName"
}

function gbackup() {
  backupBranch="backup/$(gbranch)--$(isodate)"
  git checkout -b $backupBranch
}

# GitHub CLI aliases
function gview() {
  gh browse -b $(gbranch)
}

function glastcommit() {
  last_commit=$(git log --pretty=format:"%s" --date=relative -n 1 | head -n 1)

  echo "$last_commit" | pbcopy

  echo "Last commit was: $last_commit (Copied to clipboard)"
}


alias gcreate=" gh repo create --private --source ."

# Claude Code
alias cap="claude '/commit-and-push'"
alias hd="hunk diff --watch"
