# Home-manager part, shared by NixOS/darwin hosts and standalone home-manager
{ pkgs, ... }:

{
  home.packages = with pkgs.unstable; [
    awscli2
    cmctl
    granted
    istioctl
    jira-cli-go
    kubelogin
    prometheus.cli
    sops
    ssm-session-manager-plugin
    tenv
    tflint
    yq-go

    # AI
    pkgs.unofficial.opencodex
  ];
}
