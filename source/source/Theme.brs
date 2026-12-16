' Material 3 for TV (Dark Tonal Theme — Cool Midnight Slate & Sky Blue)
' Shared color tokens, asset URIs, font helpers, and global RSGPalette configuration.

function M3_GetTheme() as Object
    return {
        surface: "#111318",
        surfaceContainerLow: "#191C22",
        surfaceContainer: "#1D2026",
        surfaceContainerHigh: "#252932",
        primary: "#A8C7FA",
        onPrimary: "#062E6F",
        primaryContainer: "#284777",
        onPrimaryContainer: "#D3E3FD",
        onSurface: "#E2E2E9",
        onSurfaceVariant: "#C4C6D0",
        outlineVariant: "#353942",
        destructiveContainer: "#3B2326",
        onDestructiveContainer: "#F2B8B5",
        live: "#E53935",
        error: "#E53935",
        success: "#6DD58C",
        oledBlack: "#000000"
    }
end function

function M3_GetAssets() as Object
    return {
        card24: "pkg:/images/m3/m3_card_24.9.png",
        row16: "pkg:/images/m3/m3_row_16.9.png",
        row16Outline: "pkg:/images/m3/m3_row_16_outline.9.png",
        pill: "pkg:/images/m3/m3_pill.9.png",
        pillOutline: "pkg:/images/m3/m3_pill_outline.9.png",
        circle: "pkg:/images/m3/m3_circle.png",
        cornerMask16: "pkg:/images/m3/m3_corner_mask_16.9.png",
        fontRegular: "pkg:/fonts/Roboto-Regular.ttf",
        fontBold: "pkg:/fonts/Roboto-Bold.ttf",
        fontClock: "pkg:/fonts/BitcountPropSingle-Regular.ttf"
    }
end function

function M3_CreateFont(size as Integer, isBold = false as Boolean) as Object
    assets = M3_GetAssets()
    fontNode = createObject("roSGNode", "Font")
    if isBold
        fontNode.uri = assets.fontBold
    else
        fontNode.uri = assets.fontRegular
    end if
    fontNode.size = size
    return fontNode
end function

sub M3_ApplyDialogPalette(scene as Object)
    if scene = invalid then return

    palette = createObject("roSGNode", "RSGPalette")
    palette.colors = {
        DialogBackgroundColor: "0x1D2026FF",
        DialogItemColor: "0xE2E2E9FF",
        DialogTextColor: "0xC4C6D0FF",
        DialogFocusColor: "0xA8C7FAFF",
        DialogFocusItemColor: "0x062E6FFF",
        DialogSecondaryTextColor: "0xC4C6D0FF",
        DialogSecondaryItemColor: "0x252932FF",
        DialogInputFieldColor: "0x252932FF",
        DialogKeyboardColor: "0x191C22FF",
        DialogFootprintColor: "0x284777FF"
    }
    scene.palette = palette
end sub
