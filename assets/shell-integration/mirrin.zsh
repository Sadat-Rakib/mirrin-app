# Mirrin shell integration for zsh.
#
# Sourced after the user's .zshrc. Emits OSC 133 semantic prompt markers:
#   A = prompt start, B = prompt end / input start,
#   C = command accepted (output starts), D = command finished with exit code.
# Markers carry Mirrin's per-run token so TUIs that emit their own 133
# sequences are ignored.

[[ -o interactive ]] || return 0
[[ -n $MIRRIN_SHELL_INTEGRATION ]] && return 0
export MIRRIN_SHELL_INTEGRATION=1

# Keep the token in a shell variable and remove it from the environment so
# child processes (agents, TUIs) cannot stamp valid markers.
typeset -g __mirrin_token=$MIRRIN_SHELL_TOKEN
unset MIRRIN_SHELL_TOKEN

__mirrin_osc() {
  builtin printf '\e]%s\a' "$1"
}

__mirrin_precmd() {
  local ret=$?
  __mirrin_osc "133;D;${ret};MIRRIN=${__mirrin_token}"
  __mirrin_osc "7;file://${HOST}${PWD}"
  __mirrin_osc "7502;host=${HOST}"
  return $ret
}

__mirrin_preexec() {
  __mirrin_osc "133;C;MIRRIN=${__mirrin_token}"
}

autoload -Uz add-zsh-hook
add-zsh-hook precmd __mirrin_precmd
add-zsh-hook preexec __mirrin_preexec

# A starts the prompt, B ends it. `%{...%}` keeps both zero-width.
typeset -g __mirrin_prompt_a=$'%{\e]133;A;MIRRIN='"${__mirrin_token}"$'\a%}'
typeset -g __mirrin_prompt_b=$'%{\e]133;B;MIRRIN='"${__mirrin_token}"$'\a%}'
PROMPT="${__mirrin_prompt_a}${PROMPT}${__mirrin_prompt_b}"
