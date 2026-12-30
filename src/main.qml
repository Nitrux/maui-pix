// Copyright 2018-2020 Camilo Higuita <milo.h@aol.com>
// Copyright 2018-2020 Nitrux Latinoamericana S.C.
//
// SPDX-License-Identifier: GPL-3.0-or-later


/***
Pix  Copyright (C) 2018  Camilo Higuita
This program comes with ABSOLUTELY NO WARRANTY; for details type `show w'.
This is free software, and you are welcome to redistribute it
under certain conditions; type `show c' for details.

 This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program.  If not, see <http://www.gnu.org/licenses/>.
***/

import QtQuick
import QtCore
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window

import org.mauikit.controls as Maui
import org.mauikit.filebrowsing as FB
import org.mauikit.imagetools as IT
import org.maui.pix as Pix

import "widgets"
import "widgets/views"

Maui.ApplicationWindow
{
    id: root
    property var afterUnlock: null
    property bool closingAfterLock: false

    function accessSafeFolder(callback) {
        if (safeFolder.mountError) {
            root.notify("dialog-error", i18n("Safe Folder"), i18n("Pix could not verify the Safe Folder mount."))
            return
        }
        if (!safeFolder.available) {
            root.notify("dialog-error", i18n("Safe Folder"), i18n("Install gocryptfs and FUSE 3 to use Safe Folder."))
            return
        }
        if (safeFolder.busy || safeFolder.locking)
            return
        if (!safeFolder.locked) {
            if (callback)
                callback()
            return
        }
        safeAuth.createObject(root, {continuation: callback}).open()
    }

    function moveSafeFiles(urls, exporting) {
        if (exporting)
            safeDestination.createObject(root, {sources: urls}).open()
        else
            accessSafeFolder(() => safeFolder.transfer(urls, ""))
    }

    Connections
    {
        target: safeFolder
        function onPrepareLock() {
            if (root.selectionBox.privateSelection)
                root.selectionBox.clear()
        }
        function onSourcesRemoved(urls) {
            if (appView.viewerVisible && urls.includes(appView.pixViewer.currentPicUrl))
                appView.pixViewer.closeRequested()
            const grid = appView.activePixGrid
            if (grid && !grid.safeCollection && grid.list && grid.list !== Pix.Collection.allImagesModel)
                grid.list.rescan()
            Pix.Collection.allImagesModel.rescan()
            if (!root.selectionBox)
                return
            for (const uri of Array.from(root.selectionBox.uris)) {
                if (urls.includes(String(uri)))
                    root.selectionBox.removeAtUri(uri)
            }
        }
        function onWarning(message) {
            root.notify("dialog-warning", i18n("Safe Folder"), message)
        }
        function onFinished(action, error) {
            const next = root.afterUnlock
            root.afterUnlock = null
            if (error.length) {
                root.closingAfterLock = false
                root.notify("dialog-error", i18n("Safe Folder"), error)
                return
            }
            if (action === "unlock" && next && !root.closingAfterLock)
                next()
            if (action === "transfer" || action === "change") {
                root.notify("object-locked", i18n("Safe Folder"), action === "transfer" ? i18n("Move complete.") : i18n("Passphrase changed."))
            }
            if (root.closingAfterLock) {
                root.closingAfterLock = false
                Qt.callLater(() => root.close())
            }
        }
    }

    Component
    {
        id: safeDestination
        FB.FileDialog
        {
            id: destinationDialog
            required property var sources
            singleSelection: true
            Component.onCompleted: {
                browser.settings.onlyDirs = true
                browser.settings.showThumbnails = Qt.binding(() => !safeFolder.contains(browser.currentPath))
            }
            onUrlsSelected: urls => {
                if (urls.length === 1 && !safeFolder.locked)
                    safeFolder.transfer(sources, urls[0])
            }
            onClosed: destroy()
            Connections {
                target: safeFolder
                function onPrepareLock() { destinationDialog.close() }
            }
        }
    }

    Maui.InfoDialog
    {
        id: unverifiedClose
        property bool acknowledged: false
        title: i18n("Close Pix anyway?")
        message: i18n("Pix cannot verify that Safe Folder is locked. Its files may remain accessible after Pix closes.")
        standardButtons: Dialog.Yes | Dialog.Cancel
        onAccepted: {
            acknowledged = true
            root.close()
            acknowledged = false
        }
    }

    Component
    {
        id: safeAuth
        Maui.InfoDialog
        {
            id: auth
            Connections {
                target: safeFolder
                function onPrepareLock() { auth.close() }
            }
            property bool changing: false
            property var continuation: null
            readonly property bool creating: !safeFolder.initialized
            title: changing ? i18n("Change Passphrase") : creating ? i18n("Set up Safe Folder") : i18n("Unlock Safe Folder")
            readonly property string passphraseWarning: i18n("If you forget your passphrase, you may permanently lose access to your files.")
            message: changing ? passphraseWarning : ""
            padding: bottomPadding
            spacing: Maui.Style.space.small
            width: parent ? Math.min(implicitWidth, parent.width - leftMargin - rightMargin) : implicitWidth
            height: parent ? Math.min(implicitHeight, parent.height - topMargin - bottomMargin) : implicitHeight
            Binding
            {
                target: auth.contentItem
                property: "rightPadding"
                value: Maui.Style.contentMargins + auth.contentItem.effectiveScrollBarWidth
            }
            Binding
            {
                target: auth.footer
                property: "padding"
                value: Maui.Style.contentMargins
            }
            standardButtons: Dialog.Apply | Dialog.Cancel
            Component.onCompleted: {
                const button = standardButton(Dialog.Apply)
                button.text = changing ? i18n("Change") : creating ? i18n("Create") : i18n("Unlock")
                button.enabled = Qt.binding(() => !safeFolder.busy && secret.text.length > 0
                    && (!changing || currentSecret.text.length > 0)
                    && (!(creating || changing) || (secret.text.length >= 12 && secret.text === confirmSecret.text)))
            }
            onOpened: (changing ? currentSecret : secret).forceActiveFocus()
            onApplied: {
                confirmSecret.clear()
                root.afterUnlock = continuation
                safeFolder.authenticate(changing ? currentSecret.text : secret.text, changing ? secret.text : "")
                close()
            }
            onAboutToHide: {
                currentSecret.clear()
                secret.clear()
                confirmSecret.clear()
            }
            onClosed: destroy()

            Maui.FlexSectionItem
            {
                Layout.fillWidth: true
                visible: auth.creating && !auth.changing
                flat: false
                iconSource: "emblem-warning"
                label1.text: i18n("Keep your passphrase safe")
                label2.text: auth.passphraseWarning
                label2.wrapMode: Text.Wrap
            }

            Maui.FlexSectionItem
            {
                Layout.fillWidth: true
                visible: auth.creating && !auth.changing
                flat: false
                iconSource: "emblem-warning"
                label1.text: i18n("Protecting your privacy")
                label2.text: i18n("Moving files to Safe Folder may leave behind previously generated thumbnails, search index entries, or copies created by other applications.")
                label2.wrapMode: Text.Wrap
            }

            Maui.FlexSectionItem
            {
                flat: true
                wide: false
                leftPadding: auth.padding
                rightPadding: auth.padding
                visible: auth.changing
                label1.text: i18n("Current passphrase")
                label2.text: i18n("Enter the passphrase you use to unlock Safe Folder.")
                Maui.PasswordField
                {
                    id: currentSecret
                    Layout.fillWidth: true
                    inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoAutoUppercase
                    echoMode: TextInput.Password
                }
            }

            Maui.FlexSectionItem
            {
                flat: true
                wide: false
                leftPadding: auth.padding
                rightPadding: auth.padding
                label1.text: i18n("Passphrase")
                label2.text: auth.creating || auth.changing ? i18n("Use a unique passphrase of at least 12 characters.") : i18n("Enter your Safe Folder passphrase.")
                Maui.PasswordField
                {
                    id: secret
                    Layout.fillWidth: true
                    inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoAutoUppercase
                    echoMode: TextInput.Password
                }
            }

            Maui.FlexSectionItem
            {
                flat: true
                wide: false
                leftPadding: auth.padding
                rightPadding: auth.padding
                visible: auth.creating || auth.changing
                label1.text: i18n("Confirm passphrase")
                label2.text: i18n("Enter the same passphrase again.")
                Maui.PasswordField
                {
                    id: confirmSecret
                    Layout.fillWidth: true
                    inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoAutoUppercase
                    echoMode: TextInput.Password
                }
            }
        }
    }

    onClosing: close => {
        if (safeFolder.canClose(unverifiedClose.acknowledged))
            return
        close.accepted = false
        closingAfterLock = safeFolder.busy
        if (!closingAfterLock && safeFolder.mountError)
            unverifiedClose.open()
    }

    title: initData

    color: "transparent"
    background: null

    readonly property bool fullScreen : root.visibility === Window.FullScreen
    readonly property bool fullScreenToolbarAutoHide: viewerSettings.autoHideFullscreenToolbar && fullScreen && appView.viewerVisible
    readonly property bool fullScreenToolbarVisible: !fullScreenToolbarAutoHide || _fullScreenTopRevealArea.containsMouse
    property real fullScreenToolbarOpacity: fullScreenToolbarVisible ? 1 : 0
    readonly property alias selectionBox : _selectionBar
    readonly property alias commonOverflowMenuComponent: _commonOverflowMenuComponent
    property bool selectionMode : false
    property bool browserSearchExpanded: false
    property string browserSearchText: ""
    readonly property bool verticallyBiasedLayout: root.height > root.width * 1.15
    readonly property bool useSplitToolBars: !appView.viewerVisible && !appView.editorVisible && root.width < Maui.Style.units.gridUnit * 50
    readonly property var previewSizes: ({small: 72,
                                             medium: 90,
                                             large: 120,
                                             extralarge: 160})
    readonly property int minimumDeterministicPreviewSize: 48
    readonly property string browserSearchPlaceholder: appView.tagsVisible
                                                       ? (appView.tagsFilterActive ? i18n("Search pictures") : i18n("Search tags"))
                                                       : (appView.collectionsVisible
                                                          ? (appView.collectionsFolderActive ? i18n("Search pictures") : i18n("Search collections"))
                                                          : i18n("Search pictures"))
    readonly property real viewerFooterInset: footerControlsVisible
                                              ? _shellPage.footerContainer.implicitHeight + 2 * _shellPage.footerMargins
                                              : 0
    readonly property bool footerControlsVisible: verticallyBiasedLayout
                                                  && !appView.editorVisible
                                                  && appView.viewerVisible

    Settings
    {
        id: browserSettings
        category: "Browser"
        property bool showLabels : false
        property bool fitPreviews : false
        property bool autoReload: true
        property string previewSizePreset : "medium"
        property int previewSize: 0
        property string sortBy : "modified"
        property int sortOrder: Qt.DescendingOrder
        property bool gpsTags : false
        property string lastUsedTag
    }

    Settings
    {
        id: viewerSettings
        property bool tagBarVisible : true
        property bool autoHideFullscreenToolbar: false
        property bool previewBarVisible : false
        property bool enableOCR: Maui.Handy.isLinux
        property int ocrConfidenceThreshold: 40
        property int ocrBlockType : 0
        property int ocrSelectionType: 0
        property bool ocrPreprocessing : false
        property int ocrSegMode: IT.OCR.Auto

        property int slideshowInterval: 5  // seconds per image
        property bool slideshowLoop: true
    }

    Component
    {
        id: _shortcutsDialogComponent
        ShortcutsDialog
        {
            onClosed:
            {
                appView.restoreActiveRouteFocus()
                destroy()
            }
        }
    }

    Component
    {
        id: _browserSearchFieldComponent

        Maui.SearchField
        {
            enabled: appView.browserSearchVisible
            placeholderText: browserSearchPlaceholder

            Component.onCompleted: text = root.browserSearchText

            onTextChanged:
            {
                if (root.browserSearchText !== text)
                    root.browserSearchText = text

                if (text.length === 0)
                    clearBrowserSearch()
                else
                    applyBrowserSearch(text)
            }

            onCleared:
            {
                root.browserSearchText = ""
                clearBrowserSearch()
            }

            Keys.priority: Keys.AfterItem
            Keys.onReturnPressed: event.accepted = true
            Keys.onEscapePressed:
            {
                root.resetToolbarSearch()
                root.browserSearchExpanded = false
            }
        }
    }

    component OverflowMenu: Maui.ToolButtonMenu
    {
        property Menu sortMenu: null
        readonly property MenuSeparator _sortSeparator: MenuSeparator {}

        icon.name: "overflow-menu"

        Component.onCompleted:
        {
            if (sortMenu)
            {
                menu.insertMenu(0, sortMenu)
                menu.insertItem(1, _sortSeparator)
            }
        }

        MenuItem
        {
            text: i18n("Shortcuts")
            icon.name: "configure-shortcuts"
            onTriggered: openShortcutsDialog()
        }

        MenuItem
        {
            text: i18n("Settings")
            icon.name: "settings-configure"
            onTriggered: openSettingsDialog()
        }

        MenuItem
        {
            text: i18n("About")
            icon.name: "documentinfo"
            onTriggered: Maui.App.aboutDialog()
        }
    }

    Component
    {
        id: _commonOverflowMenuComponent
        OverflowMenu {}
    }

    Component
    {
        id: _emptySortHeader
        Item
        {
            implicitWidth: 0
            implicitHeight: 0
            visible: false
        }
    }

    Component
    {
        id: _browserSortOverflowMenuComponent

        OverflowMenu
        {
            sortMenu: Menu
            {
                title: i18n("Sort")
                icon.name: "view-sort"
                Maui.Controls.component: _emptySortHeader

                MenuItem
                {
                    text: i18n("Title")
                    checked: browserSettings.sortBy === "title"
                    checkable: true
                    autoExclusive: true
                    onTriggered: browserSettings.sortBy = "title"
                }

                MenuItem
                {
                    text: i18n("Modified")
                    checked: browserSettings.sortBy === "modified"
                    checkable: true
                    autoExclusive: true
                    onTriggered: browserSettings.sortBy = "modified"
                }

                MenuItem
                {
                    text: i18n("Size")
                    checked: browserSettings.sortBy === "size"
                    checkable: true
                    autoExclusive: true
                    onTriggered: browserSettings.sortBy = "size"
                }

                MenuItem
                {
                    text: i18n("Date")
                    checked: browserSettings.sortBy === "date"
                    checkable: true
                    autoExclusive: true
                    onTriggered: browserSettings.sortBy = "date"
                }

                MenuSeparator {}

                MenuItem
                {
                    text: i18n("Ascending")
                    icon.name: "view-sort-ascending"
                    checked: browserSettings.sortOrder === Qt.AscendingOrder
                    checkable: true
                    autoExclusive: true
                    onTriggered: browserSettings.sortOrder = Qt.AscendingOrder
                }

                MenuItem
                {
                    text: i18n("Descending")
                    icon.name: "view-sort-descending"
                    checked: browserSettings.sortOrder === Qt.DescendingOrder
                    checkable: true
                    autoExclusive: true
                    onTriggered: browserSettings.sortOrder = Qt.DescendingOrder
                }
            }
        }
    }

    Component
    {
        id: _tagsSortOverflowMenuComponent

        OverflowMenu
        {
            sortMenu: Menu
            {
                title: i18n("Sort")
                icon.name: "view-sort"
                Maui.Controls.component: _emptySortHeader

                MenuItem
                {
                    text: i18n("Name (A-Z)")
                    checked: currentBrowserSortIndex() === 0
                    checkable: true
                    autoExclusive: true
                    onTriggered: applyBrowserSort(0)
                }

                MenuItem
                {
                    text: i18n("Name (Z-A)")
                    checked: currentBrowserSortIndex() === 1
                    checkable: true
                    autoExclusive: true
                    onTriggered: applyBrowserSort(1)
                }

                MenuItem
                {
                    text: i18n("Date (newest)")
                    checked: currentBrowserSortIndex() === 2
                    checkable: true
                    autoExclusive: true
                    onTriggered: applyBrowserSort(2)
                }

                MenuItem
                {
                    text: i18n("Date (oldest)")
                    checked: currentBrowserSortIndex() === 3
                    checkable: true
                    autoExclusive: true
                    onTriggered: applyBrowserSort(3)
                }
            }
        }
    }

    Maui.WindowBlur
    {
        view: root
        geometry: Qt.rect(0, 0, root.width, root.height)
        windowRadius: Maui.Style.radiusV
        enabled: true
    }

    Rectangle
    {
        anchors.fill: parent
        color: Maui.Theme.backgroundColor
        opacity: 0.76
        radius: Maui.Style.radiusV
        border.color: Qt.rgba(1, 1, 1, 0)
        border.width: 1
    }

    Behavior on fullScreenToolbarOpacity
    {
        NumberAnimation
        {
            duration: 180
            easing.type: Easing.InOutQuad
        }
    }

    MouseArea
    {
        id: _fullScreenTopRevealArea
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.max(Maui.Style.units.gridUnit * 4, _shellPage.headBar.height + Maui.Style.space.big)
        acceptedButtons: Qt.NoButton
        hoverEnabled: true
        enabled: fullScreenToolbarAutoHide
        visible: enabled
        z: 1200
    }

    Maui.Page
    {
        id: _shellPage
        anchors.fill: parent
        background: null
        headBar.visible: !appView.editorVisible && (!fullScreenToolbarAutoHide || fullScreenToolbarOpacity > 0.01)
        headBar.enabled: fullScreenToolbarOpacity > 0.01
        headBar.opacity: fullScreenToolbarOpacity
        headBar.forceCenterMiddleContent: appView.browserSearchVisible && (root.useSplitToolBars || root.browserSearchExpanded)
        headBar.preferredHeight: Maui.Style.rowHeightAlt
        headBar.topPadding: Maui.Style.defaultPadding
        headBar.bottomPadding: Maui.Style.defaultPadding
        altHeader: appView.viewerVisible && Maui.Handy.isMobile
        floatingHeader: appView.viewerVisible
        autoHideHeader: appView.viewerVisible && !root.fullScreen && appView.pixViewer.viewer.imageZooming
        headerMargins: Maui.Style.contentMargins
        footerMargins: Maui.Style.contentMargins
        floatingFooter: root.useSplitToolBars || root.footerControlsVisible

        readonly property Item toolbarFlickable: {
            let item = headBar.layout
            while (item && item !== headBar) {
                if (typeof item.contentX === "number" && typeof item.contentWidth === "number")
                    return item
                item = item.parent
            }
            return null
        }

        // Keep the empty middle section out of the toolbar scroll range.
        readonly property bool emptyToolbarMiddle: appView.viewerVisible
                                                   || (!appView.editorVisible && !root.useSplitToolBars && !headBar.forceCenterMiddleContent)

        Binding
        {
            target: _shellPage.toolbarFlickable ? _shellPage.toolbarFlickable.parent : null
            property: "contentWidth"
            when: _shellPage.emptyToolbarMiddle && _shellPage.toolbarFlickable !== null
            value: _shellPage.headBar.layout.Layout.minimumWidth
            restoreMode: Binding.RestoreBindingOrValue
        }

        Binding
        {
            target: _shellPage.headBar.middleLayout.parent.Layout
            property: "preferredWidth"
            when: _shellPage.emptyToolbarMiddle
            value: 0
            restoreMode: Binding.RestoreBindingOrValue
        }

        Shortcut
        {
            sequence: "Ctrl+,"
            onActivated: openSettingsDialog()
        }

        Shortcut
        {
            sequence: "Ctrl+/"
            onActivated: openShortcutsDialog()
        }

        Shortcut
        {
            sequence: "Ctrl+Home"
            onActivated: showGallery()
        }

        Shortcut
        {
            sequence: "Space"
            enabled: appView.activePixGridItemUrl.length > 0 && !appView.activePixGrid.safeCollection
            onActivated: getFileInfo(appView.activePixGridItemUrl)
        }

        Shortcut
        {
            sequence: "Ctrl+S"
            enabled: appView.viewerVisible && appView.pixViewer.currentPicUrl.length > 0
            onActivated: saveAs([appView.pixViewer.currentPicUrl])
        }

        Shortcut
        {
            sequence: "Ctrl+S"
            enabled: !appView.viewerVisible && appView.activePixGridItemUrl.length > 0
            onActivated: appView.selectCurrentGridItem()
        }

        Shortcut
        {
            sequence: "Ctrl+F"
            enabled: appView.viewerVisible
            onActivated: root.fullScreen ? root.showNormal() : root.showFullScreen()
        }

        Shortcut
        {
            sequence: "S"
            enabled: appView.viewerVisible
            onActivated: appView.pixViewer.slideshowActive = !appView.pixViewer.slideshowActive
        }

        Shortcut
        {
            sequence: "Ctrl+="
            enabled: !appView.viewerVisible && !appView.editorVisible
            onActivated: setNextPreviewSize()
        }

        Shortcut
        {
            sequence: "Ctrl+-"
            enabled: !appView.viewerVisible && !appView.editorVisible
            onActivated: setPreviousPreviewSize()
        }

        headBar.middleContent: Loader
        {
            id: _topSearchFieldLoader
            active: true
            visible: appView.browserSearchVisible && (root.useSplitToolBars || root.browserSearchExpanded)
            Layout.fillWidth: true
            Layout.maximumWidth: Maui.Style.units.gridUnit * 20
            Layout.alignment: Qt.AlignHCenter
            sourceComponent: _browserSearchFieldComponent
            onLoaded: if (root.browserSearchExpanded) item.forceActiveFocus()
        }

        headBar.leftContent: [
            ToolButton
            {
                visible: appView.shellBackVisible
                icon.name: "go-previous"
                onClicked: handleToolbarBack()
            },

            ToolSeparator
            {
                visible: appView.shellBackVisible
                bottomPadding: 10
                topPadding: 10
            },

            Maui.ToolButtonMenu
            {
                visible: root.useSplitToolBars
                icon.name: appView.tagsVisible ? "tag" : appView.collectionsVisible ? "folder" : "view-preview"

                MenuItem
                {
                    text: i18n("Gallery")
                    icon.name: "view-preview"
                    checkable: true
                    checked: appView.galleryVisible
                    onTriggered: showGallery()
                }

                MenuItem
                {
                    text: i18n("Collections")
                    icon.name: "folder"
                    checkable: true
                    checked: appView.collectionsVisible
                    onTriggered: showCollections()
                }

                MenuItem
                {
                    text: i18n("Tags")
                    icon.name: "tag"
                    checkable: true
                    checked: appView.tagsVisible
                    onTriggered: showTags()
                }
            },

            ToolSeparator
            {
                visible: root.useSplitToolBars
                bottomPadding: _toolbarSeparator.bottomPadding
                topPadding: _toolbarSeparator.topPadding
            },

            ToolButton
            {
                visible: !root.useSplitToolBars
                icon.name: "view-preview"
                onClicked: showGallery()
            },

            ToolButton
            {
                visible: !root.useSplitToolBars
                icon.name: "folder"
                onClicked: showCollections()
            },

            ToolButton
            {
                visible: !root.useSplitToolBars
                icon.name: "tag"
                onClicked: showTags()
            }
        ]

        headBar.rightContent: [
            ToolButton
            {
                visible: appView.viewerVisible && !root.verticallyBiasedLayout && appView.pixViewer.slideshowActive
                icon.name: "media-playback-stop"
                onClicked: appView.pixViewer.slideshowActive = false
            },

            ToolButton
            {
                visible: !root.useSplitToolBars && !appView.viewerVisible && !appView.editorVisible && appView.currentSlideshowModel
                icon.name: "media-playback-start"
                onClicked: startSlideshowForCurrentRoute()
            },

            ToolButton
            {
                visible: appView.viewerVisible && !root.verticallyBiasedLayout
                icon.name: "view-fullscreen"
                checked: root.fullScreen
                onClicked: root.fullScreen ? root.showNormal() : root.showFullScreen()
            },

            ToolButton
            {
                visible: appView.viewerVisible && !root.verticallyBiasedLayout
                icon.name: "edit-add-effect"
                onClicked: appView.openEditor(appView.pixViewer.currentPicUrl, appView.stackView)
            },

            ToolButton
            {
                visible: appView.viewerVisible && !root.verticallyBiasedLayout
                icon.name: "documentinfo"
                onClicked: getFileInfo(appView.pixViewer.currentPicUrl)
            },

            ToolButton
            {
                visible: appView.viewerVisible && !root.verticallyBiasedLayout
                icon.name: "edit-delete"
                onClicked: removeFiles([appView.pixViewer.currentPicUrl])
            },

            ToolButton
            {
                visible: appView.browserSearchVisible && !root.useSplitToolBars
                icon.name: "edit-find"
                checkable: true
                checked: root.browserSearchExpanded
                onClicked: toggleBrowserSearch()
            },

            ToolSeparator
            {
                id: _toolbarSeparator
                visible: appView.viewerVisible || appView.browserSearchVisible || appView.browserSortVisible
                bottomPadding: 10
                topPadding: 10
            },

            ToolButton
            {
                visible: root.useSplitToolBars && appView.currentSlideshowModel
                icon.name: "media-playback-start"
                onClicked: startSlideshowForCurrentRoute()
            },

            Loader
            {
                active: true
                sourceComponent: !root.useSplitToolBars && appView.browserSortVisible
                                 ? (appView.tagsGridActive
                                    ? _tagsSortOverflowMenuComponent
                                    : _browserSortOverflowMenuComponent)
                                 : _commonOverflowMenuComponent
            }
        ]

        footBar.visible: footerControlsVisible || (root.useSplitToolBars && appView.browserSortVisible)
        footBar.preferredHeight: Maui.Style.rowHeightAlt
        footBar.topPadding: Maui.Style.defaultPadding
        footBar.bottomPadding: Maui.Style.defaultPadding
        footBar.forceCenterMiddleContent: true

        footBar.leftContent: []

        footBar.middleContent: [
            RowLayout
            {
                visible: root.useSplitToolBars && appView.browserSortVisible
                Layout.alignment: Qt.AlignCenter
                spacing: Maui.Style.space.small

                Label
                {
                    text: i18n("Sort")
                    font.weight: Font.DemiBold
                    verticalAlignment: Text.AlignVCenter
                }

                ComboBox
                {
                    implicitContentWidthPolicy: ComboBox.WidestText
                    readonly property var sortKeys: ["title", "modified", "size", "date"]
                    model: appView.tagsGridActive
                           ? [i18n("Name (A-Z)"), i18n("Name (Z-A)"), i18n("Date (newest)"), i18n("Date (oldest)")]
                           : [i18n("Title (A-Z)"), i18n("Title (Z-A)"), i18n("Modified (oldest)"), i18n("Modified (newest)"), i18n("Size (smallest)"), i18n("Size (largest)"), i18n("Date (oldest)"), i18n("Date (newest)")]
                    currentIndex: appView.tagsGridActive
                                  ? currentBrowserSortIndex()
                                  : sortKeys.indexOf(browserSettings.sortBy) * 2 + (browserSettings.sortOrder === Qt.AscendingOrder ? 0 : 1)
                    onActivated: (index) =>
                    {
                        if (appView.tagsGridActive)
                            applyBrowserSort(index)
                        else
                        {
                            browserSettings.sortBy = sortKeys[Math.floor(index / 2)]
                            browserSettings.sortOrder = index % 2 === 0 ? Qt.AscendingOrder : Qt.DescendingOrder
                        }
                    }
                }
            },

            Item
            {
                visible: root.verticallyBiasedLayout && appView.viewerVisible
                Layout.fillWidth: true
            },

            Row
            {
                visible: root.verticallyBiasedLayout && appView.viewerVisible
                spacing: Maui.Style.space.big
                Layout.alignment: Qt.AlignVCenter

                ToolButton
                {
                    visible: appView.pixViewer.slideshowActive
                    icon.name: "media-playback-stop"
                    onClicked: appView.pixViewer.slideshowActive = false
                }

                ToolButton
                {
                    icon.name: "view-fullscreen"
                    checked: root.fullScreen
                    onClicked: root.fullScreen ? root.showNormal() : root.showFullScreen()
                }

                ToolButton
                {
                    icon.name: "edit-add-effect"
                    onClicked: appView.openEditor(appView.pixViewer.currentPicUrl, appView.stackView)
                }

                ToolButton
                {
                    icon.name: "documentinfo"
                    onClicked: getFileInfo(appView.pixViewer.currentPicUrl)
                }

                ToolButton
                {
                    icon.name: "edit-delete"
                    onClicked: removeFiles([appView.pixViewer.currentPicUrl])
                }
            },

            Item
            {
                visible: root.verticallyBiasedLayout && appView.viewerVisible
                Layout.fillWidth: true
            }
        ]

        AppView
        {
            id: appView
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
        }
    }

    SelectionBar
    {
        id: _selectionBar
        enabled: !appView.viewerVisible
        opacity: appView.viewerVisible ? 0 : 1
        anchors.bottom: parent.bottom
        anchors.bottomMargin: _shellPage.footBar.visible ? _shellPage.footer.height + Maui.Style.space.medium : 0
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width-(Maui.Style.space.medium*2), implicitWidth)
        maxListHeight: root.height - Maui.Style.space.medium
        display: ToolButton.IconOnly
    }

    Component
    {
        id: fmDialogComponent
        FB.FileDialog
        {
            mode: FB.FileDialog.Open
            onClosed: destroy()
        }
    }

    Connections
    {
        target: Pix.Collection

        function onViewPics(pics)
        {
            appView.openExternalPics(pics, 0)
        }
    }

    Connections
    {
        target: appView.stackView

        function onCurrentItemChanged()
        {
            resetToolbarSearch()
            browserSearchExpanded = false
        }
    }

    Connections
    {
        target: appView.currentRoute
        ignoreUnknownSignals: true

        function onBrowsingFolderChanged()
        {
            resetToolbarSearch()
            browserSearchExpanded = false
        }

        function onFilteringTagChanged()
        {
            resetToolbarSearch()
            browserSearchExpanded = false
        }
    }

    function fav(urls)
    {
        for(const i in urls)
            FB.Tagging.toggleFav(urls[i])
    }

    function openEditorWindow(url : string, windowed : bool)
    {
        appView.openEditor(url, appView.stackView)
    }

    function view(urls : var, windowed : bool)
    {
        appView.openExternalPics(urls, 0)
    }

    function selectItem(item)
    {
        if (selectionBox.count && selectionBox.privateSelection !== safeFolder.contains(item.url))
            selectionBox.clear()
        if(selectionBox.contains(item.url))
        {
            selectionBox.removeAtUri(item.url)
            return
        }
        selectionBox.append(item.url, item)
    }

    function filterSelection(url)
    {
        if(!selectionBox)
            return [url]

        if(selectionBox.contains(url))
        {
            return selectionBox.uris
        }else
        {
            return [url]
        }
    }

    function previewSizeForPreset(preset)
    {
        return previewSizes[preset] ?? previewSizes.medium
    }

    function effectivePreviewSize(preset)
    {
        const dpr = Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1
        return Math.max(minimumDeterministicPreviewSize, Math.round(previewSizeForPreset(preset) / dpr))
    }

    function setPreviewSize(preset)
    {
        browserSettings.previewSizePreset = preset
        browserSettings.previewSize = effectivePreviewSize(preset)
    }
    function setNextPreviewSize()
    {
        switch (browserSettings.previewSizePreset)
        {
        case "small":
            setPreviewSize("medium")
            return
        case "medium":
            setPreviewSize("large")
            return
        case "large":
            setPreviewSize("extralarge")
            return
        default:
            setPreviewSize("extralarge")
            return
        }
    }

    function setPreviousPreviewSize()
    {
        switch (browserSettings.previewSizePreset)
        {
        case "extralarge":
            setPreviewSize("large")
            return
        case "large":
            setPreviewSize("medium")
            return
        case "medium":
            setPreviewSize("small")
            return
        default:
            setPreviewSize("small")
            return
        }
    }
    function applyBrowserSearch(text)
    {
        if (appView.browserSearchVisible && appView.currentRoute && appView.currentRoute.search)
            appView.currentRoute.search(text)
    }

    function clearBrowserSearch()
    {
        if (appView.browserSearchVisible && appView.currentRoute && appView.currentRoute.clearSearch)
            appView.currentRoute.clearSearch()
    }

    function applyBrowserSort(index)
    {
        if (appView.tagsGridActive
                && appView.currentRoute
                && typeof appView.currentRoute.applySort === "function")
            appView.currentRoute.applySort(index)
    }

    function currentBrowserSortIndex()
    {
        if (appView.tagsGridActive
                && appView.currentRoute
                && typeof appView.currentRoute.currentSortIndex === "function")
            return appView.currentRoute.currentSortIndex()

        return -1
    }

    function focusBrowserSearchField()
    {
        if (_topSearchFieldLoader.item)
            _topSearchFieldLoader.item.forceActiveFocus()
    }

    function toggleBrowserSearch()
    {
        if (!appView.browserSearchVisible)
            return

        browserSearchExpanded = !browserSearchExpanded

        if (browserSearchExpanded)
            Qt.callLater(focusBrowserSearchField)
        else
            resetToolbarSearch()
    }

    function resetToolbarSearch()
    {
        browserSearchText = ""

        if (_topSearchFieldLoader.item)
            _topSearchFieldLoader.item.text = ""

        clearBrowserSearch()
    }
    function handleToolbarBack()
    {
        if (appView.viewerVisible) {
            appView.toggleViewer()
            return
        }

        if (appView.currentRoute && appView.currentRoute.goBack) {
            resetToolbarSearch()
            appView.currentRoute.goBack()
            if (appView.currentRoute && appView.currentRoute.forceActiveFocus)
                appView.currentRoute.forceActiveFocus()
        }
    }
    function startSlideshowForCurrentRoute()
    {
        if (appView.currentSlideshowModel)
            appView.startSlideshowFromModel(appView.currentSlideshowModel)
    }
    function getFileInfo(url) { appView.getFileInfo(url) }
    function removeFiles(urls) { appView.removeFiles(urls) }
    function saveAs(urls) { appView.saveAs(urls) }
    function openFileWith(urls) { appView.openFileWith(urls) }
    function openTagsDialog(urls) { appView.openTagsDialog(urls) }
    function openEditor(url, stack) { appView.openEditor(url, stack) }
    function openFileDialog() { appView.openFileDialog() }
    function openSettingsDialog() { appView.openSettingsDialog() }
    function openShortcutsDialog()
    {
        var dialog = _shortcutsDialogComponent.createObject(root)
        dialog.open()
    }
    function openFolder(url, filters) { appView.openFolder(url, filters) }
    function toggleViewer() { resetToolbarSearch(); appView.toggleViewer() }
    function toogleTagbar() { appView.toogleTagbar() }
    function tooglePreviewBar() { appView.tooglePreviewBar() }
    function showGallery() { resetToolbarSearch(); appView.showGallery() }
    function showCollections() { resetToolbarSearch(); appView.showCollections() }
    function showTags() { resetToolbarSearch(); appView.showTags() }
    function startSlideshow() { appView.startSlideshow() }
    function startSlideshowFromModel(galleryList) { appView.startSlideshowFromModel(galleryList) }
}
