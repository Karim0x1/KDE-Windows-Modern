cmake_minimum_required(VERSION 3.20)

# Windows Modern window decoration: Windows 10's title bar as a KDecoration3
# plugin. The build output is laid out as a Qt plugin directory
# (build/plugins/org.kde.kdecoration3/), so a nested KWin can load it from
# the build tree through QT_PLUGIN_PATH.
project(windowsmodern-decoration)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

set(QT_MAJOR_VERSION 6)
find_package(ECM REQUIRED 5.240.0)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
include(KDEInstallDirs)

find_package(Qt6 REQUIRED COMPONENTS Core Gui Svg)
find_package(KF6 REQUIRED COMPONENTS CoreAddons GuiAddons)
find_package(KDecoration3 REQUIRED)

add_library(windowsmodern-decoration MODULE
    decoration.cpp
    button.cpp
    shadow.cpp
    resources.qrc
)

set_target_properties(windowsmodern-decoration PROPERTIES
    OUTPUT_NAME org.kde.windowsmodern.decoration
    PREFIX ""
    LIBRARY_OUTPUT_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/plugins/${KDECORATION_PLUGIN_DIR}
)

target_link_libraries(windowsmodern-decoration
    PRIVATE
        Qt6::Core
        Qt6::Gui
        Qt6::Svg
        KF6::CoreAddons
        KF6::GuiAddons
        KDecoration3::KDecoration
)

install(TARGETS windowsmodern-decoration DESTINATION ${KDE_INSTALL_PLUGINDIR}/${KDECORATION_PLUGIN_DIR})
