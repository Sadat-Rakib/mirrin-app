# Mirrin shell integration for bash.
#
# Sourced from a generated --rcfile after the user's ~/.bashrc. Emits OSC 133
# semantic prompt markers carrying Mirrin's per-run token, plus the cwd via
# OSC 7 and metadata via OSC 7502.

[[ $- == *i* ]] || return 0
[[ -n $MIRRIN_SHELL_INTEGRATION ]] && return 0
export MIRRIN_SHELL_INTEGRATION=1

# Keep the token in a shell variable and remove it from the environment so
# child processes (agents, TUIs) cannot stamp valid markers.
__MIRRIN_TOKEN=$MIRRIN_SHELL_TOKEN
unset MIRRIN_SHELL_TOKEN

__mirrin_osc() {
  printf '\033]%s\007' "$1"
}

# Runs first in PROMPT_COMMAND, before any user prompt hook, so it can see the
# real exit status. The in-prompt flag suppresses C while prompt hooks run.
__mirrin_prompt_start() {
  __MIRRIN_LAST_STATUS=$?
  __MIRRIN_IN_PROMPT=1
}

# Runs last in PROMPT_COMMAND, immediately before the prompt is drawn.
__mirrin_precmd() {
  local ret=$__MIRRIN_LAST_STATUS
  __MIRRIN_IN_COMMAND=
  __MIRRIN_IN_PROMPT=
  __MIRRIN_LAST_STATUS=
  __mirrin_osc "133;D;${ret};MIRRIN=${__MIRRIN_TOKEN}"
  __mirrin_osc "7;file://${HOSTNAME}${PWD}"
  __mirrin_osc "7502;host=${HOSTNAME}"
  return $ret
}

# The DEBUG trap is bash's closest equivalent of zsh's preexec.
__mirrin_preexec() {
  [[ -n $__MIRRIN_IN_PROMPT ]] && return
  [[ $BASH_COMMAND == __mirrin_* ]] && return
  [[ -n $__MIRRIN_IN_COMMAND ]] && return
  __MIRRIN_IN_COMMAND=1
  __mirrin_osc "133;C;MIRRIN=${__MIRRIN_TOKEN}"
}

# A starts the prompt, B ends it. \[...\] keeps both zero-width.
PS1="\[\e]133;A;MIRRIN=${__MIRRIN_TOKEN}\a\]${PS1}\[\e]133;B;MIRRIN=${__MIRRIN_TOKEN}\a\]"

# Bracket the user's prompt commands so their DEBUG traps do not look like a
# command being executed.
if [[ ";${PROMPT_COMMAND};" != *";__mirrin_prompt_start;"* ]]; then
  PROMPT_COMMAND="__mirrin_prompt_start;${PROMPT_COMMAND:+${PROMPT_COMMAND};}__mirrin_precmd"
fi

# An existing DEBUG trap is replaced; users who need theirs should disable
# integration with MIRRIN_NO_SHELL_INTEGRATION=1.
trap '__mirrin_preexec' DEBUG
