cmake_minimum_required(VERSION 3.20)
project(scribe LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS Core Gui Widgets Qml Quick QuickControls2)

add_executable(scribe
    "${CMAKE_CURRENT_SOURCE_DIR}/../../lib/paradox-ui/include/ParadoxTheme.h"
    src/main.cpp
    src/ScribeEngine.h
    src/ScribeEngine.cpp
)

target_include_directories(scribe PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/../../lib/paradox-ui/include"
)

target_link_libraries(scribe PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Widgets
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickControls2
)
