{
  lib,
  pkgs,
  config,
  ...
}:

# Coqtail does everything it can (proof stepping, goal/info panels, syntax, indent, go to
# definition, Check/About/Print/...); coq-lsp only adds what Coqtail lacks (live diagnostics,
# completion, document symbols, code actions), with its overlapping features turned off
let
  cfg = config.nvimx.preset.rocq;
  rocqPkgs = cfg.rocqPackages;

  # same library path resolution as rocq-core.withPackages, but appended so a project shell's
  # ROCQPATH/OCAMLPATH takes precedence
  collectPropagated = pkg:
    [ pkg ] ++ lib.concatMap collectPropagated (pkg.propagatedBuildInputs or [ ]);
  libraries = lib.unique (lib.concatMap collectPropagated (cfg.libraries rocqPkgs));
  rocqPath = lib.makeSearchPath "lib/coq/${rocqPkgs.rocq-core.rocq-version}/user-contrib" libraries;
  ocamlPath = lib.makeSearchPathOutput "dev"
    "lib/ocaml/${rocqPkgs.rocq-core.ocamlPackages.ocaml.version}/site-lib" libraries;

  withLibraries = pkg: pkgs.symlinkJoin {
    name = "${pkg.name}-with-libraries";
    paths = [ pkg ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = lib.optionalString (libraries != [ ]) ''
      for bin in $out/bin/*; do
        wrapProgram "$bin" \
          --suffix ROCQPATH : "${rocqPath}" \
          --suffix OCAMLPATH : "${ocamlPath}"
      done
    '';
  };
in
{
  options.nvimx.preset.rocq = {
    enable = lib.mkEnableOption "rocq";

    rocqPackages = lib.mkOption {
      type = lib.types.attrs;
      default = pkgs.rocqPackages;
    };

    package = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      default = rocqPkgs.coq-lsp;
    };

    rocqPackage = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      # the coq compat package, since Coqtail launches `coqidetop` (not in rocq-core)
      default = rocqPkgs.coq;
      description = ''
        Rocq used by Coqtail. Set to null to use the `coqc`/`coqidetop` on PATH instead.
      '';
    };

    libraries = lib.mkOption {
      type = lib.types.functionTo (lib.types.listOf lib.types.package);
      default = ps: [ ps.stdlib ];
      description = ''
        Rocq libraries (and their dependencies) made visible to coq-lsp and Coqtail.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    # Coqtail's backend runs on the python3 provider
    withPython3 = true;
    extraPlugins = [ pkgs.vimPlugins.Coqtail ];
    globals.coqtail_coq_path = lib.mkIf (cfg.rocqPackage != null)
      "${withLibraries cfg.rocqPackage}/bin";

    lsp.servers.coq_lsp = {
      enable = true;
      activate = true;
      package = null;
      config = {
        cmd = [
          (if cfg.package == null then "coq-lsp" else lib.getExe' (withLibraries cfg.package) "coq-lsp")
        ];
        root_markers = [ "_RocqProject" "_CoqProject" ".git" ".envrc" ];
        init_options.show_notices_as_diagnostics = true;
        on_init.__raw = ''
          function(client)
            -- covered by Coqtail's RocqGotoDef and Rocq Check/About
            client.server_capabilities.definitionProvider = nil
            client.server_capabilities.hoverProvider = nil
          end
        '';
      };
    };

    # point the generic LSP keys at Coqtail in rocq buffers; scheduled so it runs after
    # nixvim's LspAttach keymaps
    autoCmd = [{
      desc = "maps gd/K to Coqtail in rocq buffers";
      event = "LspAttach";
      callback.__raw = ''
        function(args)
          if vim.bo[args.buf].filetype ~= "coq" then return end
          vim.schedule(function()
            if not vim.api.nvim_buf_is_valid(args.buf) then return end
            vim.keymap.set("n", "gd", "<Plug>RocqGotoDef",
              { buffer = args.buf, desc = "Rocq: Go to definition" })
            vim.keymap.set({ "n", "x" }, "K", "<Plug>RocqCheck",
              { buffer = args.buf, desc = "Rocq: Check" })
          end)
        end
      '';
    }];
  };
}
