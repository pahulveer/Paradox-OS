cmake_minimum_required(VERSION 3.20)
project(folio LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS Core Gui Widgets Qml Quick QuickControls2)
find_package(PkgConfig REQUIRED)
pkg_check_modules(POPPLER_QT6 REQUIRED IMPORTED_TARGET poppler-qt6)

add_executable(folio
    "${CMAKE_CURRENT_SOURCE_DIR}/../../lib/paradox-ui/include/ParadoxTheme.h"
    src/main.cpp
    src/FolioEngine.h
    src/FolioEngine.cpp
)

target_include_directories(folio PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/../../lib/paradox-ui/include"
)

target_link_libraries(folio PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Widgets
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickControls2
    PkgConfig::POPPLER_QT6
)
