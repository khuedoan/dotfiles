# Grok Bot skills sync (home-manager module).
#
# Skills are intentionally NOT stored in this repository. If a separate (private)
# skills checkout exists on the box, point `grokbot.skillsSource` at it and its
# skill folders (one directory per skill, each with a SKILL.md) are copied into
# the bot's skills folder on every switch. Copies, not symlinks, because the
# folder is synced by the Grok Bot host, and existing skills are never deleted.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.grokbot;
in
{
  options.grokbot = {
    skillsSource = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "/workspace/grokbot-skills/skills";
      description = "Out-of-repo directory of skills to copy into `skillsTarget`. Disabled when null.";
    };

    skillsTarget = lib.mkOption {
      type = lib.types.str;
      default = "${config.home.homeDirectory}/agent-data/workflows";
      defaultText = lib.literalExpression ''"''${config.home.homeDirectory}/agent-data/workflows"'';
      description = "The Grok Bot skills folder.";
    };
  };

  config = lib.mkIf (cfg.skillsSource != null) {
    home.activation.grokbotSkills = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      if [ -d ${lib.escapeShellArg cfg.skillsSource} ] && [ -d ${lib.escapeShellArg cfg.skillsTarget} ]; then
        run ${pkgs.rsync}/bin/rsync --recursive --times --perms --chmod=D2775,F664 \
          --exclude '.*' \
          ${lib.escapeShellArg cfg.skillsSource}/ ${lib.escapeShellArg cfg.skillsTarget}/
      else
        warnEcho "grokbot: skipping skills sync (${cfg.skillsSource} or ${cfg.skillsTarget} missing)"
      fi
    '';
  };
}
