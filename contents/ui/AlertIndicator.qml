/*
 * Severe-weather alert indicator — a severity-coloured warning mark (its own SVG,
 * contents/icons/alert.svg) shown beside the location in the header when the alert
 * feed has an active alert. In plain mode it is the mark alone, as large as the
 * toolbar's icons (Appearance → Common → Toolbar icon size). In badge mode
 * (`badge: true`, the card layout's header — FullView) it becomes a chip like the
 * reference header shows: a fully-rounded plate tinted with the severity colour,
 * carrying the warning glyph and the word "Alert" in that same colour.
 *
 * Hover shows the full alert headline + description: its text selectable (and
 * copied as it is selected, for a middle-click paste), its web addresses links that
 * open in the browser.
 *
 * That tooltip is an item drawn in the view's WeatherToolbar, placed under the mark,
 * not a QQC2 ToolTip: those rely on Qt flipping them below a control in the popup's
 * top row, which fails when Qt's idea of the window size goes wrong, and the tooltip
 * then lands on the top row's buttons and takes their clicks (see TopRowTooltip). It
 * keeps the look of the ToolTip it was, declared here: the desktop style's
 * (org/kde/desktop/ToolTip.qml), as the Detailed view's element tooltips have. Like a
 * popup, it keeps the presses, wheel turns and hover over it from what is under it.
 * Copyright 2026  pku188, bvlthvzvr — SPDX-License-Identifier: GPL-2.0-or-later
 */
// the tooltip's Component reaches this file's ids
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Window
import org.kde.kirigami as Kirigami

