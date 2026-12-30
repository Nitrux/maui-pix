import QtQuick
import QtQuick.Controls
import QtQml
import QtQuick.Layouts

import org.mauikit.controls as Maui
import org.mauikit.imagetools as IT
import org.maui.pix as Pix

Maui.SettingsDialog
{
    id: control

    readonly property var ocrSegModes: [
        {
            text: i18n("Auto"),
            value: IT.OCR.Auto,
            description: i18n("Detect the page layout automatically.")
        },
        {
            text: i18n("Auto with Orientation"),
            value: IT.OCR.Auto_OSD,
            description: i18n("Detect layout and rotation.")
        },
        {
            text: i18n("Single Column"),
            value: IT.OCR.SingleColumn,
            description: i18n("Read one column of text.")
        },
        {
            text: i18n("Single Line"),
            value: IT.OCR.SingleLine,
            description: i18n("Read a single line.")
        },
        {
            text: i18n("Single Block"),
            value: IT.OCR.SingleBlock,
            description: i18n("Read one block of text.")
        },
        {
            text: i18n("Single Word"),
            value: IT.OCR.SingleWord,
            description: i18n("Read a single word.")
        }
    ]

    function ocrSegModeIndex(value)
    {
        for (let i = 0; i < ocrSegModes.length; ++i)
        {
            if (ocrSegModes[i].value === value)
                return i
        }

        return 0
    }

    function ocrSegModeDescription(value)
    {
        return ocrSegModes[ocrSegModeIndex(value)].description
    }

    function ocrBlockTypeDescription(value)
    {
        switch (value)
        {
        case 0:
            return i18n("Highlight each word.")
        case 1:
            return i18n("Highlight each line.")
        case 2:
            return i18n("Highlight each paragraph.")
        default:
            return i18n("Highlight each word.")
        }
    }

    function ocrSelectionDescription(value)
    {
        switch (value)
        {
        case 0:
            return i18n("Hold Shift and drag over text blocks.")
        case 1:
            return i18n("Hold Shift and drag to select an area.")
        default:
            return i18n("Hold Shift and drag over text blocks.")
        }
    }

    Maui.SectionGroup
    {
        title: i18n("Behavior")

        Maui.FlexSectionItem
        {
            label1.text: i18n("Auto Reload")
            label2.text: i18n("Watch for changes in the collection sources.")

            Switch
            {
                checkable: true
                checked: browserSettings.autoReload
                onToggled: browserSettings.autoReload = !browserSettings.autoReload
            }
        }
    }

    Maui.SectionGroup
    {
        title: i18n("Collection")

        Maui.FlexSectionItem
        {
            label1.text: i18n("Fit")
            label2.text: i18n("Fit the previews and preserve the aspect ratio.")

            Switch
            {
                checkable: true
                checked: browserSettings.fitPreviews
                onToggled: browserSettings.fitPreviews = !browserSettings.fitPreviews
            }
        }

        Maui.FlexSectionItem
        {
            label1.text: i18n("Image Titles")
            label2.text: i18n("Show the file name of the images.")

            Switch
            {
                checkable: true
                checked: browserSettings.showLabels
                onToggled: browserSettings.showLabels = !browserSettings.showLabels
            }
        }      

        Maui.FlexSectionItem
        {
            label1.text: i18n("GPS Tags")
            label2.text: i18n("Show GPS tags.")

            Switch
            {
                checkable: true
                checked: browserSettings.gpsTags
                onToggled: browserSettings.gpsTags = !browserSettings.gpsTags
            }
        }
    }

    Maui.SectionGroup
    {
        title: i18n("Text Detection")

        Maui.FlexSectionItem
        {
            label1.text: i18n("Enable Text Detection")
            label2.text: i18n("Make text in images selectable.")

            Switch
            {
                checked: viewerSettings.enableOCR
                onToggled: viewerSettings.enableOCR = !viewerSettings.enableOCR
            }
        }

        Maui.FlexSectionItem
        {
            enabled: viewerSettings.enableOCR
            label1.text: i18n("Image Preprocessing")
            label2.text: i18n("Boost contrast before recognition.")

            Switch
            {
                checked: viewerSettings.ocrPreprocessing
                onToggled: viewerSettings.ocrPreprocessing = !viewerSettings.ocrPreprocessing
            }
        }

        Maui.FlexSectionItem
        {
            enabled: viewerSettings.enableOCR
            label1.text: i18n("Page Segmentation")
            label2.text: control.ocrSegModeDescription(viewerSettings.ocrSegMode)

            ComboBox
            {
                editable: false
                implicitWidth: Math.max(Maui.Style.units.gridUnit * 8, implicitContentWidth + leftPadding + rightPadding + implicitIndicatorWidth + spacing)
                model: control.ocrSegModes.map((mode) => mode.text)
                currentIndex: control.ocrSegModeIndex(viewerSettings.ocrSegMode)
                onActivated: viewerSettings.ocrSegMode = control.ocrSegModes[currentIndex].value
            }
        }

        Maui.FlexSectionItem
        {
            enabled: viewerSettings.enableOCR
            label1.text: i18n("Confidence Threshold")
            label2.text: i18n("Ignore results below this percentage.")

            SpinBox
            {
                from: 1
                to: 100
                value: viewerSettings.ocrConfidenceThreshold
                onValueModified: viewerSettings.ocrConfidenceThreshold = value
            }
        }

        Maui.FlexSectionItem
        {
            enabled: viewerSettings.enableOCR
            label1.text: i18n("Highlight Units")
            label2.text: control.ocrBlockTypeDescription(viewerSettings.ocrBlockType)

            Maui.ToolActions
            {
                autoExclusive: true

                Action
                {
                    text: i18n("Word")
                    checked: viewerSettings.ocrBlockType === 0
                    onTriggered: viewerSettings.ocrBlockType = 0
                }

                Action
                {
                    text: i18n("Line")
                    checked: viewerSettings.ocrBlockType === 1
                    onTriggered: viewerSettings.ocrBlockType = 1
                }

                Action
                {
                    text: i18n("Paragraph")
                    checked: viewerSettings.ocrBlockType === 2
                    onTriggered: viewerSettings.ocrBlockType = 2
                }
            }
        }

        Maui.FlexSectionItem
        {
            enabled: viewerSettings.enableOCR
            label1.text: i18n("Selection Mode")
            label2.text: control.ocrSelectionDescription(viewerSettings.ocrSelectionType)

            Maui.ToolActions
            {
                autoExclusive: true

                Action
                {
                    text: i18n("Free")
                    checked: viewerSettings.ocrSelectionType === 0
                    onTriggered: viewerSettings.ocrSelectionType = 0
                }

                Action
                {
                    text: i18n("Rectangular")
                    checked: viewerSettings.ocrSelectionType === 1
                    onTriggered: viewerSettings.ocrSelectionType = 1
                }
            }
        }
    }

    Maui.SectionGroup
    {
        title: i18n("Viewer")

        Maui.FlexSectionItem
        {
            label1.text: i18n("Hide Viewer Chrome in Full Screen")
            label2.text: i18n("Hide the header in full screen.")

            Switch
            {
                checked: viewerSettings.autoHideFullscreenToolbar
                onToggled: viewerSettings.autoHideFullscreenToolbar = checked
            }
        }

        Maui.FlexSectionItem
        {
            label1.text: i18n("Tag Bar")
            label2.text: i18n("Manage image tags.")

            Switch
            {
                checkable: true
                checked: viewerSettings.tagBarVisible
                onToggled: toogleTagbar()
            }
        }

        Maui.FlexSectionItem
        {
            label1.text: i18n("Preview Bar")
            label2.text: i18n("Show nearby thumbnails.")
            Switch
            {
                checkable: true
                checked: viewerSettings.previewBarVisible
                onToggled: tooglePreviewBar()
            }
        }
    }

    Maui.SectionGroup
    {
        title: i18n("Presentation")

        Maui.FlexSectionItem
        {
            label1.text: i18n("Slide Interval")
            label2.text: i18n("Time per image in seconds.")

            SpinBox
            {
                from: 1
                to: 60
                value: viewerSettings.slideshowInterval
                onValueModified: viewerSettings.slideshowInterval = value
            }
        }

        Maui.FlexSectionItem
        {
            label1.text: i18n("Loop")
            label2.text: i18n("Restart after the last image.")

            Switch
            {
                checkable: true
                checked: viewerSettings.slideshowLoop
                onToggled: viewerSettings.slideshowLoop = !viewerSettings.slideshowLoop
            }
        }
    }

    Maui.SectionGroup
    {
        title: i18n("Security")

        Maui.FlexSectionItem
        {
            label1.text: i18n("Safe Folder")
            label2.text: i18n("Manage automatic locking and your passphrase.")
            ToolButton
            {
                icon.name: "go-next"
                onClicked: control.addPage(safePage)
            }
        }
    }

    Maui.SectionGroup
    {
        title: i18n("Sources")

        ColumnLayout
        {
            Layout.fillWidth: true
            spacing: Maui.Style.space.medium

            Repeater
            {
                id: _sourcesList

                model: Pix.Collection.sourcesModel


                delegate: Maui.ListDelegate
                {
                    Layout.fillWidth: true

                    template.iconSource: modelData.icon
                    template.iconSizeHint: Maui.Style.iconSizes.small
                    template.label1.text: modelData.label
                    template.label2.text: modelData.path.replace("file://", "")

                    template.content: ToolButton
                    {
                        icon.name: "edit-clear"
                        flat: true
                        onClicked:
                        {
                            Pix.Collection.removeSources(modelData.path)
                        }
                    }
                }
            }

            Button
            {
                Layout.fillWidth: true
                text: i18n("Add")
                onClicked:
                {
                    let props = ({'browser.settings.onlyDirs' : true,
                                     'callback' : function(urls)
                                     {
                                         Pix.Collection.addSources(urls)
                                     }
                                 })
                    var dialog = fmDialogComponent.createObject(root, props)
                    dialog.open()
                }
            }
        }
    }

    Component
    {
        id: safePage
        Maui.SettingsPage
        {
            title: i18n("Safe Folder")
            ColumnLayout
            {
                Layout.fillWidth: true
                spacing: Maui.Style.space.small
                Maui.FlexSectionItem
                {
                    label1.text: i18n("Lock after inactivity")
                    label2.text: i18n("Time since your last interaction with Pix.")
                    label1.wrapMode: Text.Wrap
                    label2.wrapMode: Text.Wrap
                    ComboBox
                    {
                        implicitContentWidthPolicy: ComboBox.WidestText
                        implicitWidth: implicitContentWidth + leftPadding + rightPadding + implicitIndicatorWidth + spacing
                        readonly property var minutes: [0, 1, 5, 15, 30, 60]
                        model: [i18n("Never"), i18n("1 minute"), i18n("5 minutes"), i18n("15 minutes"), i18n("30 minutes"), i18n("1 hour")]
                        currentIndex: minutes.indexOf(Number(safeFolder.preferences.idle))
                        onActivated: index => safeFolder.setPreference("idle", minutes[index])
                    }
                }

                Maui.FlexSectionItem
                {
                    label1.text: i18n("Lock when Pix closes")
                    label2.text: i18n("Lock the folder when you close the last window.")
                    label2.wrapMode: Text.Wrap
                    Switch
                    {
                        checked: safeFolder.preferences.close
                        onToggled: safeFolder.setPreference("close", checked)
                    }
                }

                Maui.FlexSectionItem
                {
                    label1.text: i18n("Lock when the session locks")
                    label2.text: i18n("Require the passphrase again after unlocking the screen.")
                    label2.wrapMode: Text.Wrap
                    Switch
                    {
                        checked: safeFolder.preferences.session
                        onToggled: safeFolder.setPreference("session", checked)
                    }
                }

                Maui.FlexSectionItem
                {
                    label1.text: i18n("Lock before suspend")
                    label2.text: i18n("Try to lock the folder before the computer goes to sleep.")
                    label2.wrapMode: Text.Wrap
                    Switch
                    {
                        checked: safeFolder.preferences.sleep
                        onToggled: safeFolder.setPreference("sleep", checked)
                    }
                }

                Maui.FlexSectionItem
                {
                    label1.text: i18n("Change Passphrase")
                    label2.text: i18n("Enter your current passphrase to set a new one.")
                    label2.wrapMode: Text.Wrap
                    Button
                    {
                        text: i18n("Change")
                        enabled: safeFolder.initialized && !safeFolder.busy && !safeFolder.locking
                        onClicked: safeAuth.createObject(root, {changing: true}).open()
                    }
                }

                Maui.FlexSectionItem
                {
                    label1.text: i18n("Reset Safe Folder")
                    label2.text: i18n("Permanently delete all contents and start over without the current passphrase.")
                    label2.wrapMode: Text.Wrap
                    Button
                    {
                        text: i18n("Reset")
                        enabled: safeFolder.initialized && !safeFolder.busy && !safeFolder.locking
                        onClicked: resetConfirmation.open()

                        Maui.InfoDialog
                        {
                            id: resetConfirmation
                            title: i18n("Reset Safe Folder?")
                            template.iconSource: "dialog-warning"
                            message: i18n("All files and folders stored in Safe Folder will be permanently deleted. This action cannot be undone.")
                            standardButtons: Dialog.Discard | Dialog.Cancel
                            Component.onCompleted: standardButton(Dialog.Discard).text = i18n("Reset")
                            onDiscarded: {
                                close()
                                safeFolder.reset()
                            }
                        }
                    }
                }
            }
        }
    }
}
