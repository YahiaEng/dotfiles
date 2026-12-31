"""Stage VSCodium from the same resolved inputs as Atlas Shell and Foot."""
import json

from starship_prompt import luminance, readable
import terminal_palette


def blend(first, second, fraction):
    return "#" + bytes(round(a + (b - a) * fraction)
                       for a, b in zip(bytes.fromhex(first[1:]), bytes.fromhex(second[1:]))).hex()


def ink(color, *backgrounds):
    """Retain the hue and move just far enough toward black or white for AA."""
    levels = [luminance(bg) for bg in backgrounds]
    target = "#ffffff" if max(levels) <= 1.05 / 4.5 - .05 else "#000000"
    for step in range(21):
        candidate = blend(color, target, step / 20)
        level = luminance(candidate)
        if all((max(level, bg) + .05) / (min(level, bg) + .05) >= 4.5 for bg in levels):
            return candidate
    return readable(color, target, backgrounds[0])


def render(out, terminal_dir):
    app = json.loads((out / "appearance.json").read_text())
    palette = json.loads((out / "palette.json").read_text())
    terminal = terminal_palette.resolved(terminal_dir)
    mono = app["profile"]["fonts"]["mono"]
    mode = (out / "mode").read_text().strip()
    bg, fg = palette["background"], palette["onBackground"]
    sidebar, bar = palette["surfaceContainerLow"], palette["surfaceContainerLowest"]
    popup = palette["surfaceContainer"]
    primary = palette["primary"]
    line = blend(bg, primary, .07)
    selection = blend(bg, primary, .22)
    selected = palette["primaryContainer"]
    accent = ink(primary, bg, sidebar, bar, popup)
    text = ink(fg, bg, sidebar, bar, popup)
    muted = ink(palette["onSurfaceVariant"], bg, sidebar, bar, popup)
    colors = {}

    def paint(value, keys):
        colors.update(dict.fromkeys(keys.split(), value))

    paint(bg, """editor.background tab.activeBackground breadcrumb.background
          panel.background input.background dropdown.background""")
    paint(bar, """titleBar.activeBackground titleBar.inactiveBackground activityBar.background
          editorGroupHeader.tabsBackground tab.inactiveBackground statusBar.noFolderBackground""")
    paint(sidebar, """sideBar.background notificationCenterHeader.background
          editorWidget.background editorSuggestWidget.background editorHoverWidget.background""")
    paint(popup, """sideBarSectionHeader.background quickInput.background notifications.background
          list.hoverBackground menu.background button.secondaryBackground""")
    paint(text, """foreground icon.foreground titleBar.activeForeground sideBar.foreground
          sideBarSectionHeader.foreground editor.foreground tab.activeForeground
          statusBar.noFolderForeground input.foreground dropdown.foreground menu.foreground
          button.secondaryForeground editorWidget.foreground editorSuggestWidget.foreground
          editorHoverWidget.foreground quickInput.foreground notifications.foreground list.hoverForeground""")
    paint(muted, """descriptionForeground titleBar.inactiveForeground activityBar.inactiveForeground
          tab.inactiveForeground breadcrumb.foreground input.placeholderForeground panelTitle.inactiveForeground""")
    paint(palette["outlineVariant"], """activityBar.border titleBar.border sideBar.border panel.border
          statusBar.border tab.border editorGroup.border editorGroupHeader.tabsBorder
          editorIndentGuide.background1 notifications.border editorWidget.border editorHoverWidget.border
          editorSuggestWidget.border dropdown.border menu.border""")
    paint(palette["outline"], "input.border editorIndentGuide.activeBackground1 scrollbarSlider.background")
    paint(muted, "scrollbarSlider.hoverBackground commandCenter.foreground commandCenter.inactiveForeground")
    paint(sidebar, "commandCenter.background")
    paint(popup, "commandCenter.activeBackground")
    paint(text, "commandCenter.activeForeground")
    paint(primary, """focusBorder activityBar.activeBorder panelTitle.activeBorder tab.activeBorderTop
          editorCursor.foreground progressBar.background scrollbarSlider.activeBackground
          badge.background activityBarBadge.background button.background statusBar.background
          statusBarItem.remoteBackground""")
    paint(accent, """activityBar.foreground sideBarTitle.foreground list.highlightForeground
          textLink.foreground panelTitle.activeForeground editorLineNumber.activeForeground
          breadcrumb.focusForeground inputOption.activeBorder""")
    paint(ink(palette["onPrimary"], primary), """badge.foreground activityBarBadge.foreground
          button.foreground statusBar.foreground statusBarItem.remoteForeground""")
    hover = "#ffffff" if luminance(primary) > luminance(colors["button.foreground"]) else "#000000"
    paint(blend(primary, hover, .12), "button.hoverBackground")
    paint(palette["tertiary"], "statusBar.debuggingBackground")
    paint(ink(palette["onTertiary"], palette["tertiary"]), "statusBar.debuggingForeground")
    paint(selected, """list.activeSelectionBackground list.focusBackground list.inactiveSelectionBackground
          menu.selectionBackground quickInputList.focusBackground editorSuggestWidget.selectedBackground
          banner.background statusBarItem.prominentBackground statusBarItem.hoverBackground""")
    paint(ink(palette["onPrimaryContainer"], selected), """list.activeSelectionForeground
          list.focusForeground list.inactiveSelectionForeground menu.selectionForeground
          quickInputList.focusForeground editorSuggestWidget.selectedForeground
          banner.foreground statusBarItem.prominentForeground statusBarItem.hoverForeground""")
    paint(ink(primary, selected), "banner.iconForeground")
    paint(line, "editor.lineHighlightBackground")
    paint(ink(palette["error"], bg, sidebar),
          "errorForeground editorError.foreground gitDecoration.deletedResourceForeground")
    paint(ink(palette["tertiary"], bg, sidebar),
          "gitDecoration.addedResourceForeground gitDecoration.untrackedResourceForeground")
    paint(ink(palette["secondary"], bg, sidebar), "gitDecoration.modifiedResourceForeground")
    paint(selection, "editor.selectionBackground")
    paint(ink(fg, selection), "editor.selectionForeground")
    paint(blend(bg, primary, .15), "editor.inactiveSelectionBackground")
    # Selected text can retain syntax colors even with editor.selectionForeground set.
    def syntax(color):
        return ink(color, bg, line, selection)

    paint(syntax(palette["outline"]), "editorLineNumber.foreground")

    # Map both TextMate groups and language server tokens. Leave custom scopes,
    # language-specific selectors and the user's highlighting switch alone.
    keyword, function, string = (
        syntax(palette[role]) for role in ("primary", "secondary", "tertiary")
    )
    number = syntax(blend(palette["secondary"], palette["tertiary"], .5))
    tokens = dict(comments=colors["editorLineNumber.foreground"], keywords=keyword,
                  functions=function, strings=string, numbers=number, variables=syntax(fg),
                  types=syntax(blend(primary, palette["secondary"], .5)))
    rules = {}
    for group, selectors in {
        "types": "type class enum interface struct typeParameter namespace",
        "functions": "function method", "variables": "parameter variable property",
        "keywords": "keyword modifier", "numbers": "number enumMember variable.readonly",
        "strings": "string", "comments": "comment",
    }.items():
        for selector in selectors.split():
            rules[selector] = {"foreground": tokens[group]}
    for level, color in enumerate((keyword, function, string) * 2, 1):
        colors[f"editorBracketHighlight.foreground{level}"] = color

    for key, source in {
        "terminal.background": "background", "terminal.foreground": "foreground",
        "terminal.selectionForeground": "selection_foreground",
        "terminal.selectionBackground": "selection_background", "terminalCursor.foreground": "cursor",
    }.items():
        colors[key] = terminal[source]
    colors["terminalCursor.background"] = terminal.get("cursor_text_color", terminal["background"])
    for index in range(16):
        name = ("Bright" if index >= 8 else "") + terminal_palette.ANSI_NAMES[index % 8]
        colors["terminal.ansi" + name] = terminal[f"color{index}"]

    settings = {
        "workbench.colorTheme": {"light": "Light Modern", "dark": "Dark Modern"}[mode],
        "workbench.colorCustomizations": colors,
        "editor.tokenColorCustomizations": tokens,
        "editor.semanticTokenColorCustomizations": {"rules": rules},
        "editor.fontFamily": f"'{mono}', 'Fira Code', monospace",
        "terminal.integrated.fontFamily": mono,
    }
    if app.get("style") == "pixel":
        settings["workbench.productIconTheme"] = "atlas-pixel"
        paint(palette["tertiary"], "tab.activeBorderTop")
        paint(primary, "sideBar.border panel.border")
    (out / "vscodium.json").write_text(json.dumps(settings, indent=2) + "\n")