Item {
    id: indicator

    property var weatherRoot
    // the view's WeatherToolbar, which the tooltip is drawn in, above the rest of the view
    property Item toolbar: null
    readonly property var alert: weatherRoot ? weatherRoot.topAlert : null
    // the toolbar glyphs' size
    property int size: weatherRoot ? weatherRoot.toolbarIconSize : 24
    // Badge mode: the severity-tinted chip with the glyph and an "Alert" label
    // (the card layout's header). Off: the bare severity-coloured mark.
    property bool badge: false

    visible: weatherRoot && weatherRoot.showAlerts && alert !== null
    // The severity colour: the mark's own in plain mode; the chip's tint, glyph and
    // label colour in badge mode.
    readonly property color severityColor: (weatherRoot && alert) ? weatherRoot.alertColor(alert.severity)
                                                                  : "transparent"

    // The chip's geometry: the label a step under the location text (the reference's
    // "Alert" is smaller than "Saginaw"), the glyph the label's height, fully-rounded
    // ends with room around them.
    readonly property int badgeFontPx: Math.round((weatherRoot ? weatherRoot.locationFontSize : 26) * 0.7)
    readonly property int badgeGlyphPx: Math.round(badgeFontPx * 1.2)
    readonly property int badgePadH: Kirigami.Units.largeSpacing
    readonly property int badgePadV: Kirigami.Units.smallSpacing

    implicitWidth: badge ? Math.ceil(badgeRow.implicitWidth) + badgePadH * 2 : size
    implicitHeight: badge ? badgeRow.implicitHeight + badgePadV * 2 : size

    // Plain mode: the mark alone, the exact toolbar size, not snapped to 16/22/32.
    Kirigami.Icon {
        visible: !indicator.badge
        anchors.fill: parent
        source: Qt.resolvedUrl("../icons/alert.svg")
        isMask: true
        color: indicator.severityColor
        roundToIconSize: false
    }

    // Badge mode: the chip's plate, and the glyph + label row centred on it.
    Rectangle {
        visible: indicator.badge
        anchors.fill: parent
        radius: height / 2
        color: Qt.rgba(indicator.severityColor.r, indicator.severityColor.g,
                       indicator.severityColor.b, 0.18)
    }

    Row {
        id: badgeRow
        visible: indicator.badge
        anchors.centerIn: parent
        spacing: Kirigami.Units.smallSpacing
        Kirigami.Icon {
            source: Qt.resolvedUrl("../icons/alert.svg")
            isMask: true
            color: indicator.severityColor
            width: indicator.badgeGlyphPx
            height: width
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: i18nc("the alert badge in the Forecast header", "Alert")
            color: indicator.severityColor
            font.pixelSize: indicator.badgeFontPx
        }
    }

    HoverHandler { id: hov }

    // Hovering the icon OR the tooltip keeps it up (so a tooltip that lands over
    // the small icon doesn't steal the hover and flicker). Visibility is driven
    // imperatively with two timers: a short SHOW delay, and a small HIDE grace so
    // the instant with neither hovered — crossing the gap from the icon onto the
    // tooltip — doesn't blink it off. The tooltip is only built on the first hover.
    property bool _tipHovered: false
    property bool _tipShown: false
    readonly property bool _wantTip: (hov.hovered || _tipHovered) && indicator.alert !== null
    on_WantTipChanged: {
        if (_wantTip) { tipLoader.active = true; hideTimer.stop(); showTimer.restart(); }
        else          { showTimer.stop(); hideTimer.restart(); }
    }
    Timer { id: showTimer; interval: 150; onTriggered: indicator._tipShown = true }
    Timer { id: hideTimer; interval: 130; onTriggered: indicator._tipShown = false }

    // At once, with the popup closing or the layout switching away, and on Escape.
    function _hideTip() {
        showTimer.stop();
        hideTimer.stop();
        _tipShown = false;
        // a hidden item's hover handler may not hear the pointer leave
        _tipHovered = false;
    }
    readonly property bool _onScreen: Window.visibility !== Window.Hidden
    on_OnScreenChanged: if (!_onScreen) _hideTip()
    onVisibleChanged: if (!visible) _hideTip()
    Connections {
        target: indicator.weatherRoot
        function onEscapePressed() { indicator._hideTip(); }
    }

    // The alert's text as rich text: the rest escaped, the line breaks kept, and each
    // web address a link in `linkColor` (the punctuation that ends a sentence after one
    // left out).
    function _richDetail(t, linkColor) {
        var esc = String(t).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
        esc = esc.replace(/(https?:\/\/[^\s<>"]*[^\s<>".,;:!?)\]'])/g,
                          '<a href="$1" style="color:' + linkColor + '">$1</a>');
        return esc.replace(/\n/g, "<br>");
    }
    readonly property string _detail: weatherRoot ? weatherRoot.alertDetail() : ""

    Loader {
        id: tipLoader
        parent: indicator.toolbar ? indicator.toolbar : indicator
        z: 101   // over the top-row tooltip's (100)
        active: false
        sourceComponent: Item {
            id: tip
            // the desktop style's ToolTip: 6 px inside the window, 6 px padding, 3 px
            // under the mark
            readonly property int margin: 6
            readonly property int pad: 6
            readonly property int gap: 3
            // The bounds the tooltip must stay inside: the view the loader is drawn
            // in — the popup's surface clips the tooltip at the widget's edge, and a
            // desktop widget's window is the whole screen, so clamping to the window
            // alone let a tooltip centred on the alert mark run off the widget's left
            // edge, where the surface cut it off. With no toolbar (the loader parented
            // to the mark itself), the window is the only bound.
            readonly property Item host: indicator.toolbar && indicator.toolbar.parent
                                         ? indicator.toolbar.parent : null
            readonly property real boundsWidth: host ? host.width
                : (indicator.Window.width > 0 ? indicator.Window.width : Kirigami.Units.gridUnit * 40)
            readonly property real boundsHeight: host ? host.height
                : (indicator.Window.height > 0 ? indicator.Window.height : Kirigami.Units.gridUnit * 40)
            property point windowOrigin: Qt.point(0, 0)
            // the room that leaves the text, across the host and under the mark
            readonly property real roomWidth: boundsWidth - (margin + pad) * 2
            // under the mark to the host's bottom edge (in the loader's own
            // coordinates; the window's bottom when there is no host)
            readonly property real roomHeight: (host ? 0 : windowOrigin.y) + boundsHeight
                                               - y - margin - pad * 2
            // its colours: the tooltip's, or the complementary ones on a complementary view
            Kirigami.Theme.colorSet: indicator.Kirigami.Theme.colorSet === Kirigami.Theme.Complementary
                                     ? Kirigami.Theme.Complementary : Kirigami.Theme.Tooltip
            Kirigami.Theme.inherit: false

            visible: indicator._tipShown
            width: Math.ceil(content.width) + pad * 2
            height: Math.ceil(content.height) + pad * 2

            // Under the mark, 3 px from it, centred on it but kept 6 px inside the
            // host (the view), where the surface clips — Qt kept the ToolTip inside
            // the window, which for a desktop widget is far wider than the widget.
            function place() {
                windowOrigin = tipLoader.mapFromItem(null, 0, 0);
                var p = indicator.mapToItem(tipLoader, 0, 0);
                var cx = Math.round(p.x + (indicator.width - width) / 2);
                var lo = margin, hi = boundsWidth - margin - width;
                x = hi < lo ? 0 : Math.max(lo, Math.min(hi, cx));
                y = Math.round(p.y + indicator.height + gap);
            }
            onVisibleChanged: if (visible) place()
            onWidthChanged: if (visible) place()
            MoveWatcher {
                item: tip.visible ? indicator : null
                frame: tipLoader
                onMoved: tip.place()
            }

            // blocking: items under the tooltip don't take the hover too
            HoverHandler {
                blocking: true
                onHoveredChanged: indicator._tipHovered = hovered
            }
            // the presses and wheel turns the text leaves, kept from what is under the box
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onWheel: (wheel) => { wheel.accepted = true; }
            }

            Kirigami.ShadowedRectangle {
                anchors.fill: parent
                radius: Kirigami.Units.cornerRadius
                color: Kirigami.Theme.backgroundColor
                shadow.xOffset: 0
                shadow.yOffset: 4
                shadow.size: 16
                shadow.color: Qt.rgba(0, 0, 0, 0.2)
                border.width: 1
                border.color: Kirigami.ColorUtils.linearInterpolation(color, Kirigami.Theme.textColor, Kirigami.Theme.frameContrast)
            }

            // Capped: width caps the wrap, height caps the box — a long alert scrolls
            // inside the ScrollView instead of running out of the window.
            Item {
                id: content
                x: tip.pad
                y: tip.pad
                width: Math.max(Kirigami.Units.gridUnit,
                                Math.min(measure.implicitWidth, Kirigami.Units.gridUnit * 19, tip.roomWidth))
                height: Math.max(Kirigami.Units.gridUnit,
                                 Math.min(tipText.implicitHeight, Kirigami.Units.gridUnit * 22, tip.roomHeight))
                // the text's width on one line, which the wrapped text below can't tell
                Text {
                    id: measure
                    visible: false
                    text: indicator._detail
                    textFormat: Text.PlainText
                    font: tipText.font
                }
                ScrollView {
                    id: tipScroll
                    anchors.fill: parent
                    contentWidth: availableWidth   // vertical scroll only
                    // Selectable, unlike a Label. Long addresses break anywhere rather than
                    // run out of the box.
                    TextEdit {
                        id: tipText
                        width: tipScroll.availableWidth
                        readOnly: true
                        selectByMouse: true
                        textFormat: TextEdit.RichText
                        wrapMode: TextEdit.WrapAtWordBoundaryOrAnywhere
                        text: indicator._richDetail(indicator._detail, Kirigami.Theme.linkColor)
                        font: Kirigami.Theme.defaultFont
                        color: Kirigami.Theme.textColor
                        selectionColor: Kirigami.Theme.highlightColor
                        selectedTextColor: Kirigami.Theme.highlightedTextColor
                        onLinkActivated: (link) => Qt.openUrlExternally(link)
                        HoverHandler { cursorShape: tipText.hoveredLink ? Qt.PointingHandCursor : Qt.IBeamCursor }
                    }
                }
            }
        }
    }
}