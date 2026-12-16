/*
 * Tells when `item` moves in `frame`'s coordinates: when it or any of its parents moves
 * (x, y), up to the first parent it shares with `frame`, or when `item` itself changes
 * size. A position mapped once with mapToItem goes stale on a parent's move, which the
 * item's own x and y don't show. Used by the tooltips the widget places itself, only
 * while one is shown (set `item` to null otherwise: it connects nothing then).
 * Copyright 2026  pku188 — SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick

QtObject {
    id: watcher

    property Item item: null
    property Item frame: null
    signal moved()

    // the items connected to, item first
    property var _watched: []

    onItemChanged: _rewatch()
    onFrameChanged: _rewatch()
    Component.onDestruction: _unwatch()

    function _emitMoved() { watcher.moved(); }

    function _unwatch() {
        for (let i = 0; i < _watched.length; ++i) {
            const a = _watched[i];
            // an item destroyed since has lost its connections already
            try {
                a.xChanged.disconnect(_emitMoved);
                a.yChanged.disconnect(_emitMoved);
                if (i === 0) {
                    a.widthChanged.disconnect(_emitMoved);
                    a.heightChanged.disconnect(_emitMoved);
                }
            } catch (e) {}
        }
        _watched = [];
    }

    function _rewatch() {
        _unwatch();
        if (!item || !frame) return;
        // a move of a parent the frame shares moves both alike: no need to follow it
        var shared = [];
        for (let f = frame; f; f = f.parent) shared.push(f);
        var list = [];
        for (let a = item; a && shared.indexOf(a) < 0; a = a.parent) {
            a.xChanged.connect(_emitMoved);
            a.yChanged.connect(_emitMoved);
            if (a === item) {
                a.widthChanged.connect(_emitMoved);
                a.heightChanged.connect(_emitMoved);
            }
            list.push(a);
        }
        _watched = list;
    }
}
