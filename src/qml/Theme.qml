pragma Singleton
import QtQuick

QtObject {
    readonly property color background: "#101113"
    readonly property color surface: "#17181B"
    readonly property color surfaceHover: "#1D1F23"
    readonly property color surfaceSelected: "#20272A"

    readonly property color textPrimary: "#F2F3F5"
    readonly property color textSecondary: "#9BA0A8"
    readonly property color textMuted: "#55585E"

    readonly property color accent: "#2DD4BF"
    readonly property color accentMuted: "#1E4A46"
    readonly property color warning: "#E0665C"
    readonly property color warningMuted: "#4A2420"
    readonly property color divider: "#232529"

    readonly property string fontDisplay: "Avenir Next"
    readonly property string fontBody: "Helvetica Neue"
    readonly property string fontMono: "Menlo"

    readonly property int spacingXs: 4
    readonly property int spacingSm: 8
    readonly property int spacingMd: 16
    readonly property int spacingLg: 28

    readonly property int radiusSm: 6
    readonly property int radiusPill: 999
}
