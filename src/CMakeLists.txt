# Copyright 2018-2020 Camilo Higuita <milo.h@aol.com>
# Copyright 2018-2020 Nitrux Latinoamericana S.C.
#
# SPDX-License-Identifier: GPL-3.0-or-later

remove_definitions(-DQT_NO_CAST_FROM_ASCII -DQT_STRICT_ITERATORS -DQT_NO_CAST_FROM_BYTEARRAY -DQT_NO_URL_CAST_FROM_STRING)

set(pix_SRCS
    main.cpp
    portalinhibit.cpp
    portalinhibit.h
    pix.cpp pix.h
    models/gallery/gallery.cpp
    models/folders/folders.cpp
    models/folders/placesmodel.cpp
    models/tags/tagsmodel.cpp
    models/cities/citiesmodel.cpp
    pixserver.cpp)

qt_generate_dbus_interface(${CMAKE_CURRENT_SOURCE_DIR}/pixserver.h org.kde.Pix.xml)
qt_add_dbus_adaptor(pix_dbus_SRCS ${CMAKE_CURRENT_BINARY_DIR}/org.kde.Pix.xml pixserver.h Server)
qt_add_dbus_interface(pix_dbus_SRCS ${CMAKE_CURRENT_BINARY_DIR}/org.kde.Pix.xml pixinterface)

qt_add_resources(pix_ASSETS assets/imgs.qrc)

qt_add_executable(${PROJECT_NAME}
    MANUAL_FINALIZATION
    ${pix_SRCS}
    ${pix_dbus_SRCS}
    ${pix_ASSETS})

set_source_files_properties(widgets/views/Viewer/Viewer.js PROPERTIES
    QT_QML_SKIP_QMLDIR_ENTRY TRUE)

qt_add_qml_module(${PROJECT_NAME} URI app.maui.pix
    NO_PLUGIN
    RESOURCE_PREFIX /
    NO_IMPORT_SCAN
    QML_FILES
    main.qml
    view_models/PixGrid.qml
    view_models/PixPic.qml
    widgets/views/Folders/FoldersView.qml
    widgets/views/Gallery/GalleryView.qml
    widgets/views/Tags/TagsView.qml
    widgets/views/Viewer/PixViewer.qml
    widgets/views/Viewer/OCROverlay.qml
    widgets/views/Viewer/Viewer.qml
    widgets/views/Viewer/Viewer.js
    widgets/views/Viewer/GalleryRoll.qml
    widgets/views/Tags/TagsSidebar.qml
    view_models/PixMenu.qml
    widgets/SelectionBar.qml
    widgets/SettingsDialog.qml
    widgets/ShortcutsDialog.qml
    widgets/AppView.qml
    widgets/views/CollectionView.qml)

if(CMAKE_SYSTEM_PROCESSOR MATCHES "^(x86_64|amd64|AMD64)$")
    if(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang")
        target_compile_options(${PROJECT_NAME} PRIVATE -march=x86-64-v3)
    endif()
endif()

target_link_libraries(${PROJECT_NAME}
    PRIVATE
    MauiKit4
    pix-safefolder-client
    MauiKit4::FileBrowsing
    MauiKit4::ImageTools
    Qt6::Core
    Qt6::DBus
    Qt6::Qml
    Qt6::Positioning
    Qt6::Concurrent
    KF6::I18n
    KF6::I18nQml)

target_link_libraries(${PROJECT_NAME}
    PRIVATE
    Qt6::Quick
    KF6::KIOCore
    KF6::KIOWidgets
    KF6::WindowSystem)

install(TARGETS ${PROJECT_NAME} ${KDE_INSTALL_TARGETS_DEFAULT_ARGS})
install(FILES org.maui.pix.desktop DESTINATION ${KDE_INSTALL_APPDIR})
#TODO: port to ecm_install_icons()
install(FILES assets/pix.svg DESTINATION ${KDE_INSTALL_ICONDIR}/hicolor/scalable/apps)

qt_finalize_target(${PROJECT_NAME})

target_precompile_headers(${PROJECT_NAME} PRIVATE
    <QDebug>
    <QFileInfo>
    <QGuiApplication>
    <QQmlEngine>
    <QQuickWindow>
)
