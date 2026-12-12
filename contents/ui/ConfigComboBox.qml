/*
 * Config ComboBox preset shared by the settings pages. Three defaults every config
 * combo wants, set here instead of repeated on each one:
 *   - wheelEnabled: false — scroll-over never changes the value.
 *   - its tooltip (the call site's ToolTip.text) after the usual delay, and never
 *     while the list is open (`!down`): a combo near the top of a page has no room
 *     for it above, so it showed below, over the list.
 *   - popup.width — as wide as the widest option needs, and never narrower than the
 *     field. The list's own items say what they need (content plus padding), so no
 *     text is measured here. That leaves out the desktop style's own fit, which
 *     counts a submenu arrow (32 px) on every item even where none shows, and a
 *     floor of 8 gridUnits per item. The scrollbar's room is added only while the
 *     list scrolls, as the binding follows the list's padding. Styles whose list
 *     isn't a Menu fall back to an estimate from the longest option's length.
 *     Sized lazily on first open (`onDownChanged`) rather than via a top-level
 *     `popup.width:` binding (which eagerly instantiates every combo's Popup at page
 *     load), and again after a model or font change.
 * Inherits ComboBox, so `model`, `textRole`, `currentIndex`, `onActivated`, etc.
 * (and any cfg_* binding) work unchanged; each call site keeps its own value
 * wiring and just drops the repeated lines.
 * Copyright 2026  pku188, bvlthvzvr — SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami

ComboBox {
    id: combo
    wheelEnabled: false
    ToolTip.visible: hovered && !down && ToolTip.text.length > 0
    ToolTip.delay: Kirigami.Units.toolTipDelay

    property bool _popupSized: false
    // the widest option's item width, padding included (see widestOption)
    property real _optionsWidth: 0
    onModelChanged: _popupSized = false
    onFontChanged: _popupSized = false
    onDownChanged: {
        if (!down || _popupSized || !popup) return;
        _popupSized = true;
        _optionsWidth = widestOption();
        if (_optionsWidth > 0) {
            popup.width = Qt.binding(() => Math.max(combo.width,
                Math.ceil(combo._optionsWidth + combo.popup.leftPadding + combo.popup.rightPadding)));
            return;
        }
        var est = (model && model.length)
            ? longestText(model, textRole).length * Kirigami.Units.gridUnit * 0.38
              + Kirigami.Units.gridUnit * 3
            : implicitWidth;
        popup.width = Math.max(width, Math.ceil(est));
    }

    // What the widest item in the list needs: its content (the label and the style's
    // spacers) plus its padding, and a submenu arrow only where one shows. 0 when the
    // list has no items to ask (a style whose list isn't a Menu).
    function widestOption() {
        if (typeof popup.itemAt !== "function") return 0;
        var w = 0;
        for (var i = 0; i < popup.count; ++i) {
            var it = popup.itemAt(i);
            if (!it) continue;
            w = Math.max(w, it.implicitContentWidth + it.leftPadding + it.rightPadding
                            + (it.arrow && it.arrow.visible ? it.arrow.width : 0));
        }
        return w;
    }

    function longestText(items, role) {
        var s = "";
        for (var i = 0; i < items.length; ++i) {
            var t = "" + (role ? items[i][role] : items[i]);
            if (t.length > s.length) s = t;
        }
        return s;
    }
}
