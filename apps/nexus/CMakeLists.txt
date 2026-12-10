cmake_minimum_required(VERSION 3.20)
project(nexus LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2)

add_executable(nexus
    "${CMAKE_CURRENT_SOURCE_DIR}/../../lib/paradox-ui/include/ParadoxTheme.h"
    src/main.cpp
    src/NexusEngine.h
    src/NexusEngine.cpp
)

target_include_directories(nexus PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/../../lib/paradox-ui/include"
)

target_link_libraries(nexus PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickControls2
)
