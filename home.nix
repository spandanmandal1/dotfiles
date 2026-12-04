{ config, pkgs, lib, noisy, ranger-devicons, ... }:

let
  # AppImages: pinned + hash-checked by Nix, launched as-is on the host
  # (host GPU drivers; needs fuse2 from the distro). To update one: bump
  # version + url, set hash = "", switch, paste the "got:" hash, switch again.
  appimages = {
    obsidian = {
      name = "Obsidian";
      version = "1.15.1";
      url = "https://github.com/obsidianmd/obsidian-releases/releases/download/v1.15.1/Obsidian-1.15.1.AppImage";
      hash = "sha256-UV/0m7Jj0IhBBprcRgAtrpRWLlBB+3dis6Hct74QpRo=";
      args = "%u";
      mimeType = [ "x-scheme-handler/obsidian" ];
      categories = [ "Office" ];
    };
    timelines = {
      name = "Timelines";
      version = "0.8.0-alpha.1";
      url = "https://github.com/sreegjl/timelines/releases/download/v0.8.0-alpha.1/Timelines-0.8.0-alpha.1-Setup.AppImage";
      hash = "sha256-Gig671pGLa0CzC8//G/6NF11E02LxKrRDJ6rEF1Qi/M=";
      args = "";
      mimeType = [ ];
      categories = [ "Utility" ];
    };
  };

  # Launcher cleanup: rofi entries to hide (developer tools pulled in as dependencies,
  # X11-only or test tools, settings panels home.nix now controls, rofi duplicates).
  # Each gets a ~/.local/share/applications/<id>.desktop with NoDisplay=true, which
  # overrides the system one: the app stays installed and runs from a terminal.
  # Find an entry's id: ls /usr/share/applications ~/.nix-profile/share/applications
  hiddenLauncherEntries = [
    # Qt and Java developer tools
    "assistant" "designer" "linguist" "qdbusviewer" "qv4l2" "qvidcap"
    "jconsole-java-openjdk" "jshell-java-openjdk"
    # hardware/GPS/TeX test viewers
    "lstopo" "xgps" "xgpsspeed" "xdvi"
    # don't work here or are replaced: Redshift (X11; night light is hyprsunset),
    # Xfce screenshot/app finder (hyprshot, rofi), GTK Settings (nwg-look can't save:
    # GTK is set in home.nix), GVim (no GUI in Nix's vim), lftp (terminal tool)
    "redshift-gtk" "xfce4-screenshooter" "xfce4-appfinder" "nwg-look" "gvim" "lftp"
    # rofi itself and its theme picker (themes come from the theme switcher)
    "rofi" "rofi-theme-selector"
    # settings panels and helper entries of apps that stay listed
    "thunar-settings" "thunar-volman-settings"
    "org.kde.kdeconnect.nonplasma" "org.kde.kdeconnect.sms"
  ];

  hiddenEntries = builtins.listToAttrs (map (id: {
    name = "applications/${id}.desktop";
    value.text = "[Desktop Entry]\nType=Application\nName=${id}\nNoDisplay=true\n";
  }) hiddenLauncherEntries);

  # fetchurl output isn't executable; copy it with +x
  mkAppImage = id: app:
    pkgs.runCommand "${id}-${app.version}.AppImage" { } ''
      install -m755 ${pkgs.fetchurl { inherit (app) url hash; }} $out
    '';

  # Google Sans Flex is kept in the repo (not in nixpkgs on its own), packaged so
  # fontconfig finds it in ~/.nix-profile/share. See "Fonts and GTK theme" below.
  googleSansFlex = pkgs.runCommand "google-sans-flex" { } ''
    mkdir -p $out/share/fonts/truetype
    cp -r ${./.local/share/fonts/GoogleSansFlex} $out/share/fonts/truetype/GoogleSansFlex
  '';
