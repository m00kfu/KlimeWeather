/*
 * Plain in-scene tooltip for the popup's top-row controls (pin, step arrows,
 * refresh, location, weather source), hosted once inside WeatherToolbar.
 *
 * A QQC2 ToolTip places itself above its parent and relies on
 * QQuickPopupPositioner + QQuickOverlay to flip it below for top-row controls.
 * When Plasma/Qt's overlay geometry goes out of sync, the flip fails and the
 * open QQC2 ToolTip lands across the top row, swallowing clicks until Plasma
 * restarts. Rendering a non-interactive in-scene item placed explicitly below
 * the hovered button and clamped to the window's width sidesteps QQuickOverlay
 * completely and can never intercept pointer events.
 *
 * Looks and behaves like the ToolTip these controls had: the shared one Qt makes for
 * `ToolTip.text`, which in plasmashell comes from Plasma's own Qt Quick Controls style
 * (org/kde/plasma/components/ToolTip.qml), as for the day pills and the Weather
 * Elements; a ToolTip declared in the widget's files gets the desktop style instead
 * (see AlertIndicator). That is: the Plasma theme's tooltip frame with its shadow, the
 * frame's margins as padding, Tooltip colour set, wrap at gridUnit * 14,
 * smallSpacing from the window's edges (not the view's), 3 px from the control,
 * toolTipDelay, longDuration OutCubic fade; shown while its control is hovered.
 * Copyright 2026  pku188 — SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick
import QtQuick.Window
import org.kde.ksvg as KSvg
// Plasma's ToolTip imports it too: without it KSvg doesn't load the current Plasma theme
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

Item {
    id: tip

    // Active hovered control waiting for delay or currently shown.
    property Item target: null
    // Control currently being displayed (kept during fade-out so the box does
    // not jump or clear its text while fading).
    property Item _shownTarget: null
    property bool shown: false
    property string _shownText: ""
    property real _shownX: 0
    property real _shownY: 0

    readonly property int margin: Kirigami.Units.smallSpacing
    readonly property int gap: 3
    readonly property int delay: Kirigami.Units.toolTipDelay
    readonly property bool _onScreen: Window.visibility !== Window.Hidden

    // Live text of the displayed control while shown; frozen during fade-out.
    readonly property string _liveText: shown && _shownTarget && _shownTarget.tipText !== undefined
                                        ? String(_shownTarget.tipText) : ""
    on_LiveTextChanged: {
        if (shown) {
            if (_liveText.length > 0) {
                _shownText = _liveText;
                Qt.callLater(_reposition);
            } else {
                hide();
            }
        }
    }

    function showFor(item) {
        if (!item) { hide(); return; }
        if (target === item && (shown || delayTimer.running)) return;
        target = item;
        shown = false;
        delayTimer.restart();
    }

    // Fades the tooltip out. With an item, only if the tooltip is that item's (shown
    // or waiting for the delay): a control that stops wanting it doesn't hide the one
    // the pointer has moved on to.
    function hide(item) {
        if (item && target !== item) return;
        delayTimer.stop();
        target = null;
        shown = false;
    }

    // Immediate hide with no fade (popup closed or view switched away).
    function dismissImmediate() {
        hide();
        _shownTarget = null;
        fadeAnim.stop();
        tipBox.opacity = 0;
    }

    onShownChanged: {
        fadeAnim.stop();
        fadeAnim.to = shown ? 1.0 : 0.0;
        fadeAnim.start();
    }

    function _targetUsable(item) {
        if (!item || !item.visible) return false;
        var t = item.tipText !== undefined ? String(item.tipText) : "";
        return t.length > 0;
    }

    // the window's width, the room Plasma's ToolTip is kept in
    readonly property real _windowWidth: Window.width > 0 ? Window.width : width

    function _reposition() {
        var it = _shownTarget;
        if (!it || tip.width <= 0) return;
        var pos = it.mapToItem(tip, 0, 0);
        var idealX = Math.round(pos.x + (it.width - tipBox.width) / 2);
        // the window's left edge here (no clip between the view and the window)
        var left = Window.width > 0 ? tip.mapFromItem(null, 0, 0).x : 0;
        _shownX = Math.max(left + margin, Math.min(left + _windowWidth - margin - tipBox.width, idealX));
        _shownY = Math.round(pos.y + it.height + gap);
    }

    Timer {
        id: delayTimer
        interval: tip.delay
        onTriggered: {
            if (!tip._onScreen || !tip.visible || !tip._targetUsable(tip.target)) {
                tip.target = null;
                return;
            }
            if (tipBox.opacity > 0) {
                fadeAnim.stop();
                tipBox.opacity = 0;
            }
            tip._shownTarget = tip.target;
            tip._shownText = String(tip.target.tipText);
            tip._reposition();
            tip.shown = true;
        }
    }

    // Hide cleanly when the popup closes, hides, or switches layouts.
    on_OnScreenChanged: if (!_onScreen) dismissImmediate()
    onVisibleChanged: if (!visible) dismissImmediate()
    onWidthChanged: if (shown) _reposition()
    onHeightChanged: if (shown) _reposition()

    // Follow the shown control when it, or the header around it, moves or resizes.
    MoveWatcher {
        item: tip.shown ? tip._shownTarget : null
        frame: tip
        onMoved: tip._reposition()
    }
    Connections {
        target: tip.shown ? tip._shownTarget : null
        function onVisibleChanged() { if (tip._shownTarget && !tip._shownTarget.visible) tip.hide(); }
    }

    // Plain visual item: zero pointer/wheel handlers, so it can never block clicks.
    Item {
        id: tipBox
        x: tip._shownX
        y: tip._shownY
        // unrounded, as Plasma's ToolTip is: its size to the pixel; at least a grid unit
        // inside the frame's margins, the style's least size
        width: Math.max(Kirigami.Units.gridUnit, contentBox.implicitWidth) + frame.margins.left + frame.margins.right
        height: Math.max(Kirigami.Units.gridUnit, contentBox.implicitHeight) + frame.margins.top + frame.margins.bottom
        visible: opacity > 0
        opacity: 0.0
        onWidthChanged: if (tip.shown) tip._reposition()
        onOpacityChanged: if (opacity === 0 && !tip.shown) tip._shownTarget = null

        NumberAnimation {
            id: fadeAnim
            target: tipBox
            property: "opacity"
            duration: Kirigami.Units.longDuration
            easing.type: Easing.OutCubic
        }

        // the shadow, outside the box by its own margins
        KSvg.FrameSvgItem {
            anchors {
                fill: parent
                topMargin: -margins.top
                leftMargin: -margins.left
                rightMargin: -margins.right
                bottomMargin: -margins.bottom
            }
            imagePath: "solid/widgets/tooltip"
            prefix: "shadow"
            Kirigami.Theme.colorSet: Kirigami.Theme.Tooltip
            Kirigami.Theme.inherit: false
        }
        KSvg.FrameSvgItem {
            id: frame
            anchors.fill: parent
            imagePath: "solid/widgets/tooltip"
            Kirigami.Theme.colorSet: Kirigami.Theme.Tooltip
            Kirigami.Theme.inherit: false
        }

        Item {
            id: contentBox
            x: frame.margins.left
            y: frame.margins.top
            implicitWidth: Math.min(label.maxTextLength, label.contentWidth)
            implicitHeight: label.implicitHeight

            Text {
                id: label
                // Isolate Tooltip colours so high-transparency light-theme overrides on the
                // popup never bleed into the tooltip text.
                Kirigami.Theme.colorSet: Kirigami.Theme.Tooltip
                Kirigami.Theme.inherit: false

                // also kept inside the window, which a narrow popup could make the tighter
                readonly property double maxTextLength: Math.max(40,
                    Math.min(Kirigami.Units.gridUnit * 14,
                             tip._windowWidth - tip.margin * 2 - frame.margins.left - frame.margins.right))

                text: tip._shownText
                textFormat: Text.PlainText
                horizontalAlignment: Text.AlignLeft
                wrapMode: Text.Wrap
                font: Kirigami.Theme.defaultFont
                color: Kirigami.Theme.textColor

                onLineLaidOut: (line) => {
                    if (line.implicitWidth > maxTextLength)
                        line.width = maxTextLength;
                }
            }
        }
    }
}
