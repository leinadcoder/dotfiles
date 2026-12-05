{ pkgs, ... }:

{
  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.zsh = {
    enable = true;

    # Built-in options
    # AUTO_CD: type a dir name to cd into it.
    # EXTENDED_GLOB: powerful globbing, e.g. ls **/*.py
    # HIST_IGNORE_ALL_DUPS / SHARE_HISTORY: sane, shared history across shells.
    initContent = ''
      setopt AUTO_CD
      setopt EXTENDED_GLOB
      setopt HIST_IGNORE_ALL_DUPS
      setopt SHARE_HISTORY
      setopt EXTENDED_HISTORY
      setopt INTERACTIVE_COMMENTS
      setopt PROMPT_SUBST

      autoload -Uz vcs_info
      zstyle ':vcs_info:git:*' check-for-changes true
      zstyle ':vcs_info:git:*' stagedstr '+'
      zstyle ':vcs_info:git:*' unstagedstr '!'
      zstyle ':vcs_info:git:*' formats '{%F{214}%b%f%F{160}%c%u%f}'
      precmd() { vcs_info }

      PROMPT='%(?.%B%F{70}λ%f%b.%B%F{196}λ%f%b) %F{31}%n »%f %F{79}%~%f''${vcs_info_msg_0_}: '
    '';

    history = {
      size = 10000;
      save = 10000;
      share = true;
    };

    shellAliases = {
      nrs = "sudo nixos-rebuild switch --flake '/home/leinad/apps/dotfiles/nixos#coder'";
    };

    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
  };
}
