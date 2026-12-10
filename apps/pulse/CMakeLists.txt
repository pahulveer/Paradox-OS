cmake_minimum_required(VERSION 3.20)
project(pulse LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2)

add_executable(pulse
    "${CMAKE_CURRENT_SOURCE_DIR}/../../lib/paradox-ui/include/ParadoxTheme.h"
    src/main.cpp
    src/PulseEngine.h
    src/PulseEngine.cpp
)

target_link_libraries(pulse PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickControls2
)

target_include_directories(pulse PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/../../lib/paradox-ui/include")
