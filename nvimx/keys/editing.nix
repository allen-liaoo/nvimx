{
  keymaps = [
    # yank/paste uses system clipboard ("+) if no register specified
    {
      key = "y";
      action = ''v:lua.clipboard_or_default("y")'';
      mode = [ "n" "x" ]; 
      options.noremap = true;
      options.expr = true;
    }
    {
      key = "Y";
      action = ''v:lua.clipboard_or_default("Y")'';
      mode = [ "n" "x" ];
      options.noremap = true;
      options.expr = true;
    }
    {
      key = "p";
      action = ''v:lua.clipboard_or_default("p")'';
      mode = [ "n" "x" ]; 
      options.noremap = true;
      options.expr = true;
    }
    {
      key = "P";
      action = ''v:lua.clipboard_or_default("P")'';
      mode = [ "n" "x" ]; 
      options.noremap = true;
      options.expr = true;
    }
    # move selected lines up/down while preserving indentation
    {
      key = "J";
      action = ":m '>+1<cr>gv=gv";
      mode = "v";
    }
    {
      key = "K";
      action = ":m '<-2<cr>gv=gv";
      mode = "v";
    }
    # tab / shift+tab to indent/unindent
    {
      key = "<Tab>";
      action = ">gv";
      mode = "v";
    }
    {
      key = "<S-Tab>";
      action = "<gv";
      mode = "v";
    }
    # shift+tab uses backspace in insert mode
    {
      key = "<S-Tab>";
      action = "<BS>"; # backspace
      mode = "i";
    }
    # navigate to previous/next git hunk (staged and unstaged)
    {
      key = "]g";
      action = "<cmd>lua require('gitsigns').nav_hunk('next', { target = 'all' })<CR>";
      options.desc = "Git: Next hunk";
    }
    {
      key = "[g";
      action = "<cmd>lua require('gitsigns').nav_hunk('prev', { target = 'all' })<CR>";
      options.desc = "Git: Previous hunk";
    }
    # navigate to previous/next unstaged git hunk
    {
      key = "]G";
      action = "<cmd>Gitsigns nav_hunk next<CR>";
      options.desc = "Git: Next unstaged hunk";
    }
    {
      key = "[G";
      action = "<cmd>Gitsigns nav_hunk prev<CR>";
      options.desc = "Git: Previous unstaged hunk";
    }
  ];

  extraConfigLua = ''
    function clipboard_or_default(key)
      local reg = vim.v.register
      if reg ~= '"' and reg ~= "+" then
        return '"' .. reg .. key
      else
        return '"+' .. key
      end
    end
  '';
}
