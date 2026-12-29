import QtQuick
import QtQuick.Controls

import org.mauikit.controls as Maui

Maui.InfoDialog
{
    id: control
    padding: 0
    spacing: Maui.Style.space.small
    width: parent ? Math.min(implicitWidth, parent.width - leftMargin - rightMargin) : implicitWidth
    height: parent ? Math.min(implicitHeight, parent.height - topMargin - bottomMargin) : implicitHeight
    Binding
    {
        target: control.contentItem
        property: "rightPadding"
        value: Maui.Style.contentMargins + control.contentItem.effectiveScrollBarWidth
    }
    Binding
    {
        target: control.footer
        property: "padding"
        value: Maui.Style.contentMargins
    }

    title: i18n("Shortcuts")

    Maui.SectionGroup
    {
        template.leftPadding: 0
        leftPadding: 0
        rightPadding: 0
        title: i18n("Collection")

        Maui.FlexSectionItem
        {
            flat: true
            leftPadding: 0
            rightPadding: 0
            label1.text: i18n("Open Image")

            Maui.ToolActions
            {
                checkable: false
                autoExclusive: false

                Action { text: i18n("Enter") }
            }
        }

        Maui.FlexSectionItem
        {
            flat: true
            leftPadding: 0
            rightPadding: 0
            label1.text: i18n("Image Info")

            Maui.ToolActions
            {
                checkable: false
                autoExclusive: false

                Action { text: i18n("Space") }
            }
        }

        Maui.FlexSectionItem
        {
            flat: true
            leftPadding: 0
            rightPadding: 0
            label1.text: i18n("Select Current Image")

            Maui.ToolActions
            {
                checkable: false
                autoExclusive: false

                Action { text: "Ctrl" }
                Action { text: "S" }
            }
        }

        Maui.FlexSectionItem
        {
            flat: true
            leftPadding: 0
            rightPadding: 0
            label1.text: i18n("Select all")

            Maui.ToolActions
            {
                checkable: false
                autoExclusive: false

                Action { text: "Ctrl" }
                Action { text: "A" }
            }
        }

        Maui.FlexSectionItem
        {
            flat: true
            leftPadding: 0
            rightPadding: 0
            label1.text: i18n("Increase Thumbnail Size")

            Maui.ToolActions
            {
                checkable: false
                autoExclusive: false

                Action { text: "Ctrl" }
                Action { text: "+" }
            }
        }

        Maui.FlexSectionItem
        {
            flat: true
            leftPadding: 0
            rightPadding: 0
            label1.text: i18n("Decrease Thumbnail Size")

            Maui.ToolActions
            {
                checkable: false
                autoExclusive: false

                Action { text: "Ctrl" }
                Action { text: "-" }
            }
        }
    }

    Maui.SectionGroup
    {
        template.leftPadding: 0
        leftPadding: 0
        rightPadding: 0
        title: i18n("Viewer")

        Maui.FlexSectionItem
        {
            flat: true
            leftPadding: 0
            rightPadding: 0
            label1.text: i18n("Next Image")

            Maui.ToolActions
            {
                checkable: false
                autoExclusive: false

                Action { text: i18n("Right") }
            }
        }

        Maui.FlexSectionItem
        {
            flat: true
            leftPadding: 0
            rightPadding: 0
            label1.text: i18n("Previous Image")

            Maui.ToolActions
            {
                checkable: false
                autoExclusive: false

                Action { text: i18n("Left") }
            }
        }

        Maui.FlexSectionItem
        {
            flat: true
            leftPadding: 0
            rightPadding: 0
            label1.text: i18n("Open Editor")

            Maui.ToolActions
            {
                checkable: false
                autoExclusive: false

                Action { text: "Ctrl" }
                Action { text: "E" }
            }
        }

        Maui.FlexSectionItem
        {
            flat: true
            leftPadding: 0
            rightPadding: 0
            label1.text: i18n("Save As")

            Maui.ToolActions
            {
                checkable: false
                autoExclusive: false

                Action { text: "Ctrl" }
                Action { text: "S" }
            }
        }

        Maui.FlexSectionItem
        {
            flat: true
            leftPadding: 0
            rightPadding: 0
            label1.text: i18n("Delete Image")

            Maui.ToolActions
            {
                checkable: false
                autoExclusive: false

                Action { text: "Ctrl" }
                Action { text: "D" }
            }
        }

        Maui.FlexSectionItem
        {
            flat: true
            leftPadding: 0
            rightPadding: 0
            label1.text: i18n("Toggle Slideshow")

            Maui.ToolActions
            {
                checkable: false
                autoExclusive: false

                Action { text: "S" }
            }
        }

        Maui.FlexSectionItem
        {
            flat: true
            leftPadding: 0
            rightPadding: 0
            label1.text: i18n("Fullscreen")

            Maui.ToolActions
            {
                checkable: false
                autoExclusive: false

                Action { text: "Ctrl" }
                Action { text: "F" }
            }
        }

        Maui.FlexSectionItem
        {
            flat: true
            leftPadding: 0
            rightPadding: 0
            label1.text: i18n("Focus Tag Bar")

            Maui.ToolActions
            {
                checkable: false
                autoExclusive: false

                Action { text: "Ctrl" }
                Action { text: "T" }
            }
        }
    }

    Maui.SectionGroup
    {
        template.leftPadding: 0
        leftPadding: 0
        rightPadding: 0
        title: i18n("General")

        Maui.FlexSectionItem
        {
            flat: true
            leftPadding: 0
            rightPadding: 0
            label1.text: i18n("Main View")

            Maui.ToolActions
            {
                checkable: false
                autoExclusive: false

                Action { text: "Ctrl" }
                Action { text: i18n("Home") }
            }
        }

        Maui.FlexSectionItem
        {
            flat: true
            leftPadding: 0
            rightPadding: 0
            label1.text: i18n("Preferences")

            Maui.ToolActions
            {
                checkable: false
                autoExclusive: false

                Action { text: "Ctrl" }
                Action { text: "," }
            }
        }

        Maui.FlexSectionItem
        {
            flat: true
            leftPadding: 0
            rightPadding: 0
            label1.text: i18n("Show Shortcuts")

            Maui.ToolActions
            {
                checkable: false
                autoExclusive: false

                Action { text: "Ctrl" }
                Action { text: "/" }
            }
        }
    }
}
