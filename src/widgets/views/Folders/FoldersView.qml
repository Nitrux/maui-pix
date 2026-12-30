import QtQuick
import QtQuick.Controls

import org.mauikit.controls as Maui

import org.mauikit.filebrowsing as FB

import org.maui.pix

import "../../../view_models"

StackView
{
    id: control
    objectName: "FoldersView"
    background: null

    Keys.enabled: true
    Keys.forwardTo: currentItem
    Keys.onPressed: (event) =>
                    {
                        if(event.key === Qt.Key_Escape)
                        {
                            if(selectionBox.visible)
                            {
                                selectionBox.clear()
                            }else
                            {
                                control.pop()
                            }
                            event.accepted = true
                        }

                    }

    readonly property string currentFolder : currentItem.currentFolder
    readonly property alias picsView : control.currentItem
    readonly property Flickable flickable : picsView.flickable

    readonly property string pendingFolder : initModule === "folder" && initData.length > 0 ? initData[0] : ""
    Component.onCompleted:
    {
        if(pendingFolder.length > 0)
        {
            console.log("PENDING FOLDER TO BROWSE", pendingFolder)
            openFolder(pendingFolder)
        }
    }

    initialItem: Maui.Page
    {
        id: _foldersPage
        readonly property string currentFolder : "collection:///"

        background: null
        Maui.Theme.inherit: false
        Maui.Theme.colorGroup: Maui.Theme.View
        flickable: _foldersGrid.flickable
        headBar.visible: false

        Keys.enabled: true
        Keys.forwardTo: _foldersGrid

        StackView.onDeactivated:
        {
            folderModel.clearFilters()
        }

        Maui.GridBrowser
        {
            id: _foldersGrid
            anchors.fill: parent
            itemSize: Math.min(260, Math.max(140, Math.floor(availableWidth* 0.3)))
            itemHeight: itemSize + Maui.Style.rowHeight
            currentIndex: -1
            flickable.reuseItems: true

            padding: 0

            holder.emoji: "view-preview"
            holder.title : foldersList.count === 0 ?
                               i18n("No Folders!") : i18n("Nothing Here!")
            holder.body: foldersList.count === 0 ? i18n("Add new image sources.") : i18n("Try something different.")
            holder.visible: _foldersGrid.count === 0

            Keys.enabled: true
            Keys.priority: Keys.AfterItem
            Keys.onPressed: (event) =>
                            {

                                if(event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                                {
                                    openFolder(_foldersGrid.currentItem.path)
                                    event.accepted = true
                                    return
                                }

                                if(event.key === Qt.Key_F2)
                                {
                                    renameFolder()
                                    event.accepted = true
                                    return
                                }
                            }

            model: Maui.BaseModel
            {
                id: folderModel
                list: FoldersList
                {
                    id: foldersList
                    folders: Collection.allImagesModel.folders
                }

                sortOrder: Qt.DescendingOrder
                sort: "modified"
                filterRole: "label"
                recursiveFilteringEnabled: false
                sortCaseSensitivity: Qt.CaseInsensitive
                filterCaseSensitivity: Qt.CaseInsensitive
            }

            delegate: Item
            {
                readonly property string path : model.path
                height: GridView.view.cellHeight
                width: GridView.view.cellWidth

                Maui.CollageItem
                {
                    id: collage
                    readonly property bool isSafe: model.path === "safe:///"
                    imageWidth: 120
                    imageHeight: 120

                    anchors.fill: parent
                    anchors.margins: !root.isWide ? Maui.Style.space.tiny : Maui.Style.space.big

                    isCurrentItem: parent.GridView.isCurrentItem
                    images: isSafe ? safePreviews() : model.preview.split(",")

                    Loader
                    {
                        id: samples
                        active: collage.isSafe && !safeFolder.locked && !safeFolder.locking
                                && !safeFolder.busy && !safeFolder.mountError
                        sourceComponent: FB.FMList
                        {
                            hidden: true
                            filterType: FB.FMList.IMAGE
                            path: safeFolder.mountPath
                        }
                    }

                    function safePreviews() {
                        const previews = []
                        const files = samples.item
                        const width = iconItem && iconItem.width > 0 ? iconItem.width : imageWidth
                        for (let i = 0; i < 4; ++i) {
                            const handle = files && i < files.count ? safeFolder.preview(files.get(i).path) : ""
                            try {
                                const tileWidth = i === 0 ? width : width / 3
                                const iconSize = Math.min(imageWidth, Math.round(Maui.Style.iconSizes.big * imageWidth / tileWidth))
                                previews.push(foldersList.safePreview(handle, root.Maui.Theme.backgroundColor,
                                                                     Maui.Theme.textColor, imageWidth, iconSize))
                            } finally {
                                if (String(handle))
                                    safeFolder.releasePreview(handle)
                            }
                        }
                        return previews
                    }

                    tooltipText: isSafe ? model.label : model.path
                    label1.text: model.label
                    label2.text: isSafe ? "" : Qt.formatDateTime(new Date(model.modified), "d MMM yyyy")

                    draggable: !isSafe

                    Drag.keys: ["text/uri-list"]
                    Drag.mimeData: Drag.active ? { "text/uri-list": model.path } : {}


                onClicked:
                {
                    _foldersGrid.currentIndex = index

                    if(Maui.Handy.singleClick)
                    {
                        openFolder(model.path)
                    }
                }

                onDoubleClicked:
                {
                    _foldersGrid.currentIndex = index

                    if(!Maui.Handy.singleClick)
                    {
                        openFolder(model.path)
                    }
                }
            }
        }

    }
}

Component
{
    id: picsViewComponent

    PixGrid
    {
        id: _picsView
        property string currentFolder
        safeCollection: currentFolder === "safe:///"
        readonly property var folderInfo: safeCollection
                                         ? Object.assign({}, list.getFolderInfo(safeFolder.mountPath), {label: i18n("Safe Folder")})
                                         : list.getFolderInfo(currentFolder)
        property bool locking: false

        StackView.onDeactivating: {
            if (safeCollection && !locking) {
                locking = true
                safeFolder.lock()
            }
        }

        Connections
        {
            target: safeFolder
            enabled: _picsView.safeCollection
            function onPrepareLock() {
                _picsView.list.clear()
                if (!_picsView.locking && control.currentItem === _picsView) {
                    _picsView.locking = true
                    control.pop(StackView.Immediate)
                }
            }
            function onFinished(action, error) {
                if (action === "transfer" && !_picsView.locking)
                    _picsView.list.rescan()
            }
        }

        background: null
        headBar.visible: false
        title: control.folderInfo ? control.folderInfo.label : ""

        list.recursive: false
        list.urls: safeCollection ? [safeFolder.mountPath] : [currentFolder]
        list.activeGeolocationTags: !safeCollection && browserSettings.gpsTags && !currentFolder.startsWith("gps:///")

        holder.emoji: "folder-pictures"
        holder.title : i18n("Folder is empty!")
        holder.body: i18n("There're no images in this folder.")

        list.onStatusChanged: {
            if(list.status === GalleryList.Ready) {
                Qt.callLater(() => gridView.flickable.positionViewAtBeginning())
            }
        }

        gridView.header: Loader
        {
            width: parent.width
            asynchronous: true
            onLoaded: Qt.callLater(() => _picsView.gridView.flickable.positionViewAtBeginning())
            sourceComponent: Column
            {
                spacing: Maui.Style.space.medium

                Maui.SectionHeader
                {
                    width: parent.width
                    label1.text: folderInfo.label
                    label2.text: folderInfo.url ? (folderInfo.url).replace(FB.FM.homePath(), "") : ""
                    template.label3.text: i18np("%1 image", "%1 images", _picsView.gridView.count)
                    template.label4.text: Qt.formatDateTime(new Date(folderInfo.modified), "d MMM yyyy")
                    template.iconSource: folderInfo.icon

                    template.content: ToolButton
                    {
                        icon.name: "folder-open"
                        onClicked: _picsView.safeCollection ? safeFolder.lock() : Qt.openUrlExternally(currentFolder)
                    }
                }

                Loader
                {
                    active: _picsView.list.activeGeolocationTags
                    asynchronous: true
                    width: parent.width

                    sourceComponent:  Flow
                    {
                        spacing: Maui.Style.space.medium
                        Repeater
                        {
                            model: Maui.BaseModel
                            {
                                list: CitiesList
                                {
                                    cities:  _picsView.list.cities
                                }
                            }

                            delegate: Maui.Chip
                            {
                                text: model.name
                                iconSource: "gps"
                                checked:  _picsView.model.filters.indexOf(model.id) === 0
                                checkable: true
                                onClicked:
                                {
                                    if( _picsView.model.filters.indexOf(model.id) === 0)
                                    {
                                        _picsView.model.clearFilters()
                                    }else
                                    {
                                        _picsView.model.filters = [model.id]
                                    }
                                }

                            }
                        }
                    }
                }
            }
        }
    }
}

function refresh()
{
    foldersList.refresh()
}

function openFolder(url, filters)
{
    if (String(url) === "safe:///")
    {
        root.accessSafeFolder(() => {
            control.push(picsViewComponent, {currentFolder: "safe:///"})
            control.forceActiveFocus()
        })
        return
    }

    if(currentFolder === url)
        return;

    if(control.depth === 1)
    {
        if(String(url).startsWith("collection:///"))
        {
            control.pop()
        }else
        {
            control.push(picsViewComponent, ({'currentFolder': url}))
        }
    }else
    {
        if(currentFolder.startsWith("collection:///"))
        {
            if(String(url).startsWith("collection:///"))
            {
                return
            }else
            {
                control.push(picsViewComponent, ({'currentFolder': url}))
            }
        }else
        {
            if(String(url).startsWith("collection:///"))
            {
                control.pop()
            }else
            {
                control.currentItem.currentFolder = url
            }
        }
    }

    control.forceActiveFocus()
}

function search(text)
{
    if(control.depth <= 1)
    {
        if(text.includes(","))
            folderModel.filters = text.split(",")
        else
            folderModel.filter = text
    }
    else if(currentItem && typeof currentItem.search === "function")
        currentItem.search(text)
}

function clearSearch()
{
    if(control.depth <= 1)
        folderModel.clearFilters()
    else if(currentItem && typeof currentItem.clearSearch === "function")
        currentItem.clearSearch()
}
}
