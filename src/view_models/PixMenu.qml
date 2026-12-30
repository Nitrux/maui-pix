import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.mauikit.controls as Maui
import org.mauikit.filebrowsing as FB

import org.maui.pix as Pix

Maui.ContextualMenu
{
    id: control

    readonly property bool privateItem: !!item.url && safeFolder.contains(item.url)
    property int index : -1
    property Maui.BaseModel model : null
    property var item : ({})
    property alias editMenuItem : _editMenuItem

    onOpened:
    {
        if(control.model && control.index >= 0)
        {
            control.item = control.model.get(control.index)
        }
    }

    MenuItem
    {
        enabled: typeof selectionBox !== "undefined"
        visible: enabled
        height: visible ? implicitHeight : -control.spacing
        text: i18n("Select")
        icon.name: "item-select"
        onTriggered:
        {
            if(Maui.Handy.isTouch)
                root.selectionMode = true

            selectItem(item)
        }
    }

    MenuSeparator
    {
        visible: _lastUsedTagItem.visible
        height: visible ? implicitHeight : -control.spacing
    }

    MenuItem
    {
        id: _lastUsedTagItem
        visible: !control.privateItem && browserSettings.lastUsedTag.length > 0
        height: visible ? implicitHeight : -control.spacing
        text: i18n("Add to '%1'", browserSettings.lastUsedTag)
        icon.name: "tag"
        onTriggered:
        {
            FB.Tagging.tagUrl(control.item.url, browserSettings.lastUsedTag)
        }
    }

    MenuSeparator
    {
        visible: _lastUsedTagItem.visible
        height: visible ? implicitHeight : -control.spacing
    }

    MenuItem
    {
        text: control.privateItem ? i18n("Move out of Safe Folder") : i18n("Move to Safe Folder")
        icon.name: control.privateItem ? "object-unlocked" : "object-locked"
        enabled: !safeFolder.busy && !safeFolder.locking && !!control.item.url
        onTriggered: root.moveSafeFiles(Array.from(root.filterSelection(control.item.url)), control.privateItem)
    }

    MenuItem
    {
        id: _editMenuItem
        visible: !control.privateItem
        text: i18n("Edit")
        icon.name: "document-edit"
        onTriggered:
        {
            if(action)
                return
            openEditor(item.url, _stackView)
        }
    }

    MenuItem
    {
        visible: !control.privateItem
        text: i18n("Go to Folder")
        icon.name: "folder-open"
        onTriggered:
        {
            if(pixViewer.active)
            {
                toggleViewer()
            }

            var url = FB.FM.fileDir(item.url)
            openFolder(url)
        }
    }

    MenuItem
    {
        visible: !control.privateItem
        text: i18n("Copy Path to Clipboard")
        icon.name: "edit-copy"
        onTriggered: Maui.Handy.copyTextToClipboard(item.url.replace("file://", ""))
    }

    MenuSeparator { visible: !control.privateItem }

    MenuItem
    {
        visible: !control.privateItem
        text: i18n("Remove")
        icon.name: "edit-delete"
        Maui.Controls.status: Maui.Controls.Negative
        onTriggered: removeFiles(filterSelection(item.url))
    }
}
