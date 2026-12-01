{ ... }: {
  # Vorssaint (cask on anti) applies ~/.config/vorssaint/settings.plist at
  # every launch and never writes it. Only these settings are managed; the
  # rest stays in the app. Not here, omni is public: audio devices (priority
  # order), snippets. To see what changed in the app, see the README.
  flake.modules.homeManager.vorssaint =
    { lib, pkgs, ... }:
    let
      on = [
        "audioPriority"
        "cleaner"
        "cleaningMode"
        "clipboardHistory"
        "colorPicker"
        "finderCutPaste"
        "mediaTools"
        "micMute"
        "mixer"
        "monitorCPU"
        "monitorDisk"
        "monitorGPU"
        "monitorMemory"
        "monitorNetwork"
        "monitorPower"
        "musicBlock"
        "pastePlain"
        "portManager"
        "scratchpad"
        "screenOCR"
        "soundOutputSwitcher"
        "urlCleaner"
      ];
      off = [
        "appUpdates"
        "autoQuit"
        "bluetoothSleep"
        "brightness"
        "cameraPreview"
        "commandBar"
        "connectedDevices"
        "diskImageInstaller"
        "dockClick"
        "dockPreview"
        "extraBrightness"
        "fanControl"
        "finderRename"
        "focusFollowsMouse"
        "homebrew"
        "keepAwake"
        "keyboardDebounce"
        "killProcess"
        "linearScroll"
        "middleClick"
        "mouseAcceleration"
        "mouseButtonShortcuts"
        "mouseClickDebounce"
        "mouseNavigation"
        "notch"
        "notchAccessories"
        "notchAgents"
        "notchCalendar"
        "notchDownloads"
        "notchGestures"
        "notchLiveEqualizer"
        "notchLyrics"
        "notchMascot"
        "notchNotifications"
        "notchQueue"
        "notchTimer"
        "notchWatch"
        "quickLauncher"
        "quickToggles"
        "quitApps"
        "quitWindowProtection"
        "radialMenu"
        "screenRecorder"
        "screenshot"
        "scrollHorizontal"
        "scrollInverter"
        "scrollSpeed"
        "scrollZoom"
        "shelf"
        "smoothScroll"
        "spacesOrder"
        "superKey"
        "switcher"
        "textSnippets"
        "uninstaller"
        "wallpaper"
        "windowLayout"
        "windowMaximizer"
      ];
      features =
        value: names: lib.listToAttrs (map (n: lib.nameValuePair "featureAvailable.${n}" value) names);

      settings = {
        audioPriorityInputEnabled = true;
        audioPriorityOutputEnabled = true;
        # upgrades come from the switch (hosts/anti.nix)
        autoCheckUpdates = false;
        clipboardAutoClearDelaySeconds = 20;
        clipboardHistoryEnabled = true;
        clipboardHistoryFilterSensitiveText = true;
        clipboardHistoryIgnoredApps = [
          "com.apple.Passwords"
          "me.proton.pass.electron"
        ];
        clipboardHistoryLimit = 50;
        clipboardHistoryMenuBarPreviewLength = 20;
        clipboardHistoryQuickPreview = true;
        clipboardHistoryRetentionDays = 0;
        clipboardHistoryShowSourceAppIcons = true;
        colorPickerShortcutEnabled = true;
        defaultDurationMinutes = 0;
        finderCutPasteEnabled = true;
        finderCutPasteShowHUD = false;
        hasOnboarded = true;
        hotkeyEnabled = false;
        keepAwakeActiveIcon = "vorssaint";
        keepAwakeIconTint = "orange";
        keepAwakeMouseJiggleIntervalMinutes = 5;
        launchAtLoginWanted = true;
        menuBarBattery = false;
        menuBarCPU = true;
        menuBarDiskActivity = false;
        menuBarDiskUsage = false;
        menuBarFanSpeed = false;
        menuBarGPU = true;
        menuBarGPUTemperature = false;
        menuBarHideIconWithMetrics = true;
        menuBarIconSymbol = "infinity";
        menuBarMemory = true;
        menuBarMemoryStyle = "both";
        menuBarMetricAppearance = "values";
        menuBarMetricOrder = "cpu,cpuTemperature,gpuTemperature,gpu,battery,batteryTime,memory,batteryTemperature,peripheralBattery,network,diskUsage,diskActivity,connectedDevices,power,fanSpeed";
        menuBarMetricSpacing = "compact";
        menuBarNetwork = true;
        menuBarNetworkUploadFirst = true;
        menuBarPower = false;
        menuBarSeparateMetrics = false;
        middleClickEnabled = false;
        mixerHeadphonesDisconnectSilenceAllowed = true;
        monitorAlertBatteryPercent = 15;
        monitorAlertBatteryTemperatureThreshold = 40;
        monitorAlertCPUTemperatureThreshold = 90;
        monitorAlertCPUThreshold = 90;
        monitorAlertCooldownMinutes = 15;
        monitorAlertDiskFreePercent = 10;
        monitorIntervalSeconds = 2;
        monitorMemoryMetric = "used";
        monitorPwrPeripherals = false;
        monitorPwrTemperature = true;
        musicBlockEnabled = true;
        networkSpeedUnit = "bits";
        notchKeyboardLightControlHidden = true;
        notchLiquidGlassEnabled = false;
        notchScratchpadControlHidden = true;
        notchSize = "spacious";
        panelControlFilesExpanded = false;
        panelShowFanControl = false;
        panelUtilityOrder = "screenshot,quickLauncher,appUpdates,clipboard,cleanURL,screenOCR,colorPicker,cleaning,cleaner,homebrew,media,windowLayout,uninstaller,portManager,cameraPreview,scratchpad,commandBar,screenRecorder";
        pastePlainEnabled = true;
        scrollInverterHorizontalEnabled = false;
        soundOutputSwitcherEnabled = true;
        switcherPreviewExcludedApps = [ ];
        switcherPreviewSize = "normal";
        urlCleanerEnabled = true;
      };
    in
    lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      xdg.configFile."vorssaint/settings.plist".text = lib.generators.toPlist { escape = true; } {
        vorssaintBackupVersion = 1;
        settings = settings // features true on // features false off;
      };
      # a path, so the app does not take it from the file
      targets.darwin.defaults."com.vorssaint.utils".musicBlockReplacementPath =
        "/Applications/Spotify.app";
    };
}
