# Builds Plasma's gmenu-dbusmenu-proxy on its own, outside plasma-workspace.
cmake_minimum_required(VERSION 3.16)
project(gmenudbusmenuproxy)
set(QT_MAJOR_VERSION 5)
find_package(ECM 5.85.0 REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
include(GNUInstallDirs)
include(ECMQtDeclareLoggingCategory)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(Qt5 REQUIRED COMPONENTS Core DBus Gui X11Extras)
find_package(KF5 REQUIRED COMPONENTS CoreAddons Config WindowSystem)
find_package(XCB REQUIRED COMPONENTS XCB)
set(CMAKE_AUTOMOC ON)
# plasma-workspace generates this at its top level.
set(HAVE_X11 1)
configure_file(../config-X11.h.cmake ${CMAKE_CURRENT_BINARY_DIR}/config-X11.h)
include_directories(${CMAKE_CURRENT_BINARY_DIR} ${CMAKE_CURRENT_SOURCE_DIR})
set(SRCS main.cpp menuproxy.cpp window.cpp menu.cpp actions.cpp gdbusmenutypes_p.cpp
    icons.cpp utils.cpp ../libdbusmenuqt/dbusmenutypes_p.cpp)
qt_add_dbus_adaptor(SRCS ../libdbusmenuqt/com.canonical.dbusmenu.xml window.h Window)
ecm_qt_declare_logging_category(SRCS HEADER debug.h IDENTIFIER DBUSMENUPROXY
    CATEGORY_NAME kde.dbusmenuproxy DEFAULT_SEVERITY Info)
add_executable(gmenudbusmenuproxy ${SRCS})
target_include_directories(gmenudbusmenuproxy PRIVATE ../libdbusmenuqt)
target_link_libraries(gmenudbusmenuproxy Qt5::Core Qt5::DBus Qt5::Gui Qt5::X11Extras
    KF5::CoreAddons KF5::ConfigCore KF5::WindowSystem XCB::XCB)
install(TARGETS gmenudbusmenuproxy DESTINATION ${CMAKE_INSTALL_BINDIR})
