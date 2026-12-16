{
  lib,
  config,
  pkgs,
  ...
}:

{
  options.nvimx.preset.markdown.enable = lib.mkEnableOption "markdown";

  config = lib.mkIf (config.nvimx.preset.markdown.enable) {
    nvimx.lsp.enable = true;

    plugins.lsp.servers.marksman = {
      enable = true;
    };

    plugins.render-markdown = {
      enable = true;
      settings = {
        enabled = true;
        preset = "none";
        render_modes = true;
        latex = {
          enabled = true;
          converter = [ "utftex" ];
        };
      };
    };

    # latex -> unicode converter used by render-markdown
    extraPackages = [ pkgs.libtexprintf ];

    plugins.treesitter.grammarPackages = with config.plugins.treesitter.package.builtGrammars; [
      markdown
      markdown_inline
      latex
      html # inline html, comments
      yaml # frontmatter
    ];
  };
}
