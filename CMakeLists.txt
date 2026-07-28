cmake_minimum_required(VERSION 3.21)
project(tasky LANGUAGES CXX)

if(APPLE)
    enable_language(OBJCXX)
endif()

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS Quick Network NetworkAuth LinguistTools)
find_package(Qt6Keychain REQUIRED)

qt_standard_project_setup(REQUIRES 6.5)

qt_add_executable(tasky
    src/main.cpp
    src/core/Credentials.h
    src/core/Credentials.cpp
    src/core/TokenStore.h
    src/core/TokenStore.cpp
    src/core/GoogleAuthenticator.h
    src/core/GoogleAuthenticator.cpp
    src/core/GoogleTasksClient.h
    src/core/GoogleTasksClient.cpp
    src/core/TaskListModel.h
    src/core/TaskListModel.cpp
    src/core/TaskModel.h
    src/core/TaskModel.cpp
    src/platform/DockBadge.h
    src/platform/DockBadgeController.h
    src/platform/DockBadgeController.cpp
    src/core/TranslationManager.h
    src/core/TranslationManager.cpp
    assets/icon/AppIcon.icns
)

if(APPLE)
    target_sources(tasky PRIVATE src/platform/DockBadge.mm)
    target_link_libraries(tasky PRIVATE "-framework Cocoa")
else()
    target_sources(tasky PRIVATE src/platform/DockBadge_stub.cpp)
endif()

set_source_files_properties(assets/icon/AppIcon.icns PROPERTIES MACOSX_PACKAGE_LOCATION Resources)

set_source_files_properties(src/qml/Theme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(tasky
    URI Tasky
    VERSION 1.0
    QML_FILES
        src/qml/Main.qml
        src/qml/SignInView.qml
        src/qml/TaskListView.qml
        src/qml/Theme.qml
        src/qml/TaskStatusMark.qml
        src/qml/TaskEditDialog.qml
        src/qml/HelpDialog.qml
    RESOURCES
        assets/icon/AppIcon.iconset/icon_128x128.png
        help/help_cs.md
        help/help_en.md
        help/help_de.md
        help/help_es.md
        help/help_sk.md
)

set(TS_FILES
    translations/tasky_cs.ts
    translations/tasky_sk.ts
    translations/tasky_de.ts
    translations/tasky_es.ts
)

qt6_add_translation(QM_FILES ${TS_FILES})

qt6_add_resources(tasky "translations"
    PREFIX "/i18n"
    BASE "${CMAKE_CURRENT_BINARY_DIR}"
    FILES ${QM_FILES}
)

target_include_directories(tasky PRIVATE src)

target_link_libraries(tasky PRIVATE
    Qt6::Quick
    Qt6::Network
    Qt6::NetworkAuth
    Qt6Keychain::Qt6Keychain
)

set_target_properties(tasky PROPERTIES
    OUTPUT_NAME "Tasky"
    MACOSX_BUNDLE TRUE
    MACOSX_BUNDLE_BUNDLE_NAME "Tasky"
    MACOSX_BUNDLE_GUI_IDENTIFIER "com.tomasherrman.tasky"
    MACOSX_BUNDLE_ICON_FILE "AppIcon.icns"
    WIN32_EXECUTABLE TRUE
)
