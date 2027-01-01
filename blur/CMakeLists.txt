cmake_minimum_required(VERSION 3.16)
project(kglassappstarterblur LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS Core Gui Qml Quick)
find_package(KF6WindowSystem REQUIRED)

add_library(kglassappstarterblur MODULE
    kglassblur.h
    kglassblur.cpp
)

target_link_libraries(kglassappstarterblur PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    KF6::WindowSystem
)

set_target_properties(kglassappstarterblur PROPERTIES
    PREFIX "lib"
    OUTPUT_NAME "kglassappstarterblur"
)
