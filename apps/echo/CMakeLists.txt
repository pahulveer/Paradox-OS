cmake_minimum_required(VERSION 3.20)
project(echo LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS Core Gui Widgets Qml Quick QuickControls2 Multimedia)

add_executable(echo
    "${CMAKE_CURRENT_SOURCE_DIR}/../../lib/paradox-ui/include/ParadoxTheme.h"
    src/main.cpp
    src/EchoEngine.h
    src/EchoEngine.cpp
)

target_include_directories(echo PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/../../lib/paradox-ui/include"
)

target_link_libraries(echo PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Widgets
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Multimedia
)