in
{
  ##################################################
  # Basic User Info
  ##################################################

  home.username = "spandan";
  home.homeDirectory = "/home/spandan";

  # Change ONLY when upgrading major Home Manager release
  home.stateVersion = "25.05";

  ##################################################
  # Home Manager
  ##################################################

  programs.home-manager.enable = true;

  # Weekly: delete Home Manager generations older than 30 days, then unused store paths.
  # Rollback still works within the last 30 days. Run now: systemctl --user start nix-gc
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
    randomizedDelaySec = "1h";
  };

  ##################################################
  # Packages
  ##################################################

  home.packages = with pkgs; [
    git
    vim
    wget
    curl
    unzip
    btop
    fastfetch
    fzf
    jq
    (rofi.override { plugins = [ rofi-emoji ]; })   # launcher; emoji picker plugin (Super+Ctrl+E)
    wtype             # types the picked emoji into the focused window
    zenity            # file picker for the share menu (Super+Ctrl+S)
    waybar
    swaynotificationcenter
    newsboat
    zsh               # `zsh` on PATH only; login shell is pacman's /usr/bin/zsh (see README)
    ranger

    # zsh plugins (sourced in .config/zsh/.zshrc from ~/.nix-profile/share)
    zsh-powerlevel10k
    zsh-autosuggestions
    zsh-history-substring-search
    zsh-fzf-tab

    # shell tools from Omarchy's defaults (set up in .config/zsh: .zshrc, aliasrc)
    zoxide            # z <dir>: jump to a folder you've visited; zi: pick with fzf
    eza               # ll / la / l / lt: ls with icons, git status, folders first
    bat               # cat with syntax colors (terminal's 16 colors, so it follows the theme)
    fd                # simpler, faster find; also fzf's file source (Ctrl+T)
    lazygit           # git in a terminal UI (lg)
    zsh-f-sy-h
    nix-zsh-completions   # tab completion for nix-build, nix-shell, nix-collect-garbage...

    # CLI tools moved from pacman (2026-11-14). Kept on pacman: hyprshot (Nix build
    # bundles its own Hyprland), nodejs/npm (npm -g can't write to the Nix store).
    aria2
    dig               # pacman: bind
    figlet
    gh                # pacman: github-cli
    glab
    go
    kubernetes-helm   # pacman: helm
    hugo
    kubeconform
    kubectl
    minikube
    lftp
    mpc
    ncmpcpp
    pandoc            # pacman: pandoc-cli
    pass
    exiftool          # pacman: perl-image-exiftool
    rclone
    rsync
    tldr
    uv
    yq                # python yq (jq wrapper), same as Arch's
    yt-dlp
    img2pdf
    cliphist
    wl-clip-persist
    wf-recorder
    wmctrl
    awww              # wallpaper daemon (formerly swww)
    udiskie
    sxiv
    zathura
    bluetui                                              # bluetooth TUI (waybar bluetooth click)
    swayosd                                              # volume/brightness pop-ups (started in hypr autostart)
    terminaltexteffects                                  # `tte`: screensaver animations (hypr/scripts/screensaver.sh)
    lutgen                                               # repaints pictures in a theme's colors (theme.sh wallpaper recolor)
    (tesseract.override { enableLanguages = [ "eng" ]; }) # OCR for hypr/scripts/ocr.sh; English only (all languages is ~700 MB)

    # fonts (see "Fonts and GTK theme")
    nerd-fonts.jetbrains-mono   # "JetBrainsMono Nerd Font Propo": icons in waybar and swaync
    nerd-fonts.mononoki
    googleSansFlex              # waybar, rofi, swaync (from .local/share/fonts)

    # pygmentize with Catppuccin styles, for ranger's code previews.
    # Wrapped so only `pygmentize` lands on PATH (not a second python3).
    # `style=theme` (PYGMENTIZE_STYLE below) becomes the current theme's style,
    # written by the theme switcher to ~/.local/state/theme/current/pygments-style.
    (pkgs.writeShellScriptBin "pygmentize" ''
      style=$(cat "$HOME/.local/state/theme/current/pygments-style" 2>/dev/null || echo catppuccin-mocha)
      args=()
      for a in "$@"; do args+=("''${a//style=theme/style=$style}"); done
      exec ${pkgs.python3.withPackages (ps: [ ps.pygments ps.catppuccin ])}/bin/pygmentize "''${args[@]}"
    '')
  ];

  ##################################################
  # Environment Variables
  ##################################################

  home.sessionVariables = {
    EDITOR = "vim";
    TERMINAL = "alacritty";
    BROWSER = "firefox";
    # ranger previews code with pygmentize (`-O style=$PYGMENTIZE_STYLE`). "theme" makes the
    # pygmentize wrapper above use the current theme's style (dark or light), not "autumn".
    PYGMENTIZE_STYLE = "theme";
    # fzf lists files with fd: faster, includes dotfiles, skips .git
    FZF_DEFAULT_COMMAND = "fd --type f --hidden --exclude .git";
    FZF_CTRL_T_COMMAND = "fd --type f --hidden --exclude .git";
    FZF_ALT_C_COMMAND = "fd --type d --hidden --exclude .git";
  };

  ##################################################
  # ZSH
  ##################################################

  # zsh reads ~/.zshenv first (terminals, scripts, and SDDM's login shell that starts
  # Hyprland). Setting ZDOTDIR there makes zsh read the rest from .config/zsh:
  #   ~/.zshenv -> .config/zsh/.zshenv (session vars) -> .config/zsh/.zshrc (interactive)
  # zsh doesn't re-read .zshenv after ZDOTDIR changes, so it is sourced here.
  # Keep this silent: it runs at graphical login and p10k's instant prompt warns on output.
  home.file.".zshenv".text = ''
    export ZDOTDIR="$HOME/.config/zsh"
    source "$ZDOTDIR/.zshenv"
  '';

  ##################################################
  # Dotfiles Symlinks
  ##################################################


  home.file.".config/hypr".source = ./.config/hypr;
  home.file.".config/newsboat".source = ./.config/newsboat;
  home.file.".config/rofi".source = ./.config/rofi;
  home.file.".config/zsh".source = ./.config/zsh;
  home.file.".config/alacritty".source = ./.config/alacritty;
  home.file.".config/satty".source = ./.config/satty;
  home.file.".config/ranger/rc.conf".source = ./.config/ranger/rc.conf;
  home.file.".config/ranger/plugins/__init__.py".text = "";
  home.file.".config/ranger/plugins/ranger_devicons".source = ranger-devicons;  # flake input

  # btop rewrites btop.conf on exit, so it is live-linked (writable); its colors
  # (themes/theme.theme) are written by the theme switcher
  home.file.".config/btop/btop.conf".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/btop/btop.conf";

  # kitty (backup terminal; Alacritty is the default): live link, because `kitten themes` writes here
  home.file.".config/kitty".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/kitty";

  ##################################################
  # Fonts and GTK theme
  ##################################################
  # GTK apps use Adwaita-dark (built into GTK); everything else is Catppuccin.
  # On Wayland, GTK reads theme/font/cursor from dconf (org/gnome/desktop/interface),
  # which this also writes. Settings come from here, so nwg-look can't save.

  # fonts are in home.packages ("# fonts")
  fonts.fontconfig.enable = true;   # lets fontconfig see fonts in ~/.nix-profile

  gtk = {
    enable = true;
    theme = { name = "Adwaita-dark"; package = null; };      # built into GTK 3
    iconTheme = { name = "Papirus-Dark"; package = pkgs.papirus-icon-theme; };
    # cursor: set by home.pointerCursor below (covers GTK too)
    font = { name = "Noto Sans Mono"; size = 10; };            # Noto from the distro (pacman: noto-fonts)
    gtk4.theme = null;   # GTK 4 has its own Adwaita; no gtk-4.0/gtk.css theme import
    # dark mode as nwg-look set it; not `colorScheme = "dark"`, which also writes
    # gtk-interface-color-scheme=2 that GTK 4.24 can't parse (warning in every GTK 4 app)
    gtk4.extraConfig.gtk-application-prefer-dark-theme = true;

    # the rest of nwg-look's old settings.ini, unchanged
    gtk3.extraConfig = {
      gtk-application-prefer-dark-theme = true;
      gtk-toolbar-style = 3;
      gtk-toolbar-icon-size = "GTK_ICON_SIZE_LARGE_TOOLBAR";
      gtk-button-images = 0;
      gtk-menu-images = 0;
      gtk-enable-event-sounds = 0;
      gtk-enable-input-feedback-sounds = 0;
      gtk-xft-antialias = 1;
      gtk-xft-hinting = 1;
      gtk-xft-hintstyle = "hintslight";
      gtk-xft-rgba = "rgb";
      gtk-xft-dpi = 122880;
      gtk-decoration-layout = "icon:minimize,maximize,close";
      gtk-enable-animations = true;
      gtk-modules = "colorreload-gtk-module";
      gtk-primary-button-warps-slider = true;
      gtk-sound-theme-name = "ocean";
    };
  };

  # Cursor everywhere: GTK settings, ~/.local/share/icons/default and ~/.icons/default
  # (Hyprland and other apps use the "default" theme), plus XCURSOR_THEME in the shell.
  home.pointerCursor = {
    enable = true;
    name = "Adwaita";
    package = pkgs.adwaita-icon-theme;
    size = 24;
    gtk.enable = true;
  };

  # dark mode for GTK 4/libadwaita, Firefox, Electron (read through the portal)
  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";

  # terminal for GNOME/GTK apps' "open in terminal" (was xdg-terminal-exec, not installed).
  # Schema org.gnome.desktop.default-applications.terminal lives at this path (no "default-").
  dconf.settings."org/gnome/desktop/applications/terminal" = {
    exec = "alacritty";
    exec-arg = "-e";
  };

  ##################################################
  # Default apps (which app opens which file / link)
  ##################################################
  # Writes ~/.config/mimeapps.list (read-only: "set as default" in apps can't save;
  # change defaults here). Types not listed fall back to what installed apps register.

  # Text files open in vim inside Alacritty (hidden from rofi; vim itself is listed there).
  # A plain file, because xdg.desktopEntries is already set by the AppImages section.
  xdg.dataFile = hiddenEntries // {   # hiddenEntries: launcher cleanup (top of file)
    "applications/vim-alacritty.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=Vim (Alacritty)
      Exec=alacritty -e vim %F
      Icon=vim
      Terminal=false
      NoDisplay=true
      MimeType=text/plain;
    '';
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications =
      let
        apps = app: types: builtins.listToAttrs (map (t: { name = t; value = app; }) types);
      in
      apps "firefox.desktop" [
        "x-scheme-handler/http" "x-scheme-handler/https" "x-scheme-handler/chrome"
        "text/html" "application/xhtml+xml" "application/x-extension-htm"
        "application/x-extension-html" "application/x-extension-shtml"
        "application/x-extension-xhtml" "application/x-extension-xht"
        "application/xml" "text/xml" "application/rss+xml" "application/rdf+xml"
        "application/json" "image/gif" "image/svg+xml" "image/avif"
      ]
      // apps "sxiv.desktop" [ "image/png" "image/jpeg" "image/jpg" "image/webp" "image/bmp" "image/tiff" ]
      // apps "mpv.desktop" [
        "video/mp4" "video/webm" "video/x-matroska" "video/quicktime" "video/x-msvideo"
        "audio/mpeg" "audio/flac" "audio/ogg" "audio/opus" "audio/webm" "audio/x-wav"
        "audio/aac" "audio/mp4" "audio/x-m4a"
        # partial/unknown downloads: lets mpv stream a file that is still downloading
        "application/octet-stream" "application/x-zerosize" "application/x-partial-download"
      ]
      // apps "vim-alacritty.desktop" [
        "text/plain" "text/markdown" "text/x-python" "text/x-shellscript"
        "application/x-shellscript"   # open scripts to read, never run them on double-click
        "text/x-csrc" "text/x-go" "application/javascript" "text/css"
        "application/x-yaml" "application/toml"
      ]
      // apps "org.pwmt.zathura-pdf-mupdf.desktop" [ "application/pdf" ]
      // apps "org.pwmt.zathura.desktop" [ "application/epub+zip" ]
      // apps "libreoffice-calc.desktop" [ "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" ]
      // apps "thunar.desktop" [ "inode/directory" ]
      # archives (pacman xarchiver; Thunar's right-click "Extract here" / "Compress" come
      # from pacman thunar-archive-plugin)
      // apps "xarchiver.desktop" [
        "application/zip" "application/x-tar" "application/x-compressed-tar"
        "application/x-bzip2-compressed-tar" "application/x-xz-compressed-tar"
        "application/x-zstd-compressed-tar" "application/gzip" "application/x-7z-compressed"
        "application/vnd.rar" "application/x-rar"
      ]
      // apps "org.mozilla.Thunderbird.desktop" [ "x-scheme-handler/mailto" "x-scheme-handler/mid" "message/rfc822" ]
      // apps "transmission-gtk.desktop" [ "x-scheme-handler/magnet" "application/x-bittorrent" ]
      // apps "org.telegram.desktop.desktop" [ "x-scheme-handler/tg" "x-scheme-handler/tonsite" ]
      // apps "obsidian.desktop" [ "x-scheme-handler/obsidian" ]
      // apps "claude-code-url-handler.desktop" [ "x-scheme-handler/claude-cli" ];

    # don't offer zathura's comic reader for plain archives either
    associations.removed = {
      "application/zip" = "org.pwmt.zathura-cb.desktop";
      "application/x-tar" = "org.pwmt.zathura-cb.desktop";
      "application/x-7z-compressed" = "org.pwmt.zathura-cb.desktop";
    };
  };

  ##################################################
  # AppImages (see `appimages` at the top)
  ##################################################

  xdg.desktopEntries = builtins.mapAttrs (id: app: {
    inherit (app) name mimeType categories;
    exec = "${mkAppImage id app} ${app.args}";
    icon = ./assets/icons/${id}.png;
    terminal = false;
  }) appimages;

  ##################################################
  # Useful Files
  ##################################################

  home.file.".hushlogin".text = "";

  # bat: use the terminal's 16 colors, so it follows the theme switcher
  xdg.configFile."bat/config".text = ''
    --theme=ansi
  '';

  ##################################################
  # Theme switcher (colors for every app; see README "Themes")
  ##################################################
  # .config/theme: palettes (themes/), templates, theme.sh. theme.sh writes each app's
  # colors to ~/.local/state/theme/current/ (writable, outside the store). Apps whose
  # config can only import from their own folder get that file linked in, so those
  # folders are "recursive" (real folders with linked files) instead of one link.

  home.file.".config/theme".source = ./.config/theme;

  # waybar and swaync: live links to the repo, file by file (their colors file above sits
  # in the same folder), so an edit applies without hms: waybar reloads style.css by
  # itself; config.jsonc / scripts take Super+R; swaync: Super+R (or swaync-client -rs)
  home.file.".config/waybar/config.jsonc".source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/waybar/config.jsonc";
  home.file.".config/waybar/style.css".source    = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/waybar/style.css";
  home.file.".config/waybar/scripts".source      = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/waybar/scripts";
  home.file.".config/swaync/config.json".source  = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/swaync/config.json";
  home.file.".config/swaync/style.css".source    = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/swaync/style.css";
  home.file.".config/swaync/icons".source        = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/swaync/icons";
  home.file.".config/swaync/themes".source       = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/swaync/themes";
  # these three used to be real folders of Nix store links; Home Manager won't put a link
  # where a folder is, so remove such a folder first, but only if it holds nothing else
  home.activation.liveLinkFolders = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
    for d in waybar/scripts swaync/icons swaync/themes; do
      p="$HOME/.config/$d"
      if [ -d "$p" ] && [ ! -L "$p" ] &&
         [ -z "$(${pkgs.findutils}/bin/find "$p" -not -type d -not -lname '/nix/store/*')" ]; then
        run rm -r "$p"
      fi
    done
  '';
  home.file.".config/swayosd" = { source = ./.config/swayosd; recursive = true; };
  home.file.".config/waybar/theme.css".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/.local/state/theme/current/waybar.css";
  home.file.".config/swaync/colors.css".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/.local/state/theme/current/swaync.css";
  home.file.".config/swayosd/theme.css".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/.local/state/theme/current/swayosd.css";

  # Theme colors: a new machine gets the default theme (Catppuccin); after that the chosen
  # theme is kept, but its files are written again on every switch, so changes to the
  # templates (e.g. a new color in waybar.css.tpl) apply without switching themes.
  # --no-reload: only files are written; apps and the wallpaper are left alone.
  home.activation.theme = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    if [ -e "$HOME/.local/state/theme/current/name" ]; then
      run ${pkgs.bash}/bin/bash ${./.config/theme}/theme.sh set "$(cat "$HOME/.local/state/theme/current/name")" --no-reload
    else
      run ${pkgs.bash}/bin/bash ${./.config/theme}/theme.sh set catppuccin --no-reload
    fi
    # same for the text size (Super+Space -> Style -> Text size): terminals and rofi
    # import its files, so write 100% once
    if [ ! -e "$HOME/.local/state/textsize/percent" ]; then
      run ${pkgs.bash}/bin/bash ${./.config/hypr/scripts}/textsize.sh 100 --no-reload
    fi
  '';

  ##################################################
  # noisy (background HTTP/DNS traffic noise)
  ##################################################
  # script: flake input `noisy`, update with: nix flake update noisy
  # config: ./.config/noisy/config.json
  # logs:   journalctl --user -u noisy -f

  systemd.user.services.noisy = {
    Unit.Description = "noisy traffic generator";
    Service = {
      ExecStart = "${pkgs.python3.withPackages (ps: [ ps.requests ])}/bin/python3 ${noisy}/noisy.py --config ${./.config/noisy/config.json} --dns-lookups 3 --log warning";
      Restart = "on-failure";
      RestartSec = 60;
      Nice = 10;
    };
    Install.WantedBy = [ "default.target" ];
  };

  ##################################################
  # ActivityWatch (time tracking; dashboard: http://localhost:5600)
  ##################################################
  # aw-server-rust stores the data (~/.local/share/activitywatch) and serves the dashboard.
  # awatcher tracks the focused window and AFK time; it replaces the official watchers,
  # whose window watcher is X11-only. Logs: journalctl --user -u aw-server -u awatcher

  systemd.user.services.aw-server = {
    Unit.Description = "ActivityWatch server";
    Service = {
      ExecStart = "${pkgs.aw-server-rust}/bin/aw-server";
      Restart = "on-failure";
      RestartSec = 10;
    };
    Install.WantedBy = [ "default.target" ];
  };

  systemd.user.services.awatcher = {
    Unit = {
      Description = "ActivityWatch window and AFK watcher (Wayland)";
      Requires = [ "aw-server.service" ];
      After = [ "aw-server.service" "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];    # stops at logout
    };
    Service = {
      ExecStart = "${pkgs.awatcher}/bin/awatcher -v";
      Restart = "on-failure";
      RestartSec = 10;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  ##################################################
  # AppImage updates (monthly)
  ##################################################
  # runs ./update-appimages.sh: bumps versions in this file, switches, commits, pushes
  # run now: systemctl --user start appimage-update
  # logs:    journalctl --user -u appimage-update

  systemd.user.services.appimage-update = {
    Unit.Description = "Update pinned AppImages in dotfiles";
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.bash}/bin/bash ${config.home.homeDirectory}/dotfiles/update-appimages.sh";
      Environment = [
        "PATH=${pkgs.lib.makeBinPath (with pkgs; [ git openssh curl jq gawk gnused coreutils libnotify ])}:${config.home.homeDirectory}/.nix-profile/bin:/nix/var/nix/profiles/default/bin"
      ];
    };
  };

  ##################################################
  # Low-battery warning (every minute; notifies at 10% and 5%)
  ##################################################
  # .config/hypr/scripts/battery-warn.sh. Logs: journalctl --user -u battery-warn

  systemd.user.services.battery-warn = {
    Unit.Description = "Low-battery warning";
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.bash}/bin/bash ${config.home.homeDirectory}/.config/hypr/scripts/battery-warn.sh";
      Environment = [ "PATH=/usr/bin:${config.home.homeDirectory}/.nix-profile/bin" ];   # notify-send, upower
    };
  };

  systemd.user.timers.battery-warn = {
    Unit.Description = "Check the battery every minute";
    Timer = { OnBootSec = "1min"; OnUnitActiveSec = "1min"; };
    Install.WantedBy = [ "timers.target" ];
  };

  ##################################################
  # Crash alerts (notify when an app crashes or is killed for memory)
  ##################################################
  # .config/hypr/scripts/crash-watch.sh follows the journal. Logs: journalctl --user -u crash-watch
  # To silence a program: Environment CRASH_IGNORE="name1|name2"

  systemd.user.services.crash-watch = {
    Unit.Description = "Notify about crashed and out-of-memory-killed apps";
    Service = {
      ExecStart = "${pkgs.bash}/bin/bash ${config.home.homeDirectory}/.config/hypr/scripts/crash-watch.sh";
      Environment = [ "PATH=/usr/bin:${config.home.homeDirectory}/.nix-profile/bin" ];   # journalctl, jq, notify-send, pgrep
      Restart = "on-failure";
      RestartSec = 30;
    };
    Install.WantedBy = [ "default.target" ];
  };

  ##################################################
  # Intentions (notify when vault items go Paused / Dropped; see README "Intentions")
  ##################################################
  # .config/hypr/scripts/intentions.sh reads the Obsidian vault (never writes it).
  # Hourly; Persistent catches up at login if the laptop was off. Logs: journalctl --user -u intentions

  systemd.user.services.intentions = {
    Unit.Description = "Intentions: notify about paused and dropped items";
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.bash}/bin/bash ${config.home.homeDirectory}/.config/hypr/scripts/intentions.sh";
      Environment = [ "PATH=/usr/bin:${config.home.homeDirectory}/.nix-profile/bin" ];   # python3, notify-send
    };
  };

  systemd.user.timers.intentions = {
    Unit.Description = "Check intentions every hour";
    Timer = { OnCalendar = "hourly"; Persistent = true; };
    Install.WantedBy = [ "timers.target" ];
  };

  systemd.user.timers.appimage-update = {
    Unit.Description = "Monthly AppImage update check";
    Timer = {
      OnCalendar = "monthly";
      Persistent = true;          # run at next login if the PC was off
      RandomizedDelaySec = "1h";
    };
    Install.WantedBy = [ "timers.target" ];
  };

}
